extends "res://tests/qa/stories.gd"
## Part N, batch 1 (Adam's feedback on v1.455): the screens and words, played with the real mouse and keys. The picture of the town is off (a frame
## then takes milliseconds), the panels are not. Needs a window (xvfb-run is enough):
##   godot --path godot --rendering-driver opengl3 --rendering-method gl_compatibility -- --play --plotdraw --askplots --qa=res://tests/qa/screens.gd --parts=N6,N16
## --out=<dir>: a picture of each panel. N6 and N16 want a town with families: --qasave=<slot>.

var out := ""


func run(main) -> void:
	m = main
	f = m.field
	out = QA.arg("out")
	if out != "":
		DirAccess.make_dir_recursive_absolute(out)
	m.get_viewport().disable_3d = true
	Play.ready()
	var want := QA.arg("parts").split(",", false)
	var bad := 0
	for part in ["N6", "N16", "N33", "N37c", "N32", "N28"]:
		if not want.is_empty() and not part in want:
			continue
		fails = PackedStringArray()
		await call("_" + part)
		bad += 0 if fails.is_empty() else 1
		print("Screens %s: %s" % [part, "passed" if fails.is_empty() else "FAILED: " + "; ".join(fails)])
	print("Screens: done, %d failed" % bad)
	m.get_tree().quit(0 if bad == 0 else 1)


func _panel(tag: String) -> void:
	if out == "":
		return
	await _frames(3)
	await RenderingServer.frame_post_draw
	m.get_viewport().get_texture().get_image().save_png(out.path_join(tag + ".png"))


func _hold(code: Key, down: bool) -> void:
	var ev := InputEventKey.new()
	ev.keycode = code
	ev.physical_keycode = code
	ev.pressed = down
	Input.parse_input_event(ev)
	await _frames(3)


func _ready_list() -> Array:
	return f.plots.houses.filter(func(h): return h.kind != "annex" and Upgrades.ready.has(f.house_id(h)))


func _click_house(h: Dictionary) -> void:
	await m.play("play_test")._in_click(m.get_viewport().get_camera_3d().unproject_position(Vector3(h.m.x, float(h.get("floor_y", 0.0)) + 2.5, h.m.y)))
	await _frames(3)


func _N6() -> void:
	f.set_tool("select")
	Upgrades.auto = false
	Upgrades.show_marks = false
	Upgrades.auto_levels = {}
	for t in Towns.ids():
		Towns.book(t).purse = 9000
		for k in ["stone", "wood", "lime", "tiles", "slate"]:
			Towns.book(t).stock[k] = 900
	f.refresh(false)
	for d in 6:
		if _ready_list().size() >= 3:
			break
		await _days(1)
	var list := _ready_list()
	check(list.size() >= 3, "a town with three ready houses (%d)" % list.size())
	if list.size() < 3:
		return
	print("  ready: %d; trades %s" % [list.size(), str(list.slice(0, 8).map(func(h): return h.get("use", "home")))])
	check(not f._ready_marks.visible, "the marks are hidden")
	var h: Dictionary = list[0]
	await m.play("play_test")._in_look(h.m, 60.0)
	await _hold(KEY_SHIFT, true)
	check(f._ready_marks.visible, "Shift held: they show")
	await _hold(KEY_SHIFT, false)
	check(not f._ready_marks.visible, "let go: hidden")
	# a plain click opens the card, Shift and a click upgrades
	await _click_house(h)
	check(f.picker.visible and not BuildingWorks.has(f.house_id(h)), "a plain click opens the card and upgrades nothing")
	await m.play("play_test")._in_key(KEY_ESCAPE)
	await _hold(KEY_SHIFT, true)
	await _click_house(h)
	await _hold(KEY_SHIFT, false)
	f.finish_steps()
	check(not Upgrades.ready.has(f.house_id(h)) and not f.picker.visible, "Shift and a click upgrades it at once, no card (%s)" % str(f.note))
	# by its mark
	list = _ready_list()
	h = list[0]
	await m.play("play_test")._in_look(h.m, 60.0)
	var mark: Node3D = f._ready_marks.get_children().filter(func(l): return str(l.get_meta("house")) == f.house_id(h))[0]
	await _hold(KEY_SHIFT, true)
	await m.play("play_test")._in_click(m.get_viewport().get_camera_3d().unproject_position(mark.global_position))
	await _hold(KEY_SHIFT, false)
	f.finish_steps()
	check(not Upgrades.ready.has(f.house_id(h)), "the same by a click on its mark (%s)" % str(f.note))
	# the brush: Shift stays "take back"
	f.set_tool("approve")
	await _hold(KEY_SHIFT, true)
	check(not f._ready_marks.visible, "with the brush in hand Shift shows no marks")
	await _hold(KEY_SHIFT, false)
	f.set_tool("select")
	# the switch in the Menu
	await m.play("play_test")._in_click((f.game_ui.menu_btn as Control).get_global_rect().get_center())
	await m.play("play_test")._in_press("UpgradeMarks")
	check(Upgrades.show_marks and f._ready_marks.visible, "the Menu's switch shows them")
	await _panel("n6-menu")
	await m.play("play_test")._in_press("UpgradeMarks")
	check(not f._ready_marks.visible, "and hides them")
	await m.play("play_test")._in_click((f.game_ui.menu_btn as Control).get_global_rect().get_center())
	# the two boxes
	for d in 8:
		if not _ready_list().is_empty():
			break
		await _days(1)
	list = _ready_list()
	h = list[0]
	var lvl: int = int(Upgrades.ready[f.house_id(h)].level) - 1
	await m.play("play_test")._in_look(h.m, 60.0)
	await _click_house(h)
	await _panel("n6-card")
	check(f.picker_box.find_child("AutoLevel", true, false) != null and (f.picker_box.find_child("AutoLevel", true, false) as CheckBox).text == "Upgrade every Lvl %d house when ready" % lvl, "the box names the level of this house")
	await m.play("play_test")._in_press("AutoLevel", f.picker_box)
	f.finish_steps()
	var left := _ready_list().filter(func(o): return int(Upgrades.ready[f.house_id(o)].level) == lvl + 1).size()
	check(Upgrades.auto_levels.has(str(lvl)) and not Upgrades.auto and left == 0, "ticked: every ready Lvl %d house moves up (%d left)" % [lvl, left])
	await _panel("n6-card-ticked")
	await m.play("play_test")._in_key(KEY_ESCAPE)


## A lime kiln by a click in the Build menu's way, its card, - and +, and the Production screen says the same.
func _N16() -> void:
	f.set_tool("select")
	var kilns: Array = f.services.filter(func(s): return str(s.kind) == "lime_kiln")
	check(not kilns.is_empty(), "the town has a lime kiln")
	if kilns.is_empty():
		return
	var k: Dictionary = kilns[0]
	var b := Towns.book(f.owner_town(k.at))
	b.get_or_add("limits", {}).erase("lime")
	await m.play("play_test")._in_look(k.at, 45.0)
	await m.play("play_test")._in_click(m.play("play_test")._in_at(k.at))
	await _frames(3)
	var box: Control = f.picker_box
	check(f.picker.visible and box.find_child("LimeLimit", true, false) != null, "the kiln's card has the limit")
	await _panel("n16-card")
	check((box.find_child("LimitValue", true, false) as Label).text == "20", "it begins at 20")
	await m.play("play_test")._in_press("LimeMore", box)
	await m.play("play_test")._in_press("LimeMore", box)
	await m.play("play_test")._in_press("LimeLess", box)
	check(Limits.limit(b, "lime") == 30 and (box.find_child("LimitValue", true, false) as Label).text == "30", "+ + - gives 30 (%d)" % Limits.limit(b, "lime"))
	await m.play("play_test")._in_key(KEY_ESCAPE)
	Towns.active = int(b.id) if b.has("id") else Towns.active
	f.show_town(f.owner_town(k.at))
	f.game_ui.production.open("lime")
	await _frames(4)
	var v := f.game_ui.production.find_child("LimitValue", true, false) as Label
	check(v != null and v.text == "30", "the Production screen says 30 too")
	f.game_ui.production.visible = false
