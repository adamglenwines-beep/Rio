extends RefCounted
## GS1 (28 Dec 2026): Menu, Graphics, on a saved town (--qasave=<slot>), PC renderer. --parts=
##   clicks   every button of the page with the real mouse, and what the engine is told at once; ends with a choice that is kept (start again with --parts=again)
##   again    the choice of the last start is still there; then Back to as now, by a click
##   broken   (the settings file was spoilt from outside) the game stands as now
##   count    what each choice changes: draw calls, triangles, size of the picture, time (in the cloud: of a processor that stands in for the card)
##   levels   a picture of each level; menu: a picture of the page. --out=<dir>

const QA := preload("res://tests/qa/qa.gd")
var m
var f
var ui
var page
var out := ""
var bad := 0
var n := 0


func _check(yes: bool, what: String) -> void:
	n += 1
	if not yes:
		bad += 1
		print("GS FAILED: " + what)


func _frames(k: int) -> void:
	for i in k:
		await m.get_tree().process_frame


func run(main) -> void:
	m = main
	f = m.field
	ui = f.game_ui
	page = ui.graphics_page
	out = QA.arg("out")
	m.sun_follows = false
	m._set_time(11.0)
	Engine.time_scale = 0.0
	var t0: Vector2 = Towns.book(int(Towns.ids()[0])).at
	QA.look(m, Vector3(t0.x, f.height(t0.x, t0.y), t0.y), 72.0, -36.0, 120.0)
	await _frames(20)
	for p in QA.arg("parts", "clicks").split(","):
		await call("_" + p)
	print("GS: %d checks, %d failed (%s)" % [n, bad, QA.arg("parts", "clicks")])
	m.get_tree().quit(0 if bad == 0 else 1)


func _click(b: Control) -> void:
	var at := b.get_global_rect().get_center()
	_check(b.is_visible_in_tree() and Rect2(Vector2.ZERO, m.get_viewport().get_visible_rect().size).has_point(at), "%s can be clicked" % b.name)
	for down in [null, true, false]:
		var ev: InputEventMouse = InputEventMouseMotion.new() if down == null else InputEventMouseButton.new()
		if down != null:
			ev.button_index = MOUSE_BUTTON_LEFT
			ev.pressed = down
		ev.position = m.get_viewport().get_final_transform() * at
		ev.global_position = ev.position
		Input.parse_input_event(ev)
		await _frames(2)


func _open() -> void:
	if not page.visible:
		await _click(ui.menu_btn)
		await _click(ui.picture_btn)
		_check(not ui.menu.visible, "the Menu makes way for it")
	await _frames(2)
	_check(page.visible, "the page is open")


## What the engine, the light, the sea and the things in the town really have now.
func _state() -> Dictionary:
	var vp: Viewport = m.get_viewport()
	var ends := 0.0
	var trees := 0.0
	for g: GeometryInstance3D in m.get_tree().get_nodes_in_group(Quality.REACH):
		var k: StringName = g.get_meta(Quality.REACH)[0]
		if k == &"trees":
			trees += g.visibility_range_end
		elif k != &"plants":
			ends += g.visibility_range_end
	return {"edges": [vp.msaa_3d, vp.screen_space_aa], "size": snappedf(vp.scaling_3d_scale, 0.001), "shadows": [m.sun.shadow_enabled, m.moon.shadow_enabled, Quality._told.map], "soft": Quality._told.filter,
		"corners": m.env.ssao_enabled, "glow": m.env.glow_enabled, "brush": Brush.on, "mirror": Quality.on("mirror"), "neighbour": Quality.on("neighbour"), "clouds": m.cloud_shadows.visible, "rain": m.rain != null, "sea": [m.valley_water.get_shader_parameter("sea2_on"), m.valley_water.get_shader_parameter("y4_far"), m.valley_water.get_shader_parameter("peb_fade")],
		"plants": [snappedf(trees, 1.0), snappedf(m.hill_grass._far(), 0.01) if m.hill_grass else 0.0], "small": [snappedf(ends, 1.0), vp.mesh_lod_threshold, m.cam.get_cull_mask_value(5)], "limit": Engine.max_fps, "wait": DisplayServer.window_get_vsync_mode(), "counter": page.counter.visible, "chart": Quality.on("chart")}


func _clicks() -> void:
	m.get_viewport().disable_3d = true
	Quality.back()
	QA.look(m, m.cam.cur_target, 72.0, -36.0, 40.0)            # (near enough for the soft dark in corners to be on)
	await _frames(30)
	await _open()
	var first := _state()
	print("GS as now: ", first)
	for k in Quality.cfg.order:
		var seen := {str(first[k]): "now"}
		for o in Quality.cfg.settings[k].choices:
			if o == "now":
				continue
			await _click(page._rows[k].buttons[o])
			await _frames(6)
			var s := _state()
			_check(Quality.choice(k) == o, "%s %s is chosen" % [k, o])
			_check(not seen.has(str(s[k])), "%s %s changes something at once (%s)" % [k, o, s[k]])
			seen[str(s[k])] = o
			for other in first:
				if other != k and str(s[other]) != str(first[other]):
					_check(false, "%s %s leaves %s alone" % [k, o, other])
			print("GS %s %s: %s" % [k, o, s[k]])
		await _click(page._rows[k].buttons["now"])
		await _frames(6)
		_check(str(_state()) == str(first), "%s back to as now: everything as at first" % k)
	for l in ["low", "medium", "high", "now", "low"]:
		await _click(page._levels[l])
		await _frames(6)
		_check(Quality.level() == l and ui.picture_btn.text.ends_with(str(Quality.cfg.levels[l].word)), "level %s" % l)
	await _click(page.find_child("BackToNow", true, false))
	await _frames(6)
	_check(str(_state()) == str(first), "Back to as now: everything as at first")
	await _click(page._levels["low"])
	await _click(page._rows.limit.buttons["sixty"])
	await _click(page._rows.counter.buttons["on"])
	_check(Quality.level() == "low", "a limit and the counter change no level")
	await _click(ui.menu_btn)
	_check(ui.menu.visible and not page.visible, "the Menu button brings the Menu back")
	await _click(ui.picture_btn)
	await _click(page.find_child("CloseGraphics", true, false))
	_check(not page.visible and not ui.menu.visible, "closed by its cross")
	print("GS file: ", FileAccess.get_file_as_string(Quality.FILE).replace("\n", ""))


func _again() -> void:
	await _frames(6)
	var s := _state()
	print("GS after a restart: ", s)
	_check(Quality.level() == "low" and s.size == 0.5 and s.edges == [1, 0] and s.limit == 60 and s.counter and not s.glow and not s.clouds and s.shadows[2] == 2048 and s.sea[0] == 0.0, "the choice is still there")
	m.get_viewport().disable_3d = true
	await _open()
	await _click(page.find_child("BackToNow", true, false))
	_check(Quality.chosen.is_empty() and m.get_viewport().scaling_3d_scale > 0.76 and Engine.max_fps == 0 and not page.counter.visible, "Back to as now")


func _broken() -> void:
	_check(Quality.chosen.is_empty() and Quality.level() == "now" and absf(m.get_viewport().scaling_3d_scale - 0.77) < 0.001 and m.env.glow_enabled and m.sun.shadow_enabled, "a broken file: as now")


func _count() -> void:
	QA.prep(m, 11.0)
	var vp: Viewport = m.get_viewport()
	RenderingServer.viewport_set_measure_render_time(vp.get_viewport_rid(), true)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var only := QA.arg("only").split(",", false)                  # (in the cloud a long run fills the memory: a few settings, one distance a run)
	for dist in ([float(QA.arg("dist"))] if QA.arg("dist") != "" else [40.0, 120.0]):
		QA.look(m, m.cam.cur_target, 72.0, -36.0, dist)
		await _one(dist, "as now", "")
		for k in Quality.cfg.order:
			if k in Quality.cfg.aside or not only.is_empty() and not k in only:
				continue
			for o in Quality.cfg.settings[k].choices:
				if o != "now":
					Quality.set_one(k, o, false)
					await _one(dist, k, o)
			Quality.set_one(k, "now", false)
		for l in Quality.cfg.levels if only.is_empty() or "levels" in only else []:
			Quality.set_level(l, false)
			await _one(dist, "LEVEL", l)
	Quality.back(false)


func _one(dist: float, k: String, o: String) -> void:
	var vp: Viewport = m.get_viewport()
	vp.disable_3d = true
	await _frames(40)                                            # (grass and roofs are laid a few a frame)
	RoofTiles.pump(-1.0)
	vp.disable_3d = false
	await _frames(3)
	var t := []
	for i in 4:
		var a := Time.get_ticks_usec()
		await m.get_tree().process_frame
		t.append((Time.get_ticks_usec() - a) / 1000.0)
	t.sort()
	var I := func(type: int, what: int) -> int: return vp.get_render_info(type, what)
	var s := vp.scaling_3d_scale
	print("GS COUNT\t%d m\t%s\t%s\t%d ms\tseen: %d calls %d k triangles\tshadows: %d calls %d k triangles\t%d x %d dots" % [dist, k, o, (t[1] + t[2]) / 2.0, I.call(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME), I.call(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME) / 1000,
		I.call(Viewport.RENDER_INFO_TYPE_SHADOW, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME), I.call(Viewport.RENDER_INFO_TYPE_SHADOW, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME) / 1000, int(vp.size.x * s), int(vp.size.y * s)])


func _levels() -> void:
	QA.prep(m, 11.0)
	for l in Quality.cfg.levels:
		Quality.set_level(l, false)
		# in the cloud 2 samples show no soft dark in corners (claude/engine-facts.md); on a real card they do. So whatever has 2 is taken with 4 here, or it would look poorer than it is
		if int(Quality.numbers("edges").msaa) == 2:
			m.get_viewport().msaa_3d = Viewport.MSAA_4X
		for d in [[120.0, "usual"]] if QA.has("usual") else [[120.0, "usual"], [40.0, "close"]]:
			QA.look(m, m.cam.cur_target, 72.0, -36.0, d[0])
			await _still("%s-%s" % [d[1], l])
	Quality.back(false)


func _menu() -> void:
	Quality.set_one("counter", "on", false)
	await _open()
	await _still("menu")
	Quality.back(false)


func _still(name: String) -> void:
	var vp: Viewport = m.get_viewport()
	vp.disable_3d = true
	await _frames(40)
	RoofTiles.pump(-1.0)
	vp.disable_3d = false
	await _frames(3)
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(out)
	vp.get_texture().get_image().save_png(out.path_join(name + ".png"))
	print("GS picture " + name)
