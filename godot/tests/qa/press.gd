extends "res://tests/qa/function_menu.gd"
## O2 (28 Dec 2026): the olive press is a house, chosen with the real mouse, on a saved town (--qasave=<slot>).
##   godot --path godot --rendering-method forward_plus --rendering-driver vulkan --resolution 1600x900 -- --play --plotdraw --askplots --qasave=late --qa=res://tests/qa/press.gd --out=<dir>
## --flat: the checks only, without the town's picture. --show=zone:2:1,...: only pictures, of these houses as presses, from the lane and from above, nothing
## else checked. Lines begin with "Press".


func _press_house(h: Dictionary) -> Dictionary:
	for q in f.plots.houses:
		if q.kind != "annex" and (q.m as Vector2).distance_to(h.m) < 0.5:
			return q
	return {}


func _tell(h: Dictionary) -> void:
	print("Press: %s at %s, %d storeys, front %.1f m: %s" % [f.house_id(h), h.m, int(h.floors), float(h.w), ", ".join(f.presses().places(h).map(func(P): return "%s%s" % [P.prop, " (in the open)" if P.r > 0.0 else ""]))])


func run(main) -> void:
	m = main
	f = m.field
	out = QA.arg("out")
	if QA.has("flat"):
		m.get_viewport().disable_3d = true
	m.sun_follows = false
	m._set_time(10.0)
	Growth.speed = "paused"
	var tid: int = Towns.active
	var book := Towns.book(tid)
	book.purse = 500
	var lived: Array = f.plots.houses.filter(func(h): return h.kind != "annex" and int(h.get("town", 0)) == tid and int(Play.homes.get(Play.plot_id(h), 0)) > 0 and not h.has("cottage"))
	var mine: Array = lived.filter(func(h): return str(h.get("use", "home")) == "home")
	print("Press: %d houses lived in, %d plain" % [lived.size(), mine.size()])
	if QA.arg("show") != "":
		await _show(book)
		return
	var h0: Dictionary = mine[0]
	var ui = f.game_ui
	ui.goal_card.visible = false
	QA.look(m, f._g3(h0.m, 0.0), rad_to_deg(h0.yaw) + 20.0, -55.0, 45.0)
	await _frames(4)
	# the button among the placed buildings
	f.set_tool("place")
	ui.build_group = "work"
	for g in ui.build_groups():
		if (g.kinds as Array).has("olive_press"):
			ui.build_group = str(g.id)
	ui.cards_open = true
	ui.update()
	await _frames(3)
	var card = ui.find_child("Card_olive_press", true, false)
	_check(card != null, "the press's card is there")
	_check(ui.function_menu.squares.get("olive_press") == null, "and it is not among the house functions")
	await _snap("1-card")
	await _click(card.get_global_rect().get_center())
	_check(f.tool == "place" and f.place_kind == "olive_press", "a click takes it")
	var on := func(h) -> Vector2: return m.cam.unproject_position(f._g3(h.c, 0.0) + Vector3(0, float(h.floors) * 3.0, 0))
	await _mouse(on.call(h0))
	_check(f.press_house != null and f.house_id(f.press_house[0]) == f.house_id(h0) and str(f.press_house[1]) == "", "the house under the pointer is coloured in")
	print("Press: said over a house: ", f.note)
	await _snap("2-hover")
	book.purse = 39
	await _click(on.call(h0))
	_check(str(_press_house(h0).get("use", "home")) == "home" and int(book.purse) == 39, "39 coin are too few: " + f.note)
	book.purse = 500
	await _click(on.call(h0))
	f.finish_steps()
	h0 = _press_house(h0)
	_check(str(h0.get("use", "")) == "olive_press" and int(book.purse) == 460, "a click makes it a press for 40 coin (%d left): %s" % [int(book.purse), f.note])
	await _frames(3)
	await _click(on.call(h0))
	_check(int(book.purse) == 460, "a second click on it costs nothing: " + f.note)
	var w := Trades.work(f.households_town(), f.households)
	_check(str(w.jobs.get(f.house_id(h0), "")) == "Olive presser", "its family works the press")
	var tab: Array = f.card_tabs(h0).function
	print("Press: its card: ", tab)
	_check(tab.any(func(l): return str(l.label) == "Presses for"), "its card says for how many it presses")
	SaveGame.save(f, "presstest")
	_check(Uses.choices.any(func(c): return str(c.use) == "olive_press"), "the choice is kept")
	# another function: half comes back; by the brush too
	f.set_tool("use")
	f.picked = h0.m
	f.choose_function("home")
	_check(int(book.purse) == 480 and str(_press_house(h0).get("use", "")) == "home", "given another function, 20 coin come back (%d)" % int(book.purse))
	f.presses().make(_press_house(h0))
	f.set_tool("paint")
	f.brush_use = "home"
	f._hover = h0.m
	f._hover_ok = true
	f.paint_use()
	f.end_stroke()
	_check(int(book.purse) == 460, "and by the brush (%d)" % int(book.purse))
	f.close_picker()
	# pictures: presses all over the town, each kind of place
	f.set_tool("select")
	book.purse = 9999
	var seen := []
	var tried := 0
	for h in lived:
		if tried >= int(QA.arg("try", "24")):
			break
		tried += 1
		var q := _press_house(h)
		if not Uses.choose(f.plots.houses, q, "olive_press").is_empty():
			continue
		q["use"] = "olive_press"
	f.refresh(false)
	f.finish_steps()
	for h in f.presses().houses():
		_tell(h)
		if QA.has("why"):
			_why(h)
		seen.append([f.presses().places(h), h])
		for P in f.presses().places(h):
			var deep := 9.0
			for q in PressYard.cfg.front.pieces:
				if str(q.prop) == str(P.prop):
					deep = float(q.deep)
			if P.prop != PressYard.cfg.front.board and (P.r > 0.0 or deep > float(PressYard.cfg.front.into_lane)):   # (what is flat at the wall may stand where the house itself reaches the lane's edge)
				_check(f.plots.lane_dist(P.at) >= f.plots.half_w + float(P.r), "%s stands clear of the lane" % P.prop)
	var mills := seen.filter(func(s): return s[0].any(func(P): return P.r > 0.0))
	print("Press: %d presses, %d with a mill or a screw in the open, %d with nothing" % [seen.size(), mills.size(), seen.filter(func(s): return s[0].is_empty()).size()])
	for x in fails:
		print("Press FAILED: ", x)
	print("Press: done, %d failed" % fails.size())
	m.get_tree().quit(0 if fails.is_empty() else 1)


func _show(book) -> void:
	QA.prep(m, float(QA.arg("hour", "12")))
	book.purse = 9999
	Trades.stock["stone"] = 9999
	for id in QA.arg("show").split(","):
		var h: Dictionary = {}
		for q in f.plots.houses:
			if q.kind != "annex" and f.house_id(q) == id:
				h = q
		if h.is_empty():
			print("Press FAILED: no house ", id)
			continue
		var wl: Dictionary = f._wall(h, 0)
		var y := rad_to_deg(atan2(wl.out.x, wl.out.y))
		var at: Vector3 = f._v3((wl.p + wl.q) * 0.5, float(h.get("floor_y", 0.0)) + 1.5)
		var mill := Vector3.INF
		print("Press: %s: %s" % [id, f.presses().make(h)])
		f.refresh(false)
		f.finish_steps()
		h = _press_house(h)
		_tell(h)
		for P in f.presses().places(h):
			if P.r > 0.0 and mill == Vector3.INF:
				mill = f._v3(P.at, float(P.y) + 0.8)
		var name := id.replace(":", "-")
		QA.look(m, at, y + 205.0, -45.0, 32.0)
		await _snap(name + "-above")
		print("Press: picture")
		QA.look(m, at, y + 15.0, -50.0, 20.0)
		await _snap(name + "-front")
		print("Press: picture")
		for side in [-30, 30]:
			QA.look(m, at, y + side, -6.0, 5.0, 72.0)
			await _snap("%s-lane%s" % [name, "R" if side > 0 else "L"])
			print("Press: picture")
		if mill != Vector3.INF:
			var off := Vector2(mill.x, mill.z) - (h.m as Vector2)
			QA.look(m, mill, rad_to_deg(atan2(off.x, off.y)) + 20.0, -18.0, 6.5, 50.0)
			await _snap(name + "-mill")
			print("Press: picture")
	m.get_tree().quit()


## Why so little stands at a front: its bays, how near the lane is, and what is in the way.
func _why(h: Dictionary) -> void:
	var w: Dictionary = f._wall(h, 0)
	var b: Array = f.presses()._bays(h, 0).map(func(q): return "%s@%.1f/%.1f" % [q.ground, q.u, q.w])
	var l := []
	for o in [0.1, 0.35, 0.65]:
		l.append("%.2f" % f.plots.lane_dist((w.p + w.q) * 0.5 + w.out * o))
	print("Press:   bays %s; lane %s (half %.1f)" % [b, l, f.plots.half_w])
