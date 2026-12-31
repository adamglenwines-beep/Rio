extends RefCounted
## Shared by the picture and check scripts in tests/qa (run with -- --play --qa=res://tests/qa/<name>.gd, see main.gd).

static func arg(name: String, other := "") -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--" + name + "="):
			return a.trim_prefix("--" + name + "=")
	return other


static func has(name: String) -> bool:
	return "--" + name in OS.get_cmdline_user_args()


## Part B of the layouts: only these steps of "Tidier rows" on (--steps=ends,corners); without the flag, those the data has on.
static func row_steps(plots) -> void:
	if arg("steps") == "":
		return
	var rows: Dictionary = plots.cfg.get("rows", {})
	for k in rows:
		if rows[k] is Dictionary and (rows[k] as Dictionary).has("on"):
			rows[k]["on"] = k in arg("steps").split(",")


## GROW1: every terrace full grown, as if its years had gone by: for a check that looks at the harvest on the day the wall is built.
static func grown(f) -> void:
	for w in Terraces.walls:
		w.erase("since")
		w.erase("older")
	Terraces.version += 1
	Terraces.turn += 1
	f.refresh()
	f.finish_steps()


## Clear the screen of panels and set the hour (the sun then stays there).
static func prep(m, hour := 13.0) -> void:
	for n in ["UI"]:
		if m.get_node_or_null(n):
			m.get_node(n).visible = false
	if m.sea_map:
		m.sea_map.visible = false
	if m.field:
		m.field.get_node("PlotUI").visible = false
		m.field.empty_mi.visible = false                       # the outlines of plots waiting to be built are marks, not stone
		if m.field.preview_mi:
			m.field.preview_mi.visible = false
		if m.field.game_ui:
			m.field.game_ui.hidden = true
			m.field.game_ui.update()
			for c in m.field.game_ui.get_children():
				if c is CanvasItem or c is CanvasLayer:
					c.visible = false
	m.sun_follows = false
	m._set_time(hour)


static func look(m, at: Vector3, yaw: float, pitch: float, dist: float, fov := 45.0) -> void:
	m.cam.set_view({"target": at, "yaw": yaw, "pitch": pitch, "dist": dist, "fov": fov})


## One picture. A still picture is finished after one whole frame (measured 24 Dec 2026: fourteen frames alike, bit for bit), except for what is made
## a few a frame once the camera has moved (roofs and grass close by) and for the sky's light after a change of hour. Those frames go without a picture,
## or with a small one, and only the last two are whole: some 6 seconds a picture in the cloud, where fourteen whole frames took 30.
## frames: 1 or 2 are taken as they are (films); 3 and more mean: until it stands still.
static var _snap_hour := -1.0                                  # the hour of the last picture; -1 = none yet

static func snap(m, path: String, frames := 14) -> Image:
	RoofTiles.pump(-1.0)
	var vp: Viewport = m.get_viewport()
	if frames > 2 and not vp.disable_3d and vp.scaling_3d_scale == 1.0 and RenderingServer.get_current_rendering_method() == "forward_plus":
		vp.disable_3d = true
		for i in maxi(frames, 12) if _snap_hour >= 0.0 else 60:
			await m.get_tree().process_frame
		RoofTiles.pump(-1.0)
		vp.disable_3d = false
		if not is_equal_approx(_snap_hour, float(m.time_h)):
			vp.scaling_3d_scale = 0.25
			for i in 10:
				await m.get_tree().process_frame
			vp.scaling_3d_scale = 1.0
		_snap_hour = float(m.time_h)
		frames = 2
	for i in frames:
		await m.get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img: Image = m.get_viewport().get_texture().get_image()
	if path != "":
		DirAccess.make_dir_recursive_absolute(path.get_base_dir())
		if path.ends_with(".jpg"):
			img.save_jpg(path, 0.92)
		else:
			img.save_png(path)
	return img
