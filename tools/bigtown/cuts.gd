extends RefCounted
## O15: what each cut at the level High does to the picture: the same standing view at High, then with one thing at a time down (pictures only, no times)
const QA := preload("res://tests/qa/qa.gd")
func run(m) -> void:
	Play.ready(); Play.cfg["autosave"] = false
	var vp: Viewport = m.get_viewport(); var tree: SceneTree = m.get_tree()
	Growth.speed = "paused"; vp.disable_3d = true
	for i in 60: await tree.process_frame
	while not m.field._steps.is_empty(): await tree.process_frame
	Quality.set_level("high", false)
	for i in 90: await tree.process_frame
	var big: int = Towns.ids()[0]
	for t in Towns.ids(): if Play.families(int(t)) > Play.families(big): big = int(t)
	var w: Vector2 = Towns.book(big).at
	var d := float(QA.arg("dist", "60"))
	var c = m.cam
	c.set_view({"target": Vector3(w.x, maxf(0.0, c.ground_h(w.x, w.y)), w.y), "yaw": 75.0, "pitch": -36.0, "dist": d, "fov": 45.0})
	Coin.clock = float(Coin.cfg.rent.every_seconds) * 0.42
	for i in 12: await tree.process_frame
	Engine.time_scale = 0.0
	var six := {"edges": "fine", "size": "full", "shadows": "now", "soft": "now", "plants": "more", "small": "now"}
	var list := {"high": {}, "high_again": {}, "shadows": {"shadows": "now"}, "soft": {"soft": "now"}, "small": {"small": "now"}, "shapes4": {"_lod": 4.0}, "edges": {"edges": "now"},
		"size85": {"_size": 0.85}, "corners": {"corners": "off"}, "quiet_cuts": {"shadows": "now", "soft": "now", "small": "now", "edges": "now", "_lod": 4.0, "_size": 0.85}, "now": {"_level": "now"}}
	var base := [vp.mesh_lod_threshold, vp.scaling_3d_mode, vp.scaling_3d_scale]
	for k in list:
		if QA.arg("only") != "" and not k in QA.arg("only").split(","): continue
		vp.mesh_lod_threshold = base[0]; vp.scaling_3d_mode = base[1]; vp.scaling_3d_scale = base[2]      # (set by hand below: the level does not put them back)
		Quality.set_level("low", false)                        # (so that the level sets everything anew)
		Quality.set_level(list[k].get("_level", "high"), false)
		for s in list[k]: if not str(s).begins_with("_"): Quality.set_one(s, list[k][s], false)
		vp.disable_3d = true
		for i in 60: await tree.process_frame
		vp.disable_3d = false
		if list[k].has("_lod"): vp.mesh_lod_threshold = list[k]._lod
		if list[k].has("_size"): vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR; vp.scaling_3d_scale = list[k]._size
		for i in 4:
			await RenderingServer.frame_post_draw
			print("CUT . %s %d, %d s" % [k, i, Time.get_ticks_msec() / 1000])
		var im := vp.get_texture().get_image(); im.save_png(QA.arg("to") + "_" + k + ".png")
		print("CUT %s: size %.2f lod %.1f msaa %d, %dk triangles" % [k, vp.scaling_3d_scale, vp.mesh_lod_threshold, vp.msaa_3d, int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)) / 1000])
	print("CUT done"); OS.kill(OS.get_process_id())
