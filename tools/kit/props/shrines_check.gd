extends SceneTree
## Look check for the shrines pack: the roadside shrine (pillar + gable shrine, placed by Kit.add as plot_field.gd does)
## and the four wall shrines on a plastered wall, in sun. Writes PNGs to the folder given after --out=.
func _init():
	var out := "/tmp/shrtest"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	var root := Node3D.new()
	get_root().add_child(root)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.62, 0.74, 0.88)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.55, 0.6, 0.7)
	env.ambient_light_energy = 0.7
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.environment = env
	root.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, -40, 0)
	sun.light_color = Color(1.0, 0.92, 0.8)
	sun.light_energy = 1.6
	sun.shadow_enabled = true
	root.add_child(sun)
	var g := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(30, 30)
	g.mesh = pm
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.55, 0.5, 0.44)
	g.material_override = gm
	root.add_child(g)
	# the roadside shrine, as households.json lists its props
	var svc := Node3D.new()
	root.add_child(svc)
	Kit.add(svc, "shrine", "ShrinePillar", Transform3D(Basis(), Vector3.ZERO), {})
	Kit.add(svc, "shrine", "Shrine", Transform3D(Basis(), Vector3(0, 0.55, 0.262)), {})
	# a house wall with the four wall shrines at the height Facade uses
	var wall := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(5, 3.3, 0.4)
	wall.mesh = bm
	var wmat := StandardMaterial3D.new()
	wmat.albedo_color = Color(0.86, 0.66, 0.44)
	wall.material_override = wmat
	wall.position = Vector3(4.5, 1.65, -0.2)
	root.add_child(wall)
	Kit.ready()
	var kinds: Array = Kit.pieces["shrine"].wall_kinds
	for i in kinds.size():
		Kit.add(root, "shrine", kinds[i], Transform3D(Basis(), Vector3(2.85 + i * 1.1, 1.6, 0.0)), {})
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.fov = 40
	var views := {"roadside": [Vector3(1.6, 1.6, 2.6), Vector3(0, 0.9, 0)],
				  "roadside-far": [Vector3(6, 7, 12), Vector3(0, 0.8, 0)],
				  "wall": [Vector3(4.5, 2.1, 4.2), Vector3(4.5, 1.9, 0)]}
	for k in views:
		cam.look_at_from_position(views[k][0], views[k][1])
		for _f in 8:
			await process_frame
		get_root().get_texture().get_image().save_png("%s/%s.png" % [out, k])
	quit()
