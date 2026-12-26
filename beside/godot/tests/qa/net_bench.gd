extends SceneTree
## H2: the net throwing on the game's own sea (its shader, waves, rings and numbers), without the town: a tenth of the memory (~1.5 GB) and a few minutes
## instead of a quarter of an hour. The light is only like the game's: the town itself is in tests/qa/net.gd. (The sea is set up as tests/qa/wakes_bench.gd does.)
##   godot --path godot --rendering-method forward_plus --rendering-driver vulkan --resolution 960x540 --fixed-fps <fps times views> -s res://tests/qa/net_bench.gd
##     -- --out=DIR --view=close,side --fps=24 --from=-3 --to=39 [--light=dusk|night] [--place=5]. Started again with the same --out it goes on where it was.
## Seconds of the movement; before 0 the oars are laid in, after the end they are put out. Views: tests/qa/net.gd VIEWS.

var cam := Camera3D.new()
var sea: Sea


func _initialize() -> void:
	StoneRun.set_on("net", true)                                # (whatever the switch says)
	_go.call_deferred()


func _arg(k: String, other := "") -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--" + k + "="):
			return a.trim_prefix("--" + k + "=")
	return other


func _go() -> void:
	var w := Node3D.new()
	root.add_child(w)
	root.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR        # as the game draws (data/quality.json, smooth)
	root.scaling_3d_scale = 0.77
	root.msaa_3d = Viewport.MSAA_2X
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
	mat.shader = load("res://shaders/water.gdshader")
	mat.set_shader_parameter("noise_tex", load("res://textures/noise.png"))
	mat.set_shader_parameter("shore_z", 100000.0)
	mm.valley_water = mat
	mm._water_numbers(mat)
	sea = Sea.new()
	sea.setup(mat, 0.0)
	w.add_child(sea)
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
	var views: Dictionary = load("res://tests/qa/net.gd").VIEWS
	NetShow.ready()
	var boat: Node3D = GozzoNew.make("", {})
	w.add_child(boat)
	var here := Transform3D(Basis(Vector3.UP, deg_to_rad(float(_arg("yaw", "25")))), Vector3(-60, 0, -150))
	boat.transform = here
	sea.add_float(boat, 3.0, 1.05)
	sea.set_float_base(boat, here)
	var g := GozzoNew.board(boat, int(_arg("place", "5")))
	g.rowing.aboard = true
	sea.after = func() -> void:
		g.dip(sea, cam.global_position)
		NetShow.feed(sea, cam.global_position)
	var out := _arg("out", "/tmp")
	var names := _arg("view", "close").split(",")
	for v in names:
		DirAccess.make_dir_recursive_absolute(out + "/" + v)
	var fps := float(_arg("fps", "24"))
	var end := float(NetShow.parts.times.end)
	var oars := float(NetThrow.cfg.trip.oars_seconds)
	var th: NetThrow = g.net.throw
	Sea._clock = 200.0
	g.rowing.out = 1.0
	g._show()
	for i in 6:
		await process_frame
	var t := float(_arg("from", "0"))
	var k := 0
	var t0 := Time.get_ticks_msec()
	while t <= float(_arg("to", "39")):
		var was := th.t
		th.thrown = int(_arg("thrown", "0")) + (1 if t >= float(th.times.lay) else 0)
		th.t = t if t >= 0.0 and t < end else -1.0
		g.rowing.out = clampf(-t / oars if t < 0.0 else (t - end) / oars, 0.0, 1.0)
		NetShow._clock += 1.0 / fps
		if was >= 0.0 and th.t > was and th.t - was < 0.5:
			g.net._splash(was, th.t)
		g._show()
		g.net._draw()
		for v in names:
			if FileAccess.file_exists("%s/%s/%05d.jpg" % [out, v, k]):     # a film that was stopped goes on where it was
				continue
			Sea._clock = 200.0 + t
			var q: Array = views[v]
			var far := smoothstep(9.8, 11.5, t) * (1.0 - smoothstep(16.0, 19.0, t)) if q.size() > 4 else 0.0
			var at := here * Vector3(lerpf(q[3], q[5], far) if q.size() > 4 else q[3], 0.8, 0.2)
			at.y += 0.75 * boat.position.y                                 # (like somebody in a boat of his own: it rides most of the swell, so the man stays in the picture)
			cam.position = at + Vector3(0, 0, lerpf(q[2], q[4], far) if q.size() > 4 else q[2]).rotated(Vector3.RIGHT, deg_to_rad(q[1])).rotated(Vector3.UP, deg_to_rad(q[0]) + here.basis.get_euler().y)
			cam.look_at(at)
			await RenderingServer.frame_post_draw
			if k == 0:
				await RenderingServer.frame_post_draw
			if DisplayServer.get_name() != "headless":
				root.get_texture().get_image().save_jpg("%s/%s/%05d.jpg" % [out, v, k], 0.93)
			await process_frame
		k += 1
		if k % 48 == 0:
			print("QA net bench: %.1f s of it after %.0f s" % [t, (Time.get_ticks_msec() - t0) / 1000.0])
		t += 1.0 / fps
	print("QA net bench: done, %d moments, %.0f s" % [k, (Time.get_ticks_msec() - t0) / 1000.0])
	mm.free()
	quit()
