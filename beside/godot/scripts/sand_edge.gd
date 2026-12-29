class_name SandEdge
extends RefCounted
## Y3 (26 Dec 2026): where the paving of a lane, or the paving before a house, ends at open ground. It ended on a ruler's line. Now sand lies between
## the outer stones, some of them are half covered, a few lie a hand further out, and the ground's own earth shows between those.
## Only shapes and sums here: nothing reads the game. The picture is made in shaders/paving.gdshader ("sandy"), the numbers are in data/soft_foot.json, "edge".
## Every point of the paving carries how near an edge with open ground it is (its UV, two edges at the most): 1 on the edge, 0 at `reach` metres inside
## and less further in, more than 1 on the strip outside it. (Nothing else in the lanes' paving uses the UV.)
## Its colour's green says how high the paving stands over the ground there (step_col): on a lane that lies a hand higher the strip is a small bank of sand from
## the stones down to the ground; there no holes are made, for one looked down through them into a dark gap (seen in the real game, 26 Dec).


const Foot := preload("res://scripts/soft_foot.gd")

static var hour := Vector3.ONE                 # the trodden ground's colour at this hour (Look.ground, "packed"): the sand follows it


static func numbers() -> Dictionary:
	Foot.ready()
	return Foot.cfg.edge


## The numbers of the sand go to a floor's material (shaders/paving.gdshader).
static func set_up(m: ShaderMaterial) -> void:
	var E := numbers()
	m.set_shader_parameter("sandy", 1.0)
	m.set_shader_parameter("sand_far", near(-float(E.out), float(E.reach)))
	m.set_shader_parameter("sand_gap", float(E.gap))
	m.set_shader_parameter("sand_tex", load("res://textures/Ground081_c.jpg"))
	m.set_shader_parameter("sand_tile", float(E.tile))
	m.set_shader_parameter("g_packed", hour)
	m.set_shader_parameter("sand_col", Color(E.colour[0], E.colour[1], E.colour[2]))
	m.set_shader_parameter("sand_rise", Vector4(E.rise[0], E.rise[1], E.rise[2], E.ragged))


## The hour changes the ground's colour: the sand's too. mats = the field's materials by name.
static func at_hour(packed: Vector3, mats: Dictionary) -> void:
	if packed.is_equal_approx(hour):
		return
	hour = packed
	for k: String in mats:
		if k.begins_with("floor_lane_"):
			mats[k].set_shader_parameter("g_packed", packed)


## How near the edge a spot is that lies d metres inside it (less than nothing = outside).
static func near(d: float, reach: float) -> float:
	return 1.0 - d / reach


## Where the strip outside a corner has its outer point: `wide` metres from both edges (a and b point out of them), never further than twice that.
static func corner(a: Vector2, b: Vector2, wide: float) -> Vector2:
	var m := a + b
	if m.length_squared() < 0.09:
		return a * wide
	return (m / m.length() * minf(wide / maxf(m.length() * 0.5, 0.01), wide * 2.0))


## A paving's step down to the ground, h metres, as a colour (its green: 1 = none, 0 = 40 cm or more).
static func step_col(h: float) -> Color:
	return Color(1.0, 1.0 - clampf(h / 0.4, 0.0, 1.0), 1.0)


## One quad of paving, w = its corners, ys = their heights, open[i] = 1 where the edge from corner i to the next has open ground before it.
## ground = the height the ground is drawn at. Lays the paving, and the strip outside its open edges.
static func piece(mb: MeshBuilder, mat: String, w: Array, ys: Array, open: PackedByteArray, ground: Callable) -> void:
	var E := numbers()
	var reach := float(E.reach)
	var wide := float(E.out)
	var n := w.size()
	var mid := Vector2.ZERO
	var my := 0.0
	for i in n:
		mid += (w[i] as Vector2) / n
		my += float(ys[i]) / n
	var outs := []                                               # each edge's way out
	var free := PackedInt32Array()
	for i in n:
		var a: Vector2 = w[i]
		var ab := (w[(i + 1) % n] as Vector2) - a
		var o := Vector2(ab.y, -ab.x).normalized()
		if o.dot(a - mid) < 0.0:
			o = -o
		outs.append(o)
		if open[i] == 1 and ab.length() > 0.05:
			free.append(i)
	var step := 0.0                                              # (the strips first: they say how high it stands over the ground)
	for i in free:
		var k := (i + 1) % n
		var before := (i + n - 1) % n
		var p0: Vector2 = (w[i] as Vector2) + (corner(outs[i], outs[before], wide) if before in free else (outs[i] as Vector2) * wide)
		var p1: Vector2 = (w[k] as Vector2) + (corner(outs[i], outs[k], wide) if k in free else (outs[i] as Vector2) * wide)
		step = maxf(step, _strip(mb, mat, w[i], w[k], ys[i], ys[k], p0, p1, 1.0, 1.0, near(-wide, reach), ground))
	var col := step_col(step)
	var at := func(e: int, p: Vector2) -> float: return near(((w[e] as Vector2) - p).dot(outs[e]), reach)
	var both := func(e: int, g: int, p: Vector2) -> Vector2: return Vector2(at.call(e, p) if e >= 0 else 0.0, at.call(g, p) if g >= 0 else 0.0)
	if free.size() <= 2:
		var e := free[0] if free.size() > 0 else -1
		var g := free[1] if free.size() > 1 else -1
		for t: Array in ([[0, 1, 2], [0, 2, 3]] if n == 4 and (w[2] as Vector2).distance_to(w[3]) > 0.001 else [[0, 1, 2]]):
			mb.tri(mat, _at(w[t[0]], ys[t[0]]), _at(w[t[1]], ys[t[1]]), _at(w[t[2]], ys[t[2]]), Vector3.UP, col, both.call(e, g, w[t[0]]), both.call(e, g, w[t[1]]), both.call(e, g, w[t[2]]))
	else:                                                        # three or four: cut into halves of its edges, each of which is near two of them at the most
		for i in n:
			var k := (i + 1) % n
			var m := (w[i] as Vector2).lerp(w[k], 0.5)
			var ym := lerpf(ys[i], ys[k], 0.5)
			var own := i if i in free else -1
			for t: Array in [[w[i], ys[i], (i + n - 1) % n], [w[k], ys[k], k]]:
				var g: int = t[2] if t[2] in free else -1
				mb.tri(mat, _at(t[0], t[1]), _at(m, ym), _at(mid, my), Vector3.UP, col, both.call(own, g, t[0]), both.call(own, g, m), both.call(own, g, mid))


## The strip outside an edge from a to b, out to p0 and p1: it comes down from the paving to the ground. Gives back how far, metres.
static func _strip(mb: MeshBuilder, mat: String, a: Vector2, b: Vector2, ya: float, yb: float, p0: Vector2, p1: Vector2, na: float, nb: float, far: float, ground: Callable) -> float:
	var over := float(numbers().over)
	var dip := float(numbers().dip)
	var g0 := clampf(float(ground.call(p0)) + over, ya - 0.4, ya + 0.15)
	var g1 := clampf(float(ground.call(p1)) + over, yb - 0.4, yb + 0.15)
	g0 -= maxf(ya - g0, 0.0) * dip
	g1 -= maxf(yb - g1, 0.0) * dip
	var h := maxf(ya - g0, yb - g1)
	h = maxf(h, maxf(ya - float(ground.call(a)), yb - float(ground.call(b))))      # (beside a lane dug into a slope the ground is lowest right at the stones and rises again: a small ditch)
	h = maxf(h, (ya + yb + g0 + g1) * 0.5 - 2.0 * float(ground.call((a + b + p0 + p1) * 0.25)))
	mb.quad(mat, _at(a, ya), _at(b, yb), _at(p1, g1), _at(p0, g0), Vector3.UP, step_col(h), [Vector2(na, 0), Vector2(nb, 0), Vector2(far - 1.0 + nb, 0), Vector2(far - 1.0 + na, 0)])
	return h


static func _at(p: Vector2, y: float) -> Vector3:
	return Vector3(p.x, y, p.y)


## A lane's floor, put down when all of its pieces are known. P = pieces [number i, material, a, b, na, nb, ya, yb, ta, tb, up], in order; open = for each side
## (0: the one its normals point to) one byte a piece: 0 = nothing to do, 1 = open ground, 2 = edging stones with open ground beyond them (sand only between the
## stones); ends = is there open ground past its first and its last point; hw = half its width.
static func lane(mb: MeshBuilder, P: Array, open: Array, ends: Array, hw: float, ground: Callable) -> void:
	var E := numbers()
	var reach := float(E.reach)
	var wide := float(E.out)
	var stop := float(E.stop)
	var kerbed := float(E.kerbed)
	var done := PackedFloat32Array([0.0])
	for e: Array in P:
		done.append(done[-1] + (e[2] as Vector2).distance_to(e[3]))
	var whole := done[-1]
	var left: PackedByteArray = open[0]
	var right: PackedByteArray = open[1]
	for q in P.size():
		var e: Array = P[q]
		var i: int = e[0]
		if left[i] == 0 and right[i] == 0 and (done[q] >= reach or not ends[0]) and (whole - done[q + 1] >= reach or not ends[1]):      # (between houses: as before)
			var na0: Vector2 = e[4] * hw
			var nb0: Vector2 = e[5] * hw
			var ya: float = e[6] + 0.05
			var yb: float = e[7] + 0.05
			mb.quad(e[1], _at(e[2] - na0, ya - e[8]), _at(e[2] + na0, ya + e[8]), _at(e[3] + nb0, yb + e[9]), _at(e[3] - nb0, yb - e[9]), e[10])
			continue
		var a: Vector2 = e[2]
		var b: Vector2 = e[3]
		var na: Vector2 = e[4]
		var nb: Vector2 = e[5]
		var before: int = P[q - 1][0] if q > 0 else -9
		var after: int = P[q + 1][0] if q + 1 < P.size() else -9
		var first: bool = ends[0] and done[q] < reach and i == q                 # (the pieces up to here are all floor: no steps between it and the end)
		var last: bool = ends[1] and whole - done[q + 1] < reach
		var at := [[0.0, 0.0], [0.0, 0.0]]                       # how near the edge its own two corners are, on each side
		for s in 2:
			var o: int = open[s][i]
			if o == 0:
				continue
			var most := 1.0 if o == 1 else kerbed
			at[s] = [most - (0.0 if (before == i - 1 and open[s][before] > 0) or (q == 0 and ends[0]) else stop), most - (0.0 if (after == i + 1 and open[s][after] > 0) or (q == P.size() - 1 and ends[1]) else stop)]
		var in_a := 0.0                                          # how near the lane's end, at both ends of this piece
		var in_b := 0.0
		if first:
			in_a = near(done[q], reach)
			in_b = near(done[q + 1], reach)
		elif last:
			in_a = near(whole - done[q], reach)
			in_b = near(whole - done[q + 1], reach)
		var past := hw / reach
		var end_step := 0.0
		if first or last:
			var c: Vector2 = P[0][2] - (P[0][3] - P[0][2]).normalized() * wide if first else P[-1][3] + (P[-1][3] - P[-1][2]).normalized() * wide
			end_step = (P[0][6] if first else P[-1][7]) + 0.05 - float(ground.call(c)) - float(E.over)
		for s in 2:                                              # each half of its width looks to its own side
			var sg := 1.0 if s == 0 else -1.0
			var a1 := a + na * hw * sg
			var b1 := b + nb * hw * sg
			var u0 := Vector2(at[s][0], in_a)
			var u1 := Vector2(at[s][1], in_b)
			var m0 := Vector2(at[s][0] - past if open[s][i] > 0 else 0.0, in_a)
			var m1 := Vector2(at[s][1] - past if open[s][i] > 0 else 0.0, in_b)
			var h := 0.4 if open[s][i] == 2 else (end_step if first or last else 0.0)
			if open[s][i] == 1:
				var t := (b - a).normalized()
				var p0 := a1 + na * sg * wide - (t * wide if q == 0 and ends[0] else Vector2.ZERO)
				var p1 := b1 + nb * sg * wide + (t * wide if q == P.size() - 1 and ends[1] else Vector2.ZERO)
				h = _strip(mb, e[1], a1, b1, e[6] + e[8] * sg + 0.05, e[7] + e[9] * sg + 0.05, p0, p1, at[s][0], at[s][1], near(-wide, reach), ground)
			mb.quad(e[1], _at(a, e[6] + 0.05), _at(a1, e[6] + e[8] * sg + 0.05), _at(b1, e[7] + e[9] * sg + 0.05), _at(b, e[7] + 0.05), e[10], step_col(maxf(h, end_step if first or last else 0.0)), [m0, u0, u1, m1])
	for k in 2:                                                  # and across its ends
		if not ends[k] or P.is_empty():
			continue
		var e: Array = P[0] if k == 0 else P[-1]
		var c: Vector2 = e[2] if k == 0 else e[3]
		var nn: Vector2 = e[4] if k == 0 else e[5]
		var y: float = (e[6] if k == 0 else e[7]) + 0.05
		var tl: float = e[8] if k == 0 else e[9]
		var t: Vector2 = ((e[3] as Vector2) - (e[2] as Vector2)).normalized() * (-1.0 if k == 0 else 1.0)
		var i: int = e[0]
		var l := c + nn * hw
		var r := c - nn * hw
		_strip(mb, e[1], l, r, y + tl, y - tl, l + t * wide + (nn * wide if open[0][i] == 1 else Vector2.ZERO), r + t * wide - (nn * wide if open[1][i] == 1 else Vector2.ZERO), 1.0, 1.0, near(-wide, reach), ground)
