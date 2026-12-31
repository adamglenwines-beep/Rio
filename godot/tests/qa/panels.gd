extends RefCounted
## FIT1 (31 Dec 2026): every panel of the game is opened, one after the other, in a real town and a real window, and looked at by the rules of the screen:
##   - nothing of it runs off the screen, and no words are cut off;
##   - none of it lies under the tool bar or under another panel;
##   - the wheel over it never zooms the world, and scrolls it when there is more of it than is shown;
##   - the tool bar and the buttons over it stay where they are when a line of help comes or gets longer;
##   - the town's name and the boats' numbers in the top bar open the town's panel and the dock window, by real clicks.
##   godot --path godot --resolution 1600x900 -- --play --plotdraw --askplots --qasave=<slot> --qa=res://tests/qa/panels.gd [--out=<dir>] [--only=<part of a name>] [--part=menus,cards,tools,doors] [--pics=all]
## Pictures: of what is wrong, or of all with --pics=all. It saves nothing. Run it at 1920x1061 too (his window).
const QA := preload("res://tests/qa/qa.gd")
const LONG := "The wall of the terrace by the upper spring cannot be made any longer here, because a lane, two houses and the old chapel stand in its way; make it on the other side of the lane, or take the lane away first, and then draw the wall anew from its lower end."
var m
var f
var ui: GameUI
var faults := {}                      # what is wrong -> where it was seen first
var looked := 0
var parts := 0


func ok(yes: bool, what: String) -> void:
	print("Panels: %s %s" % ["ok:  " if yes else "WRONG:", what])
	if not yes:
		faults[what] = true


func frames(n: int) -> void:
	for i in n:
		await m.get_tree().process_frame


func view() -> Rect2:
	return m.get_viewport().get_visible_rect()


func move(at: Vector2) -> void:
	var e := InputEventMouseMotion.new()
	e.position = m.get_viewport().get_final_transform() * at
	e.global_position = e.position
	Input.parse_input_event(e)
	await frames(2)


func press(at: Vector2, button := MOUSE_BUTTON_LEFT) -> void:
	for down in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = button
		e.pressed = down
		e.position = m.get_viewport().get_final_transform() * at
		e.global_position = e.position
		Input.parse_input_event(e)
		await frames(1 if button != MOUSE_BUTTON_LEFT else 2)


## The solid things on the screen, back to front: [{"c": Control, "z": layer}]. Boxes that draw nothing are looked through.
func solid() -> Array:
	var layers := []
	for n in m.find_children("*", "CanvasLayer", true, false):
		if n.visible:
			layers.append(n)
	layers.sort_custom(func(a, b): return a.layer < b.layer)
	var out := []
	for l in layers:
		for c in l.get_children():
			_solid(c, l, out)
	for i in range(out.size() - 1, -1, -1):                       # (what lies behind a screen that dims the game is not looked at)
		if _dims(out[i].c):
			return out.slice(i)
	return out


func _dims(c: Control) -> bool:
	var p: Node = c
	while p is Control:
		if p.mouse_filter == Control.MOUSE_FILTER_STOP and p.get_global_rect().grow(1.0).encloses(view()):
			return true
		p = p.get_parent()
	return false


func _solid(n: Node, l: CanvasLayer, out: Array) -> void:
	var c := n as Control
	if c == null or not c.visible or c.modulate.a < 0.05:
		return
	if c is PanelContainer or c is Panel or c is BaseButton or c is Label or c is ScrollContainer or c is ColorRect or c is TextureRect:
		if c.size.x > 0.5 and c.size.y > 0.5:
			out.append({"c": c, "l": l})
		return
	for ch in c.get_children():
		_solid(ch, l, out)


func title(c: Control) -> String:
	return str(ui.get_path_to(c)) if ui.is_ancestor_of(c) else str(m.get_path_to(c))


## The part of a control one can see: cut by the lists it lies in.
func seen(c: Control) -> Rect2:
	var r := c.get_global_rect()
	var p := c.get_parent()
	while p is Control:
		if p is ScrollContainer or (p as Control).clip_contents:
			r = r.intersection((p as Control).get_global_rect())
			if r.size.x <= 0.0 or r.size.y <= 0.0:
				return Rect2()
		p = p.get_parent()
	return r


## Words and buttons of a panel.
func said(c: Control) -> Array:
	var out := []
	for w in [c] + c.find_children("*", "Control", true, false):
		if (w is Label or w is BaseButton or w is LineEdit or w is Range) and w.is_visible_in_tree() and w.get_viewport() == ui.get_viewport():      # (Godot's own hint under the mouse is a window of its own)
			out.append(w)
	return out


func words(c: Control) -> String:
	var t = c.get("text")
	return str(t).replace("\n", " / ").left(50) if t != null and str(t) != "" else str(c.name)


## Things that belong over the town and may lie under a panel or run off with their house.
func over_town(c: Control) -> bool:
	return c is BaseButton or c is Label or c is TextureRect or (c.has_meta("over_town"))


func check(what: String) -> void:
	looked += 1
	var all := solid()
	var v := view()
	var bad := []
	for e in all:
		var c: Control = e.c
		if over_town(c) or c is ColorRect:
			continue
		var r := c.get_global_rect()
		if not v.grow(0.6).encloses(r):
			bad.append("off the screen: %s %s" % [title(c), r])
		for w in said(c):
			parts += 1
			var q := seen(w)
			if q.size.x <= 0.0 or q.size.y <= 0.0:
				continue
			if not v.grow(0.6).encloses(q):
				bad.append("off the screen: '%s' in %s %s" % [words(w), title(c), q])
			elif not r.grow(0.6).encloses(q):
				bad.append("sticks out of its panel: '%s' in %s %s" % [words(w), title(c), q])
			if (w is Label or w is Button) and w.get_minimum_size().x > w.size.x + 0.6:
				bad.append("words cut off: '%s' in %s" % [words(w), title(c)])
	for i in all.size():                                     # (what is drawn later lies over what is drawn earlier)
		var a: Control = all[i].c
		if over_town(a) or a is ColorRect:
			continue
		for j in range(i + 1, all.size()):
			var b: Control = all[j].c
			if over_town(b) or b is ColorRect or b == ui.hover_panel:
				continue
			var x := a.get_global_rect().intersection(b.get_global_rect().grow(-1.0))
			if x.size.x <= 1.0 or x.size.y <= 1.0:
				continue
			for w in said(a):
				if seen(w).intersects(x):
					bad.append("%s lies under %s (%s, '%s')" % [title(a), title(b), x, words(w)])
					break
	for b in bad:
		print("Panels: WRONG: %s: %s" % [what, b])
		var short: String = b.get_slice(" (", 0) if b.contains("lies under") else b.get_slice(" [P", 0)
		if not faults.has(short):
			faults[short] = what
	if QA.arg("out") != "" and (not bad.is_empty() or QA.arg("pics") == "all"):
		m.get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [QA.arg("out"), what.replace(" ", "-").replace("/", "-").replace(":", "")], 0.8)


## The wheel over a panel: the world stays, and what is longer than its window moves.
func wheel(what: String, c: Control) -> void:
	if c == null or not c.is_visible_in_tree():
		return
	var r := c.get_global_rect().intersection(view())
	var lists := []
	for s in ([c] if c is ScrollContainer else []) + c.find_children("*", "ScrollContainer", true, false):
		if s.is_visible_in_tree() and s.get_v_scroll_bar().visible and s.get_v_scroll_bar().max_value > s.get_v_scroll_bar().page + 1.0:
			lists.append(s)
	var spots := [r.position + Vector2(r.size.x * 0.5, 5.0), r.get_center(), r.end - Vector2(6, 6)]
	for s in lists:
		spots.append(s.get_global_rect().get_center())
	var zoomed := false
	for at in spots:
		await move(at)
		for k in [MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_UP]:
			var was: float = m.cam.dist
			await press(at, k)
			zoomed = zoomed or not is_equal_approx(was, m.cam.dist)
	for s in lists:
		print("Panels:       %s: %s is %d high and shows %d (%s)" % [what, title(s), s.get_v_scroll_bar().max_value, s.get_v_scroll_bar().page, s.get("room")])
	if zoomed:
		print("Panels: WRONG: %s: the wheel over it zooms the world" % what)
		faults["the wheel over it zooms the world: " + what] = what
	for s in lists:
		s.scroll_vertical = 0
		await frames(2)
		await move(s.get_global_rect().get_center())
		for i in 3:
			await press(s.get_global_rect().get_center(), MOUSE_BUTTON_WHEEL_DOWN)
		if s.scroll_vertical <= 0:
			print("Panels: WRONG: %s: the wheel does not scroll %s" % [what, title(s)])
			faults["the wheel does not scroll it: " + what] = what
		s.scroll_vertical = 0
	await move(Vector2(view().size.x * 0.5, 200.0))


func wants(what: String) -> bool:
	return QA.arg("only") == "" or what.contains(QA.arg("only"))


## One panel: open it, look, turn the wheel over it, close it.
func one(what: String, open: Callable, panel: Callable, close: Callable) -> void:
	if not wants(what):
		return
	await open.call()
	await frames(6)
	var c = panel.call()
	if c == null or not (c as Control).is_visible_in_tree():
		pass
	else:
		check(what)
		await wheel(what, c)
	await close.call()
	await frames(3)


func popup() -> Control:
	return f.picker


func run(main) -> void:
	m = main
	f = m.field
	ui = f.game_ui
	Play.cfg["autosave"] = false
	Growth.speed = "paused"
	await frames(6)
	f.finish_steps()
	await frames(40)
	print("Panels: the window is %s, %s points" % [DisplayServer.window_get_size(), view().size])
	m.get_viewport().disable_3d = QA.arg("pics") != "all"     # (the town itself is not looked at here: without it the check takes a third of the time)
	var part := QA.arg("part")
	if part == "" or "menus" in part.split(","):
		await one("the game as it stands", func(): pass, func(): return ui.goal_card, func(): pass)
		await _bar()
		await _menus()
	if part == "" or "cards" in part.split(","):
		await _popups()
	if part == "" or "tools" in part.split(","):
		await _tools()
	if part == "" or "doors" in part.split(","):
		await _clicks()
	print("Panels: %d looks, %d words and buttons, %d kinds of faults" % [looked, parts, faults.size()])
	for k in faults:
		print("Panels: FAULT: %s%s" % [k, "" if faults[k] is bool else "   [first: %s]" % faults[k]])
	print("Panels: %s" % ("PASS" if faults.is_empty() else "FAIL"))
	m.get_tree().quit(0 if faults.is_empty() else 1)


## The top bar's boxes, and the list "Cannot go on" with much on it.
func _bar() -> void:
	for id in ui.bar_items:
		if not (ui.bar_items[id] as Control).is_visible_in_tree():
			continue
		await one("bar " + str(id), func():
			await move((ui.bar_items[id] as Control).get_global_rect().get_center())
			await m.get_tree().create_timer(0.3).timeout, func(): return ui.hover_panel, func(): await move(Vector2(view().size.x * 0.5, 300.0)))
	await one("bar stuck, 30 lines", func():
		var F: Dictionary = ui.bar_facts.duplicate()
		var lines := []
		for i in 30:
			lines.append({"words": "%d. %s" % [i + 1, LONG.left(60 + (i * 37) % 120)], "at": Towns.book().at})
		F["stuck"] = lines
		ui.bar_facts = F
		ui._bar_set("stuck", "30", "", "short", "quiet", true)
		await frames(2)
		ui.hover_pin = true
		ui._hover_id = "stuck"
		ui._hover_shown = ""
		ui._hover_t = 1.0
		ui._bar_hover(0.1), func(): return ui.hover_panel, func():
		ui.hover_pin = false
		ui._tick = 1.0)


func _menus() -> void:
	await one("menu", ui.open_menu, func(): return ui.menu, func(): pass)
	await one("menu, credits", func(): (ui.menu.find_child("CreditsButton", true, false) as Button).pressed.emit(), func(): return ui.get_node("Credits"), func(): ui.menu.visible = false)
	await one("graphics", func(): ui.graphics_page.open(), func(): return ui.graphics_page, func(): ui.graphics_page.visible = false)
	await one("map layers", func():
		ui.map_panel.visible = true
		ui._track_fill(), func(): return ui.map_panel, func(): ui.map_panel.visible = false)
	for i in ui.test_tabs.get_tab_count() if ui.test_tabs != null else 0:
		await one("test tools %d" % i, func():
			ui.set_test(true)
			ui.test_tabs.current_tab = i, func(): return ui.test_window, func(): ui.set_test(false))
	for g in ["fish", "wood", "coin", "clothing", "oil"]:
		await one("production " + g, func(): ui.production.open(g), func(): return ui.production.get_child(0), func(): ui.production.close())
	await one("chain", func():
		ui.production.open("fish")
		ui.production.close()
		ui.chain.open("fish", [Towns.active]), func(): return ui.chain, func(): ui.chain.visible = false)
	await one("town book", func(): ui.book.open(), func(): return _first(ui.book), func(): ui.book.close())
	await one("new game", func(): StartScreen.open(ui), func(): return _first(m.find_children("*", "CanvasLayer", true, false).filter(func(l): return l is StartScreen)[-1]), func(): _away(func(l): return l is StartScreen))
	await one("a question", func(): AskBox.open(ui, "Load this game?", LONG, [{"words": "Save first"}, {"words": "Load"}, {"words": "Go back"}], func(_i): pass), func(): return _first(m.find_children("*", "CanvasLayer", true, false).filter(func(l): return l is AskBox)[-1]), func(): _away(func(l): return l is AskBox))
	await one("light sliders", func():
		var l = m.find_child("LightSliders", true, false)
		if l != null:
			l.open(), func():
		var l = m.find_child("LightSliders", true, false)
		return l.panel if l != null else null, func():
		var l = m.find_child("LightSliders", true, false)
		if l != null:
			l.close())
	for t in [["a short message", "Saved."], ["a long message", LONG], ["a very long message", LONG + " " + LONG]]:
		await one(t[0], func():
			ui.toast(t[1])
			await frames(4)
			check(t[0]), func(): return null, func(): ui._toast_t = 0.01)      # (the wheel goes through it: it lets every click pass)


func _away(which: Callable) -> void:
	for l in m.find_children("*", "CanvasLayer", true, false).filter(which):
		l.queue_free()


func _first(n) -> Control:
	if n is PanelContainer:
		return n
	for c in n.find_children("*", "PanelContainer", true, false) if n != null else []:
		if c.is_visible_in_tree():
			return c
	return null


## The cards of houses, buildings, gardens and terraces: one of each kind.
func _popups() -> void:
	var had := {}
	for s in f.services.duplicate():
		var k := str(s.kind) + (" site" if s.has("site") else "")
		if had.has(k):
			continue
		had[k] = true
		var tabs := [0]
		if Towns.is_well(str(s.kind)):
			tabs = [0, 1, 2]
		elif f.is_dock_card(s):
			tabs = ["boats", "routes", "found"]
		for t in tabs:
			await one("card %s %s" % [k, str(t)], func():
				if t is String:
					f.dock_tab = t
				else:
					f.well_tab = t
				f._fill_service_popup(s), popup, func():
				f.well_tab = 0
				f.close_picker())
	had = {}
	for h in f.plots.houses:
		if str(h.kind) == "annex" or not h.has("pid"):
			continue
		var k := "%s %d" % [str(h.get("use", "home")), int(h.get("level", 1))]
		if had.has(k):
			continue
		had[k] = true
		await one("house " + k, func():
			f.picked = h.m
			f._fill_picker(), popup, func(): f.close_picker())
	for w in Terraces.walls.slice(0, 2):
		await one("terrace", func(): f.open_terrace(w), popup, func(): f.close_picker())
	for g in Gardens.list.slice(0, 1):
		await one("garden", func(): f.open_garden(g), popup, func(): f.close_picker())
	for who in ["porters", "mules"]:
		await one("carrier " + who, func(): f.open_carrier(Towns.active, who), popup, func(): f.close_picker())


func bar_at() -> Dictionary:
	var out := {}
	for id in ui.tool_buttons:
		if (ui.tool_buttons[id] as Control).visible:
			out["tool " + str(id)] = (ui.tool_buttons[id] as Control).get_global_rect().position
	for box in [ui.strip_cards, ui.strip_box]:
		for b in box.find_children("*", "Button", true, false):
			if b.is_visible_in_tree():
				out["%s %s" % [b.name, words(b)]] = b.get_global_rect().position
	return out


## Every tool, every group of the Build menu, everything one can place: with no help, one line and four lines of it nothing moves.
func _tools() -> void:
	var things := []
	for t in ["select"] + ui.tool_buttons.keys():
		if str(t) not in ["production", "boxes"]:
			things.append(["tool " + str(t), func(): f.set_tool(str(t))])
	for g in ui.build_groups():
		things.append(["build, group " + str(g.id), func():
			f.set_tool("place")
			ui.build_group = str(g.id)
			ui.cards_open = true])
		for k in g.kinds:
			things.append(["build " + str(k), func():
				f.place_kind = str(k)
				f.set_tool("place")
				ui.build_group = str(g.id)
				ui.cards_open = false])
	things.append(["decoration", func(): f.set_tool("decor")])
	for t in things:
		if not wants(t[0]):
			continue
		(t[1] as Callable).call()
		f.note = ""
		ui.update()
		await frames(4)
		check(t[0])
		var was := bar_at()
		for note in ["One line of help.", "One.\nTwo.\nThree.\nFour."]:
			f.note = note
			ui._fill_strip()
			await frames(3)
			var now := bar_at()
			for k in was:
				if now.has(k) and not (now[k] as Vector2).is_equal_approx(was[k]):
					print("Panels: WRONG: %s: '%s' moves by %s when help comes" % [t[0], k, now[k] - was[k]])
					faults["buttons move when help comes: " + t[0]] = t[0]
					break
		check(t[0] + ", with help")
		await wheel(t[0], ui.strip)
		await wheel(t[0] + " (bar)", ui.tool_bar)
		f.note = ""
	f.set_tool("select")
	ui.cards_open = false
	ui.update()
	await frames(4)


## The two doors, by real clicks; and the wheel when a panel opens under a mouse that lies still.
func _clicks() -> void:
	if not wants("doors"):
		return
	var still := Vector2(1000, 400)
	await move(still)
	for t in [["the Menu", ui.open_menu, func(): ui.menu.visible = false], ["the production screen", func(): ui.production.open("fish"), func(): ui.production.close()]]:
		await (t[1] as Callable).call()
		await frames(4)
		var was: float = m.cam.dist
		for i in 2:
			await press(still, MOUSE_BUTTON_WHEEL_DOWN)
		ok(is_equal_approx(was, m.cam.dist), "%s opens under a mouse that lies still: the wheel does not zoom the world" % t[0])
		(t[2] as Callable).call()
		await frames(3)
	var far: float = m.cam.dist
	await press(still, MOUSE_BUTTON_WHEEL_DOWN)
	ok(not is_equal_approx(far, m.cam.dist), "over the open world it still zooms")
	var t0 := Time.get_ticks_usec()
	for i in 200:
		ui._fit_panels()
		ui.covered(ui.goal_card)
		ui.covered(ui.tool_bar)
	print("Panels: what FIT1 looks after in each picture takes %.3f ms" % ((Time.get_ticks_usec() - t0) / 200000.0))
	var b: Control = ui.town_btn
	await move(b.get_global_rect().position + Vector2(40, 12))
	await press(b.get_global_rect().position + Vector2(40, 12))
	await frames(6)
	ok(f.picker.visible and f.picker_box.find_child("WellCard", true, false) != null, "a click on the town's name opens the town's panel")
	check("doors: the town's panel")
	await wheel("doors: the town's panel", f.picker)
	await press(b.get_global_rect().position + Vector2(40, 12))
	await frames(4)
	ok(not f.picker.visible, "another click closes it")
	ok(ui.town_btn.get_theme_font("font").get_string_size(ui.town_btn.text, HORIZONTAL_ALIGNMENT_LEFT, -1, ui.town_btn.get_theme_font_size("font_size")).x <= ui.town_btn.size.x, "all of '%s' can be read" % ui.town_btn.text)
	if Towns.ids().size() > 1:
		var here := Towns.active
		ok(ui.next_btn.is_visible_in_tree() and view().encloses(ui.map_btn.get_global_rect()), "with more towns than one there is an arrow beside the name, and the bar still fits")
		await press(ui.next_btn.get_global_rect().get_center())
		await frames(20)
		ok(Towns.active != here, "a click on the arrow goes to the next town")
		await press(b.get_global_rect().position + Vector2(40, 12))
		await frames(4)
		await press(ui.next_btn.get_global_rect().get_center())
		await frames(20)
		var card = f.picker_box.find_child("WellCard", true, false)
		ok(f.picker.visible and card != null and card.find_children("*", "Label", true, false).any(func(l): return str(l.text) == str(Towns.book().name)), "with the panel open the arrow shows the next town's panel: %s" % Towns.book().name)
		f.close_picker()
		f.show_town(here, true)
		await frames(20)
	else:
		ok(not ui.next_btn.visible, "with one town there is no arrow")
	for kind in TownBar.cfg.boats:
		var bb: Control = ui.bar_items[kind]
		if not bb.is_visible_in_tree():
			continue
		await move(bb.get_global_rect().get_center())
		await press(bb.get_global_rect().get_center())
		await frames(6)
		ok(f.picker.visible and f.picker_box.find_child("DockCard", true, false) != null, "a click on the number of boats (%s) opens the dock window" % kind)
		f.close_picker()
		await frames(3)
