extends "res://tests/play/play_test.gd"
## Piers, berths, breakwalls, boat ramps, docks and dockhouses.


## A3: the second town of the scripted game loses its dock and its stone. A gozzo brings stone and timber to
## its beach; a tartana is refused with the reason; a tartana route already sailing there stops with the same
## reason; and the town itself can send by gozzo from its town card.
func _gozzo_test() -> void:
	var ids: Array = Towns.ids()
	if ids.size() < 2:
		print("Gozzo test: FAIL the game has only one town yet (run it with --freshdays=90)")
		game.get_tree().quit()
		return
	var a := int(ids[0])
	var b := int(ids[1])
	var names: Dictionary = game.field.town_names()
	for i in range(game.field.services.size() - 1, -1, -1):          # the second town loses its dock (and dockhouse)
		var sv: Dictionary = game.field.services[i]
		if int(sv.get("town", 0)) == b and str(sv.kind) in ["dock", "dockhouse"]:
			game.field.remove_service(sv.at)
	for r in Routes.list.duplicate():
		Routes.remove(int(r.id))
	var docks: Dictionary = game.field.docks_by_town()
	var notes := PackedStringArray()
	var ok := docks.has(a) and not docks.has(b)
	notes.append("%s has a dock, %s has none" % [str(names[a]), str(names[b])])
	Towns.book(a).stock["stone"] = 60
	Towns.book(a).stock["wood"] = 60
	Towns.book(b).stock["stone"] = 0
	Towns.book(b).stock["wood"] = 0
	var why_t := Routes.cannot(a, b, "stone", "tartana", docks, {"names": names})
	var why_l := Routes.cannot(a, b, "fish", "leudo", docks, {"names": names})
	ok = ok and why_t.contains("only a gozzo") and why_t.contains(str(names[b])) and why_l.contains("only a gozzo")
	notes.append("a tartana is refused: '%s'" % why_t)
	ok = ok and str(Routes.add(a, b, "stone", "gozzo", docks).why) == "" and str(Routes.add(a, b, "wood", "gozzo", docks).why) == ""
	ok = ok and str(Routes.add(b, a, "fish", "gozzo", docks).why) == ""
	Routes.list.append({"id": 9001, "from": a, "to": b, "good": "lemons", "boat": "tartana", "days": 0, "waiting": 0, "last": 0, "every": 1})   # as an old save would hold
	_save_test_days(5)
	var stone := int(Towns.book(b).stock.get("stone", 0))
	var wood := int(Towns.book(b).stock.get("wood", 0))
	ok = ok and stone > 0 and wood > 0
	notes.append("after 5 days %s holds %d stone and %d timber, landed from the gozzo (at most %d a day of each)" % [str(names[b]), stone, wood, int(Haul.cfg.beach_most)])
	var old: Dictionary = Routes.list.filter(func(r): return int(r.id) == 9001)[0]
	var line: String = game.field.route_lines(old, names)
	ok = ok and bool(old.get("no_dock", false)) and line.contains("STOPPED") and line.contains("only a gozzo")
	notes.append("the old tartana route: %s" % line.get_slice("\n", 2))
	var well = null
	for sv in game.field.services:
		if Towns.is_well(str(sv.kind)) and not sv.has("site") and int(sv.get("town", 0)) == b:
			well = sv
	game.field.set_tool("select")
	var wb: Vector2 = well.at
	await _click_world(Vector3(wb.x, game.field.height(wb.x, wb.y) + 1.0, wb.y))   # the camera goes to the well, and the card opens by it
	game.field.well_tab = 3
	game.field._fill_service_popup(well)
	for fr in 3:
		await game.get_tree().process_frame
	var bp := game.field.picker_box.find_child("BoatsPart", true, false) as Control
	var boat_btn := game.field.picker_box.find_child("RouteBoat", true, false) as Button
	var beach_lbl := game.field.picker_box.find_child("RouteBeach", true, false) as Label
	var card_ok := bp != null and bp.is_visible_in_tree() and boat_btn != null and boat_btn.text.contains("gozzo") and beach_lbl != null and game.field.game_ui.check(game.field.picker) == 0
	if boat_btn != null:
		boat_btn.pressed.emit()                               # the next boat: there is none but the gozzo
		await game.get_tree().process_frame
		boat_btn = game.field.picker_box.find_child("RouteBoat", true, false) as Button
		card_ok = card_ok and boat_btn != null and boat_btn.text.contains("gozzo")
	ok = ok and card_ok
	notes.append("the town card of %s has a Boats tab offering only the gozzo: %s%s" % [str(names[b]), "yes" if card_ok else "NO", (" ('%s')" % beach_lbl.text) if beach_lbl != null else ""])
	for wa in OS.get_cmdline_user_args():
		if wa.begins_with("--gozzoshot="):
			await game.get_tree().process_frame
			await game.get_tree().process_frame
			game.get_viewport().get_texture().get_image().save_png(wa.trim_prefix("--gozzoshot="))
	print("Gozzo test: %s: %s" % ["PASS" if ok else "FAIL", "; ".join(notes)])
	game.get_tree().quit()


## Plan H1 (v1.198): piers drawn through the real menu, by input events only: straight on from the old dock's
## head, a T from its side, an L from the new pier's head, and piers from a gentle and a steep shore. Each
## must cost by its length. Refusals (over land, cannot pay) and "start again" are tried too.
## --piershots=<prefix> saves pictures.
func _pier_sea(q: Vector2) -> Vector2:
	return game.get_viewport().get_camera_3d().unproject_position(Vector3(q.x, maxf(0.0, game.field.height(q.x, q.y)), q.y))


func _pier_shot(tag: String, target: Vector2, yaw: float, dist: float, pitch := -32.0) -> void:
	for wa in OS.get_cmdline_user_args():
		if wa.begins_with("--piershots="):
			game.field.set_tool("select")
			game.cam.set_view({"target": Vector3(target.x, 1.0, target.y), "yaw": yaw, "pitch": pitch, "dist": dist, "fov": 50.0})
			for i in 8:
				await game.get_tree().process_frame
			game.get_viewport().get_texture().get_image().save_png(wa.trim_prefix("--piershots=") + tag + ".png")


## Draw one pier with two clicks; returns {"ok", "hint": the words while aiming, "note", "s": the pier}.
func _pier_draw(first: Vector2, to: Vector2, look_dist := 60.0) -> Dictionary:
	var why := await _in_build("pier")
	if why != "":
		return {"ok": false, "note": why, "hint": ""}
	await _in_look((first + to) * 0.5, look_dist)
	var n0: int = game.field.services.size()
	await _in_click(_pier_sea(first))
	var took: bool = game.field.pier_pts.size() == 1
	await _in_move(_pier_sea(to))
	await _in_move(_pier_sea(to) + Vector2(1, 0))
	var hint: String = game.field.note
	await _in_click(_pier_sea(to))
	var built: bool = game.field.services.size() == n0 + 1 and str(game.field.services[-1].kind) == "pier"
	return {"ok": took and built, "took": took, "hint": hint, "note": str(game.field.note), "s": game.field.services[-1] if built else {}}


## Plan H2 (v1.199): berths and water depth in the scripted game, by input events: the dock's panel says its
## berths; the Pier tool shades the water by depth; a leudo route is refused at a shallow harbour with the
## reason on the button; the pier is drawn further out by clicks and the leudo is accepted and sails.
## --berthshots=<prefix> saves pictures.
func _berth_words_of(node: Node) -> String:
	var t := ""
	if node is Label or node is RichTextLabel or node is Button:
		t += str(node.get("text")) + " | "
	for c in node.get_children():
		t += _berth_words_of(c)
	return t


func _berth_shot(tag: String) -> void:
	for wa in OS.get_cmdline_user_args():
		if wa.begins_with("--berthshots="):
			for i in 5:
				await game.get_tree().process_frame
			game.get_viewport().get_texture().get_image().save_png(wa.trim_prefix("--berthshots=") + tag + ".png")


## Click a dock or pier with the neutral tool and open the page of its routes. True when the panel is open.
func _berth_open(dock: Dictionary, tab := "routes") -> bool:
	game.field.set_tool("select")
	game.field.close_picker()
	var dd: Vector2 = (dock.dir as Vector2).normalized()
	var spot: Vector2 = (dock.at as Vector2) + dd * 7.0
	await _in_look(spot, 45.0)
	await _in_click(game.get_viewport().get_camera_3d().unproject_position(Vector3(spot.x, 1.2, spot.y)))
	for fr in 4:
		await game.get_tree().process_frame
	if game.field.picker == null or not game.field.picker.visible:
		return false
	if tab != "":
		await _in_press("DockTab_" + tab, game.field.picker)
	return game.field.picker.visible


## On the routes page, press "boat" until it shows `boat`, with `to` as the receiving town; the words of the
## set-up button ("Set up this route" or "Cannot: ...").
func _berth_pick(boat: String, to: int) -> String:
	for k in 8:
		if int(game.field.route_pick.get("to", -1)) == to:
			break
		await _in_press("RouteTo", game.field.picker)
	for k in 5:
		if str(game.field.route_pick.get("boat", "")) == boat:
			break
		await _in_press("RouteBoat", game.field.picker)
	for fr in 3:
		await game.get_tree().process_frame
	var add := game.field.picker.find_child("RouteAdd", true, false) as Button
	return add.text.strip_edges() if add != null else "(no set-up button)"


func _berth_test() -> void:
	if Engine.has_meta("berth_done"):
		return
	Engine.set_meta("berth_done", true)
	var out := PackedStringArray()
	var ok := true
	var docks: Dictionary = game.field.docks_by_town()
	var names: Dictionary = game.field.town_names()
	for tid in docks:
		out.append("%s: %s" % [str(names.get(tid, tid)), game.field.berth_words(int(tid))])
	for r in Routes.list:
		if not Routes.is_land(r):
			out.append("  scripted route: %s" % game.field.route_lines(r, names).replace("\n", " / ").left(200))
	if docks.size() < 2:
		print("Berth test: FAIL fewer than two towns with a dock\n  %s" % "\n  ".join(out))
		game.get_tree().quit()
		return
	var ta := int(docks.keys()[0])
	var tb := int(docks.keys()[1])
	var da: Dictionary = game.field._dock_of(ta)
	game.field.show_town(ta)
	for tid in [ta, tb]:
		var bk := Towns.book(tid)
		bk.stock["wood"] = int(bk.stock.get("wood", 0)) + 400
		bk.stock["stone"] = int(bk.stock.get("stone", 0)) + 300
		bk.purse = int(bk.purse) + 300
		Boatyard.add(game.field.boat_book(tid), "leudo")
	# 1. the dock's panel says its berths
	var opened: bool = await _berth_open(da, "")
	var words := _berth_words_of(game.field.picker) if opened else ""
	var B0: Dictionary = game.field.berths_of(ta)
	var p1: bool = opened and words.contains("Berths: %d of %d in use" % [int(B0.used), int(B0.total)])
	ok = ok and p1
	out.append("a click on %s's dock: the panel %s" % [str(names[ta]), ("says '%s'" % game.field.berth_words(ta)) if p1 else "DOES NOT SAY ITS BERTHS"])
	await _berth_shot("1-dock-panel")
	# 2. a leudo route: refused at a shallow harbour, with the reason
	var deep_a: float = Routes.deepest(ta)
	var deep_b: float = Routes.deepest(tb)
	var need := Routes.depth_need("leudo")
	var say1 := ""
	if await _berth_open(da):
		say1 = await _berth_pick("leudo", tb)
	var shallow: bool = deep_a < need or deep_b < need
	var p2: bool = say1.contains("does not reach deep enough water for a leudo") if shallow else say1.contains("Set up this route")
	ok = ok and p2
	out.append("routes page, boat leudo, to %s (deepest berths: %s %.1f m, %s %.1f m; a leudo needs %.1f): the button says '%s': %s" % [str(names[tb]), str(names[ta]), deep_a, str(names[tb]), deep_b, need, say1, "as it should" if p2 else "WRONG"])
	await _berth_shot("2-leudo-refused")
	var say_t := await _berth_pick("tartana", tb)
	var say_g := await _berth_pick("gozzo", tb)
	out.append("the same page with a tartana: '%s'; with a gozzo: '%s'" % [say_t, say_g])
	game.field.close_picker()
	# 3. the Pier tool shades the water by depth
	var why := await _in_build("pier")
	await _in_look((da.at as Vector2) + (da.dir as Vector2).normalized() * 30.0, 110.0)
	await _in_move(_pier_sea((da.at as Vector2) + (da.dir as Vector2).normalized() * 30.0))
	var shade: bool = why == "" and game.field.depth_shade != null and game.field.depth_shade.visible
	var bands: Array = game.field.depth_shade.get_meta("drawn", [0, 0, 0]) if shade else [0, 0, 0]
	var p3: bool = shade and int(bands[0]) > 0 and int(bands[2]) > 0 and game.field.tool_hint().contains("Water shading")
	ok = ok and p3
	out.append("Build, Harbour, Pier: the water is %s (%d squares gozzo only, %d tartana, %d any boat); the hint says '%s'" % ["shaded by depth" if p3 else "NOT SHADED", int(bands[0]), int(bands[1]), int(bands[2]), game.field.tool_hint().right(150)])
	await _berth_shot("3-depth-shading")
	# 4. draw the pier further out, by clicks, until a leudo can lie at its end
	for pair in [[ta, deep_a], [tb, deep_b]]:
		var tid := int(pair[0])
		if float(pair[1]) >= need:
			continue
		var dk: Dictionary = game.field._dock_of(tid)
		game.field.show_town(tid)
		var dd: Vector2 = (dk.dir as Vector2).normalized()
		var end: Vector2 = (dk.at as Vector2) + dd * PlotField.dock_reach(dk)
		var units := -1
		var first: Vector2 = end - dd * 2.0
		var how := "straight on from its dock's head"
		var why_not := ""
		for k in range(1, 40):
			var q: Vector2 = end + dd * (Piers.length(k) + float(PlotField.harbour_cfg().berths.off))
			if -game.field.height(q.x, q.y) >= need + 0.2:
				why_not = str(game.field.pier_plan(first, end + dd * Piers.length(k)).why)
				if why_not == "":
					units = k
				break
		if units < 0:                                            # (a dockhouse stands on the head, say): a new pier from the shore beside the dock
			how = "from the shore beside its dock (straight on was refused: %s)" % why_not
			for ring in range(14, 80, 6):
				for sgn in [1.0, -1.0]:
					if units >= 0:
						continue
					var sn: Dictionary = game.field.shore_snap((dk.at as Vector2) + Vector2(-dd.y, dd.x) * float(sgn) * float(ring))
					if not bool(sn.ok):
						continue
					for k in range(1, 40):
						var q2: Vector2 = (sn.at as Vector2) + dd * (Piers.length(k) + float(PlotField.harbour_cfg().berths.off))
						if -game.field.height(q2.x, q2.y) >= need + 0.2:
							if str(game.field.pier_plan(sn.at, (sn.at as Vector2) + dd * Piers.length(k)).why) == "":
								units = k
								first = sn.at
								end = sn.at
							break
		if units < 0:
			ok = false
			out.append("%s: NO pier reaches %.1f m of water (%s)" % [str(names[tid]), need, why_not])
			continue
		var r := await _pier_draw(first, end + dd * Piers.length(units), 80.0)
		game.field.docks_by_town()
		var got: bool = bool(r.ok) and Routes.deepest(tid) >= need and str(r.hint).contains("The water at its end is") and str(r.hint).contains("any boat")
		ok = ok and got
		out.append("%s: a pier drawn %.1f m out by clicks, %s ('%s'): %s; now %s" % [str(names[tid]), Piers.length(units), how, str(r.hint), "built" if bool(r.ok) else "NOT BUILT (%s)" % str(r.note), game.field.berth_words(tid)])
		await _pier_shot("4-pier-further-out-%d" % tid, end + dd * 10.0, rad_to_deg(atan2(dd.x, dd.y)) + 140.0, 80.0)
	# 5. the leudo is accepted now; set the route up by a click and play two days
	var mine := Routes.from_town(ta)
	if mine.size() >= int(Routes.cfg.most_routes):            # the town sends all the routes it may: one is taken away to make room
		out.append("(%s already sends %d routes, the most a town may: its last one is taken away to make room)" % [str(names[ta]), mine.size()])
		Routes.remove(int(mine[-1].id))
	game.field.show_town(ta)
	var say2 := ""
	var n_routes := Routes.list.size()
	if await _berth_open(da):
		say2 = await _berth_pick("leudo", tb)
	var p5: bool = say2.contains("Set up this route")
	var added: bool = p5 and await _in_press("RouteAdd", game.field.picker) and Routes.list.size() == n_routes + 1 and str(Routes.list[-1].boat) == "leudo"
	ok = ok and p5 and added
	out.append("the same page again: the button says '%s'; a click on it: %s" % [say2, "a leudo route is set up" if added else "NO ROUTE"])
	await _berth_shot("5-leudo-accepted")
	game.field.close_picker()
	if added:
		var lr: Dictionary = Routes.list[-1]
		_save_test_days(int(Routes.every(lr)) + 1)
		var sailed: bool = not bool(lr.get("no_depth", false)) and not bool(lr.get("no_berth", false))
		ok = ok and sailed
		out.append("%d days played: the leudo route %s ('%s')" % [int(Routes.every(lr)) + 1, "sails" if sailed else "DID NOT SAIL", game.field.route_lines(lr, names).replace("\n", " / ").left(220)])
	# 6. berths fill, in the real game: every berth of the first town but one is held, two boats want it
	var total: int = game.field.berths_of(ta).total
	var sea_from := Routes.list.filter(func(x): return not Routes.is_land(x) and (int(x.from) == ta or int(x.to) == ta))
	if sea_from.size() >= 2:
		for x in sea_from:
			x.days = int(Routes.every(x)) - 1                       # all due to sail tomorrow
		game.field.docks_by_town()
		total = game.field.berths_of(ta).total
		var held0 := int(Routes.berths_taken.get(ta, 0))
		game.field.set_meta("berth_hold", total - 1 - held0)            # the test holds all but one berth, as more outposts' boats would
		_save_test_days(1)
		var waited := sea_from.filter(func(x): return bool(x.get("no_berth", false)))
		var went := sea_from.filter(func(x): return not bool(x.get("no_berth", false)) and not bool(x.get("no_depth", false)))
		var p6: bool = waited.size() == sea_from.size() - 1 and went.size() == 1
		ok = ok and p6
		out.append("%s with %d berths, all but one held, and %d boats due: %d sailed, %d waited: %s; a waiting route says '%s'" % [str(names[ta]), total, sea_from.size(), went.size(), waited.size(), "as it should" if p6 else "WRONG", game.field.route_lines(waited[0], names).get_slice("\n", game.field.route_lines(waited[0], names).get_slice_count("\n") - 1) if not waited.is_empty() else "-"])
		game.field.remove_meta("berth_hold")
		_save_test_days(1)
		var still := sea_from.filter(func(x): return bool(x.get("no_berth", false)))
		var room := total - held0
		var p6b: bool = still.size() == maxi(0, sea_from.size() - room)
		ok = ok and p6b
		out.append("the berths freed (%d free for %d boats) and a day played: %d still waiting: %s" % [room, sea_from.size(), still.size(), "the boats that waited sailed; nothing was lost" if p6b else "WRONG"])
	else:
		out.append("berths filling: fewer than two sea routes touch %s; see tests/berths_test.gd" % str(names[ta]))
	var faults: int = 0
	if await _berth_open(da):
		faults = game.field.game_ui.check(game.field.picker)
	ok = ok and faults == 0
	out.append("the dock's panel: %d layout faults" % faults)
	print("Berth test: %s (input events only)\n  %s" % ["PASS" if ok else "FAIL", "\n  ".join(out)])
	game.get_tree().quit()


## Plan H2: an old save's routes still run. The scripted game's first sea route is made as an old save holds it
## (a leudo, no depth mark), saved and read back, and played: it must sail though its harbour is too shallow
## for a leudo. Marked as a new route, the same route must stop and say why.
func _oldroute_test() -> void:
	if Engine.has_meta("or_done"):
		return
	Engine.set_meta("or_done", true)
	var r = null
	for x in Routes.list:
		if not Routes.is_land(x) and Routes.stored(str(x.good)) and r == null:
			r = x
	if r == null:
		print("Old route test: FAIL no sea route in the scripted game")
		game.get_tree().quit()
		return
	var names: Dictionary = game.field.town_names()
	game.field.docks_by_town()
	var deep := minf(Routes.deepest(int(r.from)), Routes.deepest(int(r.to)))
	r.boat = "leudo"
	r["every"] = int(Routes.cfg.boats.leudo.days)
	r.erase("depth_rule")
	var saved: bool = SaveGame.save(game.field, "oldroute")
	var back: Array = SaveGame.read("oldroute").get("routes", {}).get("list", []) if SaveGame.read("oldroute").get("routes", {}) is Dictionary else []
	var kept := false
	for o in back:
		if int(o.get("id", -1)) == int(r.id):
			kept = str(o.boat) == "leudo" and not o.has("depth_rule")
	DirAccess.remove_absolute(SaveGame.path("oldroute"))
	var bk := Towns.book(int(r.from))
	bk.stock[str(r.good)] = int(bk.stock.get(str(r.good), 0)) + 80
	var sailed := 0
	var stopped := false
	for d in 4:
		_save_test_days(1)
		sailed += int(r.last)
		stopped = stopped or bool(r.get("no_depth", false))
	var old_ok: bool = sailed > 0 and not stopped
	r["depth_rule"] = true
	_save_test_days(2)
	var new_stops: bool = bool(r.get("no_depth", false))
	var line: String = game.field.route_lines(r, names).replace("\n", " / ")
	var good: bool = saved and old_ok and new_stops and deep < Routes.depth_need("leudo")
	print("Old route test: %s. The %s route by leudo between harbours %.1f m deep (a leudo needs %.1f); saved %s; as an old save holds it: carried %d in 4 days, stopped by depth: %s; marked as a new route: %s ('%s')" % [
		"PASS" if good else "FAIL", str(r.good), deep, Routes.depth_need("leudo"), "and read back as it was" if kept else "(the save's own layout was not read here)", sailed, "yes" if stopped else "no", "it stops" if new_stops else "IT DOES NOT STOP", line.right(170)])
	game.get_tree().quit()


func _k1_test() -> void:
	if Engine.has_meta("k1"):
		return
	Engine.set_meta("k1", true)
	SeaRocks.place()
	var rocks := SeaRocks.standing()
	if rocks.is_empty():
		print("K1 test: FAIL: no rocks placed (Test tools 'Sea rocks at Cala' is off, or the game was started with --nosearocks)")
		return
	var best = null
	var bn := -1
	for r in rocks:
		var n := 0
		for o in rocks:
			if (o.p as Vector2).distance_to(r.p) < 9.0:
				n += 1
		if n > bn:
			bn = n
			best = r
	var c: Vector2 = best.p
	var dry := 0
	for r in rocks:
		var y := PlotField.height((r.p as Vector2).x, (r.p as Vector2).y)
		if y > -0.1:
			dry += 1
	print("K1 test: %d rocks standing, %d on ground at or above the water; biggest group of %d round (%.1f, %.1f)" % [rocks.size(), dry, bn, c.x, c.y])
	var sn: Dictionary = game.field.shore_snap(c)
	var ok := true
	if not bool(sn.get("ok", false)):
		print("K1 test: no shore near the group")
		return
	var dir: Vector2 = ((c - (sn.at as Vector2)).normalized() if (c - (sn.at as Vector2)).length() > 2.0 else (sn.dir as Vector2))
	var units := int(ceil(((sn.at as Vector2).distance_to(c) + 8.0) / Piers.unit()))
	var pier := {"kind": "pier", "at": sn.at, "dir": dir, "n": units, "y": 0.0, "town": Towns.active}
	game.field.services.append(pier)
	var wall_a := c + Vector2(-dir.y, dir.x) * 14.0 + dir * 4.0
	var wall_b := c - Vector2(-dir.y, dir.x) * 14.0 + dir * 4.0
	var wall := {"kind": "breakwall", "pts": [wall_a, wall_b], "at": (wall_a + wall_b) * 0.5, "y": 0.0, "town": Towns.active}
	game.field.services.append(wall)
	game.field._pier_sig = "-"
	game.field._sync_pier_blocks()
	var L := Piers.line_of(pier, 0.0)
	var under := Piers.shapes(L, 0.0)
	var keep := Piers.shapes(L, float(Piers.cfg.course_keep))
	var wall_s := Breakwall.shapes(wall.pts, 0.0)
	var round_pier := 0
	var through := 0
	var in_berth := 0
	var through_wall := 0
	for r in SeaRocks.standing():
		var p: Vector2 = r.p
		for poly in under:
			if SeaRocks._near_poly(p, float(r.s) * 0.45, poly) and float(r.top) > float(SeaRocks.cfg.deck_clear):
				through += 1
		for poly in keep:
			if SeaRocks._near_poly(p, float(r.s) * 0.45, poly):
				if float(r.top) > float(SeaRocks.cfg.berth_top):
					in_berth += 1
		for poly in Piers.shapes(L, 10.0):
			if Geometry2D.is_point_in_polygon(p, PackedVector2Array(poly)):
				round_pier += 1
		for poly in wall_s:
			if SeaRocks._near_poly(p, float(r.s) * 0.45, poly) and float(r.top) > float(SeaRocks.cfg.wall_top):
				through_wall += 1
	print("K1 test: pier of %d m from the shore through the group: %d rocks cleared %s; %d still within 10 m of it; %d through its deck; %d where boats tie up; %d through the breakwall's top" % [int(Piers.length(units)), SeaRocks.cleared.size(), str(SeaRocks.cleared.values()), round_pier, through, in_berth, through_wall])
	ok = ok and through == 0 and in_berth == 0 and through_wall == 0 and round_pier > 0 and dry == 0
	# a course past a big rock: with the rocks it bends round
	var big = null
	for r in SeaRocks.standing():
		var rd := -PlotField.height((r.p as Vector2).x, (r.p as Vector2).y)
		if float(r.s) >= float(SeaRocks.cfg.big) and float(r.top) > -1.0 and (big == null or rd > -PlotField.height((big.p as Vector2).x, (big.p as Vector2).y)):
			big = r
	if big != null and SeaLanes.is_set():
		var bp: Vector2 = big.p
		var near_of := func(path: PackedVector2Array) -> float:
			var nd := 1e9
			for i in path.size() - 1:
				nd = minf(nd, Geometry2D.get_closest_point_to_segment(bp, path[i], path[i + 1]).distance_to(bp))
			return nd
		var found := false
		for k in 12:                                     # a straight run past the rock that boats would take with no rock there
			var dv := Vector2.from_angle(TAU * k / 12.0)
			var a := bp - dv * 30.0
			var b := bp + dv * 30.0
			SeaRocks.ignore = true
			SeaLanes.set_blocks(game.field._pier_block_polys())
			var p0 := SeaLanes.path(a, b)
			SeaRocks.ignore = false
			SeaLanes.set_blocks(game.field._pier_block_polys())
			var p1 := SeaLanes.path(a, b)
			if p0.size() < 2 or p1.size() < 2 or float(near_of.call(p0)) > float(big.s) * 0.45:
				continue
			found = true
			print("K1 test: a course past a rock %.1f m across in %.1f m of water: without rocks it passes %.1f m from its middle (%.1f m long); with rocks %.1f m (%.1f m long)" % [float(big.s), -PlotField.height(bp.x, bp.y), float(near_of.call(p0)), SeaLanes.length(p0), float(near_of.call(p1)), SeaLanes.length(p1)])
			ok = ok and float(near_of.call(p1)) > float(big.s) * 0.45
			break
		if not found:
			print("K1 test: no course found that would pass over the rock without it (it stands where boats do not sail anyway)")

	var shut := 0
	for w in game.field._sea_ways():
		if not SeaLanes.reaches(w[0], w[1]):
			shut += 1
	print("K1 test: ways out to sea shut: %d" % shut)
	print("K1 test: %s" % ("PASS" if ok else "FAIL"))
	if not OS.get_cmdline_user_args().has("--k1stay"):
		game.get_tree().quit()


func _pier_rules() -> void:
	if Engine.has_meta("pd"):
		return
	Engine.set_meta("pd", true)
	var b := Towns.book(Towns.active)
	b.stock["wood"] = 500
	b.stock["stone"] = 500
	var well: Vector2 = b.at
	for ring in range(40, 420, 12):
		for k in 48:
			var c: Vector2 = well + Vector2.from_angle(TAU * k / 48.0) * float(ring)
			if absf(game.field.height(c.x, c.y)) > 1.5:
				continue
			var sn: Dictionary = game.field.shore_snap(c)
			if not bool(sn.ok):
				continue
			var deep: float = -game.field.height(sn.at.x + sn.dir.x * 10.0, sn.at.y + sn.dir.y * 10.0)
			var end: Vector2 = (sn.at as Vector2) + (sn.dir as Vector2) * 24.0
			if deep > 1.6 or str(game.field.pier_plan(sn.at, end).why) != "":
				continue
			var w1: String = game.field.place_pier(game.field.pier_plan(sn.at, end))
			var gs: Dictionary = game.field.services[-1]
			var gd: Vector2 = gs.dir
			var gp := Vector2(-gd.y, gd.x)
			var mid: Vector2 = (gs.at as Vector2) + gd * 8.4
			var w2: String = game.field.place_pier(game.field.pier_plan(mid, mid + gp * 12.0))
			var endg: Vector2 = (gs.at as Vector2) + gd * (Piers.length(int(gs.n)) - 2.4)
			var w3: String = game.field.place_pier(game.field.pier_plan(endg, endg - gp * 14.0))
			var mine := []
			for sv in game.field.services:
				if str(sv.kind) == "pier":
					mine.append(sv)
			var saved: bool = SaveGame.save(game.field, "piertest")
			var back: Array = SaveGame.read("piertest").get("services", [])
			var same := 0
			for sv in mine:
				for o in back:
					if str(o.kind) == "pier" and o.at is Vector2 and (o.at as Vector2).is_equal_approx(sv.at) and o.dir is Vector2 and (o.dir as Vector2).is_equal_approx(sv.dir) \
							and int(o.n) == int(sv.n) and str(o.from) == str(sv.from) and int(o.paid.wood) == int(sv.paid.wood) and int(o.town) == int(sv.town):
						same += 1
			var good: bool = w1 == "" and w2 == "" and w3 == "" and mine.size() == 3 and saved and same == 3 and (game.field.harbour_of(gs).things as Array).size() == 3
			print("Pier rules: %s. From a gentle shore: '%s'; a T: '%s'; an L: '%s'; one harbour of %d; saved and read back: %d of %d piers the same" % ["PASS" if good else "FAIL", w1, w2, w3, (game.field.harbour_of(gs).things as Array).size(), same, mine.size()])
			DirAccess.remove_absolute(SaveGame.path("piertest"))
			game.get_tree().quit()
			return
	print("Pier rules: FAIL no gentle shore found")
	game.get_tree().quit()


## Plan H3: an old save's dockhouse, standing out from the shore (placed by the rule from before v1.200),
## stays where it is, is saved and read back the same, is the harbour's fixed point, and can still be raised.
func _dockhouse_rules() -> void:
	if Engine.has_meta("dhr"):
		return
	Engine.set_meta("dhr", true)
	var b := Towns.book(Towns.active)
	b.purse = int(b.purse) + 2000
	b.stock["stone"] = 500
	b.stock["wood"] = 500
	var dock = null
	for sv in game.field.services:
		if str(sv.kind) == "dock" and not sv.has("site"):
			dock = sv
	for ring in 12:
		for k8 in 12:
			if dock == null and game.field.place_service("dock", Vector2(84, -66) + Vector2.from_angle(TAU * k8 / 12.0) * 5.0 * ring) == "":
				dock = game.field.services[-1]
	if dock == null:
		print("Dockhouse rules: FAIL no dock")
		game.get_tree().quit()
		return
	var tid := int(dock.get("town", 0))
	var d: Vector2 = (dock.dir as Vector2).normalized()
	var none_end: Vector2 = game.field.sea_end_of(dock, 4.0)
	var none_ok: bool = none_end.distance_to((dock.at as Vector2) + d * (PlotField.dock_length() + 4.0)) < 0.01
	var on_shore: String = game.field.place_service("dockhouse", (dock.at as Vector2) + Vector2(-d.y, d.x) * 30.0)
	PlotField.harbour_cfg().dockhouse.on_pier = false
	var why := "no shore"
	var old = null
	for off in [22.0, -22.0, 30.0, -30.0, 40.0, -40.0, 55.0, -55.0]:
		if old == null:
			why = game.field.place_service("dockhouse", (dock.at as Vector2) + Vector2(-d.y, d.x) * float(off))
			if why == "":
				old = game.field.services[-1]
	PlotField.harbour_cfg().dockhouse.on_pier = true
	if old == null:
		print("Dockhouse rules: FAIL the old rule placed no dockhouse at the shore (%s)" % why)
		game.get_tree().quit()
		return
	var saved: bool = SaveGame.save(game.field, "dockhousetest")
	var same := false
	for o in SaveGame.read("dockhousetest").get("services", []):
		if str(o.kind) == "dockhouse" and o.at is Vector2 and (o.at as Vector2).is_equal_approx(old.at) and (o.dir as Vector2).is_equal_approx(old.dir) and not o.has("on"):
			same = true
	DirAccess.remove_absolute(SaveGame.path("dockhousetest"))
	var sz: Array = PlotField.dockhouse_size(1)
	var fixed: bool = (game.field.sea_end_of(dock, 4.0) as Vector2).distance_to((old.at as Vector2) + (old.dir as Vector2).normalized() * (float(sz[1]) + 4.0)) < 0.01
	var counts: bool = game.field.dockhouse_level(tid) == 1
	var raised: String = game.field.raise_dockhouse(old)
	var n0: int = game.field.services.size()
	game.field.set_tool("remove")
	var gone: bool = game.field.remove_service((old.at as Vector2) + (old.dir as Vector2).normalized() * 3.0) and game.field.services.size() == n0 - 1
	var back_end: bool = (game.field.sea_end_of(dock, 4.0) as Vector2).distance_to(none_end) < 0.01
	# carriers bring the boats' goods to where the dockhouse's own pier meets the shore
	var haul_ok := false
	var haul_words := "no gentle shore found for a second pier"
	var dock_spot: Vector2 = game.field.haul_spot(tid)
	for ring in range(40, 420, 12):
		for k in 48:
			if haul_words.begins_with("no gentle"):
				var c: Vector2 = (b.at as Vector2) + Vector2.from_angle(TAU * k / 48.0) * float(ring)
				if absf(game.field.height(c.x, c.y)) > 1.5 or c.distance_to(dock.at) < 60.0:
					continue
				var sn: Dictionary = game.field.shore_snap(c)
				if not bool(sn.ok) or (sn.at as Vector2).distance_to(dock.at) < 60.0:
					continue
				var pl: Dictionary = game.field.pier_plan(sn.at, (sn.at as Vector2) + (sn.dir as Vector2) * 16.8)
				if str(pl.why) != "" or game.field.place_pier(pl) != "":
					continue
				var pr: Dictionary = game.field.services[-1]
				var w3: String = game.field.place_service("dockhouse", (pr.at as Vector2) + (pr.dir as Vector2) * (Piers.length(int(pr.n)) + 1.0))
				haul_ok = w3 == "" and dock_spot.is_equal_approx(dock.at) and (game.field.haul_spot(tid) as Vector2).is_equal_approx(pr.at)
				haul_words = "a pier %.0f m from the dock with a dockhouse on its head ('%s'): goods for the boats go to that pier's landing: %s" % [(pr.at as Vector2).distance_to(dock.at), w3, haul_ok]
	var good: bool = none_ok and on_shore != "" and saved and same and fixed and counts and raised == "" and gone and back_end and haul_ok
	print("Dockhouse rules, carriers: %s" % haul_words)
	print("Dockhouse rules: %s. No dockhouse: boats use the dock's end: %s. The new rule on the shore says '%s'. An old save's dockhouse at the shore (%.0f m from the dock): saved and read back the same: %s; it is the fixed point: %s; it counts as level 1: %s; raised: '%s'; taken away: %s, and boats use the dock's end again: %s" % [
		"PASS" if good else "FAIL", none_ok, on_shore, (old.at as Vector2).distance_to(dock.at), same, fixed, counts, raised, gone, back_end])
	game.get_tree().quit()


func _dh_shot(tag: String, h: Dictionary, dist := 60.0, pitch := -30.0, turn := 140.0) -> void:
	for wa in OS.get_cmdline_user_args():
		if wa.begins_with("--dockhouseshots=") and dist <= 0.0:   # the screen as it is
			for i in 4:
				await game.get_tree().process_frame
			game.get_viewport().get_texture().get_image().save_png(wa.trim_prefix("--dockhouseshots=") + tag + ".png")
		elif wa.begins_with("--dockhouseshots="):
			game.field.set_tool("select")
			game.field.close_picker()
			var hd: Vector2 = (h.dir as Vector2).normalized()
			var mid: Vector2 = (h.at as Vector2) + hd * 5.0
			game.cam.set_view({"target": Vector3(mid.x, 2.0, mid.y), "yaw": rad_to_deg(atan2(hd.x, hd.y)) + turn, "pitch": pitch, "dist": dist, "fov": 50.0})
			for i in 8:
				await game.get_tree().process_frame
			game.get_viewport().get_texture().get_image().save_png(wa.trim_prefix("--dockhouseshots=") + tag + ".png")


## Click the Dockhouse card, then the spot; returns {"ok", "note", "hint": the words while aiming, "s"}.
func _dh_place(click: Vector2, look_dist := 60.0) -> Dictionary:
	var why := await _in_build("dockhouse")
	if why != "":
		return {"ok": false, "note": why, "hint": "", "s": {}}
	await _in_look(click, look_dist)
	var n0: int = game.field.services.size()
	await _in_move(_pier_sea(click))
	await _in_move(_pier_sea(click) + Vector2(1, 0))
	for fr in 3:
		await game.get_tree().process_frame
	var hint: String = game.field.note
	var ghost: Dictionary = game.field._ghost.duplicate()
	await _in_click(_pier_sea(click))
	for fr in 3:
		await game.get_tree().process_frame
	var built: bool = game.field.services.size() == n0 + 1 and str(game.field.services[-1].kind) == "dockhouse"
	return {"ok": built, "hint": hint, "ghost": ghost, "note": str(game.field.note), "s": game.field.services[-1] if built else {}}


## Plan H3 (v1.200): the dockhouse on a pier, in the whole scripted game, by input events.
## --dockhouseshots=<prefix> saves pictures.
func _dockhouse_test() -> void:
	if Engine.has_meta("dh_done"):
		return
	Engine.set_meta("dh_done", true)
	var out := PackedStringArray()
	var ok := true
	var names: Dictionary = game.field.town_names()
	var Z: Dictionary = PlotField.harbour_cfg().dockhouse
	# the towns: one whose scripted dockhouse stands on its dock, one with a dock and no dockhouse
	var with_dh = null
	var bare = null
	for sv in game.field.services:
		if str(sv.kind) == "dock" and not sv.has("site"):
			if game.field._dockhouse_of(int(sv.get("town", 0))) != null and with_dh == null:
				with_dh = sv
			elif game.field._dockhouse_of(int(sv.get("town", 0))) == null and bare == null:
				bare = sv
	if with_dh == null or bare == null:
		print("Dockhouse test: FAIL the scripted game wants a town with a dockhouse and one with a dock and none (%s, %s)" % [with_dh != null, bare != null])
		game.get_tree().quit()
		return
	# 1. the scripted game's own dockhouse: on its dock, and the routes use its spot
	var dh0: Dictionary = game.field._dockhouse_of(int(with_dh.town))
	var d0: Vector2 = (with_dh.dir as Vector2).normalized()
	var on_dock: bool = (dh0.at as Vector2).distance_to((with_dh.at as Vector2) + d0 * PlotField.dock_length()) < 0.1 and (dh0.dir as Vector2).dot(d0) > 0.999
	var far0: Vector2 = (dh0.at as Vector2) + d0 * float(PlotField.dockhouse_size(int(dh0.get("level", 1)))[1])
	var uses := 0
	var sea_routes := 0
	for r in Routes.list:
		if not Routes.is_land(r) and (int(r.from) == int(with_dh.town) or int(r.to) == int(with_dh.town)) and game.field._dock_of(int(r.from)) != null and game.field._dock_of(int(r.to)) != null:
			sea_routes += 1
			var off := 5.0 + 3.0 * (int(r.id) % 3)
			var mine: Vector2 = game.field.sea_end_of(with_dh, off)
			if absf(mine.distance_to(far0) - off) < 0.05 and (mine - far0).dot(d0) > 0.0:
				uses += 1
	var g1: bool = on_dock and sea_routes > 0 and uses == sea_routes
	ok = ok and g1
	out.append("%s: the scripted game's dockhouse (level %d) stands on its dock's end: %s; its %d sea routes leave from beyond the dockhouse: %d" % [str(names[int(with_dh.town)]), int(dh0.get("level", 1)), on_dock, sea_routes, uses])
	await _dh_shot("1-scripted-dockhouse", dh0, 75.0)
	# 2. a harbour with no dockhouse still runs
	var tb := int(bare.town)
	game.field.show_town(tb)
	var b := Towns.book(tb)
	b.stock["stone"] = int(b.stock.get("stone", 0)) + 3000
	b.stock["wood"] = int(b.stock.get("wood", 0)) + 300
	b.purse = int(b.purse) + 30000
	var d: Vector2 = (bare.dir as Vector2).normalized()
	var side := Vector2(-d.y, d.x)
	var DL := PlotField.dock_length()
	var end_was: Vector2 = game.field.sea_end_of(bare, 5.0)
	var runs := 0
	for r in Routes.list:
		if not Routes.is_land(r) and (int(r.from) == tb or int(r.to) == tb):
			runs += 1
	var bk := Towns.book(tb)
	var carried := 0
	for r in Routes.list:
		if not Routes.is_land(r) and int(r.from) == tb:
			bk.stock[str(r.good)] = int(bk.stock.get(str(r.good), 0)) + 60
	_save_test_days(3)
	for r in Routes.list:
		if not Routes.is_land(r) and (int(r.from) == tb or int(r.to) == tb):
			carried += int(r.get("total", r.get("last", 0)))
	var g2: bool = end_was.distance_to((bare.at as Vector2) + d * (DL + 5.0)) < 0.05 and runs > 0
	ok = ok and g2
	out.append("%s has a dock and no dockhouse: its %d sea routes use the dock's end (%s); 3 days played, carried so far %d" % [str(names[tb]), runs, g2, carried])
	# 3. the card; a click on the shore is refused with the reason
	game.field.set_tool("select")
	var shore_pt: Vector2 = (bare.at as Vector2) + side * 26.0 - d * 3.0
	for fr in 4:
		await game.get_tree().process_frame
	await _in_click((game.field.game_ui.tool_buttons["place"] as Control).get_global_rect().get_center())
	for fr in 3:
		await game.get_tree().process_frame
	if game.field.game_ui.find_child("Card_dockhouse", true, false) == null:
		await _in_press("Group_harbour")
	var card := game.field.game_ui.find_child("Card_dockhouse", true, false) as Button
	var card_text: String = card.tooltip_text.replace("\n", " / ") if card != null and card.is_visible_in_tree() else "MISSING"
	var r0 := await _dh_place(shore_pt)
	var g3: bool = not bool(r0.ok) and str(r0.note) == str(Z.words.where) and str(r0.hint) == str(Z.words.where) and card_text != "MISSING"
	ok = ok and g3
	out.append("menu: Build, group Harbour, card '%s'; a click on the shore, 26 m from the dock: %s ('%s')" % [card_text, "nothing built" if not bool(r0.ok) else "BUILT", str(r0.note)])
	# 4. a pier drawn by clicks (a T from the dock's side), and the dockhouse on its head
	var p_from: Vector2 = (bare.at as Vector2) + d * (DL - 2.0)   # where a pier may leave this dock: a side if there is water, else straight on
	var p_to: Vector2 = (bare.at as Vector2) + d * (DL + 12.0)
	var p_side := 0.0
	for c in [[8.4, 1.0], [8.4, -1.0], [6.0, 1.0], [6.0, -1.0], [3.6, 1.0], [3.6, -1.0]]:
		var a0: Vector2 = (bare.at as Vector2) + d * float(c[0])
		var a1: Vector2 = a0 + side * float(c[1]) * (1.2 + 12.0)
		if p_side == 0.0 and str(game.field.pier_plan(a0, a1).why) == "":
			p_from = a0
			p_to = a1
			p_side = float(c[1])
	var r1 := await _pier_draw(p_from, p_to)
	var pier: Dictionary = r1.s
	var g4 := false
	var h1 := {}
	if bool(r1.ok):
		var pd: Vector2 = (pier.dir as Vector2).normalized()
		var plen := Piers.length(int(pier.n))
		var coin0 := int(b.purse)
		var rh := await _dh_place((pier.at as Vector2) + pd * (plen + 1.5))
		h1 = rh.s
		g4 = bool(rh.ok) and (h1.at as Vector2).distance_to((pier.at as Vector2) + pd * plen) < 0.05 and (h1.dir as Vector2).dot(pd) > 0.999 and str(h1.get("on", "")) == "pier" \
			and int(b.purse) == coin0 - Coin.cost("dockhouse") and str(rh.hint).begins_with("Click to build here") and rh.ghost.has("dir") and str(rh.ghost.why) == ""
		out.append("a pier of %.1f m drawn by clicks from the dock's side; a click just beyond its head: %s; while aiming: '%s'; paid %d coin" % [plen, "the dockhouse stands on the head, running straight on" if g4 else "FAILED (%s)" % str(rh.note), str(rh.hint), coin0 - int(b.purse)])
	else:
		out.append("the pier was not built: %s" % str(r1.note))
	ok = ok and g4
	if not g4:
		print("Dockhouse test: FAIL (input events only)\n  %s" % "\n  ".join(out))
		game.get_tree().quit()
		return
	# 5. it is the harbour's fixed point: the same routes now leave from beyond it
	var far1: Vector2 = (h1.at as Vector2) + (h1.dir as Vector2) * float(PlotField.dockhouse_size(1)[1])
	var end_now: Vector2 = game.field.sea_end_of(bare, 5.0)
	var courses_ok := 0
	var course_n := 0
	for r in Routes.list:
		if not Routes.is_land(r) and (int(r.from) == tb or int(r.to) == tb):
			var da = game.field._dock_of(int(r.from))
			var db = game.field._dock_of(int(r.to))
			if da == null or db == null:
				continue
			course_n += 1
			var off := 5.0 + 3.0 * (int(r.id) % 3)
			var path: PackedVector2Array = game.field.sea_path(game.field.sea_end_of(da, off), game.field.sea_end_of(db, off))
			var mine_end: Vector2 = path[0] if int(r.from) == tb else path[path.size() - 1]
			if path.size() >= 2 and mine_end.distance_to(far1 + (h1.dir as Vector2) * off) < 0.6:
				courses_ok += 1
	_save_test_days(2)
	var stopped := 0
	for r in Routes.list:
		if not Routes.is_land(r) and (int(r.from) == tb or int(r.to) == tb) and (bool(r.get("no_berth", false)) or bool(r.get("no_depth", false))):
			stopped += 1
	var g5: bool = end_now.distance_to(far1 + (h1.dir as Vector2) * 5.0) < 0.05 and course_n > 0 and courses_ok == course_n and stopped == 0
	ok = ok and g5
	out.append("fixed point: boats now stand off beyond the dockhouse, %.1f m from where they did: %s; %d of %d courses start or end there and find a way by sea; 2 days played, routes stopped: %d" % [end_now.distance_to(end_was), g5, courses_ok, course_n, stopped])
	await _dh_shot("2-level-1-on-a-pier-head", h1)
	# 6. raised to each level by the button on its panel
	var levels := PackedStringArray()
	var all_levels := true
	var panel_faults := -1
	for lv in range(2, int(Z.levels.size()) + 1):
		game.field.set_tool("select")
		game.field.close_picker()
		var mid: Vector2 = (h1.at as Vector2) + (h1.dir as Vector2) * 3.0
		await _in_look(mid, 55.0)
		await _in_click(_pier_sea(mid))
		for fr in 4:
			await game.get_tree().process_frame
		if lv == 2:
			await _dh_shot("2b-its-panel", h1, 0.0)
			panel_faults = game.field.game_ui.check(game.field.picker) if game.field.picker != null and game.field.picker.visible else -1
		var pressed: bool = game.field.picker != null and game.field.picker.visible and await _in_press("RaiseLevel", game.field.picker)
		for fr in 4:
			await game.get_tree().process_frame
		var up: bool = pressed and int(h1.level) == lv
		all_levels = all_levels and up
		levels.append("%d %s" % [lv, "yes" if up else "NO"])
		await _dh_shot("%d-level-%d" % [lv + 1, lv], h1, 70.0)
	var far5: Vector2 = game.field.sea_end_of(bare, 5.0)
	var g6: bool = all_levels and absf(far5.distance_to(h1.at) - (float(PlotField.dockhouse_size(5)[1]) + 5.0)) < 0.05
	ok = ok and g6
	var faults: int = panel_faults
	ok = ok and faults == 0
	out.append("raised by clicks on its panel's button, level by level: %s; boats stand off beyond the bigger house: %s; the panel: %d layout faults" % [", ".join(levels), g6, faults])
	await _dh_shot("7-level-5-from-above", h1, 80.0, -80.0, 180.0)
	# 7. a second one on a side of the dock: at a right angle
	var os := -1.0 if p_side >= 0.0 else 1.0                  # the side the pier does not leave from
	var side_click: Vector2 = (bare.at as Vector2) + d * 8.4 + side * os * 2.6
	for along in [10.8, 8.4, 6.0, 13.0]:
		for sd in [os, -os]:
			var q: Vector2 = (bare.at as Vector2) + d * float(along) + side * float(sd) * 2.6
			var sp: Dictionary = game.field.dockhouse_spot(q)
			if os != 0.0 and bool(sp.ok) and absf((sp.dir as Vector2).dot(d)) < 0.001:
				side_click = q
				os = 0.0
	var r2 := await _dh_place(side_click)
	var g7: bool = bool(r2.ok) and absf((r2.s.dir as Vector2).dot(d)) < 0.001 and Piers.dist(Piers.line_of(bare, DL - Piers.head()), r2.s.at) < 0.05
	ok = ok and g7
	out.append("a click beside the dock's walkway: %s" % ["a dockhouse against its side, running out at a right angle" if g7 else "FAILED (%s)" % str(r2.note)])
	if g7:
		await _dh_shot("8-on-a-dock-side", r2.s, 60.0)
	# 8. no room: the same spot again
	var r3 := await _dh_place(side_click)
	var g8: bool = not bool(r3.ok) and str(r3.note).contains("no room")
	ok = ok and g8
	out.append("the same spot again: %s ('%s')" % ["refused" if not bool(r3.ok) else "BUILT", str(r3.note)])
	# 9. the pier cannot be taken away under the dockhouse; the dockhouse can
	game.field.set_tool("delete")
	var n1: int = game.field.services.size()
	await _in_look((pier.at as Vector2) + (pier.dir as Vector2) * 4.0, 50.0)
	await _in_click(_pier_sea((pier.at as Vector2) + (pier.dir as Vector2) * 4.0))
	var kept: bool = game.field.services.size() == n1
	var kept_words: String = game.field.note
	await _in_look((h1.at as Vector2) + (h1.dir as Vector2) * 6.0, 50.0)
	await _in_click(_pier_sea((h1.at as Vector2) + (h1.dir as Vector2) * 6.0))
	var gone: bool = game.field.services.size() == n1 - 1 and not game.field.services.has(h1)
	var g9: bool = kept and gone and kept_words.contains("dockhouse")
	ok = ok and g9
	out.append("Remove tool: a click on the pier under the dockhouse: %s ('%s'); a click on the dockhouse: %s" % ["kept" if kept else "TAKEN", kept_words, "taken away" if gone else "STILL THERE"])
	game.field.set_tool("select")
	print("Dockhouse test: %s (input events only)\n  %s" % ["PASS" if ok else "FAIL", "\n  ".join(out)])
	game.get_tree().quit()


func _pier_test() -> void:
	if Engine.has_meta("pier_done"):
		return
	Engine.set_meta("pier_done", true)
	var out := PackedStringArray()
	var ok := true
	var dock = null
	for sv in game.field.services:
		if str(sv.kind) == "dock" and not sv.has("site"):
			dock = sv
			break
	if dock == null:                                          # the scripted game has not built its dock yet: put it where its plan does
		Towns.book(Towns.active).purse = int(Towns.book(Towns.active).purse) + 200
		for ring in 12:
			for k8 in 12:
				if dock == null and game.field.place_service("dock", Vector2(84, -66) + Vector2.from_angle(TAU * k8 / 12.0) * 5.0 * ring) == "":
					dock = game.field.services[-1]
		for fr in 4:
			await game.get_tree().process_frame
	if dock == null:
		print("Pier test: FAIL no dock in the scripted game")
		game.get_tree().quit()
		return
	var tid := int(dock.get("town", 0))
	game.field.show_town(tid)
	var b := Towns.book(tid)
	b.stock["stone"] = int(b.stock.get("stone", 0)) + 300
	b.stock["wood"] = int(b.stock.get("wood", 0)) + 300
	var d: Vector2 = (dock.dir as Vector2).normalized()
	var side := Vector2(-d.y, d.x)
	var DL := PlotField.dock_length()
	var paid_ok := func(r: Dictionary, n_want: int, shore: bool) -> bool:
		if not bool(r.ok):
			return false
		var c := Piers.cost(int(r.s.n), shore)
		return (n_want < 0 or int(r.s.n) == n_want) and int(r.s.paid.wood) == int(c.wood) and int(r.s.paid.stone) == int(c.stone)
	# 1. the card on the Build menu
	game.field.set_tool("select")
	for fr in 4:
		await game.get_tree().process_frame
	await _in_click((game.field.game_ui.tool_buttons["place"] as Control).get_global_rect().get_center())
	for fr in 3:
		await game.get_tree().process_frame
	if game.field.game_ui.find_child("Card_pier", true, false) == null:
		await _in_press("Group_harbour")
	var card := game.field.game_ui.find_child("Card_pier", true, false) as Button
	var card_text: String = card.tooltip_text.replace("\n", " / ") if card != null else ""
	var card_ok: bool = card != null and card.is_visible_in_tree() and card.icon != null and card.tooltip_text.contains(Coin.price("pier"))
	card_ok = card_ok and await _in_press("Card_pier") and game.field.place_kind == "pier" and game.field.tool == "place"
	ok = ok and card_ok
	out.append("menu: Build, group Harbour, card '%s': %s; hint '%s'" % [card_text, "there with its picture, and a click takes the tool" if card_ok else "MISSING OR DOES NOT ANSWER", game.field.tool_hint().left(70)])
	# 2. straight on from the old dock's head, 14.4 m more (4 lengths + head = 14.4)
	var w0 := int(b.stock.wood)
	var s0 := int(b.stock.stone)
	var head_mid: Vector2 = (dock.at as Vector2) + d * (DL - 2.0)
	var r1 := await _pier_draw(head_mid, (dock.at as Vector2) + d * (DL + 14.4))
	var g1: bool = paid_ok.call(r1, 4, false) and str(r1.s.from) == "pier" and (r1.s.at as Vector2).distance_to((dock.at as Vector2) + d * DL) < 0.05 and (r1.s.dir as Vector2).dot(d) > 0.999 \
		and int(b.stock.wood) == w0 - int(r1.s.paid.wood) and int(b.stock.stone) == s0 - int(r1.s.paid.stone) and str(r1.hint).contains("Click to build") and str(r1.hint).contains("wood")
	ok = ok and g1
	out.append("straight on from the old dock's head: %s; while aiming the panel said '%s'; paid %s" % ["built, 14.4 m" if g1 else "FAILED (%s)" % str(r1.note), str(r1.hint), Piers.price(r1.s.get("paid", {})) if bool(r1.ok) else "-"])
	# 3. a T from the dock's side, short (1 length + head = 7.2 m)
	var r2 := await _pier_draw((dock.at as Vector2) + d * 6.0, (dock.at as Vector2) + d * 6.0 + side * (1.2 + 7.2))
	var g2: bool = paid_ok.call(r2, 1, false) and absf((r2.s.dir as Vector2).dot(d)) < 0.001
	ok = ok and g2
	out.append("a T from the old dock's side: %s; paid %s" % ["built at a right angle, 7.2 m" if g2 else "FAILED (%s)" % str(r2.note), Piers.price(r2.s.get("paid", {})) if bool(r2.ok) else "-"])
	# 4. an L from the new pier's head, the other way, longer (6 lengths + head = 19.2 m)
	var g3 := false
	var r3 := {"ok": false, "note": "the first pier was not built"}
	if bool(r1.ok):
		var end1: Vector2 = (r1.s.at as Vector2) + d * (Piers.length(int(r1.s.n)) - 2.4)
		r3 = await _pier_draw(end1, end1 - side * (2.4 + 19.2))
		g3 = paid_ok.call(r3, 6, false) and (r3.s.dir as Vector2).dot(-side) > 0.999
	ok = ok and g3
	out.append("an L from the new pier's head: %s; paid %s" % ["built at a right angle, 19.2 m" if g3 else "FAILED (%s)" % str(r3.note), Piers.price(r3.s.get("paid", {})) if bool(r3.ok) else "-"])
	var by_len: bool = g1 and g2 and g3 and int(r2.s.paid.wood) < int(r1.s.paid.wood) and int(r1.s.paid.wood) < int(r3.s.paid.wood) and int(r2.s.paid.stone) < int(r3.s.paid.stone)
	ok = ok and by_len
	out.append("cost by length: 7.2 m %s, 14.4 m %s, 19.2 m %s: %s" % [Piers.price(r2.s.get("paid", {})) if g2 else "-", Piers.price(r1.s.get("paid", {})) if g1 else "-", Piers.price(r3.s.get("paid", {})) if g3 else "-", "longer costs more" if by_len else "WRONG"])
	var hb: Dictionary = game.field.harbour_of(dock)
	var one: bool = (hb.things as Array).size() == 4
	ok = ok and one
	out.append("one harbour: the dock and its %d piers, %.0f m of deck: %s" % [int(hb.piers), float(hb.metres), "joined" if one else "NOT JOINED"])
	await _pier_shot("1-dock-straight-T-L", (dock.at as Vector2) + d * 16.0, rad_to_deg(atan2(d.x, d.y)) + 140.0, 62.0)
	await _pier_shot("2-dock-from-above", (dock.at as Vector2) + d * 16.0, rad_to_deg(atan2(d.x, d.y)) + 180.0, 70.0, -80.0)
	# 5. from the shore: a gentle one and a steep one
	var gentle := {}
	var steep := {}
	var isl := Island.which((dock.at as Vector2).x, (dock.at as Vector2).y)
	for ring in range(40, 420, 12):
		for k in 48:
			var c: Vector2 = (dock.at as Vector2) + Vector2.from_angle(TAU * k / 48.0) * float(ring)
			if Island.which(c.x, c.y) != isl or absf(game.field.height(c.x, c.y)) > 1.5:
				continue
			var sn: Dictionary = game.field.shore_snap(c)
			if not bool(sn.ok):
				continue
			var far := false
			for sv in game.field.services:
				if (sv.at as Vector2).distance_to(sn.at) < (95.0 if str(sv.kind) in ["dock", "pier"] else 30.0):
					far = true
			for other in [gentle, steep]:
				if not other.is_empty() and (other.at as Vector2).distance_to(sn.at) < 90.0:
					far = true
			var deep: float = -game.field.height(sn.at.x + sn.dir.x * 10.0, sn.at.y + sn.dir.y * 10.0)
			var end: Vector2 = (sn.at as Vector2) + (sn.dir as Vector2) * 24.0
			if far or str(game.field.pier_plan(sn.at, end).why) != "":
				continue
			if deep < 1.6 and gentle.is_empty():
				gentle = {"at": sn.at, "to": end, "deep": deep, "dir": sn.dir}
			if deep > 4.0 and steep.is_empty():
				steep = {"at": sn.at, "to": end, "deep": deep, "dir": sn.dir}
		if not gentle.is_empty() and not steep.is_empty():
			break
	var num := 3
	for pair in [["gentle", gentle], ["steep", steep]]:
		var S: Dictionary = pair[1]
		if S.is_empty():
			ok = false
			out.append("from a %s shore: NO SUCH SHORE FOUND near the town" % str(pair[0]))
			continue
		var r := await _pier_draw(S.at, S.to)
		var g: bool = paid_ok.call(r, -1, true) and str(r.s.from) == "shore" and int(r.s.paid.stone) == int(Piers.cost(int(r.s.n), false).stone) + int(Piers.cfg.cost.stone_shore)
		ok = ok and g
		out.append("from a %s shore (the sea bed %.1f m down, 10 m out): %s; paid %s" % [str(pair[0]), float(S.deep), ("built, %.1f m" % Piers.length(int(r.s.n))) if g else "FAILED (%s)" % str(r.note), Piers.price(r.s.get("paid", {})) if bool(r.ok) else "-"])
		var sd: Vector2 = S.dir
		await _pier_shot("%d-%s-shore" % [num, str(pair[0])], (S.at as Vector2) + sd * 10.0, rad_to_deg(atan2(sd.x, sd.y)) + 320.0, 52.0, -30.0)
		num += 1
		if str(pair[0]) == "gentle" and g:                      # and a T and an L of its own
			var gs: Dictionary = r.s
			var gd: Vector2 = (gs.dir as Vector2)
			var gp := Vector2(-gd.y, gd.x)
			var mid: Vector2 = (gs.at as Vector2) + gd * 8.4
			var rt := await _pier_draw(mid, mid + gp * 12.0)
			var endg: Vector2 = (gs.at as Vector2) + gd * (Piers.length(int(gs.n)) - 2.4)
			var rl := await _pier_draw(endg, endg + gp * 14.0)
			var gg: bool = bool(rt.ok) and bool(rl.ok)
			ok = ok and gg
			out.append("a T and an L from that shore pier: %s" % ("both built" if gg else "FAILED (%s / %s)" % [str(rt.note), str(rl.note)]))
			if gg:                                                   # a branch of the T that would run through the L: refused in red
				var n_x: int = game.field.services.size()
				var tx: Vector2 = (rt.s.at as Vector2) + (rt.s.dir as Vector2) * 2.4
				var rx := await _pier_draw(tx, tx + gd * 18.0)
				var gx: bool = not bool(rx.ok) and game.field.services.size() == n_x and str(rx.hint).contains("run through the pier")
				ok = ok and gx
				out.append("a branch of the T drawn across the L: '%s': %s" % [str(rx.hint), "refused, nothing built" if gx else "NOT REFUSED"])
			await _pier_shot("%d-shore-pier-T-L" % num, (gs.at as Vector2) + gd * 12.0, rad_to_deg(atan2(gd.x, gd.y)) + 320.0, 60.0, -38.0)
			num += 1
	# 6. refusals, in red with a reason; right-click starts again
	var n_before: int = game.field.services.size()
	await _in_build("pier")
	var S2: Dictionary = gentle if not gentle.is_empty() else steep
	var refused := false
	var again := false
	var poor := false
	if not S2.is_empty():
		var from: Vector2 = (S2.at as Vector2) + Vector2(-(S2.dir as Vector2).y, (S2.dir as Vector2).x) * 40.0
		var sn2: Dictionary = game.field.shore_snap(from)
		if bool(sn2.ok):
			await _in_look(sn2.at, 60.0)
			await _in_click(_pier_sea(sn2.at))
			await _in_move(_pier_sea((sn2.at as Vector2) - (sn2.dir as Vector2) * 20.0))
			await _in_move(_pier_sea((sn2.at as Vector2) - (sn2.dir as Vector2) * 20.0) + Vector2(1, 0))
			var red: String = game.field.note
			await _in_click(_pier_sea((sn2.at as Vector2) - (sn2.dir as Vector2) * 20.0))
			refused = red.contains("over land") and game.field.services.size() == n_before
			out.append("drawn inland: '%s': %s" % [red, "refused, nothing built" if refused else "NOT REFUSED"])
			await _in_click(_pier_sea(sn2.at))
			var begun: bool = game.field.pier_pts.size() == 1
			await _in_click(_pier_sea((sn2.at as Vector2) + (sn2.dir as Vector2) * 5.0), MOUSE_BUTTON_RIGHT)
			again = begun and game.field.pier_pts.is_empty() and game.field.tool == "place"
			out.append("a right-click after the first click: %s ('%s')" % ["starts again, the tool stays" if again else "DID NOT START AGAIN", str(game.field.note)])
			var keep_w := int(b.stock.wood)
			b.stock["wood"] = 3
			await _in_click(_pier_sea(sn2.at))
			await _in_move(_pier_sea((sn2.at as Vector2) + (sn2.dir as Vector2) * 30.0))
			await _in_move(_pier_sea((sn2.at as Vector2) + (sn2.dir as Vector2) * 30.0) + Vector2(1, 0))
			var red2: String = game.field.note
			await _in_click(_pier_sea((sn2.at as Vector2) + (sn2.dir as Vector2) * 30.0))
			poor = red2.contains("wood and") and game.field.services.size() == n_before
			out.append("with 3 wood in the town: '%s': %s" % [red2, "refused, nothing built" if poor else "NOT REFUSED"])
			b.stock["wood"] = keep_w
	ok = ok and refused and again and poor
	# 7. through another pier: the L drawn again from the T, across the dock
	if g2:
		var t_end: Vector2 = (r2.s.at as Vector2) + (r2.s.dir as Vector2) * 5.0
		var plan: Dictionary = game.field.pier_plan(t_end, t_end + d * 40.0)
		var plan2: Dictionary = game.field.pier_plan((dock.at as Vector2) + d * 3.6 - side * 1.0, (dock.at as Vector2) + d * 3.6 - side * 30.0)
		var plan3: Dictionary = game.field.pier_plan((dock.at as Vector2) + d * 8.4 - side * 1.0, (dock.at as Vector2) + d * 8.4 - side * 12.0)
		out.append("by the rules: a branch of the T running along the dock is '%s'; a second T on the far side at 3.6 m is '%s', at 8.4 m '%s'" % [str(plan.why) if str(plan.why) != "" else "allowed (it clears the dock)", str(plan2.why) if str(plan2.why) != "" else "allowed", str(plan3.why) if str(plan3.why) != "" else "allowed"])
	# 8. taking one away gives part back
	if g2:
		var w1 := int(b.stock.wood)
		var took: bool = game.field.remove_service((r2.s.at as Vector2) + (r2.s.dir as Vector2) * 4.0)
		var back := Piers.back(r2.s.paid, float(Coin.cfg.refund_share))
		var g8: bool = took and int(b.stock.wood) == w1 + int(back.wood)
		ok = ok and g8
		out.append("taking the T away: %s" % (("gone, %s came back" % Piers.price(back)) if g8 else "FAILED"))
		var held: bool = not game.field.remove_service((dock.at as Vector2))
		out.append("taking the dock away while a pier leaves from it: %s ('%s')" % ["refused" if held else "ALLOWED", str(game.field.note)])
		ok = ok and held
	if g1:                                                    # a click on a pier opens its panel
		game.field.set_tool("select")
		var mid1: Vector2 = (r1.s.at as Vector2) + d * 6.0
		await _in_look(mid1, 45.0)
		await _in_click(game.get_viewport().get_camera_3d().unproject_position(Vector3(mid1.x, 1.2, mid1.y)))
		for fr in 4:
			await game.get_tree().process_frame
		var open: bool = game.field.picker != null and game.field.picker.visible
		var faults: int = game.field.game_ui.check(game.field.picker) if open else 99
		ok = ok and open and faults == 0
		out.append("a click on a pier: its panel %s (%d layout faults)" % ["opens" if open else "DOES NOT OPEN", faults])
		for wa in OS.get_cmdline_user_args():
			if wa.begins_with("--piershots="):
				game.get_viewport().get_texture().get_image().save_png(wa.trim_prefix("--piershots=") + "9-panel.png")
	print("Pier test: %s (input events only)\n  %s" % ["PASS" if ok else "FAIL", "\n  ".join(out)])
	game.get_tree().quit()


## R9: a ramp by a fishing house (its boat lives on it), and one far from any (it stands empty).
func _ramp_test() -> void:
	var boats: Dictionary = game.field.trade.get("boats", {})
	var fishers := []
	for h in game.field.plots.houses:
		if h.kind != "annex" and boats.has(game.field.house_id(h)):
			fishers.append(h)
	if fishers.is_empty():
		print("Ramp test: FAIL no fishing family in this town yet")
		game.get_tree().quit()
		return
	for tid in Towns.ids():
		Towns.book(tid).purse = 99999
		Towns.book(tid).stock["stone"] = 999
		Towns.book(tid).stock["wood"] = 999
	var ok := true
	var first: Dictionary = fishers[0]
	var sp = game.field.shore_point(first.m)
	var why: String = game.field.place_service("slipway", sp, true)
	var near_ramp: Dictionary = game.field.services[-1] if why == "" else {}
	print("Ramp test: a ramp on the shore by the fishing house at %s: %s" % [str(first.m), "placed at " + str(near_ramp.get("at")) if why == "" else "NOT placed: " + why])
	ok = ok and why == ""
	# a second ramp, further than landing reach from every fishing house
	var reach := float(game.field.harbour_cfg().landing_within)
	var far_ramp := {}
	for k in 72:
		if not far_ramp.is_empty():
			break
		for dist in [160.0, 220.0, 300.0, 400.0]:
			var q: Vector2 = (first.m as Vector2) + Vector2.from_angle(TAU * k / 72.0) * float(dist)
			var sq = game.field.shore_point(q)
			if sq == null:
				continue
			var clear := true
			for h in fishers:
				clear = clear and (h.m as Vector2).distance_to(sq) > reach + 5.0
			if clear and game.field.place_service("slipway", sq, true) == "":
				far_ramp = game.field.services[-1]
				break
	print("Ramp test: a second ramp %s" % ("placed at %s, further than %d m from every fishing house" % [str(far_ramp.at), int(reach)] if not far_ramp.is_empty() else "could NOT be placed away from the fishing houses"))
	ok = ok and not far_ramp.is_empty()
	game.field._boats_sig = ""
	game.field._draw_boats()
	var on_ramp := []
	var afloat := 0
	for b in game.field.boats_node.get_children():
		if b.is_queued_for_deletion():
			continue
		if b.has_meta("ramp") and (b.get_meta("ramp").at as Vector2).distance_to(near_ramp.get("at", Vector2.INF)) < 0.01:   # (boats drawn up on a beach slide the same way)
			on_ramp.append(b)
		else:
			afloat += 1
	var fixed := 0                                            # the old boat drawn as part of the ramp
	for c in game.field.services_node.get_children():
		if str(c.get_meta("svc_kind", "")) == "slipway" and not c.is_queued_for_deletion():
			for g in c.get_children():
				fixed += 1 if str(g.name).to_lower().contains("gozzo") else 0
			print("Ramp test: the ramp at %s: landing %.1f m back from its top, %s" % [str(c.get_meta("svc_at")), float(c.get_meta("landing_back", -1.0)),
				"meeting the ground" if bool(c.get_meta("landing_met", false)) else "ending in steps (the ground was not met)"])
			ok = ok and c.has_meta("landing_back") and c.get_node_or_null("RampStone") != null
	print("Ramp test: %d fishing families with boats; %d boat(s) live on a ramp, %d moored off the shore as before; %d fixed boats drawn on ramps" % [fishers.size(), on_ramp.size(), afloat, fixed])
	ok = ok and on_ramp.size() == 1 and fixed == 0
	if on_ramp.size() == 1:
		var boat: Node3D = on_ramp[0]
		var R: Dictionary = boat.get_meta("ramp")
		ok = ok and (R.at as Vector2).distance_to(near_ramp.at) < 0.01
		print("Ramp test: its ramp is the one by the fishing house: %s; it floats free %.0f m out; it %s" % [str((R.at as Vector2).distance_to(near_ramp.at) < 0.01), float(R.launch),
			"sails to fish" if bool(boat.get_meta("sails")) else "CANNOT sail from here (no deep course)"])
		ok = ok and bool(boat.get_meta("sails"))
		game.field.fishing_day().look()
		var S: Dictionary = game.field.boat_hours(boat, game.field.fish_hours())   # (H1: its own hours)
		var o0 := float(S.out_from)
		var o1 := float(S.out_to)
		var b0 := float(S.back_from)
		var b1 := float(S.back_to)
		var sh := float(S.ramp_share)
		var day := float(Coin.cfg.rent.every_seconds)
		var was := Coin.clock
		var seen := []
		for st in [["before it leaves", o0 * 0.5], ["sliding down", o0 + sh * (o1 - o0) * 0.5], ["sailing out", (o0 + o1) * 0.5 + 0.1 * (o1 - o0)], ["fishing", (o1 + b0) * 0.5], ["hauled up", b1 - sh * (b1 - b0) * 0.5], ["evening", b1 + 0.05]]:
			Coin.clock = float(st[1]) * day
			game.field._sail_boats()
			var base: Transform3D = boat.transform
			var off := Vector2(base.origin.x, base.origin.z).distance_to(R.at)
			var pitch := rad_to_deg(asin(clampf(-base.basis.z.y, -1.0, 1.0)))
			seen.append([off, base.origin.y, pitch])
			print("Ramp test: %s (%.2f of the day): %.1f m from the ramp's top, %.2f m above the sea, bow down %.1f degrees" % [str(st[0]), float(st[1]), off, base.origin.y, pitch])
		Coin.clock = was
		game.field._sail_boats()
		ok = ok and absf(float(seen[0][0]) - 3.0) < 0.2 and float(seen[0][1]) > 0.5 and float(seen[0][2]) > 15.0          # at rest on the stone
		ok = ok and float(seen[1][0]) > 3.2 and float(seen[1][0]) < float(R.launch)                                         # part way down
		ok = ok and float(seen[2][0]) > float(R.launch) and absf(float(seen[2][1])) < 0.5                                  # away, afloat
		ok = ok and float(seen[3][0]) > 15.0
		ok = ok and float(seen[4][0]) > 3.0 and float(seen[4][0]) < float(R.launch) + 0.1                                  # coming back up
		ok = ok and absf(float(seen[5][0]) - 3.0) < 0.2 and float(seen[5][2]) > 15.0
	if OS.get_cmdline_user_args().has("--ramponly"):                    # for pictures
		print("Ramp test: ramps at %s and %s; sea-ward %s and %s" % [str(near_ramp.get("at")), str(far_ramp.get("at")), str(near_ramp.get("dir")), str(far_ramp.get("dir"))])
		return
	print("Ramp test: %s" % ("PASS" if ok else "FAIL"))
	game.get_tree().quit()


func _w1_log(line: String) -> void:
	print("W1 step: " + line)
	var lf := FileAccess.open("/tmp/arr/w1-steps.txt", FileAccess.READ_WRITE if FileAccess.file_exists("/tmp/arr/w1-steps.txt") else FileAccess.WRITE)
	lf.seek_end()
	lf.store_line(line)
	lf.close()


func _w1_test() -> void:
	if Engine.has_meta("w1_before"):
		if Engine.has_meta("w1_two"):
			return
		Engine.set_meta("w1_two", true)
		for fr in 10:
			await game.get_tree().process_frame
		var bq: Vector2 = Engine.get_meta("w1_berth")
		var now: String = game.field.calm_at(bq)
		_w1_log("after a save and a load: the berth is '%s' (was '%s'); the dock's card says '%s'" % [now, str(Engine.get_meta("w1_before")), Calm.words(now)])
		print("W1 test: %s" % ("PASS" if bool(Engine.get_meta("w1_ok")) and now == str(Engine.get_meta("w1_before")) else "FAIL"))
		game.get_tree().quit()
		return
	if Engine.has_meta("w1_done"):
		return
	Engine.set_meta("w1_done", true)
	var ok := true
	game.field.set_tool("select")
	game.field.close_picker()
	var tid: int = int(Towns.ids()[0])
	var b := Towns.book(tid)
	b.stock["stone"] = int(b.stock.get("stone", 0)) + 400
	var dock = game.field._dock_of(tid)
	var L := Piers.line_of(dock, game.field.dock_length() - Piers.head())
	var d: Vector2 = L.dir
	var berth: Vector2 = (L.at as Vector2) + d * (float(L.len) + float(game.field.harbour_cfg().berths.off))
	var bands := []
	var shares := []
	var t0 := Time.get_ticks_msec()
	bands.append(game.field.calm_at(berth))
	shares.append(Calm.open_share(berth, func(p: Vector2) -> bool: return game.field.calm_blocked(p)))
	var calm_ms := Time.get_ticks_msec() - t0
	var arcs := [[-70.0, 70.0], [-165.0, 165.0]]               # walls round the berth, out to sea: first one arc, then most of the way round
	var R := 34.0
	for a in arcs:
		var pts := []
		var ang := float(a[0])
		while ang <= float(a[1]) + 0.01:
			pts.append(berth + d.rotated(deg_to_rad(ang)) * R)
			ang += 20.0
		game.field.services.append({"kind": "breakwall", "at": pts[0], "y": 0.0, "pts": pts, "town": tid, "level": 1})
		game.field._save_services()
		bands.append(game.field.calm_at(berth))
		shares.append(Calm.open_share(berth, func(p: Vector2) -> bool: return game.field.calm_blocked(p)))
	_w1_log("the berth at the head of Porto Vecchio's dock: %s (%.2f of the view open sea), with one wall round its sea side: %s (%.2f), with a second most of the way round: %s (%.2f); working it out took %d ms" % [bands[0], shares[0], bands[1], shares[1], bands[2], shares[2], calm_ms])
	var rank := {"open": 0, "half": 1, "calm": 2}
	ok = ok and int(rank[bands[1]]) >= int(rank[bands[0]]) and int(rank[bands[2]]) > int(rank[bands[0]]) and str(bands[2]) == "calm"
	var lines := PackedStringArray()
	for bb in bands:
		lines.append("%s: a fishing boat unloads in %.0f minutes, a trading boat's crane and hands load %.2f times as fast" % [str(bb), Calm.unload_h(str(bb)) * 60.0, Calm.speed(str(bb))])
	_w1_log(" | ".join(lines))
	var tally := {"crane": 0, "porter": 10.0, "mule": 0.0, "calm": Calm.speed(str(bands[2]))}
	var tally0 := {"crane": 0, "porter": 10.0, "mule": 0.0}
	_w1_log("a boat beached in calm water lands %d units a day, in open water %d" % [Haul.side(40, "fish", tally, false), Haul.side(40, "fish", tally0, false)])
	game.field.refresh(false)
	var card := ""
	game.field._fill_service_popup(dock)
	for c in game.field.picker_box.get_children():
		if c is Label and (c as Label).text.contains("water"):
			card = (c as Label).text.get_slice("\n", (c as Label).text.count("\n"))
	game.field.close_picker()
	_w1_log("the dock's card ends: '%s'" % card)
	ok = ok and card.contains("Calm water")
	# the tint while a wall is drawn: take the walls away and draw one by the Build menu and clicks
	var keep := game.field.services.filter(func(s): return str(s.kind) != "breakwall")
	game.field.services.clear()
	game.field.services.append_array(keep)
	game.field._save_services()
	await _wl_tool("place")
	var why := await _in_build("breakwall")
	var dk: Vector2 = dock.at
	var start := Vector2.ZERO
	var sea_dir := Vector2.ZERO
	var best := INF
	for r in [35.0, 45.0, 55.0, 65.0]:                          # a free shore 35 to 65 m from the dock, with sea beyond it (as the L4 test)
		for k in 48:
			var q: Vector2 = dk + Vector2.from_angle(TAU * k / 48.0) * r
			if absf(game.field.height(q.x, q.y)) > 0.6:
				continue
			var down := Vector2.ZERO
			for j2 in 16:
				var dd := Vector2.from_angle(TAU * j2 / 16.0)
				var p2: Vector2 = q + dd * 6.0
				if down == Vector2.ZERO or game.field.height(p2.x, p2.y) < game.field.height((q + down * 6.0).x, (q + down * 6.0).y):
					down = dd
			var clear := true
			for s2 in game.field.services:
				if (s2.at as Vector2).distance_to(q) < 25.0 and not Towns.is_well(str(s2.kind)):
					clear = false
			var out_q := q + down * 22.0
			if not clear or game.field.height(out_q.x, out_q.y) > -0.5 or game.field.height(out_q.x, out_q.y) < -10.0:
				continue
			if absf(r - 45.0) < best:
				best = absf(r - 45.0)
				start = q
				sea_dir = down
	var along := Vector2(-sea_dir.y, sea_dir.x)
	var c1 := start + sea_dir * 22.0
	var c2 := c1 + along * 16.0
	if game.field.height(c2.x, c2.y) > -0.5:
		along = -along
		c2 = c1 + along * 16.0
	game.cam.set_view({"target": Vector3(c1.x, 0.0, c1.y), "yaw": 30.0, "pitch": -70.0, "dist": 90.0, "fov": 50.0})
	for fr in 6:
		await game.get_tree().process_frame
	await _in_click(_in_at(start))
	await _in_click(_in_at(c1))
	await _in_click(_in_at(c2))
	await _in_move(_in_at(c2 + sea_dir * 3.0))
	for fr in 8:
		await game.get_tree().process_frame
	_w1_log("Build, Harbour, Breakwall (%s), three clicks: %d corners, %d squares of water tinted as calmer (%d ms to work out)" % ["ok" if why == "" else why, game.field.wall_pts.size(), game.field.wall_tint.size(), game.field.wall_tint_ms])
	ok = ok and game.field.wall_tint.size() > 0
	game.get_viewport().get_texture().get_image().save_png("/tmp/arr/w1-tint.png")
	var inside: Vector2 = game.field.wall_tint[0][0] if not game.field.wall_tint.is_empty() else berth
	await _in_key(KEY_ENTER)
	for fr in 6:
		await game.get_tree().process_frame
	var after := game.field.calm_at(inside)
	berth = inside
	_w1_log("Enter: %d breakwall(s); the water inside the L is now '%s'" % [game.field.services.filter(func(s): return str(s.kind) == "breakwall").size(), after])
	Engine.set_meta("w1_before", after)
	Engine.set_meta("w1_berth", berth)
	Engine.set_meta("w1_ok", ok)
	if not SaveGame.save(game.field, "w1test"):
		print("W1 test: FAIL: " + SaveGame.last_note)
		game.get_tree().quit()
		return
	game.field.load_game("w1test")


func _l4_log(line: String) -> void:
	print("L4 step: " + line)
	var lf := FileAccess.open("/tmp/arr/l4-steps.txt", FileAccess.READ_WRITE if FileAccess.file_exists("/tmp/arr/l4-steps.txt") else FileAccess.WRITE)
	lf.seek_end()
	lf.store_line(line)
	lf.close()


func _l4_test() -> void:
	if Engine.has_meta("l4_before"):
		if Engine.has_meta("l4_two"):
			return
		Engine.set_meta("l4_two", true)
		for fr in 10:
			await game.get_tree().process_frame
		var walls := game.field.services.filter(func(s): return str(s.kind) == "breakwall")
		var was: Array = Engine.get_meta("l4_before")
		var same := walls.size() == 1 and str(walls[0].pts) == str(was)
		_l4_log("after a save and a load: %d breakwall(s), the same corners: %s (%s)" % [walls.size(), "yes" if same else "NO", str(walls[0].pts) if not walls.is_empty() else "none"])
		var polys := []
		for w in walls:
			polys.append_array(Breakwall.shapes(w.pts, 0.0))
		var bt := _l4_boats(polys)
		_l4_log("and the boats still keep off it: %d courses cross it, %d fishing boats' courses cross it" % [int(bt.crossing), int(bt.fishing_crossing)])
		print("L4 test: %s" % ("PASS" if bool(Engine.get_meta("l4_ok")) and same and int(bt.crossing) == 0 and int(bt.fishing_crossing) == 0 else "FAIL"))
		game.get_tree().quit()
		return
	if Engine.has_meta("l4_done"):
		return
	Engine.set_meta("l4_done", true)
	var ok := true
	game.field.set_tool("select")
	game.field.close_picker()
	var tid: int = int(Towns.ids()[0])
	game.field.show_town(tid)
	var b := Towns.book(tid)
	b.stock["stone"] = int(b.stock.get("stone", 0)) + 200
	var dock = null
	for s in game.field.services:
		if str(s.kind) == "dock" and int(s.get("town", 0)) == tid and not s.has("site"):
			dock = s
	if dock == null:
		_l4_log("NO dock in the first town")
		print("L4 test: FAIL")
		game.get_tree().quit()
		return
	var dk: Vector2 = dock.at
	var ddir: Vector2 = (dock.get("dir", Vector2(1, 0)) as Vector2).normalized()
	# 1. a shore spot 30 to 70 m from the dock, clear of every harbour thing, with sea beyond it
	var start := Vector2.ZERO
	var sea_dir := Vector2.ZERO
	var best := INF
	for r in [35.0, 45.0, 55.0, 65.0]:
		for k in 48:
			var q: Vector2 = dk + Vector2.from_angle(TAU * k / 48.0) * r
			if absf(game.field.height(q.x, q.y)) > 0.6:
				continue
			var down := Vector2.ZERO
			for j in 16:
				var dd := Vector2.from_angle(TAU * j / 16.0)
				var p2: Vector2 = q + dd * 6.0
				if down == Vector2.ZERO or game.field.height(p2.x, p2.y) < game.field.height((q + down * 6.0).x, (q + down * 6.0).y):
					down = dd
			var clear := true
			for s in game.field.services:
				if (s.at as Vector2).distance_to(q) < 25.0 and not Towns.is_well(str(s.kind)):
					clear = false
			var out_q := q + down * 22.0
			if not clear or game.field.height(out_q.x, out_q.y) > -0.5 or game.field.height(out_q.x, out_q.y) < -10.0:
				continue
			var score := absf(r - 45.0)
			if score < best:
				best = score
				start = q
				sea_dir = down
	if sea_dir == Vector2.ZERO:
		_l4_log("NO free shore near the dock")
		print("L4 test: FAIL")
		game.get_tree().quit()
		return
	var along := Vector2(-sea_dir.y, sea_dir.x)
	var c1 := start + sea_dir * 22.0
	var c2 := c1 + along * 16.0
	if game.field.height(c2.x, c2.y) > -0.5:
		along = -along
		c2 = c1 + along * 16.0
	var stone0 := int(b.stock.get("stone", 0))
	for fr in 10:
		await game.get_tree().process_frame
	await _wl_tool("place")
	var why := await _in_build("breakwall")
	_l4_log("Build, Harbour, Breakwall by clicks: %s; the tool holds '%s'" % ["ok" if why == "" else why, game.field.place_kind])
	ok = ok and why == ""
	game.cam.set_view({"target": Vector3(c1.x, 0.0, c1.y), "yaw": 30.0, "pitch": -70.0, "dist": 90.0, "fov": 50.0})
	for fr in 6:
		await game.get_tree().process_frame
	await _in_click(_in_at(start))
	var after_start := game.field.wall_pts.size()
	await _in_click(_in_at(c1))
	await _in_click(_in_at(c2))
	var drawn := game.field.wall_pts.size()
	await _in_key(KEY_BACKSPACE)
	var undone := game.field.wall_pts.size()
	await _in_click(_in_at(c2))
	await _in_key(KEY_ENTER)
	for fr in 6:
		await game.get_tree().process_frame
	var walls := game.field.services.filter(func(s): return str(s.kind) == "breakwall")
	var spent := stone0 - int(b.stock.get("stone", 0))
	var want := int(Breakwall.cost(22.0 + 16.0).stone)
	_l4_log("clicks: the start on the shore (%d point), two corners (%d points), Backspace (%d), the corner again and Enter: %d breakwall(s) built, %d stone spent (%d asked for 38 m); the game said '%s'" % [after_start, drawn, undone, walls.size(), spent, want, game.field.note])
	ok = ok and after_start == 1 and drawn == 3 and undone == 2 and walls.size() == 1 and absf(spent - want) <= 2
	var polys := []
	for w in walls:
		polys.append_array(Breakwall.shapes(w.pts, 0.0))
	game.field.refresh(true)
	for fr in 6:
		await game.get_tree().process_frame
	var bt := _l4_boats(polys)
	_l4_log("boats: %d courses of route, outpost and trading boats, %d cross the wall; %d fishing and anchovy boats, %d cross it, %d go round it with bends" % [int(bt.courses), int(bt.crossing), int(bt.fishing), int(bt.fishing_crossing), int(bt.round)])
	ok = ok and int(bt.crossing) == 0 and int(bt.fishing_crossing) == 0
	# a way by sea from one side of the wall to the other goes round it
	var w1: Vector2 = c1 + along * 8.0 - sea_dir * 6.0
	var w2: Vector2 = c1 + along * 8.0 + sea_dir * 8.0
	var way: PackedVector2Array = game.field.sea_route(w1, w2)
	_l4_log("a way by sea from inside the L to outside it: %d points, crosses the wall: %s" % [way.size(), "YES" if _l4_cross(way, polys) else "no"])
	ok = ok and (way.size() < 2 or not _l4_cross(way, polys))
	game.cam.set_view({"target": Vector3(c1.x, 0.0, c1.y), "yaw": 210.0, "pitch": -40.0, "dist": 60.0, "fov": 50.0})
	for fr in 10:
		await game.get_tree().process_frame
	game.get_viewport().get_texture().get_image().save_png("/tmp/arr/l4-breakwall.png")
	# 2. a wall round the dock that would shut it in: refused, with the reason
	var side := Vector2(-ddir.y, ddir.x)
	var lo := -6.0
	var hi := 6.0
	var reach_out := game.field.dock_length()
	for o in game.field.services:                                  # the whole harbour round this dock, in the dock's own frame
		if o.has("site") or int(o.get("town", 0)) != tid or (o.at as Vector2).distance_to(dk) > 90.0:
			continue
		var shp := []
		if str(o.kind) in ["dock", "pier"]:
			shp = Piers.shapes(Piers.line_of(o, game.field.dock_length() - Piers.head()), 0.0)
		elif str(o.kind) in ["dockhouse", "slipway", "boat_house", "boat_house_tall"] or game.field.height((o.at as Vector2).x, (o.at as Vector2).y) < 0.5:
			shp = [game.field.service_shape(o, 0.0)]
		for sh2 in shp:
			for q in sh2:
				var rel: Vector2 = (q as Vector2) - dk
				lo = minf(lo, rel.dot(side))
				hi = maxf(hi, rel.dot(side))
				reach_out = maxf(reach_out, rel.dot(ddir))
	var to_shore := func(q: Vector2) -> Vector2:
		var p := q
		for st in 60:
			if game.field.height(p.x, p.y) > 0.3:
				return p
			p -= ddir * 1.0
		return p
	var far := reach_out + 8.0
	var left_out: Vector2 = dk + side * (lo - 8.0) + ddir * far
	var right_out: Vector2 = dk + side * (hi + 8.0) + ddir * far
	var ring := [to_shore.call(dk + side * (lo - 8.0)), left_out, right_out, to_shore.call(dk + side * (hi + 8.0))]
	var keep_depth := float(Breakwall.cfg.max_depth)
	var keep_long := float(Breakwall.cfg.most_m)
	Breakwall.cfg.max_depth = 80.0                            # this step tests the harbour rule, not the depth or length rules
	Breakwall.cfg.most_m = 2000.0
	var shut_why: String = game.field.wall_check(ring)
	await _in_key(KEY_ESCAPE)
	game.cam.set_view({"target": Vector3(dk.x, 0.0, dk.y), "yaw": 30.0, "pitch": -75.0, "dist": 110.0, "fov": 50.0})
	for fr in 6:
		await game.get_tree().process_frame
	var n0 := game.field.services.filter(func(s): return str(s.kind) == "breakwall").size()
	for q in ring:
		await _in_click(_in_at(q))
	await _in_key(KEY_ENTER)
	var n1 := game.field.services.filter(func(s): return str(s.kind) == "breakwall").size()
	_l4_log("a wall round the dock, drawn by clicks: built %s; the game said '%s' (the rule says '%s')" % ["YES" if n1 > n0 else "no", game.field.note, shut_why])
	Breakwall.cfg.max_depth = keep_depth
	Breakwall.cfg.most_m = keep_long
	ok = ok and n1 == n0 and shut_why == str(Breakwall.cfg.words.shut)
	await _in_key(KEY_ESCAPE)
	await _in_key(KEY_ESCAPE)
	# 3. save and load
	Engine.set_meta("l4_before", walls[0].pts if not walls.is_empty() else [])
	Engine.set_meta("l4_ok", ok)
	if not SaveGame.save(game.field, "l4test"):
		print("L4 test: FAIL: " + SaveGame.last_note)
		game.get_tree().quit()
		return
	game.field.load_game("l4test")
