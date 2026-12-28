extends RefCounted
## D1 (plots, checks and cliffs run): the bushes of the sea cliffs (lentisk, caper, spurge): thick green cushions that grow out of the rock
## and hang down in front of it. +Z is out of the face, +Y up. One mesh holds the bush three times: with all its leaves for close by, with
## fewer and bigger ones, and as a few plain lumps for far away; Godot picks by distance, as it does with its own reduced copies.
## Numbers: data/cliff_look.json solid.bush


## The shapes, each an ArrayMesh about a metre across, hanging down about as much.
static func shapes(C: Dictionary) -> Array:
	var out := []
	for i in (C.colours as Array).size():
		out.append(_bush(C, i))
	return out


static func _bush(C: Dictionary, which: int) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7100 + which
	var CC: Array = C.colours[which]
	var leaf := Color(CC[0], CC[1], CC[2])
	# round lumps side by side, then a tail or two of smaller ones hanging down: [middle, half its size each way]
	var lumps := [[Vector3(rng.randf_range(-0.08, 0.08), 0.08, 0.10), Vector3(0.32, 0.26, 0.30)]]
	for s in [-1.0, 1.0]:
		var r := rng.randf_range(0.19, 0.27)
		lumps.append([Vector3(s * rng.randf_range(0.22, 0.36), rng.randf_range(-0.10, 0.14), rng.randf_range(0.04, 0.14)), Vector3(r * 1.15, r * 0.9, r)])
	for k in 2:
		var x := rng.randf_range(0.08, 0.30) * (1.0 if k == 0 else -1.0)
		var y := -0.18
		var r := rng.randf_range(0.17, 0.23)
		for j in (2 if k == 0 else 1):
			lumps.append([Vector3(x, y, 0.16 - 0.03 * j), Vector3(r, r * 1.35, r * 0.75)])
			x += rng.randf_range(-0.10, 0.10)
			y -= r * 1.5
			r *= 0.72
	var A := {"v": PackedVector3Array(), "n": PackedVector3Array(), "c": PackedColorArray(), "u": PackedVector2Array(), "s": PackedVector2Array()}
	var near := _lumps(A, lumps, leaf * float(C.inside), 0.74, rng)       # the dark middle, so that nothing is seen through
	var some := near.duplicate()
	near.append_array(_leaves(A, lumps, leaf, C, 0, rng))
	some.append_array(_leaves(A, lumps, leaf, C, 1, rng))
	var few := _lumps(A, lumps, leaf * float(C.outside), 1.02, rng)
	few.append_array(_leaves(A, lumps, leaf, C, 2, rng))
	var M := []
	M.resize(Mesh.ARRAY_MAX)
	M[Mesh.ARRAY_VERTEX] = A.v
	M[Mesh.ARRAY_NORMAL] = A.n
	M[Mesh.ARRAY_COLOR] = A.c
	M[Mesh.ARRAY_TEX_UV] = A.u
	M[Mesh.ARRAY_TEX_UV2] = A.s
	M[Mesh.ARRAY_INDEX] = near
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, M, [], {float(C.copies[0]): some, float(C.copies[1]): few})
	return m


## Each lump as eight faces with round light.
static func _lumps(A: Dictionary, lumps: Array, c: Color, big: float, rng: RandomNumberGenerator) -> PackedInt32Array:
	var idx := PackedInt32Array()
	for L in lumps:
		var o: int = A.v.size()
		var turn := rng.randf() * TAU
		for k in 6:
			var d := Vector3(0, 1.0 if k == 0 else -1.0, 0) if k < 2 else Vector3(cos(turn + k * PI * 0.5), rng.randf_range(-0.25, 0.25), sin(turn + k * PI * 0.5)).normalized()
			A.v.append(L[0] + d * L[1] * big)
			A.n.append((d + Vector3.UP * 0.3).normalized())
			A.c.append(c * lerpf(0.7, 1.15, d.y * 0.5 + 0.5))
			A.u.append(Vector2.ZERO)
			A.s.append(Vector2(-9.0, 0.0))                    # no sprig: solid
		for k in 4:
			var p := o + 2 + k
			var q := o + 2 + (k + 1) % 4
			idx.append_array([o, p, q, o + 1, q, p])
	return idx


## Sprigs all over the lumps, lying half along the lump and half sticking out. Close by each is a four-sided card on which the shader leaves
## only a stem with small leaves on both sides (ARRAY_TEX_UV2: -1 to 1 across, 0 to 1 along); far off a plain three-sided leaf.
static func _leaves(A: Dictionary, lumps: Array, leaf: Color, C: Dictionary, set_: int, rng: RandomNumberGenerator) -> PackedInt32Array:
	var idx := PackedInt32Array()
	var whole := 0.0
	for L in lumps:
		whole += L[1].x * L[1].y
	for L in lumps:
		for i in int(ceilf(float(C.leaves[set_]) * L[1].x * L[1].y / whole)):
			var y := rng.randf_range(-0.6, 1.0)
			var a := rng.randf_range(-0.62, 0.62) * PI + PI * 0.5                 # few at the back, which is in the rock
			var d := Vector3(cos(a) * sqrt(1.0 - y * y), y, sin(a) * sqrt(1.0 - y * y))
			var p: Vector3 = L[0] + d * L[1] * rng.randf_range(0.74, 0.95)
			var along := d.cross(Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1))).normalized()
			along = (along + d * rng.randf_range(0.35, 1.1) + Vector3(0, -float(C.droop), 0)).normalized()
			var side := along.cross(d).normalized() * float(C.wide[set_]) * rng.randf_range(0.7, 1.2)
			var tip := p + along * float(C.long[set_]) * rng.randf_range(0.65, 1.3)
			# light and dark sprigs, and here and there a dry one
			var c := leaf * rng.randf_range(0.7, 1.4) * lerpf(0.55, 1.25, d.y * 0.5 + 0.5) * lerpf(0.7, 1.0, clampf(d.z + 0.4, 0.0, 1.0))
			if rng.randf() < float(C.dry):
				c = c.lerp(Color(C.dry_colour[0], C.dry_colour[1], C.dry_colour[2]), 0.6)
			var n := (d + Vector3.UP * 0.35 + side.normalized() * rng.randf_range(-0.3, 0.3)).normalized()
			var o: int = A.v.size()
			if set_ < 2:
				for e in [[p - side, -1.0, 0.0], [p + side, 1.0, 0.0], [tip + side, 1.0, 1.0], [tip - side, -1.0, 1.0]]:
					A.v.append(e[0])
					A.n.append(n)
					A.c.append(c)
					A.u.append(Vector2(0.5, 0.4 * float(e[2])))
					A.s.append(Vector2(e[1], e[2]))
				idx.append_array([o, o + 1, o + 2, o, o + 2, o + 3])
				continue
			for e in [[p, 0.6], [tip - side, 1.2], [tip + side - along * float(C.long[set_]) * 0.3, 1.0]]:      # blunt at the end, not a thorn
				A.v.append(e[0])
				A.n.append(n)
				A.c.append(c * float(e[1]))
				A.u.append(Vector2(0.5, 0.35 if e[1] > 0.9 else 0.0))
				A.s.append(Vector2(-9.0, 0.0))
			var out: bool = (A.v[o + 1] - p).cross(A.v[o + 2] - p).dot(d) > 0.0
			idx.append_array([o, o + 2, o + 1] if out else [o, o + 1, o + 2])       # clockwise seen from outside
	return idx
