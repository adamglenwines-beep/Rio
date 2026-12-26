extends SceneTree
## T3-net (25 Dec 2026): the tartana's net, worked out by tools/kit/props/big_boats/net (tarsim.py, pack.py), -> kit/props/bigboats/tar_net.res: a mesh of its knots
## and a texture with the place of every knot at every moment (8 a second).
##   godot --headless --path godot -s res://tools/bake_tar_net.gd -- --from=<folder with tarnet.bin and tarnet.json>

func _init() -> void:
	var from := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--from="):
			from = a.trim_prefix("--from=")
	var H: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(from + "/tarnet.json"))
	var nu := int(H.nu)
	var nv := int(H.nv)
	var raw := FileAccess.get_file_as_bytes(from + "/tarnet.bin")
	var img := Image.create_from_data(nu * nv, int(H.moments), false, Image.FORMAT_RGBH, raw)
	var V := PackedVector3Array()
	var uv := PackedVector2Array()
	var id := PackedInt32Array()
	for i in nu:
		for j in nv:
			V.append(Vector3(i, j, 0))                         # which knot it is; the shader looks up where that is
			uv.append(Vector2(float(i) / (nu - 1), float(j) / (nv - 1)))
	for i in nu - 1:
		for j in nv - 1:
			var a := i * nv + j
			id.append_array([a, a + nv, a + 1, a + 1, a + nv, a + nv + 1])
	var off := PackedVector3Array()                            # corks: a small ball on every third knot of the upper edge (UV2.x = 1), `off` from the knot
	off.resize(V.size())
	var kind := PackedVector2Array()
	kind.resize(V.size())
	for i in range(0, nu, 3):
		var first := V.size()
		for r in 5:
			for q in 7:
				var a := q / 6.0 * TAU
				var b := r / 4.0 * PI
				V.append(Vector3(i, 0, 0))
				uv.append(Vector2(q / 6.0, r / 4.0))
				off.append(Vector3(sin(b) * cos(a), cos(b), sin(b) * sin(a)))
				kind.append(Vector2(1, 0))
		for r in 4:
			for q in 6:
				var a := first + r * 7 + q
				id.append_array([a, a + 1, a + 7, a + 1, a + 8, a + 7])
	var A := []
	A.resize(Mesh.ARRAY_MAX)
	A[Mesh.ARRAY_VERTEX] = V
	A[Mesh.ARRAY_TEX_UV] = uv
	A[Mesh.ARRAY_NORMAL] = off
	A[Mesh.ARRAY_TEX_UV2] = kind
	A[Mesh.ARRAY_INDEX] = id
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, A)
	m.custom_aabb = AABB(Vector3(-1, -5, -8), Vector3(11, 8, 15))
	var out := Resource.new()
	var ends := PackedVector3Array()                           # where the wings' ends (cork side) are: [after, fore] of every moment, for the lines to the poles
	for f in int(H.moments):
		for i: int in [0, (nu - 1) * nv]:
			var c := img.get_pixel(i, f)
			ends.append(Vector3(c.r, c.g, c.b))
	H["ends"] = ends
	var bag := PackedVector3Array()                            # try 2: the bag with the fish: [its neck in the after man's hands, in the fore man's, its middle] of every moment
	for p: Array in H.bag:
		bag.append(Vector3(p[0], p[1], p[2]))
	H["bag"] = bag
	H["mesh"] = m
	H["places"] = ImageTexture.create_from_image(img)
	out.set_meta("net", H)
	print("saved ", ResourceSaver.save(out, "res://kit/props/bigboats/tar_net.res", ResourceSaver.FLAG_COMPRESS))
	quit()
