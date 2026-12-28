extends RefCounted
## F1 (v1.313): is any sea floor showing beside a boat, or sea inside it? Four boats, moored and under sail, in the bay
## and on the open swell. The ground is hidden and the sky painted pure magenta, so every magenta dot is a hole in the sea.
## godot --path godot ... -- --play --qa=res://tests/qa/hulls.gd --out=/tmp/x [--plain] (plain: ordinary pictures)

func run(m) -> void:
	var out := "/tmp/hulls"
	var plain := false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
		if a == "--plain":
			plain = true
	DirAccess.make_dir_recursive_absolute(out)
	var t: SceneTree = m.get_tree()
	for n in ["UI"]:
		if m.get_node_or_null(n):
			m.get_node(n).visible = false
	m.field.get_node("PlotUI").visible = false
	if m.field.game_ui:
		m.field.game_ui.hidden = true
		m.field.game_ui.update()
	var at0 := Vector2(170, 60)
	var kinds := [["gozzo", "Afloat"], ["gozzo_vela", "Afloat"], ["gozzo_vela", "Sailing"], ["tartana", "Afloat"], ["tartana", "Sailing"], ["leudo", "Afloat"], ["leudo", "Sailing"]]
	var spots := []
	for i in kinds.size():
		for j in 2:
			var at := Vector2(130.0 + 260.0 * j, -60.0 + i * 40.0)
			var bt = PropKit.add(m.field, kinds[i][0], Vector3(at.x, 0, at.y), 35.0 + 47.0 * i, kinds[i][1])
			m.field.float_boat.call(bt)
			spots.append([bt, "%s-%s-%s" % [kinds[i][0], kinds[i][1], "bay" if j == 0 else "swell"]])
	if not plain:
		for c in m.get_children():
			if c is Node3D and c != m.field and c != m.valley_sea and not c is Camera3D and not c is Light3D:
				c.visible = false
		m.env.background_mode = Environment.BG_COLOR
		m.env.background_color = Color(1, 0, 1)
		m.env.fog_enabled = false
		m.env.background_energy_multiplier = 1.0
		m.env.volumetric_fog_enabled = false
	m.sun_follows = false
	m._set_time(13.0)
	for i in 8:
		await t.process_frame
	var only := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			only = a.trim_prefix("--only=")
	var total := 0
	for s in spots:
		if only != "" and not (s[1] as String).contains(only):
			continue
		var bt: Node3D = s[0]
		var ln: float = BoatSizes.length(bt.name.rstrip("0123456789")) if not bt.name.begins_with("gozzo") else 7.0
		var yaw := rad_to_deg(bt.global_rotation.y)
		for v in [["bow", yaw + 15.0, -28.0], ["side", yaw + 90.0, -25.0], ["above", yaw + 60.0, -72.0]]:
			m.cam.set_view({"target": Vector3(bt.position.x, 0.4, bt.position.z), "yaw": v[1], "pitch": v[2], "dist": ln * 1.25, "fov": 48.0})
			for k in 3:                                        # three moments of the swell
				m.valley_sea.get_script().set("_clock", 20.0 + 3.1 * k + total * 0.0)
				for i in 2:
					await t.process_frame
				await RenderingServer.frame_post_draw
				var img: Image = m.get_viewport().get_texture().get_image()
				var bad := 0
				if not plain:
					for y in range(0, img.get_height() * 85 / 100):
						for x in img.get_width():
							var c := img.get_pixel(x, y)
							if c.r > 0.5 and c.b > 0.5 and c.g < minf(c.r, c.b) * 0.45:
								bad += 1
				total += 1
				if bad > 40 or k == 0:
					img.save_png("%s/%s-%s-%d.png" % [out, s[1], v[0], k])
				if bad > 6:
					print("QA hulls: %s %s %d: %d dots of hole" % [s[1], v[0], k, bad])
	print("QA hulls: done, %d pictures" % total)
	t.quit()
