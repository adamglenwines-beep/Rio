extends SceneTree
## X4 (25 Dec 2026): a simple shape for each building model and its loose things, for the white line round a building in use (scripts/in_use_shape.gd).
## The line is drawn eight times over, so it must not carry every roof tile. Two steps, with tools/kit/outlines.py between:
##   godot --headless --path godot -s res://tools/bake_outlines.gd -- dump <folder>    (the models' plain shapes)
##   python3 tools/kit/outlines.py <folder>                                            (walls and roofs kept, small things wrapped up together)
##   godot --headless --path godot -s res://tools/bake_outlines.gd -- pack <folder>    (writes kit/outlines.res)
## A model that was changed since is not found here any more (its count of corners differs); the game then uses the model itself, which only costs
## more to draw. So: run this again after changing a model that data/households.json puts in a building.


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() < 2:
		print("bake_outlines: -- dump <folder>, or -- pack <folder>")
	elif a[0] == "dump":
		_dump(a[1])
	else:
		_pack(a[1])
	quit()


func _dump(to: String) -> void:
	DirAccess.make_dir_recursive_absolute(to)
	PropKit.ready()
	var want := {}
	var S: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/households.json")).services
	for k in S:
		if S[k] is Dictionary:
			for p in S[k].get("props", []):
				if p is Dictionary and p.has("prop"):
					want[str(p.prop)] = true
	for id in ["doorstep_pots", "balcony_pots", "dockhouse"]:     # what stands at houses, and the harbour's own building
		want[id] = true
	var list := []
	var had := {}
	for id: String in want:
		if not PropKit.pieces.has(id):
			continue
		for v: String in (PropKit.variants(id) if not PropKit.variants(id).is_empty() else [""]):
			var root := Node3D.new()
			PropKit.add(root, id, Vector3.ZERO, 0.0, v)
			for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
				if not mi.visible or mi.mesh == null:
					continue
				var key := InUseShape.key_of(mi.mesh)
				if had.has(key):
					continue
				had[key] = true
				var at := PackedVector3Array()
				var idx := PackedInt32Array()
				var leaves := []                                    # [first, end] triangle of each surface that is a sheet of leaves or flowers with holes
				for s in mi.mesh.get_surface_count():
					var A := mi.mesh.surface_get_arrays(s)
					var first := at.size()
					at.append_array(A[Mesh.ARRAY_VERTEX])
					for i in A[Mesh.ARRAY_INDEX]:
						idx.append(first + i)
					var mat = mi.get_active_material(s)
					if mat is BaseMaterial3D and mat.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED and str(mat.resource_name).contains("Cards"):
						leaves.append([(idx.size() - A[Mesh.ARRAY_INDEX].size()) / 3, idx.size() / 3])
				var n := list.size()
				FileAccess.open(to + "/%d.at" % n, FileAccess.WRITE).store_buffer(at.to_byte_array())
				FileAccess.open(to + "/%d.idx" % n, FileAccess.WRITE).store_buffer(idx.to_byte_array())
				list.append({"key": key, "name": "%s %s %s" % [id, v, mi.name], "size": mi.get_aabb().size.length(), "leaves": leaves})
			root.free()
	FileAccess.open(to + "/list.json", FileAccess.WRITE).store_string(JSON.stringify(list))
	print("bake_outlines: %d shapes written to %s" % [list.size(), to])


func _pack(from: String) -> void:
	var out := {}
	var tris := 0
	for L in JSON.parse_string(FileAccess.get_file_as_string(from + "/list.json")):
		var n := int(L.n)
		var at := FileAccess.get_file_as_bytes(from + "/%d.oat" % n).to_float32_array()
		var P := PackedVector3Array()
		for i in range(0, at.size(), 3):
			P.append(Vector3(at[i], at[i + 1], at[i + 2]))
		out[str(L.key)] = {"name": str(L.name), "at": P, "idx": FileAccess.get_file_as_bytes(from + "/%d.oidx" % n).to_int32_array()}
		tris += out[str(L.key)].idx.size() / 3
	var r := Resource.new()
	r.set_meta("shapes", out)
	ResourceSaver.save(r, "res://kit/outlines.res", ResourceSaver.FLAG_COMPRESS)
	print("bake_outlines: kit/outlines.res, %d shapes, %d triangles" % [out.size(), tris])
