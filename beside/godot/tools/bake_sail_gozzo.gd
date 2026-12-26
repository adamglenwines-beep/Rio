extends SceneTree
## Makes kit/props/gozzo/sail_gozzo.res (T4, 26 Dec 2026: the sailing gozzo) from kit/props/gozzo/gozzo.res and the file tools/kit/props/gozzo_new/sail_pack.py writes:
##   godot --headless --path godot -s res://tools/bake_sail_gozzo.gd -- --from=<folder>
## meta "hull": the new gozzo's boat, corner for corner, without the nets and the fish crate (it carries goods); meta "fittings": mast with step and clamp, rudder, tiller, cleats
## and the oars laid along the sides (UV2.x 0 = the hull's colour, 1 = the trim's; UV2.y 1 = turns with the rudder); meta "skin": the planking, that keeps the sea out.
## Both carry lighter versions for far off: first the small things go, then Godot reduces what is left. The mast and the rudder stay in them.

const SMALL_GONE := 0.045              # how big a dot on the screen is, in metres at the boat, when the small things go


func _initialize() -> void:
	var from := "/tmp/sail_gozzo"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--from="):
			from = a.trim_prefix("--from=")
	var file := FileAccess.open(from + "/sail_gozzo.bin", FileAccess.READ)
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
	var res := Resource.new()
	res.set_meta("fittings", _mesh("fittings", st.commit_to_arrays(), bytes.call(head.big).to_int32_array()))
	# the hull: the triangles of gozzo.res lie in the order pack.py wrote them, piece by piece
	var boat: Dictionary = (load("res://kit/props/gozzo/gozzo.res") as Resource).get_meta("gozzo")
	var H: Array = (boat.boat as ArrayMesh).surface_get_arrays(0)
	var idx: PackedInt32Array = H[Mesh.ARRAY_INDEX]
	var all := PackedInt32Array()
	var big := PackedInt32Array()
	var at := 0
	for p: Array in head.hull:
		var end := at + int(p[1]) * 3
		var lo := Vector3(p[3][0], p[3][1], p[3][2])
		var hi := Vector3(p[4][0], p[4][1], p[4][2])
		var box := AABB(lo.min(hi), (hi - lo).abs()).grow(0.01)
		for i in range(at, end):
			if not box.has_point(H[Mesh.ARRAY_VERTEX][idx[i]]):
				push_error("the pieces of gozzo.res lie in another order: " + str(p[0]))
				quit(1)
				return
		if int(p[2]) < 2:
			all.append_array(idx.slice(at, end))
		if int(p[2]) < 1:
			big.append_array(idx.slice(at, end))
		at = end
	if at != idx.size():
		push_error("gozzo.res has other triangles than data/gozzo_low.pkl")
		quit(1)
		return
	var hull := _mesh("hull", _only(H, all), _renumber(all, big))
	res.set_meta("hull", hull)
	res.set_meta("skin", boat.skin)
	hull.set_meta("hull_skin", boat.skin)
	print("saved ", ResourceSaver.save(res, "res://kit/props/gozzo/sail_gozzo.res", ResourceSaver.FLAG_COMPRESS))
	quit()


var _new := {}                         # corner of the whole boat -> its number here
func _renumber(all: PackedInt32Array, some: PackedInt32Array) -> PackedInt32Array:
	var out := PackedInt32Array()
	for i in some:
		out.append(_new[i])
	return out


## Of a mesh's arrays only the corners these triangles use.
func _only(H: Array, all: PackedInt32Array) -> Array:
	_new.clear()
	for i in all:
		if not _new.has(i):
			_new[i] = _new.size()
	var keep := PackedInt32Array(_new.keys())
	var A := []
	A.resize(Mesh.ARRAY_MAX)
	for k in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_TANGENT, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2]:
		var was = H[k]
		var each: int = was.size() / H[Mesh.ARRAY_VERTEX].size()
		var now = was.duplicate()
		now.resize(keep.size() * each)
		for i in keep.size():
			for e in each:
				now[i * each + e] = was[keep[i] * each + e]
		A[k] = now
	A[Mesh.ARRAY_INDEX] = _renumber(all, all)
	return A


func _mesh(what: String, A: Array, big: PackedInt32Array) -> ArrayMesh:
	var im := ImporterMesh.new()
	var B := A.duplicate()
	B[Mesh.ARRAY_INDEX] = big
	im.add_surface(Mesh.PRIMITIVE_TRIANGLES, B)
	im.generate_lods(25.0, 60.0, [])
	var lods := {SMALL_GONE: big}
	var says := ["%d from %.3f" % [big.size() / 3, SMALL_GONE]]
	for l in im.get_surface_lod_count(0):
		if im.get_surface_lod_indices(0, l).size() * 4 < big.size():       # less than a quarter: the mast is gone in those
			continue
		var from := maxf(im.get_surface_lod_size(0, l), SMALL_GONE * 1.6)
		lods[from] = im.get_surface_lod_indices(0, l)
		says.append("%d from %.3f" % [im.get_surface_lod_indices(0, l).size() / 3, from])
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, A, [], lods)
	mesh.resource_name = "sail_gozzo_" + what
	print("%s: %d triangles, %d corners; lighter: %s" % [what, A[Mesh.ARRAY_INDEX].size() / 3, A[Mesh.ARRAY_VERTEX].size(), ", ".join(says)])
	return mesh
