extends "res://tools/bake_gozzo.gd"
## Makes kit/props/gozzo/net.res (the man who throws a round net from his gozzo, H2) from the two files tools/kit/props/gozzo_new/net makes:
##   godot --headless --path godot -s res://tools/bake_net.gd -- --from=/tmp/gozzo_new/      (net.bin and parts.bin in there)
## "boat", "fish", "child": as in gozzo.res, for a boat whose man throws a net. "man", "net": one mesh each, every corner knowing the number of its
## point; "places", "turns", "net_places": where each point is at every kept moment (textures, shaders/moments.gdshaderinc). "drops": the little
## splashes and drops. The rest is numbers: when each moment is, how the boat rocks, where the child looks, where and when the leads meet the water.


func _initialize() -> void:
	var from := "/tmp/gozzo_new/"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--from="):
			from = a.trim_prefix("--from=")
	var head := _open(from + "parts.bin")
	var out := {"neck": Vector3(head.neck_at[0], head.neck_at[1], head.neck_at[2])}
	for k in ["boat", "fish", "child"]:
		out[k] = _meshes(k, head[k])[0]
	out["oar"] = _pair(_meshes("oar", head.oar)[0])
	var H := _open(from + "net.bin")
	out["man"] = _man(H.man_mesh)
	out["places"] = _texture(H.man, Image.FORMAT_RGBAH)
	out["turns"] = _texture(H.man_n, Image.FORMAT_RGBA8)
	out["net_places"] = _texture(H.net, Image.FORMAT_RGBAH)
	out["man_points"] = int(H.man.n)
	out["net_points"] = int(H.net.n)
	out["net"] = _net(int(H.NR), int(H.NS), int(H.NL), int(H.fish))
	out["drops"] = _drops(H)
	out["reach"] = float(H.rr[-1])
	for k in ["NR", "NS", "NL", "fps", "report"]:
		out[k] = H[k]
	out["at"] = PackedFloat32Array(H.times)
	out["parts"] = PackedInt32Array(H.parts)
	out["times"] = H.when
	out["roll"] = PackedFloat32Array(H.roll)
	out["pitch"] = PackedFloat32Array(H.pitch)
	var look := PackedVector2Array()
	for v in H.look:
		look.append(Vector2(deg_to_rad(v[0]), deg_to_rad(v[1])))
	out["look"] = look
	var lean := PackedVector2Array()
	for v in H.lean:
		lean.append(Vector2(deg_to_rad(v[0]), deg_to_rad(v[1])))
	out["lean"] = lean
	out["shape"] = Vector4(H.shape[0], H.shape[1], H.shape[2], H.shape[3])
	var oars := []                                               # where his oars are at each of 24 moments a second: handle's end, way, breadth; +x side and -x side
	for o in H.oars:
		oars.append(o.map(func(s): return [Vector3(s[0], s[1], s[2]), Vector3(s[3], s[4], s[5]), Vector3(s[6], s[7], s[8])]))
	out["oars"] = oars
	out["middle"] = Vector2(H.middle[0], H.middle[1])
	out["wide"] = float(H.wide)
	out["pulls"] = H.pulls
	out["first"] = Vector2(H.first[0], H.first[1])
	out["landed"] = PackedFloat32Array(H.landed)
	var res := Resource.new()
	res.set_meta("net", out)
	print("saved ", ResourceSaver.save(res, "res://kit/props/gozzo/net.res", ResourceSaver.FLAG_COMPRESS))
	quit()


func _open(path: String) -> Dictionary:
	file = FileAccess.open(path, FileAccess.READ)
	var n := file.get_32()
	base = 4 + n
	return JSON.parse_string(file.get_buffer(n).get_string_from_utf8())


## The two oars in one mesh, each in its own space (along +x from the handle's end); UV2.y: 0 the one over +x, 1 the other (shaders/oar_go.gdshader).
func _pair(one: ArrayMesh) -> ArrayMesh:
	var A := one.surface_get_arrays(0)
	var n: int = A[Mesh.ARRAY_VERTEX].size()
	var B := []
	B.resize(Mesh.ARRAY_MAX)
	for k in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_INDEX]:
		B[k] = A[k].duplicate()
		B[k].append_array(A[k])
	var idx: PackedInt32Array = B[Mesh.ARRAY_INDEX]
	for i in range(idx.size() / 2, idx.size()):
		idx[i] += n
	B[Mesh.ARRAY_INDEX] = idx
	var side := PackedVector2Array()
	for i in 2 * n:
		side.append(Vector2(0.0, 0.0 if i < n else 1.0))
	B[Mesh.ARRAY_TEX_UV2] = side
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, B)
	m.custom_aabb = AABB(Vector3(-4.2, -0.6, -3.0), Vector3(8.4, 2.2, 6.0))
	return m


func _texture(h: Dictionary, format: int) -> ImageTexture:
	print("texture %d x %d, %d points" % [h.w, h.h, h.n])
	return ImageTexture.create_from_image(Image.create_from_data(int(h.w), int(h.h), false, format, _bytes(h.data)))


func _man(h: Dictionary) -> ArrayMesh:
	var A := []
	A.resize(Mesh.ARRAY_MAX)
	A[Mesh.ARRAY_VERTEX] = _v3(h.v)
	A[Mesh.ARRAY_NORMAL] = _v3(h.n)
	A[Mesh.ARRAY_TEX_UV] = _bytes(h.uv).to_vector2_array()
	A[Mesh.ARRAY_TEX_UV2] = _bytes(h.pt).to_vector2_array()
	A[Mesh.ARRAY_INDEX] = _bytes(h.index).to_int32_array()
	var lods := _lighter(A)
	var says := []
	for e in lods:
		says.append("%d from %.3f" % [lods[e].size() / 3, e])
	print("man: %d triangles, %d corners; lighter: %s" % [A[Mesh.ARRAY_INDEX].size() / 3, A[Mesh.ARRAY_VERTEX].size(), ", ".join(says)])
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, A, [], lods)
	m.custom_aabb = AABB(Vector3(-1.2, -0.4, -1.4), Vector3(2.7, 2.4, 2.6))
	return m


## The net, its lead line, the hand line and the fish in one mesh (shaders/net_cord.gdshaderinc says what the numbers mean). Lighter for far off:
## every second or third row of knots, and the same corners.
func _net(nr: int, ns: int, nl: int, fish: int) -> ArrayMesh:
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var col := PackedColorArray()
	for i in nr:
		for j in ns + 1:
			v.append(Vector3.ZERO)
			uv.append(Vector2(float(j) / ns, i))
			uv2.append(Vector2(i * ns + j % ns, 0))
			col.append(Color(0, 0, 0))
	var wide := func(rows: Array, step: int) -> PackedInt32Array:
		var idx := PackedInt32Array()
		for r in rows.size() - 1:
			for j in range(0, ns, step):
				var a: int = rows[r] * (ns + 1) + j
				var b: int = rows[r + 1] * (ns + 1) + j
				idx.append_array([a, b, b + step, a, b + step, a + step])
		return idx
	var rest := PackedInt32Array()
	var ribbon := func(points: Array, kind: float, long_: float) -> void:
		var from := v.size()
		for k in points.size() - 1:
			for s in [-1.0, 1.0]:
				v.append(Vector3.ZERO)
				uv.append(Vector2(s, k * long_))
				uv2.append(Vector2(points[k], points[k + 1]))
				col.append(Color(kind / 4.0, 0, 0))
			if k > 0:
				var a := from + k * 2
				rest.append_array([a - 2, a - 1, a, a - 1, a + 1, a])
	var rim := range(ns + 2).map(func(j): return (nr - 1) * ns + j % ns)
	ribbon.call(rim, 1.0, 0.196)
	ribbon.call(range(nl).map(func(k): return nr * ns + k), 2.0, 0.065)
	for f in fish:
		var p := nr * ns + nl + f * 2
		var from := v.size()
		var shape := [Vector3(0, 0, 0.075)]
		for q in [[0.035, 0.008, 0.015], [0.0, 0.010, 0.018], [-0.045, 0.004, 0.008]]:
			for c in [Vector2(0, 1), Vector2(1, 0), Vector2(0, -1), Vector2(-1, 0)]:
				shape.append(Vector3(c.x * q[1], c.y * q[2], q[0]))
		shape.append_array([Vector3(0, 0.022, -0.080), Vector3(0, -0.020, -0.080)])
		for q in shape:
			v.append(q)
			uv.append(Vector2.ZERO)
			uv2.append(Vector2(p, f))
			col.append(Color(0.75, 0, 0))
		for c in 4:
			var d := (c + 1) % 4
			rest.append_array([from, from + 1 + c, from + 1 + d])
			for r in 2:
				var a := from + 1 + r * 4
				rest.append_array([a + c, a + 4 + c, a + 4 + d, a + c, a + 4 + d, a + d])
		rest.append_array([from + 9, from + 13, from + 11, from + 13, from + 14, from + 11])
	var even := range(0, nr - 1, 2)
	even.append(nr - 1)
	var full: PackedInt32Array = wide.call(range(nr), 1) + rest
	var less: PackedInt32Array = wide.call(even, 2) + rest
	var least: PackedInt32Array = wide.call(range(0, nr, 3), 4) + rest
	print("net: %d triangles, %d corners; lighter: %d, %d" % [full.size() / 3, v.size(), less.size() / 3, least.size() / 3])
	var A := []
	A.resize(Mesh.ARRAY_MAX)
	A[Mesh.ARRAY_VERTEX] = v
	A[Mesh.ARRAY_TEX_UV] = uv
	A[Mesh.ARRAY_TEX_UV2] = uv2
	A[Mesh.ARRAY_COLOR] = col
	A[Mesh.ARRAY_INDEX] = full
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, A, [], {0.07: less, 0.17: least})
	m.custom_aabb = AABB(Vector3(-1.2, -3.2, -3.4), Vector3(9.0, 6.4, 6.0))
	return m


## One little square for every drop: four corners that know where the drop starts, when, how fast and for how long.
func _drops(H: Dictionary) -> ArrayMesh:
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var c0 := PackedFloat32Array()
	var c1 := PackedFloat32Array()
	var idx := PackedInt32Array()
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var put := func(p: Vector3, way: Vector3, when: float, lasts: float, size: float) -> void:
		var a := v.size()
		idx.append_array([a, a + 1, a + 2, a, a + 2, a + 3])
		for q in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			v.append(p)
			uv.append(q)
			uv2.append(Vector2(size, 0))
			c0.append_array([p.x, p.y, p.z, when])
			c1.append_array([way.x, way.y, way.z, lasts])
	var mid := Vector3(H.middle[0], 0, H.middle[1])
	for s in H.splash:                                           # each lead goes in with a little crown
		var p := Vector3(s[0], 0.0, s[1])
		var out := (p - mid).normalized()
		for k in 10:
			var up := rng.randf_range(0.9, 3.0)
			var way := out * rng.randf_range(-0.5, 0.9) + Vector3(rng.randf_range(-0.4, 0.4), up, rng.randf_range(-0.4, 0.4))
			put.call(p + Vector3(rng.randf_range(-0.09, 0.09), 0, rng.randf_range(-0.09, 0.09)), way, float(s[2]) + rng.randf_range(0.0, 0.10), 2.0 * up / 9.8, rng.randf_range(0.007, 0.023))
	var n := v.size() / 4
	for d in H.drops:
		put.call(Vector3(d[0], d[1], d[2]), Vector3(d[3], d[4], d[5]), d[6], d[7], rng.randf_range(0.005, 0.012))
	print("drops: %d of the splash, %d from the net" % [n, v.size() / 4 - n])
	var A := []
	A.resize(Mesh.ARRAY_MAX)
	A[Mesh.ARRAY_VERTEX] = v
	A[Mesh.ARRAY_TEX_UV] = uv
	A[Mesh.ARRAY_TEX_UV2] = uv2
	A[Mesh.ARRAY_CUSTOM0] = c0
	A[Mesh.ARRAY_CUSTOM1] = c1
	A[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, A, [], {}, (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT))
	m.custom_aabb = AABB(Vector3(-0.6, -0.6, -3.2), Vector3(8.4, 2.6, 5.6))
	return m
