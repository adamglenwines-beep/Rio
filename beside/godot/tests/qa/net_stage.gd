extends SceneTree
## H2: the net throwing on an empty stage: the boat, the crew, the net and a flat sea, without the town. Small and quick (OpenGL), to look at the
## movement and at the net's own look while working on them; the sea, its rings and the town's light are only in tests/qa/net.gd.
##   xvfb-run -a -s "-screen 0 960x540x24" godot --path godot --rendering-driver opengl3 --rendering-method gl_compatibility --resolution 960x540
##     -s res://tests/qa/net_stage.gd -- --out=/tmp/x --view=close,side --from=0 --to=35 --step=0.0833

func _arg(k: String, d: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--" + k + "="):
			return a.trim_prefix("--" + k + "=")
	return d


func _initialize() -> void:
	StoneRun.set_on("net", true)                                # (whatever the switch says)
	_go.call_deferred()


func _go() -> void:
	var views: Dictionary = load("res://tests/qa/net.gd").VIEWS
	NetShow.ready()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.62, 0.74, 0.84)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.62, 0.72, 0.85)
	env.ambient_light_energy = 0.75
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	var we := WorldEnvironment.new()
	we.environment = env
	root.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, 150, 0)
	sun.light_energy = 1.5
	sun.light_color = Color(1.0, 0.95, 0.86)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 40.0
	root.add_child(sun)
	var sea := MeshInstance3D.new()
	var disc := PlaneMesh.new()
	disc.size = Vector2(400, 400)
	sea.mesh = disc
	var mat := ShaderMaterial.new()                            # a hole where the boat lies
	mat.shader = Shader.new()
	mat.shader.code = "shader_type spatial;\nvarying vec3 w;\nvoid vertex(){w=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;}\nvoid fragment(){float a=abs(w.z)/3.05;if(a<1.0&&abs(w.x)<1.05*sqrt(1.0-pow(a,2.4)))discard;ALBEDO=vec3(0.05,0.17,0.24);ROUGHNESS=0.35;}"
	sea.material_override = mat
	root.add_child(sea)
	var boat: Node3D = GozzoNew.make("", {})
	root.add_child(boat)
	boat.position.y = float(_arg("lift", "0"))
	var g := GozzoNew.board(boat, int(_arg("place", "5")))
	g.rowing.aboard = true
	g.rowing.out = 0.0
	var cam := Camera3D.new()
	cam.fov = 45.0
	root.add_child(cam)
	cam.current = true
	if _arg("cam", "") != "":                                 # --cam=yaw,pitch,distance,x: an eye of one's own (after net.gd's own views)
		var c := _arg("cam", "").split(",")
		views = {"cam": [float(c[0]), float(c[1]), float(c[2]), float(c[3])]}
	var out := _arg("out", "/tmp/net_stage")
	var names := _arg("view", "close" if _arg("cam", "") == "" else "cam").split(",")
	for n in names:
		DirAccess.make_dir_recursive_absolute(out + "/" + n)
	var t := float(_arg("from", "0"))
	var k := 0
	while t <= float(_arg("to", "35")):
		var end := float(NetShow.parts.times.end)                # before 0 and after the end: the oars on their way in and out
		var oars := float(NetThrow.cfg.trip.oars_seconds)
		g.net.throw.t = t if t >= 0.0 and t < end else -1.0
		g.rowing.out = clampf(-t / oars if t < 0.0 else (t - end) / oars, 0.0, 1.0)
		g.net.throw.thrown = 1 if t >= float(NetShow.parts.times.lay) else 0
		g._show()
		g.net._draw()
		for n in names:
			var v: Array = views[n]
			var far := smoothstep(9.8, 11.5, t) * (1.0 - smoothstep(16.0, 19.0, t)) if v.size() > 4 else 0.0
			var at := Vector3(lerpf(v[3], v[5], far) if v.size() > 4 else v[3], 0.8, 0.2)
			cam.position = at + Vector3(0, 0, lerpf(v[2], v[4], far) if v.size() > 4 else v[2]).rotated(Vector3.RIGHT, deg_to_rad(v[1])).rotated(Vector3.UP, deg_to_rad(v[0]))
			cam.look_at(at)
			await process_frame
			await RenderingServer.frame_post_draw
			if k == 0:
				await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_jpg("%s/%s/%05d.jpg" % [out, n, k], 0.93)
		k += 1
		t += float(_arg("step", "0.08333"))
	print("stage: %d moments" % k)
	quit()
