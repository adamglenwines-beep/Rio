extends "res://tests/play/play_test.gd"
## The top bar, the build bar, house cards and clicks on the screen.


## Check of the drawing tool without a person at the mouse (`-- --plots --clicktest`): sends
## pretend mouse clicks at chosen spots on the ground and prints what the field made of them.
func _click_test() -> void:
	_testing = true
	for i in 4:
		await game.get_tree().process_frame
	var click := func(world: Vector2, button := MOUSE_BUTTON_LEFT, double := false, drag := Vector2.ZERO) -> void:
		var pos := game.cam.unproject_position(Vector3(world.x, 0, world.y))
		var mv := InputEventMouseMotion.new()
		mv.position = pos
		Input.parse_input_event(mv)
		for pressed in [true, false]:
			var e := InputEventMouseButton.new()
			e.button_index = button
			e.pressed = pressed
			e.double_click = double and pressed
			e.position = pos if pressed else pos + drag
			Input.parse_input_event(e)
			await game.get_tree().process_frame
	var key := func(code: Key) -> void:
		var e := InputEventKey.new()
		e.keycode = code
		e.pressed = true
		Input.parse_input_event(e)
		await game.get_tree().process_frame
	var say := func(what: String) -> void:
		print("Click test: ", what, " -> drawing ", game.field.drawing.size(), " points; ", game.field.plots.summary())
	game.field.plots.clear()
	game.field.refresh()
	for q in [Vector2(-30, 10), Vector2(-10, 0), Vector2(15, 8)]:
		await click.call(q)
	await say.call("three clicks")
	await click.call(Vector2(30, 30), MOUSE_BUTTON_LEFT, false, Vector2(80, 0))
	await say.call("a drag (should add nothing)")
	await key.call(KEY_BACKSPACE)
	await say.call("Backspace (should leave two points)")
	await click.call(Vector2(20, 6))
	await click.call(Vector2(20, 6), MOUSE_BUTTON_LEFT, true)
	await say.call("a click, then a double-click (should finish: 1 path)")
	await click.call(Vector2(-10.5, 0.5))
	await click.call(Vector2(-14, -20))
	await click.call(Vector2(4, -28), MOUSE_BUTTON_RIGHT)
	await say.call("branch off the lane, right-click to finish (2 paths)")
	for q in [Vector2(-60, -10), Vector2(-40, -10), Vector2(-40, -30), Vector2(-60, -30), Vector2(-59.5, -10.5)]:
		await click.call(q)
	await say.call("four clicks and back to the first (3 paths, 1 closed block)")
	await click.call(Vector2(-14, -20))
	await click.call(Vector2(-40, -24))
	await key.call(KEY_ESCAPE)
	await say.call("two clicks then Esc (still 3 paths)")
	game.field.set_tool("delete")
	await click.call(Vector2(-50, -9.5))
	await say.call("delete the loop (2 paths, no block)")
	game.field.set_tool("use")                                  # the function tool: a click opens the picker (v1.57), then each line is chosen
	var hh: Dictionary = game.field.plots.houses[0]
	var spot: Vector2 = hh.c
	await click.call(spot)
	print("Click test: function tool, a click on the house at ", spot, " -> picker ", "open" if game.field.picker.visible else "CLOSED", " with ", game.field.picker_box.get_child_count() - 2, " functions; house picked: ", game.field.picked_house() != null)
	for use in ["shop", "workshop", "home"]:
		var why: String = game.field.choose_function(use)
		var now = game.field.picked_house()
		var marked := ""
		for c in game.field.picker_box.get_children():
			if c is Button and "chosen" in (c as Button).text:
				marked = (c as Button).text.strip_edges()
		print("Click test: picker, choose ", use, " -> ", now.use if now != null else "?", "; ", game.field.note.replace("\n", " "), " ", why, " picker marks: ", marked, " (choices: ", Uses.choices.size(), ")")
	await key.call(KEY_ESCAPE)
	print("Click test: Esc -> picker ", "open" if game.field.picker.visible else "closed")
	game.field.set_tool("draw")
	_testing = false
	if not "--shots" in " ".join(OS.get_cmdline_user_args()):
		game.get_tree().quit()


## Overnight 9: open a house's card with a click on the house, as the mouse does.
func _open_house(h: Dictionary) -> void:
	game.field.set_tool("select")
	game.cam.set_view({"target": Vector3((h.m as Vector2).x, float(h.get("floor_y", 0.0)) + 4.0, (h.m as Vector2).y), "yaw": 30.0, "pitch": -40.0, "dist": 30.0, "fov": 50.0})
	for fr in 5:
		await game.get_tree().process_frame
	var c3 := game.get_viewport().get_camera_3d()
	var sp := c3.unproject_position(Vector3((h.c as Vector2).x, float(h.get("floor_y", 0.0)) + 3.0, (h.c as Vector2).y))
	for pressed in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.position = sp
		ev.pressed = pressed
		game.field._unhandled_input(ev)
	for fr in 3:
		await game.get_tree().process_frame


func _card_node(nm: String) -> Node:
	return game.field.picker_box.find_child(nm, true, false)


## Overnight 9, --housecard[=folder]: the house with the most families: its card shows one level badge,
## a need row per need of the top family, the banner, three tabs that switch by click, the card on the
## screen with no cut text; then a ready house: Upgrade is pressed by a click and the house moves up
## one level. Pictures of each tab go to the folder, if given.
func _house_card_test(shots: String) -> void:
	var view := Vector2(DisplayServer.window_get_size())      # the window; the interface is laid out at 1600x900 and scaled to it
	var best = null
	var bn := -1
	for hq in game.field.plots.houses:
		var n: int = game.field.fam_by_house.get(game.field.house_id(hq), []).size()
		if str(hq.get("kind", "")) != "annex" and int(hq.get("town", 0)) == 0 and n > bn:
			best = hq
			bn = n
	var faults := []
	if best == null:
		print("House card test: FAIL: no house")
		return
	for hq in game.field.plots.houses:                           # HC1: the facts behind the new card, for one fishing house (or the fullest house)
		if str(hq.get("use", "")) == "fishing" and str(hq.get("kind", "")) != "annex" and int(hq.get("town", 0)) == 0:
			print("HOUSE FACTS (fishing house %s): %s" % [game.field.house_id(hq), JSON.stringify(game.field.card_facts(hq), " ")])
			break
	var facts: Dictionary = game.field.card_facts(best)
	print("HOUSE FACTS (house %s): %d need rows, tax %s, %d people, walks %s, upgrade line '%s', gives '%s'" % [game.field.house_id(best), facts.needs.size(), str(facts.tax.words), int(facts.people.n),
		str((facts.walks as Array).map(func(w): return "%s %s" % [str(w.key), str(w.words)])), str(facts.upgrade.get("line", "")), str(facts.upgrade.get("gives", ""))])
	if facts.needs.is_empty() or (facts.walks as Array).is_empty():
		faults.append("the card's facts are empty")
	await _open_house(best)
	var hid: String = game.field.house_id(best)
	if not picked_ok(game.field, hid):
		faults.append("the click did not open the card")
	var lv := int(game.field.households.house_level_of(hid))
	if HouseCard.is_new():                                  # house card run HC2: the new card, checked against its facts
		await _house_card_new_test(shots, best, faults, view)
		print("House card test at %dx%d: %s: new card, house %s, level %d%s" % [int(view.x), int(view.y), "PASS" if faults.is_empty() else "FAIL", hid, lv, "" if faults.is_empty() else " | " + "; ".join(faults)])
		return
	var badge := _card_node("LevelBadge") as Label
	if badge == null or badge.text.strip_edges() != "L%d" % lv:
		faults.append("badge %s, level %d" % [badge.text if badge else "missing", lv])
	var fams: Array = game.field.fam_by_house.get(hid, [])
	var topf: Dictionary = fams[0]
	for fm in fams:
		if int(fm.floor) < int(topf.floor):
			topf = fm
	var rows := 0
	for nd in game.field.picker_box.find_children("Need_*", "", true, false):
		rows += 1
	var missing_lower := 0
	for fm in fams:
		if int(fm.floor) != int(topf.floor):
			for nd in fm.needs:
				missing_lower += 0 if bool(fm.needs[nd].met) else 1
	if rows != topf.needs.size() + missing_lower:
		faults.append("%d need rows, want %d" % [rows, topf.needs.size() + missing_lower])
	if _card_node("Banner") == null:
		faults.append("no banner")
	var ub := _card_node("UpgradeHouse") as Button
	if lv < Households.top_level() and (ub == null or ub.disabled == Upgrades.ready.has(hid)):
		faults.append("Upgrade button state")
	await game.get_tree().process_frame
	var f0: int = game.field.game_ui.check(game.field.picker)
	if f0 > 0:
		faults.append("%d on-screen faults on the needs tab" % f0)
	if shots != "":
		DirAccess.make_dir_recursive_absolute(shots)
		game.get_viewport().get_texture().get_image().save_png(shots + "/card_%dx%d_needs.png" % [int(view.x), int(view.y)])
	for t in [1, 2, 0]:
		var tb := _card_node("Tab%d" % t) as Button
		if tb == null:
			faults.append("no tab %d" % t)
			continue
		await _click_control(tb)
		await game.get_tree().process_frame
		if game.field.card_tab != t:
			faults.append("tab %d did not open" % t)
		if t == 2 and _card_node("FunctionGrid") == null:
			faults.append("no functions on the function tab")
		var ft: int = game.field.game_ui.check(game.field.picker)
		if ft > 0:
			faults.append("%d on-screen faults on tab %d" % [ft, t])
		if shots != "" and t != 0:
			game.get_viewport().get_texture().get_image().save_png(shots + "/card_%dx%d_%s.png" % [int(view.x), int(view.y), ["needs", "families", "function"][t]])
	var res := "house %s, level %d, %d families, %d need rows" % [hid, lv, fams.size(), rows]
	var ids: Array = game.field.ready_houses(0)                  # a ready house: Upgrade, by a click
	if not ids.is_empty() and not Upgrades.auto:
		var rid := str(ids[0])
		var rh = null
		for hq in game.field.plots.houses:
			if game.field.house_id(hq) == rid:
				rh = hq
		var b0 := Towns.book(0)
		b0.purse = int(b0.purse) + 500
		for g in ["stone", "wood", "lime", "tiles", "clay"]:
			b0.stock[g] = int(b0.stock.get(g, 0)) + 50
		await _open_house(rh)
		var rl := int(game.field.households.house_level_of(rid))
		var rb := _card_node("UpgradeHouse") as Button
		if rb == null or rb.disabled:
			faults.append("ready house %s: Upgrade missing or locked" % rid)
		else:
			if shots != "":
				game.get_viewport().get_texture().get_image().save_png(shots + "/card_%dx%d_ready.png" % [int(view.x), int(view.y)])
			await _click_control(rb)
			await game.get_tree().process_frame
			var rl2 := int(game.field.households.house_level_of(rid))
			if rl2 != rl + 1:
				faults.append("ready house %s: level %d after Upgrade, was %d" % [rid, rl2, rl])
			res += "; ready house %s moved %d -> %d by a click" % [rid, rl, rl2]
	else:
		res += "; no ready house to upgrade"
	print("House card test at %dx%d: %s: %s%s" % [int(view.x), int(view.y), "PASS" if faults.is_empty() else "FAIL", res, "" if faults.is_empty() else " | " + "; ".join(faults)])


## House card run HC2: the new card of `best` (already open), part by part against its facts; then a level 1 fishing
## house for the picture beside the mockup; the tabs; the card inside the screen and off the house.
func _house_card_new_test(shots: String, best: Dictionary, faults: Array, view: Vector2) -> void:
	var tag := "%dx%d" % [int(view.x), int(view.y)]
	if shots != "":
		DirAccess.make_dir_recursive_absolute(shots)
	var list := [best]
	for hq in game.field.plots.houses:
		if str(hq.get("use", "")) == "fishing" and str(hq.get("kind", "")) != "annex" and int(hq.get("town", 0)) == 0 and int(game.field.households.house_level_of(game.field.house_id(hq))) == 1:
			list.append(hq)
			break
	for hq in game.field.plots.houses:
		if str(hq.get("use", "")) == "lemon_grower" and str(hq.get("kind", "")) != "annex":
			list.append(hq)
			break
	for k in list.size():
		var hq: Dictionary = list[k]
		game.field.close_picker()
		await _open_house(hq)
		for fr in 4:
			await game.get_tree().process_frame
		var hid: String = game.field.house_id(hq)
		var who := "%s %s" % [str(hq.get("use", "home")), hid]
		if not picked_ok(game.field, hid) and k > 0:               # something stands in front of it: opened without the click
			game.field.picked = hq.m
			game.field._fill_picker()
			for fr in 4:
				await game.get_tree().process_frame
		if not picked_ok(game.field, hid):
			if k == 0:
				faults.append("%s: the click did not open the card" % who)
			else:
				print("HC card: %s: the test's click missed it (something stands in front); left out" % who)
			continue
		var F: Dictionary = game.field.card_facts(hq)
		var title := _card_node("CardTitle") as Label
		var lvl := _card_node("LevelOf") as Label
		if title == null or title.text != str(F.title) or lvl == null or lvl.text != str(F.level_words):
			faults.append("%s: header '%s' / '%s'" % [who, title.text if title else "missing", lvl.text if lvl else "missing"])
		var rows := game.field.picker_box.find_children("Need_*", "", true, false)
		if rows.size() != (F.needs as Array).size():
			faults.append("%s: %d need rows, the facts have %d" % [who, rows.size(), (F.needs as Array).size()])
		for i in mini(rows.size(), (F.needs as Array).size()):
			if str(rows[i].get_meta("mark", "")) != str(F.needs[i].mark) or str(rows[i].get_meta("hover", "")) == "":
				faults.append("%s: row %s mark or hover" % [who, str(F.needs[i].need)])
		for part in ["HousePicture", "Tax", "Population", "Key", "NeedsTable"]:
			if _card_node(part) == null:
				faults.append("%s: no %s" % [who, part])
		for w in F.walks:
			if _card_node("Walk_" + str(w.key)) == null:
				faults.append("%s: no walk tile %s" % [who, str(w.key)])
		var U: Dictionary = F.upgrade
		if not bool(U.at_top) and (F.works as Dictionary).is_empty():
			var ub := _card_node("UpgradeHouse") as Button
			if ub == null or ub.disabled != bool(U.blocked):
				faults.append("%s: Upgrade button %s, blocked %s" % [who, "missing" if ub == null else str(ub.disabled), str(U.blocked)])
			if bool(U.blocked) and _card_node("Blocked") == null:
				faults.append("%s: blocked, but no line says why" % who)
			for c in U.costs:
				var ct := _card_node("Cost_" + str(c.key))
				if ct == null or bool(ct.get_meta("ok", true)) != bool(c.ok):
					faults.append("%s: cost tile %s" % [who, str(c.key)])
			if _card_node("NextNeeds") == null or game.field.picker_box.find_children("Next_*", "", true, false).size() != (F.next.needs as Array).size():
				faults.append("%s: 'will also need' rows" % who)
		var f0: int = game.field.game_ui.check(game.field.picker)
		if f0 > 0:
			faults.append("%s: %d on-screen faults on the needs tab" % [who, f0])
		var pr: Rect2 = game.field.picker.get_global_rect()
		var scr := Rect2(Vector2.ZERO, game.field.get_viewport().get_visible_rect().size)
		if not scr.grow(1.0).encloses(pr):
			faults.append("%s: the card %s is not inside the screen %s" % [who, str(pr), str(scr.size)])
		var hp: Vector2 = game.cam.unproject_position(game.field.popup_at)
		if pr.has_point(hp):
			faults.append("%s: the card covers the house" % who)
		print("HC card %s: %s, %d rows, card %d x %d at %s" % [tag, who, rows.size(), int(pr.size.x), int(pr.size.y), str(pr.position.round())])
		if OS.get_cmdline_user_args().has("--cardwidths"):
			var st: Array = [game.field.picker_box]
			while not st.is_empty():
				var nd: Control = st.pop_back()
				if nd.get_combined_minimum_size().x > 500.0:
					print("  WIDE %s %s min %d" % [nd.name, nd.get_class(), int(nd.get_combined_minimum_size().x)])
					for ch in nd.get_children():
						if ch is Control:
							st.append(ch)
			print("  house on screen at %s, half %s" % [str(hp.round()), str(game.field.popup_half)])
		if shots != "":
			game.get_viewport().get_texture().get_image().save_png(shots + "/card_%s_needs_%d_%s.png" % [tag, k, str(hq.get("use", "home"))])
		if k == 1:                                            # HC3: the hover boxes (met, amber, not met) and an upgrade under way, pictured
			var stages := [["met", "water", {}],
				["amber", "food", {"new_time": true, "larder": {"places": 2, "filled": 0, "ate": "fish", "spare_gone": true, "hungry": false}}],
				["notmet", "", {}],
				["underway", "", {"works": {"rows": [{"name": "wood", "came": 4, "need": 10}, {"name": "stone", "came": 2, "need": 2}], "hours_left": 30, "words": "", "level": 2, "supplied": false}}]]
			for sg in stages:
				var hq2: Dictionary = hq
				if str(sg[0]) == "notmet":                          # a house with a need not met, if the town has one
					for h3 in game.field.plots.houses:
						if str(h3.get("kind", "")) != "annex" and int(h3.get("town", 0)) == 0 and (game.field.card_facts(h3).needs as Array).any(func(r): return str(r.mark) == "red"):
							hq2 = h3
							break
					game.field.close_picker()
					await _open_house(hq2)
				elif str(sg[0]) == "underway":
					game.field.close_picker()
					await _open_house(hq)
				HouseFacts.stage = sg[2]
				game.field._fill_picker()
				for fr in 3:
					await game.get_tree().process_frame
				if str(sg[0]) == "underway":
					(_card_node("CardBody") as ScrollContainer).scroll_vertical = 9999
					await game.get_tree().process_frame
				var F2: Dictionary = game.field.card_facts(hq2)
				var want := str(sg[1])
				var mk: String = {"met": "green", "amber": "amber", "notmet": "red"}.get(str(sg[0]), "")
				for r2 in F2.needs:
					if mk != "" and str(r2.mark) == mk and (want == "" or str(r2.need) == want):
						want = str(r2.need)
						break
				if str(sg[0]) == "underway":
					var tl := _card_node("TimeLeft") as Label
					var cm := _card_node("Came_wood")
					if tl == null or cm == null or (cm.find_children("*", "Label", true, false)[0] as Label).text != "Wood 4 of 10":
						faults.append("under way: no 'Wood 4 of 10' or no time left")
				else:
					var rw := _card_node("Need_" + want) as Control
					if rw == null or str(rw.get_meta("mark", "")) != str(mk):
						faults.append("hover %s: no %s row to point at" % [str(sg[0]), str(mk)])
					else:
						var mv := InputEventMouseMotion.new()
						mv.position = rw.get_global_rect().get_center()
						mv.global_position = mv.position
						game.get_viewport().push_input(mv, true)
						for fr in 3:
							await game.get_tree().process_frame
						var hv := _card_node("HoverBox") as Control
						if hv == null or not hv.visible or (hv.get_node("Words") as Label).text != str(rw.get_meta("hover", "")):
							faults.append("hover %s: the box did not open over the %s row" % [str(sg[0]), want])
						elif not Rect2(Vector2.ZERO, game.field.get_viewport().get_visible_rect().size).encloses(hv.get_global_rect()):
							faults.append("hover %s: the box is not inside the screen" % str(sg[0]))
						else:
							print("HC hover %s: %s: %s" % [str(sg[0]), want, (hv.get_node("Words") as Label).text])
				if shots != "":
					await game.get_tree().process_frame
					game.get_viewport().get_texture().get_image().save_png(shots + "/card_%s_hc3_%s.png" % [tag, str(sg[0])])
				var away := InputEventMouseMotion.new()
				away.position = Vector2(4, 4)
				away.global_position = away.position
				game.get_viewport().push_input(away, true)
				await game.get_tree().process_frame
			HouseFacts.stage = {}
			game.field.close_picker()
			await _open_house(hq)
			for fr in 3:
				await game.get_tree().process_frame
		if k >= 1:
			for t in [1, 2, 0]:
				var tb := _card_node("Tab%d" % t) as Button
				if tb == null:
					faults.append("no tab %d" % t)
					continue
				await _click_control(tb)
				await game.get_tree().process_frame
				if game.field.card_tab != t:
					faults.append("tab %d did not open" % t)
				if t == 2 and (_card_node("FunctionGrid") == null or _card_node("FunctionNow") == null):
					faults.append("no functions on the function tab")
				if t == 1 and game.field.picker_box.find_children("Family_*", "", true, false).size() != (game.field.fam_by_house.get(hid, []) as Array).size():
					faults.append("%s: the People tab has not one block for each family" % who)
				if t != 0:
					print("HC tab %d, %s: %s" % [t, who, JSON.stringify(game.field.card_tabs(hq).people if t == 1 else game.field.card_tabs(hq).function)])
				var ft: int = game.field.game_ui.check(game.field.picker)
				if ft > 0:
					faults.append("%s: %d on-screen faults on tab %d" % [who, ft, t])
				if shots != "" and t != 0:
					game.get_viewport().get_texture().get_image().save_png(shots + "/card_%s_%s_%s.png" % [tag, ["needs", "people", "function"][t], str(hq.get("use", "home"))])
	var ids: Array = game.field.ready_houses(0)                  # a ready house: Upgrade, by a click
	if not ids.is_empty() and not Upgrades.auto:
		var rid := str(ids[0])
		var rh = null
		for hq in game.field.plots.houses:
			if game.field.house_id(hq) == rid:
				rh = hq
		var b0 := Towns.book(0)
		b0.purse = int(b0.purse) + 500
		for g in ["stone", "wood", "lime", "tiles", "clay"]:
			b0.stock[g] = int(b0.stock.get(g, 0)) + 50
		await _open_house(rh)
		var rl := int(game.field.households.house_level_of(rid))
		var rb := _card_node("UpgradeHouse") as Button
		if rb == null or rb.disabled:
			faults.append("ready house %s: Upgrade missing or locked (%s)" % [rid, str(game.field.card_facts(rh).upgrade.get("line", ""))])
		else:
			if shots != "":
				game.get_viewport().get_texture().get_image().save_png(shots + "/card_%s_ready.png" % tag)
			await _click_control(rb)
			await game.get_tree().process_frame
			if int(game.field.households.house_level_of(rid)) != rl + 1 and not BuildingWorks.has(rid):
				faults.append("ready house %s: level %d after Upgrade, was %d, and no building works" % [rid, int(game.field.households.house_level_of(rid)), rl])
			print("HC card: ready house %s: Upgrade clicked, level %d -> %d, works %s" % [rid, rl, int(game.field.households.house_level_of(rid)), str(BuildingWorks.has(rid))])
			if shots != "":
				await game.get_tree().process_frame
				game.get_viewport().get_texture().get_image().save_png(shots + "/card_%s_after_upgrade.png" % tag)
	else:
		print("HC card: no ready house to upgrade")


## Overnight 1, --laddertest: did the click open the card of this house?
func picked_ok(f: PlotField, hid: String) -> bool:
	return f.picked != null and f.house_id(f.picked_house()) == hid if f.picked_house() != null else false


## F1 test: the food panel of the top bar opened by moving the mouse onto the food item, then each food's picture
## right-clicked: that food must be tracked; right-clicked again: nothing tracked. Input events only.
func _food_pick_test() -> void:
	for fr in 20:
		await game.get_tree().process_frame
	var ui = game.field.game_ui
	var item: Button = ui.bar_items.get("food", null)
	if item == null:
		print("F1 test: FAIL: no food item on the top bar")
		game.get_tree().quit()
		return
	var out := []
	var ok := true
	var at := item.get_global_rect().get_center()
	await _in_move(at)
	for fr in 40:
		await game.get_tree().process_frame
	var cells: Array = ui.hover_box.find_children("Food_*", "", true, false)
	var hint = ui.hover_box.find_child("FoodPickHint", true, false)
	out.append("panel open %s, %d foods in it, hint line %s" % [str(ui.hover_panel.visible), cells.size(), "'%s'" % hint.text if hint else "MISSING"])
	ok = ok and ui.hover_panel.visible and not cells.is_empty() and hint != null
	for cell in cells:
		var key := str(cell.name).trim_prefix("Food_")
		if not Track.can(key):
			out.append("%s: cannot be tracked (skipped)" % key)
			continue
		var c: Vector2 = (cell as Control).get_global_rect().get_center()
		await _in_move(c)
		await _in_click(c, MOUSE_BUTTON_RIGHT)
		var t1 := Track.good
		var marked := false
		var tm = cell.get_node_or_null("Tracked")
		marked = tm != null and tm.visible
		var banner: String = ui.track_banner.text if ui.track_banner and ui.track_banner.visible else ""
		await _in_click(c, MOUSE_BUTTON_RIGHT)
		var t2 := Track.good
		var still_open: bool = ui.hover_panel.visible
		out.append("%s: right-click tracks '%s' (marked %s, banner '%s'); again: '%s'; panel still open %s" % [key, t1, str(marked), banner, t2, str(still_open)])
		ok = ok and t1 == key and t2 == "" and marked and banner != ""
	print("F1 test: %s (input events only)\n  %s" % ["PASS" if ok else "FAIL", "\n  ".join(out)])
	game.get_tree().quit()


func _bar_peek() -> void:
	var bb: Dictionary = game.field.boat_book(Towns.active)
	bb.boats["tartana"] = 2
	bb.boats["leudo"] = 1
	game.field.upgrade_short[Towns.active] = "A house is ready for level 3, but the bigger home needs 2 lime."
	game.field.game_ui.update()
	for fr in 6:
		await game.get_tree().process_frame
	var faults: int = game.field.game_ui.check(game.field.game_ui.find_child("TopBar", true, false))
	var letters := 0
	for id in game.field.game_ui.bar_parts:
		if (game.field.game_ui.bar_parts[id].box as Node).find_child("StandIn", false, false) != null:
			letters += 1
	print("Bar peek: %d items, %d with letters for a picture, %d layout faults" % [game.field.game_ui.bar_parts.size(), letters, faults])
	await _bar_shot("bar-with-every-picture")
	game.get_tree().quit()


func _bar_shot(tag: String) -> void:
	for wa in OS.get_cmdline_user_args():
		if wa.begins_with("--barshots="):
			for i in 5:
				await game.get_tree().process_frame
			game.get_viewport().get_texture().get_image().save_png(wa.trim_prefix("--barshots=") + tag + ".png")


## Move the mouse onto a bar item and wait for its hover panel; returns its lines' words joined by " | ".
func _bar_hover(id: String) -> String:
	var gu: GameUI = game.field.game_ui
	await _in_move(Vector2(800, 450))
	for fr in 3:
		await game.get_tree().process_frame
	var b: Button = gu.bar_items[id]
	await _in_move(b.get_global_rect().get_center())
	await _in_move(b.get_global_rect().get_center() + Vector2(1, 0))
	for fr in 8:
		await game.get_tree().process_frame
	if not gu.hover_panel.visible:
		return ""
	var t := PackedStringArray()
	for c in gu.hover_box.get_children():
		t.append(str(c.get("text")))
	return " | ".join(t)


func _bar_num(id: String, part := "a") -> String:
	return str((game.field.game_ui.bar_parts[id][part] as Label).text)


## Plan T1 (v1.201): the new top bar in the whole scripted game, by input events. --barshots=<prefix>.
func _bar_test() -> void:
	if Engine.has_meta("bar_done"):
		return
	Engine.set_meta("bar_done", true)
	var out := PackedStringArray()
	var ok := true
	var gu: GameUI = game.field.game_ui
	game.field.set_tool("select")
	game.field.close_picker()
	game.field.show_town(0)
	gu.update()
	for fr in 6:
		await game.get_tree().process_frame
	var tid: int = Towns.active
	# 1. one row, nothing cut off, at each window size
	var bar: Control = gu.find_child("TopBar", true, false)
	for sz in [Vector2i(1600, 900), Vector2i(1280, 720), Vector2i(1908, 1000), Vector2i(1920, 1080)]:
		game.get_window().size = sz
		for fr in 10:
			await game.get_tree().process_frame
		gu.update()
		for fr in 4:
			await game.get_tree().process_frame
		var view := game.get_viewport().get_visible_rect().size
		var faults: int = gu.check(bar)
		var ys := {}
		var right_end := 0.0
		var shown := 0
		for id in gu.bar_items:
			var bi: Button = gu.bar_items[id]
			if bi.is_visible_in_tree():
				shown += 1
				ys[int(round(bi.global_position.y))] = true
				right_end = maxf(right_end, bi.get_global_rect().end.x)
				var bx: Control = gu.bar_parts[id].box if gu.bar_parts.has(id) else null
				if bx != null and bx.get_combined_minimum_size().x > bi.size.x + 0.5:
					faults += 1
		var spare_px: float = (gu.find_child("Left", true, false) as Control).size.x - (gu.find_child("Left", true, false) as HBoxContainer).get_combined_minimum_size().x \
			+ (gu.find_child("Right", true, false) as Control).size.x - (gu.find_child("Right", true, false) as HBoxContainer).get_combined_minimum_size().x
		var good: bool = faults == 0 and ys.size() == 1 and bar.size.y <= float(GameUI.cfg.sizes.bar_height) + 0.5 and (gu.map_btn as Control).get_global_rect().end.x <= view.x + 0.5 and spare_px > 40.0
		ok = ok and good and game.get_window().size == sz
		out.append("window %d x %d (laid out at %d x %d): %d items in %d row, bar %d high, %d faults, %d points to spare: %s" % [game.get_window().size.x, game.get_window().size.y, int(view.x), int(view.y), shown, ys.size(), int(bar.size.y), faults, int(spare_px), "fits" if good else "DOES NOT FIT"])
		await _bar_shot("size-%dx%d" % [sz.x, sz.y])
	game.get_window().size = Vector2i(1600, 900)
	for fr in 10:
		await game.get_tree().process_frame
	gu.update()
	# 2. the numbers against the town's real ones, counted here another way
	var sellers := {}
	for stl in game.field.trade.get("stalls", []):
		sellers[str(stl.seller)] = true
	var no_trade := 0
	for h in game.field.plots.houses:
		if h.kind != "annex" and str(h.get("use", "")) == "home" and int(h.get("town", 0)) == tid and not sellers.has(game.field.house_id(h)):
			no_trade += int(Play.homes.get(Play.plot_id(h), 0))
	var posts := 0
	for sv in game.field.services:
		if str(sv.kind) == "boatyard" and int(sv.get("town", 0)) == tid and not sv.has("site"):
			posts += 1
		if sv.has("outpost") and int(sv.outpost.home) == tid:
			posts += int(sv.outpost.get("workers", 0))
	var free_real: int = maxi(0, no_trade - mini(posts, no_trade))
	var g_fam: bool = _bar_num("families") == str(Play.families(tid)) and _bar_num("families", "b") == str(free_real)
	ok = ok and g_fam
	out.append("families: the bar says %s, free %s; counted here: %d families, %d with no trade less %d at a post = %d free: %s" % [_bar_num("families"), _bar_num("families", "b"), Play.families(tid), no_trade, posts, free_real, "match" if g_fam else "DIFFER"])
	var ct: Dictionary = Chain.carry_today(game.field, tid)
	var g_car: bool = _bar_num("porters") == str(int(ct.porters) - int(ct.busy_porters)) and _bar_num("porters", "b") == "/%d" % int(ct.porters) and _bar_num("mules") == str(int(ct.mules) - int(ct.busy_mules)) and _bar_num("mules", "b") == "/%d" % int(ct.mules)
	ok = ok and g_car
	out.append("carriers: the bar says porters %s%s, mules %s%s; today's carrying: %d of %d porters busy, %d of %d mules busy: %s" % [_bar_num("porters"), _bar_num("porters", "b"), _bar_num("mules"), _bar_num("mules", "b"), int(ct.busy_porters), int(ct.porters), int(ct.busy_mules), int(ct.mules), "match" if g_car else "DIFFER"])
	var owned: Dictionary = game.field.boat_book(tid).get("boats", {})
	var busy := {}
	for r in Routes.list:
		if int(r.from) == tid and not Routes.is_land(r):
			busy[str(r.boat)] = int(busy.get(str(r.boat), 0)) + 1
	for sv in game.field.services:
		if sv.has("outpost") and int(sv.outpost.home) == tid:
			busy[str(sv.outpost.boat)] = int(busy.get(str(sv.outpost.boat), 0)) + 1
	var away: Dictionary = Chart.boats_away(tid)
	for k in away:
		busy[k] = int(busy.get(k, 0)) + int(away[k])
	busy["gozzo"] = int(busy.get("gozzo", 0)) + int(game.field.trade_by.get(tid, {}).get("hulls_used", 0))
	var g_boat := true
	var boat_words := PackedStringArray()
	for kind in TownBar.cfg.boats:
		var bi2: Button = gu.bar_items[kind]
		var n_own := int(owned.get(kind, 0))
		if n_own <= 0:
			g_boat = g_boat and not bi2.visible
			boat_words.append("%s: none, left out" % kind)
		else:
			var fr_real: int = clampi(n_own - int(busy.get(kind, 0)), 0, n_own)
			g_boat = g_boat and bi2.visible and _bar_num(kind) == str(fr_real) and _bar_num(kind, "b") == "/%d" % n_own
			boat_words.append("%s: bar %s%s, counted %d free of %d" % [kind, _bar_num(kind), _bar_num(kind, "b"), fr_real, n_own])
	ok = ok and g_boat
	out.append("boats: %s: %s" % ["; ".join(boat_words), "match" if g_boat else "DIFFER"])
	# spare = held less promised: a house approved to move up promises its goods
	var bk := Towns.book(tid)
	var before := {}
	for g in TownBar.cfg.materials:
		before[g] = int(bk.stock.get(g, 0))
	var promised: Dictionary = game.field.bar_promised(tid)
	var g_sp := true
	var sp_words := PackedStringArray()
	for g in TownBar.cfg.materials:
		var want: int = int(before[g]) - int(promised.get(g, 0))
		g_sp = g_sp and _bar_num(g) == TownBar.short(want)
		sp_words.append("%s held %d promised %d bar %s" % [g, int(before[g]), int(promised.get(g, 0)), _bar_num(g)])
	ok = ok and g_sp
	out.append("building materials, spare = held less promised: %s: %s" % ["; ".join(sp_words), "match" if g_sp else "DIFFER"])
	var g_coin: bool = _bar_num("coin") == TownBar.short(int(bk.purse))
	ok = ok and g_coin
	out.append("coin: bar %s %s, purse %d: %s" % [_bar_num("coin"), _bar_num("coin", "b"), int(bk.purse), "match" if g_coin else "DIFFER"])
	# 3. each hover panel, opened by the mouse
	var reads := true
	for want in [["families", "Families"], ["room", "Families"], ["porters", "Porters:"], ["mules", "Mules:"], ["gozzo", "Gozzo:"], ["approval", "Approval"], ["water", "Water"], ["food", "Food"], ["fuel", "Fuel"], ["faith", "Faith"],
			["town", "level %d of" % int(bk.get("level", 1))], ["coin", "Coin"], ["stone", "Stone: held"], ["wood", "Wood: held"], ["lime", "Lime: held"], ["tiles", "Tiles: held"]]:
		if not (gu.bar_items[want[0]] as Control).is_visible_in_tree():
			continue
		var words := await _bar_hover(str(want[0]))
		var good2: bool = words.contains(str(want[1])) and gu.check(gu.hover_panel) == 0
		reads = reads and good2
		if not good2 or str(want[0]) in ["families", "gozzo", "stone", "town"]:
			out.append("hover %s: %s: '%s'" % [str(want[0]), "reads right" if good2 else "WRONG", words.left(330)])
		if str(want[0]) in ["families", "gozzo", "stone", "town"]:
			await _bar_shot("hover-" + str(want[0]))
	ok = ok and reads
	out.append("every hover panel opened by the mouse and read right: %s" % reads)
	# 4. stuck: a click on a line moves the camera to its cause
	var F: Dictionary = gu.bar_facts
	var stuck_n: int = (F.stuck as Array).size()
	if stuck_n == 0:                                          # nothing is stuck in this game: stop a route's berth so one thing is
		for r in Routes.list:
			if int(r.from) == tid and not Routes.is_land(r) and stuck_n == 0:
				r["no_berth"] = true
				r["berth_town"] = tid
				stuck_n = 1
		gu.update()
		for fr in 3:
			await game.get_tree().process_frame
		F = gu.bar_facts
	var g_st := false
	var st_words := "nothing stuck"
	if (F.stuck as Array).size() > 0 and (gu.bar_items["stuck"] as Control).is_visible_in_tree():
		game.cam.target = Vector3(-300, 0, -300)
		var sw := await _bar_hover("stuck")
		await _bar_shot("hover-stuck")
		var line: Button = null
		for c in gu.hover_box.get_children():
			if c is Button and line == null:
				line = c
		if line != null:
			var want_words: String = line.text
			var at := Vector2.ZERO
			for s2 in F.stuck:
				if str(s2.words) == want_words and s2.has("at"):
					at = s2.at
			var target: Vector2 = line.get_global_rect().get_center()
			await _in_move(target)
			await _in_click(target)
			for fr in 4:
				await game.get_tree().process_frame
			var moved: bool = Vector2(game.cam.target.x, game.cam.target.z).distance_to(at) < 1.0
			game.cam.target = Vector3(-300, 0, -300)
			await _in_click((gu.bar_items["stuck"] as Button).get_global_rect().get_center())
			for fr in 4:
				await game.get_tree().process_frame
			var moved2: bool = Vector2(game.cam.target.x, game.cam.target.z).distance_to(Vector2(-300, -300)) > 50.0
			g_st = moved and moved2 and _bar_num("stuck") == str((F.stuck as Array).size()) and sw.contains("Cannot go on")
			st_words = "the bar says %s; the panel has one line each (%d); a click on the line '%s' moved the camera to its cause: %s; a click on the number moved it too: %s" % [_bar_num("stuck"), (F.stuck as Array).size(), want_words.left(90), moved, moved2]
			await _bar_shot("after-stuck-click")
	ok = ok and g_st
	out.append("stuck: %s" % st_words)
	# 5. a click on a number opens the right screen; a free family's house
	await _in_click((gu.bar_items["stone"] as Button).get_global_rect().get_center())
	for fr in 5:
		await game.get_tree().process_frame
	var g_prod: bool = gu.production.visible and str(gu.production.good) == "stone"
	gu.production.visible = false
	var g_free := true
	if not (F.families.free_at as Array).is_empty():
		game.cam.target = Vector3(-300, 0, -300)
		await _in_click((gu.bar_items["families"] as Button).get_global_rect().get_center())
		for fr in 4:
			await game.get_tree().process_frame
		g_free = Vector2(game.cam.target.x, game.cam.target.z).distance_to(F.families.free_at[0]) < 1.0
	ok = ok and g_prod and g_free
	out.append("a click on stone opened the production screen at stone: %s; a click on families went to a free family's house: %s" % [g_prod, g_free])
	# 6. Test tools is in the Menu; the name plate switches town
	await _in_move(Vector2(800, 450))
	await _in_click((gu.menu_btn as Control).get_global_rect().get_center())
	for fr in 4:
		await game.get_tree().process_frame
	var tt: Button = gu.menu.find_child("TestTools", true, false)
	var g_menu: bool = gu.menu.visible and tt != null and tt.is_visible_in_tree() and gu.find_child("TopBar", true, false).find_child("TestTools", true, false) == null
	await _bar_shot("menu")
	if g_menu:
		await _in_click(tt.get_global_rect().get_center())
		for fr in 6:
			await game.get_tree().process_frame
		g_menu = gu.test_open
		gu.set_test(false)
	gu.menu.visible = false
	var fam0 := _bar_num("families")
	var name0: String = gu.town_btn.text
	await _in_click((gu.town_btn as Control).get_global_rect().get_center())
	for fr in 6:
		await game.get_tree().process_frame
	gu.update()
	for fr in 3:
		await game.get_tree().process_frame
	var g_town: bool = Towns.active != tid and gu.town_btn.text != name0 and _bar_num("families") == str(Play.families(Towns.active))
	ok = ok and g_menu and g_town
	out.append("Menu: Test tools is there and opens by a click, and is no longer on the bar: %s; a click on the name plate went from '%s' (families %s) to '%s' (families %s): %s" % [g_menu, name0, fam0, gu.town_btn.text, _bar_num("families"), g_town])
	await _bar_shot("second-town")
	print("Bar test: %s (input events only)\n  %s" % ["PASS" if ok else "FAIL", "\n  ".join(out)])
	game.get_tree().quit()


## Plan M1 (v1.206): the small mule stable in a real town, by input events. --smallstableshots=<prefix>.
func _bb_shot(tag: String) -> void:
	for wa in OS.get_cmdline_user_args():
		if wa.begins_with("--buildbarshots="):
			for i in 6:
				await game.get_tree().process_frame
			await RenderingServer.frame_post_draw
			game.get_viewport().get_texture().get_image().save_png(wa.trim_prefix("--buildbarshots=") + tag + ".png")


## Build-bar plan (B1 to B5): every tool by its key, every Build group's cards, a road's points by keys; pictures on the way.
func _buildbar_test() -> void:
	var ok := true
	var gu: GameUI = game.field.game_ui
	for fr in 40:
		await game.get_tree().process_frame
	await _bb_shot("1-bar")
	for t in GameUI.cfg.tools:
		var code := OS.find_keycode_from_string(str(t.get("key", "")))
		var id := str(t.id)
		if code == KEY_NONE or not (gu.tool_buttons[id] as Control).visible:
			print("Build bar step: %s: %s" % [id, "no key" if code == KEY_NONE else "not shown now"])
			continue
		game.field.set_tool("select")
		var cam0: Vector3 = game.cam.global_position
		await _in_key(code)
		var got := false
		match id:
			"boxes":
				got = game.field.view == "boxes"
			"production":
				got = gu.production.visible
			"cart":
				got = game.field.tool == "draw" and game.field.cart_mode
			"draw":
				got = game.field.tool == "draw" and not game.field.cart_mode
			_:
				got = game.field.tool == id
		var tip := str((gu.tool_buttons[id] as Control).tooltip_text)
		var named: bool = tip.begins_with("%s (%s)" % [str(t.name), str(t.key)])
		var still: bool = game.cam.global_position.distance_to(cam0) < 0.01
		await _in_key(code)                                    # the same key again puts it away
		var off: bool = game.field.tool == "select" and game.field.view != "boxes" and not gu.production.visible
		ok = ok and got and named and off and still
		print("Build bar step: %s by %s: opens %s, put away %s, hover names it %s, camera still %s" % [id, str(t.key), str(got), str(off), str(named), str(still)])
	for g in gu.build_groups():
		var how := str(await _in_build(str(g.kinds[0])))
		await _in_press("Group_" + str(g.id))                  # the cards stand open again
		for fr in 4:
			await game.get_tree().process_frame
		gu.update()
		var n := gu.strip_cards.find_children("Card_*", "", true, false).size()
		var faults: int = gu.check(gu.strip) + gu.check(gu.tool_bar)
		ok = ok and how == "" and n == (g.kinds as Array).size() and faults == 0
		print("Build bar step: group %s: %d cards of %d, layout faults %d %s" % [str(g.id), n, (g.kinds as Array).size(), faults, how])
		await _bb_shot("2-group-" + str(g.id))
	game.field.set_tool("select")
	await _in_click((gu.tool_buttons["draw"] as Control).get_global_rect().get_center())
	var mid := Vector2(800, 420)
	await _in_click(mid)
	await _in_click(mid + Vector2(90, 20))
	var two: int = game.field.drawing.size()
	await _in_key(KEY_BACKSPACE)
	var one: int = game.field.drawing.size()
	ok = ok and one == two - 1 and two > 1
	print("Build bar step: road: %d points, %d after Backspace" % [two, one])
	await _bb_shot("3-road")
	await _in_key(KEY_ESCAPE)
	game.field.set_tool("zone" if PlotDraw.on() else "edit")
	gu.update()
	await _bb_shot("4-plots")
	game.field.set_tool("use")
	gu.update()
	await _bb_shot("5-functions")
	print("Build bar test: %s" % ("PASS" if ok else "FAIL"))
	game.get_tree().quit()
