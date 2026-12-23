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
	m.fader.instant = true
	m.fader.cursor = false
	m.sun_follows = false
	m._set_time(hour)


static func look(m, at: Vector3, yaw: float, pitch: float, dist: float, fov := 45.0) -> void:
	m.cam.set_view({"target": at, "yaw": yaw, "pitch": pitch, "dist": dist, "fov": fov})


static func snap(m, path: String, frames := 14) -> Image:
	RoofTiles.pump(-1.0)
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
