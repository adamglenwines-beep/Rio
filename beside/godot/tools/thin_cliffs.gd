extends SceneTree
## D1 (plots, checks and cliffs run): a helper of tools/cliffs/make_cliffs.py. Takes out of each piece of rock the points it can spare and
## makes its reduced copies. --file=<file>: pieces as points and triangles; --by=a,b,c: how much the shape may differ (metres), first the
## whole piece, then each copy. Writes <file>.out: for each piece how many lists, and each as its length and its points' numbers.
## (Godot's own copies measure how faces are lit as well, and flat slabs with sharp edges then hardly get any.) A piece's outline stays as it is,
## so that neighbours still meet.

func _init() -> void:
	var file := ""
	var by := PackedStringArray()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--file="):
			file = a.trim_prefix("--file=")
		if a.begins_with("--by="):
			by = a.trim_prefix("--by=").split(",")
	var f := FileAccess.open(file, FileAccess.READ)
	var to := FileAccess.open(file + ".out", FileAccess.WRITE)
	for i in f.get_32():
		var nv := f.get_32()
		var ni := f.get_32()
		var A := []
		A.resize(Mesh.ARRAY_MAX)
		A[Mesh.ARRAY_VERTEX] = f.get_buffer(nv * 12).to_vector3_array()
		A[Mesh.ARRAY_INDEX] = f.get_buffer(ni * 4).to_int32_array()
		var box := AABB(A[Mesh.ARRAY_VERTEX][0], Vector3.ZERO)
		for p in A[Mesh.ARRAY_VERTEX]:
			box = box.expand(p)
		var lists := [A[Mesh.ARRAY_INDEX]]
		var was := 0
		for k in by.size():
			var st := SurfaceTool.new()
			A[Mesh.ARRAY_INDEX] = lists[0]
			st.create_from_arrays(A, Mesh.PRIMITIVE_TRIANGLES)
			var idx := st.generate_lod(float(by[k]) / maxf(box.get_longest_axis_size(), 1.0), 3)       # it counts in shares of the piece's size
			if k == 0:
				lists[0] = lists[0] if idx.is_empty() else idx
				was = lists[0].size()
			elif not idx.is_empty() and idx.size() < was * 0.9:
				lists.append(idx)
				was = idx.size()
			else:
				lists.append(PackedInt32Array())                  # no better than the copy before it: left out
		to.store_32(lists.size())
		for idx: PackedInt32Array in lists:
			to.store_32(idx.size())
			to.store_buffer(idx.to_byte_array())
	to.close()
	quit()
