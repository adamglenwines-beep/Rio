extends SceneTree
## T3-net: the tartana works its net on a plain sea, without the game (seconds instead of minutes).
##   godot --path godot --rendering-method forward_plus ... --resolution 640x360 -s res://tests/qa/tar_net_bench.gd -- --out=DIR [--fps=1] [--from=-1.5] [--to=59] [--view=close,above,40m,150m,men]
## Every picture is DIR/<view>-<number>.jpg, all views in turn.

static func arg(n: String, other := "") -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--" + n + "="):
			return a.trim_prefix("--" + n + "=")
	return other


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	var out := arg("out", "/tmp/tarnet")
	DirAccess.make_dir_recursive_absolute(out)
	var fps := float(arg("fps", "4"))
	var w := Node3D.new()
	root.add_child(w)
	root.msaa_3d = Viewport.MSAA_4X
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 35, 0)
	sun.light_energy = 1.7
	sun.light_color = Color(1.0, 0.95, 0.86)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 120.0
	w.add_child(sun)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.62, 0.74, 0.86)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.62, 0.72, 0.85)
	env.environment.ambient_light_energy = 0.55
	env.environment.tonemap_mode = Environment.TONE_MAPPER_ACES
	w.add_child(env)
	var sea := MeshInstance3D.new()
	sea.mesh = PlaneMesh.new()
	(sea.mesh as PlaneMesh).size = Vector2(1400, 1400)
	var sm := StandardMaterial3D.new()
	sm.albedo_color = Color(0.05, 0.25, 0.42)
	sm.roughness = 0.4
	sea.material_override = sm
	w.add_child(sea)
	var cam := Camera3D.new()
	cam.fov = 40.0
	cam.far = 1500.0
	w.add_child(cam)
	cam.make_current()
	Coin.ready()
	Trades.ready()
	SailingBoat.all = true
	var b := PropKit.add(w, "tartana", Vector3.ZERO, 0.0, "Afloat")
	var hull: MeshInstance3D = b.get_node("Boat/Hull")
	var rig: MeshInstance3D = b.get_node("Boat/Rig")
	hull.set_instance_shader_parameter(&"moves", Vector4(0, 0, 1, 1))
	rig.set_instance_shader_parameter(&"sail", Vector4(1, -1, 0.8, 0.1))
	rig.set_instance_shader_parameter(&"trim", Vector4(1, 0.7, 1, 0))
	Rowing.ready()
	var S := TarShow.new(b, [GozzoNew.clothes(5), GozzoNew.clothes(8)])
	var t := float(arg("from", "-1.5"))
	var n := 0
	while t <= float(arg("to", "58.9")):
		S.show(t)
		for v in arg("view", "close").split(","):
			var e: Array = {"close": [Vector3(1.8, 0.6, -1.0), 60.0, -20.0, 17.0], "men": [Vector3(1.0, 1.0, -1.5), 35.0, -22.0, 6.5], "above": [Vector3(3, 0, 0), 90.0, -55.0, 26.0],
				"40m": [Vector3(2, 0, 0), 70.0, -30.0, 40.0], "150m": [Vector3(2, 0, 0), 60.0, -42.0, 130.0], "ways": [Vector3(0.2, 1.1, -2.2), 48.0, -32.0, 8.0], "deck": [Vector3(0.8, 0.9, -1.5), 215.0, -30.0, 6.0]}[v]
			var q := Basis(Vector3.UP, deg_to_rad(e[1])) * Basis(Vector3.RIGHT, deg_to_rad(e[2]))
			cam.global_transform = Transform3D(q, e[0] + q.z * e[3])
			for i in 2:
				await process_frame
			RenderingServer.force_draw()
			root.get_texture().get_image().save_jpg("%s/%s-%03d.jpg" % [out, v, n], 0.9)
		n += 1
		t += 1.0 / fps
	quit()
