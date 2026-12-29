class_name RopeMan
extends RefCounted
## O3 (28 Dec 2026): the man of the gozzo, bent by bones: the same man, with the same trousers, boots and shirt, whether he tosses the rope (toss_bones.res), rows (row_bones.res), throws the net
## (net_bones.res) or hauls the boat up the beach, walks off with the fish and turns the winch (haul_bones.res). Each file is one movement (tools/kit/people/legs, tools/bake_bones.gd): "mesh" (0: his head,
## arms and hands; 1: his clothes and boots, a picture of their own), "bones" (a row for each moment, at the seconds "times"), "folds" of the cloth. Which row he is at is one number for each man and frame.


## What a file holds, its two materials made.
static func read(file: String, key: String, shader: String) -> Dictionary:
	var P: Dictionary = (load("res://kit/props/gozzo/%s.res" % file) as Resource).get_meta(key)
	for i in (P.mesh as ArrayMesh).get_surface_count():
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/%s.gdshader" % shader)
		m.set_shader_parameter("colour", load("res://kit/people/%s_c.webp" % ("man" if i == 0 else "legs")))
		m.set_shader_parameter("bumps", load("res://kit/people/%s_n.webp" % ("man" if i == 0 else "legs")))
		for k in ["bones", "bone_count", "about"]:
			m.set_shader_parameter(k, P[k])
		for k in ["folds", "fold_count", "fold_first"]:
			m.set_shader_parameter(k, P.folds[i][k])
		m.set_shader_parameter("dir_part", float(P.dir))
		(P.mesh as ArrayMesh).surface_set_material(i, m)
	return P


## Which row it is at a second, with the part of the way to the next one (the rows lie close together where he is swift). from, count: the rows of one piece of the movement.
static func row_at(times: PackedFloat32Array, t: float, from := 0, count := -1) -> float:
	var last := (times.size() if count < 0 else from + count) - 1
	var a := from
	var b := last
	while b - a > 1:
		var mid := (a + b) / 2
		if times[mid] <= t:
			a = mid
		else:
			b = mid
	return a + clampf((t - times[a]) / maxf(times[b] - times[a], 0.00001), 0.0, 1.0)


## Where every corner of one of his two surfaces is at a row, worked out as shaders/bones.gdshaderinc does it (for the tests; the game leaves that to the graphics card). only: which corners (none: all).
static func corners(P: Dictionary, s: int, row: float, only := PackedInt32Array()) -> PackedVector3Array:
	var im: Image = P.get("_image")
	if im == null:
		im = (P.bones as ImageTexture).get_image().duplicate()
		im.convert(Image.FORMAT_RGBAF)
		P["_image"] = im
	var A := (P.mesh as ArrayMesh).surface_get_arrays(s)
	var F: Dictionary = P.folds[s]
	var fi: Image = (F.folds as ImageTexture).get_image()
	var r0 := int(row)
	var r1 := mini(r0 + 1, int(P.rows) - 1)
	var u := row - r0
	var told := func(x: int) -> Color: return im.get_pixel(x, r0 + 1).lerp(im.get_pixel(x, r1 + 1), u)
	var at: Array[Transform3D] = []
	for b in int(P.bone_count):
		var q: Color = told.call(b * 2)
		var p: Color = told.call(b * 2 + 1)
		var m := im.get_pixel(b * 2 + 1, 0)
		var turn := Basis(Quaternion(q.r, q.g, q.b, q.a).normalized())
		at.append(Transform3D(turn, Vector3(p.r, p.g, p.b) + (P.about as Vector3) - turn * Vector3(m.r, m.g, m.b)))
	var much := PackedFloat32Array()
	for k in int(F.fold_count):
		much.append((told.call(int(P.bone_count) * 2 + ((int(F.fold_first) + k) >> 2)) as Color)[k & 3])
	var v: PackedVector3Array = A[Mesh.ARRAY_VERTEX]
	var uv2: PackedVector2Array = A[Mesh.ARRAY_TEX_UV2]
	var who: PackedByteArray = A[Mesh.ARRAY_CUSTOM0]
	var share: PackedByteArray = A[Mesh.ARRAY_CUSTOM1]
	var out := PackedVector3Array()
	for i in (only if not only.is_empty() else PackedInt32Array(range(v.size()))):
		var x := v[i]
		var cloth := int(floorf(uv2[i].y + 0.5))
		if cloth >= 0:
			for k in much.size():
				var c := fi.get_pixel(k * 2, cloth)
				x += (Vector3(c.r, c.g, c.b) * 255.0 - Vector3.ONE * 128.0) / 127.0 * much[k]
		var sum := Vector3.ZERO
		for k in 4:
			if share[i * 4 + k] > 0:
				sum += at[who[i * 4 + k]] * x * (share[i * 4 + k] / 255.0)
		out.append(sum)
	return out
