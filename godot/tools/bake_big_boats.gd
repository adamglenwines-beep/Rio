extends SceneTree
## Makes kit/props/bigboats/<boat>.res (T1: the new tartana and leudo, hull with all that is fixed to it) from the files
## tools/kit/props/big_boats/pack.py writes:
##   godot --headless --path godot -s res://tools/bake_big_boats.gd -- --from=<folder> [--boat=tartana]
## The resource's meta "hull": the mesh (one surface; UV2.x 0 = the hull's colour, 1 = the trim's; UV2.y 0 fixed, 1 turns with the rudder,
## 2 the hatch's cover, 3 the nets, 4 the two poles); meta "skin": the planking, that keeps the sea out (Sea.hull_shape).
## The mesh carries lighter versions of itself for far off, made by Godot's own reduction. The mast, the posts and the rail stay in them (checked).

const FINE_GONE := 0.035              # the same for the finest: net corks and their line, lashings (about 40 m off; thinner than a dot they break up into dots)
const BAR_GONE := 0.010               # the two poles become one flat bar (between 15 and 20 m off): the groove between them broke up into a row of dark beads
const SMALL_GONE := 0.07              # how big a dot on the screen is, in metres at the boat, when the small things go


func _initialize() -> void:
	var from := "/tmp/big_boats"
	var only := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--from="):
			from = a.trim_prefix("--from=")
		elif a.begins_with("--boat="):
			only = a.trim_prefix("--boat=")
	for boat in ["tartana", "leudo", "tartana_half"]:
		if (only == "" or only == boat) and FileAccess.file_exists("%s/%s.bin" % [from, boat]):
			_make(boat, "%s/%s.bin" % [from, boat])
	quit()


func _make(boat: String, path: String) -> void:
	var file := FileAccess.open(path, FileAccess.READ)
	var n := file.get_32()
	var head: Dictionary = JSON.parse_string(file.get_buffer(n).get_string_from_utf8())
	var bytes := func(at: Array) -> PackedByteArray:
		file.seek(4 + n + int(at[0]))
		return file.get_buffer(int(at[1]))
	var A := []
	A.resize(Mesh.ARRAY_MAX)
	A[Mesh.ARRAY_VERTEX] = bytes.call(head.place).to_vector3_array()
	A[Mesh.ARRAY_NORMAL] = bytes.call(head.normal).to_vector3_array()
	A[Mesh.ARRAY_TEX_UV] = bytes.call(head.uv).to_vector2_array()
	A[Mesh.ARRAY_TEX_UV2] = bytes.call(head.tag).to_vector2_array()
	A[Mesh.ARRAY_INDEX] = bytes.call(head.index).to_int32_array()
	var st := SurfaceTool.new()
	st.create_from_arrays(A)
	st.generate_tangents()
	A = st.commit_to_arrays()
	# lighter versions: first the ropes, rings and other small things go, then Godot reduces what is left (with them in, it would hold on
	# to a full boat for the sake of a coil of rope)
	var im := ImporterMesh.new()
	var B := A.duplicate()
	var big: PackedInt32Array = bytes.call(head.big).to_int32_array()
	B[Mesh.ARRAY_INDEX] = big
	im.add_surface(Mesh.PRIMITIVE_TRIANGLES, B)
	im.generate_lods(25.0, 60.0, [])
	var lods := {}
	var says := []
	if big.size() < A[Mesh.ARRAY_INDEX].size():                            # (the half-built one has no small things)
		lods[SMALL_GONE] = big
		says.append("%d from %.3f" % [big.size() / 3, SMALL_GONE])
	var mid: PackedInt32Array = bytes.call(head.mid).to_int32_array()
	if mid.size() < A[Mesh.ARRAY_INDEX].size() and mid.size() > big.size():
		lods[FINE_GONE] = mid
		says.push_front("%d from %.3f" % [mid.size() / 3, FINE_GONE])
	var near: PackedInt32Array = bytes.call(head.near).to_int32_array()    # everything, but the two poles as one bar
	if near.size() < A[Mesh.ARRAY_INDEX].size():
		lods[BAR_GONE] = near
		says.push_front("%d from %.3f" % [near.size() / 3, BAR_GONE])
	for l in im.get_surface_lod_count(0):
		if im.get_surface_lod_indices(0, l).size() * 3 < big.size():       # less than a third: the mast and the deck are gone in those
			continue
		var from := maxf(im.get_surface_lod_size(0, l), SMALL_GONE * 1.4)
		lods[from] = im.get_surface_lod_indices(0, l)
		says.append("%d from %.3f" % [im.get_surface_lod_indices(0, l).size() / 3, from])
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, A, [], lods)
	mesh.resource_name = boat
	var skin: PackedVector3Array = bytes.call(head.skin).to_vector3_array()
	mesh.set_meta("hull_skin", skin)
	var res := Resource.new()
	res.set_meta("hull", mesh)
	res.set_meta("skin", skin)
	DirAccess.make_dir_recursive_absolute("res://kit/props/bigboats")
	print("%s: %d triangles, %d corners; lighter: %s; saved %d" % [boat, A[Mesh.ARRAY_INDEX].size() / 3, A[Mesh.ARRAY_VERTEX].size(), ", ".join(says),
		ResourceSaver.save(res, "res://kit/props/bigboats/%s.res" % boat, ResourceSaver.FLAG_COMPRESS)])
