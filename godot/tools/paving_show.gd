extends SceneTree
## Piazza look run, PL3: a quick look at the piazza floors without the game. Five strips, town levels 1 to 5
## from left to right; the near half is slabs and the far half cobbles (or one floor with --floor=<name>).
## Under xvfb:
##   godot --path godot --rendering-driver opengl3 --rendering-method gl_compatibility -s tools/paving_show.gd -- <out.png> [--high] [--floor=cobbles]
func _initialize() -> void:
	var root3 := Node3D.new()
	get_root().add_child(root3)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.62, 0.72, 0.82)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.75, 0.8, 0.9)
	env.environment.ambient_light_energy = 0.55
	env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	root3.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38, -50, 0)
	sun.light_energy = 1.3
	root3.add_child(sun)
	StoneWall.ready()
	var args := OS.get_cmdline_user_args()
	var only := ""
	for a in args:
		if a.begins_with("--floor="):
			only = a.trim_prefix("--floor=")
	for lvl in range(1, 6):
		for half in 2:
			var mi := MeshInstance3D.new()
			var pl := PlaneMesh.new()
			pl.size = Vector2(7.6, 20.0)
			mi.mesh = pl
			mi.position = Vector3((lvl - 3) * 8.0, 0.0, half * 20.0)
			mi.material_override = StoneWall.floor_material(lvl, only if only != "" else ("slabs" if half == 0 else "cobbles"))
			(mi.material_override as ShaderMaterial).set_shader_parameter("vertex_shade", 0.0)
			root3.add_child(mi)
	var cam := Camera3D.new()
	cam.fov = 40.0
	root3.add_child(cam)
	if args.has("--high"):
		cam.look_at_from_position(Vector3(0.0, 70.0, -50.0), Vector3(0.0, 0.0, 8.0))
	else:
		cam.look_at_from_position(Vector3(0.0, 9.0, -22.0), Vector3(0.0, 0.0, 2.0))
	cam.current = true
	for i in 8:
		await process_frame
	var out := "/tmp/paving_show.png"
	for a in args:
		if a.ends_with(".png"):
			out = a
	get_root().get_texture().get_image().save_png(out)
	quit()
