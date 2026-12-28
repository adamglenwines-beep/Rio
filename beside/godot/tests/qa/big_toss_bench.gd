extends SceneTree
## 26 Dec 2026: a tartana or a leudo alongside a piece of quay on a plain sea, one of her crew tossing the bow rope over the bollard: seconds instead of minutes. Pictures into --out:
##   godot --path godot -s res://tests/qa/big_toss_bench.gd -- --out=DIR --boats=leudo,tartana --moments=2.9,4.5,.. [--side=1|-1] [--along=-1.5: metres the bollard is abaft the bow rope's place] [--views=near,wide]
## Needs the PC renderer (vulkan) for the look.
const VIEWS := {"near": [62.0, 20.0, 7.0], "back": [-60.0, 26.0, 7.5], "wide": [70.0, 24.0, 24.0], "top": [90.0, 70.0, 9.0]}


func _arg(k: String, or_: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--%s=" % k):
			return a.get_slice("=", 1)
	return or_


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	PropKit.ready()
	Coin.ready()
	Trades.ready()
	Hoist.ready()
	HarbourMaster.ready()
	Berthing.ready()
	Quay.ready()
	Boatyard.ready()
	HoistShow.all = true
	var w := Node3D.new()
	root.add_child(w)
	var sun := DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.94, 0.82)
	sun.light_energy = 1.5
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 60.0
	w.add_child(sun)
	sun.look_at_from_position(Vector3(45.0, 60.0, -30.0), Vector3.ZERO)
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.45, 0.65, 0.85)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.7, 0.8, 1.0)
	e.ambient_light_energy = 0.55
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	we.environment = e
	w.add_child(we)
	var sd := float(_arg("side", "1"))
	var cam := Camera3D.new()
	cam.fov = 45
	w.add_child(cam)
	cam.make_current()
	root.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR
	root.scaling_3d_scale = 0.77
	root.msaa_3d = Viewport.MSAA_2X
	var look := ShaderMaterial.new()
	var LC: Dictionary = HarbourMaster.cfg.line
	look.shader = load("res://shaders/rope.gdshader")
	look.set_shader_parameter("colour", Color(LC.colour[0], LC.colour[1], LC.colour[2]))
	look.set_shader_parameter("thick", float(LC.thick))
	look.set_shader_parameter("twist", load("res://kit/props/bigboats/sail_c.webp"))
	look.set_shader_parameter("gone", Vector2(float(LC.fades[0]), float(LC.fades[1])))
	for id in _arg("boats", "leudo,tartana").split(","):
		var size: Vector2 = Mooring.size_of(id)
		var edge := size.y * 0.5 + float(HarbourMaster.cfg.big.off)
		var boxes := []
		for q in [[Vector3(90, 0.1, 90), Vector3(0, -0.05, 0), Color(0.06, 0.24, 0.34)], [Vector3(20, 2.0, 60), Vector3(sd * (edge + 10.0), 0.2, 0), Color(0.62, 0.58, 0.5)]]:
			var b := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = q[0]
			b.mesh = bm
			b.position = q[1]
			var mat := StandardMaterial3D.new()
			mat.albedo_color = q[2]
			b.material_override = mat
			w.add_child(b)
			boxes.append(b)
		var at := Vector2(sd * (edge + 0.95), size.x * 0.46 - float(_arg("along", "0")))
		boxes.append(PropKit.add(w, "bollard_stone", Vector3(at.x, 1.2, at.y), 0.0, "Plain"))
		var boat := PropKit.add(w, id, Vector3.ZERO, 0.0, "Afloat")
		var h := HoistShow.of(boat, "bench")
		while not HoistShow._read():
			await process_frame
		var toss := BigToss.fit(boat, {"yaw": 0.0, "at": Vector2.ZERO}, at, 1.2, look)
		print("Big toss bench: %s, %.1f x %.1f m, bollard at %s: %s" % [id, size.x, size.y, at, "out of reach" if toss == null else "from %s" % str(toss.stand.transform * Vector3(0, float(TossShow.parts.floor), 2.2))])
		if toss == null:
			continue
		boat.set_meta(&"big_toss", toss)
		var line := Node3D.new()
		boat.add_child(line)
		toss.rest_on(line, Transform3D.IDENTITY)
		for x in _arg("moments", "2.8,3.1,3.8,4.5,4.9,5.3,5.8,6.6,7.6,8.3,9.6").split(","):
			var c := float(x)
			var left: float = float(BigToss.numbers().home[id]) - c
			line.visible = left <= 0.0
			toss.go(left, 1.0, Transform3D.IDENTITY, cam.global_position)
			SailingBoat.clock += 0.3
			h.berth(Transform3D.IDENTITY, maxf(0.0, -left), 63.0, 1.0, true, [], Vector3.ZERO, null, true, {})
			for v in _arg("views", "near").split(","):
				var V: Array = VIEWS[v]
				var to := Vector3(sd * (edge * 0.55), 1.4, BigToss.numbers()[id].stands[2] - (3.0 if v == "wide" else 0.0))
				var yaw := deg_to_rad(float(V[0]) * sd)
				var p := deg_to_rad(float(V[1]))
				cam.look_at_from_position(to + Vector3(sin(yaw) * cos(p), sin(p), cos(yaw) * cos(p)) * float(V[2]), to)
				if DisplayServer.get_name() == "headless":
					continue
				await process_frame
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_jpg("%s/%s_%s_%05.2f.jpg" % [_arg("out", "/tmp"), id, v, c], 0.9)
		boat.free()
		for b in boxes:
			b.free()
	quit()
