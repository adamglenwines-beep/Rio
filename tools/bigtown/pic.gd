extends RefCounted
## Pictures of a made town: --shots=name:x,z,dist,pitch,yaw;name:...
const QA := preload("res://tests/qa/qa.gd")
func run(m) -> void:
	Play.ready(); Play.cfg["autosave"] = false
	Growth.speed = "paused"; m.get_viewport().disable_3d = true
	for i in 6: await m.get_tree().process_frame
	while not m.field._steps.is_empty(): await m.get_tree().process_frame
	for i in 60: await m.get_tree().process_frame
	m.get_viewport().disable_3d = false
	Coin.clock = float(Coin.cfg.rent.every_seconds) * 0.42
	var c = m.cam
	c.set_view({"target": Vector3(60, 0, -72), "yaw": 80.0, "pitch": -40.0, "dist": 80.0, "fov": 45.0})
	for i in 6: await m.get_tree().process_frame
	for s in QA.arg("spots").replace("=", ":").split(";"):
		var v := s.get_slice(":", 1).split(",")
		var x := float(v[0]); var z := float(v[1])
		c.set_view({"target": Vector3(x, maxf(0.0, c.ground_h(x, z)), z), "yaw": float(v[4]), "pitch": float(v[3]), "dist": float(v[2]), "fov": 45.0})
		for i in 8: await m.get_tree().process_frame
		if DisplayServer.get_name() == "headless": print("PIC0 ", c.global_position, " ", c.cur_dist); print("PIC ", c.global_basis.get_euler() * 57.3, m.get_viewport().get_camera_3d() == c, c.cur_target); continue
		await RenderingServer.frame_post_draw
		m.get_viewport().get_texture().get_image().save_jpg(QA.arg("to") + "_" + s.get_slice(":", 0) + ".jpg", 0.9)
		print("PIC ", s, " ", c.global_position, " ", c.global_basis.get_euler() * 57.3, " cur ", c.cur_target, " ", c.cur_dist, " current ", m.get_viewport().get_camera_3d() == c)
	m.get_tree().quit()
