extends SceneTree
## Pictures of the game's own models on nothing, for goods that have no icon yet (tools/cards/more/*.png; make_art.py cuts them close). Run from the root:
##   xvfb-run -a godot --path godot --rendering-driver opengl3 --rendering-method gl_compatibility -s ../tools/cards/model_pics.gd

const WHAT := {"grain": "res://kit/props/resources/sack.glb", "flour": "res://kit/props/resources/sack_pile.glb", "salt": "res://kit/props/goods/salt_tub.glb"}


func _initialize() -> void:
	var v := SubViewport.new()
	v.size = Vector2i(512, 512)
	v.transparent_bg = true
	v.own_world_3d = true
	v.msaa_3d = Viewport.MSAA_8X
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(v)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0, 0, 0, 0)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.85, 0.88, 1.0)
	env.environment.ambient_light_energy = 0.55
	v.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -38, 0)
	sun.light_color = Color(1.0, 0.95, 0.86)
	sun.light_energy = 1.25
	v.add_child(sun)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	v.add_child(cam)
	for n in WHAT:
		var t := (load(WHAT[n]) as PackedScene).instantiate() as Node3D
		v.add_child(t)
		await process_frame
		var b := AABB()
		var first := true
		for m: MeshInstance3D in t.find_children("*", "MeshInstance3D", true, false):
			if not m.visible:
				continue
			var a: AABB = m.global_transform * m.get_aabb()
			b = a if first else b.merge(a)
			first = false
		var mid := b.get_center()
		cam.size = b.size.length() * 1.05
		cam.position = mid + Vector3(-0.55, 0.62, 1.0).normalized() * 20.0
		cam.look_at(mid)
		for i in 6:
			await process_frame
		v.get_texture().get_image().save_png("../tools/cards/more/%s.png" % n)
		print(n, " ", b.size)
		t.queue_free()
		await process_frame
	quit()
