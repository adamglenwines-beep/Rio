extends SceneTree
## Piazza look run, PL3: a quick look at the piazza floors without the game. Five strips, town levels 1 to 5
## from left to right; the near half is slabs and the far half cobbles (or one floor with --floor=<name>).
## Under xvfb:
##   godot --path godot --rendering-driver opengl3 --rendering-method gl_compatibility -s tools/paving_show.gd -- <out.png> [--high] [--floor=cobbles] [--edge]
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
	var edge := args.has("--edge")                           # PL4: each strip's near end is a piazza's edge: dirt, weeds, the ragged strip; a worn track runs up the middle
	for lvl in range(1, 6):
		for half in 2:
			if edge and half == 1:
				continue
			var mi := MeshInstance3D.new()
			var x0 := (lvl - 3) * 8.0 - 3.8
			var mat := StoneWall.floor_material(lvl, only if only != "" else ("slabs" if half == 0 else "cobbles"))
			mat.set_shader_parameter("vertex_shade", 0.0)
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			var W: Dictionary = StoneWall.cfg.wear
			var z0 := -10.0 + half * 20.0
			var rows := [[z0 + 20.0, Vector2.ZERO], [z0 + float(W.edge_m), Vector2.ZERO], [z0, Vector2(1, 0)], [z0 - float(W.skirt_m), Vector2(1, 1)]] if edge else [[z0 + 20.0, Vector2.ZERO], [z0, Vector2.ZERO]]
			for i in rows.size() - 1:
				var a: Array = rows[i]
				var b: Array = rows[i + 1]
				for v in [[x0, a], [x0 + 7.6, b], [x0 + 7.6, a], [x0, a], [x0, b], [x0 + 7.6, b]]:
					st.set_normal(Vector3.UP)
					st.set_uv(v[1][1])
					st.add_vertex(Vector3(v[0], 0.0, v[1][0]))
			mi.mesh = st.commit()
			if edge:
				mat.set_shader_parameter("wear", 1.0)
				mat.set_shader_parameter("track_n", 1)
				var tr := PackedVector4Array([Vector4(x0 + 3.8, 30.0, x0 + 3.8, -4.0)])
				tr.resize(6)
				mat.set_shader_parameter("tracks", tr)
			else:
				mat.set_shader_parameter("wear", 0.0)
			mi.material_override = mat
			root3.add_child(mi)
	var gr := MeshInstance3D.new()                           # the ground the ragged edge lies on
	var gp := PlaneMesh.new()
	gp.size = Vector2(80, 80)
	gr.mesh = gp
	gr.position.y = -0.03
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.45, 0.47, 0.3)
	gr.material_override = gm
	if edge:
		root3.add_child(gr)
	var cam := Camera3D.new()
	cam.fov = 40.0
	root3.add_child(cam)
	if edge:
		cam.look_at_from_position(Vector3(0.0, 7.0, -19.0), Vector3(0.0, 0.0, -6.0))
	elif args.has("--high"):
		cam.look_at_from_position(Vector3(0.0, 70.0, -50.0), Vector3(0.0, 0.0, 8.0))
	else:
		cam.look_at_from_position(Vector3(0.0, 9.0, -22.0), Vector3(0.0, 0.0, 2.0))
	cam.current = true
	for i in 8:
		await process_frame
	if args.has("--time"):                                   # how long a frame of nothing but floor takes (measure, change the shader, measure again)
		var t0 := Time.get_ticks_usec()
		for i in 24:
			await process_frame
		print("Paving show: %.1f ms a frame over 24 frames" % ((Time.get_ticks_usec() - t0) / 24000.0))
	var out := "/tmp/paving_show.png"
	for a in args:
		if a.ends_with(".png"):
			out = a
	get_root().get_texture().get_image().save_png(out)
	quit()
