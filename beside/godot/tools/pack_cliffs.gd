extends SceneTree
## D1 (plots, checks and cliffs run), the last step of making the cliffs: packs what tools/cliffs/make_cliffs.py wrote into
## kit/cliffs/<island>.res. Run it all with tools/cliffs/bake.sh. godot --headless --path godot -s res://tools/pack_cliffs.gd -- --from=<dir>
## The result, in the resource's meta "skin": {"tiles": [ArrayMesh, each with its reduced copies], "brow", "ledge", "stone", "shore": spots
## as x, y, z and the way the face looks, "cover": how much of each metre of ground is rock, 0 to 255, then how far the ground gives way there, "n": points across}.

func _init() -> void:
	var from := "/tmp/cliffs"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--from="):
			from = a.trim_prefix("--from=")
	var C: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/cliff_look.json")).solid
	for f in DirAccess.get_files_at(from):
		if f.ends_with(".clf"):
			_pack(from + "/" + f.get_basename(), f.get_basename(), C.copies)
	quit()


func _pack(from: String, isle: String, copies: Array) -> void:
	var t0 := Time.get_ticks_msec()
	var out := {"tiles": [], "brow": PackedVector3Array(), "ledge": PackedVector3Array(), "stone": PackedVector3Array(), "shore": PackedVector3Array()}
	var f := FileAccess.open(from + ".clf", FileAccess.READ)
	var tris := 0
	var pts := 0
	var far := 0
	for i in f.get_32():
		var nv := f.get_32()
		var many := f.get_32()
		var A := []
		A.resize(Mesh.ARRAY_MAX)
		A[Mesh.ARRAY_VERTEX] = f.get_buffer(nv * 12).to_vector3_array()
		A[Mesh.ARRAY_NORMAL] = f.get_buffer(nv * 12).to_vector3_array()
		A[Mesh.ARRAY_COLOR] = f.get_buffer(nv * 16).to_color_array()
		A[Mesh.ARRAY_TEX_UV] = f.get_buffer(nv * 8).to_vector2_array()
		A[Mesh.ARRAY_TEX_UV2] = f.get_buffer(nv * 8).to_vector2_array()
		var lods := {}
		for k in many:                                        # the whole piece, then its reduced copies
			var idx := f.get_buffer(f.get_32() * 4).to_int32_array()
			if k == 0:
				A[Mesh.ARRAY_INDEX] = idx
				tris += idx.size() / 3
			elif not idx.is_empty():
				lods[float(copies[k - 1])] = idx
		far += (A[Mesh.ARRAY_INDEX] if lods.is_empty() else lods[lods.keys().back()]).size() / 3
		pts += nv
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, A, [], lods, Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES)
		out.tiles.append(m)
	var sp := FileAccess.get_file_as_bytes(from + ".spots").to_float32_array()
	for i in sp.size() / 7:
		var to: PackedVector3Array = out[["brow", "ledge", "stone", "shore"][int(sp[i * 7 + 6])]]
		to.append(Vector3(sp[i * 7], sp[i * 7 + 1], sp[i * 7 + 2]))
		to.append(Vector3(sp[i * 7 + 3], sp[i * 7 + 4], sp[i * 7 + 5]))
		out[["brow", "ledge", "stone", "shore"][int(sp[i * 7 + 6])]] = to
	out["cover"] = FileAccess.get_file_as_bytes(from + ".cover")
	out["n"] = int(roundf(sqrt((out.cover as PackedByteArray).size() / 2.0)))
	var r := Resource.new()
	r.set_meta("skin", out)
	var to_file := "res://kit/cliffs/%s.res" % isle
	ResourceSaver.save(r, to_file, ResourceSaver.FLAG_COMPRESS)
	print("%s: %d pieces, %d triangles, %d points, %d triangles in the smallest copies; %d bytes, %d ms" % [isle, out.tiles.size(), tris, pts, far,
		FileAccess.get_file_as_bytes(to_file).size(), Time.get_ticks_msec() - t0])
