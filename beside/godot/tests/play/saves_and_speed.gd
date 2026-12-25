extends "res://tests/play/play_test.gd"
## Saving and loading, the same game twice, freezes and how long things take.

## v1.141 (--play --freshstart --freshdays=N --savetest): save, play 5 more days, load the save
## (the scene is rebuilt from it), check the town is as it was when saved, play the same 5 days
## again and compare. PASS = the loaded town matches; the 5-day comparison is printed as well.
static var _save_test_after := ""


## v1.141: the town in a few numbers, for the save test: lanes, placed things (with each piazza's
## height and size), approved plots, families, each family level, routes, voyages, camps, and each
## town's purse, stock and boats.
func _save_sum() -> String:
	var lv: Variant = {}
	for k in game.field.households.levels:
		lv[int(game.field.households.levels[k])] = int(lv.get(int(game.field.households.levels[k]), 0)) + 1
	var tw := []
	var lvk: Array = lv.keys()
	lvk.sort()
	lv = str(lvk.map(func(k): return "%d: %d" % [k, lv[k]]))
	for t in Towns.ids():
		var b := Towns.book(t)
		var sk: Array = b.stock.keys()
		sk.sort()
		var bk: Array = b.get("boats", {}).keys()
		bk.sort()
		tw.append("%s purse %d level %d boats %s stock %s" % [str(b.name), int(b.purse), int(b.get("level", 1)), str(bk.map(func(k): return "%s=%d" % [k, int(b.boats[k])])),
			str(sk.map(func(k): return "%s=%d" % [k, int(b.stock[k])]))])
	var wells := []
	var camps := 0
	var sites := 0
	for sv in game.field.services:
		if Towns.is_well(str(sv.kind)):
			wells.append("%.1f/%.1f" % [float(sv.get("pad_y", -99.0)), Towns.radius_at(sv.at)])
		if Towns.is_second(str(sv.kind)):                       # B4: a second well, and the town it is for
			wells.append("second for town %d: %.1f/%.1f" % [int(sv.get("town", 0)), float(sv.get("pad_y", -99.0)), Towns.radius_at(sv.at)])
		if sv.has("outpost"):
			camps += 1
		if sv.has("site"):
			sites += 1
	var lk: Array = game.field.households.levels.keys()
	lk.sort()
	var lmap := ",".join(lk.map(func(k): return "%s=%d" % [k, int(game.field.households.levels[k])]))
	var drawn := {}                                          # Adam's bug 3: the level each house is drawn at
	for hq in game.field.plots.houses:
		if str(hq.get("kind", "")) != "annex":
			drawn[int(hq.get("level", 1))] = int(drawn.get(int(hq.get("level", 1)), 0)) + 1
	var dk: Array = drawn.keys()
	dk.sort()
	var carts := 0                                            # carts plan D1: cart roads, listed only when there are any
	for pa in game.field.plots.paths:
		carts += 1 if bool(pa.get("cart", false)) else 0
	var cart_note := (" | cart roads %d" % carts) if carts > 0 else ""
	var lands := Routes.list.filter(func(r): return Routes.is_land(r))   # carts plan D3: land routes, listed only when there are any
	if not lands.is_empty():
		cart_note += " | land routes %d, last day %s" % [lands.size(), str(lands.map(func(r): return int(r.last)))]
	return "drawn at %s | level map %s | paths %d | services %d (sites %d, camps %d) | wells %s | approved %d | homes %d | families %d | day %d | levels %s | houses %d | routes %d | voyages %d | charted %d | %s" % [
		str(dk.map(func(k): return "L%d=%d" % [k, drawn[k]])), str(lmap.hash()), game.field.plots.paths.size(), game.field.services.size(), sites, camps, str(wells), Play.approved.size(), Play.homes.size(), Play.arrived,
		Records.today, str(lv), game.field.plots.houses.size(), Routes.list.size(), Voyages.list.size(), Chart.seen.size(), "; ".join(tw) + cart_note]


func _save_test() -> void:
	if game._save_test_before == "":
		game._save_test_before = _save_sum()
		print("Save test: before: " + game._save_test_before)
		if not SaveGame.save(game.field, "test"):
			print("Save test: FAIL: " + SaveGame.last_note)
			game.get_tree().quit()
			return
		print("Save test: file %d bytes" % FileAccess.get_file_as_string(SaveGame.path("test")).length())
		_save_test_days(5)
		_save_test_after = _save_sum()
		game.field.load_game("test")
		return
	await game.get_tree().process_frame
	var after := _save_sum()
	print("Save test: loaded: " + after)
	var ok := after == game._save_test_before
	if not ok:
		var a := game._save_test_before.split(" | ")
		var b := after.split(" | ")
		for k in mini(a.size(), b.size()):
			if a[k] != b[k]:
				print("Save test: differs: was [%s] now [%s]" % [a[k], b[k]])
	_save_test_days(5)
	var later := _save_sum()
	print("Save test: 5 days on, kept game:   " + _save_test_after)
	print("Save test: 5 days on, loaded game: " + later)
	print("Save test: the next 5 days %s" % ("match" if later == _save_test_after else "differ (see above)"))
	print("Save test: %s" % ("PASS" if ok else "FAIL (differs)"))
	game.get_tree().quit()


## Plan H1: the pier rules in the real game with no window (--freshstart --pierrules): a pier from a gentle
## shore, a T and an L from it, by the rules; then the game is saved and read back, and the piers must be there
## as they were.
## T8 test: 30 sunrises played from a save with real frames between (so the night's work can run), then every town's
## coin, stock, families and levels, and live crates, printed as one line to compare between the switch off and on.
func _spread_test() -> void:
	if Engine.has_meta("spt"):
		return
	Engine.set_meta("spt", true)
	for fr in 20:
		await game.get_tree().process_frame
	Play.ready()
	Play.cfg["autosave"] = false
	var day0 := Records.today
	var t0 := Time.get_ticks_msec()
	var longest := 0
	while Records.today < day0 + 30:
		var f0 := Time.get_ticks_usec()
		game.field._play_tick(2.0)
		longest = maxi(longest, int((Time.get_ticks_usec() - f0) / 1000))
		await game.get_tree().process_frame
	var out := []
	for tid in Towns.ids():
		var b := Towns.book(int(tid))
		var st := (b.stock as Dictionary).keys()
		st.sort()
		out.append("town %s: coin %d, stock %s" % [str(tid), int(b.purse), str(st.map(func(k): return "%s %s" % [k, str(b.stock[k])]))])
	var lv := {}
	var fam := 0
	for h in game.field.plots.houses:
		if str(h.get("kind", "")) == "annex":
			continue
		fam += int(h.get("families", 1))
		var l := int(game.field.households.house_level_of(game.field.house_id(h)))
		lv[l] = int(lv.get(l, 0)) + 1
	out.append("families %d, houses by level %s" % [fam, str(lv)])
	for tid in LiveFish.towns:
		out.append("live %s: %s" % [str(tid), str(LiveFish.towns[tid].count)])
	print("Spread test: %d sunrises in %.1f s, the longest frame %d ms, night work used at %d sunrises (%d towns worked out at night)" % [Records.today - day0, (Time.get_ticks_msec() - t0) / 1000.0, longest, game.field.night_hits, game.field.night_runs])
	print("Spread test state: " + " | ".join(out))
	game.get_tree().quit()


## Plan Q1: the freeze line written for this cause since `n0` lines, waiting a few frames for it.
func _fz_line(cause: String, n0: int) -> String:
	for i in 12:
		await game.get_tree().process_frame
	for k in range(FreezeLog.recent.size() - 1, -1, -1):
		if FreezeLog.recent[k].contains(cause):
			return FreezeLog.recent[k]
	return ""


## Plan Q1: how much of a freeze line's time its parts account for, and the parts in short.
func _fz_sum(line: String) -> Dictionary:
	var total := float(line.get_slice("FREEZE ", 1).get_slice(" ms", 0)) if line.contains("FREEZE ") else 0.0
	var rest := float(line.get_slice("waiting) ", 1).get_slice(",", 0)) if line.contains("waiting) ") else total
	var parts := line.get_slice(" | ", 6) if line.get_slice_count(" | ") > 6 else ""
	return {"total": total, "rest": rest, "share": 1.0 - rest / maxf(1.0, total), "parts": parts}


func _freeze_test() -> void:
	if Engine.has_meta("fz_done"):
		return
	Engine.set_meta("fz_done", true)
	var tag := "Freeze test: "
	var ok := true
	for i in 20:
		await game.get_tree().process_frame
	FreezeLog.cfg.limit_ms = 40                              # the test's own limit, so each of these slow steps shows (the game's is 250)
	print(tag, "the log file: %s; the test lowers the limit to %d ms so every step below is caught (the game's limit is 250 ms)" % [FreezeLog.file_path(), int(FreezeLog.cfg.limit_ms)])
	var tid: int = Towns.active
	var b := Towns.book(tid)
	b.purse = int(b.purse) + 300
	var results := []
	var check := func(cause: String, how: String, line: String) -> void:
		var S: Dictionary = _fz_sum(line)
		var good: bool = line != "" and float(S.share) >= 0.6
		results.append(good)
		print(tag, "%s (%s): %s" % [cause, how, ("a line, %.0f ms, its parts account for %.0f%%: %s" % [float(S.total), float(S.share) * 100.0, str(S.parts)]) if line != "" else "NO LINE"])
	# 1. end of day
	var n0 := FreezeLog.freezes
	game.field._play_tick(float(Coin.cfg.rent.every_seconds) + 0.1)
	check.call("end of day", "the day's clock run on to rent day", await _fz_line("end of day", n0))
	# 2. a plot approved, by the Approve tool and a click
	var spot := Vector2.INF
	for h in game.field._usable:
		if h.kind != "annex" and not Play.is_approved(h) and int(h.get("town", tid)) == tid and spot == Vector2.INF:
			spot = h.m
	await _wl_tool("approve")
	await _in_look(spot, 45.0)
	n0 = FreezeLog.freezes
	await _in_click(_in_at(spot))
	check.call("a plot approved", "the Approve plots tool and a click", await _fz_line("a plot approved", n0))
	await _in_key(KEY_ESCAPE)
	# 3. a lane drawn, by the Roads tool: clicks, the mouse moved while drawing, then Enter
	var p0 := Vector2.INF
	var p1 := Vector2.INF
	for pth in game.field.plots.paths:
		if p0 != Vector2.INF:
			break
		var pts: PackedVector2Array = pth.pts
		var end := pts[pts.size() - 1]
		var back := (end - pts[pts.size() - 2]).normalized()
		for turn in [0.0, 0.5, -0.5, 1.0, -1.0]:
			var q := end + back.rotated(turn) * 22.0
			if game.field.height(q.x, q.y) > 0.5 and (game.field.route_round([end, q]).bad as Array).is_empty():
				p0 = end
				p1 = q
				break
	if p0 == Vector2.INF:
		print(tag, "a lane drawn: NO ROOM FOUND for a test lane")
		results.append(false)
	else:
		await _wl_tool("draw")
		await _in_look((p0 + p1) * 0.5, 60.0)
		await _in_click(_in_at(p0))
		n0 = FreezeLog.freezes
		for k in 4:
			await _in_move(_in_at(p0.lerp(p1, 0.25 * (k + 1))))
		var during := await _fz_line("a lane being drawn", n0)
		await _in_click(_in_at(p1))
		n0 = FreezeLog.freezes
		await _in_key(KEY_ENTER)
		var fin := await _fz_line("a lane drawn (finished)", n0)
		check.call("a lane drawn", "the Roads tool, two clicks and Enter", fin)
		print(tag, "while the lane was being drawn (the mouse moving, the way round worked out each move): %s" % (("a line, %.0f ms: %s" % [float(_fz_sum(during).total), str(_fz_sum(during).parts)]) if during != "" else "no frame over %d ms" % int(FreezeLog.cfg.limit_ms)))
		var lr := float(fin.get_slice("lane route ", 1).get_slice(",", 0)) if fin.contains("lane route ") else 0.0
		var pp := float(fin.get_slice("planning plots ", 1).get_slice(",", 0)) if fin.contains("planning plots ") else 0.0
		print(tag, "the finished lane split: finding the way round %.0f ms, planning the plots %.0f ms, the redraw (everything else) %.0f ms" % [lr, pp, maxf(0.0, float(_fz_sum(fin).total) - lr - pp)])
		await _in_key(KEY_ESCAPE)
	# 4. a building placed, by Build, its card and a click
	var kind := ""
	var at := Vector2.INF
	for k2 in ["wood_store", "store_house", "shrine"]:
		if kind != "":
			break
		for r in [14.0, 18.0, 22.0, 26.0, 30.0]:
			for a in 24:
				var q: Vector2 = (b.at as Vector2) + Vector2.from_angle(TAU * a / 24.0) * r
				if at == Vector2.INF and game.field.place_service(k2, q, false, true) == "":
					at = q
					kind = k2
	if kind == "":
		print(tag, "a building placed: NO SPOT FOUND")
		results.append(false)
	else:
		var why_b: String = await _in_build(kind)
		await _in_look(at, 45.0)
		n0 = FreezeLog.freezes
		await _in_click(_in_at(at))
		check.call("a building placed", "Build, the %s card and a click%s" % [kind, "" if why_b == "" else " (" + why_b + ")"], await _fz_line("a building placed", n0))
		await _in_key(KEY_ESCAPE)
		await _in_key(KEY_ESCAPE)
	# 5. a save (by the game's own save; the Menu's Save button is not clicked here)
	n0 = FreezeLog.freezes
	game.field.save_game("freezetest")
	var sl := await _fz_line("a save", n0)
	print(tag, "a save (the game's own save function): %s" % (("a line, %.0f ms" % float(_fz_sum(sl).total)) if sl != "" else "no frame over %d ms" % int(FreezeLog.cfg.limit_ms)))
	# 6. what the log costs a frame
	FreezeLog.cost_sum = 0
	FreezeLog.cost_n = 0
	for i in 240:
		await game.get_tree().process_frame
	print(tag, "the log's own cost: %.3f ms a frame on average over %d frames" % [float(FreezeLog.cost_sum) / maxf(1.0, FreezeLog.cost_n) / 1000.0, FreezeLog.cost_n])
	FreezeLog.flush()
	var txt := FileAccess.get_file_as_string(FreezeLog._file)
	print(tag, "the file holds %d lines; the first: '%s'" % [txt.split("\n", false).size(), txt.get_slice("\n", 0).left(160)])
	ok = results.all(func(x): return x) and results.size() == 4 and txt.contains("FREEZE")
	print(tag, "PASS" if ok else "FAIL")
	game.get_tree().quit()


# ---------------------------------------------------------------- speed plan F1: --speedtest=<slot>
## Times what freezes the game, in a loaded save: an ordinary end of day (one normal step across rent day), a function
## change, approving a plot with and without a family waiting, placing a building, finishing a road. Prints a table with
## each one's parts (the freeze log's names). Never writes to a save slot. Cloud numbers differ from a PC's.
func _st_parts() -> String:
	var p: Dictionary = FreezeLog._parts.duplicate()
	var ks := p.keys()
	ks.sort_custom(func(a, b): return int(p[a]) > int(p[b]))
	var out := PackedStringArray()
	for k in ks.slice(0, 6):
		out.append("%s %.0f" % [k, float(p[k]) / 1000.0])
	return ", ".join(out)


## --playtimes=<slot>: the game played in real frames: five ends of day, families arriving, and a player's own actions,
## each followed by two and a half seconds of play. Says the longest frames of each. Writes no save.
func _ft_watch(what: String, secs := 2.5) -> void:
	var t0 := Time.get_ticks_usec()
	var last := t0
	var all := []
	while Time.get_ticks_usec() - t0 < int(secs * 1000000.0):
		await game.get_tree().process_frame
		var now := Time.get_ticks_usec()
		all.append((now - last) / 1000.0)
		last = now
	all.append_array([0.0, 0.0, 0.0])
	all.sort()
	all.reverse()
	if not FreezeLog.recent.is_empty():
		for l in FreezeLog.recent:
			print("FTL | ", l.get_slice(" | ", 3), " | ", l.get_slice(" | ", 4), " | ", l.get_slice(" | ", 5), " | ", l.get_slice(" | ", 6))
		FreezeLog.recent.clear()
	print("FT | %s | longest %.0f | next %.0f %.0f %.0f | over 100 ms: %d | usual %.0f | works %d, sites %d" % [what, all[0], all[1], all[2], all[3], all.filter(func(m): return m > 100.0).size(), all[all.size() / 2], BuildingWorks.list.size(), game.field.sites.size()])


## RC1: play the loaded town 40 real seconds at each fast speed step; the average and longest frame, and how much game
## time passed (in days), so the x10 step is kept only if the game holds up at it.
func _speed_steps() -> void:
	Play.ready()
	Play.cfg["autosave"] = false
	for i in 30:
		await game.get_tree().process_frame
	for sp in ["slow", "fast", "fastest"]:
		Growth.speed = sp
		var frames := 0
		var total := 0.0
		var worst := 0.0
		var over := 0
		var c0 := Coin.clock + float(Records.today) * float(Coin.cfg.rent.every_seconds)
		var t_end := Time.get_ticks_msec() + 40000
		while Time.get_ticks_msec() < t_end:
			var t0 := Time.get_ticks_usec()
			await game.get_tree().process_frame
			var ms := (Time.get_ticks_usec() - t0) / 1000.0
			frames += 1
			total += ms
			worst = maxf(worst, ms)
			if ms > 100.0:
				over += 1
		var c1 := Coin.clock + float(Records.today) * float(Coin.cfg.rent.every_seconds)
		print("Speed step %s (x%.0f): %d frames, average %.1f ms, longest %.0f ms, %d over 100 ms; %.2f game days in 40 s" % [sp, float(Play.cfg.arrivals.speeds[sp]), frames, total / maxf(1, frames), worst, over, (c1 - c0) / float(Coin.cfg.rent.every_seconds)])
	game.get_tree().quit()


func _play_times() -> void:
	if Engine.has_meta("st_done"):
		return
	Engine.set_meta("st_done", true)
	Play.ready()
	Play.cfg["autosave"] = false
	Growth.speed = "slow"
	await _ft_watch("settling in", 5.0)
	await _ft_watch("nothing happening")
	var tid: int = int(Towns.ids()[0])
	for d in 5:
		Coin.clock = float(Coin.cfg.rent.every_seconds) - 0.5
		await _ft_watch("end of day %d" % (d + 1))
	for k in 2:
		Play.waiting_by[tid] = int(Play.waiting_by.get(tid, 0))
		for t in Towns.ids():
			if int(Play.room_by.get(t, 0)) > 0:
				Towns.book(t).grow_t = 1e9
		await _ft_watch("families arriving %d" % (k + 1))
	var plots_todo := []
	for h in game.field._empty:
		if str(h.get("kind", "")) != "annex" and not Play.is_approved(h) and not h.has("zone"):
			plots_todo.append(h.c)
	for k in mini(3, plots_todo.size()):
		Play.waiting_by[tid] = int(Play.waiting_by.get(tid, 0)) + 1
		game.field.set_tool("approve")
		game.field._hover = plots_todo[k * 7 % plots_todo.size()]
		game.field._hover_ok = true
		game.field._paint(false)
		await _ft_watch("approving a plot %d, a family waiting" % (k + 1))
	game.field.set_tool("select")
	for k in 2:
		for h in game.field.plots.houses:
			var use := ""
			if str(h.get("kind", "")) != "annex" and int(Play.homes.get(game.field.house_id(h), 0)) > 0:
				for u in Uses.cfg.uses:
					if use == "" and str(u) != str(h.get("use", "")) and Uses.can(h, str(u)) == "":
						use = str(u)
			if use != "":
				game.field.set_tool("use")
				game.field.picked = h.m
				game.field.choose_function(use)
				break
		await _ft_watch("changing a house's function %d" % (k + 1))
		game.field.close_picker()
	var well: Vector2 = Towns.book(tid).at
	for n in 2:
		for k in range(n * 30, 150):
			var q: Vector2 = game.field.place_spot("shrine", well + Vector2.from_angle(k * 0.7) * (12.0 + k * 0.8))
			if game.field.place_service("shrine", q, false, true) == "":
				await game.get_tree().process_frame
				await game.get_tree().process_frame
				game.field.set_tool("place")
				game.field.place_service("shrine", q)
				break
		await _ft_watch("placing a shrine %d" % (n + 1))
	var done := 0
	for path in game.field.plots.paths.duplicate():
		var pts: Array = path.pts
		if done < 2 and not bool(path.closed) and pts.size() >= 2:
			done += 1
			game.field.set_tool("draw")
			game.field.drawing = [pts[-1], (pts[-1] as Vector2) + ((pts[-1] as Vector2) - (pts[-2] as Vector2)).normalized() * 20.0]
			game.field.finish_path()
			game.field.set_tool("select")
			await _ft_watch("finishing a road %d" % done, 4.0)
	if DisplayServer.get_name() != "headless":              # B6: without a window there is no picture; the rest of the check works all the same
		game.get_viewport().get_texture().get_image().save_png("user://playtimes.png")
	game.get_tree().quit()


func _speed_test() -> void:
	if Engine.has_meta("st_done"):
		return
	Engine.set_meta("st_done", true)
	for fr in 20:
		await game.get_tree().process_frame
	Play.ready()
	Play.cfg["autosave"] = false                              # never writes a save
	var rows := []
	var row := func(what: String, ms: int) -> void:
		rows.append([what, ms, _st_parts()])
		game.field.set_meta("f2_label", what)                      # (the redraw check names the action it follows)
		if OS.get_cmdline_user_args().has("--spdigest"):       # what came out, to hold one version against another
			var o: Dictionary = game.field._f2_outputs()
			o["day"] = str(var_to_str([game.field.hh, game.field.trade_by, game.field.lane_ys, game.field.use_counts]).hash())
			o["fish"] = str(var_to_str(LiveFish.towns).hash())
			o["marks"] = str(var_to_str([game.field.water_marks, game.field.reach_note, Play.homes]).hash())
			o["plots"] = str(var_to_str(_np_sig()).hash())
			for k in o:
				print("DIGEST %s | %s | %s" % [what.left(40), k, str(o[k]).md5_text()])
	var tid: int = int(Towns.ids()[0])
	# 1. an ordinary end of day: the clock just short of rent day, one normal step across it
	await game.get_tree().process_frame
	var every := float(Coin.cfg.rent.every_seconds)
	Coin.clock = every - 0.05
	var speed := float(Play.cfg.arrivals.speeds.get(Growth.speed, 1.0))
	var t0 := Time.get_ticks_msec()
	game.field._play_tick(0.1 / maxf(speed, 0.001))
	row.call("an ordinary end of day", Time.get_ticks_msec() - t0)
	if game.field.get("_f2_skipped") != null:
		print("Speed test: drawing steps skipped so far %s, drawn %s" % [str(game.field.get("_f2_skipped")), str(game.field.get("_f2_ran"))])
	await game.get_tree().process_frame
	if OS.get_cmdline_user_args().has("--daydiff"):           # F2 experiment: which house fields change from one ordinary day to the next
		var snap := {}
		for h in game.field.plots.houses:
			snap[game.field.house_id(h) + str(h.get("kind", ""))] = (h as Dictionary).duplicate(true)
		var lanes0 := str(game.field.lane_ys).md5_text()
		Coin.clock = every - 0.05
		game.field._play_tick(0.1 / maxf(speed, 0.001))
		var changed := {}
		for h in game.field.plots.houses:
			var k: String = game.field.house_id(h) + str(h.get("kind", ""))
			if not snap.has(k):
				changed["(new house)"] = int(changed.get("(new house)", 0)) + 1
				continue
			for f in h:
				if str(h[f]) != str(snap[k].get(f, null)):
					changed[f] = int(changed.get(f, 0)) + 1
		print("Day diff: %d houses; fields changed: %s; lane heights changed: %s; services %d" % [game.field.plots.houses.size(), str(changed), str(str(game.field.lane_ys).md5_text() != lanes0), game.field.services.size()])
		game.get_tree().quit()
		return
	# 2. a function change on a house with a family
	var house = null
	var use := ""
	for h in game.field.plots.houses:
		if str(h.get("kind", "")) == "annex" or int(Play.homes.get(game.field.house_id(h), 0)) <= 0:
			continue
		for u in Uses.cfg.uses:
			if str(u) != str(h.get("use", "")) and Uses.can(h, str(u)) == "":
				house = h
				use = str(u)
				break
		if house != null:
			break
	if house != null:
		game.field.set_tool("use")
		game.field.picked = house.m
		t0 = Time.get_ticks_msec()
		game.field.choose_function(use)
		row.call("changing one house's function", Time.get_ticks_msec() - t0)
		game.field.close_picker()
		await game.get_tree().process_frame
	# 3. approving a plot, with no family waiting and with one
	for waiting in [0, 1]:
		var plot = null
		for h in game.field._empty:
			if str(h.get("kind", "")) != "annex" and not Play.is_approved(h) and not h.has("zone"):
				plot = h
				break
		if plot == null:
			rows.append(["approving a plot" + (" (a family waiting)" if waiting else ""), -1, "no unapproved plot in this save"])
			continue
		Play.waiting_by[tid] = int(Play.waiting_by.get(tid, 0)) + waiting
		game.field.set_tool("approve")
		game.field._hover = plot.c
		game.field._hover_ok = true
		t0 = Time.get_ticks_msec()
		game.field._paint(false)
		row.call("approving a plot" + (" with a family waiting" if waiting else ", nobody waiting"), Time.get_ticks_msec() - t0)
		await game.get_tree().process_frame
	# 3b. the approve brush dragged over three plots with a family waiting: the town is rebuilt once, when it is let go
	var plots3 := []
	for h in game.field._empty:
		if str(h.get("kind", "")) != "annex" and not Play.is_approved(h) and not h.has("zone") and plots3.size() < 3:
			plots3.append(h)
	if plots3.size() >= 2:
		Play.waiting_by[tid] = int(Play.waiting_by.get(tid, 0)) + 3
		var r0: int = FreezeLog._redraws
		var has_drag: bool = game.field.get("_paint_dragging") != null      # (before F1 the brush had no drag of its own)
		if has_drag:
			game.field.set("_paint_dragging", true)
		t0 = Time.get_ticks_msec()
		for h in plots3:
			game.field._hover = h.c
			game.field._paint(false)
		var during: int = FreezeLog._redraws - r0
		if has_drag:
			game.field.call("paint_flush")
		rows.append(["the approve brush dragged over %d plots, families waiting: rebuilds during the drag %d, at the end %d" % [plots3.size(), during, FreezeLog._redraws - r0 - during], Time.get_ticks_msec() - t0, _st_parts()])
		await game.get_tree().process_frame
	# 3c. finishing a road of one point: no rebuild
	var r1: int = FreezeLog._redraws
	game.field.set_tool("draw")
	game.field.drawing = [Towns.book(tid).at]
	t0 = Time.get_ticks_msec()
	game.field.finish_path()
	rows.append(["finishing a road of one point: rebuilds %d" % (FreezeLog._redraws - r1), Time.get_ticks_msec() - t0, ""])
	# 4. placing a building (a shrine by a lane of the first town)
	var well: Vector2 = Towns.book(tid).at
	var spot := well
	var bd := INF
	for k in 120:                                             # the nearest spot to the well where the game would take it (its own dry run)
		var q: Vector2 = game.field.place_spot("shrine", well + Vector2.from_angle(k * 0.7) * (12.0 + k * 0.8))
		if game.field.place_service("shrine", q, false, true) == "" and q.distance_to(well) < bd:
			bd = q.distance_to(well)
			spot = q
	game.field.set_tool("place")
	t0 = Time.get_ticks_msec()
	var said: String = game.field.place_service("shrine", spot)
	row.call("placing a building (shrine: %s)" % ("placed" if said == "" else said.left(40)), Time.get_ticks_msec() - t0)
	await game.get_tree().process_frame
	# 5. finishing a road: a short lane out from a lane end
	var p0 := Vector2.ZERO
	var dirv := Vector2.ZERO
	for path in game.field.plots.paths:
		var pts: Array = path.pts
		if not bool(path.closed) and pts.size() >= 2:
			p0 = pts[-1]
			dirv = ((pts[-1] as Vector2) - (pts[-2] as Vector2)).normalized()
			break
	game.field.set_tool("draw")
	game.field.drawing = [p0, p0 + dirv * 20.0]
	t0 = Time.get_ticks_msec()
	game.field.finish_path()
	row.call("finishing a road (20 m)", Time.get_ticks_msec() - t0)
	print("Speed test (%s, %d towns, %d families; %s):" % [game.VERSION, Towns.ids().size(), Play.families(), ("Windows PC " + OS.get_environment("COMPUTERNAME")) if OS.get_name() == "Windows" else (OS.get_name() + " machine")])
	print("| action | ms | biggest parts (ms) |")
	print("|---|---|---|")
	for r in rows:
		print("| %s | %d | %s |" % [r[0], int(r[1]), r[2]])
	game.get_tree().quit()


# ---------------------------------------------------------------- speed plan F4: --nearplantest=<slot>
## On 20 roads (short lanes out from lane ends, round every town): the road is finished with the near plan
## (only its island planned again) and, from the same start, with the whole plan. Away from the road's island
## nothing may differ; on its island too, the same plan should come out. Prints the times and every difference.
func _np_sig() -> Dictionary:
	var by := {}
	for h in game.field.plots.houses:
		var c: Vector2 = h.get("c", (h.poly as Array)[0])
		var isle := PlotField.isle_at(c)
		var pts := []
		for q in h.poly:
			pts.append("%.2f,%.2f" % [(q as Vector2).x, (q as Vector2).y])
		if not by.has(isle):
			by[isle] = []
		by[isle].append("%s|%s|%s|%s" % [str(h.get("kind", "")), str(h.get("front", false)), str(h.get("use", "")), ";".join(pts)])
	var w := {}
	for q in game.field.plots.wedges:
		var isle := PlotField.isle_at(((q[0] as Vector2) + (q[1] as Vector2) + (q[2] as Vector2)) / 3.0)
		if not w.has(isle):
			w[isle] = []
		w[isle].append("%.2f,%.2f %.2f,%.2f %.2f,%.2f %.2f,%.2f" % [q[0].x, q[0].y, q[1].x, q[1].y, q[2].x, q[2].y, q[3].x, q[3].y])
	var y := {}
	for r in game.field.plots.yard_rows:
		var isle := PlotField.isle_at(Vector2((float(r[0]) + float(r[1])) * 0.5, (float(r[2]) + float(r[3])) * 0.5))
		if not y.has(isle):
			y[isle] = []
		y[isle].append("%.2f %.2f %.2f %.2f" % [r[0], r[1], r[2], r[3]])
	var out := {}
	for d in [["houses", by], ["paving", w], ["yards", y]]:
		for isle in d[1]:
			var a: Array = d[1][isle]
			a.sort()
			out["%s@%d" % [d[0], isle]] = a
	return out


func _np_diff(a: Dictionary, b: Dictionary) -> Array:
	var said := []
	var keys := a.keys()
	for k in b:
		if not keys.has(k):
			keys.append(k)
	for k in keys:
		var x: Array = a.get(k, [])
		var z: Array = b.get(k, [])
		if x != z:
			var only_a := x.filter(func(e): return not z.has(e)).size()
			var only_b := z.filter(func(e): return not x.has(e)).size()
			said.append("%s: %d vs %d (%d only in the whole plan, %d only in the near plan)" % [k, x.size(), z.size(), only_a, only_b])
			if OS.get_cmdline_user_args().has("--npdbg"):
				print("  whole only: ", x.filter(func(e): return not z.has(e)).slice(0, 4))
				print("  near only:  ", z.filter(func(e): return not x.has(e)).slice(0, 4))
				var zs := {}
				for zid in PlotDraw.zones:
					for q in PlotDraw.zones[zid].get("wedges", []):
						zs["%.2f,%.2f %.2f,%.2f %.2f,%.2f %.2f,%.2f" % [q[0].x, q[0].y, q[1].x, q[1].y, q[2].x, q[2].y, q[3].x, q[3].y]] = zid
				print("  zones %d; whole-only in zones %d, near-only in zones %d" % [PlotDraw.zones.size(), x.filter(func(e): return not z.has(e) and zs.has(e)).size(), z.filter(func(e): return not x.has(e) and zs.has(e)).size()])
	return said


func _np_test() -> void:
	if Engine.has_meta("np_done"):
		return
	Engine.set_meta("np_done", true)
	for fr in 20:
		await game.get_tree().process_frame
	Play.ready()
	Play.cfg["autosave"] = false
	var ends := []                                            # lane ends: [point, outward direction]
	for path in game.field.plots.paths:
		var pts: Array = path.pts
		if bool(path.closed) or pts.size() < 2:
			continue
		for e in [[pts[0], pts[1]], [pts[-1], pts[-2]]]:
			var d: Vector2 = ((e[0] as Vector2) - (e[1] as Vector2)).normalized()
			ends.append([e[0], d])
	var isles := {}
	for e in ends:
		isles[PlotField.isle_at(e[0])] = int(isles.get(PlotField.isle_at(e[0]), 0)) + 1
	print("F4 test: %d lane ends, by island %s; towns %d" % [ends.size(), str(isles), Towns.ids().size()])
	var tried := 0
	var passed := 0
	var near_ms := []
	var whole_ms := []
	var k := 0
	var same_houses := 0
	var still_away := 0
	var whole_moved := 0
	var turns := [0.0, 35.0, -35.0, 70.0, -70.0, 15.0, -15.0, 50.0, -50.0]
	var most := 2 if OS.get_cmdline_user_args().has("--npdbg") else 20
	while tried < most and k < ends.size() * turns.size():
		var e: Array = ends[k % ends.size()]
		var turn: float = turns[k / ends.size()]
		k += 1
		var p0: Vector2 = e[0]
		var d: Vector2 = (e[1] as Vector2).rotated(deg_to_rad(turn))
		var line := [p0, p0 + d * 12.0, p0 + d * 24.0]
		var dry := true
		for q in line:
			if game.field.height_raw(q.x, q.y) < 1.0:
				dry = false
		if not dry:
			continue
		game.field.refresh(true)
		var n0: int = game.field.plots.paths.size()
		var res := {"before": _np_sig()}
		var modes := ["whole", "near", "whole2"] if OS.get_cmdline_user_args().has("--npcontrol") else ["whole", "near"]
		for mode in modes:
			PlotField.f4_on = mode == "near"
			game.field.set_tool("draw")
			game.field.drawing = line.duplicate()
			var t0 := Time.get_ticks_msec()
			game.field.finish_path()
			var ms := Time.get_ticks_msec() - t0
			if game.field.plots.paths.size() <= n0:
				res = {}
				break
			res[mode] = _np_sig()
			res[mode + "_ms"] = ms
			game.field.plots.remove_path(game.field.plots.paths.size() - 1)
			PlotField.f4_on = false
			game.field.refresh(true)
		PlotField.f4_on = true
		game.field.set_tool("select")
		if res.is_empty():
			continue
		tried += 1
		near_ms.append(int(res.near_ms))
		whole_ms.append(int(res.whole_ms))
		var diffs := _np_diff(res.whole, res.near)
		var isle := PlotField.isle_at(p0)
		var houses_ok := diffs.filter(func(d): return str(d).begins_with("houses")).is_empty()
		var away_near := _np_diff(res.before, res.near).filter(func(d): return not str(d).contains("@%d:" % isle))
		var away_whole := _np_diff(res.before, res.whole).filter(func(d): return not str(d).contains("@%d:" % isle))
		if houses_ok:
			same_houses += 1
		if away_near.is_empty():
			still_away += 1
		if not away_whole.is_empty():
			whole_moved += 1
		print("F4 road %d: houses %s; other islands with the near plan %s; with the whole plan %s" % [tried, "the same" if houses_ok else "DIFFER", "as before" if away_near.is_empty() else "CHANGED " + str(away_near), "as before" if away_whole.is_empty() else "changed: " + "; ".join(away_whole)])
		if res.has("whole2"):
			print("F4 control (whole plan twice): " + str(_np_diff(res.whole, res.whole2)))
		if diffs.is_empty():
			passed += 1
		print("F4 road %d (island %d, from %s): whole %d ms, near %d ms; %s" % [tried, PlotField.isle_at(p0), str(p0.round()), int(res.whole_ms), int(res.near_ms), "same" if diffs.is_empty() else "DIFFERS: " + "; ".join(diffs)])
	var avg := func(a: Array) -> float: return float(a.reduce(func(s, x): return s + x, 0)) / maxf(1.0, a.size())
	print("F4 test: %d of %d roads the same; finishing a road: whole plan %.0f ms, near plan %.0f ms (average)" % [passed, tried, avg.call(whole_ms), avg.call(near_ms)])
	print("F4 test: houses the same on %d of %d roads; other islands left exactly as before by the near plan on %d, moved by the whole plan on %d" % [same_houses, tried, still_away, whole_moved])
	print("F4 test (the easy half: houses the same everywhere, other islands untouched): " + ("PASS" if same_houses == tried and still_away == tried and tried >= 20 else "FAIL"))
	print("F4 test (everything the same, paving too): " + ("PASS" if passed == tried and tried >= 20 else "FAIL"))
	game.get_tree().quit()


func _run_same(days: int, three: bool) -> void:
	if Engine.has_meta("rs_done"):
		return
	Engine.set_meta("rs_done", true)
	for fr in 10:
		await game.get_tree().process_frame
	Play.ready()
	Play.cfg["autosave"] = false
	if three and Towns.ids().size() < 3:
		_found_ceppo()
	var every := float(Coin.cfg.rent.every_seconds)
	var speed := float(Play.cfg.arrivals.speeds.get(Growth.speed, 1.0))
	var t0 := Time.get_ticks_msec()
	for d in days:
		var left := every - Coin.clock
		var steps := 12
		for k in steps:                                     # the day in twelve steps, so arrivals and works move on as in play
			game.field._play_tick(left / steps / maxf(speed, 0.001) + (0.001 if k == steps - 1 else 0.0))
		await game.get_tree().process_frame
	var coin := 0
	for tid in Towns.ids():
		coin += int(Towns.book(tid).get("purse", 0))
	print("Run same: %d days, %d towns, %d families, coin %d, %d ms" % [days, Towns.ids().size(), Play.families(), coin, Time.get_ticks_msec() - t0])
	SaveGame.save(game.field, "same_out")
	game.get_tree().quit()
