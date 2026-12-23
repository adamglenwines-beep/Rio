extends SceneTree
## D1 (plots, checks and cliffs run), step 3 of 3 of making the cliffs: packs what tools/cliffs/make_cliffs.py wrote into
## kit/cliffs/<island>.res. Run all three with tools/cliffs/bake.sh. godot --headless --path godot -s res://tools/pack_cliffs.gd -- --from=<dir>
## Every piece loses the points it can spare (solid.spare, metres) and gets reduced copies for further off, each with fewer points than the
## one before (solid.copies, metres: how much its shape may differ). Godot's own copies measure how faces are lit as well, and flat slabs
## with sharp edges then hardly get any.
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
			_pack(from + "/" + f.get_basename(), f.get_basename(), float(C.spare), C.copies)
	quit()


func _pack(from: String, isle: String, spare: float, copies: Array) -> void:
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
		var fewer := _fewer(A, [spare])
		if fewer.has(spare):
			A = _only(A, fewer[spare])
		var lods := _fewer(A, copies)
		tris += (A[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
		pts += (A[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
		far += (A[Mesh.ARRAY_INDEX] if lods.is_empty() else lods[lods.keys().back()]).size() / 3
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
	out["n"] = int(sqrt(float((out.cover as PackedByteArray).size())))
	var r := Resource.new()
	r.set_meta("skin", out)
	var to_file := "res://kit/cliffs/%s.res" % isle
	ResourceSaver.save(r, to_file, ResourceSaver.FLAG_COMPRESS)
	print("%s: %d pieces, %d triangles (%d before), %d points, %d triangles in the smallest copies; %d bytes, %d ms" % [isle, out.tiles.size(), tris, was, pts, far,
		FileAccess.get_file_as_bytes(to_file).size(), Time.get_ticks_msec() - t0])


## The same piece with fewer triangles: {metres its shape may differ: its triangles}. A flat face needs few, an edge many. A piece's
## outline stays as it is, so that neighbours still meet.
func _fewer(A: Array, by: Array) -> Dictionary:
	var box := AABB((A[Mesh.ARRAY_VERTEX] as PackedVector3Array)[0], Vector3.ZERO)
	for p in A[Mesh.ARRAY_VERTEX]:
		box = box.expand(p)
	var st := SurfaceTool.new()
	st.create_from_arrays(A, Mesh.PRIMITIVE_TRIANGLES)
	st.optimize_indices_for_cache()
	var out := {}
	var was := (A[Mesh.ARRAY_INDEX] as PackedInt32Array).size()
	for e in by:
		var idx := st.generate_lod(float(e) / maxf(box.get_longest_axis_size(), 1.0), 3)       # it counts in shares of the piece's size
		if not idx.is_empty() and idx.size() < was * 0.9:
			out[float(e)] = idx
			was = idx.size()
	return out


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
