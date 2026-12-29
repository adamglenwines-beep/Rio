extends "res://tests/play/play_test.gd"
## Piazzas, piazzettas, their markets and levels, second wells, selling from the door.

## Each house of `now` against the nearest house of `was` (within 3 m): how many have other levels.
static var _level_spots := []


## Plan P2, --entrancetest[=folder] (with --freshstart --piazzamodel): a well is placed at Cala's spring, then roads are
## drawn by real clicks: to each entrance, to a closed part of the edge (refused), and a cart road to the steps (refused)
## and to the level way. Each road must end at its entrance's foot and reach the well on foot.
func _road_click(p: Vector2) -> void:
	game.cam.set_view({"target": Vector3(p.x, game.field.height(p.x, p.y), p.y), "yaw": 20.0, "pitch": -60.0, "dist": 45.0, "fov": 50.0})
	for fr in 4:
		await game.get_tree().process_frame
	var sp := game.get_viewport().get_camera_3d().unproject_position(Vector3(p.x, game.field.height(p.x, p.y), p.y))
	var mv := InputEventMouseMotion.new()
	mv.position = sp
	game.field._unhandled_input(mv)
	await game.get_tree().process_frame
	for pressed in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.position = sp
		ev.pressed = pressed
		game.field._unhandled_input(ev)
	for fr in 3:
		await game.get_tree().process_frame


func _entrance_test(shots: String) -> void:
	var faults := []
	PlotField.piazza_model({})
	var M: Dictionary = PlotField.piazza_models.models[0]
	var well_at := Vector2(float(M.at[0]), float(M.at[1]))
	game.field.set_tool("select")
	var why: String = game.field.place_service(str(Towns.cfg.well), well_at, true)
	print("ENT well placed at %s: '%s'" % [str(well_at), why])
	for fr in 30:
		await game.get_tree().process_frame
	var well = null
	for sv in game.field.services:
		if (sv.at as Vector2).distance_to(well_at) < 2.5 and Towns.is_well(str(sv.kind)):
			well = sv
	if well == null:
		print("ENT entrance test: FAIL: no well at Cala's spring (%s)" % why)
		return
	if well.has("site"):                                    # the founding finished at once, as sites_day does when all has come
		well.erase("site")
		var nb := Towns.book(int(well.town))
		Founding.found(nb, 0)
		Boatyard.found(game.field.boat_book(int(well.town)), "")
		game.field._save_services()
		game.field.services_changed()
		game.field.refresh(true, true)
		for fr in 40:
			await game.get_tree().process_frame
	print("ENT the well stands at %s, kind %s, site %s, model '%s', models on %s, poly %d" % [str(well.at), str(well.kind), str(well.has("site")), str(PlotField.piazza_model(well).get("name", "")), str(PlotField.piazza_models.on), (well.get("piazza_poly", []) as Array).size() if well.get("piazza_poly", []) is Array else -1])
	var ents: Array = game.field.piazza_entrances(well)
	print("ENT %d entrances: %s" % [ents.size(), str(ents.map(func(e): return "%s at %s, foot %s, %d steps, %s" % [str(e.name), str((e.at as Vector2).snapped(Vector2(0.1, 0.1))), str((e.foot as Vector2).snapped(Vector2(0.1, 0.1))), int(e.steps), "level" if bool(e.level) else "steps"]))])
	if ents.size() != 3:
		faults.append("%d entrances, want 3" % ents.size())
	if shots != "":
		DirAccess.make_dir_recursive_absolute(shots)
	for cart in [true, false]:
		game.field.set_tool("draw")
		game.field.set_cart_mode(cart)
		for E in ents:
			var o: Vector2 = E.out
			var n0: int = game.field.plots.paths.size()
			var start: Vector2 = (E.foot as Vector2) + o * 22.0
			var found := false
			for dist in [22.0, 14.0, 9.0, 30.0]:                    # a dry start out from the entrance (for a cart road: one a cart can run from)
				for turn in [0.0, 0.4, -0.4, 0.8, -0.8, 1.2, -1.2]:
					start = (E.foot as Vector2) + o.rotated(turn) * dist
					if not found and game.field.height_raw(start.x, start.y) > 0.6 and (not cart or (game.field.cart_refusal([], start) == "" and game.field.cart_refusal([start], E.foot) == "")):
						found = true
						break
				if found:
					break
			game.field.drawing = []
			game.field.note = ""
			await _road_click(start)
			var began: bool = game.field.drawing.size() == 1
			game.field.note = ""
			await _road_click(E.at)                                # the click is on the piazza's edge, not on the mark
			var made: bool = game.field.plots.paths.size() == n0 + 1
			var note: String = game.field.note
			if cart and not bool(E.level):
				var said := str(game.field.entrance_lead(E.at, true).get("refuse", ""))   # the words the click showed (the status line then takes the note back)
				if made or game.field.drawing.size() != 1 or said == "":
					faults.append("cart road to %s: not refused (made %s, points %d)" % [str(E.name), str(made), game.field.drawing.size()])
				print("ENT cart road to %s: refused: %s" % [str(E.name), said])
				game.field.drawing = []
				continue
			if not began or not made:
				faults.append("%s to %s: no road made (began %s, note '%s')" % ["cart road" if cart else "road", str(E.name), str(began), note])
				game.field.drawing = []
				continue
			var pts: Array = game.field.plots.paths[n0].pts
			var endp: Vector2 = pts[pts.size() - 1]
			if endp.distance_to(E.foot) > 0.6:
				faults.append("road to %s ends %.1f m from its foot" % [str(E.name), endp.distance_to(E.foot)])
			for fr in 20:
				await game.get_tree().process_frame
			var walks: bool = game.field.lane_reaches(pts[0], well.at)
			var eff: float = game.field.walk_effort(pts[0], well.at)
			if not walks:
				faults.append("road to %s: no way on foot from its far end to the well" % str(E.name))
			print("ENT %s to %s: made, ends %.2f m from the foot, on foot to the well: %s (effort %d), cart road: %s, note '%s'" % ["cart road" if cart else "road", str(E.name), endp.distance_to(E.foot), str(walks), roundi(eff), str(bool(game.field.plots.paths[n0].get("cart", false))), note])
			if shots != "" and not cart:
				game.cam.set_view({"target": Vector3((E.at as Vector2).x, 2.3, (E.at as Vector2).y), "yaw": rad_to_deg(atan2(o.x, o.y)) + 25.0, "pitch": -28.0, "dist": 26.0, "fov": 50.0})
				for fr in 8:
					await game.get_tree().process_frame
				game.get_viewport().get_texture().get_image().save_png(shots + "/entrance_%s.png" % str(E.name).replace(" ", "_"))
	game.field.set_cart_mode(false)                                # a closed part of the edge: the north of the arc
	game.field.set_tool("draw")
	var poly: PackedVector2Array = well.piazza_poly
	var closed_at := Vector2.ZERO
	var far := 0.0
	for i in poly.size():
		var mid := (poly[i] + poly[(i + 1) % poly.size()]) * 0.5
		var near := INF
		for E in ents:
			near = minf(near, mid.distance_to(E.at))
		if near > far and game.field.height_raw(mid.x, mid.y) > 0.6 and game.field.height_raw(mid.x + (mid - well_at).normalized().x * 20.0, mid.y + (mid - well_at).normalized().y * 20.0) > 0.6:
			far = near
			closed_at = mid
	var n1: int = game.field.plots.paths.size()
	game.field.drawing = []
	await _road_click(closed_at + (closed_at - well_at).normalized() * 20.0)
	await _road_click(closed_at)
	if game.field.plots.paths.size() != n1 or game.field.drawing.size() != 1 or game.field.note != str(M.words.closed):
		faults.append("a road to the closed edge at %s was not refused (paths %d -> %d, drawing %d, note '%s')" % [str(closed_at), n1, game.field.plots.paths.size(), game.field.drawing.size(), game.field.note])
	print("ENT road to a closed part of the edge at %s (%.1f m from an entrance): refused: %s" % [str(closed_at.snapped(Vector2(0.1, 0.1))), far, game.field.note])
	if shots != "":                                           # the entrances as they show while a road is being drawn
		game.cam.set_view({"target": Vector3(well_at.x, 2.3, well_at.y), "yaw": 200.0, "pitch": -55.0, "dist": 60.0, "fov": 50.0})
		game.field._draw_preview()
		for fr in 8:
			await game.get_tree().process_frame
		game.get_viewport().get_texture().get_image().save_png(shots + "/entrances_shown.png")
	game.field.drawing = []
	game.field.set_tool("select")
	var blocked := 0                                          # no plot stands in front of an entrance
	for E in ents:
		var q: Vector2 = (E.at as Vector2) + (E.out as Vector2) * 3.0
		for h in game.field.plots.houses:
			if Geometry2D.is_point_in_polygon(q, PackedVector2Array(h.poly)):
				blocked += 1
	if blocked > 0:
		faults.append("%d houses stand in front of an entrance" % blocked)
	print("ENT entrance test: %s%s" % ["PASS" if faults.is_empty() else "FAIL", "" if faults.is_empty() else " | " + "; ".join(faults)])


## Issue 12 (v1.142): the families' levels by house, as "x,z=level,level;..." sorted by place,
## so a plan that moved a plot a little still compares by order.
func _level_list() -> Array:
	var out := []
	for h in game.field.plots.houses:
		if str(h.get("kind", "")) == "annex":
			continue
		var ls := []
		for f in int(h.get("home_floors", 1)):
			ls.append(int(game.field.households.levels.get("%s/%d" % [Play.plot_id(h), f], 0)))
		out.append([(h.m as Vector2).x, (h.m as Vector2).y, ls])
	out.sort_custom(func(a, b): return a[0] < b[0] or (a[0] == b[0] and a[1] < b[1]))
	_level_spots = out
	return out.map(func(e): return e[2])


func _level_diff(was: Array, now: Array) -> int:
	var bad := 0
	for e in now:
		var best = null
		var bd := 3.0
		for w in was:
			var d := Vector2(e[0], e[1]).distance_to(Vector2(w[0], w[1]))
			if d < bd:
				bd = d
				best = w
		if best == null or str(best[2]) != str(e[2]):
			bad += 1
	return bad


func _level_test() -> void:
	if game._level_before != "":                                          # after the rebuild
		await game.get_tree().process_frame
		var same := str(_level_list()) == game._level_before
		print("Level test: after a scene rebuild: %s" % ("levels kept" if same else "LEVELS CHANGED"))
		print("Level test: %s" % ("PASS" if same else "FAIL"))
		game.get_tree().quit()
		return
	var well = null
	for sv in game.field.services:
		if Towns.is_well(str(sv.kind)) and sv.has("pad_y"):
			well = sv
			break
	if well == null:
		print("Level test: FAIL no levelled piazza")
		game.get_tree().quit()
		return
	var before := _level_list()
	var before_spots: Array = _level_spots.duplicate(true)
	var ups := 0
	for lv in before:
		for x in lv:
			ups += 1 if int(x) > 1 else 0
	print("Level test: before: %d houses, %d families above level 1, plots %s" % [before.size(), ups, str(SaveGame.collect(game.field).plot_spots.size())])
	var b := Towns.book(int(well.get("town", 0)))
	b.stock["stone"] = int(b.stock.get("stone", 0)) + 500           # the test pays for the levelling
	var ok := true
	b.purse = int(b.purse) + 500
	var shift := {}                                                  # pretend the plan had every plot 0.4 m to one side, as a replan can
	for h in game.field._planned:
		if str(h.get("kind", "")) != "annex":
			var old := Play.plot_id(h)
			h.m = (h.m as Vector2) + Vector2(0.4, 0.0)
			shift[old] = Play.plot_id(h)
	game.field.follow_plots(shift)
	for up in [true, false, false, true, "grow"]:
		var why: String = game.field.enlarge_piazza(well) if str(up) == "grow" else game.field.nudge_piazza(well, up)
		if str(up) == "grow" and why != "":                         # it asks again before giving up approved plots
			why = game.field.enlarge_piazza(well)
		var now := _level_list()
		var same := _level_diff(before_spots, _level_spots) == 0
		ok = ok and same
		print("Level test: piazza %s to %.1f m, %.1f m across, %d plots moved: %s%s" % [str(up) if str(up) == "grow" else ("up" if up else "down"), float(well.pad_y), Towns.radius_at(well.at), game.field.last_moved, "levels kept" if same else "LEVELS CHANGED", ("" if why == "" else " (" + why + ")")])
		if not same:
			print("Level test:   was " + str(before))
			print("Level test:   now " + str(now))
	if not ok:
		print("Level test: FAIL")
		game.get_tree().quit()
		return
	game._level_before = str(_level_list())
	game.field.reload.call()                                             # a rebuild, as Test tools' Crooked or Colours do


## A2: the scripted town's own houses and lanes, with every stall and store house taken away: at the lowest
## town level its fishing houses feed their neighbours from the door; one level up they do not.
func _direct_test() -> void:
	var town: Dictionary = game.field.households_town()
	var tid := int(Towns.ids()[0])
	var houses: Array = town.houses.filter(func(h): return int(h.get("town", 0)) == tid)
	var svs: Array = town.services.filter(func(s): return int(s.get("town", 0)) == tid and not Trades.cfg.stalls.has(str(s.kind)) and not Trades.cfg.get("stores", {}).has(str(s.kind)))
	var makers := houses.filter(func(h): return str(h.get("function", "home")) == "fishing").size()
	var res := []
	for direct in [true, false]:
		var hh2 = Households.new()
		var w: Dictionary = Trades.work({"lanes": town.lanes, "houses": houses, "services": svs, "direct": direct}, hh2)
		var n := 0
		for k in w.had.get("fish", {}):
			if str(w.had.fish[k]).contains("door"):
				n += 1
		res.append(n)
	var level := int(Towns.book(tid).get("level", 1))
	var rule_ok: bool = game.field.sells_direct(tid) == (level <= int(Trades.cfg.direct.level))
	var before := level
	Towns.book(tid)["level"] = 1
	var at_one: bool = game.field.sells_direct(tid)
	Towns.book(tid)["level"] = 2
	var at_two: bool = game.field.sells_direct(tid)
	Towns.book(tid)["level"] = before
	var ok: bool = makers > 0 and int(res[0]) > 0 and int(res[1]) == 0 and rule_ok and at_one and not at_two
	print("Direct test: %s: %s (level %d) with its stalls and store houses taken away: %d fishing house%s; at the lowest level %d famil%s got fish from a door, one level up %d; the game sells from the door at level 1: %s, at level 2: %s" % ["PASS" if ok else "FAIL", str(Towns.book(tid).name), level, makers, "" if makers == 1 else "s", int(res[0]), "y" if int(res[0]) == 1 else "ies", int(res[1]), at_one, at_two])
	game.get_tree().quit()


## B1: draw a piazzetta on the flattest ground beside the town's houses and one on a slope. Each must be
## paid for, level, walled where the ground was cut, and lined by plots; and no house may change (issue 12).
func _piazzetta_test(only: bool) -> void:
	if Engine.has_meta("pz_done"):          # once only: a load in the same run must not build more
		return
	Engine.set_meta("pz_done", true)
	var well = null
	for sv in game.field.services:
		if Towns.is_well(str(sv.kind)) and not sv.has("site"):
			well = sv
			break
	var tid := int(well.get("town", 0))
	var b := Towns.book(tid)
	b.purse = int(b.purse) + 200
	b.stock["stone"] = int(b.stock.get("stone", 0)) + 200
	var stored := []
	for h in game.field.plots.houses:
		if h.has("pid"):
			stored.append(h)
	var pick := {"flat": {}, "slope": {}}
	for dist in range(20, 90, 5):
		for k in 36:
			for turn in 3:
				var c: Vector2 = (well.at as Vector2) + Vector2.from_angle(TAU * k / 36.0) * float(dist)
				var u := Vector2.from_angle(PI * turn / 6.0)
				var n := Vector2(-u.y, u.x)
				var a0 := c - u * 6.0 - n * 5.0
				var poly := PlotField.piazzetta_rect(a0, a0 + u * 12.0, a0 + n * 10.0)
				var plan: Dictionary = game.field.piazzetta_plan(poly)
				if str(plan.why) != "":
					continue
				var lo := INF
				var hi := -INF
				for q in poly:
					lo = minf(lo, game.field.height_raw(q.x, q.y))
					hi = maxf(hi, game.field.height_raw(q.x, q.y))
				var near := INF
				for h in stored:
					near = minf(near, (h.c as Vector2).distance_to(c))
				var kind := "flat" if hi - lo < 0.9 else ("slope" if hi - lo >= 2.0 and hi - lo <= 5.0 else "")
				if kind != "" and near < float(pick[kind].get("near", INF)):
					pick[kind] = {"poly": poly, "near": near, "drop": hi - lo, "plan": plan}
	var before_levels: Dictionary = game.field.households.levels.duplicate()
	var before_polys := {}
	for h in stored:
		before_polys[str(h.pid)] = PackedVector2Array(h.poly)
	var before_fams := Play.families(tid)
	var ok := true
	var notes := PackedStringArray()
	for kind in ["flat", "slope"]:
		if (pick[kind] as Dictionary).is_empty():
			ok = false
			notes.append("%s: no spot found" % kind)
			continue
		var poly: PackedVector2Array = pick[kind].poly
		var plan: Dictionary = pick[kind].plan
		var purse0 := int(b.purse)
		var stone0 := int(b.stock.get("stone", 0))
		var why: String = game.field.place_piazzetta(poly)
		var paid_c := purse0 - int(b.purse)
		var paid_s := stone0 - int(b.stock.get("stone", 0))
		var sv: Dictionary = game.field.services[-1]
		var at: Vector2 = sv.at
		var level := true
		var worst := 0.0
		for q in PiazzaShape.grown(poly, -1.2):                 # the paving is at one height
			worst = maxf(worst, absf(game.field.height(q.x, q.y) - float(sv.get("pad_y", game.field.height(at.x, at.y)))))
		worst = maxf(worst, absf(game.field.height(at.x, at.y) - float(sv.get("pad_y", game.field.height(at.x, at.y)))))
		level = worst < 0.08
		var W: Dictionary = game.field.pad_walls.get(game.field.services.size() - 1, {})
		var walls := (W.get("rise", {}) as Dictionary).size()
		var lined := 0
		for h in game.field._usable:                                # the plots the game keeps
			if bool(h.get("front", false)) and not before_polys.has(str(h.get("pid", "-"))) and PiazzaShape.edge_dist(poly, h.m) < 6.5 and not Geometry2D.is_point_in_polygon(h.m, poly):   # h.m is the middle of the house: its front is half a depth nearer
				lined += 1
		var this_ok: bool = why == "" and paid_c == int(plan.coin) and paid_s == int(plan.stone) + int(plan.level_stone) and level and lined > 0 and (kind == "flat" or (walls > 0 and int(plan.level_stone) > 0))
		ok = ok and this_ok
		notes.append("%s ground (falls %.1f m, %.0f m from the nearest house) at (%.0f, %.0f): %s; paid %d coin and %d stone (%d of it levelling); level to %.2f m; %d wall stretches where the ground was cut; %d new plots face it" % [kind, float(pick[kind].drop), float(pick[kind].near), at.x, at.y, "built" if why == "" else why, paid_c, paid_s, int(plan.level_stone), worst, walls, lined])
	# issue 12: no house moved, changed shape or lost a level
	var same := true
	var after := {}
	for h in game.field.plots.houses:
		if h.has("pid"):
			after[str(h.pid)] = PackedVector2Array(h.poly)
	for pid in before_polys:
		same = same and after.has(pid) and (after[pid] as PackedVector2Array) == (before_polys[pid] as PackedVector2Array)
	var lv_same := true
	for key in before_levels:
		lv_same = lv_same and int(game.field.households.levels.get(key, -1)) == int(before_levels[key])
	ok = ok and same and lv_same and Play.families(tid) == before_fams
	notes.append("the %d stored houses kept their outlines: %s; every family kept its level (%d families): %s" % [before_polys.size(), "yes" if same else "NO", before_levels.size(), "yes" if lv_same else "NO"])
	# and one over a house is refused
	if not stored.is_empty():
		var hc: Vector2 = stored[0].c
		var over: Dictionary = game.field.piazzetta_plan(PlotField.piazzetta_rect(hc - Vector2(5, 5), hc + Vector2(5, -5), hc + Vector2(0, 5)))
		ok = ok and str(over.why) != ""
		notes.append("drawn over a house: refused ('%s')" % str(over.why))
	print("Piazzetta test: %s: %s" % ["PASS" if ok else "FAIL", "; ".join(notes)])
	if not only:
		game.get_tree().quit()


func _b5_shot(tag: String) -> void:
	for wa in OS.get_cmdline_user_args():
		if wa.begins_with("--b5shots="):
			for i in 4:
				await game.get_tree().process_frame
			game.get_viewport().get_texture().get_image().save_png(wa.trim_prefix("--b5shots=") + tag + ".png")


func _b5_test() -> void:
	if Engine.has_meta("b5_done"):
		return
	Engine.set_meta("b5_done", true)
	game.get_viewport().disable_3d = not Array(OS.get_cmdline_user_args()).any(func(a): return str(a).begins_with("--b5shots="))   # (without a graphics card a 3D frame takes three seconds, and this test needs hundreds: it never came to its end)
	var out := PackedStringArray()
	var ok := true
	var well = null
	for sv in game.field.services:
		if Towns.is_well(str(sv.kind)) and not sv.has("site"):
			well = sv
			break
	var tid := int(well.get("town", 0))
	var b := Towns.book(tid)
	b.purse = int(b.purse) + 600
	b.stock["stone"] = int(b.stock.get("stone", 0)) + 400
	b.stock["wood"] = int(b.stock.get("wood", 0)) + 400
	var stored := []
	for h in game.field.plots.houses:
		if h.has("pid"):
			stored.append(h)
	var best := {}
	for dist in range(20, 90, 5):                            # a flat 12 by 10 m by the houses
		for k in 36:
			for turn in 3:
				var c: Vector2 = (well.at as Vector2) + Vector2.from_angle(TAU * k / 36.0) * float(dist)
				var u := Vector2.from_angle(PI * turn / 6.0)
				var n := Vector2(-u.y, u.x)
				var a0 := c - u * 6.0 - n * 5.0
				var poly := PlotField.piazzetta_rect(a0, a0 + u * 12.0, a0 + n * 10.0)
				if poly.size() != 4 or str(game.field.piazzetta_plan(poly).why) != "":
					continue
				var lo := INF
				var hi := -INF
				for q in poly:
					lo = minf(lo, game.field.height_raw(q.x, q.y))
					hi = maxf(hi, game.field.height_raw(q.x, q.y))
				var near := INF
				for h in stored:
					near = minf(near, (h.c as Vector2).distance_to(c))
				if hi - lo < 0.9 and near < float(best.get("near", INF)):
					best = {"a": a0, "b": a0 + u * 12.0, "c": a0 + u * 12.0 + n * 10.0, "mid": c, "near": near}
	if best.is_empty():
		print("B5 test: FAIL no flat spot for a piazzetta")
		game.get_tree().quit()
		return
	game.field.set_tool("select")
	for fr in 4:
		await game.get_tree().process_frame
	# 1. the menu
	await _in_click((game.field.game_ui.tool_buttons["place"] as Control).get_global_rect().get_center())
	for fr in 3:
		await game.get_tree().process_frame
	var s1: bool = game.field.tool == "place"
	if game.field.game_ui.find_child("Card_piazzetta", true, false) == null:
		await _in_press("Group_town")
	var card := game.field.game_ui.find_child("Card_piazzetta", true, false) as Button
	var card_ok: bool = card != null and card.is_visible_in_tree() and card.icon != null and card.tooltip_text.contains(Coin.price("piazzetta"))
	var card_text: String = card.tooltip_text.replace("\n", " / ") if card != null else ""
	var card_icon: bool = card != null and card.icon != null
	await _b5_shot("1-card")
	var s3: bool = await _in_press("Card_piazzetta") and game.field.place_kind == "piazzetta" and game.field.tool == "place"
	ok = ok and s1 and card_ok and s3
	out.append("menu: Build %s, group 'Town and water' card %s ('%s', icon %s), a click on the card takes the tool: %s" % ["opens" if s1 else "DOES NOT OPEN", "there" if card_ok else "MISSING OR BARE", card_text, "yes" if card_icon else "NO", "yes" if s3 else "NO"])
	# 2. drawing: the words and the rectangle follow the pointer
	await _in_look(best.mid)
	await _in_move(_in_at(best.a))
	var h0 := _b5_hint()
	await _in_click(_in_at(best.a))
	var p1: bool = game.field.pz_pts.size() == 1
	await _in_move(_in_at(best.b))
	var h1 := _b5_hint()
	await _in_click(_in_at(best.b))
	var p2: bool = game.field.pz_pts.size() == 2
	await _in_move(_in_at((best.b as Vector2).lerp(best.c, 0.5)))
	var h2 := _b5_hint()
	await _in_move(_in_at(best.c))
	var h3 := _b5_hint()
	await _b5_shot("2-drawing")
	var follows: bool = p1 and p2 and h0.contains("click one corner") and h1.contains("Click the other end") and h2.contains(" by ") and h3.contains(" by ") and h2 != h3 and h3.contains("Click to build")
	ok = ok and follows
	out.append("drawing: first click %s ('%s'), second %s; the panel says '%s' then '%s' as the pointer moves: %s" % ["taken" if p1 else "LOST", h1, "taken" if p2 else "LOST", h2, h3, "follows" if follows else "DOES NOT FOLLOW (before: '%s')" % h0])
	# 3. right-click and Escape start again
	var n0: int = game.field.services.size()
	await _in_click(_in_at(best.c), MOUSE_BUTTON_RIGHT)
	var r1: bool = game.field.pz_pts.is_empty() and game.field.tool == "place" and game.field.place_kind == "piazzetta" and game.field.services.size() == n0
	var r1_says := _b5_hint()
	await _in_click(_in_at(best.a))
	var r2: bool = game.field.pz_pts.size() == 1
	await _in_key(KEY_ESCAPE)
	var r3: bool = r2 and game.field.pz_pts.is_empty() and game.field.tool == "place" and game.field.place_kind == "piazzetta"
	ok = ok and r1 and r3
	out.append("right-click starts again: %s ('%s'); Esc starts again and keeps the tool: %s" % ["yes" if r1 else "NO", r1_says, "yes" if r3 else "NO"])
	# 4. a refused spot says why
	var hh: Dictionary = stored[0]
	for h in stored:
		if (h.c as Vector2).distance_to(best.mid) < (hh.c as Vector2).distance_to(best.mid):
			hh = h
	var hc: Vector2 = hh.c
	await _in_look(hc)
	await _in_click(_in_at(hc + Vector2(-6, -5)))
	await _in_click(_in_at(hc + Vector2(6, -5)))
	await _in_move(_in_at(hc + Vector2(6, 5)))
	var why_hover := _b5_hint()
	await _b5_shot("3-refused")
	await _in_click(_in_at(hc + Vector2(6, 5)))
	for fr in 3:
		await game.get_tree().process_frame
	var why_click := _b5_hint()
	var refused: bool = game.field.services.size() == n0 and why_hover != "" and not why_hover.contains("Click to build") and why_click == why_hover
	ok = ok and refused
	out.append("over a house: %s; the panel says '%s' before the click and '%s' after" % ["nothing built" if game.field.services.size() == n0 else "BUILT", why_hover, why_click])
	# 5. three clicks build it
	await _in_look(best.mid)
	var purse0 := int(b.purse)
	for q in [best.a, best.b, best.c]:
		await _in_click(_in_at(q))
	for fr in 5:
		await game.get_tree().process_frame
	var pz = null
	for sv in game.field.services:
		if Towns.is_piazzetta(str(sv.kind)) and (sv.at as Vector2).distance_to(best.mid) < 3.0:
			pz = sv
	ok = ok and pz != null
	out.append("three clicks: %s (%d coin paid; the panel says '%s')" % ["a piazzetta stands there, %d m²" % int(round(float(pz.get("piazza_area", 0.0)))) if pz != null else "NOTHING BUILT", purse0 - int(b.purse), _b5_hint()])
	await _b5_shot("4-built")
	# 6. a stall on it, by clicks
	var kind := ""
	for k in game.field.service_order():
		if kind == "" and Trades.cfg.stalls.has(k) and not Trades.cfg.stalls[k].has("staff_reach") and Coin.cannot_afford(k) == "":
			kind = k
	var why_b: String = await _in_build(kind)
	var n1: int = game.field.services.size()
	if pz != null and why_b == "":
		await _in_look(best.mid, 40.0)
		await _in_click(_in_at(best.mid))
		for fr in 5:
			await game.get_tree().process_frame
	var on_pz: bool = game.field.services.size() == n1 + 1 and str(game.field.services[-1].kind) == kind and Towns.market_of(game.field.services[-1].at, game.field.services) != ""
	ok = ok and on_pz
	out.append("stall: Build, its group, the '%s' card%s, one click on the paving: %s" % [kind, "" if why_b == "" else " (" + why_b + ")", "it stands on the piazzetta and belongs to its market" if on_pz else "NOT PLACED: " + _b5_hint()])
	await _b5_shot("5-stall")
	await _in_key(KEY_ESCAPE)
	await _in_key(KEY_ESCAPE)
	# 7. B2: the piazzetta's own market list, by a click on its paving
	var m_ok := false
	if pz != null and on_pz:
		await _in_look(best.mid, 40.0)
		await _in_click(_in_at((best.a as Vector2) + Vector2(1.5, 1.5)))
		for fr in 4:
			await game.get_tree().process_frame
		var mp := game.field.picker_box.find_child("MarketPart", true, false) as Control
		m_ok = game.field.picker.visible and mp != null and mp.is_visible_in_tree()
		if m_ok:
			var good := str(Trades.cfg.stalls[kind].good)
			var mrow := mp.find_child("Cap_" + good, true, false)
			m_ok = mrow != null and await _in_press("More", mrow)
			m_ok = m_ok and Market.cap(Market.holder(b, Towns.market_of(best.mid, game.field.services)), good) >= 0
		await _b5_shot("6-pzmarket")
	ok = ok and m_ok
	out.append("B2 piazzetta market: a click on the paving opens its card, + on its list sets a cap: %s" % ("yes" if m_ok else "NO"))
	await _in_key(KEY_ESCAPE)
	# 8. A1: the town's selling caps: click the well, the Market tab, +
	var wa: Vector2 = well.at
	await _in_look(wa, 25.0, 1.0)
	await _in_click(game.get_viewport().get_camera_3d().unproject_position(Vector3(wa.x, game.field.height(wa.x, wa.y) + 1.0, wa.y)))
	for fr in 4:
		await game.get_tree().process_frame
	var a1 := false
	var a1_note := "the well's card did not open"
	if game.field.picker.visible:
		var names: Array = GameUI.cfg.house_card.well_words.get("tabs", [])
		var ti := -1
		for i in names.size():
			if str(names[i]).to_upper().contains("MARKET"):
				ti = i
		a1_note = "no Market tab"
		if ti >= 0 and await _in_press("Tab%d" % ti, game.field.picker):
			var mp2 := game.field.picker.find_child("MarketPart", true, false) as Control
			a1_note = "the Market tab shows no list"
			if mp2 != null and mp2.is_visible_in_tree():
				var row: Node = null
				for c in mp2.get_children():
					if row == null and str(c.name).begins_with("Cap_") and Market.cap(b, str(c.name).trim_prefix("Cap_")) < 0:
						row = c
				if row != null:
					var g2 := str(row.name).trim_prefix("Cap_")
					await _in_press("More", row)
					a1 = Market.cap(b, g2) >= 0
					a1_note = "%s: no limit -> at most %d a day" % [g2, Market.cap(b, g2)]
		await _b5_shot("7-caps")
	ok = ok and a1
	out.append("A1 selling caps: click the well, the Market tab, + : %s" % (a1_note if a1 else "FAILED: " + a1_note))
	await _in_key(KEY_ESCAPE)
	# 9. C1: a mule locked from the store house's card
	var store = null
	var stable = null
	for sv in game.field.services:
		if int(sv.get("town", 0)) == tid and not sv.has("site"):
			if Trades.cfg.get("stores", {}).has(str(sv.kind)) and store == null:
				store = sv
			if str(sv.kind) == "mule_stable":
				stable = sv
	var c1 := false
	var c1_note := "the town has no store house"
	if store != null:
		var sa: Vector2 = store.at
		var how := "the stable was already there"
		if stable == null:                                   # the stable too by the menu and a click
			how = "NO STABLE: " + str(await _in_build("mule_stable"))
			for k in 24:
				if stable == null and game.field.tool == "place":
					var q: Vector2 = sa + Vector2.from_angle(TAU * k / 24.0) * 16.0
					await _in_look(q, 40.0)
					await _in_click(_in_at(q))
					for fr in 3:
						await game.get_tree().process_frame
					if str(game.field.services[-1].kind) == "mule_stable":
						stable = game.field.services[-1]
						how = "a stable built by Build, its group and a click"
			await _in_key(KEY_ESCAPE)
			await _in_key(KEY_ESCAPE)
			game.field.refresh(false)
		await _in_look(sa, 25.0, 1.0)
		await _in_click(game.get_viewport().get_camera_3d().unproject_position(Vector3(sa.x, game.field.height(sa.x, sa.y) + 1.0, sa.y)))
		for fr in 4:
			await game.get_tree().process_frame
		c1_note = "%s; the store house's card has no + for mules" % how
		if game.field.picker.visible:                         # (UI4: the store house's card: the mules' box, beside the card)
			await _in_press("Crew_mule", game.field.picker)
		var plus = game.field.picker.find_child("CrewMore", true, false)
		if plus != null:
			how += " (%d mules, %d locked elsewhere, the + %s at %s of %s)" % [game.field.town_mules(tid), Carrying.locked_count(b), "is off" if plus.disabled else "is on", str(plus.get_global_rect()), str(game.get_viewport().get_visible_rect().size)]
		if game.field.picker.visible and await _in_press("CrewMore", game.field.picker):
			var over := game.get_viewport().gui_get_hovered_control()
			how += "; the pointer is over %s; the + is now %s" % [str(over.get_path()).right(90) if over != null else "nothing", str(plus.get_global_rect()) if is_instance_valid(plus) else "drawn again"]
			c1 = int(Carrying.locks(b).get(Carrying.key_service(sa), 0)) == 1
			c1_note = "%s; click the store house, + : %d mule locked" % [how, int(Carrying.locks(b).get(Carrying.key_service(sa), 0))]
		await _b5_shot("8-mule")
	ok = ok and c1
	out.append("C1 mule lock: %s" % (c1_note if c1 else "FAILED: " + c1_note))
	await _in_key(KEY_ESCAPE)
	# 10. R9: a boat ramp from the Harbour group, one click on the shore
	var r9 := false
	var sp = game.field.shore_point(well.at)
	for h in game.field.plots.houses:
		if h.kind != "annex" and (game.field.trade.get("boats", {}) as Dictionary).has(game.field.house_id(h)):
			sp = game.field.shore_point(h.m)
	var r9_note: String = await _in_build("slipway")
	if r9_note == "" and sp != null:
		await _in_look(sp, 45.0)
		var n2: int = game.field.services.size()
		for k in 9:
			if game.field.services.size() == n2:
				var q2: Vector2 = (sp as Vector2) + (Vector2.ZERO if k == 0 else Vector2.from_angle(TAU * k / 8.0) * 4.0)
				await _in_click(_in_at(q2))
				for fr in 4:
					await game.get_tree().process_frame
		r9 = game.field.services.size() == n2 + 1 and str(game.field.services[-1].kind) == "slipway"
		r9_note = "Build, 'Harbour', the Slipway card, a click on the shore: %s" % ("a ramp stands there" if r9 else "NOT PLACED: " + _b5_hint())
		await _b5_shot("9-ramp")
	ok = ok and r9
	out.append("R9 boat ramp: %s" % r9_note)
	await _in_key(KEY_ESCAPE)
	await _in_key(KEY_ESCAPE)
	# 11. B4: the question (second well or new town). Capraia's springs are too far apart for it, so the
	# script founds a town on one of Giannutri's two closest springs; the well on the other is by clicks.
	var gi := Island.index_of("giannutri")
	var gia := []
	for q in game.field.springs():
		if Island.which(q.x, q.y) == gi:
			gia.append(q)
	var ga := Vector2.ZERO
	var gb := Vector2.ZERO
	var gd := INF
	for i in gia.size():
		for j in range(i + 1, gia.size()):
			if (gia[i] as Vector2).distance_to(gia[j]) < gd:
				gd = (gia[i] as Vector2).distance_to(gia[j])
				ga = gia[i]
				gb = gia[j]
	var b4 := false
	var b4_note := "no pair of springs close enough"
	if gd < float(Towns.cfg.second_well.near):
		var chart_was: bool = Chart.on
		var found_was := bool(Founding.cfg().on)
		Chart.on = false
		Founding.cfg().on = false
		var b0 := Towns.book(0)
		b0.purse = int(b0.purse) + 400
		b0.stock["stone"] = int(b0.stock.get("stone", 0)) + 300
		b4_note = "the first town could not be founded: " + str(game.field.place_service("fountain", ga))
		var first: Dictionary = game.field.services[-1]
		if Towns.is_well(str(first.kind)) and (first.at as Vector2).distance_to(ga) < 3.0:
			var tb := Towns.book(int(first.town))
			tb.purse = int(tb.purse) + 400
			tb.stock["stone"] = int(tb.stock.get("stone", 0)) + 300
			var towns0: int = Towns.books.size()
			b4_note = await _in_build("fountain")
			if b4_note == "":
				await _in_look(gb, 40.0)
				await _in_click(_in_at(gb))
				for fr in 4:
					await game.get_tree().process_frame
				var asked: bool = game.field.second_box != null and game.field.second_box.visible
				await _b5_shot("10-question")
				var pressed: bool = asked and await _in_press("AskSecond", game.field.second_box)
				for fr in 4:
					await game.get_tree().process_frame
				b4 = asked and pressed and Towns.is_second(str(game.field.services[-1].kind)) and Towns.books.size() == towns0
				b4_note = "Build, 'Town and water', Well, a click on a spring %d m from %s's well: the question %s; a click on 'a second well': %s" % [int(round(gd)), str(tb.name), "comes" if asked else "DOES NOT COME", "built, no new town" if b4 else "FAILED"]
		Chart.on = chart_was
		Founding.cfg().on = found_was
	ok = ok and b4
	out.append("B4 second well or new town: %s" % b4_note)
	print("B5 test: %s (input events only)\n  %s" % ["PASS" if ok else "FAIL", "\n  ".join(out)])
	game.get_tree().quit()


## B4: a town is put on one of Giannutri's two closest springs. A well on the other must bring the question;
## "a second well" gives that town a second well with its own piazza and no new town; "a new town" founds
## one. Capraia's springs are too far apart for the question. `leave` ("second" or "town") = stop with that
## answer in place and do not quit, so --savetest can save and load it.
func _secondwell_test(leave: String) -> void:
	if Engine.has_meta("sw_done"):
		return
	Engine.set_meta("sw_done", true)
	var wk := str(Towns.cfg.well)
	var sk := str(Towns.cfg.second_well.kind)
	var near := float(Towns.cfg.second_well.near)
	var notes := PackedStringArray()
	var gi := Island.index_of("giannutri")
	var sp := []
	var home := []
	for q in game.field.springs():
		if Island.which(q.x, q.y) == gi:
			sp.append(q)
		elif Island.which(q.x, q.y) == 0:
			home.append(q)
	var a := Vector2.ZERO
	var b := Vector2.ZERO
	var d := INF
	for i in sp.size():
		for j in range(i + 1, sp.size()):
			if (sp[i] as Vector2).distance_to(sp[j]) < d:
				d = (sp[i] as Vector2).distance_to(sp[j])
				a = sp[i]
				b = sp[j]
	var home_min := INF
	for i in home.size():
		for j in range(i + 1, home.size()):
			home_min = minf(home_min, (home[i] as Vector2).distance_to(home[j]))
	var home_asks := 0
	for q in home:
		if not game.field.second_question(wk, q).is_empty():
			home_asks += 1
	var ok := sp.size() >= 2 and d <= near and home_asks == 0 and home_min > near
	notes.append("Giannutri's closest springs are %.0f m apart (the question is asked within %.0f m); Capraia's are %.0f m apart and bring the question %d times" % [d, near, home_min, home_asks])
	var chart_was: bool = Chart.on
	var found_was := bool(Founding.cfg().on)
	Chart.on = false
	Founding.cfg().on = false                                # the test's town is founded at once, with no boat
	var b0 := Towns.book(0)
	b0.purse = int(b0.purse) + 400
	b0.stock["stone"] = int(b0.stock.get("stone", 0)) + 300
	var why_a: String = game.field.place_service(wk, a)
	var first: Dictionary = game.field.services[-1]
	var tid := int(first.get("town", -1))
	ok = ok and why_a == "" and Towns.is_well(str(first.kind)) and tid > 0
	notes.append("a town on the first: %s (%s)" % ["founded" if why_a == "" else why_a, str(Towns.book(tid).name) if tid > 0 else "-"])
	if ok:
		var tb := Towns.book(tid)
		tb.purse = int(tb.purse) + 400
		tb.stock["stone"] = int(tb.stock.get("stone", 0)) + 300
		var books0: int = Towns.books.size()
		var q: Dictionary = game.field.second_question(wk, b)
		ok = ok and not q.is_empty() and int(q.town) == tid
		notes.append("a well on the second brings the question: %s" % ("yes, for %s, %d m away" % [str(q.name), int(round(float(q.dist)))] if not q.is_empty() else "NO"))
		# the first answer, through the question box itself
		var c0: Dictionary = game.field.town_counts(tid)
		var purse0 := int(tb.purse)
		if leave != "":                                         # for --savetest: no waiting, the answer straight in
			var why_l: String = game.field.answer_second(b, leave)
			var svl: Dictionary = game.field.services[-1]
			var right: bool = why_l == "" and (Towns.is_second(str(svl.kind)) if leave == "second" else (Towns.is_well(str(svl.kind)) and Towns.books.size() == books0 + 1))
			Chart.on = chart_was
			Founding.cfg().on = found_was
			print("Second well test: %s: %s; answered '%s': %s; towns %d" % ["PASS" if ok and right else "FAIL", "; ".join(notes), leave, "done" if right else why_l, Towns.books.size()])
			return
		game.field.set_tool("place")
		game.field.place_kind = wk
		game.field._ask_second(b)
		for i in 3:
			await game.get_tree().process_frame
		var box: Control = game.field.second_box
		var faults: int = game.field.game_ui.check(box) if box != null else 99
		var btn := box.find_child("AskSecond", true, false) as Button if box != null else null
		var btn_t := box.find_child("AskTown", true, false) as Button if box != null else null
		ok = ok and btn != null and btn_t != null and faults == 0
		notes.append("the box offers '%s' and '%s' (%d layout faults)" % [btn.text.strip_edges() if btn else "?", btn_t.text.strip_edges() if btn_t else "?", faults])
		for wa in OS.get_cmdline_user_args():
			if wa.begins_with("--secondshot="):
				await _click_world(Vector3(b.x, game.field.height(b.x, b.y) + 1.0, b.y))
				game.field.set_tool("place")
				game.field._ask_second(b)
				for i in 6:
					await game.get_tree().process_frame
				game.get_viewport().get_texture().get_image().save_png(wa.trim_prefix("--secondshot="))
				btn = game.field.second_box.find_child("AskSecond", true, false) as Button
		if btn != null:
			btn.pressed.emit()
		for i in 3:
			await game.get_tree().process_frame
		for wa in OS.get_cmdline_user_args():
			if wa.begins_with("--secondshot="):
				game.field.set_tool("select")
				for i in 8:
					await game.get_tree().process_frame
				game.get_viewport().get_texture().get_image().save_png(wa.trim_prefix("--secondshot=").replace(".png", "_built.png"))
		var sv: Dictionary = game.field.services[-1]
		var c1: Dictionary = game.field.town_counts(tid)
		var is2: bool = Towns.is_second(str(sv.kind)) and int(sv.get("town", -1)) == tid and (sv.at as Vector2).distance_to(b) < 0.6
		var water: bool = (Households.cfg.needs.water.from as Array).has(sk)
		ok = ok and is2 and Towns.books.size() == books0 and int(c1.piazza_area) > int(c0.piazza_area) and int(c1.get("second_wells", 0)) == 1 and sv.has("pad_y") and water and int(tb.purse) < purse0
		notes.append("'a second well': %s; towns %d (was %d); %s's piazza space %d m² (was %d); it gives water: %s; levelled: %s; it cost %d coin" % ["built for " + str(tb.name) if is2 else "NOT built", Towns.books.size(), books0, str(tb.name), int(c1.piazza_area), int(c0.piazza_area), "yes" if water else "NO", "yes" if sv.has("pad_y") else "NO", purse0 - int(tb.purse)])
		if leave != "second":
			# the other answer on the same spring
			var gone: bool = game.field.remove_service(b)
			var q2: Dictionary = game.field.second_question(wk, b)
			var why_t: String = game.field.answer_second(b, "town")
			var sv2: Dictionary = game.field.services[-1]
			var new_town: bool = why_t == "" and Towns.is_well(str(sv2.kind)) and Towns.books.size() == books0 + 1 and int(sv2.get("town", -1)) != tid
			ok = ok and gone and not q2.is_empty() and new_town
			notes.append("taken away, the question comes again: %s; 'a new town': %s; towns %d" % ["yes" if not q2.is_empty() else "NO", ("founded, " + str(Towns.book(int(sv2.get("town", 0))).name)) if new_town else ("NOT founded: " + why_t), Towns.books.size()])
		Towns.cfg.second_well.on = false
		ok = ok and game.field.second_question(wk, b + Vector2(0.1, 0)).is_empty()
		Towns.cfg.second_well.on = true
	Chart.on = chart_was
	Founding.cfg().on = found_was
	game.field.set_tool("select")
	print("Second well test: %s: %s" % ["PASS" if ok else "FAIL", "; ".join(notes)])
	if leave == "":
		game.get_tree().quit()


## B3: set the next town level's piazza threshold just above the main piazza, so the piazza is what the town
## lacks; draw a piazzetta; the total must pass the threshold and the town card must show the total.
func _pzlevel_test() -> void:
	if Engine.has_meta("pzl_done"):
		return
	Engine.set_meta("pzl_done", true)
	var tid := int(Towns.ids()[0])
	var b := Towns.book(tid)
	b.purse = int(b.purse) + 300
	b.stock["stone"] = int(b.stock.get("stone", 0)) + 200
	var well = null
	for sv in game.field.services:
		if Towns.is_well(str(sv.kind)) and not sv.has("site") and int(sv.get("town", 0)) == tid:
			well = sv
	var lv := int(b.get("level", 1))
	var L: Array = Towns.cfg.town_levels.levels
	var c0: Dictionary = game.field.town_counts(tid)
	var notes := PackedStringArray()
	if lv >= L.size():
		print("Piazzetta level test: FAIL the town is already at the top level")
		game.get_tree().quit()
		return
	var W: Dictionary = L[lv]                                  # the next level
	var was_want := int(W.get("piazza", 0))
	var was_share := float(Towns.cfg.piazza.front_share)
	W["piazza"] = int(c0.piazza_area) + 60
	Towns.cfg.piazza.front_share = minf(was_share, float(c0.get("piazza_front", 0.0)))   # the edge is not what this test is about
	var kinds: Dictionary = game.field.town_kinds(tid)
	var miss0: Array = Towns.level_missing(lv + 1, c0, kinds)
	var lacks := false
	for m in miss0:
		lacks = lacks or str(m).contains("piazza")
	notes.append("%s (level %d) has a main piazza of %d m²; the next level is set to ask %d m²: missing before: %s" % [str(b.name), lv, int(c0.piazza_area), int(W.piazza), "; ".join(PackedStringArray(miss0))])
	var best := {}
	for dist in range(22, 90, 4):
		for k in 24:
			for turn in 3:
				var c: Vector2 = (well.at as Vector2) + Vector2.from_angle(TAU * k / 24.0) * float(dist)
				var u := Vector2.from_angle(PI * turn / 6.0)
				var n := Vector2(-u.y, u.x)
				var a0 := c - u * 5.0 - n * 4.0
				var poly := PlotField.piazzetta_rect(a0, a0 + u * 10.0, a0 + n * 8.0)
				if best.is_empty() and str(game.field.piazzetta_plan(poly).why) == "":
					best = {"poly": poly}
	var ok := lacks and not best.is_empty()
	if ok:
		var why: String = game.field.place_piazzetta(best.poly)
		var c1: Dictionary = game.field.town_counts(tid)
		var miss1: Array = Towns.level_missing(lv + 1, c1, kinds)
		var still := false
		for m in miss1:
			still = still or str(m).contains("piazza")
		Towns.cfg.piazza["total"] = false
		var c_off: Dictionary = game.field.town_counts(tid)
		Towns.cfg.piazza["total"] = true
		ok = why == "" and int(c1.piazza_area) == int(c0.piazza_area) + 80 and int(c1.piazzettas) == 1 and not still and int(c_off.piazza_area) == int(c0.piazza_area)
		notes.append("an 80 m² piazzetta: %s; the town's piazza space is now %d m² (%s); the piazza is %s on the list of what is missing; switched off it is %d m² again" % ["built" if why == "" else why, int(c1.piazza_area), Towns.piazza_words(c1), "STILL" if still else "no longer", int(c_off.piazza_area)])
		var others_missing := miss1.size()
		game.field.refresh(false)
		for i in 3:
			await game.get_tree().process_frame
		notes.append("%d other thing%s still missing for the next level; town level now %d" % [others_missing, "" if others_missing == 1 else "s", int(b.get("level", 1))])
		ok = ok and (others_missing > 0 or int(b.get("level", 1)) > lv)
		game.field.set_tool("select")
		var wb: Vector2 = well.at
		await _click_world(Vector3(wb.x, game.field.height(wb.x, wb.y) + 1.0, wb.y))
		game.field.well_tab = 0
		game.field._fill_service_popup(well)
		for fr in 3:
			await game.get_tree().process_frame
		var pl := game.field.picker_box.find_child("PiazzaTotal", true, false) as Label
		var faults: int = game.field.game_ui.check(game.field.picker)
		ok = ok and pl != null and pl.text.contains("in all") and pl.text.contains(str(int(c1.piazza_area))) and faults == 0
		notes.append("the town card says '%s'; %d layout faults" % [pl.text if pl else "nothing", faults])
		for wa in OS.get_cmdline_user_args():
			if wa.begins_with("--pzlshot="):
				for i in 4:
					await game.get_tree().process_frame
				game.get_viewport().get_texture().get_image().save_png(wa.trim_prefix("--pzlshot="))
	else:
		notes.append("no spot for a piazzetta" if lacks else "the piazza was not what the town lacked")
	W["piazza"] = was_want
	Towns.cfg.piazza.front_share = was_share
	print("Piazzetta level test: %s: %s" % ["PASS" if ok else "FAIL", "; ".join(notes)])
	game.get_tree().quit()


## B2: shorten how far families walk for one good until some homes fall out of reach of the main piazza's
## stall; draw a piazzetta near them and put a stall of that good on it; they must be fed again, from the
## piazzetta's own market, whose own cap (set on the piazzetta's card) must hold only the piazzetta.
func _pzmarket_test() -> void:
	if Engine.has_meta("pzm_done"):
		return
	Engine.set_meta("pzm_done", true)
	var tid := int(Towns.ids()[0])
	var b := Towns.book(tid)
	b.purse = int(b.purse) + 300
	b.stock["stone"] = int(b.stock.get("stone", 0)) + 200
	var w: Dictionary = game.field.trade_by.get(tid, {})
	var kind := ""
	for pass_n in 2:                                        # a stall that needs no seller, if there is one
		for st in w.get("stalls", []):
			if kind == "" and int(st.sold) >= 6 and str(st.get("market", "")) == "" and (pass_n == 1 or not Trades.cfg.stalls[str(st.kind)].has("staff_reach")) and not bool(Trades.cfg.goods[str(st.good)].get("kept", false)):
				kind = str(st.kind)
	if kind == "":
		print("Piazzetta market test: FAIL no stall on the main piazza sells to 6 families yet")
		game.get_tree().quit()
		return
	var good := str(Trades.cfg.stalls[kind].good)
	var need := str(Trades.cfg.goods[good].need)
	var reach0 := float(Households.cfg.needs[need].reach)
	var before: Dictionary = (w.had.get(good, {}) as Dictionary).duplicate()
	var lost := []
	var reach := reach0
	for go in 12:
		reach *= 0.75
		Households.cfg.needs[need].reach = reach
		game.field.refresh(false)
		lost = []
		var had: Dictionary = game.field.trade_by[tid].had.get(good, {})
		for k in before:
			if not had.has(k):
				lost.append(str(k))
		if lost.size() >= 3:
			break
	var town: Dictionary = game.field.households_town()
	var where := {}
	for h in town.houses:
		where[str(h.id)] = h.at
	var mid := Vector2.ZERO
	for k in lost:
		mid += where.get(k.get_slice("/", 0), Vector2.ZERO) as Vector2
	mid /= maxf(1.0, float(lost.size()))
	var kept: int = (game.field.trade_by[tid].had.get(good, {}) as Dictionary).size()
	var notes := PackedStringArray()
	notes.append("%s: with a walk of %.0f for %s (it is %.0f) %d of the %d families who bought %s are out of reach of the main piazza" % [str(b.name), reach, need, reach0, lost.size(), before.size(), good])
	var best := {}
	for dist in range(0, 45, 4):
		for k2 in 12:
			for turn in 3:
				var c: Vector2 = mid + Vector2.from_angle(TAU * k2 / 12.0) * float(dist)
				var u := Vector2.from_angle(PI * turn / 6.0)
				var n := Vector2(-u.y, u.x)
				var a0 := c - u * 5.0 - n * 4.0
				var poly := PlotField.piazzetta_rect(a0, a0 + u * 10.0, a0 + n * 8.0)
				var plan: Dictionary = game.field.piazzetta_plan(poly)
				if best.is_empty() and str(plan.why) == "":
					best = {"poly": poly, "at": c, "dist": dist}
	var ok := lost.size() >= 3 and not best.is_empty()
	if ok:
		var why: String = game.field.place_piazzetta(best.poly)
		var pz: Dictionary = game.field.services[-1]
		var key := Towns._rkey(pz.at)
		var why2: String = game.field.place_service(kind, pz.at)
		game.field.refresh(false)
		var had2: Dictionary = game.field.trade_by[tid].had.get(good, {})
		var back := 0
		for k in lost:
			if had2.has(k):
				back += 1
		var msold: Dictionary = game.field.trade_by[tid].get("market_sold", {})
		var pz_sold := int(msold.get(key + "|" + good, 0))
		var main_sold := int(msold.get("|" + good, 0))
		ok = why == "" and why2 == "" and back > 0 and pz_sold > 0
		notes.append("a piazzetta %d m from their middle: %s; a %s on it: %s; %d of the %d are fed again; the piazzetta's market sold %d, the main piazza %d" % [int(best.dist), "built" if why == "" else why, kind.replace("_", " "), "placed" if why2 == "" else why2, back, lost.size(), pz_sold, main_sold])
		# the piazzetta's card: its own list; "not sold" there leaves the main piazza alone
		game.field.set_tool("select")
		await _click_world(Vector3(pz.at.x, game.field.height(pz.at.x, pz.at.y) + 1.0, pz.at.y))
		game.field._fill_service_popup(pz)
		for fr in 3:
			await game.get_tree().process_frame
		var mp: Node = game.field.picker_box.find_child("MarketPart", true, false)
		var row: Node = mp.find_child("Cap_" + good, true, false) if mp else null
		if row == null:
			ok = false
			notes.append("the piazzetta's card has no line for %s" % good)
		else:
			(row.find_child("Less", true, false) as Button).pressed.emit()
			await game.get_tree().process_frame
			var ms2: Dictionary = game.field.trade_by[tid].get("market_sold", {})
			var row2: Node = game.field.picker_box.find_child("Cap_" + good, true, false)
			var shown := str((row2.find_child("Value", true, false) as Label).text) if row2 else "?"
			var only_pz := int(ms2.get(key + "|" + good, 0)) == 0 and int(ms2.get("|" + good, 0)) >= main_sold and Market.cap(b, good) == -1
			ok = ok and only_pz and shown == str(GameUI.cfg.house_card.well_words.market.not_sold)
			notes.append("on the piazzetta's card, - on %s shows '%s': the piazzetta sells %d, the main piazza %d (those in reach of both go back to it), and the main piazza's own list is untouched: %s" % [good, shown, int(ms2.get(key + "|" + good, 0)), int(ms2.get("|" + good, 0)), "yes" if only_pz else "NO"])
			var faults: int = game.field.game_ui.check(game.field.picker)
			notes.append("%d layout faults on the card" % faults)
			ok = ok and faults == 0
			for wa in OS.get_cmdline_user_args():
				if wa.begins_with("--pzshot="):
					Market.clear(Market.holder(b, key), good)
					game.field.refresh(false)
					game.field._fill_service_popup(pz)
					for i in 6:
						await game.get_tree().process_frame
					game.get_viewport().get_texture().get_image().save_png(wa.trim_prefix("--pzshot="))
	else:
		notes.append("no spot for a piazzetta found near them" if lost.size() >= 3 else "could not put 3 families out of reach")
	Households.cfg.needs[need].reach = reach0
	print("Piazzetta market test: %s: %s" % ["PASS" if ok else "FAIL", "; ".join(notes)])
	game.get_tree().quit()


## A1: the town card's Market tab: set a cap by clicks, see the day's sales follow it, and find it in a save.
func _market_test() -> void:
	var tid := -1
	var good := ""
	var free := 0
	for t in Towns.ids():
		var gs: Dictionary = game.field.trade_by.get(t, {}).get("goods", {})
		for g in Market.goods():
			if bool(Trades.cfg.goods[g].get("kept", false)):        # a kept good goes back into the stock unsold: nothing is "left" to count
				continue
			if int(gs.get(g, {}).get("sold", 0)) > free:
				free = int(gs[g].sold)
				tid = t
				good = g
	if tid < 0 or free < 3:
		print("Market test: FAIL no stall sells 3 or more of a good in this game yet (best %d)" % free)
		game.get_tree().quit()
		return
	var well = null
	for sv in game.field.services:
		if Towns.is_well(str(sv.kind)) and not sv.has("site") and int(sv.get("town", 0)) == tid:
			well = sv
	var ok := well != null
	var notes := PackedStringArray()
	game.field.set_tool("select")
	var wa2: Vector2 = well.at
	await _click_world(Vector3(wa2.x, game.field.height(wa2.x, wa2.y) + 1.0, wa2.y))   # as the mouse does
	await game.get_tree().process_frame
	var tab := game.field.picker_box.find_child("Tab2", true, false) as Button
	ok = ok and tab != null
	if tab != null:
		tab.pressed.emit()                                     # the buttons are pressed directly: mouse clicks on a card's tabs do not land in a headless run (--wellclick fails the same way)
		await game.get_tree().process_frame
	var press := func(what: String) -> void:
		var row: Node = game.field.picker_box.find_child("Cap_" + good, true, false)
		var b := row.get_node_or_null(what) as Button if row != null else null
		if b == null or b.disabled:
			notes.append("no %s button" % what)
			return
		b.pressed.emit()
		await game.get_tree().process_frame
	var sold := func() -> int: return int(game.field.trade_by.get(tid, {}).get("goods", {}).get(good, {}).get("sold", -1))
	var mp := game.field.picker_box.find_child("MarketPart", true, false) as Control
	ok = ok and mp != null and mp.is_visible_in_tree() and game.field.game_ui.check(game.field.picker) == 0
	await press.call("Less")                                 # from no limit: 0, not sold
	var zero: int = sold.call()
	ok = ok and Market.cap(Towns.book(tid), good) == 0 and zero == 0
	notes.append("cap 0: %d sold" % zero)
	await press.call("More")
	await press.call("More")                                 # 2
	var two: int = sold.call()
	var left := int(game.field.trade_by[tid].goods[good].get("left", 0)) + int(game.field.trade_by[tid].goods[good].get("in_store", 0))
	ok = ok and Market.cap(Towns.book(tid), good) == 2 and two == 2 and left >= free - 2
	notes.append("cap 2: %d sold, %d left for the boats" % [two, left])
	for wa in OS.get_cmdline_user_args():
		if wa.begins_with("--marketshot="):
			await game.get_tree().process_frame
			await game.get_tree().process_frame
			game.get_viewport().get_texture().get_image().save_png(wa.trim_prefix("--marketshot="))
	ok = ok and game.field.game_ui.check(game.field.picker) == 0
	var did_save := SaveGame.save(game.field, "markettest")
	ok = ok and did_save
	var saved: Dictionary = SaveGame.read("markettest")
	var found := false
	for bk in saved.get("towns", {}).get("books", {}):
		var B: Dictionary = saved.towns.books[bk]
		if int(B.get("id", -1)) == tid and int(B.get("caps", {}).get(good, -1)) == 2:
			found = true
	ok = ok and found
	notes.append("in the save: %s" % ("yes" if found else "NO"))
	await press.call("Clear")
	var again: int = sold.call()
	ok = ok and Market.cap(Towns.book(tid), good) == -1 and again == free
	notes.append("no limit again: %d sold" % again)
	print("Market test: %s: %s in %s, %d sold with no cap; %s" % ["PASS" if ok else "FAIL", good, str(Towns.book(tid).name), free, "; ".join(notes)])
	game.get_tree().quit()
