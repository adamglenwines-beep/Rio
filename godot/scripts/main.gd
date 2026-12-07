extends Node3D
## Borgo Godot test, V1: a small flat Ligurian scene (piazza, one lane, six houses).
## Everything is built here in code at start-up; there is no generator and no gameplay.
## To change a house, edit its entry in HOUSES below.

const VERSION := "Borgo · Godot test v1.1 · Texture houses"

# Limewash colours (brighter cousins of the pigment notes), trim, shutters.
const CREAM := Color(0.80, 0.75, 0.65)
const GREEN := Color(0.25, 0.47, 0.27)
const BROWN := Color(0.45, 0.31, 0.24)
const TEAL := Color(0.22, 0.48, 0.50)

var HOUSES := [
	{   # A: coral red, back row left
		"name": "A", "pos": Vector3(-9.25, 0, -13), "rot": 0.0, "w": 7.5, "d": 8.0, "floors": 3,
		"tint": Color(0.80, 0.30, 0.22), "wear": 0.45, "trim": CREAM, "shutter": GREEN, "quoins": true, "seed": 11,
		"sides": {"front": {"bays": 3, "gf": ["win", "door_arch", "win"], "balc": {1: [1]}}, "right": "blank"},
	},
	{   # B: tall orange house beside the lane
		"name": "B", "pos": Vector3(-2.5, 0, -13), "rot": 0.0, "w": 6.0, "d": 8.0, "floors": 4,
		"tint": Color(0.91, 0.60, 0.30), "wear": 0.3, "trim": CREAM, "shutter": GREEN, "seed": 23, "door": Color(0.24, 0.42, 0.26),
		"sides": {"front": {"bays": 2, "gf": ["door", "win"], "balc": {1: [1], 3: [0]}}, "left": "blank",
			"right": {"bays": 3, "gf": ["win", "none", "win"], "skip": [[2, 1]]}},
	},
	{   # C: pale stone-coloured house with the shop
		"name": "C", "pos": Vector3(7.7, 0, -13.5), "rot": 0.0, "w": 8.0, "d": 9.0, "floors": 3,
		"tint": Color(0.84, 0.77, 0.68), "wear": 0.25, "trim": Color(0.74, 0.70, 0.64), "shutter": BROWN, "seed": 37,
		"quoins": true, "flowerbox": 0.2,
		"sides": {"front": {"bays": 3, "gf": ["shop", "shop", "door"], "balc": {1: [0, 1]}},
			"left": {"bays": 3, "gf": ["none", "win", "door"], "skip": [[1, 0]]}},
	},
	{   # D: yellow house on the left of the piazza, stone ground floor, bougainvillea
		"name": "D", "pos": Vector3(-16.5, 0, -4), "rot": 90.0, "w": 10.0, "d": 7.0, "floors": 3,
		"tint": Color(0.92, 0.73, 0.38), "wear": 0.4, "trim": CREAM, "shutter": TEAL, "seed": 41,
		"ground_tint": Color(0.86, 0.82, 0.74), "door": Color(0.25, 0.44, 0.46),
		"sides": {"front": {"bays": 4, "gf": ["win", "door_arch", "arch", "win"], "balc": {1: [1, 2]}}},
	},
	{   # E: faded blue house on the right of the piazza (in shade most of the day)
		"name": "E", "pos": Vector3(16.2, 0, -3.5), "rot": -90.0, "w": 9.0, "d": 7.0, "floors": 3,
		"tint": Color(0.42, 0.66, 0.80), "wear": 0.6, "trim": CREAM, "shutter": GREEN, "seed": 53,
		"sides": {"front": {"bays": 4, "gf": ["door", "win", "win", "door_arch"], "balc": {2: [1], 1: [3]}}},
	},
	{   # F: pink house closing the end of the lane
		"name": "F", "pos": Vector3(2.1, 0, -25.5), "rot": 0.0, "w": 7.0, "d": 6.0, "floors": 3,
		"tint": Color(0.86, 0.46, 0.44), "wear": 0.35, "trim": CREAM, "shutter": BROWN, "seed": 67,
		"sides": {"front": {"bays": 3, "gf": ["win", "arch", "win"], "balc": {1: [1]}}},
	},
]

# Standalone houses that use the downloaded CC0 texture sets, for comparing with the drawn ones.
# They stand in a row to the left of the piazza, facing the same way as the yellow house.
var TEX_HOUSES := [
	{   # T1: plastered_wall tinted coral, green painted-wood shutters, RoofingTiles012A
		"name": "T1", "label": "T1\nplastered_wall (tinted)\nPaintedWood009A\nRoofingTiles012A",
		"pos": Vector3(-54, 0, -17), "rot": 90.0, "w": 7.5, "d": 7.0, "floors": 3, "seed": 71, "trim": CREAM,
		"wall": "plastered_wall", "tint": Color(0.86, 0.42, 0.32), "gain": 1.75,
		"shutter_tex": "PaintedWood009A", "roof_tex": "RoofingTiles012A", "quoins": true,
		"sides": {"front": {"bays": 3, "gf": ["win", "door_arch", "win"], "balc": {1: [1]}}},
	},
	{   # T2: red_plaster_weathered as it comes, blue painted-wood shutters, RoofingTiles008
		"name": "T2", "label": "T2\nred_plaster_weathered\nPaintedWood007A\nRoofingTiles008",
		"pos": Vector3(-54, 0, -5), "rot": 90.0, "w": 7.5, "d": 7.0, "floors": 3, "seed": 83, "trim": CREAM,
		"wall": "red_plaster_weathered", "tint": Color(1, 1, 1), "gain": 1.0,
		"shutter_tex": "PaintedWood007A", "roof_tex": "RoofingTiles008",
		"sides": {"front": {"bays": 3, "gf": ["door", "win", "win"], "balc": {2: [1]}}},
	},
	{   # T3: Plaster003 tinted ochre over a Bricks078 rubble-stone ground floor, RoofingTiles006
		"name": "T3", "label": "T3\nPlaster003 (tinted) + Bricks078\nPaintedWood003\nRoofingTiles006",
		"pos": Vector3(-54, 0, 7), "rot": 90.0, "w": 7.5, "d": 7.0, "floors": 3, "seed": 97, "trim": CREAM,
		"wall": "Plaster003", "tint": Color(0.95, 0.78, 0.45), "gain": 1.15, "ground_wall": "Bricks078",
		"shutter_tex": "PaintedWood003", "roof_tex": "RoofingTiles006", "string_course": true,
		"sides": {"front": {"bays": 3, "gf": ["win", "arch", "door"], "balc": {1: [0]}}},
	},
]

var VIEWS := [
	{"name": "overview", "target": Vector3(0, 3.5, -6), "yaw": 0.0, "pitch": -30.0, "dist": 48.0, "fov": 40.0},
	{"name": "piazza", "target": Vector3(-1, 4.2, -7), "yaw": 14.0, "pitch": -2.0, "dist": 19.0, "fov": 58.0},
	{"name": "lane", "target": Vector3(2.1, 3.4, -19), "yaw": 0.0, "pitch": -1.0, "dist": 9.5, "fov": 62.0},
	{"name": "yellow-house", "target": Vector3(-13, 4.4, -4), "yaw": 72.0, "pitch": -4.0, "dist": 15.0, "fov": 50.0},
	{"name": "three-quarter", "target": Vector3(0, 4, -7), "yaw": 38.0, "pitch": -17.0, "dist": 36.0, "fov": 42.0},
	{"name": "texture-houses", "target": Vector3(-50.5, 5.0, -5), "yaw": 90.0, "pitch": -4.0, "dist": 24.0, "fov": 52.0},
	{"name": "texture-close", "target": Vector3(-50.5, 4.6, -5), "yaw": 78.0, "pitch": -2.0, "dist": 10.0, "fov": 55.0},
	{"name": "texture-vs-drawn", "target": Vector3(-30, 4.0, -4), "yaw": 22.0, "pitch": -20.0, "dist": 58.0, "fov": 42.0},
	{"name": "red-house-close", "target": Vector3(-9.2, 4.6, -9), "yaw": -18.0, "pitch": 2.0, "dist": 10.5, "fov": 50.0},
]

var mats := {}
var cam: Camera3D


func _ready() -> void:
	_materials()
	_environment()
	_ground()
	var wall_shader: Shader = load("res://shaders/plaster.gdshader")
	for spec in HOUSES:
		var wm := ShaderMaterial.new()
		wm.shader = wall_shader
		wm.set_shader_parameter("tint", spec.tint)
		wm.set_shader_parameter("wear", spec.get("wear", 0.35))
		wm.set_shader_parameter("base_y", 0.0)
		wm.set_shader_parameter("top_y", House.height(spec))
		if spec.has("ground_tint"):
			wm.set_shader_parameter("ground_tint", spec.ground_tint)
			wm.set_shader_parameter("ground_h", House.GF - 0.1)
		wm.set_shader_parameter("detail_tex", load("res://textures/plaster_detail.jpg"))
		wm.set_shader_parameter("brick_tex", load("res://textures/brick.jpg"))
		wm.set_shader_parameter("noise_tex", load("res://textures/noise.png"))
		var mi := House.build(spec, mats, wm)
		mi.name = "House" + spec.name
		mi.position = spec.pos
		mi.rotation_degrees.y = spec.rot
		add_child(mi)
	_props(wall_shader)
	_texture_houses()

	cam = Camera3D.new()
	cam.set_script(load("res://scripts/orbit_camera.gd"))
	cam.presets = VIEWS
	add_child(cam)
	cam.set_view(VIEWS[0])
	cam.current = true
	_ui()

	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			_shots(arg.trim_prefix("--shots="))


func _tex(name: String) -> Texture2D:
	return load("res://textures/" + name + ".jpg")


## Standard material from a downloaded set, mapped in world space (no UVs needed).
func _set_mat(set_name: String, scale: float, triplanar := true) -> StandardMaterial3D:
	var m := _mat(true, 0.8)
	m.albedo_texture = _tex(set_name + "_c")
	m.normal_enabled = true
	m.normal_texture = _tex(set_name + "_n")
	if triplanar:
		m.uv1_triplanar = true
		m.uv1_world_triplanar = true
	m.uv1_scale = Vector3(scale, scale, scale)
	return m


func _texture_houses() -> void:
	var sh: Shader = load("res://shaders/plaster_tex.gdshader")
	var mb := MeshBuilder.new()
	for spec in TEX_HOUSES:
		var wm := ShaderMaterial.new()
		wm.shader = sh
		wm.set_shader_parameter("tint", spec.tint)
		wm.set_shader_parameter("gain", spec.gain)
		wm.set_shader_parameter("top_y", House.height(spec))
		wm.set_shader_parameter("col_tex", _tex(spec.wall + "_c"))
		wm.set_shader_parameter("nrm_tex", _tex(spec.wall + "_n"))
		wm.set_shader_parameter("rgh_tex", _tex(spec.wall + "_r"))
		if spec.has("ground_wall"):
			wm.set_shader_parameter("ground_h", House.GF - 0.1)
			wm.set_shader_parameter("g_col_tex", _tex(spec.ground_wall + "_c"))
			wm.set_shader_parameter("g_nrm_tex", _tex(spec.ground_wall + "_n"))
			wm.set_shader_parameter("g_rgh_tex", _tex(spec.ground_wall + "_r"))
		var hm := mats.duplicate()
		hm["tex_shutter"] = _set_mat(spec.shutter_tex, 0.9)
		hm["tex_roof"] = _set_mat(spec.roof_tex, 0.42, false)
		spec["mat_shutter"] = "tex_shutter"
		spec["mat_door"] = "tex_shutter"
		spec["mat_roof"] = "tex_roof"
		spec["shutter"] = Color(1, 1, 1)
		spec["door"] = Color(0.92, 0.92, 0.92)
		var mi := House.build(spec, hm, wm)
		mi.name = "House" + spec.name
		mi.position = spec.pos
		mi.rotation_degrees.y = spec.rot
		add_child(mi)
		var lb := Label3D.new()
		lb.text = spec.label
		lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lb.font_size = 40
		lb.outline_size = 14
		lb.pixel_size = 0.011
		lb.position = spec.pos + Vector3(0, House.height(spec) + 4.2, 0)
		add_child(lb)
		# paving apron and a few pots so each stands like the others
		var front: Vector3 = spec.pos + Vector3(3.5, 0, 0)
		mb.box("stone", front + Vector3(2.0, 0.012, 0), Vector3(4.0, 0.03, 8.4), Basis.IDENTITY, Color(0.66, 0.63, 0.58))
	var mi2 := MeshInstance3D.new()
	mi2.mesh = mb.commit(mats)
	add_child(mi2)


func _mat(col_from_vertex := true, rough := 0.8, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = col_from_vertex
	m.vertex_color_is_srgb = true
	m.roughness = rough
	m.metallic = metal
	return m


func _materials() -> void:
	var stone := _mat(true, 0.92)
	mats["stone"] = stone
	mats["wood"] = _mat(true, 0.85)
	mats["paint"] = _mat(true, 0.75)
	mats["iron"] = _mat(true, 0.5, 0.4)
	var glass := _mat(true, 0.1, 0.3)
	glass.metallic_specular = 0.8
	mats["glass"] = glass
	var water := _mat(true, 0.06, 0.1)
	water.emission_enabled = true
	water.emission = Color(0.04, 0.10, 0.11)
	mats["water"] = water
	var cloth := _mat(true, 0.9)
	cloth.cull_mode = BaseMaterial3D.CULL_DISABLED
	mats["cloth"] = cloth
	var lamp := _mat(true, 0.4)
	lamp.emission_enabled = true
	lamp.emission = Color(1.0, 0.75, 0.4)
	lamp.emission_energy_multiplier = 1.5
	mats["lamp"] = lamp
	var roof := ShaderMaterial.new()
	roof.shader = load("res://shaders/roof.gdshader")
	mats["roof"] = roof
	for pair in [["cobble", Color(0.80, 0.82, 0.93)], ["cobble_warm", Color(1.12, 1.05, 0.96)]]:
		var c := _mat(false, 0.9)
		c.albedo_texture = load("res://textures/cobble.jpg")
		c.normal_enabled = true
		c.normal_texture = load("res://textures/cobble_n.jpg")
		c.normal_scale = 0.8
		c.albedo_color = pair[1]
		c.uv1_triplanar = true
		c.uv1_world_triplanar = true
		c.uv1_scale = Vector3(0.3, 0.3, 0.3)
		mats[pair[0]] = c


func _environment() -> void:
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.22, 0.47, 0.88)
	sky_mat.sky_horizon_color = Color(0.72, 0.84, 0.96)
	sky_mat.ground_horizon_color = Color(0.72, 0.80, 0.90)
	sky_mat.ground_bottom_color = Color(0.50, 0.50, 0.56)
	sky_mat.sun_angle_max = 8.0
	var sky := Sky.new()
	sky.sky_material = sky_mat
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.66, 0.64, 0.80)
	env.ambient_light_sky_contribution = 0.25
	env.ambient_light_energy = 0.62
	env.fog_enabled = true
	env.fog_light_color = Color(0.74, 0.83, 0.94)
	env.fog_density = 0.0012
	env.fog_sky_affect = 0.0
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 5.0
	env.ssao_enabled = true
	env.ssao_radius = 1.2
	env.ssao_intensity = 2.2
	env.glow_enabled = true
	env.glow_intensity = 0.35
	env.glow_bloom = 0.04
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.22
	env.adjustment_contrast = 1.04
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	var sun := DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.94, 0.82)
	sun.light_energy = 1.7
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 110.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.shadow_blur = 1.4
	sun.shadow_bias = 0.04
	sun.shadow_normal_bias = 1.2
	add_child(sun)
	sun.look_at_from_position(Vector3(15, 25, 20), Vector3.ZERO)

	# soft violet-blue fill from the far side, so shade has colour (no shadows)
	var fill := DirectionalLight3D.new()
	fill.light_color = Color(0.62, 0.66, 0.95)
	fill.light_energy = 0.22
	fill.light_specular = 0.0
	add_child(fill)
	fill.look_at_from_position(Vector3(-18, 10, -12), Vector3.ZERO)
	# warm bounce off the paving
	var bounce := DirectionalLight3D.new()
	bounce.light_color = Color(1.0, 0.82, 0.62)
	bounce.light_energy = 0.14
	bounce.light_specular = 0.0
	add_child(bounce)
	bounce.look_at_from_position(Vector3(4, -12, 6), Vector3.ZERO)


func _ground() -> void:
	var mb := MeshBuilder.new()
	var s := 400.0
	mb.quad("cobble", Vector3(-s, 0, s), Vector3(s, 0, s), Vector3(s, 0, -s), Vector3(-s, 0, -s), Vector3.UP)
	var c := Vector3(0, 0, -2.5)
	var pale := Color(0.86, 0.83, 0.76)
	# round piazza: warm setts inside a pale stone ring, with pale bands running out
	mb.lathe("cobble_warm", c, [Vector2(6.0, 0.025), Vector2(0.001, 0.025)], 48)
	mb.lathe("stone", c, [Vector2(6.55, 0.0), Vector2(6.55, 0.035), Vector2(6.0, 0.035)], 48, pale)
	for a in [0.0, 90.0, 180.0, 270.0, 45.0, 135.0]:
		var dir := Vector3(cos(deg_to_rad(a)), 0, sin(deg_to_rad(a)))
		var len := 7.0 if int(a) % 90 == 0 else 5.0
		mb.box("stone", c + dir * (6.5 + len * 0.5) + Vector3.UP * 0.012, Vector3(len, 0.03, 0.42),
			Basis(dir, Vector3.UP, dir.cross(Vector3.UP)), pale)
	# pale edging down the lane
	for x in [0.9, 3.3]:
		mb.box("stone", Vector3(x, 0.012, -15.8), Vector3(0.3, 0.03, 13.4), Basis.IDENTITY, pale)
	var mi := MeshInstance3D.new()
	mi.mesh = mb.commit(mats)
	mi.name = "Ground"
	add_child(mi)


func _props(wall_shader: Shader) -> void:
	var mb := MeshBuilder.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 2026
	var X := Vector3.RIGHT
	var Z := Vector3.BACK
	Props.fountain(mb, Vector3(0, 0.03, -2.5))

	# pots, lots of them, tucked along the house fronts (clear of the doors)
	Props.pot_row(mb, rng, Vector3(-12.7, 0, -8.6), Vector3(-10.5, 0, -8.6), 6, Z)
	Props.pot_row(mb, rng, Vector3(-7.9, 0, -8.6), Vector3(-5.8, 0, -8.6), 5, Z)
	Props.pot_row(mb, rng, Vector3(-2.3, 0, -8.6), Vector3(0.2, 0, -8.6), 6, Z)
	Props.pot_row(mb, rng, Vector3(11.2, 0, -8.6), Vector3(11.7, 0, -8.6), 2, Z)
	Props.pot_row(mb, rng, Vector3(-12.6, 0, 0.8), Vector3(-12.6, 0, -1.5), 6, X)
	Props.pot_row(mb, rng, Vector3(-12.6, 0, -6.7), Vector3(-12.6, 0, -8.6), 5, X)
	Props.pot_row(mb, rng, Vector3(12.3, 0, -5.6), Vector3(12.3, 0, -1.5), 9, -X)
	Props.pot_row(mb, rng, Vector3(0.75, 0, -11.5), Vector3(0.75, 0, -16.5), 6, X * 0.3)
	Props.pot_row(mb, rng, Vector3(3.45, 0, -14.0), Vector3(3.45, 0, -17.5), 4, -X * 0.3)
	Props.pot_row(mb, rng, Vector3(-0.8, 0, -22.2), Vector3(1.0, 0, -22.2), 4, Z)
	# a few big feature pots on the piazza
	for at in [Vector3(-5.6, 0, 3.4), Vector3(5.8, 0, 3.2), Vector3(-7.2, 0, -7.0), Vector3(7.0, 0, -6.8)]:
		Props.pot(mb, rng, at, 2.0, 0.2)

	Props.bench(mb, Vector3(-4.2, 0, 3.9), deg_to_rad(160))
	Props.bench(mb, Vector3(4.4, 0, 3.9), deg_to_rad(200))
	Props.bench(mb, Vector3(12.2, 0, -7.6), deg_to_rad(-90))

	Props.lantern(mb, Vector3(-7.95, 3.0, -9.0), Z)
	Props.lantern(mb, Vector3(-5.5 + 1.0, 3.0, -9.0), Z)
	Props.lantern(mb, Vector3(3.7, 3.1, -10.2), -X)
	Props.lantern(mb, Vector3(-13.0, 3.0, -1.5), X)
	Props.lantern(mb, Vector3(12.7, 3.0, -1.4), -X)
	Props.lantern(mb, Vector3(0.5, 3.1, -15.5), X)
	Props.lantern(mb, Vector3(3.9, 3.0, -22.5), Z)

	Props.washing_line(mb, rng, Vector3(0.5, 6.3, -11.2), Vector3(3.7, 6.5, -11.6))
	Props.washing_line(mb, rng, Vector3(0.5, 5.4, -14.6), Vector3(3.7, 5.2, -14.2))
	Props.washing_line(mb, rng, Vector3(0.5, 8.4, -16.2), Vector3(3.7, 8.2, -16.6))
	Props.washing_line(mb, rng, Vector3(-13.0, 8.3, -2.0), Vector3(-6.0, 8.3, -9.0), true)
	Props.washing_line(mb, rng, Vector3(0.4, 8.6, -9.0), Vector3(12.7, 8.4, -5.5), true)

	Props.awning(mb, Vector3(6.36, 3.02, -8.92), Z, 5.5, Color(0.26, 0.50, 0.40), Color(0.92, 0.89, 0.80))
	# crates of produce under the awning
	for k in 5:
		var at := Vector3(4.6 + k * 0.85, 0, -8.2)
		mb.box("wood", at + Vector3(0, 0.3, 0), Vector3(0.7, 0.6, 0.5), Basis(Vector3.UP, rng.randf_range(-0.1, 0.1)), Color(0.66, 0.50, 0.32))
		var fc: Color = [Color(0.90, 0.30, 0.20), Color(0.95, 0.70, 0.20), Color(0.45, 0.65, 0.25), Color(0.95, 0.85, 0.30), Color(0.60, 0.25, 0.45)][k]
		for j in 9:
			mb.blob("paint", at + Vector3(-0.22 + (j % 3) * 0.22, 0.64, -0.13 + (j / 3) * 0.13), Vector3(0.1, 0.09, 0.1), fc.darkened(rng.randf() * 0.12), rng, 5, 3)

	Props.bougainvillea(mb, rng, Vector3(-12.2, 4.75, -4.0), X, 4.4, 1.7)
	Props.bougainvillea(mb, rng, Vector3(-12.95, 8.6, -4.0), X, 1.3, 4.2)
	Props.bougainvillea(mb, rng, Vector3(3.75, 5.6, -17.9), -X, 1.8, 3.0)

	# garden walls closing the gaps behind the lane houses
	var gw := ShaderMaterial.new()
	gw.shader = wall_shader
	gw.set_shader_parameter("tint", Color(0.82, 0.76, 0.66))
	gw.set_shader_parameter("wear", 0.8)
	gw.set_shader_parameter("top_y", 4.0)
	gw.set_shader_parameter("detail_tex", load("res://textures/plaster_detail.jpg"))
	gw.set_shader_parameter("brick_tex", load("res://textures/brick.jpg"))
	gw.set_shader_parameter("noise_tex", load("res://textures/noise.png"))
	mb.box("wall", Vector3(0.3, 1.25, -19.75), Vector3(0.4, 2.5, 5.5))
	mb.box("wall", Vector3(3.9, 1.25, -20.25), Vector3(0.4, 2.5, 4.5))
	mb.box("stone", Vector3(0.3, 2.55, -19.75), Vector3(0.56, 0.12, 5.6), Basis.IDENTITY, CREAM)
	mb.box("stone", Vector3(3.9, 2.55, -20.25), Vector3(0.56, 0.12, 4.6), Basis.IDENTITY, CREAM)

	var all := mats.duplicate()
	all["wall"] = gw
	var mi := MeshInstance3D.new()
	mi.mesh = mb.commit(all)
	mi.name = "Props"
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	add_child(mi)


func _ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var label := Label.new()
	label.text = VERSION + "\nDrag: look around · Right-drag or WASD: move · Wheel: zoom · Keys or buttons 1–9: views (6–8: texture houses)"
	label.position = Vector2(14, 10)
	label.add_theme_color_override("font_color", Color(1, 1, 1))
	label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.6))
	label.add_theme_constant_override("shadow_offset_x", 1)
	label.add_theme_constant_override("shadow_offset_y", 1)
	label.name = "Hint"
	layer.add_child(label)
	# on-screen buttons so the views and zoom also work on a tablet
	var row := HBoxContainer.new()
	row.position = Vector2(14, 64)
	layer.add_child(row)
	for i in VIEWS.size():
		var b := Button.new()
		b.text = " %d " % (i + 1)
		b.tooltip_text = VIEWS[i].name
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(func(): cam.set_view(VIEWS[i]))
		row.add_child(b)
	for z in [["  +  ", 0.8], ["  −  ", 1.25]]:
		var b2 := Button.new()
		b2.text = z[0]
		b2.focus_mode = Control.FOCUS_NONE
		b2.pressed.connect(func():
			cam.dist *= z[1]
			cam._apply())
		row.add_child(b2)
	layer.name = "UI"


## Screenshot mode for checking the look: `godot --path godot -- --shots=/some/folder`
func _shots(dir: String) -> void:
	get_node("UI").visible = false
	DirAccess.make_dir_recursive_absolute(dir)
	for i in 6:
		await get_tree().process_frame
	for v in VIEWS:
		cam.set_view(v)
		for i in 4:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(dir.path_join(v.name + ".png"))
	get_tree().quit()
