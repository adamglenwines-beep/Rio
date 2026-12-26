class_name PadFronts
## KA7 (27 Dec 2026, Adam's photo 17): where houses stand right behind the edge of a piazza that was cut into the slope. There the house holds the
## hill back: the piazza's own wall stops at the house and goes on after it, and the paving runs up to the house. The sums only; PlotField
## (pad_fronts, _draw_pad, _pad_stones, _cut_pads) uses them. Numbers: data/levelling.json `fronts`.
##
## A front here is {"a0", "a1" (from which direction to which, seen from the piazza's middle; a1 may lie past a whole turn), "a", "t" (directions
## and how far off the house front is in each)}.

const ROUND := 360                         # in how many directions the edge is looked at


## at = the piazza's middle; rim(a) = how far its levelled ground reaches in direction a; houses = [[outline, how far behind the edge its front may be]].
static func find(at: Vector2, rim: Callable, houses: Array) -> Array:
	var ts := PackedFloat32Array()
	var any := false
	for i in ROUND:
		ts.append(front(at, TAU * i / ROUND, rim, houses))
		any = any or is_finite(ts[i])
	if not any:
		return []
	var start := -1
	for i in ROUND:
		if not is_finite(ts[i]):
			start = i
			break
	var out := []
	if start < 0:                                              # houses all round it
		var f := {"a0": 0.0, "a1": TAU, "a": PackedFloat32Array(), "t": PackedFloat32Array()}
		for i in ROUND + 1:
			f.a.append(TAU * i / ROUND)
			f.t.append(ts[i % ROUND])
		return [f]
	var cur := {}
	for j in range(1, ROUND + 1):
		var i := start + j
		var a := TAU * i / ROUND
		var t := ts[i % ROUND]
		if is_finite(t):
			if cur.is_empty():
				var e := _edge(at, a, a - TAU / ROUND, rim, houses)
				cur = {"a0": e[0], "a1": a, "a": PackedFloat32Array([e[0]]), "t": PackedFloat32Array([e[1]])}
			cur.a.append(a)
			cur.t.append(t)
		elif not cur.is_empty():
			var e := _edge(at, a - TAU / ROUND, a, rim, houses)
			cur.a.append(e[0])
			cur.t.append(e[1])
			cur.a1 = e[0]
			if not out.is_empty() and (float(cur.a0) - float(out[-1].a1)) * float(cur.t[0]) < 0.12:   # (two houses with a crack between them are one front)
				out[-1].a.append_array(cur.a)
				out[-1].t.append_array(cur.t)
				out[-1].a1 = cur.a1
			else:
				out.append(cur)
			cur = {}
	return out


## Where between direction `yes` (a house is there) and `no` it ends: [direction, how far off the house is there].
static func _edge(at: Vector2, yes: float, no: float, rim: Callable, houses: Array) -> Array:
	var t := front(at, yes, rim, houses)
	for k in 10:
		var m := (yes + no) * 0.5
		var tm := front(at, m, rim, houses)
		if is_finite(tm):
			yes = m
			t = tm
		else:
			no = m
	return [yes, t]


## How far off the front of a house is in this direction, or INF: none there, or too far behind the edge.
static func front(at: Vector2, a: float, rim: Callable, houses: Array) -> float:
	var d := Vector2.from_angle(a)
	var R := float(rim.call(a))
	var p := at + d * maxf(0.5, R - 1.4)
	var best := INF
	for h in houses:
		var q := at + d * (R + float(h[1]))
		var poly: PackedVector2Array = h[0]
		var near := INF
		for i in poly.size():
			var x = Geometry2D.segment_intersects_segment(p, q, poly[i], poly[(i + 1) % poly.size()])
			if x != null:
				near = minf(near, at.distance_to(x))
		if near < best and not Geometry2D.is_point_in_polygon(p, poly):
			best = near
	return best


## Which of these fronts lies in this direction, or -1.
static func which(fronts: Array, a: float) -> int:
	for i in fronts.size():
		if fposmod(a - float(fronts[i].a0), TAU) <= float(fronts[i].a1) - float(fronts[i].a0):
			return i
	return -1


## How far off the house is in this direction.
static func far(f: Dictionary, a: float) -> float:
	var x := float(f.a0) + fposmod(a - float(f.a0), TAU)
	var A: PackedFloat32Array = f.a
	var i := clampi(A.bsearch(x), 1, A.size() - 1)
	return lerpf(f.t[i - 1], f.t[i], clampf(inverse_lerp(A[i - 1], A[i], x), 0.0, 1.0) if A[i] > A[i - 1] else 1.0)


## A spot just inside the house at one end of a front, for the piazza's wall to run into: the end is at direction a, the front lies on the side `turn` of it.
static func into(at: Vector2, f: Dictionary, a: float, turn: float) -> Vector2:
	var b := a + turn * 0.2 / maxf(1.0, far(f, a))
	return at + Vector2.from_angle(b) * (far(f, b) + 0.2)
