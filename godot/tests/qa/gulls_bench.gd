extends SceneTree
## GULL1: the model of the gull by itself, close by: gliding, five moments of a beat, landing, sitting; from the side, from above, from below. No town, half a minute.
##   xvfb-run -a godot --path godot --rendering-driver opengl3 --rendering-method gl_compatibility --resolution 1600x900 -s res://tests/qa/gulls_bench.gd -- --out=DIR

const GullMesh := preload("res://scripts/gull_mesh.gd")


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	var out := "."
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
	Gulls.ready()
	var w := Node3D.new()
	root.add_child(w)
	root.msaa_3d = Viewport.MSAA_4X
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 35, 0)
	sun.light_energy = 1.6
	w.add_child(sun)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.16, 0.38, 0.45)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.66, 0.7, 0.8)
	e.ambient_light_energy = 0.55
	env.environment = e
	w.add_child(env)
	var cam := Camera3D.new()
	cam.fov = 30
	w.add_child(cam)
	cam.make_current()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = GullMesh.make()
	mm.instance_count = 10
	print("Gull: triangles ", mm.mesh.get_faces().size() / 3)
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = GullsView.material()
	w.add_child(mi)
	# [beat, strong, fold, legs, head]
	var poses := [[0, 0, 0, 0, 0], [0.25, 1, 0, 0, 0], [0.5, 1, 0, 0, 0], [0.75, 1, 0, 0, 0], [0.0, 1, 0, 0, 0], [0.1, 1, 0, 1, 0], [0, 0, 0.5, 1, 0], [0, 0, 1, 1, 0], [0, 0, 1, 1, 1.0], [0, 0, 0, 0, 0]]
	var views := {"side": [Vector3(90, 0, 0), -12.0], "front": [Vector3(20, 0, 0), -10.0], "above": [Vector3(35, 0, 0), -65.0], "below": [Vector3(35, 0, 0), 35.0], "behind": [Vector3(150, 0, 0), -25.0]}
	for v in views:
		var yaw := deg_to_rad(float(views[v][0].x))
		var pitch := deg_to_rad(float(views[v][1]))
		cam.basis = Basis(Vector3.UP, 0.0) * Basis(Vector3.RIGHT, pitch)
		cam.position = cam.basis.z * 7.6
		for i in poses.size():
			var p: Array = poses[i]
			var at := cam.basis.x * ((i % 5) * 1.5 - 3.0) + cam.basis.y * (0.75 if i < 5 else -0.75)
			mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, -0.6 if i == 9 else 0.0), at))
			mm.set_instance_custom_data(i, Color(p[0], p[1], p[2], 1.0))
			mm.set_instance_color(i, Color(0.5 + p[4] / 3.6, p[3], 0.0, 0.5))
		for i in 4:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg("%s/bench_%s.jpg" % [out, v], 0.92)
	quit()
