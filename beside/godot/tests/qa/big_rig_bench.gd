extends SceneTree
## T1: the yard, sails and ropes of the new tartana and leudo by themselves on a plain sea, without the game: seconds instead of minutes.
##   godot --path godot --rendering-method forward_plus ... --resolution 1400x900 -s res://tests/qa/big_rig_bench.gd -- --out=DIR
##       --shot=name,boat,open,side,full,flutter,yard,sheet,jib,clock,yaw,pitch,dist[,height looked at]   (as many as wanted)
## yaw 0 = seen from the bow, 90 = from port. With no hull yet, the old model's hull stands in for it.

func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	var out := "/tmp"
	var shots := []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
		if a.begins_with("--shot="):
			shots.append(a.trim_prefix("--shot=").split(","))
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
	(sea.mesh as PlaneMesh).size = Vector2(900, 900)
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
	BigBoats.numbers()
	var boats := {}
	for s in shots:
		var id := str(s[1])
		if not boats.has(id):
			var t0 := Time.get_ticks_usec()
			var b := Node3D.new()
			if FileAccess.file_exists("res://kit/props/bigboats/%s.res" % id):
				b = BigBoats.make(id, "Afloat", {})
			else:
				var m := BigRig.make(BigBoats.cfg[id])
				var mi := MeshInstance3D.new()
				mi.name = "Rig"
				mi.mesh = m
				m.surface_set_material(0, BigRig.paint(BigBoats.cfg[id], BigBoats.cfg.look))
				var body := Node3D.new()
				body.name = "Boat"
				b.add_child(body)
				body.add_child(mi)
				b.set_meta("big_boat", id)
				var was: Node3D = (load("res://kit/props/boats/%s.glb" % id) as PackedScene).instantiate()
				var h := was.get_node("Afloat/Afloat_boat")
				h.owner = null
				h.reparent(b, false)
				(h as Node3D).scale = Vector3.ONE * BoatSizes.scale(id)
				var mast := MeshInstance3D.new()
				var cy := CylinderMesh.new()
				var f := BigRig.v3(BigBoats.cfg[id].rig.mast_foot)
				var t := BigRig.v3(BigBoats.cfg[id].rig.mast_head)
				cy.height = f.distance_to(t)
				cy.bottom_radius = BigBoats.cfg[id].rig.mast_thick[0]
				cy.top_radius = BigBoats.cfg[id].rig.mast_thick[1]
				mast.mesh = cy
				mast.position = (f + t) / 2.0
				mast.rotation.x = atan2(t.z - f.z, t.y - f.y)
				b.add_child(mast)
			w.add_child(b)
			boats[id] = b
			var r: ArrayMesh = BigBoats.rig_of(b).mesh
			print("%s: rig %s triangles, %s, %d corners, made in %.1f ms" % [id, r.get_meta("lighter"), r.get_meta("count"), r.surface_get_array_len(0), (Time.get_ticks_usec() - t0) / 1000.0])
		for k in boats:
			boats[k].visible = k == id
		var f := PackedFloat32Array()
		for x in s.slice(2):
			f.append(float(x))
		BigBoats.set_sail(boats[id], {"open": f[0], "side": f[1], "full": f[2], "flutter": f[3], "yard": f[4], "sheet": f[5], "jib": f[6]})
		(BigBoats.rig_of(boats[id]).mesh.surface_get_material(0) as ShaderMaterial).set_shader_parameter("clock", f[7])
		var look := Vector3(0, f[11] if f.size() > 11 else 5.0, 0)
		var dir := Vector3(sin(deg_to_rad(f[8])) * cos(deg_to_rad(f[9])), sin(deg_to_rad(f[9])), cos(deg_to_rad(f[8])) * cos(deg_to_rad(f[9])))
		cam.look_at_from_position(look + dir * f[10], look)
		for i in 3:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg("%s/%s.jpg" % [out, s[0]], 0.92)
	quit()
