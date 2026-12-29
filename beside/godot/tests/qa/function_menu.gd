extends RefCounted
## O17 (28 Dec 2026): the small squares of the house functions, with the real mouse, on a saved town (--qasave=<slot>).
##   godot --path godot --rendering-method forward_plus --rendering-driver vulkan --resolution 1920x1000 -- --play --plotdraw --askplots --qasave=late --qa=res://tests/qa/function_menu.gd --out=<dir>
## --old: only the picture of the row as it stands (for a version from before O17). --flat: without the town's picture (seconds; checks only).

const QA := preload("res://tests/qa/qa.gd")
var m
var f
var out := ""
var fails := PackedStringArray()


func run(main) -> void:
	m = main
	f = m.field
	out = QA.arg("out")
	if QA.has("flat"):
		m.get_viewport().disable_3d = true
	m.sun_follows = false
	m._set_time(10.0)
	var tid: int = Towns.active if Towns.on else 0
	var mine: Array = f.plots.houses.filter(func(h): return h.kind != "annex" and int(h.get("town", 0)) == tid and int(Play.homes.get(Play.plot_id(h), 0)) > 0)
	var mid := Vector2.ZERO
	for h in mine:
		mid += h.m / float(mine.size())
	mine.sort_custom(func(a, b): return a.m.distance_to(mid) < b.m.distance_to(mid))
	var h0: Dictionary = mine[0]
	QA.look(m, f._g3(h0.m, 0.0), 200.0, -62.0, 60.0)
	f.set_tool("use")
	f.game_ui.update()
	f.game_ui.goal_card.visible = false
	await _snap("1-row")
	if QA.has("old"):
		m.get_tree().quit()
		return
	var ui = f.game_ui
	var M = ui.function_menu
	var view: Vector2 = m.get_viewport().get_visible_rect().size
	print("Function menu: %d squares, the strip is %d x %d of %d x %d" % [M.squares.size(), int(ui.strip.size.x), int(ui.strip.size.y), int(view.x), int(view.y)])
	_check(M.squares.size() == f.function_list().size(), "a square for every function")
	_check(ui.strip.size.x <= view.x / 3.0 or view.x < 1900.0, "the strip is no wider than a third of the screen")
	var row := {}
	for b in M.squares.values():
		row[int(b.global_position.y)] = true
	_check(row.size() == 2, "two rows")
	var n: Dictionary = M.counts(f.plots.houses, tid)
	for u in n:
		_check(M.squares[u].get_node("Count").text == str(n[u]), "the number on " + str(u))
	# every square's card, on hovering
	for u in M.squares:
		await _mouse(M.squares[u].get_global_rect().get_center())
		_check(M.card.visible and M.card.size.x < 330.0 and M.card.get_global_rect().end.y <= ui.strip.global_position.y, "the card of " + str(u))
	await _mouse(M.squares["potter"].get_global_rect().get_center())
	await _snap("2-hover")
	# a brush, by a click; the same again puts it down
	await _click(M.squares["fishing"].get_global_rect().get_center())
	_check(f.tool == "paint" and f.brush_use == "fishing", "a click takes the brush")
	await _snap("3-brush")
	await _click(M.squares["fishing"].get_global_rect().get_center())
	_check(f.tool == "use", "the same again puts it down")
	# one house: click it, look at what it cannot be, make it a baker's and back
	await _click(m.cam.unproject_position(f._g3(h0.m, 3.0)))
	var h = f.picked_house()
	_check(h != null, "a click opens the house")
	if h != null:
		ui.update()
		await _frames(3)
		var was := str(h.get("use", "home"))
		var no := ""
		for u in M.squares:
			_check(M.squares[u].disabled == (u != was and Uses.can(h, u) != ""), "dimmed or not: " + str(u))
			if M.squares[u].disabled:
				no = u
				print("Function menu: not %s: \"%s\" (%s)" % [u, M.short_why(h, u), Uses.can(h, u)])
				_check(M.short_why(h, u) != "", "a short reason for " + str(u))
		if no != "":
			await _mouse(M.squares[no].get_global_rect().get_center())
			_check(M.card.visible, "a dimmed square has its card too")
		_check(not f.picker.get_global_rect().intersects(ui.strip.get_global_rect()), "the house card and the squares lie apart")
		await _snap("4-house")
		var to := "baker" if was != "baker" else "home"
		await _click(M.squares[to].get_global_rect().get_center())
		if f.picked_house() == null:
			fails.append("the house is still chosen after the click")
			to = ""
		_check(to == "" or str(f.picked_house().get("use", "home")) == to, "a click makes this house a " + to)
		_check(f.tool == "use", "and no brush is taken")
		await _click(M.squares[was].get_global_rect().get_center())
		_check(to == "" or str(f.picked_house().get("use", "home")) == was, "and back")
	ui.check(ui.strip)
	for x in fails:
		print("Function menu FAILED: ", x)
	print("Function menu: done, %d failed" % fails.size())
	m.get_tree().quit(0 if fails.is_empty() else 1)


func _check(ok: bool, what: String) -> void:
	if not ok:
		fails.append(what)


func _frames(n: int) -> void:
	for i in n:
		await m.get_tree().process_frame


## `at` as the screen's parts say it; the mouse speaks in the window's own dots.
func _window(at: Vector2) -> Vector2:
	return m.get_viewport().get_screen_transform() * at


func _mouse(at: Vector2) -> void:
	at = _window(at)
	var e := InputEventMouseMotion.new()
	e.position = at
	e.global_position = at
	Input.parse_input_event(e)
	await _frames(3)


func _click(at: Vector2) -> void:
	await _mouse(at)
	at = _window(at)
	for down in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.position = at
		e.global_position = at
		e.pressed = down
		Input.parse_input_event(e)
		await _frames(3)


func _snap(tag: String) -> void:
	if out != "":
		await QA.snap(m, out.path_join(tag + ".png"), 1 if QA.has("flat") else 14)
