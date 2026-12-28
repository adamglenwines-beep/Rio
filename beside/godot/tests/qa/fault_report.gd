extends RefCounted
## FR1: the fault report as he uses it, with real keys. Two runs, one after the other, with the same save folder (needs a window; --pics=DIR: pictures):
##   xvfb-run ... godot --path godot --rendering-driver opengl3 --rendering-method gl_compatibility --resolution 1600x900 -- --play --plotdraw --askplots
##     --qasave=late --qa=res://tests/qa/fault_report.gd              makes reports, and times the key beside an ordinary save
##   ... -- --play --report=<the zip file the first run names> --qa=res://tests/qa/fault_report.gd     opens it: the same spot, the same town, the clock stopped
const QA := preload("res://tests/qa/qa.gd")
const WORDS := "user://fault_report_words.json"
var m
var f
var r
var n := 0
var bad := 0


func ok(cond: bool, what: String) -> void:
	n += 1
	if not cond:
		bad += 1
	print("FAULT %s %s" % ["ok   " if cond else "WRONG", what])


func _frames(k: int) -> void:
	for i in k:
		await m.get_tree().process_frame


func _key(code: int, letter := 0, shift := false) -> void:
	for down in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = code
		ev.physical_keycode = code
		ev.shift_pressed = shift
		ev.unicode = letter if down else 0
		ev.pressed = down
		Input.parse_input_event(ev)
		await _frames(1)


func _type(t: String) -> void:
	for i in t.length():
		await _key(t[i].to_upper().unicode_at(0), t.unicode_at(i))


func _mouse(at_: Vector2, downs: Array) -> void:
	var at: Vector2 = m.get_viewport().get_screen_transform() * at_
	var mv := InputEventMouseMotion.new()
	mv.position = at
	mv.global_position = at
	Input.parse_input_event(mv)
	await _frames(1)
	for down in downs:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
		ev.position = at
		ev.global_position = at
		ev.pressed = down
		Input.parse_input_event(ev)
		await _frames(1)


## The whole town, part by part, each in one word.
## (`loaded`: without the marks of who is on the last crate of food. Whenever a town is worked out, and so on every load, the day's sum takes the mark
## away from families that also got other food: PlotField._live_join. The same with every saved game.)
func _words(loaded := true, d := {}) -> Dictionary:
	if d.is_empty():
		d = SaveGame.collect(f)
	d = str_to_var(var_to_str(d))                               # (as a saved game has it: Godot writes some numbers a millionth off)
	if loaded:
		for t in d.live_fish:
			if (d.live_fish[t] as Dictionary).has("spare"):
				d.live_fish[t].erase("spare")
	var out := {}
	for k in d:
		if not k in ["_head", "when", "version", "growth"]:
			out[k] = var_to_str(_even(d[k])).md5_text()
	return out


## A number read back from a text may differ in its sixteenth digit: six places after the point are compared.
func _even(v: Variant) -> Variant:
	if v is float:
		return roundi(v * 1e6)
	if v is Dictionary:
		var out := {}
		for k in v:
			out[k] = _even(v[k])
		return out
	if v is Array:
		return (v as Array).map(func(x): return _even(x)) if not v.is_typed() else Array(v, TYPE_NIL, "", null).map(func(x): return _even(x))
	return v


func _saves() -> String:
	var out := PackedStringArray()
	for s in SaveGame.SLOTS:
		var p := SaveGame.path(s)
		out.append("%s %s %s" % [s, FileAccess.get_md5(p), FileAccess.get_modified_time(p)] if FileAccess.file_exists(p) else s + " -")
	return "\n".join(out)


func _view() -> Array:
	return [m.cam.cur_target, m.cam.cur_yaw, m.cam.cur_pitch, m.cam.cur_dist, m.cam.fov, m.cam.global_transform]


func _shot(name: String) -> void:
	if QA.arg("pics") == "":
		return
	m.get_viewport().disable_3d = false
	await QA.snap(m, QA.arg("pics") + "/" + name + ".jpg", 3)
	m.get_viewport().disable_3d = QA.arg("shots3d") == ""


func _reports() -> int:
	return DirAccess.get_directories_at(FaultReport.folder()).size() if DirAccess.dir_exists_absolute(FaultReport.folder()) else 0


func _kept() -> void:
	for i in 600:
		await _frames(1)
		if r._task < 0:
			return


func run(main) -> void:
	m = main
	f = m.field
	r = m.get_node("FaultReport")
	Play.cfg["autosave"] = false
	if FaultReport.opened.is_empty():
		await _make()
	else:
		await _open()
	FaultReport.show_file = Callable()
	print("FAULT RESULT %s: %d checks, %d wrong" % ["PASS" if bad == 0 else "FAIL", n, bad])
	m.get_tree().quit(1 if bad > 0 else 0)


func _make() -> void:
	m.cam.set_view({"target": Vector3(60, 5, -20), "yaw": 60.0, "pitch": -42.0, "dist": 130.0, "fov": 45.0})
	m.get_viewport().disable_3d = true
	for s in range(1, 11):                                      # ten slots with something in them, and an autosave
		if not FileAccess.file_exists(SaveGame.path(str(s))):
			FileAccess.open(SaveGame.path(str(s)), FileAccess.WRITE).store_string("slot %d" % s)
	if not FileAccess.file_exists(SaveGame.path("auto")):
		FileAccess.open(SaveGame.path("auto"), FileAccess.WRITE).store_string("auto")
	SaveGame.mine = "4"
	f.set_speed("fast" if Play.cfg.arrivals.speeds.has("fast") else str(Play.cfg.arrivals.speeds.keys()[-1]))
	var speed: String = Growth.speed
	await _frames(40)
	var before := _saves()
	var had := _reports()
	# what he does: a tool, a click on the map, a button
	await _key(KEY_L, "l".unicode_at(0))
	ok(f.tool == "draw", "a tool in hand: " + f.tool)
	await _mouse(Vector2(800, 450), [true, false])
	await _shot("0-before")
	# 1. the key, his words, Enter
	await _key(KEY_F1)
	ok(FaultReport.asking and r._box != null and r.line.has_focus(), "F1 with a tool in hand opens the box, ready to type")
	print("FAULT cost of the key: ", r.cost)
	ok(Growth.speed == "paused", "the game stands still")
	var town := _words()
	var raw := SaveGame.collect(f)
	var whole := _words(false, raw)
	var clock: float = Coin.clock
	var view := _view()
	var tool: String = f.tool
	var drawn: int = f.drawing.size()
	await _type("wall wqerf bmzxcvs floats 123 ")
	await _key(KEY_S, "S".unicode_at(0), true)
	await _key(KEY_TAB)
	await _key(KEY_BACKSPACE)
	await _key(KEY_SPACE, 32)
	await _frames(10)
	ok(r.line != null and r.line.text == "wall wqerf bmzxcvs floats 123  ", "his words stand in the line: '%s'" % (r.line.text if r.line else "-"))
	ok(_view() == view and f.tool == tool and f.drawing.size() == drawn and f.view == "houses" and Growth.speed == "paused" and not f.marks_held, "typing moved no camera, changed no tool and set nothing off")
	ok(Coin.clock == clock and _words() == town, "and the town did not move meanwhile")
	await _shot("1-box")
	await _key(KEY_ENTER)
	ok(not FaultReport.asking and Growth.speed == speed and f.tool == tool and f.drawing.size() == drawn, "Enter: the game goes on at the speed it had, the tool still in hand")
	await _kept()
	ok(_reports() == had + 1 and FaultReport.is_report(r.last) and r._sign.visible, "the report is kept, and a sign says so")
	await _shot("2-sign")
	if DisplayServer.get_name() != "headless":
		ok(FileAccess.file_exists(r.last + "/picture.jpg"), "with a picture")
	ok(_saves() == before and SaveGame.mine == "4", "ten slots and autosave untouched, and he still saves to slot 4")
	var there := _words(false, SaveGame.read(r.last + "/town.save"))
	for k in there:
		if there[k] != whole.get(k):
			_apart(raw.get(k), SaveGame.read(r.last + "/town.save").get(k), str(k))
	ok(there == whole, "the town in the report is the town as it stood, to the last word")
	var t := FileAccess.get_file_as_string(r.last + "/report.txt")
	print(t)
	ok("words: wall wqerf" in t and "tool: draw" in t and "left click, tool draw" in t, "his words and what he did are in it")
	var kept: String = r.last
	# 2. Esc keeps nothing
	await _key(KEY_F1)
	await _type("no")
	await _key(KEY_ESCAPE)
	await _frames(5)
	ok(not FaultReport.asking and _reports() == had + 1 and f.tool == tool and Growth.speed == speed, "Esc: nothing kept, and it did not put the tool away")
	# 3. while the mouse is held down: the box waits for it
	await _mouse(Vector2(820, 470), [true])
	await _key(KEY_F1)
	ok(FaultReport.asking and r._box == null, "in the middle of a drag the box waits")
	await _mouse(Vector2(822, 470), [false])
	await _frames(2)
	ok(r._box != null, "and opens when the mouse is let go")
	await _key(KEY_ESCAPE)
	# 4. paused, a card open, a question open, another text box in use
	f.cancel_path()
	f.set_tool("select")
	f.set_speed("paused")
	var h = f.plots.houses[0]
	f.picked = h.m
	f._fill_picker()
	await _frames(3)
	var open_card: bool = f.picker.visible
	await _key(KEY_F1)
	await _key(KEY_ESCAPE)
	await _frames(3)
	ok(open_card and f.picker.visible and f.picked == h.m and Growth.speed == "paused", "paused, with a card open: it works, the card is still open and the game still paused")
	f.close_picker()
	var said := [0]
	AskBox.open(f.game_ui, "Sure?", "A question.", [{"words": "Yes"}, {"words": "No"}], func(_i: int): said[0] += 1)
	await _frames(2)
	await _key(KEY_F1)
	var over: bool = r._box != null
	await _type("a question")
	await _key(KEY_ENTER)
	await _kept()
	ok(over and said[0] == 0 and f.game_ui.get_node_or_null("AskBox") != null and _reports() == had + 2, "over an open question too, which is still open")
	await _key(KEY_ESCAPE)
	ok(said[0] == 1, "(and Esc now answers it)")
	f.game_ui.set_test(true)
	await _frames(2)
	f.game_ui.test_filter.grab_focus()
	await _type("sea")
	await _key(KEY_F1)
	await _type("other box")
	await _key(KEY_ESCAPE)
	await _frames(2)
	ok(f.game_ui.test_filter.text == "sea" and f.game_ui.test_filter.has_focus(), "from another text box: its words stay, and it has the keyboard again")
	f.game_ui.test_filter.release_focus()
	f.game_ui.set_test(false)
	f.game_ui.movers_btn.pressed.emit()                        # a switch that is not as delivered is told, and no other
	await _frames(2)
	print("FAULT switches: ", r._changed_switches())
	ok(r._changed_switches().size() == 1, "a switch he changed is named, and only that one")
	f.game_ui.movers_btn.pressed.emit()
	# 5. the Menu's button
	f.game_ui.menu_btn.pressed.emit()
	while r._sign.visible and QA.arg("pics") != "":
		await _frames(1)
	print("FAULT the Menu's button: ", f.game_ui.fault_btn.text)
	await _shot("3-menu")
	var shown := []
	FaultReport.show_file = func(at: String) -> void: shown.append(at)
	f.game_ui.fault_btn.pressed.emit()
	await _frames(2)
	ok(shown.size() == 1 and str(shown[0]).ends_with(".zip") and FileAccess.file_exists(shown[0]) and FaultReport.unpacked().is_empty(), "the button packs them and opens the folder")
	ok(FaultReport.is_report(kept), "and nothing is deleted")
	print("FAULT ZIP %s/%s" % [shown[0], kept.get_file()])
	print("FAULT sizes: ", Array(DirAccess.get_files_at(kept)).map(func(x): return "%s %d KB" % [x, FileAccess.get_file_as_bytes(kept + "/" + x).size() / 1024]), ", zip %d KB" % (FileAccess.get_file_as_bytes(shown[0]).size() / 1024))
	ok(_saves() == before and SaveGame.mine == "4", "ten slots and autosave are still as they were")
	FileAccess.open(WORDS, FileAccess.WRITE).store_string(JSON.stringify({"town": town, "clock": clock, "view": var_to_str(view), "saves": before}))
	# 6. what the key costs, beside one ordinary save (in turns)
	m.get_viewport().disable_3d = QA.has("no3d")
	var a := []
	var b := []
	for i in 6:
		await _frames(2)
		var t0 := Time.get_ticks_usec()
		SaveGame.save(f, "fault-timing")
		a.append((Time.get_ticks_usec() - t0) / 1000.0)
		await _frames(2)
		r.take()
		b.append(r.cost.duplicate())
		await _key(KEY_ESCAPE)
	DirAccess.remove_absolute(SaveGame.path("fault-timing"))
	a.sort()
	b.sort_custom(func(x, y): return x.all < y.all)
	print("FAULT TIMES an ordinary save %.0f ms (%.0f to %.0f); the key %.0f ms (%.0f to %.0f), of which %s" % [a[3], a[0], a[-1], b[3].all, b[0].all, b[-1].all, b[3]])
	ok(float(b[3].all) <= float(a[3]) * 1.1, "the key stops the game no longer than a save")


func _open() -> void:
	var was: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(WORDS))
	m.get_viewport().disable_3d = true
	var clock: float = Coin.clock
	var now := _words()
	ok(is_equal_approx(clock, was.clock), "the same moment of the day (%.3f, was %.3f)" % [clock, was.clock])
	var differs := now.keys().filter(func(k): return now[k] != was.town.get(k))
	ok(differs.is_empty() and now.size() == was.town.size(), "the same town, in %d words%s" % [now.size(), "" if differs.is_empty() else ", but not " + str(differs)])
	for k in differs:
		_apart(SaveGame.read(str(FaultReport.opened.dir) + "/town.save").get(k), SaveGame.collect(f).get(k), str(k))
	var v: Array = str_to_var(was.view)
	var w := _view()
	ok((w[0] as Vector3).distance_to(v[0]) < 0.001 and absf(w[1] - v[1]) < 0.0001 and absf(w[2] - v[2]) < 0.0001 and absf(w[3] - v[3]) < 0.001 and (w[5] as Transform3D).origin.distance_to(v[5].origin) < 0.01, "the camera at the same spot")
	await _frames(120)
	ok(Growth.speed == "paused" and Coin.clock == clock and _words() == now, "the clock stands")
	ok(_saves() == was.saves and not bool(Play.cfg.autosave), "ten slots and autosave untouched")
	await _shot("4-opened")
	await _key(KEY_SPACE, 32)
	ok(Growth.speed != "paused", "the space bar lets it go on: " + Growth.speed)


var _told := 0
## Where two values differ, for the log.
func _apart(a: Variant, b: Variant, at: String) -> void:
	if var_to_str(_even(a)) == var_to_str(_even(b)) or _told > 14:
		return
	if a is Dictionary and b is Dictionary:
		if a.keys() != b.keys() and a.size() == b.size() and a.has_all(b.keys()):
			_told += 1
			print("FAULT apart %s: the same keys in another order" % at)
		for k in a:
			if b.has(k):
				_apart(a[k], b[k], at + "/" + str(k))
			else:
				_told += 1
				print("FAULT apart %s/%s: gone (was %s)" % [at, k, str(a[k]).left(90)])
		for k in b:
			if not a.has(k):
				_told += 1
				print("FAULT apart %s/%s: new (%s)" % [at, k, str(b[k]).left(90)])
	elif a is Array and b is Array and a.size() == b.size():
		for i in a.size():
			_apart(a[i], b[i], "%s/%d" % [at, i])
	else:
		_told += 1
		print("FAULT apart %s: was %s (%s, %s), is %s (%s, %s)" % [at, var_to_str(a).left(90), type_string(typeof(a)), str(_even(a)).left(60), var_to_str(b).left(90), type_string(typeof(b)), str(_even(b)).left(60)])
