extends SceneTree
## GOAT1: makes kit/people/goat.res (one mesh, with Godot's own reduced versions of it in it) from what tools/kit/goat/goat.py wrote.
## Run: godot --headless --path godot -s res://tools/bake_goat.gd -- /path/goat.bin

func _initialize() -> void:
	var f := FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.READ)
	var nv := f.get_32()
	var nf := f.get_32()
	var A := []
	A.resize(Mesh.ARRAY_MAX)
	A[Mesh.ARRAY_VERTEX] = _v3(f, nv)
	A[Mesh.ARRAY_NORMAL] = _v3(f, nv)
	var c := f.get_buffer(nv * 16).to_float32_array()
	var mask := PackedByteArray()
	for x in c:
		mask.append(clampi(roundi(x * 255.0), 0, 255))
	A[Mesh.ARRAY_CUSTOM0] = mask
	A[Mesh.ARRAY_TEX_UV] = _v2(f, nv)
	A[Mesh.ARRAY_TEX_UV2] = _v2(f, nv)
	A[Mesh.ARRAY_INDEX] = f.get_buffer(nf * 12).to_int32_array()
	var im := ImporterMesh.new()
	im.add_surface(Mesh.PRIMITIVE_TRIANGLES, A, [], {}, null, "goat", Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	im.generate_lods(60.0, 0.0, [])
	var m: ArrayMesh = im.get_mesh()
	m.resource_name = "Goat"
	print("goat: ", nv, " corners, ", nf, " triangles, reduced versions: ", im.get_surface_lod_count(0), " ", range(im.get_surface_lod_count(0)).map(func(i): return im.get_surface_lod_indices(0, i).size() / 3), " ", m.get_aabb())
	print("saved: ", ResourceSaver.save(m, "res://kit/people/goat.res", ResourceSaver.FLAG_COMPRESS))
	quit()


func _v3(f: FileAccess, n: int) -> PackedVector3Array:
	return f.get_buffer(n * 12).to_vector3_array()


func _v2(f: FileAccess, n: int) -> PackedVector2Array:
	return f.get_buffer(n * 8).to_vector2_array()
