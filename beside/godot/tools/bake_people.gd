extends SceneTree
## Makes kit/people/people.res from man.bin and woman.bin (tools/kit/people/new/pack.py): kind -> {"frames": the walk in 16
## moments, then standing, "far": the same with few triangles, "stride"}. Each mesh carries the way to the next moment.
## Run: godot --headless --path godot -s res://tools/bake_people.gd   (with "-- mule": mule.res from mule.bin)

func _initialize() -> void:
	var out := {}
	var kinds := OS.get_cmdline_user_args()
	if kinds.is_empty():
		kinds = PackedStringArray(["man", "woman"])
	for kind in kinds:
		var f := FileAccess.open("res://kit/people/%s.bin" % kind, FileAccess.READ)
		var n := f.get_32()
		var levels := f.get_32()
		var one := {"stride": f.get_float()}
		for level in levels:
			var nv := f.get_32()
			var ni := f.get_32()
			var uv := _v2(f, nv)
			var part := f.get_buffer(nv * 4).to_float32_array()
			var idx := f.get_buffer(ni * 4).to_int32_array()
			var pos := []
			var nor := []
			for i in n:
				pos.append(_v3(f, nv))
				nor.append(_v3(f, nv))
			var uv2 := PackedVector2Array()
			for p in part:
				uv2.append(Vector2(p, 0))
			var frames := []
			for i in n:                                        # the walk, the moment that closes it (only aimed at), standing
				if i == n - 2:
					continue
				var j := i if i == n - 1 else i + 1
				var A := []
				A.resize(Mesh.ARRAY_MAX)
				A[Mesh.ARRAY_VERTEX] = pos[i]
				A[Mesh.ARRAY_NORMAL] = nor[i]
				A[Mesh.ARRAY_TEX_UV] = uv
				A[Mesh.ARRAY_TEX_UV2] = uv2
				A[Mesh.ARRAY_INDEX] = idx
				var st := SurfaceTool.new()
				st.create_from_arrays(A)
				st.generate_tangents()
				A = st.commit_to_arrays()
				var v: PackedVector3Array = A[Mesh.ARRAY_VERTEX]
				if v.size() != nv:
					push_error("the tangents split the mesh")
				var way := PackedFloat32Array()
				var nn := PackedByteArray()
				nn.resize(nv * 4)
				for k in nv:
					var d: Vector3 = pos[j][k] - pos[i][k]
					way.append_array([d.x, d.y, d.z])
					var m: Vector3 = nor[j][k]
					nn.encode_s8(k * 4, int(round(m.x * 127.0)))
					nn.encode_s8(k * 4 + 1, int(round(m.y * 127.0)))
					nn.encode_s8(k * 4 + 2, int(round(m.z * 127.0)))
				A[Mesh.ARRAY_CUSTOM0] = way
				A[Mesh.ARRAY_CUSTOM1] = nn
				var mesh := ArrayMesh.new()
				mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, A, [], {}, (Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA8_SNORM << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT))
				frames.append(mesh)
			one["frames" if level == 0 else "far"] = frames
			print(kind, " level ", level, ": ", ni / 3, " triangles, ", nv, " corners, ", n, " moments, stride ", one.stride, " box ", frames[0].get_aabb())
		out[kind] = one
	var r := Resource.new()
	r.set_meta("people", out)
	print("saved ", ResourceSaver.save(r, "res://kit/people/%s.res" % ("people" if kinds.has("man") else kinds[0]), ResourceSaver.FLAG_COMPRESS))
	quit()


func _v3(f: FileAccess, n: int) -> PackedVector3Array:
	var b := f.get_buffer(n * 12).to_float32_array()
	var o := PackedVector3Array()
	o.resize(n)
	for i in n:
		o[i] = Vector3(b[i * 3], b[i * 3 + 1], b[i * 3 + 2])
	return o


func _v2(f: FileAccess, n: int) -> PackedVector2Array:
	var b := f.get_buffer(n * 8).to_float32_array()
	var o := PackedVector2Array()
	o.resize(n)
	for i in n:
		o[i] = Vector2(b[i * 2], b[i * 2 + 1])
	return o
