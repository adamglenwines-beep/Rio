extends "res://tests/play/play_test.gd"
## The water line, cisterns and the cottages round them.

static var _wl_out := PackedStringArray()
static var _wl_ok := true
static var _wl_at := Vector2.ZERO
## v1.217: country cottages round a cistern.
var _co_at := Vector2.ZERO
var _co_dir := Vector2.ZERO
var _co_before := ""
static var _ct_out := PackedStringArray()
static var _ct_ok := true
static var _ct_at := Vector2.ZERO
static var _ct_dir := Vector2.ZERO


func _wl_shot(tag: String) -> void:
	for wa in OS.get_cmdline_user_args():
		if wa.begins_with("--waterlineshots="):
			for i in 6:
				await game.get_tree().process_frame
			game.get_viewport().get_texture().get_image().save_png(wa.trim_prefix("--waterlineshots=") + tag + ".png")


## The house standing on this spot: "id, n families" ("" = none).
func _wl_house(at: Vector2) -> String:
	for h in game.field.plots.houses:
		if str(h.kind) != "annex" and Plots._inside(h.poly, at):
			return "%s, %d home floor(s), approved %s" % [game.field.house_id(h), int(Play.homes.get(game.field.house_id(h), 0)), "yes" if Play.is_approved(h) else "no"]
	return ""


func _waterline_test() -> void:
	if game._wl_before != "":                                      # the second pass, after the save was loaded
		if Engine.has_meta("wl_two"):
			return
		Engine.set_meta("wl_two", true)
		for fr in 10:
			await game.get_tree().process_frame
		var now := _wl_house(_wl_at)
		_wl_out.append("after a save and a load (the water line on): the house beyond the line: %s" % ("still there, the same (%s)" % now if now == game._wl_before else "DIFFERENT: '%s' (was '%s')" % [now, game._wl_before]))
		_wl_ok = _wl_ok and now == game._wl_before
		for l in _wl_out:
			print("Water line test: " + l)
		print("Water line test: %s" % ("PASS" if _wl_ok else "FAIL"))
		game.get_tree().quit()
		return
	if Engine.has_meta("wl_done"):
		return
	Engine.set_meta("wl_done", true)
	var out := PackedStringArray()
	var say := func(line: String) -> void:
		out.append(line)
		print("Water line step: " + line)
	var ok := true
	var gu: GameUI = game.field.game_ui
	game.field.set_tool("select")
	game.field.close_picker()
	var tid: int = int(Towns.ids()[0])
	var b: Dictionary = Towns.book(tid)
	var well: Vector2 = b.at
	var reach := WaterLine.reach()
	game.field.show_town(tid)
	game.field.refresh()
	say.call("the scripted game as it stands (%d towns): the water line stopped %d suggested plots in this plan; working the rule out cost %d ms" % [Towns.ids().size(), game.field.water_stopped, game.field.water_ms])
	# 1. a lane from the well straight up the hill, by the rules
	var best_dir := Vector2.ZERO
	var best_top := -INF
	var r0: float = Towns.radius_at(well) + 1.0
	for k in 48:
		var d := Vector2.from_angle(TAU * k / 48.0)
		var dry := true
		for st in 14:
			var q: Vector2 = well + d * (r0 + 16.0 * st)
			if game.field.height_raw(q.x, q.y) < 1.5:
				dry = false
		var top: Vector2 = well + d * (r0 + 16.0 * 13)
		if dry and game.field.height_raw(top.x, top.y) > best_top:
			best_top = game.field.height_raw(top.x, top.y)
			best_dir = d
	if best_dir == Vector2.ZERO:
		say.call("NO dry line of 210 m from the well")
		print("Water line test: FAIL")
		return
	var lane := PackedVector2Array()
	for st in 14:
		lane.append(well + best_dir * (r0 + 16.0 * st))
	var well_y: float = game.field.height(well.x, well.y)
	game.field.plots.add_path(Array(lane), false)
	game.field.refresh()
	var along := func(q: Vector2) -> float: return (q - lane[0]).dot(best_dir)
	var near_lane := func(q: Vector2) -> bool: return absf((q - lane[0]).dot(best_dir.orthogonal())) < 12.0 and along.call(q) > 4.0 and along.call(q) < 16.0 * 13 + 2.0
	var sugg: Array = game.field._empty.filter(func(h): return near_lane.call(h.m) and not Play.is_approved(h))
	var gone: Array = game.field.water_gone.filter(func(g): return near_lane.call(g.at))
	var last_in := 0.0
	var last_h := 0.0
	var spots := []
	for h in sugg:
		spots.append({"at": h.m, "y": game.field.lane_y_at(h.m), "town": game.field.owner_town(h.m, true)})
		if along.call(h.m) > last_in:
			last_in = along.call(h.m)
			last_h = game.field.height((h.m as Vector2).x, (h.m as Vector2).y) - well_y
	var effs: Array = game.field.water_efforts(spots)
	var worst_in := 0.0
	for e in effs:
		worst_in = maxf(worst_in, float(e))
	var first_out := INF
	var least_out := INF
	var first_out_h := 0.0
	for g in gone:
		least_out = minf(least_out, float(g.effort))
		if along.call(g.at) < first_out:
			first_out = along.call(g.at)
			first_out_h = game.field.height((g.at as Vector2).x, (g.at as Vector2).y) - well_y
	say.call("a 208 m lane drawn by the test, by the rules, from the well's piazza straight up the hill (it climbs %.0f m): %d plots suggested along it, the last %.0f m up the lane and %.1f m above the well, the furthest of them %.0f effort from the well (limit %.0f); %d plots stopped by the water line, the first %.0f m up the lane and %.1f m above the well, the nearest of them %.0f effort away" % [game.field.height(lane[13].x, lane[13].y) - well_y, sugg.size(), last_in, last_h, worst_in, reach, gone.size(), first_out, first_out_h, least_out])
	ok = ok and sugg.size() > 0 and gone.size() > 0 and worst_in <= reach and least_out > reach
	# 2. the marking, by the Roads tool on the tool bar
	await _wl_tool("draw")
	for fr in 6:
		await game.get_tree().process_frame
	var bands := [0, 0, 0]
	for m in game.field.water_marks_now():
		bands[int(m.band)] += 1
	var shown: bool = game.field.water_mi != null and game.field.water_mi.mesh != null and game.field.water_mi.mesh.get_surface_count() > 0
	say.call("Roads on the tool bar clicked: the tool is %s; the lanes are marked %s: %d stretches blue (in reach), %d amber (near the limit), %d red (beyond); working the marking out cost %d ms; the hint says '%s'" % [game.field.tool, "yes" if shown else "NO", bands[0], bands[1], bands[2], game.field.water_marks_ms, gu.strip_hint.text.replace("\n", " / ")])
	ok = ok and game.field.tool == "draw" and shown and bands[0] > 0 and bands[2] > 0
	var mid: Vector2 = lane[0] + best_dir * 104.0
	await _in_look(mid, 185.0)
	await _wl_shot("1-the-lane-up-the-hill-marked")
	game.cam.set_view({"target": Vector3(mid.x, game.field.height(mid.x, mid.y), mid.y), "yaw": rad_to_deg(atan2(best_dir.x, best_dir.y)) + 205.0, "pitch": -28.0, "dist": 150.0, "fov": 50.0})
	await _wl_shot("2-the-lane-from-the-side")
	await _in_look(lane[0] + best_dir * first_out, 60.0)
	var red_at: Vector2 = lane[0] + best_dir * minf(first_out + 20.0, 200.0)
	await _in_move(_in_at(red_at + best_dir.orthogonal() * 2.0))
	for fr in 8:
		await game.get_tree().process_frame
	var red_hint := gu.strip_hint.text
	await _wl_shot("3-where-the-plots-stop")
	var blue_at: Vector2 = lane[0] + best_dir * 10.0
	await _in_look(blue_at, 60.0)
	await _in_move(_in_at(blue_at + best_dir.orthogonal() * 2.0))
	for fr in 8:
		await game.get_tree().process_frame
	var blue_hint := gu.strip_hint.text
	say.call("the mouse over the lane beyond the line: the hint says '%s'; over the lane by the well: '%s'" % [red_hint.replace("\n", " / "), blue_hint.replace("\n", " / ")])
	ok = ok and red_hint.contains("No plots here") and blue_hint.contains("In reach")
	await _in_key(KEY_ESCAPE)
	var hidden: bool = game.field.water_mi.mesh == null or game.field.water_mi.mesh.get_surface_count() == 0
	await _wl_tool("approve")
	for fr in 6:
		await game.get_tree().process_frame
	# (COT2: with the plots in hand the ground no well reaches is shown, and the lanes' coloured edges are for the Roads tool alone)
	var bare: bool = game.field.water_mi.mesh == null or game.field.water_mi.mesh.get_surface_count() == 0
	var shown2: bool = bare and game.field.well_shown() == "plots"
	say.call("Esc: the marking is hidden %s; Approve plots clicked: the ground is shown and the lanes are not %s" % ["yes" if hidden else "NO", "yes" if shown2 else "NO"])
	ok = ok and hidden and shown2
	await _in_key(KEY_ESCAPE)
	# 3. the other towns and islands
	var ti := 0
	for other in Towns.ids():
		var ob: Dictionary = Towns.book(int(other))
		game.field.show_town(int(other))
		await _wl_tool("draw")
		for fr in 6:
			await game.get_tree().process_frame
		var ob_bands := [0, 0, 0]
		for m in game.field.water_marks_now():
			if game.field.owner_town(m.a, true) == int(other):
				ob_bands[int(m.band)] += 1
		var o_gone: int = game.field.water_gone.filter(func(g): return int(g.town) == int(other)).size()
		say.call("%s: lane stretches %d blue, %d amber, %d red; %d suggested plots stopped there" % [str(ob.name), ob_bands[0], ob_bands[1], ob_bands[2], o_gone])
		await _in_look(ob.at, 230.0)
		await _wl_shot("%d-%s-marked" % [4 + ti, str(ob.name).to_lower().replace(" ", "-")])
		await _in_key(KEY_ESCAPE)
		ti += 1
	game.field.show_town(tid)
	# 4. a house built beyond the line before the rule: the rule off, a plot approved by the brush, a family builds
	WaterLine.off = true
	game.field.refresh()
	var off_n: int = game.field._empty.filter(func(h): return near_lane.call(h.m) and not Play.is_approved(h)).size()
	var far = null
	for h in game.field._empty:
		if near_lane.call(h.m) and along.call(h.m) > first_out + 6.0 and (far == null or along.call(h.m) < along.call(far.m)):
			far = h
	if far == null:
		say.call("with the rule off the lane has %d suggested plots, but NONE beyond the line to build on" % off_n)
		print("Water line test: FAIL")
		return
	var far_at: Vector2 = far.c
	var far_eff: float = game.field.water_efforts([{"at": far.m, "y": game.field.lane_y_at(far.m), "town": game.field.owner_town(far.m, true)}])[0]
	await _wl_tool("approve")
	await _in_look(far_at, 40.0)
	await _in_click(_in_at(far_at))
	for fr in 5:
		await game.get_tree().process_frame
	await _in_key(KEY_ESCAPE)
	Trades.stock["stone"] = int(Trades.stock.get("stone", 0)) + 40
	Trades.stock["wood"] = int(Trades.stock.get("wood", 0)) + 80
	var days := 0
	while days < 14 and not _wl_house(far_at).contains("home floor") :
		_save_test_days(1)
		game.field.refresh(false)
		days += 1
	var built := _wl_house(far_at)
	say.call("the rule switched off (as before v1.207): the lane has %d suggested plots (%d with the rule on). One %.0f m up the lane, %.0f effort from the well, approved by the Approve brush and a click; after %d days: %s" % [off_n, sugg.size(), along.call(far.m), far_eff, days, built if built != "" else "NO HOUSE"])
	ok = ok and off_n > sugg.size() and far_eff > reach and built != "" and not built.contains(", 0 home")
	# 5. the rule on again: the house stays, the suggestions beyond the line go
	WaterLine.off = false
	game.field.refresh()
	var on_n: int = game.field._empty.filter(func(h): return near_lane.call(h.m) and not Play.is_approved(h)).size()
	var stays := _wl_house(far_at)
	_save_test_days(1)
	game.field.refresh(false)
	var after_rent := _wl_house(far_at)
	say.call("the rule on again: the lane has %d suggested plots; the house beyond the line: %s; after a rent day: %s" % [on_n, stays if stays != "" else "GONE", after_rent if after_rent != "" else "GONE"])
	ok = ok and stays != "" and after_rent != "" and on_n <= sugg.size()
	await _wl_tool("draw")
	await _in_look(far_at, 70.0)
	await _wl_shot("9-a-house-built-beyond-the-line-stays")
	await _in_key(KEY_ESCAPE)
	# 6. save and load: the second pass compares
	_wl_out = out
	_wl_ok = ok
	game._wl_before = after_rent
	_wl_at = far_at
	if not SaveGame.save(game.field, "waterline"):
		print("Water line test: FAIL: " + SaveGame.last_note)
		game.get_tree().quit()
		return
	game.field.load_game("waterline")


func _co_shot(tag: String) -> void:
	for wa in OS.get_cmdline_user_args():
		if wa.begins_with("--cottageshots=") and DisplayServer.get_name() != "headless":
			for fr in 6:
				await game.get_tree().process_frame
			await RenderingServer.frame_post_draw
			game.get_viewport().get_texture().get_image().save_png(wa.trim_prefix("--cottageshots=") + tag + ".png")


func _co_state() -> String:
	var parts := PackedStringArray()
	var ids: Array = Play.fixed.keys().filter(func(id): return Play.fixed[id].has("cottage"))
	ids.sort()
	for id in ids:
		var h: Dictionary = Play.fixed[id]
		parts.append("%s %s %.1f,%.1f y%.2f families %d level %d" % [id, h.cottage, h.cot_at.x, h.cot_at.y, float(h.cot_y), int(Play.homes.get(id, 0)), game.field.households.house_level_of(id)])
	return "; ".join(parts) + " | removed %d" % Cottages.removed.size()


func _cottage_test() -> void:
	if _co_before == "" and Engine.has_meta("co_before"):
		_co_before = str(Engine.get_meta("co_before"))
		_co_at = Engine.get_meta("co_at")
		_co_dir = Engine.get_meta("co_dir")
	if _co_before != "":                                      # after the load
		if Engine.has_meta("co_two"):
			return
		Engine.set_meta("co_two", true)
		for fr in 10:
			await game.get_tree().process_frame
		var same := _co_state() == _co_before
		print("Cottage test: after a save and a load: %s" % ("the same" if same else "DIFFERENT\n  was %s\n  now %s" % [_co_before, _co_state()]))
		var yl := rad_to_deg(atan2(-_co_dir.x, -_co_dir.y))
		for v in [["5-after-load", 75.0, 25.0, -28.0], ["6-side", 60.0, 115.0, -22.0], ["7-above", 90.0, -60.0, -45.0]]:
			await _ss_view(_co_at, v[1], yl + float(v[2]), v[3])
			await _co_shot(v[0])
		print("Cottage test: %s" % ("PASS" if same and bool(Engine.get_meta("co_ok")) else "FAIL"))
		game.get_tree().quit()
		return
	if Engine.has_meta("co_done"):
		return
	Engine.set_meta("co_done", true)
	var ok := true
	var say := func(line: String, good := true) -> void: print("Cottage step: %s%s" % ["" if good else "WRONG: ", line])
	game.field.set_tool("select")
	game.field.close_picker()
	var tid: int = int(Towns.ids()[0])
	var b: Dictionary = Towns.book(tid)
	var well: Vector2 = b.at
	game.field.show_town(tid)
	var best_dir := Vector2.ZERO
	var best_top := -INF
	var r0: float = Towns.radius_at(well) + 1.0
	for k in 72:                                              # a lane from the well to the gentlest ground beyond the water line
		var d := Vector2.from_angle(TAU * k / 72.0)
		var dry := true
		var soft := 0.0
		var wy: float = game.field.height_raw(well.x, well.y)
		for st in 14:
			var q: Vector2 = well + d * (r0 + 16.0 * st)
			dry = dry and game.field.height_raw(q.x, q.y) >= 1.5
		for st in range(8, 50):
			for sd in [-12.0, 12.0]:
				var q: Vector2 = well + d * (r0 + 4.0 * st) + d.orthogonal() * sd
				var y: float = game.field.height_raw(q.x, q.y)
				var sl := Vector2(game.field.height_raw(q.x + 4, q.y) - game.field.height_raw(q.x - 4, q.y), game.field.height_raw(q.x, q.y + 4) - game.field.height_raw(q.x, q.y - 4)).length() / 8.0
				if 4.0 * st + absf(y - wy) * 8.0 > WaterLine.reach() and sl < 0.33:
					soft += 1.0
		if dry and soft > best_top:
			best_top = soft
			best_dir = d
	var lane := []
	for st in 14:
		lane.append(well + best_dir * (r0 + 16.0 * st))
	game.field.plots.add_path(lane, false)
	game.field.refresh()
	b.stock["lime"] = 30
	b.stock["stone"] = 300
	b.stock["wood"] = 300
	b.purse = 3000
	# the best spot beside the lane: the one round which most cottages would stand
	var perp := best_dir.orthogonal()
	var spot = null
	var most := -1
	for a in range(70, 190, 12):
		for side in [1.0, -1.0]:
			for off in [8.0, 12.0]:
				var q: Vector2 = lane[0] + best_dir * float(a) + perp * side * off
				if str(game.field.place_service("cistern", q, false, true)) != "":
					continue
				var eff: float = game.field.water_efforts([{"at": q, "y": game.field.lane_y_at(q), "town": tid}], [], true)[0]
				if eff <= WaterLine.reach():
					continue
				var flat := 0
				for dx in range(-6, 7):
					for dz in range(-6, 7):
						var p := q + Vector2(dx, dz) * 8.0
						var g := Cottages.ground(p, 0.0, [-5.0, 5.0, -4.0, 4.0], game.field.height)
						if float(g[1]) - float(g[0]) < 3.5 and absf((p - (lane[0] as Vector2)).dot(perp)) < 20.0:
							flat += 1
				if flat > most:
					most = flat
					spot = q
	if spot == null:
		print("Cottage test: FAIL: no spot for a cistern")
		game.get_tree().quit()
		return
	var sq: Vector2 = spot
	_co_at = sq
	_co_dir = best_dir
	var n0: int = game.field.services.size()
	var how := ""
	if DisplayServer.get_name() == "headless":                # a quick run with no window: the rules only
		game.field.place_service("cistern", sq, true)
	else:
		how = str(await _in_build("cistern"))
		if how != "":
			for fr in 8:
				await game.get_tree().process_frame
			how = str(await _in_build("cistern"))
		await _in_look(sq, 46.0)
		await _in_click(_in_at(sq))
	for fr in 4:
		await game.get_tree().process_frame
	await _in_key(KEY_ESCAPE)
	await _in_key(KEY_ESCAPE)
	var placed: bool = game.field.services.size() == n0 + 1 and str(game.field.services[-1].kind) == "cistern"
	say.call("Build menu, cistern card, a click on the hillside: built %s '%s'" % [placed, how], placed)
	if not placed:
		print("Cottage test: FAIL")
		game.get_tree().quit()
		return
	var sv: Dictionary = game.field.services[-1]
	_co_at = sv.at
	var cots: Array = game.field.cottages_of(sv)
	var kinds := {}
	var worst := 0.0
	for h in cots:
		kinds[h.cottage + (" tight" if h.cot_tight else "")] = int(kinds.get(h.cottage + (" tight" if h.cot_tight else ""), 0)) + 1
		worst = maxf(worst, float(h.cot_y) - float(h.cot_low))
	var good := cots.size() > 0 and cots.size() <= Cisterns.serves()
	say.call("%d cottages came up %s, looked for in %d ms; tallest base %.1f m; the search: %s" % [cots.size(), str(kinds), game.field.cottages_ms, worst, str(Cottages.why)], good)
	ok = ok and good
	var clash := 0
	for h in cots:
		for o in cots:
			if o != h and Plots._overlap(h.poly, o.poly):
				clash += 1
		for s in game.field.services:
			if Plots._overlap(h.poly, game.field.service_shape(s)):
				clash += 1
		for ln in game.field.plots.lines:
			for q in ln.pts:
				if Plots._inside(h.poly, q):
					clash += 1
		for o in game.field._usable:
			if str(o.get("pid", "")) != str(h.pid) and Plots._overlap(h.poly, o.poly):
				clash += 1
				print("  over plot ", o.get("pid", "-"), " kind ", o.kind, " approved ", Play.is_approved(o))
	say.call("yards over a lane, a building, a plot or each other: %d" % clash, clash == 0)
	ok = ok and clash == 0
	var left: int = game.field._empty.filter(func(h): return str(h.kind) != "annex" and not h.has("cottage") and not Play.is_approved(h) and (h.m as Vector2).distance_to(sv.at) < 40.0 and game.field.water_efforts([{"at": h.m, "y": game.field.lane_y_at(h.m), "town": tid}])[0] <= WaterLine.reach() and str(game.field.water_by[0]) == "cistern").size()
	say.call("ordinary plots still suggested on the cistern's ground: %d" % left, left == 0)
	ok = ok and left == 0
	await _ss_view(_co_at, 75.0, rad_to_deg(atan2(-best_dir.x, -best_dir.y)) + 25.0, -28.0)
	await _co_shot("1-spots-waiting")
	var gone_id := str(cots[-1].pid)
	game.field.set_tool("approve")
	game.field._hover = cots[-1].c
	game.field._paint(true)
	game.field.refresh()
	var took: bool = not Play.fixed.has(gone_id) and Cottages.removed.size() == 1
	say.call("Shift and the Approve brush on an empty one: taken away %s, %d left, none came back there" % [took, game.field.cottages_of(sv).size()], took)
	ok = ok and took
	game.field.set_tool("select")
	for k in 14:                                              # families come
		game.field._arrivals = {tid: 3}
		game.field._arrive_refresh = true
		game.field.refresh(false)
		game.field._arrive_refresh = false
	for s in game.field.sites:
		s.t = 1000.0
	for fr in 6:
		await game.get_tree().process_frame
	cots = game.field.cottages_of(sv)
	var lived: int = cots.filter(func(h): return int(Play.homes.get(str(h.pid), 0)) > 0).size()
	var drawn: int = game.field.house_nodes.keys().filter(func(k): return str(k).begins_with("cot:")).size()
	say.call("families settled: %d of %d cottages lived in, %d models in the scene; fed by the cistern: %d" % [lived, cots.size(), drawn, game.field.cistern_houses(sv).size()], lived > 0 and drawn == lived)
	ok = ok and lived > 0 and drawn == lived
	await _ss_view(_co_at, 75.0, rad_to_deg(atan2(-best_dir.x, -best_dir.y)) + 25.0, -28.0)
	await _co_shot("2-level-1")
	var up := 0
	for h in cots:
		if int(Play.homes.get(str(h.pid), 0)) > 0 and up % 2 == 0:
			game.field.households.house_levels[str(h.pid)] = 2
		up += 1
	game.field.refresh(false)
	game.field.refresh(false)
	var twos: int = game.field.house_nodes.keys().filter(func(k): return str(k).begins_with("cot:") and str(k).contains(" l2 ")).size()
	say.call("half set to level 2: %d level 2 models" % twos, twos > 0)
	ok = ok and twos > 0
	await _co_shot("3-some-at-level-2")
	var one: Dictionary = cots.filter(func(h): return int(Play.homes.get(str(h.pid), 0)) > 0)[0]
	await _ss_view(one.c, 26.0, rad_to_deg(float(one.cot_yaw)) - 30.0, -20.0)
	await _co_shot("4-close")
	say.call("its card: %s" % game.field.house_lines(game.field.plots.houses.filter(func(h): return str(h.get("pid", "")) == str(one.pid))[0]).substr(0, 160).replace("\n", " / "))
	say.call("the cistern's card: %s" % game.field.cistern_lines(sv).replace("\n", " / "))
	var t0 := Time.get_ticks_msec()
	game.field.refresh(false)
	say.call("a redraw with them: %d ms" % (Time.get_ticks_msec() - t0))
	Engine.set_meta("co_before", _co_state())
	Engine.set_meta("co_at", _co_at)
	Engine.set_meta("co_dir", _co_dir)
	Engine.set_meta("co_ok", ok)
	if not SaveGame.save(game.field, "cottagetest"):
		print("Cottage test: FAIL: not saved")
		game.get_tree().quit()
		return
	game.field.load_game("cottagetest")


func _ct_shot(tag: String) -> void:
	for wa in OS.get_cmdline_user_args():
		if wa.begins_with("--cisternshots="):
			for i in 6:
				await game.get_tree().process_frame
			game.get_viewport().get_texture().get_image().save_png(wa.trim_prefix("--cisternshots=") + tag + ".png")


## The cistern nearest the test's spot and the houses on it, as one line to compare.
func _ct_state() -> String:
	game.field.refresh(false)
	var best = null
	for s in game.field.services:
		if str(s.kind) == Cisterns.KIND and (best == null or (s.at as Vector2).distance_to(_ct_at) < (best.at as Vector2).distance_to(_ct_at)):
			best = s
	if best == null:
		return "no cistern"
	var ids: Array = game.field.cistern_houses(best).duplicate()
	ids.sort()
	var parts := PackedStringArray()
	for id in ids:
		parts.append("%s level %d, %d home floor(s)" % [str(id), game.field.households.house_level_of(str(id)), int(Play.homes.get(str(id), 0))])
	return "cistern %.0f m from the test's spot, %d houses: %s" % [(best.at as Vector2).distance_to(_ct_at), ids.size(), "; ".join(parts)]


func _cistern_test() -> void:
	Cottages.off = true                                       # this test is of plots along the lane (v1.208); cottages: --cottagetest
	if game._ct_before != "":                                      # the second pass, after the save was loaded
		if Engine.has_meta("ct_two"):
			return
		Engine.set_meta("ct_two", true)
		for fr in 10:
			await game.get_tree().process_frame
		var now := _ct_state()
		_ct_out.append("after a save and a load: %s" % ("the same (%s)" % now.substr(0, 60) if now == game._ct_before else "DIFFERENT: '%s' (was '%s')" % [now, game._ct_before]))
		_ct_ok = _ct_ok and now == game._ct_before
		var yaw_l := rad_to_deg(atan2(-_ct_dir.x, -_ct_dir.y))   # the camera stands downhill of the cistern, looking up the lane
		await _ss_view(_ct_at, 26.0, yaw_l + 30.0, -20.0)
		await _ct_shot("8-the-cistern-close")
		await _ss_view(_ct_at, 26.0, yaw_l - 60.0, -16.0)
		await _ct_shot("9-the-cistern-along-the-slope")
		await _ss_view(_ct_at, 70.0, yaw_l + 25.0, -26.0)
		await _ct_shot("10-the-cistern-pocket-on-the-hillside")
		await _ss_view(_ct_at, 70.0, yaw_l + 160.0, -24.0)
		await _ct_shot("11-the-pocket-from-above-the-town-below")
		await _ss_view(_ct_at - _ct_dir * 40.0, 190.0, yaw_l - 35.0, -30.0)
		await _ct_shot("12-the-town-and-its-pocket")
		for l in _ct_out:
			print("Cistern test: " + l)
		print("Cistern test: %s" % ("PASS" if _ct_ok else "FAIL"))
		game.get_tree().quit()
		return
	if Engine.has_meta("ct_done"):
		return
	Engine.set_meta("ct_done", true)
	var out := PackedStringArray()
	var say := func(line: String) -> void:
		out.append(line)
		print("Cistern step: " + line)
	var ok := true
	var gu: GameUI = game.field.game_ui
	game.field.set_tool("select")
	game.field.close_picker()
	var tid: int = int(Towns.ids()[0])
	var b: Dictionary = Towns.book(tid)
	var well: Vector2 = b.at
	var reach := WaterLine.reach()
	game.field.show_town(tid)
	game.field.refresh()
	# 1. a lane from the well straight up the hill, as in the water line test
	var best_dir := Vector2.ZERO
	var best_top := -INF
	var r0: float = Towns.radius_at(well) + 1.0
	for k in 48:
		var d := Vector2.from_angle(TAU * k / 48.0)
		var dry := true
		for st in 14:
			var q: Vector2 = well + d * (r0 + 16.0 * st)
			if game.field.height_raw(q.x, q.y) < 1.5:
				dry = false
		var top: Vector2 = well + d * (r0 + 16.0 * 13)
		if dry and game.field.height_raw(top.x, top.y) > best_top:
			best_top = game.field.height_raw(top.x, top.y)
			best_dir = d
	if best_dir == Vector2.ZERO:
		print("Cistern test: FAIL: no dry line of 210 m from the well")
		game.get_tree().quit()
		return
	var lane := PackedVector2Array()
	for st in 14:
		lane.append(well + best_dir * (r0 + 16.0 * st))
	var well_y: float = game.field.height(well.x, well.y)
	game.field.plots.add_path(Array(lane), false)
	game.field.refresh()
	var perp := best_dir.orthogonal()
	var along := func(q: Vector2) -> float: return (q - lane[0]).dot(best_dir)
	var near_lane := func(q: Vector2) -> bool: return absf((q - lane[0]).dot(perp)) < 12.0 and along.call(q) > 4.0 and along.call(q) < 16.0 * 13 + 2.0
	var free_plots := func() -> Array: return game.field._empty.filter(func(h): return near_lane.call(h.m) and not Play.is_approved(h) and str(h.kind) != "annex")
	var sugg0: Array = free_plots.call()
	var gone: Array = game.field.water_gone.filter(func(g): return near_lane.call(g.at))
	var first_out := INF
	for g in gone:
		first_out = minf(first_out, float(along.call(g.at)))
	say.call("a 208 m lane drawn by the test from the well straight up the hill: %d plots suggested along it, %d stopped by the water line, the first %.0f m up the lane" % [sugg0.size(), gone.size(), first_out])
	if gone.is_empty():
		print("Cistern test: FAIL: the water line stops nothing on this lane")
		game.get_tree().quit()
		return
	# 2. a spot for the cistern beside the lane, beyond the line
	var spot = null
	var whys := {}
	for a in range(int(first_out) + 30, int(first_out) + 85, 5):
		for side in [1.0, -1.0]:
			for off in [8.0, 10.0, 13.0, 16.0]:
				var q: Vector2 = lane[0] + best_dir * float(a) + perp * side * off
				if spot == null and float(along.call(q)) < 200.0:
					var w := str(game.field.place_service("cistern", q, false, true))
					if w == "":
						spot = q
					else:
						whys[w] = int(whys.get(w, 0)) + 1
	if spot == null:
		print("Cistern test: FAIL: no spot for a cistern by the lane: %s" % str(whys))
		game.get_tree().quit()
		return
	var sq: Vector2 = spot
	_ct_at = sq
	var spot_eff: float = game.field.water_efforts([{"at": sq, "y": game.field.lane_y_at(sq), "town": tid}])[0]
	var need_lime := Coin.cost_lime("cistern")
	b.stock["lime"] = 0
	b.stock["stone"] = int(b.stock.get("stone", 0)) + 20
	b.purse = int(b.purse) + 100
	# 3. by the menu, with no lime: refused
	var how := str(await _in_build("cistern"))
	if how != "":                                             # the bar had just been drawn again: once more
		for fr in 8:
			await game.get_tree().process_frame
		how = str(await _in_build("cistern"))
	var card := gu.find_child("Card_cistern", true, false) as Control
	var card_tip := card.tooltip_text if card != null else "NO CARD"
	var n0: int = game.field.services.size()
	await _in_look(sq, 46.0)
	await _in_click(_in_at(sq))
	for fr in 4:
		await game.get_tree().process_frame
	var refused: bool = game.field.services.size() == n0
	say.call("Build, Town and water, 'cistern' (%s; its card says '%s'), a click %.0f m up the lane, %.0f m above the well, %.0f effort from the well, with no lime in the town: %s; the game says '%s'" % ["menu ok" if how == "" else how, card_tip.replace("\n", " / ").substr(0, 200), float(along.call(sq)), game.field.height(sq.x, sq.y) - well_y, spot_eff, "nothing built" if refused else "BUILT", str(game.field.note)])
	ok = ok and how == "" and refused and need_lime > 0 and spot_eff > reach
	# 4. with lime: built
	b.stock["lime"] = need_lime + 3
	var purse0 := int(b.purse)
	var stone0 := int(b.stock.get("stone", 0))
	if game.field.tool != "place" or str(game.field.place_kind) != "cistern":
		await _in_build("cistern")
	await _in_look(sq, 46.0)
	await _in_move(_in_at(sq))
	for fr in 4:
		await game.get_tree().process_frame
	await _ct_shot("1-cistern-ghost-beyond-the-line")
	await _in_click(_in_at(sq))
	for fr in 4:
		await game.get_tree().process_frame
	var placed: bool = game.field.services.size() == n0 + 1 and str(game.field.services[-1].kind) == "cistern"
	await _in_key(KEY_ESCAPE)
	await _in_key(KEY_ESCAPE)
	if not placed:
		say.call("with lime in the town the click built NOTHING: '%s'" % str(game.field.note))
		print("Cistern test: FAIL")
		game.get_tree().quit()
		return
	var sv: Dictionary = game.field.services[-1]
	_ct_at = sv.at
	var rect: Array = game.field.service_shape(sv, 0.0)
	var lo := INF
	var hi := -INF
	for c in rect:
		lo = minf(lo, game.field.height_raw((c as Vector2).x, (c as Vector2).y))
		hi = maxf(hi, game.field.height_raw((c as Vector2).x, (c as Vector2).y))
	say.call("with %d lime in the town, the same click: a cistern built %.1f m from the click, in town %d; the ground falls %.1f m under it; paid %d coin, %d stone, %d lime" % [need_lime + 3, (sv.at as Vector2).distance_to(sq), int(sv.get("town", -1)), hi - lo, purse0 - int(b.purse), stone0 - int(b.stock.get("stone", 0)), need_lime + 3 - int(b.stock.get("lime", 0))])
	ok = ok and purse0 - int(b.purse) == Coin.cost("cistern") and stone0 - int(b.stock.get("stone", 0)) == Coin.cost_stone("cistern") and need_lime + 3 - int(b.stock.get("lime", 0)) == need_lime and int(sv.get("town", -1)) == tid
	game.field.refresh()
	# 5. plots appear round it; the marking
	var sugg1: Array = free_plots.call()
	var fresh: Array = sugg1.filter(func(h): return float(along.call(h.m)) > first_out - 3.0)
	say.call("the plan again: %d plots suggested along the lane (%d before), %d of them beyond the old line, round the cistern (one cistern feeds %d)" % [sugg1.size(), sugg0.size(), fresh.size(), Cisterns.serves()])
	ok = ok and fresh.size() > 0 and fresh.size() <= Cisterns.serves() and sugg1.size() == sugg0.size() + fresh.size()
	await _wl_tool("draw")
	for fr in 6:
		await game.get_tree().process_frame
	var by_c := 0
	var red := 0
	for m in game.field.water_marks_now():
		if near_lane.call(m.a):
			if str(m.get("by", "")) == Cisterns.KIND:
				by_c += 1
			if int(m.band) == 2:
				red += 1
	var c_al: float = along.call(sv.at)
	await _in_look(lane[0] + best_dir * c_al, 70.0)
	await _in_move(_in_at(lane[0] + best_dir * c_al + perp * 2.0))
	for fr in 8:
		await game.get_tree().process_frame
	var hint := gu.strip_hint.text
	say.call("Roads on the tool bar: along the lane %d stretches are in reach of the cistern, %d are still red; the mouse over the lane by the cistern: '%s'" % [by_c, red, hint.replace("\n", " / ")])
	ok = ok and by_c > 0 and hint.contains("cistern")
	await _ct_shot("2-the-lane-marked-round-the-cistern")
	await _in_look(lane[0] + best_dir * 104.0, 185.0)
	await _ct_shot("3-the-whole-lane-marked")
	await _in_key(KEY_ESCAPE)
	# 6. approve the new plots by the brush; families build
	await _wl_tool("approve")
	for h in fresh:
		if not Play.is_approved(h):
			await _in_look(h.c, 40.0)
			await _in_click(_in_at(h.c))
			for fr in 4:
				await game.get_tree().process_frame
	await _in_key(KEY_ESCAPE)
	b.stock["stone"] = int(b.stock.get("stone", 0)) + 120
	b.stock["wood"] = int(b.stock.get("wood", 0)) + 200
	var days := 0
	var fed: Array = []
	while days < 25:
		_save_test_days(1)
		game.field.refresh(false)
		days += 1
		fed = game.field.cistern_houses(sv)
		if fed.filter(func(id): return int(Play.homes.get(str(id), 0)) > 0).size() >= fresh.size():
			break
	var lived: int = fed.filter(func(id): return int(Play.homes.get(str(id), 0)) > 0).size()
	say.call("the %d plots approved by the Approve brush and clicks; after %d days %d houses draw from the cistern, %d of them with families living in them; plots still suggested beyond the old line: %d" % [fresh.size(), days, fed.size(), lived, free_plots.call().filter(func(h): return float(along.call(h.m)) > first_out - 3.0).size()])
	ok = ok and lived > 0 and fed.size() <= Cisterns.serves()
	# 7. more houses until the cistern is full, then one more: with the water line off, as a player before v1.207 could
	var ninth := ""
	var tries := 0
	WaterLine.off = true
	game.field.refresh()
	while tries < 12 and ninth == "":
		tries += 1
		var nxt = null
		for h in game.field._empty:
			if near_lane.call(h.m) and not Play.is_approved(h) and str(h.kind) != "annex" and float(along.call(h.m)) > first_out + 4.0 and (nxt == null or (h.m as Vector2).distance_to(sv.at) < (nxt.m as Vector2).distance_to(sv.at)):
				nxt = h
		if nxt == null:
			break
		var nat: Vector2 = nxt.c
		await _wl_tool("approve")
		await _in_look(nat, 40.0)
		await _in_click(_in_at(nat))
		for fr in 4:
			await game.get_tree().process_frame
		await _in_key(KEY_ESCAPE)
		var d2 := 0
		while d2 < 8 and not _wl_house(nat).contains("home floor"):
			_save_test_days(1)
			game.field.refresh(false)
			d2 += 1
		days += d2
		game.field.refresh()
		for h in game.field.plots.houses:
			var id: String = game.field.house_id(h)
			if str(h.kind) != "annex" and str(game.field.households.water_from.get(id, {}).get("by", "")) == "full" and int(Play.homes.get(id, 0)) > 0:
				ninth = id
	WaterLine.off = false
	game.field.refresh()
	fed = game.field.cistern_houses(sv)
	var ninth_m := Vector2.ZERO
	var one_m := Vector2.ZERO
	var one_id := ""
	for h in game.field.plots.houses:
		if game.field.house_id(h) == ninth:
			ninth_m = h.m
		if fed.has(game.field.house_id(h)) and int(Play.homes.get(game.field.house_id(h), 0)) > 0 and one_id == "":
			one_id = game.field.house_id(h)
			one_m = h.m
	say.call("%d more plots approved one at a time with the water line switched off: the cistern now feeds %d houses; %s" % [tries, fed.size(), ("house %s stands in its reach and is NOT fed" % ninth) if ninth != "" else "NO house was left unfed"])
	ok = ok and fed.size() == Cisterns.serves() and ninth != ""
	# 8. the cards
	var c_card := str(await _ct_card(sv.at, 1.5, 30.0))
	say.call("a click on the cistern: its card says '%s'" % c_card.substr(0, 330))
	ok = ok and c_card.contains("this cistern is full") and c_card.contains("%d of %d" % [Cisterns.serves(), Cisterns.serves()])
	await _ct_shot("4-the-cistern-card")
	if ninth != "":
		var n_card := str(await _ct_card(ninth_m, 3.0, 34.0))
		say.call("a click on the unfed house: its card says '%s'" % n_card.substr(0, 420))
		ok = ok and n_card.contains("this cistern is full")
		await _ct_shot("5-the-ninth-house-card")
	var h_card := str(await _ct_card(one_m, 3.0, 34.0))
	say.call("a click on a house the cistern feeds (%s, level %d): '%s'" % [one_id, game.field.households.house_level_of(one_id), h_card.substr(0, 420)])
	ok = ok and h_card.contains("ainwater from the cistern")
	await _ct_shot("6-a-cistern-house-card")
	game.field.close_picker()
	# 9. the cap: that house set to level 2 by the test, then days with everything in stock
	game.field.households.house_levels[one_id] = Cisterns.level_most()
	game.field.refresh(false)
	b.stock["stone"] = int(b.stock.get("stone", 0)) + 200
	b.stock["wood"] = int(b.stock.get("wood", 0)) + 200
	b.stock["lime"] = int(b.stock.get("lime", 0)) + 50
	b.purse = int(b.purse) + 500
	_save_test_days(3)
	game.field.refresh(false)
	var cap_card := str(await _ct_card(one_m, 3.0, 34.0))
	var top_well := 0
	for h in game.field.plots.houses:
		var id2: String = game.field.house_id(h)
		if str(h.kind) != "annex" and str(game.field.households.water_from.get(id2, {}).get("by", "")) == "well":
			top_well = maxi(top_well, game.field.households.house_level_of(id2))
	var short := str(game.field.upgrade_short.get(tid, ""))
	say.call("that house set to level %d by the test, then 3 days with coin, stone, wood and lime to spare: it is at level %d, ready to move up %s; its card says '%s'; the town's highest well house is at level %d; the town's 'waiting to move up' line: '%s'" % [Cisterns.level_most(), game.field.households.house_level_of(one_id), "YES" if Upgrades.ready.has(one_id) else "no", cap_card.substr(0, 200), top_well, short])
	ok = ok and game.field.households.house_level_of(one_id) == Cisterns.level_most() and not Upgrades.ready.has(one_id) and cap_card.contains("ainwater only")
	await _ct_shot("7-the-level-cap-on-the-card")
	game.field.close_picker()
	# 10. a woodcutter family on rainwater
	var wood_id := ""
	var wood_why := ""
	for h in game.field.plots.houses:
		var id3: String = game.field.house_id(h)
		if wood_id == "" and fed.has(id3) and int(Play.homes.get(id3, 0)) > 0 and str(h.get("use", "home")) == "home":
			game.field.picked = h.m
			wood_why = str(game.field.choose_function("woodcutter"))
			if wood_why == "":
				wood_id = id3
	game.field.close_picker()
	_save_test_days(2)
	game.field.refresh(false)
	var wood_ok := false
	for h in game.field.plots.houses:
		if game.field.house_id(h) == wood_id:
			wood_ok = str(h.get("use", "")) == "woodcutter" and int(Play.homes.get(wood_id, 0)) > 0 and str(game.field.households.water_from.get(wood_id, {}).get("by", "")) == Cisterns.KIND
	say.call("a house on the cistern made a woodcutter family's (the game's own rule for it, called by the test): %s" % (("house %s; two days later it is a woodcutter's, lived in, on rainwater: %s" % [wood_id, "yes" if wood_ok else "NO"]) if wood_id != "" else "REFUSED for every cistern house: '%s'" % wood_why))
	ok = ok and wood_ok
	_ct_dir = best_dir
	# 12. save and load: the second pass compares
	_ct_out = out
	_ct_ok = ok
	game._ct_before = _ct_state()
	say.call("before the save: %s" % game._ct_before)
	if not SaveGame.save(game.field, "cisterntest"):
		print("Cistern test: FAIL: " + SaveGame.last_note)
		game.get_tree().quit()
		return
	game.field.load_game("cisterntest")
