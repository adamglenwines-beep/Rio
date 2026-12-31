class_name Plots
extends RefCounted
## Path and plot rules for the path-drawing test (v1.18). Rules only: nothing here draws
## anything or reads the mouse (scripts/plot_field.gd does that). Numbers: data/plots.json.
##
## The player's paths are lists of clicked points. generate() turns them into:
##   lines    each path's smoothed centre line, a point every half metre
##   houses   rectangular house plots lining both sides of every lane
##   blocks   how many pieces of ground the lanes enclose (enclosed_at says whether a spot lies in one)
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

const Pace := preload("res://scripts/pace.gd")
const ROUNDING := 3.0             # metres of lane either side that each bend is averaged over
static var saved := []           # the paths, kept while the scene is reloaded or switched

var cfg := {}
var paths := []                  # {"id": int, "pts": Array of Vector2, "closed": bool}
var fronts := []                 # v1.169: piazzas whose edges plots face onto: [{"poly": convex outline, counter-clockwise, "open": [bool per edge: no plots]}]
var keep_out := []               # v1.169: outlines no plot may overlap (the piazzas, grown by services.clear)
var front_gap := 0.6             # v1.169: metres between a piazza's edge and the fronts of the plots facing it
var joins := {}                  # v1.165: path index -> {0: point, last: point}: a lane drawn on to a piazza's corner
var lines := []                  # per path: {"pts": PackedVector2Array, "nrm": PackedVector2Array, "cum": PackedFloat32Array}
var houses := []
var zone_only := false          # plot drawing D2: plots only inside drawn zones (the switch "Draw plots"); with no zone, no new plot at all
var zones := []                  # D2: [{"poly": PackedVector2Array, "holes": [PackedVector2Array], "face": {} / {"lane": i, "side": s} / {"front": i} / {"line": front positions}}]
var plan_isle := -1              # F4 (speed plan): plan only this island's piazza fronts, wedges and pockets (-1 = all); isle_of says which island a spot is on
var yards_on := true             # D2: off for a planning run that need not know what the lanes enclose (a zone being filled, a quick re-plan)
var zone_slack := 0.3            # D2: how far a plot's corner may stand outside its zone (a front drawn on a lane edge)
var want_line := Callable()      # P1 (v1.220): when set, lanes it says no to get no plots planned along them (none was asked for there)
var fixed := []                  # R1 (v1.173): plots that are stored and never planned again (approved or built): each a plot as generate() made it, with "pid" and its added pieces in "annexes". Supplied by whoever keeps them (Play.fixed)
var wedges := []                 # each: Array of 4 Vector2
var _paved := []                 # while planning: paving that no house may go on (the point where two lanes come together, B3)
var _gaps := []                  # while planning: two houses of a row with a small gap between them, paved in the end
var fill_for := {}               # A9 (v1.346): ids of planned houses. When there are any, no rows are laid out: these houses only get the ground left over beside them
var strips := []                 # A7 (v1.344): the ones of these that were laid out with the houses (gaps between neighbours, tips, paved leftovers); the rest are aprons before the fronts, which every plan makes afresh
var _strips_put := []            # A7: the ones the stored plots brought with them
var _strips_seen := {}
var blocks := 0                  # how many separate enclosed blocks
var half_w := 1.5
var _next_id := 1

# lane raster: which paths' lanes cover each half-metre cell (one bit per path)
var _cell := 0.5
var _ox := 0.0
# J2: with towns on several islands far apart, one raster over all the lanes would cover the
# sea between them too. So the lanes of each island get their own window, and the windows are
# laid side by side in the raster: `rs` moves a spot of the world to its place in the raster,
# `ws` moves it back. isle_of (set by main.gd) says which island a spot is on. Unset, or with
# lanes on one island only: every spot is its own place, as before.
static var isle_of := Callable()
var _shifts := {}                # island -> how far its lanes are moved to reach the raster
var _wins := []                  # [[Rect2 in the raster, that shift], ...]

static var isle_box := Callable()        # v1.274: (island) -> its square of ground, so spots near the last one need no looking up
var _rs_box := Rect2()
var _rs_shift := Vector2.ZERO
func rs(p: Vector2) -> Vector2:
	if _rs_box.has_point(p):
		return p + _rs_shift
	if _shifts.is_empty() or not isle_of.is_valid():
		return p
	var isle := int(isle_of.call(p))
	var sh: Vector2 = _shifts.get(isle, Vector2.ZERO)
	if isle >= 0 and isle_box.is_valid():
		_rs_box = isle_box.call(isle)
		_rs_shift = sh
	return p + sh

func ws(q: Vector2) -> Vector2:
	for w in _wins:
		if (w[0] as Rect2).has_point(q):
			return q - w[1]
	return q
var _oz := 0.0
var _nx := 0
var _nz := 0
var _lane := PackedInt32Array()
var _lane_on := PackedByteArray()   # v1.274: 1 where any lane covers the square
var _mark := PackedByteArray()   # per cell: 1 = open ground reached from outside, 2 = enclosed by lanes
var _buckets := {}               # Vector2i (4 m squares) -> PackedInt32Array of [line, segment, line, segment, ...]
var _tips := []                  # the paved tip in front of each wedge house's nose (gap filling leaves these alone)
var _lane_polys := []            # the lanes as short overlapping outlines: [Rect2, PackedVector2Array]
var ground := Callable()         # (Vector2) -> height of the land there; not set on flat ground. Supplied by whoever knows the land (v1.27)
var too_steep := 0               # how many spots along lanes were left empty for being too steep
var inland_spots := 0            # v1.168: how many spots were judged by the inland (steeper) limits
const BUCKET := 4.0


func _init() -> void:
	var f := FileAccess.open("res://data/plots.json", FileAccess.READ)
	cfg = JSON.parse_string(f.get_as_text())
	half_w = float(cfg.lane.width) * 0.5
	for p in saved:
		paths.append({"id": _next_id, "pts": (p.pts as Array).duplicate(), "closed": p.closed, "cart": bool(p.get("cart", false))})
		_next_id += 1


# ---------------------------------------------------------------- editing the paths

## `cart` (carts plan D1) = a cart road: a lane that never gets steps.
func add_path(pts: Array, closed := false, cart := false) -> void:
	if pts.size() < 2:
		return
	paths.append({"id": _next_id, "pts": pts.duplicate(), "closed": closed, "cart": cart})
	LastActs.did("%s drawn, %d points" % ["cart road" if cart else "road", pts.size()], pts[0])   # FR1
	_next_id += 1
	_save()


func remove_path(index: int) -> void:
	if index >= 0 and index < paths.size():
		LastActs.did("road deleted", paths[index].pts[0])
		paths.remove_at(index)
		_save()


## No lanes, and nothing kept of what was planned along them: as a plan just made (A3, v1.342).
func clear() -> void:
	paths.clear()
	_save()
	var new := Plots.new()
	for n in ["fronts", "keep_out", "joins", "lines", "houses", "zones", "fixed", "fill_for", "wedges", "strips", "_strips_put", "_strips_seen", "blocks", "_next_id", "_shifts", "_wins",
			"_rs_box", "_rs_shift", "_ox", "_oz", "_nx", "_nz", "_lane", "_lane_on", "_mark", "_buckets", "_tips", "_lane_polys", "_boxes",
			"_line_polys", "_line_cells", "_length", "_length_n", "_near_kept", "_enclosed", "_enclosed_of", "_laid", "too_steep", "inland_spots"]:
		set(n, new.get(n))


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
		saved.append({"pts": (p.pts as Array).duplicate(), "closed": p.closed, "cart": bool(p.get("cart", false))})


## The nearest point on any lane's centre line: {"path": index, "point": Vector2, "dist": d}.
## path is -1 if there are no lanes.
func nearest(q: Vector2) -> Dictionary:
	var best := {"path": -1, "point": q, "dist": 1e9}
	var boxed := _boxes.size() == lines.size()
	for i in lines.size():
		var pts: PackedVector2Array = lines[i].pts
		if boxed:                                              # v1.278: a lane wholly further off than the nearest so far
			var bx: Rect2 = _boxes[i]
			if q.distance_to(q.clamp(bx.position, bx.end)) > float(best.dist) + 0.01:
				continue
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
## v1.278: kept by its points: a road drawn or taken away leaves every other lane as it was.
static var _smoothed := {}
static func smooth(pts: Array, closed: bool, step: float) -> PackedVector2Array:
	var key := [pts.duplicate(), closed, step]
	if not _smoothed.has(key):
		if _smoothed.size() > 400:
			_smoothed.clear()
		_smoothed[key] = _smooth_work(pts, closed, step)
	return (_smoothed[key] as PackedVector2Array).duplicate()


static func _smooth_work(pts: Array, closed: bool, step: float) -> PackedVector2Array:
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

var _boxes := []                 # v1.278: per lane, the box round it
var _line_polys := {}            # v1.278: a lane's points -> its short outlines; its place on the raster -> the squares it covers
var _line_cells := {}
func _raster() -> void:
	_boxes = []
	for ln in lines:
		var bx := Rect2(ln.pts[0], Vector2.ZERO) if ln.pts.size() > 0 else Rect2()
		for q in ln.pts:
			bx = bx.expand(q)
		_boxes.append(bx)
	if _line_polys.size() > 300:
		_line_polys.clear()
	if _line_cells.size() > 300:
		_line_cells.clear()
	var lo := Vector2(1e9, 1e9)
	var hi := Vector2(-1e9, -1e9)
	_shifts = {}
	_rs_box = Rect2()
	_length = -1.0
	_wins = []
	var margin0: float = float(cfg.blocks.probe_max) + 3.0
	if isle_of.is_valid() and not lines.is_empty():
		var boxes := {}                                         # island -> the box round its lanes
		for ln in lines:
			for q in ln.pts:
				var k := int(isle_of.call(q))
				boxes[k] = Rect2(q, Vector2.ZERO) if not boxes.has(k) else (boxes[k] as Rect2).expand(q)
		if boxes.size() > 1:
			var keys := boxes.keys()
			keys.sort()
			var first: Rect2 = boxes[keys[0]]
			var at_x := first.position.x
			for k in keys:
				var bx: Rect2 = boxes[k]
				var sh := Vector2(at_x - bx.position.x, first.position.y - bx.position.y).snapped(Vector2(1, 1)) if k != keys[0] else Vector2.ZERO
				_shifts[k] = sh
				_wins.append([Rect2(bx.position + sh, bx.size).grow(margin0 + 1.0), sh])
				at_x = bx.end.x + sh.x + 2.0 * margin0 + 4.0
	_rs_box = Rect2()
	for ln in lines:
		for q in ln.pts:
			lo = lo.min(rs(q))
			hi = hi.max(rs(q))
	_lane = PackedInt32Array()
	_lane_on = PackedByteArray()
	_nx = 0
	_nz = 0
	_buckets = {}
	_near_kept = {}
	var laid_now := hash([lines, half_w, Terraces.version])                     # PLOT1: how far the paving before a wall reaches, and which kept strips lie free of the lanes, and which lane a stored plot has, hold until the lanes change
	if laid_now != _reach_of:
		_reach_of = laid_now
		_reach_kept = {}
		_free_kept = {}
		_lane_kept = {}
	_lane_polys = []
	if lines.is_empty():
		return
	for li in lines.size():
		var lp: PackedVector2Array = lines[li].pts
		for si in lp.size() - 1:
			var mid := (lp[si] + lp[si + 1]) * 0.5
			var bk := Vector2i(int(floor(mid.x / BUCKET)), int(floor(mid.y / BUCKET)))
			if not _buckets.has(bk):
				_buckets[bk] = PackedInt32Array()
			_buckets[bk].append(li)
			_buckets[bk].append(si)
		var pkey := [lp, half_w]
		if _line_polys.has(pkey):
			_lane_polys.append_array(_line_polys[pkey])
			continue
		var mine := []
		var at := 0
		while at < lp.size() - 1:
			var chunk := lp.slice(at, mini(at + 9, lp.size()))
			if chunk.size() >= 2:
				for op in Geometry2D.offset_polyline(chunk, half_w - 0.05, Geometry2D.JOIN_ROUND, Geometry2D.END_BUTT):
					if Geometry2D.is_polygon_clockwise(op):
						continue
					var bb := Rect2(op[0], Vector2.ZERO)
					for q in op:
						bb = bb.expand(q)
					mine.append([bb, op])
			at += 7
		_line_polys[[lp.duplicate(), half_w]] = mine
		_lane_polys.append_array(mine)
	var margin: float = float(cfg.blocks.probe_max) + 3.0
	_ox = lo.x - margin
	_oz = lo.y - margin
	_nx = int(ceil((hi.x - lo.x + margin * 2.0) / _cell))
	_nz = int(ceil((hi.y - lo.y + margin * 2.0) / _cell))
	_lane.resize(_nx * _nz)
	_lane_on.resize(_nx * _nz)
	var reach := int(ceil(half_w / _cell)) + 1
	var r2 := half_w * half_w
	for pi in lines.size():
		var bit := 1 << (pi % 30)
		var lp: PackedVector2Array = lines[pi].pts
		var ckey := [lp, _ox, _oz, _nx, _nz, _cell, half_w, rs(lp[0]) if lp.size() > 0 else Vector2.ZERO, rs(lp[lp.size() - 1]) if lp.size() > 0 else Vector2.ZERO]
		if not _line_cells.has(ckey):
			var seen := {}
			for q0 in lp:
				var q := rs(q0)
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
							seen[iz * _nx + ix] = true
			ckey[0] = lp.duplicate()
			_line_cells[ckey] = PackedInt32Array(seen.keys())
		for at in _line_cells[ckey]:
			_lane[at] |= bit
			_lane_on[at] = 1


## Which lanes cover this spot (0 = open ground). One bit per path.
func lane_at(p: Vector2) -> int:
	if not _shifts.is_empty():
		p = rs(p)
	var ix := int(floor((p.x - _ox) / _cell))
	var iz := int(floor((p.y - _oz) / _cell))
	if ix < 0 or iz < 0 or ix >= _nx or iz >= _nz:
		return 0
	return _lane[iz * _nx + ix]


func enclosed_at(p: Vector2) -> bool:
	if not _shifts.is_empty():
		p = rs(p)
	var ix := int(floor((p.x - _ox) / _cell))
	var iz := int(floor((p.y - _oz) / _cell))
	if ix < 0 or iz < 0 or ix >= _nx or iz >= _nz or _mark.size() == 0:
		return false
	return _mark[iz * _nx + ix] == 2


func path_bit(index: int) -> int:
	return 1 << (index % 30)


# ---------------------------------------------------------------- everything from the paths

func generate() -> void:
	var _fn := FreezeLog.now()
	_keep_rounds()
	too_steep = 0
	inland_spots = 0
	lines.clear()
	houses = []                                               # v1.310: new lists, not the old ones emptied: replan_plots, _zd_plan_zone and refresh
	wedges = []                                               # put the last ones aside while this runs, and must get them back whole
	strips = []
	_gaps = []
	_paved = []
	_strips_put = []
	_strips_seen = {}
	_tips.clear()
	blocks = 0
	var step: float = cfg.lane.sample_step
	for pi0 in paths.size():
		var p: Dictionary = paths[pi0]
		var closed: bool = p.closed and p.pts.size() > 2
		var pts: Array = p.pts
		if joins.has(pi0) and not closed:                     # v1.165: on to the piazza's corner
			pts = pts.duplicate()
			if (joins[pi0] as Dictionary).has(0):
				pts.push_front(joins[pi0][0])
			if (joins[pi0] as Dictionary).has(-1):
				pts.push_back(joins[pi0][-1])
		lines.append(_line(smooth(pts, closed, step), closed))
		lines[-1]["cart"] = bool(p.get("cart", false))          # carts plan D1
	_fn = FreezeLog.fine("plan: lanes", _fn)
	_raster()
	_fn = FreezeLog.fine("plan: raster", _fn)
	_put_fixed()
	_fn = FreezeLog.fine("plan: stored plots", _fn)
	var planning := not (zone_only and zones.is_empty()) and fill_for.is_empty()   # D2: with the switch on and no zone being planned, only the stored plots
	if planning:
		_wedge_houses()
	var face: Dictionary = zones[0].get("face", {}) if zone_only and not zones.is_empty() else {}
	for pi in lines.size():
		if not planning:
			break
		if want_line.is_valid() and not bool(want_line.call(lines[pi].pts)):
			continue                                          # P1: nobody asked for plots along this lane
		if zone_only and (not _line_near_zones(pi) or face.has("front") or face.has("line")):
			continue                                          # D2: a lane that does not reach the zone (or the zone faces another side)
		for side in [1.0, -1.0]:
			if face.has("lane") and (int(face.lane) != pi or float(face.side) != side):
				continue
			_strip(pi, side)
	if planning and not (face.has("lane") or face.has("line")):
		_front_strips(int(face.get("front", -1)))
	if planning and face.has("line"):
		_free_front(face.line)
	if planning and cfg.has("fill"):
		PlotRows.lay(self)                                    # Part B (v1.347): small gaps, ground that narrows, one line for the backs
	_fn = FreezeLog.fine("plan: rows", _fn)
	_pave_gaps()
	if planning and cfg.has("fill"):
		_stretch_backs()
	if (planning or not fill_for.is_empty()) and cfg.has("fill"):
		_fill_pockets()
	for h in houses:                                          # (notes for the rows only: not to be kept with the plots)
		h.erase("own")
		h.erase("lined")
	strips = wedges.duplicate()
	_fn = FreezeLog.fine("plan: backs and pockets", _fn)
	_faces()
	_fn = FreezeLog.fine("plan: faces", _fn)
	if yards_on:
		_yards()
	_fn = FreezeLog.fine("plan: yards", _fn)
	# a house on open-ended land that turns out to stand inside a closed block is an edge house
	for h in houses:
		if h.kind == "strip" and not h.has("pid") and enclosed_at(h.c + h.back * (float(h.d) * 0.5 + 1.0)):
			h.kind = "edge"


## R1 (v1.173, Adam: "Game should save existing houses"): the stored plots go on the plan first, exactly
## as they were stored: the same outline, front, facing and looks. Everything after this lays out only the
## ground they leave free (`_fits` keeps new plots off them) and never widens, stretches or re-fronts them.
## A stored plot's lane is looked up afresh (the nearest lane along its front), since lanes come and go; -1
## if it no longer has one.
func _put_fixed() -> void:
	for f in fixed:
		var h: Dictionary = (f as Dictionary).duplicate(true)
		var extra: Array = h.get("annexes", [])
		h.erase("annexes")
		put_strips(h.get("paving", []))
		h.erase("paving")
		if not bool(h.get("front", false)) and str(h.get("kind", "")) != "wedge" and int(h.get("path", -1)) >= 0:
			var at_m: Vector2 = h.m if h.has("m") else ((h.a as Vector2) + h.b) * 0.5
			if not _lane_kept.has(at_m):
				var n := nearest(at_m)
				_lane_kept[at_m] = int(n.path) if float(n.dist) < half_w + 2.5 else -1
			h["path"] = _lane_kept[at_m]
		h["fixed_plot"] = true                                # P1: a stored plot, kept whatever was asked
		houses.append(h)
		var at := houses.size() - 1
		for x in extra:
			var c: Dictionary = (x as Dictionary).duplicate(true)
			c["owner"] = at
			if h.has("pid"):                                      # v1.273: another island's suggested plot, kept as it was (F4), has none
				c["of_pid"] = h.pid
			houses.append(c)


## A7 (v1.344): strips of paving that were kept (with a stored plot, or with a drawn zone) go on the plan as they were, each once, but not where
## a lane or a building has come since.
func put_strips(list: Array) -> void:
	for w in list:
		var key := hash(w)
		if _strips_seen.has(key):
			continue
		_strips_seen[key] = true
		var c: Vector2 = ((w[0] as Vector2) + w[1] + w[2] + w[3]) * 0.25
		var free: bool = _free_kept.get(c, true)
		if not _free_kept.has(c):
			free = lane_dist(c) >= half_w - 0.1
			if not free:                                          # B4 (v1.351): near the middle line, but past the flat end of a lane: no lane lies there
				free = true
				for q in _lane_polys:
					free = free and not ((q[0] as Rect2).has_point(c) and _inside(q[1], c))
			if _free_kept.size() > 40000:
				_free_kept.clear()
			_free_kept[c] = free
		for ko in keep_out:
			free = free and not _inside(ko, c)
		if free:
			wedges.append(w)
			_strips_put.append(w)


## A7: which plots of a list a strip of paving belongs to: every one it lies against (a piece added to a house counts as that house), or the
## nearest one when it lies against none (the middle of a paved leftover). Their places in the list.
static func strip_by(w: Array, list: Array) -> Array:
	var c: Vector2 = ((w[0] as Vector2) + w[1] + w[2] + w[3]) * 0.25
	var r := 0.0
	for q in w:
		r = maxf(r, c.distance_to(q))
	var out := []
	var near := -1
	var nd := INF
	for i in list.size():
		var h: Dictionary = list[i]
		if c.distance_to(h.c) - float(h.r) - r > 6.0 or bool(h.get("bare", false)):
			continue
		var gap := _gap(w, h.poly)
		var own := int(h.owner) if str(h.get("kind", "")) == "annex" and h.has("owner") else i
		if gap < 0.3 and not out.has(own):
			out.append(own)
		if gap < nd:
			nd = gap
			near = own
	return out if not out.is_empty() or near < 0 else [near]


## The distance between two outlines (0 when they lap over each other).
static func _gap(a: Array, b: Array) -> float:
	var best := INF
	for two in [[a, b], [b, a]]:
		var other: Array = two[1]
		for p in two[0]:
			if _inside(other, p):
				return 0.0
			for e in other.size():
				best = minf(best, Geometry2D.get_closest_point_to_segment(p, other[e], other[(e + 1) % other.size()]).distance_to(p))
	return best


## v1.169 (Adam, issue 5): plots round a piazza, as along a lane. Each run of a piazza's edges that is not
## open is a frontage: a line `front_gap` metres out from the edge, its corners mitred, along which a strip
## of plots is laid on the outer side only, exactly as along one side of a lane (the same widths, depths,
## shared walls and slope rules). The lines are taken away again afterwards (they are not lanes); their
## houses keep "front": true and path -1.
func _front_strips(only := -1) -> void:
	var n_lanes := lines.size()
	var first_new := houses.size()
	var step: float = cfg.lane.sample_step
	for fi in fronts.size():
		var fr: Dictionary = fronts[fi]
		if only >= 0 and fi != only:
			continue                                         # D2: the zone faces this piazza edge only
		if zone_only and not _poly_near_zones(fr.poly, 12.0):
			continue
		if plan_isle >= 0 and isle_of.is_valid() and int(isle_of.call((fr.poly as Array)[0])) != plan_isle:
			continue                                         # F4: another island's piazza: its plots were kept
		var poly: PackedVector2Array = fr.poly
		var open: Array = fr.get("open", [])
		var n := poly.size()
		if n < 3:
			continue
		var sh := []                                         # each edge pushed out to where the line runs
		for i in n:
			var a: Vector2 = poly[i]
			var b: Vector2 = poly[(i + 1) % n]
			var o := Vector2((b - a).y, -(b - a).x).normalized()   # outward for a counter-clockwise outline
			var g := front_gap - half_w                           # the strip's fronts stand half a lane out from its line
			sh.append([a + o * g, b + o * g])
		var joint := func(i: int) -> Vector2:                     # where edge i-1 and edge i meet, pushed out
			var e0: Array = sh[(i - 1 + n) % n]
			var e1: Array = sh[i]
			var hit = Geometry2D.line_intersects_line(e0[0], (e0[1] as Vector2) - e0[0], e1[0], (e1[1] as Vector2) - e1[0])
			return hit if hit != null else (e1[0] as Vector2)
		var closed := not open.has(true)
		var runs := []
		if closed:
			var ring := []
			for i in n:
				ring.append(joint.call(i))
			ring.append(ring[0])
			runs.append([ring, true])
		else:
			var start := open.find(true)
			var run := []
			for k in range(1, n + 1):
				var i := (start + k) % n
				if bool(open[i]):
					if not run.is_empty():
						run.append(sh[(i - 1 + n) % n][1])
						runs.append([run, false])
					run = []
					continue
				run.append(sh[i][0] if run.is_empty() else joint.call(i))
			if not run.is_empty():
				run.append(sh[(start - 1 + n) % n][1])
				runs.append([run, false])
		for r in runs:
			var pts := PackedVector2Array(r[0])
			if pts.size() < 2:
				continue
			lines.append(_line(_resample(pts, step), bool(r[1])))
			_strip(lines.size() - 1, -1.0)                       # the left of a counter-clockwise outline is inside: plots on the other side
	for i in range(first_new, houses.size()):
		houses[i]["front"] = true
		houses[i]["path"] = -1
	lines.resize(n_lanes)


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
	if zone_only and not in_zones(poly):
		return false                                         # D2: only inside a drawn zone
	# V3: the quickest questions first (a yes to all of them is needed, so their order changes nothing): the houses round it, what is kept free, the lanes
	var c: Vector2 = h.c
	var own_r := float(h.r)
	var small := []
	for q in poly:
		small.append((q as Vector2) + (c - q).normalized() * 0.12)
	for i in houses.size():
		if i == ignore:
			continue
		var o: Dictionary = houses[i]
		if c.distance_to(o.c) > own_r + float(o.r):
			continue
		if _overlap(small, o.poly):
			return false
	for i in keep_out.size():                                # v1.169: never on a piazza (the whole plot, as the game checks it)
		if c.distance_to(_rounds[i][0]) <= own_r + float(_rounds[i][1]) and _overlap(poly, keep_out[i]):
			return false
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
	return true


## V3: a circle round each piece of ground that is kept free, so that most of them need not be looked at. Made at the beginning of each plan.
var _rounds := []
func _keep_rounds() -> void:
	_rounds = []
	for ko in keep_out:
		var m := Vector2.ZERO
		for q in ko:
			m += q
		m /= maxf(1.0, ko.size())
		var r := 0.0
		for q in ko:
			r = maxf(r, m.distance_to(q))
		_rounds.append([m, r + 0.01])


## D2 (plot drawing): does this outline lie inside one of the zones being planned? Its corners and the
## middles of its sides, each pulled zone_slack metres in towards its middle, must be inside the zone's
## ground, and the outline through them must be clear of the things standing in it (A6, v1.343: before, the whole
## outline had to be, so a house at the rim of a hole had less room than one at the zone's edge).
func in_zones(poly: Array) -> bool:
	var c := Vector2.ZERO
	for q in poly:
		c += q
	c /= float(poly.size())
	var tests := []
	var n := poly.size()
	for i in n:
		var a: Vector2 = poly[i]
		var b: Vector2 = poly[(i + 1) % n]
		tests.append(a + (c - a).normalized() * minf(zone_slack, a.distance_to(c) * 0.5))
		var m := (a + b) * 0.5
		tests.append(m + (c - m).normalized() * minf(zone_slack, m.distance_to(c) * 0.5))
	var pulled_in := PackedVector2Array(tests)
	for z in zones:
		var zp: PackedVector2Array = z.poly
		var ok := true
		for q in tests:
			if not Geometry2D.is_point_in_polygon(q, zp):
				ok = false
				break
		if ok:
			for hole in z.get("holes", []):
				if not Geometry2D.intersect_polygons(pulled_in, hole).is_empty():
					ok = false
					break
		if ok:
			return true
	return false


## D2: does lane `pi` come near enough a zone for a plot of it to reach in?
func _line_near_zones(pi: int) -> bool:
	return _poly_near_zones(lines[pi].pts, float(cfg.house.depth_to) + half_w + 3.0)


func _poly_near_zones(pts, grow: float) -> bool:
	for z in zones:
		var zp: PackedVector2Array = z.poly
		var bb := Rect2(zp[0], Vector2.ZERO)
		for q in zp:
			bb = bb.expand(q)
		bb = bb.grow(grow)
		for q in pts:
			if bb.has_point(q):
				return true
	return false


## D4 (plot drawing): a zone with no lane faces one of its own sides: that side is a front line, as a piazza
## edge is. `front`: where the fronts go (on the zone's edge). The line is laid half a lane out from it, and
## a strip of plots along it on the zone's side; its houses keep "front": true, "free": true and path -1.
func _free_front(front) -> void:
	var f := PackedVector2Array(front)
	if f.size() < 2 or zones.is_empty():
		return
	var n_lanes := lines.size()
	var first_new := houses.size()
	var step: float = cfg.lane.sample_step
	var ln := _line(_resample(f, step), false)
	var pts: PackedVector2Array = ln.pts
	var mid := pts.size() / 2
	var zp: PackedVector2Array = zones[0].poly
	var side := 1.0 if Geometry2D.is_point_in_polygon(pts[mid] + ln.nrm[mid] * 1.0, zp) else -1.0
	var moved := PackedVector2Array()
	for i in pts.size():
		moved.append(pts[i] - ln.nrm[i] * side * half_w)
	lines.append(_line(moved, false))
	_strip(lines.size() - 1, side)
	for i in range(first_new, houses.size()):
		houses[i]["front"] = true
		houses[i]["free"] = true
		houses[i]["path"] = -1
	lines.resize(n_lanes)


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
		# steepness (v1.27): steeper land gets narrower, shallower houses; a lane that climbs along
		# the front keeps the front short; land that is too steep gets no house at all
		var steep := 0.0
		if ground.is_valid() and cfg.has("slope"):
			var S: Dictionary = cfg.slope
			var out_v: Vector2 = away.call(s)
			var c := a + out_v * 4.0
			var gx: float = (float(ground.call(c + Vector2(2, 0))) - float(ground.call(c - Vector2(2, 0)))) / 4.0
			var gz: float = (float(ground.call(c + Vector2(0, 2))) - float(ground.call(c - Vector2(0, 2)))) / 4.0
			var grade := Vector2(gx, gz).length()
			var lim_too := float(S.too_steep)                       # Adam, 14 Dec (v1.168): the shore keeps these; inland may be steeper
			var lim_steep := float(S.steep)
			var IL: Dictionary = S.get("inland", {})
			if not IL.is_empty() and float(ground.call(a)) > float(IL.get("from_height", 6.0)):
				lim_too = float(IL.get("too_steep", lim_too))
				lim_steep = float(IL.get("steep", lim_steep))
				inland_spots += 1
			if grade > lim_too:
				too_steep += 1
				s += 0.5
				continue
			steep = clampf((grade - float(S.gentle)) / maxf(lim_steep - float(S.gentle), 0.001), 0.0, 1.0)
			var tang := Vector2(-out_v.y, out_v.x)
			var along := absf(float(ground.call(a + tang * 3.0)) - float(ground.call(a - tang * 3.0))) / 6.0
			w0 *= lerpf(1.0, float(S.width_scale), steep)
			if along > 0.02:
				w0 = minf(w0, float(S.front_rise) / along)
			w0 = maxf(w0, w_min)
			d0 = maxf(d_min, d0 * lerpf(1.0, float(S.depth_scale), steep))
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
						h["own"] = d0                         # B4: the depth it would have by itself
						h["joined"] = joined and na == houses[last].nb
						h["seed"] = rng.randi() % 100000
						h["floors"] = int(_pick(H.floors, rng.randf()))
						if w < 5.0 and h.floors < 4 and rng.randf() < 0.5:
							h.floors += 1                       # narrow houses tend to be tall
						if steep > 0.25 and steep < 0.7 and h.floors < 5 and rng.randf() < float(cfg.slope.taller_chance):
							h.floors += 1                       # moderate slopes suit tall narrow houses
							h["taller"] = true                  # N2: so a test can count the houses a slope made a floor taller
						elif steep >= 0.7:
							h.floors = mini(h.floors, int(cfg.slope.steep_floors_max))   # steep slopes suit small ones
						h["steep"] = steep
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
		_gaps.append([h1, h2])


## The gaps between neighbours in a row that do not share a wall are paved, as the houses stand once their rows are tidied (B1, v1.347).
func _pave_gaps() -> void:
	for two in _gaps:
		var h1: Dictionary = two[0]
		var h2: Dictionary = two[1]
		if not h1.has("gone") and not h2.has("gone") and not bool(h2.joined):
			wedges.append([h1.poly[1], h2.poly[0], (h2.poly as Array)[-1], h1.poly[2]])
	_gaps = []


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
					_corner_at(j, tp, (qp[m2] - qp[best]).normalized(), seen)
	if PlotRows.on(self, "corners"):                          # B2 (v1.348): and where two lanes cross
		for i in lines.size():
			for q in range(i + 1, lines.size()):
				for x in crossings(lines[i].pts, lines[q].pts):
					for u in _arms(lines[i], x[0], x[1], arm):
						for v in _arms(lines[q], x[0], x[2], arm):
							_corner_at(x[0], u, v, seen)


## The way a lane runs from a spot on it (after its sample `m`), one direction for each end that goes on for long enough.
func _arms(ln: Dictionary, at: Vector2, m: int, arm: int) -> Array:
	var pts: PackedVector2Array = ln.pts
	var n := pts.size()
	var out := []
	for k in [m - arm, m + arm + 1]:
		if bool(ln.closed):
			k = posmod(k, n)
		if k >= 0 and k < n:
			out.append((pts[k] - at).normalized())
	return out


## Where two lines cross: [the spot, the sample of the first before it, the sample of the second before it].
static func crossings(p: PackedVector2Array, q: PackedVector2Array) -> Array:
	var out := []
	const SKIP := 16                                          # 8 m at a time: only pieces that come close to each other are looked at
	for i0 in range(0, p.size() - 1, SKIP):
		var i1 := mini(i0 + SKIP, p.size() - 1)
		var a := (p[i0] + p[i1]) * 0.5
		for j0 in range(0, q.size() - 1, SKIP):
			var j1 := mini(j0 + SKIP, q.size() - 1)
			if a.distance_to((q[j0] + q[j1]) * 0.5) > SKIP * 0.6:
				continue
			for i in range(i0, i1):
				for j in range(j0, j1):
					var x = Geometry2D.segment_intersects_segment(p[i], p[i + 1], q[j], q[j + 1])
					if x != null and (out.is_empty() or (out[-1][0] as Vector2).distance_to(x) > 0.3):
						out.append([x, i, j])
	return out


## A corner house between two lanes that leave one spot, if the angle between them is one for it.
func _corner_at(j: Vector2, tp: Vector2, tq: Vector2, seen: Dictionary) -> void:
	var W: Dictionary = cfg.wedge
	var theta := absf(tp.angle_to(tq))
	if theta < deg_to_rad(float(W.angle_min)) or theta > deg_to_rad(float(W.angle_max)):
		return
	var angs := [roundi(rad_to_deg(tp.angle()) / 4.0), roundi(rad_to_deg(tq.angle()) / 4.0)]
	angs.sort()
	var key := "%d,%d,%d,%d" % [roundi(j.x), roundi(j.y), angs[0], angs[1]]
	if seen.has(key):
		return
	seen[key] = true
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([roundi(j.x * 2.0), roundi(j.y * 2.0), angs[0], angs[1]])
	if rng.randf() > float(W.chance):
		return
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
	if zone_only and not in_zones(poly):
		return                                                    # D2: only inside a drawn zone
	wedges.append([x, n1, n2, n2])                                # the tip left in front of the nose is paved
	_tips.append([x, n1, n2])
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
	var by_spot := {}                                         # V3: 4 m squares -> the houses whose circle reaches into them, so that a spot is held against those only
	for j in houses.size():
		if houses[j].has("bare"):
			continue
		var hc: Vector2 = houses[j].c
		var hr := float(houses[j].r)
		for ix in range(floori((hc.x - hr) / 4.0), floori((hc.x + hr) / 4.0) + 1):
			for iz in range(floori((hc.y - hr) / 4.0), floori((hc.y + hr) / 4.0) + 1):
				var k := Vector2i(ix, iz)
				if not by_spot.has(k):
					by_spot[k] = []
				by_spot[k].append(j)
	var some := zone_only and not zones.is_empty() and not Pace.old   # V3: a drawn shape is being planned: only its new houses are taken from this plan
	for i in houses.size():
		var h: Dictionary = houses[i]
		if some and (h.has("pid") or h.has("of_pid") or bool(h.get("fixed_plot", false))) and h.has("key"):
			continue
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
				for j: int in by_spot.get(Vector2i(floori(probe.x / 4.0), floori(probe.y / 4.0)), []):
					if j != i and probe.distance_to(houses[j].c) < float(houses[j].r) and _inside(houses[j].poly, probe):
						hits += 1
						break
			# A4 (v1.188, Adam): the wall opposite the front is the back. A lane drawn behind it later never makes
			# it a front: no paving, no second door. Only a plot planned to run through from lane to lane
			# (kind "through") has a front on both lanes. Side walls are as before.
			var is_back := e >= 2 and e <= cnt - 2 and str(h.kind) != "through"
			if hits >= 2:
				faces.append("party")
			elif lanes >= 2 and is_back:
				faces.append("back")
			elif h.has("cottage"):                                # v1.217: no second front and no paving
				faces.append("side")
			elif lanes >= 2:
				faces.append("lane")
				if cfg.has("fill"):
					_apron(p, q, out, i)
				if e != 2 and not wedge:
					walls[e] = {"door": false}                 # a second front, but one door is enough
			else:
				faces.append("back" if (e == 2 and cnt == 4) else "side")
		if wedge:
			walls[0] = {"balcony": {1: [0]}, "door": true}       # the nose: a door, and a balcony over it
		if cfg.has("fill") and not h.has("cottage"):
			_apron(poly[0], poly[1], n, i)
		if h.kind == "annex":
			walls[0] = {"door": false}                           # an added piece is entered from its house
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
		if h.kind in ["infill", "annex"] or (not wedge and cnt != 4):
			var ev := []                                         # an odd-shaped plot: eaves on every wall that is open
			for k in cnt:
				if faces[k] != "party":
					ev.append(k)
			h["eaves"] = ev if not ev.is_empty() else [0]
		key += str(h.floors)
		for k in range(1, cnt):
			key += faces[k].left(1)
		h["key"] = key + "," + str(h.seed)


## The ground enclosed by lanes: flood the open ground in from the edge of the raster; whatever
## the flood cannot reach is inside a closed block.
func _yards() -> void:
	_laid += 1
	_mark = PackedByteArray()
	if _nx == 0:
		return
	# v1.274: worked out in whole runs of open squares along each row, joined where they touch the row before, instead of
	# one square at a time: the same ground, many times quicker
	var r_from := PackedInt32Array()                          # each run: its first square, the one after its last ...
	var r_to := PackedInt32Array()
	var boss := PackedInt32Array()                            # ... and the run it is joined to
	var first := PackedInt32Array()                           # each row's first run
	for iz in _nz:
		first.append(r_from.size())
		var row := _lane_on.slice(iz * _nx, (iz + 1) * _nx)
		var at := 0
		while at < _nx:
			var s0 := row.find(0, at)
			if s0 < 0:
				break
			var s1 := row.find(1, s0)
			if s1 < 0:
				s1 = _nx
			boss.append(r_from.size())
			r_from.append(s0)
			r_to.append(s1)
			at = s1
	first.append(r_from.size())
	var n := r_from.size()
	boss.append(n)                                            # the last one is the open ground outside
	for iz in _nz:
		var up := first[iz - 1] if iz > 0 else 0
		for r in range(first[iz], first[iz + 1]):
			if iz == 0 or iz == _nz - 1 or r_from[r] == 0 or r_to[r] == _nx:
				_join(boss, r, n)
			if iz == 0:
				continue
			while up < first[iz] and r_to[up] <= r_from[r]:
				up += 1
			var u := up
			while u < first[iz] and r_from[u] < r_to[r]:
				_join(boss, r, u)
				u += 1
	var outside := _boss(boss, n)
	var cells := {}                                           # each enclosed piece of ground: its squares
	var held := PackedByteArray()                             # run -> enclosed?
	held.resize(n)
	var mark := PackedByteArray()
	mark.resize(_nx * _nz)                                    # 2 enclosed (the rest is left at 0)
	for iz in _nz:
		for r in range(first[iz], first[iz + 1]):
			var b := _boss(boss, r)
			if b == outside:
				continue
			held[r] = 1
			cells[b] = int(cells.get(b, 0)) + r_to[r] - r_from[r]
			for ix in range(iz * _nx + r_from[r], iz * _nx + r_to[r]):
				mark[ix] = 2
	for b in cells:                                           # count the separate blocks (ignoring specks under 6 square metres)
		if int(cells[b]) * _cell * _cell >= 6.0:
			blocks += 1
	_mark = mark


static func _boss(b: PackedInt32Array, i: int) -> int:
	while b[i] != i:
		b[i] = b[b[i]]
		i = b[i]
	return i


static func _join(b: PackedInt32Array, i: int, j: int) -> void:
	var p := _boss(b, i)
	var q := _boss(b, j)
	if p != q:
		b[p] = q


## v1.274: the metres of lane there are (as summary().length), added up once for each laying of the lanes.
var _length := -1.0
var _length_n := -1
func lane_length() -> float:
	if _length < 0.0 or _length_n != lines.size():
		_length = 0.0
		_length_n = lines.size()
		for ln in lines:
			var cum: PackedFloat32Array = ln.cum
			if cum.size() > 0:
				_length += cum[cum.size() - 1]
	return _length


## A short account for the screen: how many of what.
func summary() -> Dictionary:
	var out := {"paths": paths.size(), "houses": houses.size(), "blocks": blocks,
		"strip": 0, "through": 0, "pair": 0, "edge": 0, "cut": 0, "wedge": 0, "infill": 0, "annex": 0,
		"stretched": 0, "length": 0.0}
	for h in houses:
		out[h.kind] += 1
		if h.get("stretched", false):
			out.stretched += 1
	for ln in lines:
		var cum: PackedFloat32Array = ln.cum
		if cum.size() > 0:
			out.length += cum[cum.size() - 1]
	return out


# ---------------------------------------------------------------- filling the gaps (v1.20)
#
# After the rows are laid out, land is still wasted wherever a simple plot (front, two side
# walls, back parallel to the front) does not fit: behind houses between two lanes, in the nose
# of a junction, inside tight loops. Three things take it up (numbers: plots.json -> fill):
#   1. _stretch_backs   a house's back corners run on along its side walls when there is a lane
#                       or another house close behind to meet, so backs can slant
#   2. _fill_pockets    small hemmed-in leftovers become a piece added to the house beside them
#                       ("annex": same colours, built as its own little block), larger ones on a
#                       lane become a new plot ("infill"), thin ones are paved
#   3. _apron           paving from every wall that faces a lane out to the lane itself

## Distance from a spot to the nearest lane centre line (99 if none within about 4 m).
func lane_dist(p: Vector2) -> float:
	var best := 99.0
	var bx := int(floor(p.x / BUCKET))
	var bz := int(floor(p.y / BUCKET))
	for dz in [-1, 0, 1]:
		for dx in [-1, 0, 1]:
			var arr = _buckets.get(Vector2i(bx + dx, bz + dz))
			if arr == null:
				continue
			var k := 0
			while k < arr.size():
				var lp: PackedVector2Array = lines[arr[k]].pts
				var si: int = arr[k + 1]
				best = minf(best, Geometry2D.get_closest_point_to_segment(p, lp[si], lp[si + 1]).distance_to(p))
				k += 2
	return best


## Part B: does an outline lie over a lane? Looked at every 0.75 m, `inside` metres in from its walls.
func lane_on_it(poly: Array, inside: float) -> bool:
	var c := _centre(poly)
	var small := []
	for q in poly:
		small.append((q as Vector2) + (c - q).normalized() * minf(inside * 1.3, c.distance_to(q) * 0.5))
	var lo: Vector2 = small[0]
	var hi: Vector2 = small[0]
	for q in small:
		lo = lo.min(q)
		hi = hi.max(q)
		if lane_at(q) != 0:
			return true
	var gx := lo.x
	while gx <= hi.x:
		var gz := lo.y
		while gz <= hi.y:
			var g := Vector2(gx, gz)
			if lane_at(g) != 0 and _inside(small, g):
				return true
			gz += 0.75
		gx += 0.75
	return false


## Part B: the lanes near a spot as short four-sided bits, about 2 m each, without inward corners.
func lane_bits(c: Vector2, r: float) -> Array:
	var out := []
	for ln in lines:
		var lp: PackedVector2Array = ln.pts
		var nr: PackedVector2Array = ln.nrm
		var i := 0
		while i < lp.size() - 1:
			var j := mini(i + 4, lp.size() - 1)
			if c.distance_to(lp[i]) < r + half_w + 2.5:
				out.append([lp[i] + nr[i] * half_w, lp[j] + nr[j] * half_w, lp[j] - nr[j] * half_w, lp[i] - nr[i] * half_w])
			i = j
	return out


## The lane sample nearest a spot: [line, index, distance] ([-1, 0, 99] if none within about 6 m).
var _reach_of := 0               # PLOT1: the lanes that the three below hold for
var _reach_kept := {}            # [a wall's two ends, the way out] -> how far its paving reaches (_apron); empty = the plain strip
var _lane_kept := {}             # the middle of a stored plot's front -> its lane (_put_fixed)
var _free_kept := {}             # the middle of a kept strip of paving -> no lane lies there (put_strips)
var _near_kept := {}             # v1.274: what it found, until the lanes are laid again (the same paving corners ask at every redraw)
func nearest_sample(p: Vector2) -> Array:
	if _near_kept.has(p):
		return _near_kept[p]
	var line := -1                                            # V10 (25 Dec 2026): a lane's points are fetched once, not for each of them: the same answer in half the time
	var at := 0
	var near := 99.0
	var held := -1
	var lp := PackedVector2Array()
	var bx := int(floor(p.x / BUCKET))
	var bz := int(floor(p.y / BUCKET))
	for dz in [-1, 0, 1]:
		for dx in [-1, 0, 1]:
			var there := Vector2i(bx + dx, bz + dz)
			if not _buckets.has(there):
				continue
			var arr: PackedInt32Array = _buckets[there]
			for k in range(0, arr.size(), 2):
				if arr[k] != held:
					held = arr[k]
					lp = lines[held].pts
				var d := p.distance_to(lp[arr[k + 1]])
				if d < near:
					line = held
					at = arr[k + 1]
					near = d
	var best := [line, at, near]
	if _near_kept.size() > 80000:
		_near_kept.clear()
	_near_kept[p] = best
	return best


## v1.274: the squares enclosed by lanes, looked for a metre apart over the whole raster (YardLife's wells): the list is
## made once for each laying of the lanes, not at every redraw.
var _enclosed := []
var _enclosed_of := -1
var _laid := 0                   # counts up each time _yards() marks the ground
func enclosed_spots() -> Array:
	if _enclosed_of != _laid:
		_enclosed_of = _laid
		_enclosed = []
		var z := _oz + 1.0
		while z < _oz + _nz * _cell:
			var row := int(floor((z - _oz) / _cell))              # v1.278: a row with no enclosed square in it, or beside it, has nothing to find
			var any := false
			for r in range(maxi(0, row - 1), mini(_nz, row + 2)):
				any = any or (_mark.size() > 0 and _mark.slice(r * _nx, (r + 1) * _nx).has(2))
			if not any:
				z += 1.0
				continue
			var x := _ox + 1.0
			while x < _ox + _nx * _cell:
				var sq := row * _nx + clampi(int(floor((x - _ox) / _cell)), 1, _nx - 2)
				if _mark[sq] != 2 and _mark[sq - 1] != 2 and _mark[sq + 1] != 2 and (row == 0 or _mark[sq - _nx] != 2) and (row >= _nz - 1 or _mark[sq + _nx] != 2):
					x += 1.0
					continue
				var p := ws(Vector2(x, z))
				if enclosed_at(p):
					_enclosed.append(p)
				x += 1.0
			z += 1.0
	return _enclosed


static func _area(poly: Array) -> float:
	var a := 0.0
	var n := poly.size()
	for i in n:
		a += (poly[i] as Vector2).cross(poly[(i + 1) % n])
	return absf(a) * 0.5


static func _centre(poly: Array) -> Vector2:
	var c := Vector2.ZERO
	for q in poly:
		c += q
	return c / poly.size()


## Smallest corner angle (degrees) of a shape, or -1 if it is not convex.
static func _min_corner(poly: Array) -> float:
	var n := poly.size()
	var sgn := 0.0
	var best := 180.0
	for i in n:
		var a: Vector2 = poly[(i - 1 + n) % n]
		var b: Vector2 = poly[i]
		var c: Vector2 = poly[(i + 1) % n]
		var cr := (b - a).cross(c - b)
		if absf(cr) > 1e-6:
			if sgn == 0.0:
				sgn = signf(cr)
			elif signf(cr) != sgn:
				return -1.0
		best = minf(best, absf(rad_to_deg((a - b).angle_to(c - b))))
	return best


## Is this shape clear of the lanes and of every other house? `ignore` is the house it belongs to.
func _clear(poly: Array, ignore: int) -> bool:
	var n := poly.size()
	var c := _centre(poly)
	var r := 0.0
	var small := []
	for q in poly:
		r = maxf(r, c.distance_to(q))
		small.append((q as Vector2) + (c - q).normalized() * 0.12)
	for e in n:
		var p: Vector2 = small[e]
		var q: Vector2 = small[(e + 1) % n]
		var m := maxi(2, int(ceil(p.distance_to(q) / 0.5)))
		for k in m + 1:
			if lane_dist(p.lerp(q, float(k) / m)) < half_w - 0.06:
				return false
	var lo := Vector2(1e9, 1e9)
	var hi := Vector2(-1e9, -1e9)
	for q in small:
		lo = lo.min(q)
		hi = hi.max(q)
	var gx := lo.x
	while gx <= hi.x:
		var gz := lo.y
		while gz <= hi.y:
			var g := Vector2(gx, gz)
			if lane_at(g) != 0 and _inside(small, g) and lane_dist(g) < half_w - 0.3:
				return false
			gz += 0.75
		gx += 0.75
	for i in houses.size():
		if i == ignore:
			continue
		var o: Dictionary = houses[i]
		if c.distance_to(o.c) > r + float(o.r):
			continue
		if _overlap(small, o.poly):
			return false
	return true


## How far a line running on from `o` in direction `u` goes before it meets a lane (within
## reach_lane) or another house (within reach_house). 0 if it meets neither.
func _ray_reach(o: Vector2, u: Vector2, ignore: int, reach_lane: float, reach_house: float) -> float:
	var best := 0.0
	var t := 0.1
	while t <= reach_lane:
		if lane_dist(o + u * t) < half_w:
			var lo := maxf(t - 0.25, 0.0)
			var hi := t
			for k in 6:
				var mid := (lo + hi) * 0.5
				if lane_dist(o + u * mid) < half_w:
					hi = mid
				else:
					lo = mid
			best = lo
			break
		t += 0.25
	var a := o + u * 0.1
	var b := o + u * reach_house
	for i in houses.size():
		if i == ignore:
			continue
		var h: Dictionary = houses[i]
		if o.distance_to(h.c) > float(h.r) + reach_house:
			continue
		var poly: Array = h.poly
		for e in poly.size():
			var x = Geometry2D.segment_intersects_segment(a, b, poly[e], poly[(e + 1) % poly.size()])
			if x != null:
				var d: float = o.distance_to(x)
				if best == 0.0 or d < best:
					best = d
	return best


func _set_shape(h: Dictionary, poly: Array) -> void:
	h.poly = poly
	var c := _centre(poly)
	var r := 0.0
	for q in poly:
		r = maxf(r, c.distance_to(q))
	h.c = c
	h.r = r
	var d := 0.0
	for q in poly:
		d = maxf(d, ((q as Vector2) - (h.a as Vector2)).dot(h.back))
	h.d = d


func _stretch_backs() -> void:
	var F: Dictionary = cfg.fill
	var reach_lane: float = F.reach_lane
	var reach_house: float = F.reach_house
	var min_corner: float = F.min_corner
	var step := 0.25
	var base := []
	var dirs := []
	var want := []
	var grown := []
	for i in houses.size():
		var h: Dictionary = houses[i]
		var poly: Array = h.poly
		base.append(poly.duplicate())
		grown.append([0.0, 0.0])
		if h.kind == "wedge" or poly.size() != 4 or h.has("pid") or h.has("of_pid") or h.has("lined"):   # R1: a stored plot keeps its outline; B4: these stand on their line
			dirs.append([])
			want.append([0.0, 0.0])
			continue
		var d2 := []
		var w2 := []
		for k in 2:
			var f: Vector2 = poly[k]
			var r: Vector2 = poly[3 - k]
			var other: Vector2 = poly[2 + k]
			var u := (r - f).normalized()
			d2.append(u)
			w2.append(_ray_reach(r + (other - r).normalized() * 0.08, u, i, reach_lane, reach_house))
		dirs.append(d2)
		want.append(w2)
	for pass_i in int(reach_lane / step) + 3:
		var any := false
		for i in houses.size():
			for k in 2:
				if grown[i][k] >= want[i][k] - 1e-4:
					continue
				var g: Array = grown[i].duplicate()
				g[k] = minf(want[i][k], g[k] + step)
				var b0: Array = base[i]
				var cand := [b0[0], b0[1], (b0[2] as Vector2) + (dirs[i][1] as Vector2) * g[1], (b0[3] as Vector2) + (dirs[i][0] as Vector2) * g[0]]
				if _min_corner(cand) >= min_corner and _clear(cand, i) and (not zone_only or in_zones(cand)):
					grown[i] = g
					_set_shape(houses[i], cand)
					houses[i]["stretched"] = true
					any = true
				else:
					want[i][k] = grown[i][k]
		if not any:
			break


## Paving from a wall that faces a lane out to the lane. The part that would lie under the lane
## is cut away, so the two surfaces never flicker against each other.
func _apron(p: Vector2, q: Vector2, out: Vector2, own := -1) -> void:
	var depth: float = cfg.fill.apron
	var reach: float = float(cfg.fill.get("apron_max", 4.0))
	if reach > depth:
		var wall := [p, q, out]
		if _reach_kept.has(wall):                             # PLOT1: this wall was asked for since the lanes were laid
			var was: PackedVector2Array = _reach_kept[wall]
			if was.is_empty():
				_apron_piece(PackedVector2Array([p, q, q + out * depth, p + out * depth]), -2)
			for k in was.size() - 1:
				_apron_piece(PackedVector2Array([p.lerp(q, float(k) / (was.size() - 1)), p.lerp(q, float(k + 1) / (was.size() - 1)), was[k + 1], was[k]]), own)
			return
		# R7: out from the wall until the lane is met, so a front the lane bends away from has no bare ground
		# before it; a spot with no lane within `apron_max` keeps the plain apron
		var n := maxi(2, int(ceil(p.distance_to(q) / 0.5)))
		var far := PackedVector2Array()
		var far_out := false
		for k in n + 1:
			var at := p.lerp(q, float(k) / n)
			var d := depth
			var wall_at := Terraces.wall_from(at, out, reach + 0.6)      # LEVELS: it stops before a terrace's wall, and no road beyond that is reached
			var t := 0.2
			while t <= minf(reach, wall_at):
				if lane_dist(at + out * t) <= half_w:
					d = maxf(depth, t + 0.5)                     # a little into the lane; the lane's own outline trims it below
					break
				t += 0.2
			if Terraces.some:
				d = minf(d, maxf(0.05, wall_at - float(Terraces.cfg.levels.apron)))
			far_out = far_out or absf(d - depth) > 0.01
			far.append(at + out * d)
		if _reach_kept.size() > 20000:
			_reach_kept.clear()
		_reach_kept[wall] = far if far_out else PackedVector2Array()
		if far_out:                                            # in short pieces, each a plain four-sided shape
			for k in n:
				_apron_piece(PackedVector2Array([p.lerp(q, float(k) / n), p.lerp(q, float(k + 1) / n), far[k + 1], far[k]]), own)
			return
	_apron_piece(PackedVector2Array([p, q, q + out * depth, p + out * depth]), -2)


## One piece of paving before a wall, less the lanes (and, for a long apron, less any built or approved neighbour it would run under; a plot that is only planned does not stop it).
func _apron_piece(shape: PackedVector2Array, own: int) -> void:
	var quad := _ccw(shape)
	var bb := Rect2(quad[0], Vector2.ZERO)
	for v in quad:
		bb = bb.expand(v)
	var pieces := [quad]
	if own > -2:
		for j in houses.size():
			if j == own or not (houses[j].has("pid") or houses[j].has("of_pid")) or (houses[j].c as Vector2).distance_to(bb.get_center()) > float(houses[j].r) + bb.size.length() * 0.5:
				continue
			var next := []
			for piece in pieces:
				for r in Geometry2D.clip_polygons(piece, _ccw(PackedVector2Array(houses[j].poly))):
					if not Geometry2D.is_polygon_clockwise(r):
						next.append(r)
			pieces = next
	for lp in _lane_polys:
		if not bb.intersects(lp[0]):
			continue
		var next := []
		for piece in pieces:
			for r in Geometry2D.clip_polygons(piece, lp[1]):
				if not Geometry2D.is_polygon_clockwise(r):
					next.append(r)
		pieces = next
		if pieces.is_empty():
			return
	for piece in pieces:
		if _area(Array(piece)) < 0.03:
			continue
		var tri := Geometry2D.triangulate_polygon(piece)
		for k in range(0, tri.size(), 3):
			wedges.append([piece[tri[k]], piece[tri[k + 1]], piece[tri[k + 2]], piece[tri[k + 2]]])


func _pave(poly: Array) -> void:
	for k in range(1, poly.size() - 1):
		wedges.append([poly[0], poly[k], poly[k + 1], poly[k + 1]])


static func _ccw(poly: PackedVector2Array) -> PackedVector2Array:
	if Geometry2D.is_polygon_clockwise(poly):
		poly.reverse()
	return poly


## Drop corners that barely matter, so a leftover with a curved edge becomes a few straight walls.
static func _simplify(poly: Array, small: float, max_corners: int, big: float) -> Array:
	var p := []
	for q in poly:
		if p.is_empty() or (p[-1] as Vector2).distance_to(q) > 0.05:
			p.append(q)
	if p.size() > 1 and (p[0] as Vector2).distance_to(p[-1]) < 0.05:
		p.pop_back()
	while p.size() > 3:
		var n := p.size()
		var bi := -1
		var ba := 1e9
		for i in n:
			var a := absf(((p[i] as Vector2) - (p[(i - 1 + n) % n] as Vector2)).cross((p[(i + 1) % n] as Vector2) - (p[i] as Vector2))) * 0.5
			if a < ba:
				ba = a
				bi = i
		if ba < small or (n > max_corners and ba < big):
			p.remove_at(bi)
		else:
			break
	return p


## Cut the point off any corner sharper than `sharp` degrees, leaving an end wall `width` wide.
## The cut-off tips are returned in `tips`.
static func _blunt(poly: Array, sharp: float, width: float, tips: Array) -> Array:
	var n := poly.size()
	var out := []
	for i in n:
		var a: Vector2 = poly[(i - 1 + n) % n]
		var b: Vector2 = poly[i]
		var c: Vector2 = poly[(i + 1) % n]
		var ang := absf((a - b).angle_to(c - b))
		if rad_to_deg(ang) < sharp:
			var l := (width * 0.5) / sin(ang * 0.5)
			if l < a.distance_to(b) * 0.7 and l < c.distance_to(b) * 0.7:
				var p1 := b + (a - b).normalized() * l
				var p2 := b + (c - b).normalized() * l
				out.append(p1)
				out.append(p2)
				tips.append([p1, b, p2])
				continue
		out.append(b)
	return out


## V3 (25 Dec 2026): when a drawn shape is planned only the pockets in it are wanted, so only the ground round it is looked through; if one of them
## runs on out of that ground, all of it is, as before.
func _fill_pockets() -> void:
	if houses.is_empty() or _nx == 0:
		return
	if zone_only and not zones.is_empty() and not Pace.old:
		var bb := Rect2(rs(zones[0].poly[0]), Vector2.ZERO)
		for z in zones:
			for q in z.poly:
				bb = bb.expand(rs(q))
		if _pockets_in(bb.grow(float(cfg.fill.close) + 1.0)):
			return
	_pockets_in(Rect2())


## Find the pockets and fill them. `near`: only those that reach into this piece of the raster (empty: all). False: one of them runs on too far.
func _pockets_in(near: Rect2) -> bool:
	var F: Dictionary = cfg.fill
	var cell := _cell
	var rc := int(ceil(float(F.close) / cell))
	# a window of the lane raster round the houses, with room for the closing to work in
	var lo := Vector2(1e9, 1e9)
	var hi := Vector2(-1e9, -1e9)
	for h in houses:
		var hs: Vector2 = rs(h.poly[0]) - h.poly[0]              # a house stands on one island
		for q in h.poly:
			lo = lo.min(q + hs)
			hi = hi.max(q + hs)
	var x0 := maxi(0, int(floor((lo.x - _ox) / cell)) - rc - 3)
	var z0 := maxi(0, int(floor((lo.y - _oz) / cell)) - rc - 3)
	var x1 := mini(_nx - 1, int(floor((hi.x - _ox) / cell)) + rc + 3)
	var z1 := mini(_nz - 1, int(floor((hi.y - _oz) / cell)) + rc + 3)
	var core := Rect2i()                                      # V3: squares of the raster, counted from the window's corner
	var sure := Rect2i()                                      # as far as the answer is the same as with the whole raster
	if near.has_area():
		var edge := rc * 2 + 6
		var beyond := edge + int(8.0 / cell)
		core = Rect2i(int(floor((near.position.x - _ox) / cell)), int(floor((near.position.y - _oz) / cell)), int(near.size.x / cell) + 2, int(near.size.y / cell) + 2)
		var win := core.grow(beyond).intersection(Rect2i(x0, z0, x1 - x0 + 1, z1 - z0 + 1))
		if not win.has_area():
			return true
		sure = win
		if win.position.x > x0:
			sure = sure.grow_side(SIDE_LEFT, -edge)
		if win.position.y > z0:
			sure = sure.grow_side(SIDE_TOP, -edge)
		if win.end.x < x1 + 1:
			sure = sure.grow_side(SIDE_RIGHT, -edge)
		if win.end.y < z1 + 1:
			sure = sure.grow_side(SIDE_BOTTOM, -edge)
		x0 = win.position.x
		z0 = win.position.y
		x1 = win.end.x - 1
		z1 = win.end.y - 1
		core.position -= win.position
		sure.position -= win.position
	var w := x1 - x0 + 1
	var hgt := z1 - z0 + 1
	if w < 3 or hgt < 3:
		return true
	var occ := PackedByteArray()        # 0 open, 1 lane, 2 house
	occ.resize(w * hgt)
	for iz in hgt:
		for ix in w:
			if _lane[(iz + z0) * _nx + ix + x0] != 0:
				occ[iz * w + ix] = 1
	for h in houses:
		var poly: Array = h.poly
		var hs: Vector2 = rs(poly[0]) - poly[0]
		var plo := Vector2(1e9, 1e9)
		var phi := Vector2(-1e9, -1e9)
		for q in poly:
			plo = plo.min(q + hs)
			phi = phi.max(q + hs)
		for iz in range(maxi(0, int(floor((plo.y - _oz) / cell)) - z0), mini(hgt, int(floor((phi.y - _oz) / cell)) - z0 + 1)):
			for ix in range(maxi(0, int(floor((plo.x - _ox) / cell)) - x0), mini(w, int(floor((phi.x - _ox) / cell)) - x0 + 1)):
				if _inside(poly, Vector2(_ox + (ix + x0 + 0.5) * cell, _oz + (iz + z0 + 0.5) * cell) - hs):
					occ[iz * w + ix] = 2
	for w0 in _strips_put:                                     # A7: ground that a stored plot's paving lies on is not left over: it would be paved twice
		var ps: Vector2 = rs(w0[0]) - w0[0]
		var plo := Vector2(1e9, 1e9)
		var phi := Vector2(-1e9, -1e9)
		for q in w0:
			plo = plo.min(q + ps)
			phi = phi.max(q + ps)
		for iz in range(maxi(0, int(floor((plo.y - _oz) / cell)) - z0), mini(hgt, int(floor((phi.y - _oz) / cell)) - z0 + 1)):
			for ix in range(maxi(0, int(floor((plo.x - _ox) / cell)) - x0), mini(w, int(floor((phi.x - _ox) / cell)) - x0 + 1)):
				if occ[iz * w + ix] == 0 and _inside(w0, Vector2(_ox + (ix + x0 + 0.5) * cell, _oz + (iz + z0 + 0.5) * cell) - ps):
					occ[iz * w + ix] = 2
	# closing: grow everything built by `close`, then shrink it again; what is left over and
	# was open ground is a gap narrower than twice that
	var lim := int(round(float(F.close) / cell * 3.0))
	var big := 30000
	var d := PackedInt32Array()
	d.resize(w * hgt)
	for i in w * hgt:
		d[i] = 0 if occ[i] != 0 else big
	_chamfer(d, w, hgt)
	var e := PackedInt32Array()
	e.resize(w * hgt)
	for i in w * hgt:
		e[i] = big if d[i] <= lim else 0
	_chamfer(e, w, hgt)
	var pocket := PackedByteArray()
	pocket.resize(w * hgt)
	for i in w * hgt:
		if occ[i] == 0 and e[i] > lim:
			pocket[i] = 1
	# each separate pocket
	var stack := PackedInt32Array()
	var first_new := houses.size()
	var found := []                                           # their outlines (V3: all of them first)
	for k0 in w * hgt:
		if pocket[k0] != 1:
			continue
		var cells := PackedInt32Array()
		var n_occ := 0
		var n_free := 0
		var wanted := not near.has_area()
		var too_far := false
		stack.append(k0)
		pocket[k0] = 2
		while stack.size() > 0:
			var k := stack[stack.size() - 1]
			stack.resize(stack.size() - 1)
			cells.append(k)
			var ix := k % w
			var iz := k / w
			if near.has_area():
				wanted = wanted or core.has_point(Vector2i(ix, iz))
				too_far = too_far or not sure.has_point(Vector2i(ix, iz))
			for nb in [[ix - 1, iz], [ix + 1, iz], [ix, iz - 1], [ix, iz + 1]]:
				if nb[0] < 0 or nb[1] < 0 or nb[0] >= w or nb[1] >= hgt:
					n_free += 1
					continue
				var j: int = nb[1] * w + nb[0]
				if pocket[j] == 1:
					pocket[j] = 2
					stack.append(j)
				elif pocket[j] == 0:
					if occ[j] != 0:
						n_occ += 1
					else:
						n_free += 1
		if not wanted:
			continue
		if too_far:
			return false
		if cells.size() < 3 or float(n_occ) / maxf(1.0, n_occ + n_free) < float(F.hemmed):
			continue
		var pts := PackedVector2Array()
		var back: Vector2 = ws(Vector2(_ox + (cells[0] % w + x0) * cell, _oz + (cells[0] / w + z0) * cell)) - Vector2(_ox + (cells[0] % w + x0) * cell, _oz + (cells[0] / w + z0) * cell)   # a pocket lies on one island
		for k in cells:
			var cx := _ox + (k % w + x0) * cell + back.x
			var cz := _oz + (k / w + z0) * cell + back.y
			pts.append(Vector2(cx, cz))
			pts.append(Vector2(cx + cell, cz))
			pts.append(Vector2(cx, cz + cell))
			pts.append(Vector2(cx + cell, cz + cell))
		var hull := Geometry2D.convex_hull(pts)
		if hull.size() < 4:
			continue
		hull.resize(hull.size() - 1)
		var grownh := Geometry2D.offset_polygon(_ccw(hull), cell * 0.75, Geometry2D.JOIN_MITER)
		if grownh.is_empty():
			continue
		found.append(_ccw(grownh[0]))
	for outline in found:
		_pocket_pieces(outline, first_new)
	return true


## Two-pass distance transform (3 for a step sideways, 4 for a diagonal one).
static func _chamfer(d: PackedInt32Array, w: int, h: int) -> void:
	for iz in h:
		for ix in w:
			var i := iz * w + ix
			var v := d[i]
			if v == 0:
				continue
			if ix > 0:
				v = mini(v, d[i - 1] + 3)
			if iz > 0:
				v = mini(v, d[i - w] + 3)
				if ix > 0:
					v = mini(v, d[i - w - 1] + 4)
				if ix < w - 1:
					v = mini(v, d[i - w + 1] + 4)
			d[i] = v
	for iz in range(h - 1, -1, -1):
		for ix in range(w - 1, -1, -1):
			var i := iz * w + ix
			var v := d[i]
			if v == 0:
				continue
			if ix < w - 1:
				v = mini(v, d[i + 1] + 3)
			if iz < h - 1:
				v = mini(v, d[i + w] + 3)
				if ix < w - 1:
					v = mini(v, d[i + w + 1] + 4)
				if ix > 0:
					v = mini(v, d[i + w - 1] + 4)
			d[i] = v


## Cut the houses and lanes out of a pocket's outline, and decide what each piece left becomes. Part B (v1.347): the houses beside it take in what
## they can first; ground large enough for a house of its own becomes one, as before.
func _pocket_pieces(outline: PackedVector2Array, first_new: int) -> void:
	if PlotRows.fills(self):
		PlotRows.settle(self, outline)
		for part in _parts(outline):
			if PlotRows.own_house(self, part):
				_pocket_part(part, first_new)
		PlotRows.settle(self, outline, true)
	for part in _parts(outline):
		_pocket_part(part, first_new)


## What is left of a pocket's outline between the houses and the lanes: the pieces, each its corners.
func _left_over(outline: PackedVector2Array) -> Array:
	var bb := Rect2(outline[0], Vector2.ZERO)
	for q in outline:
		bb = bb.expand(q)
	var pieces := [outline]
	var cutters := []
	for i in houses.size():
		var h: Dictionary = houses[i]
		if bb.grow(float(h.r)).has_point(h.c):
			cutters.append(_ccw(PackedVector2Array(h.poly)))
	for lp in _lane_polys:
		if bb.intersects(lp[0]):
			cutters.append(lp[1])
	cutters.append_array(_paved)
	for cut in cutters:
		var next := []
		for p in pieces:
			next.append_array(_without(p, cut))
		pieces = next
		if pieces.is_empty():
			return []
	var out := []
	if PlotRows.fills(self):                                  # v1.347: slits a hand wide go, and what hung together only by one comes apart
		var solid := []
		for p in pieces:
			for core in Geometry2D.offset_polygon(p, -0.12, Geometry2D.JOIN_MITER):
				solid.append_array(Geometry2D.offset_polygon(core, 0.12, Geometry2D.JOIN_MITER))
		if zone_only:                                         # and only what lies in the drawn shape counts
			pieces = []
			for z in zones:
				var left := []
				for p in solid:
					left.append_array(Geometry2D.intersect_polygons(p, z.poly))
				for hole in z.get("holes", []):                 # (nor what stands in that)
					var next := []
					for p in left:
						next.append_array(_without(p, _ccw(PackedVector2Array(hole))))
					left = next
				pieces.append_array(left)
		else:
			pieces = solid
	for p in pieces:
		var poly := _simplify(Array(p), 0.06, 99, 0.0)
		if poly.size() >= 3 and _area(poly) >= 1.0:
			out.append(poly)
	return out


## The same, in parts without inward corners.
func _parts(outline: PackedVector2Array) -> Array:
	var parts := []
	for poly in _left_over(outline):
		parts.append_array(_convex(poly))
	return parts


func _convex(poly: Array) -> Array:
	var hull := Geometry2D.convex_hull(PackedVector2Array(poly))
	hull.resize(hull.size() - 1)
	if _area(Array(hull)) - _area(poly) < maxf(0.5, _area(poly) * 0.08):
		return [_simplify(Array(hull), 0.2, 5, 1.2)]
	var parts := []
	if PlotRows.fills(self):
		return PlotRows.parts_of(poly).map(func(part): return _simplify(part, 0.2, 6, 1.2))
	for part in Geometry2D.decompose_polygon_in_convex(PackedVector2Array(poly)):
		parts.append(_simplify(Array(part), 0.2, 5, 1.2))
	return parts


## A piece of ground with an outline taken out of it: the pieces left. A8 (v1.345): what stands free in the middle would leave a hole, and an
## outline cannot have one, so the ground is cut in two through it first. (Before, the hole was forgotten: a second house was planned on top of
## the one standing there.)
static func _without(ground: PackedVector2Array, cut: PackedVector2Array) -> Array:
	var out := []
	var hole := false
	for r in Geometry2D.clip_polygons(ground, cut):
		if Geometry2D.is_polygon_clockwise(r):
			hole = true
		else:
			out.append(r)
	if not hole:
		return out
	var c := Vector2.ZERO
	var along := Vector2.ZERO                                  # its longest side
	for i in cut.size():
		c += cut[i] / float(cut.size())
		var e := cut[(i + 1) % cut.size()] - cut[i]
		if e.length() > along.length():
			along = e
	var far := 0.0
	for q in ground:
		far = maxf(far, c.distance_to(q) + 1.0)
	along = along.normalized() * far
	out = []
	for side in [Vector2(-along.y, along.x), Vector2(along.y, -along.x)]:
		for half in Geometry2D.intersect_polygons(ground, PackedVector2Array([c - along, c + along, c + along + side, c - along + side])):
			for r in Geometry2D.clip_polygons(half, cut):
				if not Geometry2D.is_polygon_clockwise(r):
					out.append(r)
	return out


func _pocket_part(poly: Array, first_new: int) -> void:
	var F: Dictionary = cfg.fill
	if PlotRows.fills(self):
		poly = PlotRows.clear(self, poly)                     # (v1.347: off every house round it, not only the stored ones)
	# R1 (v1.173): a pocket's outline is traced and then smoothed, so it can lap over a neighbour; it is
	# cut back to keep clear of every stored plot (the biggest piece left is used)
	var bb := Rect2(poly[0], Vector2.ZERO)
	for q in poly:
		bb = bb.expand(q)
	for o in houses:
		if not (o.has("pid") or o.has("of_pid")) or fill_for.has(str(o.get("pid", ""))) or not bb.grow(float(o.r)).has_point(o.c):
			continue
		var best := PackedVector2Array()
		var best_a := 0.0
		var cut := false
		for piece in Geometry2D.intersect_polygons(PackedVector2Array(poly), PackedVector2Array(o.poly)):
			if _area(Array(piece)) > 0.05:
				cut = true
		if not cut:
			continue
		for piece in Geometry2D.clip_polygons(PackedVector2Array(poly), Geometry2D.offset_polygon(PackedVector2Array(o.poly), 0.05)[0]):
			if not Geometry2D.is_polygon_clockwise(piece) and _area(Array(piece)) > best_a:
				best_a = _area(Array(piece))
				best = piece
		if best.is_empty():
			return
		poly = Array(best)
	var n := poly.size()
	if n < 3:
		return
	var area := _area(poly)
	if area < 0.6:
		return
	var c := _centre(poly)
	if zone_only and not in_zones(poly):
		return                                                        # D2: only inside a drawn zone
	for tip in _tips:
		if Geometry2D.point_is_inside_triangle(c, tip[0], tip[1], tip[2]):
			return                                                    # the paved tip in front of a wedge house stays paved
	var perim := 0.0
	var lane_len := 0.0
	var lane_edge := -1
	var lane_best := 0.0
	var open_edge := -1
	var open_best := 0.0
	var shared := {}
	var fronts := {}
	var back_len := 0.0                                         # A4: how much of the leftover lies along house backs
	var closed_len := 0.0
	for e in n:
		var p: Vector2 = poly[e]
		var q: Vector2 = poly[(e + 1) % n]
		var ln := p.distance_to(q)
		perim += ln
		if ln < 0.05:
			continue
		var out := Vector2(-(q - p).y, (q - p).x).normalized()
		if out.dot((p + q) * 0.5 - c) < 0.0:
			out = -out
		var m := maxi(2, int(ceil(ln / 0.5)))
		var seg := ln / m
		var e_lane := 0.0
		var e_open := 0.0
		for k in m:
			var probe := p.lerp(q, (k + 0.5) / m) + out * 0.4
			if lane_dist(probe) < half_w + 0.15:
				e_lane += seg
				continue
			var hit := -1
			for j in first_new:
				var o: Dictionary = houses[j]
				if probe.distance_to(o.c) < float(o.r) and _inside(o.poly, probe):
					hit = j
					break
			if hit < 0:
				e_open += seg
				continue
			shared[hit] = shared.get(hit, 0.0) + seg
			var o2: Dictionary = houses[hit]
			if Geometry2D.get_closest_point_to_segment(probe, o2.poly[0], o2.poly[1]).distance_to(probe) < 0.7:
				fronts[hit] = fronts.get(hit, 0.0) + seg
			var oc: int = (o2.poly as Array).size()               # A4: is this the house's back wall (the one opposite its front)?
			if oc >= 4 and str(o2.kind) != "through" and str(o2.kind) != "wedge":
				for be in range(2, oc - 1):
					if Geometry2D.get_closest_point_to_segment(probe, o2.poly[be], o2.poly[(be + 1) % oc]).distance_to(probe) < 0.7:
						back_len += seg
						break
		lane_len += e_lane
		closed_len += ln - e_open
		if e_lane > lane_best:
			lane_best = e_lane
			lane_edge = e
		if e_open > open_best:
			open_best = e_open
			open_edge = e
	var owner := -1
	var sh := 0.0
	for j in shared:
		if shared[j] > sh and houses[j].kind != "wedge" and (not houses[j].has("pid") or fill_for.has(str(houses[j].pid))) and not houses[j].has("of_pid"):   # R1: nothing is added to a stored plot
			sh = shared[j]
			owner = j
	var fat := 2.0 * area / perim                               # roughly the radius of the biggest circle inside
	if closed_len / perim < 0.6:
		return                                                    # mostly open land after all
	var kind := ""
	var least := float(F.plot_area) if not PlotRows.in_ring(self, c) else minf(float(F.plot_area), float(cfg.rows.loops.own_area))   # (B5)
	if fill_for.is_empty() and lane_best >= float(F.plot_front) and area >= least and fat >= float(F.plot_fat):
		kind = "infill"
		if PlotRows.fills(self):                              # (v1.347: with no spike: nowhere thinner than a back wall may be, or than half of one)
			for part in [0.5, 0.25]:
				var trim := PlotRows.no_spikes(poly, float(cfg.house.back_min) * part)
				if trim.size() < 3 or _area(trim) >= area - 0.5:
					break
				if _area(trim) >= least:
					_pocket_part(trim, first_new)
					return
				if part < 0.5:
					return
	elif owner >= 0 and sh >= float(F.annex_shared) and area >= float(F.annex_area) and fat >= float(F.annex_fat) \
			and fronts.get(owner, 0.0) < sh * 0.5 and (lane_len > 0.3 or area < float(F.yard_area)):
		kind = "annex"
		if lane_len <= 0.3 and PlotRows.stays_open(self, c):
			return                                                # B4, B5 (Adam): what touches no lane and no house can take in stays open ground
	var at_backs := back_len > 0.3         # A4 (Adam): the ground behind a house is never paved, whatever lane is drawn there
	if kind == "":
		if lane_len > 0.3 and not at_backs:
			_pave(poly)
		return
	var tips := []
	var shape := _blunt(poly, float(F.sharp), float(F.blunt_width), tips)
	if _min_corner(shape) < float(F.sharp) - 0.5 or shape.size() < 3:
		if lane_len > 0.3 and not at_backs:
			_pave(poly)
		return
	for t in tips:
		_pave(t)
	# the front: the wall with most lane along it, else the most open wall, else the longest
	var fa: Vector2
	var fb: Vector2
	var pick := lane_edge if lane_edge >= 0 else open_edge
	if pick >= 0:
		fa = poly[pick]
		fb = poly[(pick + 1) % n]
	var m2 := shape.size()
	var fi := 0
	var best := 1e9
	var longest := 0.0
	for i in m2:
		var p: Vector2 = shape[i]
		var q: Vector2 = shape[(i + 1) % m2]
		if pick >= 0:
			var dd := Geometry2D.get_closest_point_to_segment((p + q) * 0.5, fa, fb).distance_to((p + q) * 0.5) - p.distance_to(q) * 0.01
			if dd < best:
				best = dd
				fi = i
		elif p.distance_to(q) > longest:
			longest = p.distance_to(q)
			fi = i
	var ordered := []
	for i in m2:
		ordered.append(shape[(fi + i) % m2])
	if kind == "infill" and PlotRows.fills(self):
		ordered = PlotRows.built_well(self, ordered, least)
	var a: Vector2 = ordered[0]
	var b: Vector2 = ordered[1]
	var dir := (b - a).normalized()
	var back := Vector2(-dir.y, dir.x)
	if back.dot(_centre(ordered) - (a + b) * 0.5) < 0.0:
		back = -back
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([roundi(c.x * 2.0), roundi(c.y * 2.0), n])
	var h := {"a": a, "b": b, "na": back, "nb": back, "back": back, "dir": dir, "w": a.distance_to(b), "d": 0.0,
		"c": c, "r": 0.0, "poly": ordered, "kind": kind, "path": -1, "side": 0.0, "s0": 0.0, "s1": 0.0, "joined": false}
	_set_shape(h, ordered)
	h["seed"] = rng.randi() % 100000
	if kind == "annex":
		var o: Dictionary = houses[owner]
		h["owner"] = owner
		h["floors"] = int(o.floors) if area >= float(F.annex_full_height) else maxi(2, int(o.floors) - 1)
		for key in ["wealth", "tint", "trim", "shutter"]:
			h[key] = o[key]
	else:
		var H: Dictionary = cfg.house
		h["floors"] = int(_pick(H.floors, rng.randf()))
		if area < 24.0:
			h.floors = mini(h.floors, 3)
		h["wealth"] = _pick(H.wealth, rng.randf())
		h["tint"] = rng.randi() % int(cfg.palette.tints.size())
		h["trim"] = rng.randi() % int(cfg.palette.trims.size())
		h["shutter"] = rng.randi() % int(cfg.palette.shutters.size())
	houses.append(h)
