extends RefCounted
## D1 (plots, checks and cliffs run): broken pieces of the cliffs' own rock: blocks with flat faces and sharp corners, as they come off
## the beds. They lie at the foot by the water and where the rock ends in the grass. Each is a box with its sides at a slant and some of
## its corners struck off, about a metre long, its middle at the origin. Numbers: data/cliff_look.json solid.block


static func shapes(C: Dictionary) -> Array:
	var out := []
	for i in int(C.shapes):
		out.append(_block(C, i))
	return out


static func _block(C: Dictionary, which: int) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5200 + which
	var half := Vector3(1.0, rng.randf_range(C.deep[0], C.deep[1]), rng.randf_range(C.thin[0], C.thin[1])) * 0.5
	var sides := []                                               # planes: the way they face, how far from the middle
	for a in 3:
		for s: float in [-1.0, 1.0]:
			var n := Vector3.ZERO
			n[a] = s
			n = (n + Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1)) * float(C.slant)).normalized()
			sides.append(Plane(n, half[a] * rng.randf_range(0.85, 1.05)))
	for k in rng.randi_range(int(C.struck[0]), int(C.struck[1])):
		var to := Vector3(rng.randf_range(0.15, 1.0) * (1.0 if rng.randf() < 0.5 else -1.0), rng.randf_range(0.15, 1.0) * (1.0 if rng.randf() < 0.5 else -1.0),
			rng.randf_range(0.0, 1.0) * (1.0 if rng.randf() < 0.5 else -1.0))
		var n := (to / half).normalized()                         # square to the line from the middle to that corner, as the box lies
		var reach := absf(n.x) * half.x + absf(n.y) * half.y + absf(n.z) * half.z
		sides.append(Plane(n, reach * rng.randf_range(C.keep[0], C.keep[1])))
	var v := PackedVector3Array()
	var nr := PackedVector3Array()
	var c := PackedColorArray()
	var u := PackedVector2Array()
	var idx := PackedInt32Array()
	for i in sides.size():
		var p: Plane = sides[i]
		var e := p.normal.cross(Vector3.UP if absf(p.normal.y) < 0.8 else Vector3.RIGHT).normalized()
		var f := p.normal.cross(e)
		var mid := p.normal * p.d
		var poly := PackedVector3Array([mid + (e + f) * 4.0, mid + (e - f) * 4.0, mid + (-e - f) * 4.0, mid + (f - e) * 4.0])
		for j in sides.size():                                    # what the other sides leave of it
			if j != i and not poly.is_empty():
				poly = Geometry3D.clip_polygon(poly, sides[j])
		if poly.size() < 3:
			continue
		var o := v.size()
		var tone := rng.randf_range(0.0, 1.0)
		for q in poly:
			v.append(q)
			nr.append(p.normal.lerp(q.normalized(), float(C.round)).normalized())     # a little rounded by the light, so that the corners look worn
			c.append(Color(tone, 0.0, 0.0))
			u.append(Vector2(e.dot(q), f.dot(q)))
		var turned := (poly[1] - poly[0]).cross(poly[2] - poly[0]).dot(p.normal) > 0.0
		for k in range(1, poly.size() - 1):
			idx.append_array([o, o + k + 1, o + k] if turned else [o, o + k, o + k + 1])        # clockwise seen from outside
	var M := []
	M.resize(Mesh.ARRAY_MAX)
	M[Mesh.ARRAY_VERTEX] = v
	M[Mesh.ARRAY_NORMAL] = nr
	M[Mesh.ARRAY_COLOR] = c
	M[Mesh.ARRAY_TEX_UV] = u
	M[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, M)
	return m
