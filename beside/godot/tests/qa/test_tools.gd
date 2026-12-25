extends "res://tests/qa/stories.gd"
## S1: "Test tools opens and every button left in it works". For when switches are taken out of the game or put in. In a new game with a well, a
## lane and some homes it opens the Test tools as a player does (Menu, Test tools), goes through every tab, and clicks every button with the real
## mouse, as many times as it has states, so that it ends where it began. One line a button. A fault is: a script error, a click that does not
## reach the button, a button that has gone, words that do not come back, a word that changed on another button, a game that no longer answers.
##   xvfb-run -a -s "-screen 0 1600x900x24" godot --path godot --rendering-driver opengl3 --rendering-method gl_compatibility \
##     --resolution 1600x900 -- --play --plotdraw --askplots --qa=res://tests/qa/test_tools.gd [--only=<part of a name>] [--listonly]
## The last line is "Test tools: N buttons, M pressed, F faults: PASS/FAIL". One to two minutes. It works without a window too: --headless in place of xvfb-run

## Not pressed, only looked at: how the button's words begin -> why. Keep it short.
const LEAVE := {
	"Paths and plots test": "leaves the game for the test field",
	"< Back to the town": "leaves the test field",
	"Crooked": "builds the whole scene again",
	"Natural terraces": "builds the whole scene again",
	"Other islands dressed": "builds the whole scene again",
	"Game rules": "puts away the whole screen of the game, this window with it",
	"Ground: island": "puts another land there, scene and all",
	"Open the freeze log folder": "opens a window of the computer",
}
## Pressed after all the others, in this order: they put another town there, or none.
const LAST := ["Undo last point", "Finish path", "Forget my uses", "Island town", "Valley town", "One curved lane", "Three depths of block", "Small village", "Awkward shapes",
	"Hill village", "Clear everything", "New game"]
## These switch another button on as they should: button -> the other one.
const ALSO := {"Layers drawn": "Frame time shown"}
const MOST := 16                       # a button with more states than this is a fault

var errors: ErrorCount


## Counts the script errors, whoever makes them (the lines are printed as always).
class ErrorCount extends Logger:
	var said := PackedStringArray()
	var lock := Mutex.new()

	func _log_error(_function: String, file: String, line: int, code: String, rationale: String, _editor: bool, type: int, _traces: Array[ScriptBacktrace]) -> void:
		if type == ERROR_TYPE_SCRIPT:
			lock.lock()
			said.append("%s (%s:%d)" % [rationale if rationale != "" else code, file.get_file(), line])
			lock.unlock()


static var started := false             # (a scene that was built again starts this script again: once is enough)

func run(main) -> void:
	if started:
		return
	started = true
	m = main
	f = m.field
	errors = ErrorCount.new()
	OS.add_logger(errors)
	Growth.speed = "paused"
	Play.ready()
	Play.cfg["autosave"] = false
	m.get_viewport().disable_3d = true                          # the clicks do not need the picture, and it takes seconds a frame without a graphics card
	if DisplayServer.get_name() == "headless":
		m.get_window().size = Vector2i(1600, 900)               # (without a window Godot pretends one of 64 by 64)
	await _town([SHORE])
	for h in f._planned:                                        # some homes, so that a switch about houses has houses to change
		if str(h.kind) != "annex" and Play.approved.size() < 12:
			Play.approved.append(h.m)
			Play.approved_town.append(0)
			Play.homes[Play.plot_id(h)] = 1
	f.refresh()
	f.finish_steps()
	await _frames(4)
	var faults := 0
	var pressed := 0
	var gu = f.game_ui
	var why := await _open(gu)
	if why != "":
		print("Test tools: it does not open: %s" % why)
		_done(0, 0, 1)
		return
	var list := []                                              # [the tab, the button]
	for page in gu.test_tabs.get_children():
		for b in page.get_child(0).get_children():
			if b is BaseButton:
				list.append([page, b])
	var rank := func(e) -> int: return 1 + LAST.find(LAST.filter(func(w): return _words(e[1]).begins_with(w)).front()) if LAST.any(func(w): return _words(e[1]).begins_with(w)) else 0
	var order := range(list.size())
	order.sort_custom(func(a, b): return rank.call(list[a]) * 1000 + a < rank.call(list[b]) * 1000 + b)
	list = order.map(func(i): return list[i])
	var words := list.map(func(e): return _words(e[1]))
	print("Test tools: %d buttons on %d tabs" % [list.size(), gu.test_tabs.get_child_count()])
	for i in list.size():
		var b = list[i][1]
		var name: String = words[i]
		if QA.arg("only") != "" and not name.to_lower().contains(QA.arg("only").to_lower()):
			continue
		var head := "Test tools: %-6s %-52s" % [list[i][0].name, name]
		var skip := ""
		for k in LEAVE:
			if name.begins_with(k):
				skip = LEAVE[k]
		if skip == "" and not is_instance_valid(b):
			print(head + " FAULT: it has gone before it was pressed")
			faults += 1
			continue
		if skip == "" and (b as BaseButton).disabled:
			skip = "greyed out"
		if skip == "" and not (b as Control).visible:
			skip = "hidden just now"
		if skip != "" or QA.has("listonly"):
			print(head + " not pressed%s" % (": " + skip if skip != "" else ""))
			continue
		var t0 := Time.get_ticks_msec()
		var had: int = errors.said.size()
		var seen := PackedStringArray([name])
		var bad := ""
		for k in MOST:
			bad = await _click(gu, list[i][0], b)
			if bad != "":
				break
			if _words(b) == name:
				break
			seen.append(_words(b))
		pressed += 1
		if not is_instance_valid(m):
			print(head + " FAULT: it builds the whole scene again (put it in LEAVE, at the top of this script)")
			_done(list.size(), pressed, faults + 1)
			return
		if bad == "" and _words(b) != name:
			bad = "its words do not come back: now \"%s\"" % _words(b)
		if errors.said.size() > had:
			bad += ("; " if bad != "" else "") + "script error: " + errors.said[had]
		for j in list.size():
			if is_instance_valid(list[j][1]) and _words(list[j][1]) != words[j]:
				if j != i and not ALSO.keys().any(func(k): return name.begins_with(k) and words[j].begins_with(ALSO[k])):
					bad += ("; " if bad != "" else "") + "\"%s\" now says \"%s\"" % [words[j], _words(list[j][1])]
				words[j] = _words(list[j][1])
		faults += int(bad != "")
		seen.remove_at(0)
		print(head + " %s%s  (%.1f s)" % ["ok" if bad == "" else "FAULT: " + bad, "  also: " + " | ".join(seen) if not seen.is_empty() else "", (Time.get_ticks_msec() - t0) / 1000.0])
	var last := await _still_plays(gu)
	if last != "":
		faults += 1
		print("Test tools: afterwards: " + last)
	_done(list.size(), pressed, faults)


func _done(n: int, pressed: int, faults: int) -> void:
	OS.remove_logger(errors)
	print("Test tools: %d buttons, %d pressed, %d fault%s: %s" % [n, pressed, faults, "" if faults == 1 else "s", "PASS" if n > 0 and faults == 0 else "FAIL"])
	(Engine.get_main_loop() as SceneTree).quit(0 if n > 0 and faults == 0 else 1)


func _frames(n: int) -> void:
	for i in n:
		await (Engine.get_main_loop() as SceneTree).process_frame


## What a button says, and whether it is ticked. (Every so often the game puts "week" for "day" in all its words, new_time.gd: here always.)
func _words(b) -> String:
	if not is_instance_valid(b):
		return "(gone)"
	return ("%s%s" % [str(b.get("text")).strip_edges(), ("" if not (b as BaseButton).toggle_mode else (" [x]" if (b as BaseButton).button_pressed else " [ ]"))]).replace("\n", " / ").replace("day", "week")


## The real mouse goes there and clicks.
func _mouse(at: Vector2) -> void:
	var mv := InputEventMouseMotion.new()
	mv.position = at
	mv.global_position = at
	Input.parse_input_event(mv)
	await _frames(1)
	for down in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.position = at
		ev.global_position = at
		ev.pressed = down
		Input.parse_input_event(ev)
		await _frames(1)


## Menu, Test tools. "" or what went wrong.
func _open(gu) -> String:
	for b in [gu.menu_btn, gu.test_btn]:
		if gu.test_window.visible:
			break
		if b == null or not (b as Control).is_visible_in_tree():
			return "the button %s is not to be seen" % ("Menu" if b == gu.menu_btn else "Test tools")
		await _mouse((b as Control).get_global_rect().get_center())
		await _frames(2)
	return "" if gu.test_window.visible else "the window stays shut"


## One click on that button, the way there included. "" or what went wrong.
func _click(gu, page, b) -> String:
	if not is_instance_valid(b) or not (b as Node).is_inside_tree():
		return "the button has gone"
	if not gu.test_window.visible:                              # (some buttons shut the window)
		var why := await _open(gu)
		if why != "":
			return "the Test tools do not open again: " + why
	if gu.test_tabs.get_current_tab_control() != page:
		gu.test_tabs.current_tab = page.get_index()
		await _frames(2)
	(page as ScrollContainer).ensure_control_visible(b)
	await _frames(2)
	var got := [0]
	var count := func(): got[0] += 1
	(b as BaseButton).pressed.connect(count)
	await _mouse((b as Control).get_global_rect().get_center())
	if is_instance_valid(f):
		f.finish_steps()
	await _frames(2)
	if not is_instance_valid(b) or not (b as Node).is_inside_tree():
		return "the button has gone"
	(b as BaseButton).pressed.disconnect(count)
	if got[0] != 1:
		var over := (b as Control).get_viewport().gui_get_hovered_control()
		return "a click on it does not reach it (%s lies there)" % (str(over.name) if over else "nothing")
	return ""


## After it all: the clock goes on for a day, the town is drawn, and the Test tools shut and open.
func _still_plays(gu) -> String:
	var had: int = errors.said.size()
	Growth.speed = "slow"
	var day: int = Coin.rent_days
	await _days(1)
	if Coin.rent_days == day:
		return "the days no longer go by"
	f.refresh()
	f.finish_steps()
	await _frames(3)
	gu.set_test(false)
	await _frames(2)
	var why := await _open(gu)
	return "script error: " + errors.said[had] if errors.said.size() > had else why
