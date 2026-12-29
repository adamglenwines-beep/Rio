class_name PadFronts
## KA7 (27 Dec 2026, Adam's photo 17): where houses stand right behind the edge of a piazza that was cut into the slope. There the house holds the
## hill back: the piazza's own wall stops at the house and goes on after it, and the paving runs up to the house. The sums only; PlotField
## (pad_fronts, _draw_pad, _pad_stones, _cut_pads) uses them. Numbers: data/levelling.json `fronts`.
##
## A front here is {"a0", "a1" (from which direction to which, seen from the piazza's middle; a1 may lie past a whole turn), "a", "t" (directions
## and how far off the house front is in each)}, and "run0", "run1": over how many metres the paving rises to the hill at that end (rise()), 0 = a wall ends it.

const ROUND := 360                         # in how many directions the edge is looked at
const FACING := 0.35                       # a house wall faces the piazza while it is less than about 70 degrees off square to the look from the middle; else it runs away from it, along a side lane


## at = the piazza's middle; rim(a) = how far its levelled ground reaches in direction a; houses = [[outline, how far behind the edge its front may be,
## how far behind the edge it may go on to its corner]]; goes_on(p) = may a front go on past this spot before the house (to_the_corner)?
static func find(at: Vector2, rim: Callable, houses: Array, goes_on := Callable()) -> Array:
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
			out.append(cur)
			cur = {}
	if goes_on.is_valid():
		for f in out:
			to_the_corner(at, f, rim, houses, goes_on)
	var one := []
	for f in out:
		if not one.is_empty() and (float(f.a0) - float(one[-1].a1)) * float(f.t[0]) < 0.12:   # (two houses with a crack between them are one front)
			one[-1].a.append_array(f.a)
			one[-1].t.append_array(f.t)
			one[-1].a1 = f.a1
		else:
			one.append(f)
	return one


## A front that stops in the middle of a house, because the house stands further and further behind the edge, goes on along it to the house's corner:
## else the piazza ended before its door, with the hill over half of the sill.
static func to_the_corner(at: Vector2, f: Dictionary, rim: Callable, houses: Array, goes_on: Callable) -> void:
	for turn: float in [-1.0, 1.0]:
		var A: PackedFloat32Array = f.a
		var T: PackedFloat32Array = f.t
		var a: float = f.a1 if turn > 0.0 else f.a0
		var in_it := at + Vector2.from_angle(a - turn * 0.01) * (far(f, a - turn * 0.01) + 0.05)
		var own := houses.filter(func(h): return h.size() > 2 and Geometry2D.is_point_in_polygon(in_it, h[0]))
		if own.is_empty():
			continue
		var look := func(b: float) -> float:                     # how far off this same house is there, or INF: another, none, or its side
			var t := front(at, b, rim, [[own[0][0], own[0][2]]], true)
			return t if is_finite(t) and t <= front(at, b, rim, houses) + 0.01 and goes_on.call(at + Vector2.from_angle(b) * (t - 0.3)) else INF
		var b := a
		while f.a1 - f.a0 < TAU - 0.05:
			b += turn * TAU / ROUND
			var t: float = look.call(b)
			var last := not is_finite(t)
			if last:
				var yes := b - turn * TAU / ROUND
				var no := b
				for k in 10:
					var m := (yes + no) * 0.5
					if is_finite(look.call(m)):
						yes = m
					else:
						no = m
				b = yes
				t = look.call(yes)
				if absf(b - (f.a1 if turn > 0.0 else f.a0)) < 0.0005 or not is_finite(t):
					break
			A.insert(A.size() if turn > 0.0 else 0, b)
			T.insert(T.size() if turn > 0.0 else 0, t)
			f["a1" if turn > 0.0 else "a0"] = b
			if last:
				break
		f.a = A
		f.t = T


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
## facing = only a wall that faces the piazza.
static func front(at: Vector2, a: float, rim: Callable, houses: Array, facing := false) -> float:
	var d := Vector2.from_angle(a)
	var R := float(rim.call(a))
	var p := at + d * maxf(0.5, R - 1.4)
	var best := INF
	var square := true
	for h in houses:
		var q := at + d * (R + float(h[1]))
		var poly: PackedVector2Array = h[0]
		var near := INF
		var sq := true
		for i in poly.size():
			var x = Geometry2D.segment_intersects_segment(p, q, poly[i], poly[(i + 1) % poly.size()])
			if x != null and at.distance_to(x) < near:
				near = at.distance_to(x)
				sq = absf((poly[(i + 1) % poly.size()] - poly[i]).normalized().cross(d)) > FACING
		if near < best and not Geometry2D.is_point_in_polygon(p, poly):
			best = near
			square = sq
	return best if square or not facing else INF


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


## Does the front stop somewhere along a house (it stands further and further behind the edge there), not at its corner? A wall would run into the middle of the house, before its door perhaps.
static func midway(at: Vector2, f: Dictionary, a: float, houses: Array) -> bool:
	var p := at + Vector2.from_angle(a) * far(f, a)
	return not houses.any(func(h): return Array(h[0]).any(func(c: Vector2): return c.distance_to(p) < 0.4))


## How much of the hill's height the paving has taken on in this direction: 0 along the house, up to 1 at an end where it runs out to the hill.
static func rise(f: Dictionary, a: float) -> float:
	var out := 0.0
	var here := Vector2.from_angle(a) * far(f, a)              # (measured along the house, which may stand at an angle)
	for e in [["run0", f.a0, f.t[0]], ["run1", f.a1, f.t[-1]]]:
		if float(f.get(e[0], 0.0)) > 0.0:
			out = maxf(out, 1.0 - here.distance_to(Vector2.from_angle(e[1]) * float(e[2])) / float(f[e[0]]))
	return clampf(out, 0.0, 1.0)


## A spot just inside the house at one end of a front, for the piazza's wall to run into: the end is at direction a, the front lies on the side `turn` of it.
static func into(at: Vector2, f: Dictionary, a: float, turn: float) -> Vector2:
	var b := a + turn * 0.2 / maxf(1.0, far(f, a))
	return at + Vector2.from_angle(b) * (far(f, b) + 0.2)
