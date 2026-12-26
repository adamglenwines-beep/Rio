extends "res://tools/bake_net.gd"
## Y9 (26 Dec 2026): makes the .res of a movement that is kept as bones from what tools/kit/people/bones/pack_bones.py wrote:
##   godot --headless --path godot -s res://tools/bake_bones.gd -- --from=/tmp/.../toss_bones.bin --to=res://kit/props/gozzo/toss_bones.res --meta=toss
## "mesh" = him at rest (CUSTOM0, CUSTOM1: his four bones), "bones" and "folds" as in shaders/bones.gdshaderinc, "rows" moments of the bones, at the seconds "times"; "point" = which point of the old way each
## corner is (for the test); everything else (hands, marks ..) as the old way has it.


func _initialize() -> void:
	var W := {}
	for a in OS.get_cmdline_user_args():
		W[a.get_slice("=", 0)] = a.get_slice("=", 1)
	var H := _open(W["--from"])
	var h: Dictionary = H.man_mesh
	var A := []
	A.resize(Mesh.ARRAY_MAX)
	A[Mesh.ARRAY_VERTEX] = _v3(h.v)
	A[Mesh.ARRAY_NORMAL] = _v3(h.n)
	A[Mesh.ARRAY_TEX_UV] = _bytes(h.uv).to_vector2_array()
	A[Mesh.ARRAY_TEX_UV2] = _bytes(h.pt).to_vector2_array()
	A[Mesh.ARRAY_INDEX] = _bytes(h.index).to_int32_array()
	var lods := _lighter(A)                                      # worked out on the same pose as the old way's, so that both leave out the same triangles
	A[Mesh.ARRAY_VERTEX] = _v3(h.rest)
	A[Mesh.ARRAY_NORMAL] = _v3(h.rest_n)
	A[Mesh.ARRAY_CUSTOM0] = _bytes(h.who)
	A[Mesh.ARRAY_CUSTOM1] = _bytes(h.share)
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, A, [], lods, (Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT))
	mesh.custom_aabb = AABB(Vector3(-2, -1, -2), Vector3(4, 4, 6))
	var v3 := func(l: Array) -> PackedVector3Array:
		var o := PackedVector3Array()
		for i in range(0, l.size(), 3):
			o.append(Vector3(l[i], l[i + 1], l[i + 2]))
		return o
	var mid := PackedVector2Array()
	for i in range(0, H.middle.size(), 2):
		mid.append(Vector2(H.middle[i], H.middle[i + 1]))
	var out := {"mesh": mesh, "bones": _texture(H.bones, Image.FORMAT_RGBAH), "folds": _texture(H.folds, Image.FORMAT_RGBA8), "bone_count": int(H.bones.n), "fold_count": int(H.folds.n), "rows": int(H.rows), "times": PackedFloat32Array(H.times),
		"about": v3.call(H.about)[0], "dir": float(H.dir), "point": _bytes(h.point).to_int32_array(), "count": int(H.count), "seconds": float(H.seconds), "hands": v3.call(H.hands), "axes": v3.call(H.axes),
		"opens": PackedFloat32Array(H.opens), "middle": mid, "marks": H.marks, "coil": v3.call(H.coil)[0], "post": v3.call(H.post)[0], "lead": v3.call(H.lead)[0], "floor": float(H.floor)}
	var res := Resource.new()
	res.set_meta(W["--meta"], out)
	print("saved ", ResourceSaver.save(res, W["--to"], ResourceSaver.FLAG_COMPRESS))
	quit()
