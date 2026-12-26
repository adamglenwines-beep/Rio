extends SceneTree
## V1: pictures of the test villager (godot/kit/people/test/villager.glb): close up, from the game's usual height,
## beside a house door for size, and a row of stills of the walk. Not part of the game.
## Run: xvfb-run godot --path godot --script tools/villager_shots.gd -- <out folder>

var out := "/tmp/v1"
var cam: Camera3D
var root3: Node3D

func _init():
	var a := OS.get_cmdline_user_args()
	if a.size() > 0:
		out = a[0]
	DirAccess.make_dir_recursive_absolute(out)
	root3 = Node3D.new()
	get_root().add_child(root3)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.62, 0.74, 0.88)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.66, 0.64, 0.80)
	e.ambient_light_energy = 0.42
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.environment = e
	root3.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.light_energy = 1.25
	sun.shadow_enabled = true
	sun.light_color = Color(1.0, 0.94, 0.82)
	root3.add_child(sun)
	sun.look_at_from_position(Vector3(4, 6, 5), Vector3.ZERO)
	var g := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(40, 40)
	g.mesh = pm
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.42, 0.38, 0.32)
	g.material_override = gm
	root3.add_child(g)
	cam = Camera3D.new()
	root3.add_child(cam)
	_go()

func _villager(at: Vector3, yaw: float) -> Node3D:
	var v: Node3D = (load("res://kit/people/test/villager.glb") as PackedScene).instantiate()
	v.position = at
	v.rotation.y = yaw
	root3.add_child(v)
	for mi in v.find_children("*", "MeshInstance3D", true, false):
		for i in (mi as MeshInstance3D).mesh.get_surface_count():
			var m = (mi as MeshInstance3D).mesh.surface_get_material(i)
			if m is StandardMaterial3D:
				m.vertex_color_use_as_albedo = true       # (engine-facts: the importer leaves it off on the first surface)
				m.roughness = 0.9
	return v

func _anim(v: Node3D) -> AnimationPlayer:
	var ap := v.find_children("*", "AnimationPlayer", true, false)
	return ap[0] if not ap.is_empty() else null

func _shot(name: String) -> void:
	for i in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	get_root().get_viewport().get_texture().get_image().save_png(out.path_join(name + ".png"))

func _go() -> void:
	await process_frame
	var v := _villager(Vector3.ZERO, 0.5)
	var door: Node3D = (load("res://kit/base_door.glb") as PackedScene).instantiate()
	door.position = Vector3(1.6, 0, -0.4)
	root3.add_child(door)
	var ap := _anim(v)
	var names: Array = ap.get_animation_list() if ap else []
	print("V1: animations ", names)
	var walk: String = "Walk" if names.has("Walk") else (names[0] if not names.is_empty() else "")
	if ap and walk != "":
		ap.play(walk)
		ap.seek(0.0, true)
		ap.pause()
	cam.fov = 40
	cam.look_at_from_position(Vector3(2.4, 1.4, 3.4), Vector3(0.4, 0.95, 0))
	await _shot("v1_close")
	cam.look_at_from_position(Vector3(0.0, 1.3, 4.2), Vector3(0.6, 1.0, -0.2))
	await _shot("v1_door")
	cam.fov = 42
	cam.look_at_from_position(Vector3(18, 24, 26), Vector3(0.5, 0.8, 0))
	await _shot("v1_game_height")
	cam.fov = 35
	v.rotation.y = PI * 0.5
	cam.look_at_from_position(Vector3(0.0, 1.0, 3.6), Vector3(0, 0.9, 0))
	if ap and walk != "":
		var length: float = ap.get_animation(walk).length
		for k in 8:
			ap.seek(length * k / 8.0, true)
			await _shot("v1_walk_%d" % k)
	quit()
