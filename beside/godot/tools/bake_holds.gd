extends SceneTree
## E2: the arms of the man and the woman while they carry something. Two steps, with tools/kit/people/new/holds.py between:
##   godot --headless --path godot -s res://tools/bake_holds.gd -- dump <folder>    (writes people.res out as plain numbers)
##   python3 tools/kit/people/new/holds.py <folder>                                  (bends the arms)
##   godot --headless --path godot -s res://tools/bake_holds.gd -- pack <folder>    (writes kit/people/holds.res)
## holds.res: "holds": the ways of holding in the shader's order (1, 2, ...); for each of man and woman "chest": how the chest
## moves in each moment of the walk (from the average body), "points": where a load goes in each hold, "tall", and the
## pictures "frames" and "far" that shaders/people.gdshader reads: WIDE corners a row; for each hold the places (with how
## much the corner goes with the arms), then the normals, then the tangents.

const WIDE := 128


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() < 2:
		print("bake_holds: -- dump <folder>, or -- pack <folder>")
	elif a[0] == "dump":
		_dump(a[1])
	else:
		_pack(a[1])
	quit()


func _dump(to: String) -> void:
	DirAccess.make_dir_recursive_absolute(to)
	var P: Dictionary = (load("res://kit/people/people.res") as Resource).get_meta("people")
	for kind in ["man", "woman"]:
		for level in ["frames", "far"]:
			var F: Array = P[kind][level]
			for i in F.size():
				var A: Array = (F[i] as ArrayMesh).surface_get_arrays(0)
				if i == 0:
					_put(to, kind, level, "idx", (A[Mesh.ARRAY_INDEX] as PackedInt32Array).to_byte_array())
					var part := PackedFloat32Array()
					for q in (A[Mesh.ARRAY_TEX_UV2] as PackedVector2Array):
						part.append(q.x)
					_put(to, kind, level, "part", part.to_byte_array())
				_put(to, kind, level, "v%02d" % i, (A[Mesh.ARRAY_VERTEX] as PackedVector3Array).to_byte_array())
			var S: Array = (F[-1] as ArrayMesh).surface_get_arrays(0)
			_put(to, kind, level, "n%02d" % (F.size() - 1), (S[Mesh.ARRAY_NORMAL] as PackedVector3Array).to_byte_array())
			_put(to, kind, level, "t%02d" % (F.size() - 1), (S[Mesh.ARRAY_TANGENT] as PackedFloat32Array).to_byte_array())
	print("bake_holds: written to ", to)


func _put(to: String, kind: String, level: String, what: String, b: PackedByteArray) -> void:
	FileAccess.open("%s/%s_%s_%s.bin" % [to, kind, level, what], FileAccess.WRITE).store_buffer(b)


func _pack(from: String) -> void:
	var J: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(from + "/holds.json"))
	var out := {"holds": PackedStringArray(J.holds)}
	for kind in ["man", "woman"]:
		var one := {"tall": float(J[kind].tall), "chest": [], "points": {}}
		for m in J[kind].chest:
			one.chest.append(Transform3D(Basis(Vector3(m[0][0], m[1][0], m[2][0]), Vector3(m[0][1], m[1][1], m[2][1]), Vector3(m[0][2], m[1][2], m[2][2])), Vector3(m[0][3], m[1][3], m[2][3])))
		for h in J[kind].points:
			var p: Array = J[kind].points[h]
			one.points[h] = Vector3(p[0], p[1], p[2])
		for level in ["frames", "far"]:
			var n := int(J[kind].counts[level])
			var rows := ceili(float(n) / WIDE)
			var f := FileAccess.open("%s/holds_%s_%s.bin" % [from, kind, level], FileAccess.READ)
			var all := PackedByteArray()
			for k in out.holds.size() * 3:
				var b := f.get_buffer(n * 16)
				b.resize(WIDE * rows * 16)
				all.append_array(b)
			var img := Image.create_from_data(WIDE, rows * 3 * out.holds.size(), false, Image.FORMAT_RGBAF, all)
			img.convert(Image.FORMAT_RGBAH)
			one[level] = img
			print("bake_holds: ", kind, " ", level, ": ", n, " corners, picture ", img.get_size())
		out[kind] = one
	var r := Resource.new()
	r.set_meta("holds", out)
	print("bake_holds: saved ", ResourceSaver.save(r, "res://kit/people/holds.res", ResourceSaver.FLAG_COMPRESS))
