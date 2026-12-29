class_name PiazzaShape
extends RefCounted
## Follow-on B (v1.151): a piazza that follows the ground instead of a perfect circle. Rules only;
## numbers in data/towns.json -> natural_piazza.
##
## The piazza keeps the area of the round one (pi r squared) and stays one levelled platform. It grows
## out from the well over the ground that needs least levelling (so on a slope it stretches along the
## contours, not up and down them), leaning a little towards the open side (downhill, where the sea
## or the harbour usually is), then is straightened into a few straight edges like house fronts and
## walls (a convex outline of at most `corners` corners), and finally scaled back to the exact area.
## References Adam gave: Riomaggiore's marina slot, Vernazza's wedge, Monterosso's trapezoid,
## Trieste's Piazza Unita (one side open to the sea).

## The outline, counter-clockwise, in world metres (x, z). `height` = func(x, z) -> ground height.
## Falls back to a 24-sided circle when the ground leaves no room.
static func make(at: Vector2, area: float, height: Callable, C: Dictionary) -> PackedVector2Array:
	var r0 := sqrt(area / PI)
	var cell := float(C.get("cell", 1.0))
	var reach := r0 * float(C.get("reach", 2.2))
	var y0 := float(height.call(at.x, at.y))
	var lowest := float(C.get("min_y", 0.8))
	var g := Vector2(float(height.call(at.x + 3.0, at.y)) - float(height.call(at.x - 3.0, at.y)), float(height.call(at.x, at.y + 3.0)) - float(height.call(at.x, at.y - 3.0)))
	var down := -g.normalized() if g.length() > 0.05 else Vector2.ZERO
	var n := int(ceil(reach / cell))
	var cost := {}
	for iz in range(-n, n + 1):
		for ix in range(-n, n + 1):
			var p := at + Vector2(ix, iz) * cell
			var d := p.distance_to(at)
			if d > reach:
				continue
			var h := float(height.call(p.x, p.y))
			if h < lowest and d > 2.0:
				continue
			var lean := maxf(0.0, (p - at).normalized().dot(down)) if d > 0.01 else 0.0
			cost[Vector2i(ix, iz)] = absf(h - y0) * float(C.get("level_weight", 1.0)) + d / r0 * float(C.get("distance_weight", 1.2)) - lean * float(C.get("open_weight", 0.5))
	var want := int(ceil(area * float(C.get("fill", 0.8)) / (cell * cell)))
	var taken := {Vector2i.ZERO: true}
	var heap := []                                            # [cost, Vector2i], cheapest first
	for nb in _nbs(Vector2i.ZERO):
		if cost.has(nb):
			_push(heap, [cost[nb], nb])
	while taken.size() < want and not heap.is_empty():
		var top: Array = _pop(heap)
		var c: Vector2i = top[1]
		if taken.has(c):
			continue
		taken[c] = true
		for nb in _nbs(c):
			if cost.has(nb) and not taken.has(nb):
				_push(heap, [cost[nb], nb])
	var pts := PackedVector2Array()
	for c in taken:
		var q: Vector2 = at + Vector2(c) * cell
		for o in [Vector2(-0.5, -0.5), Vector2(0.5, -0.5), Vector2(0.5, 0.5), Vector2(-0.5, 0.5)]:
			pts.append(q + o * cell)
	var hull := Geometry2D.convex_hull(pts)
	if hull.size() > 1 and hull[0] == hull[hull.size() - 1]:
		hull.remove_at(hull.size() - 1)
	hull = simplify(hull, int(C.get("corners", 6)))
	hull = _ccw(hull)
	var a := absf(_area(hull))
	if a < 1.0 or not Geometry2D.is_point_in_polygon(at, hull):
		return circle(at, r0)
	var s := sqrt(area / a)
	var out := PackedVector2Array()
	for p in hull:
		out.append(at + (p - at) * s)
	if edge_dist(out, at) > -float(C.get("well_clear", 3.5)):   # the well too near an edge: round after all
		return circle(at, r0)
	return out


## Tool stops (29 Dec 2026): the outline a new piazza round this spring gets, remembered: it is asked again and again (the Well tool, New town: twice for each free spring) and is
## the same as long as the hill is. The hill never changes but where the player builds terraces; there it is made anew after each change.
static func at_spring(at: Vector2) -> PackedVector2Array:
	var C: Dictionary = Towns.cfg.natural_piazza
	var area := PI * pow(float(Towns.cfg.piazza_radius), 2.0)
	var raw := func(x: float, z: float) -> float: return PlotField.height_raw(x, z)
	if PlotField.land != "island" or not PlotField.hill:
		return make(at, area, raw, C)
	_take()
	var walled := Terraces.some and Terraces.built_near(at, sqrt(area / PI) * float(C.get("reach", 2.2)) + 5.0)
	var key := [at, area, hash(C), Terraces.turn if walled else -1]
	if not _springs.has(key):
		_springs[key] = make(at, area, raw, C)
	return (_springs[key] as PackedVector2Array).duplicate()


static var _springs := {}                # [spring, area, the rules, the terraces' turn (-1: none near)] -> outline
static var _job := {}                    # those another processor is making: "id", "keys", "out"
static var _asked_ahead := false


## In a quiet moment: the outlines of all these springs, on another processor. true = they are there.
static func ahead(springs: Array) -> bool:
	_take()
	if _asked_ahead:
		return _job.is_empty()
	_asked_ahead = true
	var C: Dictionary = Towns.cfg.natural_piazza.duplicate(true)
	var area := PI * pow(float(Towns.cfg.piazza_radius), 2.0)
	var keys := springs.map(func(q: Vector2) -> Array: return [q, area, hash(C), -1]).filter(func(k: Array) -> bool: return not _springs.has(k))
	if keys.is_empty():
		return true
	PlotField.bare_height(keys[0][0].x, keys[0][0].y)          # (what it reads from files is read before)
	var J := {"keys": keys, "out": []}
	J["id"] = WorkerThreadPool.add_task(func() -> void:
		for k in keys:
			if J.has("stop"):
				return
			J.out.append(make(k[0], area, func(x: float, z: float) -> float: return PlotField.bare_height(x, z), C)), false, "piazzas round the springs")
	_job = J
	return false


## The town goes (Ahead): what is still being worked out is broken off; it begins anew with the next town.
static func settle() -> void:
	if not _job.is_empty():
		_job["stop"] = true
		WorkerThreadPool.wait_for_task_completion(_job.id)
		_job = {}
		_asked_ahead = false


static func _take() -> void:
	if _job.is_empty() or not WorkerThreadPool.is_task_completed(_job.id):
		return
	WorkerThreadPool.wait_for_task_completion(_job.id)
	for i in _job.keys.size():
		_springs[_job.keys[i]] = _job.out[i]
	_job = {}


static func circle(at: Vector2, r: float, n := 24) -> PackedVector2Array:
	var out := PackedVector2Array()
	for k in n:
		out.append(at + Vector2.from_angle(TAU * k / n) * r)
	return out


## Fewest corners: drop the corner that adds least area until `most` are left (Visvalingam).
static func simplify(poly: PackedVector2Array, most: int) -> PackedVector2Array:
	var p := poly.duplicate()
	while p.size() > maxi(3, most):
		var best := -1
		var ba := INF
		for i in p.size():
			var a: Vector2 = p[(i + p.size() - 1) % p.size()]
			var b: Vector2 = p[i]
			var c: Vector2 = p[(i + 1) % p.size()]
			var t := absf((b - a).cross(c - a)) * 0.5
			if t < ba:
				ba = t
				best = i
		p.remove_at(best)
	return p


## Signed distance from p to the outline's edge: negative inside.
static func edge_dist(poly: PackedVector2Array, p: Vector2) -> float:
	var d := INF
	for i in poly.size():
		var a: Vector2 = poly[i]
		var b: Vector2 = poly[(i + 1) % poly.size()]
		d = minf(d, p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b)))
	return -d if Geometry2D.is_point_in_polygon(p, poly) else d


## How far from `at` (inside) the edge is in the direction of angle `a` (radians).
static func rim(poly: PackedVector2Array, at: Vector2, a: float) -> float:
	var dir := Vector2.from_angle(a)
	var far := at + dir * 1000.0
	var best := INF
	for i in poly.size():
		var hit = Geometry2D.segment_intersects_segment(at, far, poly[i], poly[(i + 1) % poly.size()])
		if hit != null:
			best = minf(best, at.distance_to(hit))
	return best if best < INF else 0.0


## The outline pushed out (or in, for a negative amount) by `by` metres.
static func grown(poly: PackedVector2Array, by: float) -> PackedVector2Array:
	if absf(by) < 0.001:
		return poly
	var res := Geometry2D.offset_polygon(poly, by, Geometry2D.JOIN_MITER)
	return res[0] if not res.is_empty() else poly


## Where lanes cross an outline: [{"p": Vector2 on the edge, "out": the lane's direction going out}],
## crossings nearer than `merge` metres taken as one. `lanes`: Array of PackedVector2Array (smoothed).
static func entries(poly: PackedVector2Array, lanes: Array, merge: float, reach := 0.0) -> Array:
	var out := []
	if poly.size() < 3:
		return out
	for li in lanes.size():                                   # a lane that ends just outside the edge arrives there too
		var L0: PackedVector2Array = lanes[li]
		if L0.size() < 2 or reach <= 0.0:
			continue
		for end in [0, L0.size() - 1]:
			var q: Vector2 = L0[end]
			var nxt: Vector2 = L0[1 if end == 0 else L0.size() - 2]
			if Geometry2D.is_point_in_polygon(q, poly):
				continue
			var head := (q - nxt).normalized()                      # only a lane heading at the piazza arrives: straight on from its end
			var best := Vector2.INF
			for j in poly.size():
				var hit = Geometry2D.segment_intersects_segment(q, q + head * reach, poly[j], poly[(j + 1) % poly.size()])
				if hit != null and q.distance_to(hit) < q.distance_to(best):
					best = hit
			if best != Vector2.INF:
				out.append({"p": best, "out": -head, "lane": li, "end": end})
	for li in lanes.size():
		var L: PackedVector2Array = lanes[li]
		for i in L.size() - 1:
			var a: Vector2 = L[i]
			var b: Vector2 = L[i + 1]
			for j in poly.size():
				var hit = Geometry2D.segment_intersects_segment(a, b, poly[j], poly[(j + 1) % poly.size()])
				if hit == null:
					continue
				var dir := (b - a).normalized()
				if Geometry2D.is_point_in_polygon(b, poly) and not Geometry2D.is_point_in_polygon(a, poly):
					dir = -dir                                      # the lane comes in here: going out is the other way
				var near := false
				for e in out:
					near = near or (e.p as Vector2).distance_to(hit) < merge
				if not near:
					out.append({"p": hit, "out": dir, "by": li})
	return out


## Lanes meet the piazza at its corners: for each crossing, the nearer corner of the edge it crosses is
## moved along the outline to the crossing (so the outline only ever shrinks, never grows into a house);
## if both are taken, a new corner is made there, pushed out by `bump` metres. A change that would leave
## the outline not convex, put the well within `well_clear` of an edge, or lose more than `max_loss` of
## the ground-made area is not made (that lane meets an edge as before). C: towns.json natural_piazza.
static func meet(base: PackedVector2Array, at: Vector2, ents: Array, C: Dictionary) -> PackedVector2Array:
	var poly := base.duplicate()
	if poly.size() < 3 or poly.size() > int(C.get("corners", 6)) + 8:   # a round piazza (24 sides) has no corners to move
		return poly
	var a0 := absf(_area(base))
	var used := []                                            # corners already given to a lane (by position)
	var taken := func(q: PackedVector2Array, v: int) -> bool:
		return used.any(func(u): return (u as Vector2).distance_to(q[v]) < 0.05)
	var ok := func(q: PackedVector2Array) -> bool:
		return _convex(q) and Geometry2D.is_point_in_polygon(at, q) and absf(_area(q)) >= a0 * (1.0 - float(C.get("max_loss", 0.12))) \
			and edge_dist(q, at) <= -float(C.get("well_clear", 3.5))
	for e in ents:
		var p: Vector2 = e.p
		var j := 0
		var bd := INF
		for i in poly.size():
			var d := p.distance_to(Geometry2D.get_closest_point_to_segment(p, poly[i], poly[(i + 1) % poly.size()]))
			if d < bd:
				bd = d
				j = i
		var k := (j + 1) % poly.size()
		var order := [j, k] if p.distance_to(poly[j]) <= p.distance_to(poly[k]) else [k, j]
		var done := false
		for v in order:
			if p.distance_to(poly[v]) < 0.3:
				used.append(poly[v])
				done = true
				break
		if done:
			continue
		for v in order:
			if taken.call(poly, v):
				continue
			var q := poly.duplicate()
			q[v] = p
			if ok.call(q):
				poly = q
				used.append(p)
				done = true
				break
		if done:
			continue
		var nrm := (poly[k] - poly[j]).rotated(-PI * 0.5).normalized()
		if nrm.dot(p - at) < 0.0:
			nrm = -nrm
		var np := p + nrm * float(C.get("entry_bump", 1.0))
		var q2 := poly.duplicate()
		q2.insert(j + 1, np)
		if ok.call(q2) and q2.size() <= int(C.get("corners", 6)) + int(C.get("lane_corners", 4)):
			poly = q2
			used.append(np)
	return poly


static func _convex(p: PackedVector2Array) -> bool:
	var sgn := 0
	for i in p.size():
		var c := (p[(i + 1) % p.size()] - p[i]).cross(p[(i + 2) % p.size()] - p[(i + 1) % p.size()])
		if absf(c) < 1e-6:
			continue
		var s := 1 if c > 0.0 else -1
		if sgn == 0:
			sgn = s
		elif s != sgn:
			return false
	return true


static func _area(p: PackedVector2Array) -> float:
	var a := 0.0
	for i in p.size():
		a += (p[i] as Vector2).cross(p[(i + 1) % p.size()])
	return a * 0.5


static func _ccw(p: PackedVector2Array) -> PackedVector2Array:
	if _area(p) < 0.0:
		p.reverse()
	return p


static func _nbs(c: Vector2i) -> Array:
	return [c + Vector2i(1, 0), c + Vector2i(-1, 0), c + Vector2i(0, 1), c + Vector2i(0, -1)]


static func _push(h: Array, v: Array) -> void:
	h.append(v)
	var i := h.size() - 1
	while i > 0:
		var p := (i - 1) >> 1
		if h[p][0] <= h[i][0]:
			break
		var t = h[p]
		h[p] = h[i]
		h[i] = t
		i = p


static func _pop(h: Array) -> Array:
	var top: Array = h[0]
	var last = h.pop_back()
	if not h.is_empty():
		h[0] = last
		var i := 0
		while true:
			var l := i * 2 + 1
			var r := l + 1
			var m := i
			if l < h.size() and h[l][0] < h[m][0]:
				m = l
			if r < h.size() and h[r][0] < h[m][0]:
				m = r
			if m == i:
				break
			var t = h[m]
			h[m] = h[i]
			h[i] = t
			i = m
	return top
