class_name Plots
extends RefCounted
## Path and plot rules for the path-drawing test (v1.18). Rules only: nothing here draws
## anything or reads the mouse (scripts/plot_field.gd does that). Numbers: data/plots.json.
##
## The player's paths are lists of clicked points. generate() turns them into:
##   lines    each path's smoothed centre line, a point every half metre
##   houses   rectangular house plots lining both sides of every lane
##   yards    the ground enclosed by lanes (closed blocks), as rows of half-metre cells
##   wedges   the small gaps between neighbouring houses along a lane
##
## How a house plot is found: walk along the edge of a lane; at each spot try a house of a
## random frontage, as deep as the land behind allows (see "blocks" in plots.json: a shallow
## block gets one house right through, a medium block two rows back to back, a deep block
## houses round the edge and a courtyard). If it would stand on a lane or another house, try it
## shallower, then narrower, then move along a little. A leftover too small for a house is
## taken up by widening the house before it.
##
## All positions are Vector2(x, z) on flat ground.

const ROUNDING := 3.0             # metres of lane either side that each bend is averaged over
static var saved := []           # the paths, kept while the scene is reloaded or switched

var cfg := {}
var paths := []                  # {"id": int, "pts": Array of Vector2, "closed": bool}
var lines := []                  # per path: {"pts": PackedVector2Array, "nrm": PackedVector2Array, "cum": PackedFloat32Array}
var houses := []
var wedges := []                 # each: Array of 4 Vector2
var yard_rows := []              # each: [x0, x1, z0, z1]
var blocks := 0                  # how many separate enclosed blocks
var half_w := 1.5
var _next_id := 1

# lane raster: which paths' lanes cover each half-metre cell (one bit per path)
var _cell := 0.5
var _ox := 0.0
var _oz := 0.0
var _nx := 0
var _nz := 0
var _lane := PackedInt32Array()
var _mark := PackedByteArray()   # per cell: 1 = open ground reached from outside, 2 = enclosed by lanes


func _init() -> void:
	var f := FileAccess.open("res://data/plots.json", FileAccess.READ)
	cfg = JSON.parse_string(f.get_as_text())
	half_w = float(cfg.lane.width) * 0.5
	for p in saved:
		paths.append({"id": _next_id, "pts": (p.pts as Array).duplicate(), "closed": p.closed})
		_next_id += 1


# ---------------------------------------------------------------- editing the paths

func add_path(pts: Array, closed := false) -> void:
	if pts.size() < 2:
		return
	paths.append({"id": _next_id, "pts": pts.duplicate(), "closed": closed})
	_next_id += 1
	_save()


func remove_path(index: int) -> void:
	if index >= 0 and index < paths.size():
		paths.remove_at(index)
		_save()


func clear() -> void:
	paths.clear()
	_save()


func load_example(name: String) -> bool:
	for ex in cfg.examples:
		if ex.name == name:
			paths.clear()
			for p in ex.paths:
				var pts := []
				for q in p.pts:
					pts.append(Vector2(q[0], q[1]))
				paths.append({"id": _next_id, "pts": pts, "closed": p.get("closed", false)})
				_next_id += 1
			_save()
			return true
	return false


func _save() -> void:
	saved.clear()
	for p in paths:
		saved.append({"pts": (p.pts as Array).duplicate(), "closed": p.closed})


## The nearest point on any lane's centre line: {"path": index, "point": Vector2, "dist": d}.
## path is -1 if there are no lanes.
func nearest(q: Vector2) -> Dictionary:
	var best := {"path": -1, "point": q, "dist": 1e9}
	for i in lines.size():
		var pts: PackedVector2Array = lines[i].pts
		for k in pts.size() - 1:
			var c := Geometry2D.get_closest_point_to_segment(q, pts[k], pts[k + 1])
			var d := c.distance_to(q)
			if d < best.dist:
				best = {"path": i, "point": c, "dist": d}
	return best


## Where a click really lands: on the start of the path being drawn (which closes it into a
## loop), on the end or a corner of an existing path, on an existing lane, or where it was.
## Returns {"point": Vector2, "kind": "close" / "end" / "lane" / "free"}.
func snap(q: Vector2, drawing: Array) -> Dictionary:
	var r: float = cfg.lane.snap_radius
	if drawing.size() >= 3 and q.distance_to(drawing[0]) < r:
		return {"point": drawing[0], "kind": "close"}
	var best := r
	var out := {"point": q, "kind": "free"}
	for p in paths:
		if p.closed:
			continue
		for c in [p.pts[0], p.pts[-1]]:
			var d := q.distance_to(c)
			if d < best:
				best = d
				out = {"point": c, "kind": "end"}
	if out.kind == "end":
		return out
	var n := nearest(q)
	if n.path >= 0 and n.dist < r:
		return {"point": n.point, "kind": "lane"}
	return out


# ---------------------------------------------------------------- smoothing a path

## A gently curving line through the clicked points (centripetal Catmull-Rom, which does not
## loop or overshoot between unevenly spaced points), as a point every `step` metres.
static func smooth(pts: Array, closed: bool, step: float) -> PackedVector2Array:
	var p := []
	for q in pts:
		if p.is_empty() or (p[-1] as Vector2).distance_to(q) > 0.3:
			p.append(q)
	if closed and p.size() > 2 and (p[0] as Vector2).distance_to(p[-1]) < 0.3:
		p.pop_back()
	var n := p.size()
	if n < 2:
		return PackedVector2Array(p)
	if n == 2:
		closed = false
	var dense := PackedVector2Array()
	var spans := n if closed else n - 1
	for i in spans:
		var p1: Vector2 = p[i]
		var p2: Vector2 = p[(i + 1) % n]
		var p0: Vector2
		var p3: Vector2
		if closed:
			p0 = p[(i - 1 + n) % n]
			p3 = p[(i + 2) % n]
		else:
			p0 = p[i - 1] if i > 0 else p1 * 2.0 - p2
			p3 = p[i + 2] if i + 2 < n else p2 * 2.0 - p1
		var m := maxi(2, int(ceil(p1.distance_to(p2) / 0.25)))
		for k in m:
			dense.append(_cr(p0, p1, p2, p3, float(k) / m))
	dense.append(p[0] if closed else p[n - 1])
	var out := _resample(dense, step)
	# round the bends off: each point becomes the average of the lane a few metres either side
	# (the two ends of an open path stay exactly where they were clicked)
	var m := out.size()
	var k_max := int(round(ROUNDING / step))
	if m < 5 or k_max < 1:
		return out
	var soft := PackedVector2Array()
	for i in m:
		var k := k_max if closed else mini(k_max, mini(i, m - 1 - i))
		var sum := Vector2.ZERO
		for j in range(i - k, i + k + 1):
			sum += out[posmod(j, m - 1)] if closed else out[j]
		soft.append(sum / (2 * k + 1))
	if closed:
		soft[m - 1] = soft[0]
	return soft


static func _cr(p0: Vector2, p1: Vector2, p2: Vector2, p3: Vector2, t: float) -> Vector2:
	var t0 := 0.0
	var t1 := t0 + maxf(sqrt(p0.distance_to(p1)), 1e-3)
	var t2 := t1 + maxf(sqrt(p1.distance_to(p2)), 1e-3)
	var t3 := t2 + maxf(sqrt(p2.distance_to(p3)), 1e-3)
	var tt := lerpf(t1, t2, t)
	var a1 := p0 * ((t1 - tt) / (t1 - t0)) + p1 * ((tt - t0) / (t1 - t0))
	var a2 := p1 * ((t2 - tt) / (t2 - t1)) + p2 * ((tt - t1) / (t2 - t1))
	var a3 := p2 * ((t3 - tt) / (t3 - t2)) + p3 * ((tt - t2) / (t3 - t2))
	var b1 := a1 * ((t2 - tt) / (t2 - t0)) + a2 * ((tt - t0) / (t2 - t0))
	var b2 := a2 * ((t3 - tt) / (t3 - t1)) + a3 * ((tt - t1) / (t3 - t1))
	return b1 * ((t2 - tt) / (t2 - t1)) + b2 * ((tt - t1) / (t2 - t1))


static func _resample(dense: PackedVector2Array, step: float) -> PackedVector2Array:
	var total := 0.0
	for i in dense.size() - 1:
		total += dense[i].distance_to(dense[i + 1])
	var count := maxi(1, int(round(total / step)))
	var each := total / count
	var out := PackedVector2Array()
	out.append(dense[0])
	var want := each
	var run := 0.0
	for i in dense.size() - 1:
		var seg := dense[i].distance_to(dense[i + 1])
		while want <= run + seg + 1e-6 and out.size() < count:
			out.append(dense[i].lerp(dense[i + 1], (want - run) / maxf(seg, 1e-6)))
			want += each
		run += seg
	out.append(dense[dense.size() - 1])
	return out


static func _line(pts: PackedVector2Array, closed: bool) -> Dictionary:
	var n := pts.size()
	var nrm := PackedVector2Array()
	var cum := PackedFloat32Array()
	var run := 0.0
	for i in n:
		var a := pts[maxi(i - 1, 0)]
		var b := pts[mini(i + 1, n - 1)]
		if closed and i == 0:
			a = pts[n - 2]
		if closed and i == n - 1:
			b = pts[1]
		var t := (b - a).normalized()
		nrm.append(Vector2(-t.y, t.x))
		if i > 0:
			run += pts[i].distance_to(pts[i - 1])
		cum.append(run)
	return {"pts": pts, "nrm": nrm, "cum": cum, "closed": closed}


# ---------------------------------------------------------------- the lane raster

func _raster() -> void:
	var lo := Vector2(1e9, 1e9)
	var hi := Vector2(-1e9, -1e9)
	for ln in lines:
		for q in ln.pts:
			lo = lo.min(q)
			hi = hi.max(q)
	_lane = PackedInt32Array()
	_nx = 0
	_nz = 0
	if lines.is_empty():
		return
	var margin: float = float(cfg.blocks.probe_max) + 3.0
	_ox = lo.x - margin
	_oz = lo.y - margin
	_nx = int(ceil((hi.x - lo.x + margin * 2.0) / _cell))
	_nz = int(ceil((hi.y - lo.y + margin * 2.0) / _cell))
	_lane.resize(_nx * _nz)
	var reach := int(ceil(half_w / _cell)) + 1
	var r2 := half_w * half_w
	for pi in lines.size():
		var bit := 1 << (pi % 30)
		for q in lines[pi].pts:
			var cx := int(floor((q.x - _ox) / _cell))
			var cz := int(floor((q.y - _oz) / _cell))
			for dz in range(-reach, reach + 1):
				for dx in range(-reach, reach + 1):
					var ix := cx + dx
					var iz := cz + dz
					if ix < 0 or iz < 0 or ix >= _nx or iz >= _nz:
						continue
					var c := Vector2(_ox + (ix + 0.5) * _cell, _oz + (iz + 0.5) * _cell)
					if c.distance_squared_to(q) <= r2:
						_lane[iz * _nx + ix] |= bit


## Which lanes cover this spot (0 = open ground). One bit per path.
func lane_at(p: Vector2) -> int:
	var ix := int(floor((p.x - _ox) / _cell))
	var iz := int(floor((p.y - _oz) / _cell))
	if ix < 0 or iz < 0 or ix >= _nx or iz >= _nz:
		return 0
	return _lane[iz * _nx + ix]


func enclosed_at(p: Vector2) -> bool:
	var ix := int(floor((p.x - _ox) / _cell))
	var iz := int(floor((p.y - _oz) / _cell))
	if ix < 0 or iz < 0 or ix >= _nx or iz >= _nz or _mark.size() == 0:
		return false
	return _mark[iz * _nx + ix] == 2


func path_bit(index: int) -> int:
	return 1 << (index % 30)


# ---------------------------------------------------------------- everything from the paths

func generate() -> void:
	lines.clear()
	houses.clear()
	wedges.clear()
	yard_rows.clear()
	blocks = 0
	var step: float = cfg.lane.sample_step
	for p in paths:
		var closed: bool = p.closed and p.pts.size() > 2
		lines.append(_line(smooth(p.pts, closed, step), closed))
	_raster()
	_wedge_houses()
	for pi in lines.size():
		for side in [1.0, -1.0]:
			_strip(pi, side)
	_faces()
	_yards()
	# a house on open-ended land that turns out to stand inside a closed block is an edge house
	for h in houses:
		if h.kind == "strip" and enclosed_at(h.c + h.back * (float(h.d) * 0.5 + 1.0)):
			h.kind = "edge"


static func _at(off: PackedVector2Array, cum: PackedFloat32Array, s: float) -> Vector2:
	var i := cum.bsearch(s)
	if i <= 0:
		return off[0]
	if i >= off.size():
		return off[off.size() - 1]
	var seg := cum[i] - cum[i - 1]
	return off[i - 1].lerp(off[i], (s - cum[i - 1]) / maxf(seg, 1e-6))


## How far along the lane edge a front of width w reaches when it starts at s0 (the front is
## the straight line between the two points). -1 if the lane ends first.
static func _front_end(off: PackedVector2Array, cum: PackedFloat32Array, s0: float, w: float) -> float:
	var total := cum[cum.size() - 1]
	var a := _at(off, cum, s0)
	var s := s0 + w
	while s <= total + 1e-4:
		if _at(off, cum, s).distance_to(a) >= w:
			return s
		s += 0.1
	return -1.0


## A house plot: a four-sided shape with its front a..b on the lane edge, side walls running
## back from a along na and from b along nb, and a back wall parallel to the front, d behind it.
## The sides need not be square to the front: that is what lets neighbours share a wall round a
## bend. Returns {} if a side would lean more than 60 degrees or the back would be under
## back_min wide.
func _shape(a: Vector2, b: Vector2, na: Vector2, nb: Vector2, d: float) -> Dictionary:
	var w := a.distance_to(b)
	var dir := (b - a) / w
	var back := Vector2(-dir.y, dir.x)
	if back.dot(na + nb) < 0.0:
		back = -back
	var ca := na.dot(back)
	var cb := nb.dot(back)
	if ca < 0.5 or cb < 0.5:
		return {}
	var ra := a + na * (d / ca)
	var rb := b + nb * (d / cb)
	if (rb - ra).dot(dir) < float(cfg.house.back_min):
		return {}
	var c := (a + b + ra + rb) * 0.25
	var r := 0.0
	for q in [a, b, ra, rb]:
		r = maxf(r, c.distance_to(q))
	return {"a": a, "b": b, "na": na, "nb": nb, "back": back, "dir": dir, "w": w, "d": d, "c": c, "r": r,
		"poly": [a, b, rb, ra]}


## The deepest a plot with these sides can be before its back wall gets narrower than back_min
## (sides that close in on each other, as on the inside of a bend, limit the depth).
func _depth_limit(a: Vector2, b: Vector2, na: Vector2, nb: Vector2) -> float:
	var w := a.distance_to(b)
	var dir := (b - a) / w
	var back := Vector2(-dir.y, dir.x)
	if back.dot(na + nb) < 0.0:
		back = -back
	var ca := na.dot(back)
	var cb := nb.dot(back)
	if ca < 0.5 or cb < 0.5:
		return 0.0
	var closing := na.dot(dir) / ca - nb.dot(dir) / cb         # metres of width lost per metre of depth
	if closing <= 1e-4:
		return INF
	return (w - float(cfg.house.back_min)) / closing


## The direction a house runs back from a front a..b, on the given side of the lane.
static func _back(a: Vector2, b: Vector2, away: Vector2) -> Vector2:
	var dir := (b - a).normalized()
	var perp := Vector2(-dir.y, dir.x)
	return perp if perp.dot(away) > 0.0 else -perp


## Does a plot fit here: clear of every lane and of every house already placed?
func _fits(h: Dictionary, ignore := -1) -> bool:
	if h.is_empty():
		return false
	var poly: Array = h.poly
	var a: Vector2 = poly[0]
	var b: Vector2 = poly[1]
	var rb: Vector2 = poly[2]
	var ra: Vector2 = poly[3]
	var d: float = h.d
	var nu := maxi(2, int(ceil(maxf(a.distance_to(b), ra.distance_to(rb)) / 0.5)))
	var nv := maxi(2, int(ceil((d - 0.7) / 0.5)))
	for iv in nv + 1:
		var v := (0.6 + (d - 0.7) * iv / nv) / d
		var p0 := a.lerp(ra, v)
		var p1 := b.lerp(rb, v)
		for iu in nu + 1:
			if lane_at(p0.lerp(p1, 0.03 + 0.94 * iu / nu)) != 0:
				return false
	var c: Vector2 = h.c
	var small := []
	for q in poly:
		small.append((q as Vector2) + (c - q).normalized() * 0.12)
	for i in houses.size():
		if i == ignore:
			continue
		var o: Dictionary = houses[i]
		if c.distance_to(o.c) > float(h.r) + float(o.r):
			continue
		if _overlap(small, o.poly):
			return false
	return true


## Do two convex shapes overlap? (separating-axis test)
static func _overlap(p: Array, q: Array) -> bool:
	for poly in [p, q]:
		var n: int = poly.size()
		for i in n:
			var e: Vector2 = (poly[(i + 1) % n] as Vector2) - (poly[i] as Vector2)
			var ax := Vector2(-e.y, e.x)
			var p0 := 1e9
			var p1 := -1e9
			var q0 := 1e9
			var q1 := -1e9
			for v in p:
				var t := ax.dot(v)
				p0 = minf(p0, t)
				p1 = maxf(p1, t)
			for v in q:
				var t2 := ax.dot(v)
				q0 = minf(q0, t2)
				q1 = maxf(q1, t2)
			if p1 <= q0 or q1 <= p0:
				return false
	return true


static func _inside(poly: Array, q: Vector2) -> bool:
	var sgn := 0.0
	var n := poly.size()
	for i in n:
		var a: Vector2 = poly[i]
		var b: Vector2 = poly[(i + 1) % n]
		var cr := (b - a).cross(q - a)
		if absf(cr) < 1e-9:
			continue
		if sgn == 0.0:
			sgn = signf(cr)
		elif signf(cr) != sgn:
			return false
	return true


## How deep the land is behind a front before the next lane (INF if there is none in reach).
func _depth_behind(a: Vector2, b: Vector2, back: Vector2) -> float:
	var w := a.distance_to(b)
	var dir := (b - a) / w
	var best := INF
	var far: float = cfg.blocks.probe_max
	for u in [0.3, w * 0.5, w - 0.3]:
		var t := 1.0
		while t < minf(far, best):
			if lane_at(a + dir * u + back * t) != 0:
				t -= 0.5                                      # found within half a metre: now to 10 cm
				while lane_at(a + dir * u + back * t) == 0:
					t += 0.1
				best = minf(best, t)
				break
			t += 0.5
	return best - 0.1 if best < INF else INF


## The size rule (plots.json -> blocks): [depth, kind] for land this deep behind the front.
func _depth_rule(avail: float, own: float) -> Array:
	var B: Dictionary = cfg.blocks
	if avail == INF:
		return [own, "strip"]
	if avail < float(cfg.house.depth_min):
		return [0.0, "none"]
	if avail <= float(B.through_max):
		return [avail, "through"]
	if avail <= float(B.pair_max):
		return [avail * 0.5, "pair"]
	return [minf(own, (avail - float(B.yard_min)) * 0.5), "edge"]


static func _pick(weights: Dictionary, r: float) -> String:
	var total := 0.0
	for k in weights:
		total += float(weights[k])
	r *= total
	for k in weights:
		r -= float(weights[k])
		if r <= 0.0:
			return k
	return weights.keys()[0]


## Line one side of one lane with houses. Neighbours share their side walls: the wall between
## two houses runs straight back from the lane (square to the lane there), so round a bend the
## plots fan out with no gaps. The first and last house of a run get a side square to their own
## front instead, so the exposed corner is a right angle.
func _strip(pi: int, side: float) -> void:
	var H: Dictionary = cfg.house
	var ln: Dictionary = lines[pi]
	var pts: PackedVector2Array = ln.pts
	if pts.size() < 2:
		return
	var off := PackedVector2Array()
	var cum := PackedFloat32Array()
	var run := 0.0
	for i in pts.size():
		off.append(pts[i] + ln.nrm[i] * (side * half_w))
		if i > 0:
			run += off[i].distance_to(off[i - 1])
		cum.append(run)
	var total := run
	var w_min: float = H.width_min
	var w_max: float = H.width_max
	var d_min: float = H.depth_min
	var away := func(s: float) -> Vector2:
		var i := clampi(cum.bsearch(s), 0, pts.size() - 1)
		return ln.nrm[i] * side
	var s := 0.0
	var last := -1
	var last_end := -1.0
	var last_tint := -1
	var guard := 0
	var mine := []                                       # the houses of this strip, in order
	while s < total - w_min * 0.5 and guard < 4000:
		guard += 1
		var a := _at(off, cum, s)
		var joined := last >= 0 and absf(last_end - s) < 0.01
		var rng := RandomNumberGenerator.new()
		rng.seed = hash([roundi(a.x * 2.0), roundi(a.y * 2.0), pi, int(side)])
		var w0 := rng.randf_range(float(H.width_from), float(H.width_to))
		var d0 := rng.randf_range(float(H.depth_from), float(H.depth_to))
		var placed := false
		# quick check first: if not even the smallest house fits here, none will
		var widths := [w0, w0 * 0.85, maxf(w0 * 0.7, w_min), w_min]
		var s_min := _front_end(off, cum, s, w_min)
		if s_min > 0.0:
			var b_min := _at(off, cum, s_min)
			var bk := _back(a, b_min, away.call((s + s_min) * 0.5))
			if not _fits(_shape(a, b_min, bk, bk, d_min)) and not (joined and _fits(_shape(a, b_min, houses[last].nb, bk, d_min))):
				widths = []
		for w in widths:
			var s1 := _front_end(off, cum, s, w)
			if s1 < 0.0:
				continue
			var b := _at(off, cum, s1)
			var back := _back(a, b, away.call((s + s1) * 0.5))
			var rule := _depth_rule(_depth_behind(a, b, back), d0)
			var d: float = rule[0]
			if d < d_min:
				continue
			# the left side follows the neighbour's wall if there is one; the right side is first
			# tried running straight back from the lane, then square to this front
			var lefts := [houses[last].nb, back] if joined else [back]
			for na in lefts:
				for nb in [away.call(s1), back]:
					var lim := _depth_limit(a, b, na, nb)
					for dd in [d, d - 0.3, d - 0.6, d * 0.85, d * 0.7, d_min]:
						if dd > d + 1e-6 or dd < d_min - 1e-6 or dd > lim:
							continue
						var h := _shape(a, b, na, nb, dd)
						if not _fits(h):
							continue
						h["kind"] = rule[1] if dd > d - 0.7 else "cut"
						h["path"] = pi
						h["side"] = side
						h["s0"] = s
						h["s1"] = s1
						h["joined"] = joined and na == houses[last].nb
						h["seed"] = rng.randi() % 100000
						h["floors"] = int(_pick(H.floors, rng.randf()))
						if w < 5.0 and h.floors < 4 and rng.randf() < 0.5:
							h.floors += 1                       # narrow houses tend to be tall
						if w * dd < 24.0:
							h.floors = mini(h.floors, 3)        # a very small plot does not become a tower
						h["wealth"] = _pick(H.wealth, rng.randf())
						var tints: int = cfg.palette.tints.size()
						var ti := rng.randi() % tints
						if ti == last_tint:
							ti = (ti + 1 + rng.randi() % (tints - 1)) % tints
						last_tint = ti
						h["tint"] = ti
						h["trim"] = rng.randi() % int(cfg.palette.trims.size())
						h["shutter"] = rng.randi() % int(cfg.palette.shutters.size())
						houses.append(h)
						mine.append(houses.size() - 1)
						last = houses.size() - 1
						last_end = s1
						s = s1
						placed = true
						break
					if placed:
						break
				if placed:
					break
			if placed:
				break
		if placed:
			continue
		# nothing fits here. If the house before ends right here, widen it into the leftover
		if joined:
			var h: Dictionary = houses[last]
			var best := {}
			var best_s1 := -1.0
			var e := 0.4
			while float(h.w) + e <= w_max:
				var s1 := _front_end(off, cum, h.s0, float(h.w) + e)
				if s1 < 0.0:
					# the lane ends: reach its very end if that is not too wide
					if total > last_end + 0.05 and (h.a as Vector2).distance_to(off[off.size() - 1]) <= w_max:
						s1 = total
					else:
						break
				var b := _at(off, cum, s1)
				var nh := _shape(h.a, b, h.na, away.call(s1), h.d)
				if not _fits(nh, last):
					nh = _shape(h.a, b, h.na, _back(h.a, b, away.call((float(h.s0) + s1) * 0.5)), h.d)
				if not _fits(nh, last):
					break
				best = nh
				best_s1 = s1
				if s1 >= total:
					break
				e += 0.4
			if best_s1 > 0.0:
				for k in best:
					h[k] = best[k]
				h.s1 = best_s1
				last_end = -1.0
				s = best_s1
				continue
		s += 0.2
	# the last house of each run: square its open side off, if that still fits
	for k in mine.size():
		var h: Dictionary = houses[mine[k]]
		var open_right: bool = k == mine.size() - 1 or not houses[mine[k + 1]].joined
		if open_right:
			var sq := _shape(h.a, h.b, h.na, h.back, h.d)
			if _fits(sq, mine[k]):
				for key in sq:
					h[key] = sq[key]
	# the gaps left between neighbours that do not share a wall
	for k in range(1, mine.size()):
		var h1: Dictionary = houses[mine[k - 1]]
		var h2: Dictionary = houses[mine[k]]
		if h2.joined or float(h2.s0) - float(h1.s1) >= float(H.gap_filled_up_to):
			continue
		wedges.append([h1.poly[1], h2.poly[0], h2.poly[3], h1.poly[2]])


## Wedge houses: where two lanes meet at a sharp angle, the tip between them gets one house
## with a blunt nose facing the junction, a long front on each lane, and square ends for the
## rows behind to join (plots.json -> wedge). The two nose corners are chosen from the corner
## pieces the kit has, so that together they make the angle between the lanes.
func _wedge_houses() -> void:
	var W: Dictionary = cfg.get("wedge", {})
	if W.is_empty() or float(W.chance) <= 0.0:
		return
	var arm := 12                                              # samples (6 m) along each lane used for its direction
	var seen := {}
	for i in lines.size():
		var ln: Dictionary = lines[i]
		var pts: PackedVector2Array = ln.pts
		if ln.closed or pts.size() <= arm:
			continue
		for at_end in [false, true]:
			var j: Vector2 = pts[pts.size() - 1] if at_end else pts[0]
			var tp: Vector2 = ((pts[pts.size() - 1 - arm] if at_end else pts[arm]) - j).normalized()
			for q in lines.size():
				if q == i:
					continue
				var qp: PackedVector2Array = lines[q].pts
				var best := -1
				var bd := 1.2
				for m in qp.size():
					var dd := qp[m].distance_to(j)
					if dd < bd:
						bd = dd
						best = m
				if best < 0:
					continue
				for sgn in [1, -1]:
					var m2: int = best + sgn * arm
					if m2 < 0 or m2 >= qp.size():
						continue
					var tq := (qp[m2] - qp[best]).normalized()
					var theta := absf(tp.angle_to(tq))
					if theta < deg_to_rad(float(W.angle_min)) or theta > deg_to_rad(float(W.angle_max)):
						continue
					var angs := [roundi(rad_to_deg(tp.angle()) / 4.0), roundi(rad_to_deg(tq.angle()) / 4.0)]
					angs.sort()
					var key := "%d,%d,%d,%d" % [roundi(j.x), roundi(j.y), angs[0], angs[1]]
					if seen.has(key):
						continue
					seen[key] = true
					var rng := RandomNumberGenerator.new()
					rng.seed = hash([roundi(j.x * 2.0), roundi(j.y * 2.0), angs[0], angs[1]])
					if rng.randf() > float(W.chance):
						continue
					_wedge_house(j, tp, tq, theta, rng)


func _wedge_house(j: Vector2, t1: Vector2, t2: Vector2, theta: float, rng: RandomNumberGenerator) -> void:
	var W: Dictionary = cfg.wedge
	var half := theta * 0.5
	var u := (t1 + t2).normalized()
	var x := j + u * (half_w / sin(half))                       # where the two lane edges meet
	# the two nose corners: kit angles that add up to 180 + the angle between the lanes
	var want := 180.0 + rad_to_deg(theta)
	var a1 := 0.0
	var err := 1e9
	for p in W.corner_angles:
		for q in W.corner_angles:
			var e := absf(float(p) + float(q) - want) + absf(float(p) - float(q)) * 0.01
			if e < err:
				err = e
				a1 = minf(float(p), float(q))
	if err > 5.0:
		return
	var b2 := want - a1
	var nose: float = W.nose
	var p1 := nose * sin(deg_to_rad(b2)) / sin(theta)
	var p2 := nose * sin(deg_to_rad(a1)) / sin(theta)
	var reach := maxf(p1, p2)
	var x_end := maxf(reach + rng.randf_range(float(W.front_from), float(W.front_to)), float(W.rear_width) / (2.0 * sin(half)))
	if x_end - reach > float(W.front_max):
		return
	var n1 := x + t1 * p1
	var n2 := x + t2 * p2
	var e1 := x + t1 * x_end
	var e2 := x + t2 * x_end
	var k := x + u * (x_end / cos(half))
	var poly := [n1, n2, e2, k, e1]
	var c := Vector2.ZERO
	for q in poly:
		c += q
	c /= poly.size()
	var r := 0.0
	for q in poly:
		r = maxf(r, c.distance_to(q))
	# clear of the lanes (looking only at spots well inside the shape) and of other wedge houses
	var lo := Vector2(1e9, 1e9)
	var hi := Vector2(-1e9, -1e9)
	for q in poly:
		lo = lo.min(q)
		hi = hi.max(q)
	var gx := lo.x
	while gx <= hi.x:
		var gz := lo.y
		while gz <= hi.y:
			var g := Vector2(gx, gz)
			if _inside(poly, g) and lane_at(g) != 0:
				var edge := 1e9
				for e in poly.size():
					edge = minf(edge, Geometry2D.get_closest_point_to_segment(g, poly[e], poly[(e + 1) % poly.size()]).distance_to(g))
				if edge > 0.7:
					return
			gz += 0.5
		gx += 0.5
	var small := []
	for q in poly:
		small.append((q as Vector2) + (c - q).normalized() * 0.12)
	for o in houses:
		if c.distance_to(o.c) < r + float(o.r) and _overlap(small, o.poly):
			return
	var back := (k - (n1 + n2) * 0.5).normalized()
	var front_n := Vector2(-(n2 - n1).y, (n2 - n1).x).normalized()
	if front_n.dot(back) > 0.0:
		front_n = -front_n
	var h := {"a": n1, "b": n2, "na": back, "nb": back, "back": -front_n, "dir": (n2 - n1).normalized(), "w": nose,
		"d": x_end - minf(p1, p2), "c": c, "r": r, "poly": poly, "kind": "wedge", "path": -1, "side": 0.0,
		"s0": 0.0, "s1": 0.0, "joined": false, "eaves": true}
	wedges.append([x, n1, n2, n2])                                # the tip left in front of the nose is paved
	h["seed"] = rng.randi() % 100000
	h["floors"] = int(_pick(W.floors, rng.randf()))
	h["wealth"] = _pick(W.wealth, rng.randf())
	h["tint"] = rng.randi() % int(cfg.palette.tints.size())
	h["trim"] = rng.randi() % int(cfg.palette.trims.size())
	h["shutter"] = rng.randi() % int(cfg.palette.shutters.size())
	houses.append(h)


## What each wall of each house looks onto, for the façade composer (lane / side / back / party,
## see kit.json -> rules.faces), and the plot in the house's own coordinates: origin at the
## middle of the front, x along the front, z out towards the lane.
func _faces() -> void:
	for i in houses.size():
		var h: Dictionary = houses[i]
		var n: Vector2 = -(h.back as Vector2)                 # the way the front faces
		h["yaw"] = atan2(n.x, n.y)
		var ax := Vector2(cos(h.yaw), -sin(h.yaw))            # the house's own "right", looking at its front
		var m: Vector2 = ((h.a as Vector2) + h.b) * 0.5
		h["m"] = m
		var poly: Array = h.poly
		var cnt := poly.size()
		var wedge: bool = h.kind == "wedge"
		var c: Vector2 = h.c
		var faces := ["lane"]
		var walls := {}
		for e in range(1, cnt):
			var p: Vector2 = poly[e]
			var q: Vector2 = poly[(e + 1) % cnt]
			var out := Vector2(-(q - p).y, (q - p).x).normalized()
			if out.dot((p + q) * 0.5 - c) < 0.0:
				out = -out
			var hits := 0
			var lanes := 0
			for f in [0.25, 0.5, 0.75]:
				var at := p.lerp(q, f)
				if lane_at(at + out * 1.3) != 0:
					lanes += 1
				var probe := at + out * 0.9
				for j in houses.size():
					if j != i and probe.distance_to(houses[j].c) < float(houses[j].r) and _inside(houses[j].poly, probe):
						hits += 1
						break
			if hits >= 2:
				faces.append("party")
			elif lanes >= 2:
				faces.append("lane")
				if e != 2 and not wedge:
					walls[e] = {"door": false}                 # a second front, but one door is enough
			else:
				faces.append("back" if (e == 2 and cnt == 4) else "side")
		if wedge:
			walls[0] = {"balcony": {1: [0]}, "door": true}       # the nose: a door, and a balcony over it
		# walk the plot the way the kit wants it: front-left, front-right, then on round, as seen
		# from the lane. If a is on the right, go round the other way.
		var order := range(cnt)
		if (h.a - m).dot(ax) > 0.0:
			order = [1, 0]
			for k in range(cnt - 1, 1, -1):
				order.append(k)
			var f2 := [faces[0]]
			for k in range(1, cnt):
				f2.append(faces[cnt - k])
			faces = f2
			var w2 := {}
			for e in walls:
				w2[(cnt - e) % cnt] = walls[e]
			walls = w2
		var local := []
		var key := ""
		for k in order:
			var q2: Vector2 = (poly[k] as Vector2) - m
			local.append(Vector2(q2.dot(ax), q2.dot(n)))
			key += "%.2f,%.2f;" % [poly[k].x, poly[k].y]
		h["local"] = local
		h["faces"] = faces
		h["walls"] = walls
		# which walls carry eaves: front and back of an ordinary house; the nose and both long
		# fronts of a wedge house
		h["eaves"] = [0, 1, cnt - 1] if wedge else [0, 2]
		key += str(h.floors)
		for k in range(1, cnt):
			key += faces[k].left(1)
		h["key"] = key + "," + str(h.seed)


## The ground enclosed by lanes: flood the open ground in from the edge of the raster; whatever
## the flood cannot reach is inside a closed block.
func _yards() -> void:
	_mark = PackedByteArray()
	if _nx == 0:
		return
	var size := _nx * _nz
	var mark := PackedByteArray()
	mark.resize(size)                                         # 0 unknown, 1 reached from outside, 2 enclosed
	var stack := PackedInt32Array()
	for ix in _nx:
		stack.append(ix)
		stack.append((_nz - 1) * _nx + ix)
	for iz in _nz:
		stack.append(iz * _nx)
		stack.append(iz * _nx + _nx - 1)
	while stack.size() > 0:
		var k := stack[stack.size() - 1]
		stack.resize(stack.size() - 1)
		if mark[k] != 0 or _lane[k] != 0:
			continue
		mark[k] = 1
		var ix := k % _nx
		if ix > 0:
			stack.append(k - 1)
		if ix < _nx - 1:
			stack.append(k + 1)
		if k >= _nx:
			stack.append(k - _nx)
		if k < size - _nx:
			stack.append(k + _nx)
	# count the separate blocks (ignoring specks under 6 square metres)
	for k0 in size:
		if mark[k0] != 0 or _lane[k0] != 0:
			continue
		var cells := 0
		stack.append(k0)
		while stack.size() > 0:
			var k := stack[stack.size() - 1]
			stack.resize(stack.size() - 1)
			if mark[k] != 0 or _lane[k] != 0:
				continue
			mark[k] = 2
			cells += 1
			var ix := k % _nx
			if ix > 0:
				stack.append(k - 1)
			if ix < _nx - 1:
				stack.append(k + 1)
			if k >= _nx:
				stack.append(k - _nx)
			if k < size - _nx:
				stack.append(k + _nx)
		if cells * _cell * _cell >= 6.0:
			blocks += 1
	_mark = mark
	# rows of enclosed cells, grown by one cell so the paving tucks under the lane's edge
	for iz in _nz:
		var start := -1
		for ix in _nx + 1:
			var on := false
			if ix < _nx:
				for dz in [-1, 0, 1]:
					for dx in [-1, 0, 1]:
						var jx: int = ix + dx
						var jz: int = iz + dz
						if jx >= 0 and jz >= 0 and jx < _nx and jz < _nz and mark[jz * _nx + jx] == 2:
							on = true
			if on and start < 0:
				start = ix
			elif not on and start >= 0:
				yard_rows.append([_ox + start * _cell, _ox + ix * _cell, _oz + iz * _cell, _oz + (iz + 1) * _cell])
				start = -1


## A short account for the screen: how many of what.
func summary() -> Dictionary:
	var out := {"paths": paths.size(), "houses": houses.size(), "blocks": blocks,
		"strip": 0, "through": 0, "pair": 0, "edge": 0, "cut": 0, "wedge": 0, "length": 0.0}
	for h in houses:
		out[h.kind] += 1
	for ln in lines:
		var cum: PackedFloat32Array = ln.cum
		if cum.size() > 0:
			out.length += cum[cum.size() - 1]
	return out
