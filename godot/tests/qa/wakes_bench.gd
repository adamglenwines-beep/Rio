extends SceneTree
## T2: the wake by itself: the game's own sea (its shader, waves and numbers) with a sandy shore and a pier, a tartana and a leudo that sail a course,
## without the town: a tenth of the memory and a minute instead of a quarter of an hour. The light is only like the game's: judge the look in the
## end with tests/qa/wakes.gd.
##   godot --path godot --rendering-method forward_plus ... --fixed-fps 12 -s res://tests/qa/wakes_bench.gd -- --out=DIR --view=NAME,boat,from,to,every,yaw,pitch,dist
## NAME is the course too, up to a "-": sea (straight, then a bend), stop (slows down and lies still from 8 s on), shore (along the beach, past the
## pier). from, to: seconds; every: a picture each so many frames. yaw: 0 = from ahead of the boat, 90 from port, 180 from astern; with an "a"
## before it, a fixed bearing. As many --view as wanted. --light=dusk or night. --v=tartana,leudo in metres a second.

const START := {"tartana": Vector2(-60, -150), "leudo": Vector2(60, -150), "gozzo": Vector2(0, -150)}
var speeds := {"tartana": 1.55, "leudo": 2.1, "gozzo": 1.4}
var cam := Camera3D.new()
var sea: Sea


func _initialize() -> void:
	_go.call_deferred()


func _arg(k: String, other := "") -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--" + k + "="):
			return a.trim_prefix("--" + k + "=")
	return other


func _go() -> void:
	var w := Node3D.new()
	root.add_child(w)
	root.msaa_3d = Viewport.MSAA_4X
	var light := _arg("light", "noon")
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = {"noon": Vector3(-55, 215, 0), "dusk": Vector3(-7, 75, 0), "night": Vector3(-40, 20, 0)}[light]
	sun.light_energy = {"noon": 1.7, "dusk": 0.9, "night": 0.12}[light]
	sun.light_color = {"noon": Color(1.0, 0.95, 0.86), "dusk": Color(1.0, 0.62, 0.36), "night": Color(0.6, 0.7, 1.0)}[light]
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 200.0
	w.add_child(sun)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = {"noon": Color(0.62, 0.74, 0.86), "dusk": Color(0.55, 0.45, 0.5), "night": Color(0.03, 0.04, 0.09)}[light]
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = {"noon": Color(0.66, 0.70, 0.82), "dusk": Color(0.45, 0.42, 0.58), "night": Color(0.20, 0.26, 0.48)}[light]
	e.ambient_light_energy = {"noon": 0.62, "dusk": 0.45, "night": 0.2}[light]
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.tonemap_white = 5.0
	e.adjustment_enabled = true
	e.adjustment_saturation = 1.22
	env.environment = e
	w.add_child(env)
	cam.fov = 45.0
	cam.far = 2000.0
	w.add_child(cam)
	cam.make_current()
	# the sea as main.gd makes it, with a shore drawn by hand: a beach from z = 0 on, the floor falling away from it, and a pier
	var mm = load("res://scripts/main.gd").new()
	var mat := ShaderMaterial.new()
	mat.shader = SeaMend.shader()
	mat.set_shader_parameter("noise_tex", load("res://textures/noise.png"))
	mat.set_shader_parameter("shore_z", 100000.0)
	mm.valley_water = mat
	mm._water_numbers(mat)
	sea = Sea.new()
	sea.setup(mat, 0.0)
	w.add_child(sea)
	w.add_child(Wakes.new(sea))
	var n := 512
	var shore := Image.create_empty(n, n, false, Image.FORMAT_RF)
	var deep := Image.create_empty(n, n, false, Image.FORMAT_RF)
	for y in n:
		for x in n:
			var p := Vector2(x - 256, y - 400)                 # 1 m a dot, z from -400 to 112
			var off := maxf(-p.y + 4.0 * sin(p.x * 0.05), 0.0)
			var pier := Vector2(maxf(absf(p.x) - 1.5, 0.0), maxf(maxf(-24.0 - p.y, p.y - 10.0), 0.0)).length()
			shore.set_pixel(x, y, Color(minf(off, pier), 0, 0))
			deep.set_pixel(x, y, Color(1.0 if off <= 0.0 else -(minf(off * 0.16, 4.0) + clampf((off - 25.0) * 0.8, 0.0, 26.0)), 0, 0))
	var rect := Vector4(-256, -400, 1.0 / n, 1.0 / n)
	mat.set_shader_parameter("shore_tex", ImageTexture.create_from_image(shore))
	mat.set_shader_parameter("depth_tex", ImageTexture.create_from_image(deep))
	mat.set_shader_parameter("soft_depth_tex", SeaWash.soft_depth(deep, float(mm.wcfg.get("sea3", {}).get("_spread", 14.0))))
	mat.set_shader_parameter("shore_rect", rect)
	mat.set_shader_parameter("sun_dir", sun.global_transform.basis.z.normalized())
	mat.set_shader_parameter("sea3_sun", Vector3(0.4, 0.38, 0.34) if light == "noon" else (Vector3(0.8, 0.4, 0.2) if light == "dusk" else Vector3.ZERO))
	Palette.ready()
	mat.set_shader_parameter("shallow", Palette.col(Palette.cur().sea[0]))
	mat.set_shader_parameter("deep", Palette.col(Palette.cur().sea[1]))
	mm.depth_ready = true
	mm.lighting_full = true
	mm._shore_switch()
	mat.set_shader_parameter("sea1_on", 0.0)
	mat.set_shader_parameter("sea2_on", 0.0)
	sea.set_shore(shore, rect)
	var sand := MeshInstance3D.new()
	sand.mesh = PlaneMesh.new()
	(sand.mesh as PlaneMesh).size = Vector2(900, 200)
	sand.position = Vector3(0, -0.2, 100)
	sand.rotation_degrees.x = -4.0
	sand.position.y = 100.0 * tan(deg_to_rad(4.0)) - 0.3
	var sm := StandardMaterial3D.new()
	sm.albedo_color = Color(0.7, 0.62, 0.48)
	sand.material_override = sm
	w.add_child(sand)
	var pier := MeshInstance3D.new()
	pier.mesh = BoxMesh.new()
	(pier.mesh as BoxMesh).size = Vector3(3.0, 3.0, 34.0)
	pier.position = Vector3(0, -0.4, -7)
	pier.material_override = sm
	w.add_child(pier)
	if _arg("v") != "":
		var q := _arg("v").split(",")
		speeds = {"tartana": float(q[0]), "leudo": float(q[-1]), "gozzo": float(q[-1])}
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--view="):
			await _view(w, a.trim_prefix("--view=").split(","))
	mm.free()
	print("QA wakes bench: done")
	quit()


## At `t` seconds: [where, which way].
func _course(name: String, id: String, t: float) -> Array:
	var v: float = speeds[id]
	var d := v * t
	if name == "shore":
		return [Vector2(4.0 + d, -13.0), Vector2(1, 0)]
	if name == "stop":
		var u := clampf((t - 4.0) / 4.0, 0.0, 1.0)
		return [(START[id] as Vector2) + Vector2(0, -1) * v * (minf(t, 4.0) + 4.0 * (u - u * u * 0.5)), Vector2(0, -1)]
	var lead := v * 9.0
	var r := 16.0 if id == "tartana" else 24.0
	var s: Vector2 = START[id]
	if d < lead:
		return [s + Vector2(0, -d), Vector2(0, -1)]
	var a := (d - lead) / r
	return [s + Vector2(r - r * cos(a), -lead - r * sin(a)), Vector2(sin(a), -cos(a))]


func _view(w: Node3D, s: PackedStringArray) -> void:
	var id := s[1]
	var course := s[0].get_slice("-", 0)
	var fps := float(_arg("fps", "12"))
	var b: Node3D = BigBoats.make(id, "Sailing", {}) if id != "gozzo" else GozzoNew.make("Afloat", {})      # (V14: the small boats have one too)
	w.add_child(b)
	var half: Vector2 = b.get_meta("hull_half", Vector2(4, 1.4))
	var c := _course(course, id, -9.0)
	b.position = Vector3(c[0].x, 0, c[0].y)
	sea.add_float(b, half.x, half.y)
	var t0 := Time.get_ticks_msec()
	var long := {"tartana": 13.0, "leudo": 19.0, "gozzo": 5.0}[id] as float
	var k := 0
	var i := 0
	var from := int(float(s[2]) * fps)
	while i <= int(float(s[3]) * fps):
		var t := i / fps
		c = _course(course, id, t)
		var yaw := atan2(c[1].x, c[1].y)
		sea.set_float_base(b, Transform3D(Basis(Vector3.UP, yaw), Vector3(c[0].x, 0.0, c[0].y)))
		var at := Vector3(c[0].x, 1.0, c[0].y) - Vector3(c[1].x, 0, c[1].y) * long * 0.5
		var turn := deg_to_rad(float(s[5].trim_prefix("a"))) + (0.0 if s[5].begins_with("a") else yaw)
		var pitch := deg_to_rad(float(s[6]))
		var dist := float(s[7])
		cam.position = at + Vector3(sin(turn) * cos(pitch), sin(pitch), cos(turn) * cos(pitch)) * dist
		cam.look_at(at)
		var keep := i >= from and (i - from) % int(s[4]) == 0
		root.disable_3d = not keep
		await process_frame
		if keep and DisplayServer.get_name() != "headless":
			await RenderingServer.frame_post_draw
			DirAccess.make_dir_recursive_absolute(_arg("out", "/tmp"))
			root.get_texture().get_image().save_jpg("%s/%s-%s-%03d.jpg" % [_arg("out", "/tmp"), id, s[0], k], 0.92)
			k += 1
		i += 1
	print("QA wakes bench: %s %s, %.0f s, %d pictures" % [id, s[0], (Time.get_ticks_msec() - t0) / 1000.0, k])
	sea.floats.clear()
	b.queue_free()
	await process_frame
