extends "res://tools/bake_gozzo.gd"
## Makes kit/props/bigboats/crew.res (the men aboard the tartana and the leudo, T1) from the file tools/kit/props/big_boats/crew/moments.py writes:
##   godot --headless --path godot -s res://tools/bake_big_crew.gd -- --from=<out>/crew.bin
## "man": one mesh, every corner knowing the number of its point, with Godot's own lighter versions for far off (the same triangles at every moment);
## "places", "turns": where each point is and which way it faces at every kept moment (kit/props/bigboats/crew_man.gdshader);
## "points": how many points a moment has; "boats", "steer": which moments make which movement, and where he stands (tools/kit/props/big_boats/crew/README.md).


func _initialize() -> void:
	var from := "/tmp/big_boats/crew.bin"
	var to := "crew"                                          # T3-hoist, 26 Dec 2026: --to=hoist_man for the man who guides the load (moments.py guide -> crew_hoist.bin)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--from="):
			from = a.trim_prefix("--from=")
		if a.begins_with("--to="):
			to = a.trim_prefix("--to=")
	file = FileAccess.open(from, FileAccess.READ)
	var n := file.get_32()
	base = 4 + n
	var H: Dictionary = JSON.parse_string(file.get_buffer(n).get_string_from_utf8())
	var out := {"man": _man(H.mesh), "places": _texture(H.places, Image.FORMAT_RGBAH), "turns": _texture(H.turns, Image.FORMAT_RG8),
		"points": int(H.points), "moments": int(H.moments), "boats": H.boats, "steer": H.steer}
	var res := Resource.new()
	res.set_meta("crew", out)
	print("saved ", ResourceSaver.save(res, "res://kit/props/bigboats/%s.res" % to, ResourceSaver.FLAG_COMPRESS))
	quit()


func _texture(h: Dictionary, format: int) -> ImageTexture:
	print("texture %d x %d" % [h.w, h.h])
	return ImageTexture.create_from_image(Image.create_from_data(int(h.w), int(h.h), false, format, _bytes(h.data)))


func _man(h: Dictionary) -> ArrayMesh:
	var A := []
	A.resize(Mesh.ARRAY_MAX)
	A[Mesh.ARRAY_VERTEX] = _v3(h.v)
	A[Mesh.ARRAY_NORMAL] = _v3(h.n)
	A[Mesh.ARRAY_TEX_UV] = _bytes(h.uv).to_vector2_array()
	A[Mesh.ARRAY_TEX_UV2] = _bytes(h.pt).to_vector2_array()
	A[Mesh.ARRAY_INDEX] = _bytes(h.index).to_int32_array()
	var lods := _lighter(A)
	var says := []
	for e in lods:
		says.append("%d from %.3f" % [lods[e].size() / 3, e])
	print("man: %d triangles, %d corners; lighter: %s" % [A[Mesh.ARRAY_INDEX].size() / 3, A[Mesh.ARRAY_VERTEX].size(), ", ".join(says)])
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, A, [], lods)
	m.custom_aabb = AABB(Vector3(-1.3, -0.1, -1.7), Vector3(2.6, 2.3, 3.4))
	return m
