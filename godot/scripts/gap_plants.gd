extends RefCounted
## N15 (28 Dec 2026): the plants of the vegetable plot that fills a gap: chard, tomatoes, cabbages, beans, lettuce and basil, made here (from the mock-up,
## docs/mockups/gaps-and-slopes/drawn-with.gd.txt). Drawing only. Used by preload.

static var plants := {}


static func _leaf(st: SurfaceTool, base: Vector3, yaw: float, lean: float, long: float, wide: float, col: Color, rib: Color, curl := 0.9) -> void:
	var d := Vector3(cos(yaw), 0, sin(yaw))
	var s := Vector3(-d.z, 0, d.x)
	var last := []
	var p := base
	var ang := lean
	for k in 5:
		var t := k / 4.0
		var w := wide * sin(PI * clampf(0.12 + t * 0.86, 0.0, 1.0))
		var nrm := (Vector3.UP * cos(ang) - d * sin(ang)).normalized()
		var cc := rib.lerp(col, clampf(t * 1.6, 0.0, 1.0))
		var row := [p - s * w + nrm * w * 0.25, p, p + s * w + nrm * w * 0.25, nrm, cc]
		if not last.is_empty():
			for q in [[last[0], last[1], row[1], row[0]], [last[1], last[2], row[2], row[1]]]:
				for i in [0, 1, 2, 0, 2, 3]:
					st.set_normal(nrm)
					st.set_color(cc if i > 1 else last[4])
					st.add_vertex(q[i])
		last = row
		p += (d * cos(ang) + Vector3.UP * sin(ang)) * long / 4.0
		ang -= curl / 4.0


static func _plant(kind: String, seed_: int) -> ArrayMesh:
	var key := kind + str(seed_)
	if plants.has(key):
		return plants[key]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(key)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	match kind:
		"cabbage", "lettuce":
			var cb := kind == "cabbage"
			var c := Color(0.20, 0.36, 0.24) if cb else Color(0.36, 0.55, 0.14)
			var r := Color(0.55, 0.66, 0.50) if cb else Color(0.62, 0.72, 0.36)
			for ring in 3:
				for k in [9, 7, 5][ring]:
					var yaw: float = TAU * k / [9, 7, 5][ring] + ring * 0.4 + rng.randf_range(-0.15, 0.15)
					var sz: float = [0.33, 0.25, 0.17][ring] * (1.0 if cb else 0.72) * rng.randf_range(0.9, 1.12)
					_leaf(st, Vector3(0, 0.03 + ring * 0.035, 0), yaw, [0.45, 0.95, 1.35][ring], sz, sz * 0.42, c.lightened(ring * 0.09) * rng.randf_range(0.9, 1.1), r, 1.0)
		"basil", "chard":
			var ch := kind == "chard"
			for k in 26 if not ch else 14:
				var yaw := rng.randf() * TAU
				var up := rng.randf_range(0.04, 0.26)
				var sz := rng.randf_range(0.09, 0.15) if not ch else rng.randf_range(0.3, 0.42)
				var b := Vector3(cos(yaw), 0, sin(yaw)) * rng.randf_range(0.0, 0.08) + Vector3(0, up if not ch else 0.0, 0)
				_leaf(st, b, yaw, rng.randf_range(0.2, 0.9) if not ch else rng.randf_range(0.9, 1.35), sz, sz * (0.38 if not ch else 0.22), (Color(0.24, 0.46, 0.10) if not ch else Color(0.13, 0.33, 0.10)) * rng.randf_range(0.85, 1.2), Color(0.4, 0.55, 0.2) if not ch else Color(0.72, 0.22, 0.20), 0.7)
		"beans", "tomato":
			var tall := 1.75 if kind == "beans" else 1.15
			for a in 3 if kind == "beans" else 1:                     # canes
				var ft := Vector3(cos(TAU * a / 3.0), 0, sin(TAU * a / 3.0)) * (0.24 if kind == "beans" else 0.0)
				var hd := Vector3(0, tall, 0)
				for s in 4:
					var o1 := Vector3(cos(TAU * s / 4.0), 0, sin(TAU * s / 4.0)) * 0.014
					var o2 := Vector3(cos(TAU * (s + 1) / 4.0), 0, sin(TAU * (s + 1) / 4.0)) * 0.014
					for q in [ft + o1, ft + o2, hd + o2, ft + o1, hd + o2, hd + o1]:
						st.set_normal(o1.normalized())
						st.set_color(Color(0.55, 0.42, 0.25))
						st.add_vertex(q)
				for k in 26 if kind == "beans" else 60:
					var t := rng.randf_range(0.08, 0.97)
					var yaw := rng.randf() * TAU
					var sz := rng.randf_range(0.11, 0.19)
					_leaf(st, ft.lerp(hd, t) + Vector3(cos(yaw), 0, sin(yaw)) * 0.03, yaw, rng.randf_range(-0.2, 0.6), sz, sz * 0.42, Color(0.20, 0.40, 0.11) * rng.randf_range(0.8, 1.25), Color(0.32, 0.48, 0.18), 1.1)
				if kind == "tomato":
					for k in 9:
						var yaw := rng.randf() * TAU
						var at := Vector3(cos(yaw) * 0.13, rng.randf_range(0.25, 0.9), sin(yaw) * 0.13)
						var col := Color(0.78, 0.10, 0.05) if rng.randf() < 0.7 else Color(0.80, 0.45, 0.10)
						for i in 6:
							for j in 3:
								var qs := []
								for ij in [[i, j], [i + 1, j], [i + 1, j + 1], [i, j + 1]]:
									var th: float = PI * ij[1] / 3.0
									var ph: float = TAU * ij[0] / 6.0
									qs.append(Vector3(sin(th) * cos(ph), cos(th), sin(th) * sin(ph)))
								for q in [0, 1, 2, 0, 2, 3]:
									st.set_normal(qs[q])
									st.set_color(col)
									st.add_vertex(at + qs[q] * 0.042)
	var im := ImporterMesh.new()                                 # (with the reduced versions Godot makes of every model it imports)
	im.add_surface(Mesh.PRIMITIVE_TRIANGLES, st.commit_to_arrays())
	im.generate_lods(25.0, 60.0, [])
	var mesh := im.get_mesh()
	var mt := StandardMaterial3D.new()
	mt.vertex_color_use_as_albedo = true
	mt.vertex_color_is_srgb = true
	mt.cull_mode = BaseMaterial3D.CULL_DISABLED
	mt.roughness = 0.75
	mt.metallic_specular = 0.25
	mt.backlight_enabled = true
	mt.backlight = Color(0.10, 0.14, 0.04)
	mesh.surface_set_material(0, mt)
	plants[key] = mesh
	return mesh


## FS1: a heap of hay, about 1.6 x 1.35 m and 1 m high: a rounded heap, and loose stalks that stick out of it.
static func hay() -> Mesh:
	if plants.has("hay"):
		return plants["hay"]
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
	plants["hay"] = mesh
	return mesh
