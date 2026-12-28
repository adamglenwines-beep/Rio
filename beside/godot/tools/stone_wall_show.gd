extends SceneTree
## Piazza look run: a quick look at scripts/stone_wall.gd without the game: one wall with a corner, in
## each style, lit by a low sun. Under xvfb:
##   godot --path godot --rendering-driver opengl3 --rendering-method gl_compatibility -s tools/stone_wall_show.gd -- <out.png>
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
	sun.shadow_enabled = true
	root3.add_child(sun)
	var ground := MeshInstance3D.new()
	var pl := PlaneMesh.new()
	pl.size = Vector2(60, 60)
	ground.mesh = pl
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.55, 0.5, 0.4)
	ground.material_override = gm
	root3.add_child(ground)
	var styles: Array = StoneWall.cfg.wall.styles.keys() if not StoneWall.cfg.is_empty() else []
	StoneWall.ready()
	styles = StoneWall.cfg.wall.styles.keys()
	var x0 := -9.0
	for st in styles:
		StoneWall.style = st
		var sw := StoneWall.new(12345)
		var line := PackedVector2Array([Vector2(x0, 2.5), Vector2(x0, 0), Vector2(x0 + 6.0, 0), Vector2(x0 + 8.5, 1.2)])
		var bot := PackedFloat32Array([0.0, 0.0, 0.0, 0.0])
		var top := PackedFloat32Array([2.0, 2.0, 2.0, 2.0])
		sw.wall(line, bot, top, -1.0, StoneWall.tint(Color(0.36, 0.33, 0.32)), true)
		sw.commit(root3)
		var back := MeshInstance3D.new()                     # the plain backing, as the game draws behind the stones
		var bm := BoxMesh.new()
		bm.size = Vector3(6.0, 2.0, 0.1)
		back.mesh = bm
		back.position = Vector3(x0 + 3.0, 1.0, 0.06)
		var bmat := StandardMaterial3D.new()
		bmat.albedo_color = StoneWall.backing()
		back.material_override = bmat
		root3.add_child(back)
		print("%s: %d stones, roughness %.2f, at x %.1f" % [st, sw.count, StoneWall.roughness(), x0])
		x0 += 9.5
	var cam := Camera3D.new()
	cam.fov = 40.0
	root3.add_child(cam)
	cam.look_at_from_position(Vector3(0.0, 4.0, -15.0), Vector3(0.0, 1.0, 0.0))
	cam.current = true
	for i in 8:
		await process_frame
	var out := "/tmp/stone_wall_show.png"
	for a in OS.get_cmdline_user_args():
		if a.ends_with(".png"):
			out = a
	get_root().get_texture().get_image().save_png(out)
	quit()
