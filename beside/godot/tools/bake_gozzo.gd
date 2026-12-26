extends SceneTree
## Makes kit/props/gozzo/gozzo.res (the new gozzo and its crew, H1) from the file tools/kit/props/gozzo_new/pack.py writes:
##   godot --headless --path godot -s res://tools/bake_gozzo.gd      (-- --from=/tmp/gozzo_new/gozzo.bin)
## "boat", "oars_in", "child": one mesh each. "rower": the man with his two oars, one mesh for each moment of the stroke; CUSTOM0 is the
## way to the next moment and CUSTOM1 the next normal, as the walkers have it. "sit": him with the oars laid in, on the way to the moment he
## rests at. "at": when in the stroke each moment is (0 to 1), "rest": the moment he rests at, "skin": the planking, that keeps the sea out.
## Every mesh carries lighter versions of itself for far off, made by Godot's own reduction; all moments of the stroke share the same ones,
## so that nothing flickers from one to the next.

var file: FileAccess
var base := 0


func _initialize() -> void:
	var from := "/tmp/gozzo_new/gozzo.bin"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--from="):
			from = a.trim_prefix("--from=")
	file = FileAccess.open(from, FileAccess.READ)
	var n := file.get_32()
	var head: Dictionary = JSON.parse_string(file.get_buffer(n).get_string_from_utf8())
	base = 4 + n
	var out := {"at": PackedFloat32Array(head.at), "rest": float(head.rest), "hands": head.hands, "full": head.full}
	out["skin"] = _v3(head.skin)
	for k in ["boat", "oars_in", "child"]:
		out[k] = _meshes(k, head[k])[0]
	var r := _meshes("rower", head.rower)
	out["sit"] = r.pop_back()
	out["rower"] = r
	var res := Resource.new()
	res.set_meta("gozzo", out)
	print("saved ", ResourceSaver.save(res, "res://kit/props/gozzo/gozzo.res", ResourceSaver.FLAG_COMPRESS))
	quit()


func _bytes(at: Array) -> PackedByteArray:
	file.seek(base + int(at[0]))
	return file.get_buffer(int(at[1]))


func _v3(at: Array) -> PackedVector3Array:
	return _bytes(at).to_vector3_array()


## One mesh for each moment; `head.surfaces[..].frames[moment]` = place, normal, and for a moving thing the next place and normal.
func _meshes(what: String, head: Dictionary) -> Array:
	var out := []
	var count: int = head.surfaces[0].frames.size()
	for i in count:
		out.append(ArrayMesh.new())
	for s in head.surfaces:
		var idx := _bytes(s.index).to_int32_array()
		var uv := _bytes(s.uv).to_vector2_array()
		var uv2 := PackedVector2Array()
		for t in _bytes(s.tag).to_float32_array():
			uv2.append(Vector2(t, 0))
		var lods := {}
		for i in count:
			var F: Array = s.frames[i]
			var A := []
			A.resize(Mesh.ARRAY_MAX)
			A[Mesh.ARRAY_VERTEX] = _v3(F[0])
			A[Mesh.ARRAY_NORMAL] = _v3(F[1])
			A[Mesh.ARRAY_TEX_UV] = uv
			A[Mesh.ARRAY_TEX_UV2] = uv2
			A[Mesh.ARRAY_INDEX] = idx
			var st := SurfaceTool.new()
			st.create_from_arrays(A)
			st.generate_tangents()
			A = st.commit_to_arrays()
			var nv: int = uv.size()
			if (A[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() != nv:
				push_error("the tangents split the mesh")
			if i == 0:
				lods = _lighter(A)
				var says := []
				for e in lods:
					says.append("%d from %.3f" % [lods[e].size() / 3, e])
				print("%s: %d triangles, %d corners, %d moments; lighter: %s" % [what, idx.size() / 3, nv, count, ", ".join(says)])
			var flags := 0
			if F.size() > 2:
				var next := _v3(F[2])
				var nn := _v3(F[3])
				var way := PackedFloat32Array()
				way.resize(nv * 3)
				var turn := PackedByteArray()
				turn.resize(nv * 4)
				for k in nv:
					var d: Vector3 = next[k] - A[Mesh.ARRAY_VERTEX][k]
					for c in 3:
						way[k * 3 + c] = d[c]
						turn.encode_s8(k * 4 + c, int(round(nn[k][c] * 127.0)))
				A[Mesh.ARRAY_CUSTOM0] = way
				A[Mesh.ARRAY_CUSTOM1] = turn
				flags = (Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA8_SNORM << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)
			(out[i] as ArrayMesh).add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, A, [], lods, flags)
	return out


## Godot's own lighter versions of these triangles: {how far off the shape is, in metres: the triangles that are left}.
func _lighter(A: Array) -> Dictionary:
	var im := ImporterMesh.new()
	im.add_surface(Mesh.PRIMITIVE_TRIANGLES, A)
	im.generate_lods(25.0, 60.0, [])
	var out := {}
	for l in im.get_surface_lod_count(0):
		out[im.get_surface_lod_size(0, l)] = im.get_surface_lod_indices(0, l)
	return out
