extends SceneTree
## D1 (plots, checks and cliffs run), step 3 of 3 of making the cliffs: packs what tools/cliffs/make_cliffs.py wrote into
## kit/cliffs/<island>.res. Run all three with tools/cliffs/bake.sh. godot --headless --path godot -s res://tools/pack_cliffs.gd -- --from=<dir>
## Every piece loses the points it can spare (solid.spare, metres) and gets Godot's own reduced copies for further off.
## The result, in the resource's meta "skin": {"tiles": [ArrayMesh], "brow", "ledge", "stone", "shore": spots as x, y, z and the way the
## face looks, "cover": how much of each metre of ground is rock, 0 to 255, "n": points across}.

func _init() -> void:
	var from := "/tmp/cliffs"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--from="):
			from = a.trim_prefix("--from=")
	var C: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/cliff_look.json")).solid
	for f in DirAccess.get_files_at(from):
		if f.ends_with(".clf"):
			_pack(from + "/" + f.get_basename(), f.get_basename(), float(C.spare))
	quit()


func _pack(from: String, isle: String, spare: float) -> void:
	var t0 := Time.get_ticks_msec()
	var out := {"tiles": [], "brow": PackedVector3Array(), "ledge": PackedVector3Array(), "stone": PackedVector3Array(), "shore": PackedVector3Array()}
	var f := FileAccess.open(from + ".clf", FileAccess.READ)
	var was := 0
	var tris := 0
	var pts := 0
	var far := 0
	for i in f.get_32():
		var nv := f.get_32()
		var ni := f.get_32()
		var A := []
		A.resize(Mesh.ARRAY_MAX)
		A[Mesh.ARRAY_VERTEX] = f.get_buffer(nv * 12).to_vector3_array()
		A[Mesh.ARRAY_NORMAL] = f.get_buffer(nv * 12).to_vector3_array()
		A[Mesh.ARRAY_COLOR] = f.get_buffer(nv * 16).to_color_array()
		A[Mesh.ARRAY_TEX_UV] = f.get_buffer(nv * 8).to_vector2_array()
		A[Mesh.ARRAY_TEX_UV2] = f.get_buffer(nv * 8).to_vector2_array()
		A[Mesh.ARRAY_INDEX] = f.get_buffer(ni * 4).to_int32_array()
		was += ni / 3
		var im := _reduced(A)
		var best := -1
		for k in im.get_surface_lod_count(0):
			if im.get_surface_lod_size(0, k) <= spare:
				best = k
		if best >= 0:
			A = _only(A, im.get_surface_lod_indices(0, best))
			im = _reduced(A)
		tris += (A[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
		pts += (A[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
		var last := im.get_surface_lod_count(0) - 1
		far += (im.get_surface_lod_indices(0, last).size() if last >= 0 else (A[Mesh.ARRAY_INDEX] as PackedInt32Array).size()) / 3
		out.tiles.append(im.get_mesh())
	var sp := FileAccess.get_file_as_bytes(from + ".spots").to_float32_array()
	for i in sp.size() / 7:
		var to: PackedVector3Array = out[["brow", "ledge", "stone", "shore"][int(sp[i * 7 + 6])]]
		to.append(Vector3(sp[i * 7], sp[i * 7 + 1], sp[i * 7 + 2]))
		to.append(Vector3(sp[i * 7 + 3], sp[i * 7 + 4], sp[i * 7 + 5]))
		out[["brow", "ledge", "stone", "shore"][int(sp[i * 7 + 6])]] = to
	out["cover"] = FileAccess.get_file_as_bytes(from + ".cover")
	out["n"] = int(sqrt(float((out.cover as PackedByteArray).size())))
	var r := Resource.new()
	r.set_meta("skin", out)
	var to_file := "res://kit/cliffs/%s.res" % isle
	ResourceSaver.save(r, to_file, ResourceSaver.FLAG_COMPRESS)
	print("%s: %d pieces, %d triangles (%d before), %d points, %d triangles in the smallest copies; %d bytes, %d ms" % [isle, out.tiles.size(), tris, was, pts, far,
		FileAccess.get_file_as_bytes(to_file).size(), Time.get_ticks_msec() - t0])


func _reduced(A: Array) -> ImporterMesh:
	var im := ImporterMesh.new()
	im.add_surface(Mesh.PRIMITIVE_TRIANGLES, A, [], {}, null, "", Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES)
	im.generate_lods(25.0, 60.0, [])
	return im


## Only the points these triangles use.
func _only(A: Array, idx: PackedInt32Array) -> Array:
	var at := {}
	var ni := PackedInt32Array()
	ni.resize(idx.size())
	var keep := PackedInt32Array()
	for i in idx.size():
		if not at.has(idx[i]):
			at[idx[i]] = keep.size()
			keep.append(idx[i])
		ni[i] = at[idx[i]]
	var B := []
	B.resize(Mesh.ARRAY_MAX)
	for k in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_COLOR, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2]:
		var a = A[k]
		var b = a.duplicate()
		b.resize(keep.size())
		for i in keep.size():
			b[i] = a[keep[i]]
		B[k] = b
	B[Mesh.ARRAY_INDEX] = ni
	return B
