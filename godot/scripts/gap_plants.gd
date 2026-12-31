extends RefCounted
## N15 (28 Dec 2026), AS1: the plants of the vegetable plot that fills a gap: chard, tomatoes, cabbages, beans, lettuce and basil, three of each. Made by tools/kit/props/plants.py
## (leaves cut out of pictures, three levels of detail in one mesh); they wear PropKit.PLANTS, one material for all plants. Drawing only. Used by preload.
const FILE := "res://kit/props/plants/vegetables.glb"

static var plants := {}                                          # "cabbage0" -> its mesh


static func _plant(kind: String, seed_: int) -> Mesh:
	if plants.is_empty():
		var all: Node = (load(FILE) as PackedScene).instantiate()
		for v in all.get_children():
			plants[String(v.name)] = (v.get_child(0) as MeshInstance3D).mesh
		all.free()
	return plants[kind + str(seed_)]


## GOAT1 (Adam's sheet of 31 Dec 2026): one simple heap of the same size, no loose stalks: close rings, its colour in short streaks.
static var _hay_plain: Mesh
static func hay_plain() -> Mesh:
	if _hay_plain != null:
		return _hay_plain
	var noise := FastNoiseLite.new()
	noise.seed = 77
	noise.frequency = 1.0
	var rings := 14
	var n := 44
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for r in rings + 1:
		var t := float(r) / rings
		for k in n:
			var a := TAU * k / n
			var w := pow(cos(t * PI * 0.5) * 0.985 + 0.015, 0.66)
			var d := Vector3(cos(a), t * 1.6, sin(a))
			var bump := 1.0 + 0.11 * noise.get_noise_3dv(d * 1.4) + 0.05 * noise.get_noise_3dv(d * 6.0)
			var p := Vector3(cos(a) * 0.76 * w * bump, 0.90 * t * (1.0 + 0.06 * noise.get_noise_3dv(d * 2.0)), sin(a) * 0.64 * w * bump)
			var c := Color(0.60, 0.49, 0.27).lerp(Color(0.80, 0.69, 0.42), clampf(0.5 + 0.9 * noise.get_noise_3d(cos(a) * 9.0, t * 26.0, sin(a) * 9.0), 0.0, 1.0))
			st.set_color(c.darkened(0.38 * (1.0 - t) * (1.0 - t)))
			st.set_uv(Vector2(a, t))
			st.add_vertex(p)
	for r in rings:
		for k in n:
			var q := [r * n + k, r * n + (k + 1) % n, (r + 1) * n + (k + 1) % n, (r + 1) * n + k]
			for i in [0, 2, 1, 0, 3, 2] if (r + k) % 2 == 0 else [0, 3, 1, 1, 3, 2]:
				st.add_index(q[i])
	st.generate_normals()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 1.0
	mat.metallic_specular = 0.1
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	st.set_material(mat)
	_hay_plain = st.commit()
	return _hay_plain


## FS1: a heap of hay, about 1.6 x 1.35 m and 1 m high: a rounded heap, and loose stalks that stick out of it.
static var _hay: Mesh
static func hay() -> Mesh:
	if _hay != null:
		return _hay
	var rng := RandomNumberGenerator.new()
	rng.seed = 1902
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := 6
	var n := 16
	var P := []
	for r in rings + 1:
		var t := float(r) / rings
		var row := []
		for k in n:
			var a := TAU * k / n
			var bump := 1.0 + 0.10 * sin(a * 3.0 + r) + rng.randf_range(-0.05, 0.05)
			var w := cos(t * PI * 0.5) * 0.98 + 0.02
			w = pow(w, 0.62) if t < 0.98 else 0.05
			row.append(Vector3(cos(a) * 0.74 * w * bump, 0.95 * t + rng.randf_range(-0.02, 0.03) * (1.0 if r > 0 else 0.0), sin(a) * 0.62 * w * bump))
		P.append(row)
	var tone := func() -> Color: return Color(0.62, 0.50, 0.27).lerp(Color(0.80, 0.68, 0.40), rng.randf())
	for r in rings:
		for k in n:
			var q := [P[r][k], P[r][(k + 1) % n], P[r + 1][(k + 1) % n], P[r + 1][k]]
			var c: Color = tone.call()
			for i in [0, 2, 1, 0, 3, 2]:
				var v: Vector3 = q[i]
				st.set_normal(Vector3(v.x, 0.25 + v.y * 0.5, v.z).normalized())
				st.set_color(c.darkened(0.35 * (1.0 - v.y)))
				st.add_vertex(v)
	for i in 260:                                               # the stalks
		var r := rng.randi_range(0, rings - 1)
		var v: Vector3 = P[r][rng.randi() % n]
		v += Vector3(0, rng.randf() * 0.15, 0)
		var out := Vector3(v.x, 0.2, v.z).normalized()
		var d := (out.cross(Vector3.UP).normalized() * rng.randf_range(-1.0, 1.0) + Vector3.DOWN * rng.randf_range(-0.2, 0.8) + out * rng.randf_range(0.1, 0.5)).normalized() * rng.randf_range(0.14, 0.34)
		var s := d.cross(out).normalized() * rng.randf_range(0.006, 0.013)
		var c: Color = tone.call().lightened(0.12)
		for e in [v - s, v + s, v + d, v + s, v - s, v + d]:
			st.set_normal((out + Vector3.UP * 0.4).normalized())
			st.set_color(c)
			st.add_vertex(e if e.y > 0.01 else Vector3(e.x, 0.01, e.z))
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 1.0
	mat.metallic_specular = 0.1
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	st.set_material(mat)
	var mesh := st.commit()
	_hay = mesh
	return mesh
