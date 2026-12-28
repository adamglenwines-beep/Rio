class_name BreakwallWay
extends RefCounted
## G5 (plots, checks and cliffs run, 24 Dec 2026): the way on to a breakwall from the land. Its top comes down (or goes up) in a slope no
## steeper than a cart road, to the lane, piazza or quay beside its land end, or else to the open ground there. find() and what follows it
## are rules only; the rest keeps each standing wall's way for plot_field.gd: the drawing, the height people walk at, the walking map.
## Numbers and words: data/breakwall.json "land". What the wall does for the sea, and its price, know nothing of this.

var f: PlotField
var _kept := {}                             # a wall's corners -> [what its way was worked out for, its way]
var _for := 0                               # what all of them were last worked out for
var _frame := -1                            # the frame y_at last asked, how many things stood, and the walls with a way
var _n := -1
var _seen := []
var _list := []                             # [[the wall, its way], ...] in the order they were built


func _init(field: PlotField) -> void:
	f = field


static func cfg() -> Dictionary:
	Breakwall.ready()
	return Breakwall.cfg.land


## ---- the rules

## The way on to the first point of a wall. pts = its corners from there on; side = where its harbour is (BreakwallStone.harbour_side); half,
## top_out = how far its paving reaches to the harbour and to the sea; top = its height. ground(Vector2) -> the height one stands at there;
## on(Vector2) -> [what level place that is ("lane", "piazza", "quay"), its height] or []; near(Vector2) -> metres to the nearest of those;
## blocked(Vector2) -> true where something stands. at_once = [kind, height] when the wall's start is on such a place, or on another wall.
## {"kind" (..., "ground"), "line": from the foot of the slope over the wall's corners, "step", "ys": its height every so many metres of that
## line until it is level, "from": metres of the line before the wall's own first point} or {} when no slope can be built.
static func find(pts: PackedVector2Array, side: float, half: float, top_out: float, top: float, ground: Callable, on: Callable, near: Callable, blocked: Callable, at_once := []) -> Dictionary:
	var C := cfg()
	var step := float(C.step)
	var long := 0.0
	for i in range(1, pts.size()):
		long += pts[i].distance_to(pts[i - 1])
	var over := func(p: Vector2, d: Vector2) -> float:          # the highest ground under the paving, straight across
		var sea := -Vector2(d.y, -d.x) * side
		return maxf(float(ground.call(p)), maxf(float(ground.call(p + sea * top_out)), float(ground.call(p - sea * half))))
	var own := PackedFloat32Array()                             # under the wall itself, from its first point on
	var i := 1
	var gone := 0.0
	var s := 0.0
	while s <= minf(long, float(C.look)):
		while i < pts.size() - 1 and s > gone + pts[i].distance_to(pts[i - 1]):
			gone += pts[i].distance_to(pts[i - 1])
			i += 1
		var d := (pts[i] - pts[i - 1]).normalized()
		own.append(over.call(pts[i - 1] + d * (s - gone), d))
		s += step
	var d0 := (pts[1] - pts[0]).normalized()
	if at_once.size() > 0:
		var r := _rise(float(at_once[1]), own, top, step, long, _bends(pts, half))
		return {} if r.is_empty() else {"kind": at_once[0], "line": pts, "step": step, "ys": r[0], "from": 0.0, "slope": r[1]}
	var best := {}
	var least := INF
	for a: float in C.turns:
		for hand: float in ([1.0] if a == 0.0 else [1.0, -1.0]):
			var back := (-d0).rotated(deg_to_rad(a) * hand)
			var g := PackedFloat32Array()                         # under the piece from the wall's first point back to the land
			for k in floori(float(C.reach) / step) + 1:
				if k * step + a * float(C.turn_cost) - float(C.to_lane) >= least:   # V3 (25 Dec 2026): no spot this far out can beat the best one so far
					break
				var p := pts[0] + back * k * step
				var spot: Array = on.call(p)
				if spot.is_empty() and k > 0:
					var sea := -Vector2(-back.y, back.x) * side
					if [p, p + sea * (top_out + 0.3), p - sea * (half + 0.3)].any(func(q): return blocked.call(q)):
						break
				g.append(own[0] if k == 0 else float(over.call(p, -back)))
				var y0 := float(spot[1]) if not spot.is_empty() else g[k]
				if absf(y0 - top) > float(C.most_up):
					break
				if spot.is_empty() and (float(ground.call(p)) < float(C.dry) or a > 0.0 and k == 0):
					continue
				if spot.is_empty() and k * step + a * float(C.turn_cost) >= least:   # (V3: it cannot win any more, however near the lane is)
					continue
				var cost := k * step + a * float(C.turn_cost) + (-float(C.to_lane) if not spot.is_empty() else minf(float(near.call(p)), float(C.link_cost)))
				if cost < least:
					var under := g.duplicate()
					under.reverse()
					under[0] = y0
					under.append_array(own.slice(1))
					var line := pts.duplicate()
					if k > 0:
						line.insert(0, p)
					var r := _rise(y0, under, top, step, long + k * step, _bends(line, half))
					if not r.is_empty():
						least = cost
						best = {"kind": spot[0] if not spot.is_empty() else "ground", "line": line, "step": step, "ys": r[0], "from": k * step, "slope": r[1]}
				if not spot.is_empty():
					break
	return best


## The top's height every `step` metres from y0 on, over the ground `under`, until it is level at `top`: [heights, slope], or [] when that would
## be too steep for a cart or the wall is too short. The gentlest slope of the list that fits.
## flat = the stretches where it stays level, [from, to] in metres along it: the bends.
static func _rise(y0: float, under: PackedFloat32Array, top: float, step: float, long: float, flat := []) -> Array:
	var C := cfg()
	for slope: float in C.slopes:
		var ys := PackedFloat32Array([y0])
		var y := y0
		var ok := true
		for i in range(1, under.size()):
			if absf(y - top) < 0.001 and not _more_above(under, i, top):
				break
			var level: bool = flat.any(func(e): return i * step > e[0] and i * step <= e[1])
			var want := maxf(y if level else move_toward(y, top, slope * step), under[i])   # it lies on ground that falls more gently, and stands on what falls away
			var can := y + float(C.most) * step
			if want > can + (float(C.edge) if i * step <= 2.0 else float(C.bury)):   # (a sloping lane or a bump may lie a little higher at one side)
				ok = false
				break
			want = minf(want, can)
			y = want
			ys.append(y)
		if ok and absf(y - top) < 0.001 and (ys.size() - 1) * step <= long - float(C.level_end):
			return [ys, slope]
	return []


## Where a line bends: [[metres along it where the bend's inner side begins, ... ends], ...]. The two runs share their inner side there, so
## one height has to do for both.
static func _bends(line: PackedVector2Array, half: float) -> Array:
	var out := []
	var s := 0.0
	for i in range(1, line.size() - 1):
		s += line[i].distance_to(line[i - 1])
		var turn := absf((line[i] - line[i - 1]).angle_to(line[i + 1] - line[i]))
		if turn > 0.2:
			var m := half * minf(2.0, tan(turn * 0.5)) + 0.3
			out.append([s - m, s + m])
	return out


static func _more_above(under: PackedFloat32Array, from: int, top: float) -> bool:
	for i in range(from, under.size()):
		if under[i] > top + 0.02:
			return true
	return false


## Its height `s` metres along its line (before the foot: under the ground there).
static func height_at(w: Dictionary, s: float) -> float:
	var ys: PackedFloat32Array = w.ys
	var y := ys[ys.size() - 1]
	var k := s / float(w.step)
	if k <= 0.0:
		y = ys[0]
	elif k < ys.size() - 1:
		y = lerpf(ys[floori(k)], ys[floori(k) + 1], k - floorf(k))
	return y


## How far along a line a spot is, and how far beside it to the right: [metres along, metres beside].
static func along(line: PackedVector2Array, p: Vector2) -> Array:
	var best := [0.0, INF]
	var s := 0.0
	for i in range(1, line.size()):
		var q := Geometry2D.get_closest_point_to_segment(p, line[i - 1], line[i])
		var d := q.distance_to(p)
		if d < absf(best[1]):
			var t := (line[i] - line[i - 1]).normalized()
			best = [s + q.distance_to(line[i - 1]), d * (1.0 if (p - q).dot(Vector2(t.y, -t.x)) >= 0.0 else -1.0)]
		s += line[i].distance_to(line[i - 1])
	return best


## Does a spot lie past either end of a line?
static func _beyond(line: PackedVector2Array, p: Vector2) -> bool:
	var n := line.size()
	return (p - line[0]).dot((line[1] - line[0]).normalized()) < -0.3 or (p - line[n - 1]).dot((line[n - 1] - line[n - 2]).normalized()) > 0.4


## The spot so many metres along a line.
static func at(line: PackedVector2Array, s: float) -> Vector2:
	for i in range(1, line.size()):
		var d := line[i].distance_to(line[i - 1])
		if s <= d or i == line.size() - 1:
			return line[i - 1].move_toward(line[i], maxf(0.0, s))
		s -= d
	return line[0]


## ---- the walls that stand

## Every standing wall with its way: [[the wall, its way ({} = none)], ...]. Worked out again when something near them has changed.
func all() -> Array:
	var walls := f.services.filter(func(s): return str(s.kind) == "breakwall" and s.has("pts") and not s.has("site"))
	if walls.is_empty():
		_list = []
		_for = 0
		return _list
	var sig := [f.plots.lines.size(), f.plots.lane_length(), hash(f.lane_ys), f._standing_no, PlotField.hill, Play.approved.size()]
	for s in f.services:
		sig.append([s.at, s.kind, s.get("pad_y", 0.0), s.get("dir", 0), s.has("site"), (s.pts as Array).size() if s.has("pts") else 0, s.get("lane_entries", [])])
	var key := hash(sig)
	if key == _for:
		return _list
	_for = key
	var _fn := FreezeLog.now()
	_list = []
	var was := _kept
	_kept = {}
	for s in walls:
		var mine := _near_by(s, _list)
		if not s.has("side"):                                      # BW1: its harbour stays on the side it had when it was built, whatever is built later: piers stand there
			s["side"] = f.wall_side(PackedVector2Array(s.pts))
		var w: Dictionary = was[s.pts][1] if was.has(s.pts) and int(was[s.pts][0]) == mine else of(PackedVector2Array(s.pts), _list, float(s.side))
		_kept[s.pts] = [mine, w]
		_list.append([s, w])
		s["land"] = outline(w)
	FreezeLog.fine("  breakwalls: ways on to them", _fn)
	return _list


## What the way on to one wall depends on.
func _near_by(s: Dictionary, before: Array) -> int:
	var at0: Vector2 = s.pts[0]
	var far := float(cfg().reach) + float(cfg().link) + 14.0
	var plots := []                                            # (V3: only the approved plots of() keeps off, not how many there are on the whole island)
	for h in f.plots.houses:
		if (h.poly[0] as Vector2).distance_to(at0) < float(cfg().reach) + 25.0 and (h.has("pid") or h.has("of_pid") or Play.is_approved(h)):
			plots.append(h.poly)
	var sig := [f.houses_near(at0, far), plots, PlotField.hill, before.map(func(e): return [e[1].get("line"), e[1].get("ys")])]
	for li in f.plots.lines.size():
		var L: PackedVector2Array = f.plots.lines[li].pts
		for i in range(0, L.size(), 4):
			if L[i].distance_squared_to(at0) < far * far:
				sig.append([L, f.lane_ys[li] if li < f.lane_ys.size() else null])
				break
	for o in f.services:
		var flat: bool = Towns.has_piazza(str(o.kind)) or str(o.kind) in ["quay", "dock", "pier", "slipway", "breakwall", "dockhouse"]
		if (o.at as Vector2).distance_to(at0) < (far + 30.0 if flat else float(cfg().reach) + 10.0):   # (V3: a plain building only stands in the way: PlotField.ground_blocks looks 8 m past the reach)
			sig.append([o.at, o.kind, o.get("pad_y", 0.0), o.get("dir", 0), o.has("site"), o.get("poly"), o.get("lane_entries", [])])
	return hash(sig)


## The way on to the wall being drawn, looked at again only every so often while the pointer moves.
var _looked := [0, {}, 0]                   # what it was looked at for, the answer, when
func look(pts: PackedVector2Array) -> Dictionary:
	var key := hash(pts)
	if key != int(_looked[0]) and Time.get_ticks_msec() - int(_looked[2]) >= int(cfg().look_every):
		_looked = [key, of(pts, all()), Time.get_ticks_msec()]
	_waits = key != int(_looked[0])
	return _looked[1]


## Is that the answer for another place of the pointer still?
var _waits := false
func waits() -> bool:
	return _waits


## The way of a wall along these corners (one that stands, or one being drawn). before = the walls that stand already, as all() gives them.
## A10: with the pointer still on the corner clicked last, the last run has no length, and a wall of one such run no way.
## BW1: own_side = the side its harbour is on, where that is known.
func of(corners: PackedVector2Array, before: Array, own_side := 0.0) -> Dictionary:
	var held := f.quays().hold()                                # (V3)
	var r := _of(corners, before, own_side)
	f.quays().hold(held)
	return r


func _of(corners: PackedVector2Array, before: Array, own_side := 0.0) -> Dictionary:
	var pts := PackedVector2Array()
	for q in corners:
		if pts.is_empty() or q.distance_to(pts[-1]) > 0.02:
			pts.append(q)
	if pts.size() < 2 or not PlotField.hill:
		return {}
	var C := cfg()
	BreakwallStone.ready()
	var half := float(Breakwall.cfg.width) * 0.5
	var out := float(BreakwallStone.cfg.top_out)
	var top := float(Breakwall.cfg.above_water)
	var _fn := FreezeLog.now()
	var side := own_side if own_side != 0.0 else f.wall_side(pts)
	_fn = FreezeLog.fine("   wall: harbour side", _fn)
	var solid: Array = f.ground_blocks(pts[0], float(C.reach) + 4.0)
	for h in f.plots.houses:                                    # (and the plots that wait to be built)
		if (h.poly[0] as Vector2).distance_to(pts[0]) < float(C.reach) + 25.0 and (h.has("pid") or h.has("of_pid") or Play.is_approved(h)):
			solid.append(PackedVector2Array(h.poly))
	var ground := func(p: Vector2) -> float: return f.stand_height(p)
	var walls := solid.map(func(b): return Mooring.boxed(PackedVector2Array(b)))                           # (V3: with the box round each, asked first)
	var blocked := func(p: Vector2) -> bool: return Mooring.within(walls, p)
	var r := {}
	for b in before:                                            # it goes on from another wall
		var e := along(b[1].line if not b[1].is_empty() else PackedVector2Array(b[0].pts), pts[0])
		if absf(e[1]) < half * 1.2:
			r = find(pts, side, half, out, top, ground, _on, _near, blocked, ["wall", height_at(b[1], e[0]) if not b[1].is_empty() else top])
			if not r.is_empty():
				r["shut"] = b[1].is_empty() or b[1].get("shut", false)
			break
	if r.is_empty():
		var q := f.quays().at(pts[0], 0.6)
		r = find(pts, side, half, out, top, ground, _on, _near, blocked, ["quay", float(q.y_deck) + 0.05] if not q.is_empty() else [])
	_fn = FreezeLog.fine("   wall: way found", _fn)
	if r.is_empty():
		return {}
	r["side"] = side
	_walked(r, half, out, blocked)
	FreezeLog.fine("   wall: walked", _fn)
	return r


## A lane, piazza or quay at this spot: [kind, height to stand at], or [].
func _on(p: Vector2) -> Array:
	if not f.quays().at(p).is_empty():
		return ["quay", f.stand_height(p)]
	for s in f.services:
		if Towns.has_piazza(str(s.kind)) and not s.has("site") and (s.at as Vector2).distance_to(p) < 40.0 and (s.at as Vector2).distance_to(p) < Towns.rim(s.at, (p - (s.at as Vector2)).angle()):
			return ["piazza", f.stand_height(p)]
	var ns := f.plots.nearest_sample(p)
	if ns[0] >= 0 and ns[2] < f.plots.half_w - 0.2:
		return ["lane", f.stand_height(p)]
	return []


func _near(p: Vector2) -> float:
	var ns := f.plots.nearest_sample(p)
	var d := maxf(0.0, float(ns[2]) - f.plots.half_w) if ns[0] >= 0 else INF
	for s in f.services:
		if Towns.has_piazza(str(s.kind)) and not s.has("site"):
			d = minf(d, (s.at as Vector2).distance_to(p) - Towns.rim(s.at, (p - (s.at as Vector2)).angle()))
	return d


## The middle of its paving as a lane for the walking map ("pts", "ys"), with the last metres to the lane, piazza or quay it comes from; "cart" =
## a cart gets on to it; "to" = it is joined to one of those.
func _walked(w: Dictionary, half: float, out: float, blocked: Callable) -> void:
	var C := cfg()
	var line: PackedVector2Array = w.line
	var long := 0.0
	for i in range(1, line.size()):
		long += line[i].distance_to(line[i - 1])
	var mid := (half - out) * 0.5 * float(w.side)
	var even := BreakwallStone.beside(line, mid)
	var pts := []
	var ys := []
	var last := maxf(long - float(C.stop), minf(long, 0.6))      # (A10: a wall just begun has two spots at least)
	var s := 0.0
	while s < last + 0.01:                                      # (its corners are rounded off by a point every metre or so: nobody falls in)
		pts.append(at(even, s * _length(even) / long))
		ys.append(height_at(w, s) - 0.03)
		s = last if s < last and s + float(C.every) > last - 0.3 else s + float(C.every)
	var foot: Vector2 = pts[0]
	w["to"] = str(w.kind) != "ground"
	w["cart"] = true
	var way := (foot - (pts[1] as Vector2)).normalized()
	match str(w.kind):
		"lane":
			var ns := f.plots.nearest_sample(foot)
			pts.push_front(f.plots.lines[ns[0]].pts[ns[1]])
			ys.push_front(f.stand_height(pts[0]))
		"piazza", "quay":
			pts.push_front(foot + way * 0.9)
			ys.push_front(f.stand_height(pts[0]))
		"ground":
			var to := _link(foot, blocked)
			if not to.is_empty():
				w["to"] = true
				w["cart"] = to[2]
				for i in to[0].size():
					pts.push_front(to[0][i])
					ys.push_front(to[1][i])
	w["pts"] = pts
	w["ys_walk"] = ys


## Can a cart come over the quay it starts from: is there a way without steps from a lane close by?
func _cart_over_quay(w: Dictionary) -> bool:
	var q := f.quays().at(w.line[0], 1.5)
	if q.is_empty():
		return true
	for L in f.plots.lines:
		var near := Vector2.INF
		for p: Vector2 in L.pts:
			if p.distance_to(q.at) < minf(near.distance_to(q.at), float(q.far) + 25.0):
				near = p
		if near != Vector2.INF and Movers.route(f.walk_map(), near, w.pts[0], float(Carrying.cfg.get("cart_grade", 0.2))).size() > 1:
			return true
	return false


static func _length(line: PackedVector2Array) -> float:
	var m := 0.0
	for i in range(1, line.size()):
		m += line[i].distance_to(line[i - 1])
	return m


## Over the open ground from the foot of its slope to the nearest lane or piazza: [spots, heights, gentle enough for a cart], or [].
func _link(foot: Vector2, blocked: Callable) -> Array:
	var C := cfg()
	var ends := []
	for L in f.plots.lines:
		var best := Vector2.INF
		for p: Vector2 in L.pts:
			if p.distance_to(foot) < minf(best.distance_to(foot), float(C.link) + f.plots.half_w):
				best = p
		if best != Vector2.INF:
			ends.append(best)
	for s in f.services:
		if Towns.has_piazza(str(s.kind)) and not s.has("site"):
			var d: Vector2 = foot - (s.at as Vector2)
			if d.length() - Towns.rim(s.at, d.angle()) < float(C.link):
				ends.append((s.at as Vector2) + d.normalized() * (Towns.rim(s.at, d.angle()) - 1.0))
	ends.sort_custom(func(a, b): return (a as Vector2).distance_to(foot) < (b as Vector2).distance_to(foot))
	for e: Vector2 in ends:
		var n := maxi(1, ceili(e.distance_to(foot)))
		var pts := []
		var ys := []
		var was := f.stand_height(foot)
		var from := was
		var ok := true
		var cart := true
		for k in range(1, n + 1):
			var p := foot.lerp(e, float(k) / n)
			var y := f.stand_height(p)
			ok = ok and absf(y - was) <= float(C.walk_most) * e.distance_to(foot) / n and not blocked.call(p) and y > 0.0
			was = y
			pts.append(p)
			ys.append(y)
			if k % 4 == 0 or k == n:                              # (a cart feels the slope over about 4 m)
				cart = cart and absf(y - from) <= float(Carrying.cfg.get("cart_grade", 0.2)) * e.distance_to(foot) / n * (4 if k % 4 == 0 else k % 4)
				from = y
		if ok:
			return [pts, ys, cart]
	return []


## The paving from the foot of the slope to the wall's own first corner as one shape, for whatever must keep off it ([] when there is none).
static func outline(w: Dictionary) -> Array:
	if w.is_empty() or float(w.get("from", 0.0)) < 0.3:
		return []
	BreakwallStone.ready()
	var line: PackedVector2Array = (w.line as PackedVector2Array).slice(0, 2)
	var h := BreakwallStone.beside(line, float(Breakwall.cfg.width) * 0.5 * float(w.side))
	var s := BreakwallStone.beside(line, -float(BreakwallStone.cfg.top_out) * float(w.side))
	return [h[0], h[1], s[1], s[0]]


## The height of a wall's paving at a spot, or -INF beside it.
func y_at(p: Vector2) -> float:
	var y := -INF
	var half := float(Breakwall.cfg.width) * 0.5 if not Breakwall.cfg.is_empty() else 2.0
	if Engine.get_process_frames() != _frame or f.services.size() != _n:   # (asked for thousands of spots at a time)
		_frame = Engine.get_process_frames()
		_n = f.services.size()
		_seen = all().filter(func(e): return not e[1].is_empty())
	for e in _seen:
		var w: Dictionary = e[1]
		if not w.has("box"):                                     # BW1: a curved wall has many points: a plain box round it first
			w["box"] = FootWays._box(w.line, half + 1.0)
		if not (w.box as Rect2).has_point(p):
			continue
		y = maxf(y, y_on(w, p))
	return y


## The same for one way ({} is not asked).
static func y_on(w: Dictionary, p: Vector2) -> float:
	var a := along(w.line, p)
	if absf(a[1]) > float(Breakwall.cfg.width) * 0.5 + 0.1 or _beyond(w.line, p) or a[1] * float(w.side) <= -float(BreakwallStone.cfg.top_out) - 0.1:
		return -INF
	return height_at(w, a[0]) - 0.03


## ---- BW1: piers from a wall

## The wall that stands at a spot, with its way: [the wall, its way], or []. near = metres beside its middle line that still count.
func at_spot(p: Vector2, near: float) -> Array:
	var out := []
	for e in all():
		var d := Breakwall.dist(e[0].pts, p)
		if d <= near:
			near = d
			out = e
	return out


## Where a pier from wall e (as all() gives it) would leave it, clicked at `click` and drawn towards `to`: Breakwall.join, or {"why"}.
func join(e: Array, click: Vector2, to: Vector2) -> Dictionary:
	var W: Dictionary = Breakwall.cfg.piers.words
	var s: Dictionary = e[0]
	var w: Dictionary = e[1]
	if PlotField.hill and (w.is_empty() or w.get("shut", false)):
		return {"why": str(W.no_way)}
	BreakwallStone.ready()
	var from := 0.0 if w.is_empty() else maxf(0.0, ((w.ys as PackedFloat32Array).size() - 1) * float(w.step) - float(w.from))
	var end: Vector2 = s.pts[-1]
	var open_end := not all().any(func(o): return not is_same(o[0], s) and Breakwall.dist(o[0].pts, end) < float(Breakwall.cfg.width) * 0.6)
	var J := Breakwall.join(PackedVector2Array(s.pts), float(s.side), float(Breakwall.cfg.width) * 0.5, float(BreakwallStone.cfg.top_out), from, open_end, click, to)
	return J if not J.is_empty() else {"why": str(W.short)}


## The piers that start from this wall.
func piers_on(s: Dictionary) -> Array:
	return f.services.filter(func(o): return str(o.kind) == "pier" and str(o.get("from", "")) == "wall" and Breakwall.dist(s.pts, o.at) < float(Breakwall.cfg.width) * 0.5 + 0.1)


## What would be cut off if it were taken away, in words: a pier on it, or on a wall that goes on from it ("" = nothing).
func holds(s: Dictionary, seen := []) -> String:
	if not piers_on(s).is_empty():
		return str(Breakwall.cfg.piers.words.stands)
	seen.append(s)
	for o in f.services:
		if str(o.kind) == "breakwall" and o.has("pts") and not seen.any(func(q): return is_same(q, o)) and Breakwall.dist(s.pts, o.pts[0]) < float(Breakwall.cfg.width) * 0.6 and holds(o, seen) != "":
			return str(Breakwall.cfg.piers.words.goes_on)
	return ""


## The short way between a pier's planks and the middle of its wall, for the walking map: {"pts", "ys"}, or {}. pier = its line (Piers.line_of).
func to_pier(L: Dictionary) -> Dictionary:
	for e in all():
		var w: Dictionary = e[1]
		if w.is_empty() or w.get("shut", false) or Breakwall.dist(e[0].pts, L.at) > float(Breakwall.cfg.width) * 0.5 + 0.1:
			continue
		var best := 0
		for i in (w.pts as Array).size():
			if (w.pts[i] as Vector2).distance_squared_to(L.at) < (w.pts[best] as Vector2).distance_squared_to(L.at):
				best = i
		return {"pts": [L.at, w.pts[best]], "ys": [FootWays.deck_y(L, L.at), w.ys_walk[best]]}
	return {}


## The ways for the walking map, as PlotField._hh_lanes wants them.
func lanes() -> Array:
	var out := []
	for e in all():
		if not e[1].is_empty() and not e[1].get("shut", false):
			out.append({"pts": e[1].pts, "ys": e[1].ys_walk, "closed": false, "cart": false})
	return out


## In plain words, for its card and while it is drawn: who can get on to it, or why nobody can.
func words(w: Dictionary) -> String:
	var W: Dictionary = cfg().words
	if w.is_empty() or w.get("shut", false):
		return str(W.no_slope)
	if not w.to:
		return str(W.no_lane)
	if str(w.kind) == "quay":                                   # (the quay itself says so too: nobody can get on to it)
		var q := f.quays().at(w.line[0], 1.5)
		if not q.is_empty() and not f.quays().joined(q):
			return str(W.quay_alone)
	if str(w.kind) == "quay" and not _cart_over_quay(w):
		return str(W.quay_steps)
	return str(W.walk) if w.cart else str(W.no_cart)
