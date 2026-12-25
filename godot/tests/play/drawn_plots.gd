extends "res://tests/play/play_test.gd"
## Plots drawn as shapes, and plots changed by hand: the tests of the Plots tool and of Change plots.

static var _pe_out := PackedStringArray()
static var _pe_ok := true


## P1: the suggested (not approved) plots within `w` metres of a lane, as their front middles, sorted.
func _p1_near(lane: PackedVector2Array, w: float) -> Array:
	var out := []
	for h in game.field._empty:
		if Play.is_approved(h) or str(h.get("kind", "")) == "annex" or not h.has("m"):
			continue
		if float(Suggest._near(lane, h.m).dist) <= w:
			out.append((h.m as Vector2).snapped(Vector2(0.1, 0.1)))
	out.sort()
	return out


func _p1_test() -> void:
	if Engine.has_meta("p1_before"):                         # the second pass, after the save was loaded
		if Engine.has_meta("p1_two"):
			return
		Engine.set_meta("p1_two", true)
		for fr in 10:
			await game.get_tree().process_frame
		game.field.refresh(true)
		var lane: PackedVector2Array = Engine.get_meta("p1_lane")
		var now := _p1_near(lane, 12.0)
		var was: Array = Engine.get_meta("p1_before")
		var ok2 := now == was and Suggest.asked() and Suggest.stretches.size() == int(Engine.get_meta("p1_n"))
		var out2: PackedStringArray = Engine.get_meta("p1_out")
		out2.append("after a save and a load: %d plots along the new lane (%d before), the same spots: %s; %d asked stretches kept; the setting: %s" % [now.size(), was.size(), "yes" if now == was else "NO", Suggest.stretches.size(), Suggest.mode])
		for l in out2:
			print("P1 test: " + l)
		print("P1 test: %s" % ("PASS" if bool(Engine.get_meta("p1_ok")) and ok2 else "FAIL"))
		game.get_tree().quit()
		return
	if Engine.has_meta("p1_done"):
		return
	Engine.set_meta("p1_done", true)
	var out := PackedStringArray()
	var say := func(line: String) -> void:
		out.append(line)
		print("P1 step: " + line)
		var lf := FileAccess.open("/tmp/arr/p1-steps.txt", FileAccess.READ_WRITE if FileAccess.file_exists("/tmp/arr/p1-steps.txt") else FileAccess.WRITE)
		lf.seek_end()
		lf.store_line(line)
		lf.close()
	var ok := true
	var gu: GameUI = game.field.game_ui
	game.field.set_tool("select")
	game.field.close_picker()
	var tid: int = int(Towns.ids()[0])
	game.field.show_town(tid)
	# 0. the scripted town was made with plots along every road; now the game's own setting
	var every_n := game.field._empty.filter(func(h): return not Play.is_approved(h)).size()
	Suggest.mode = "asked"
	Suggest.reset()
	game.field.refresh(true)
	var asked_n := game.field._empty.filter(func(h): return not Play.is_approved(h)).size()
	say.call("the scripted town: %d suggested plots along every road; with 'when asked' and nothing asked: %d" % [every_n, asked_n])
	ok = ok and every_n > 0 and asked_n == 0
	# 1. a lane end of this town that points out into open, dry ground within reach of water: the new road goes on from it
	var well: Vector2 = Towns.book(tid).at
	var reach := WaterLine.reach()
	var p0 := Vector2.ZERO
	var p1 := Vector2.ZERO
	var best_e := INF
	for path in game.field.plots.paths:
		var pts: Array = path.pts
		if bool(path.closed) or pts.size() < 2:
			continue
		for end in [[pts[0], pts[1]], [pts[-1], pts[-2]]]:
			var e: Vector2 = end[0]
			if Towns.town_of(e, game.field.services) < 0 or int(game.field.services[Towns.town_of(e, game.field.services)].get("town", 0)) != tid:
				continue
			var d: Vector2 = (e - (end[1] as Vector2)).normalized()
			var eff := float(game.field.water_efforts([{"at": e, "y": game.field.lane_y_at(e), "town": tid}])[0])
			if eff > reach * 0.85:
				continue
			var crowd := 0.0
			var dry := true
			for st in range(1, 6):
				var q: Vector2 = e + d * (10.0 * st)
				if game.field.height_raw(q.x, q.y) < 1.0:
					dry = false
				for h in game.field.plots.houses:
					if (h.c as Vector2).distance_to(q) < 11.0:
						crowd += 1.0
				for sv in game.field.services:
					if (sv.at as Vector2).distance_to(q) < 11.0:
						crowd += 1.0
			var score := crowd * 30.0 + eff
			if dry and score < best_e:
				best_e = score
				p0 = e
				p1 = e + d * 50.0
	if p0 == p1:
		say.call("NO lane end pointing out into open ground near water")
		print("P1 test: FAIL")
		game.get_tree().quit()
		return
	var mid := (p0 + p1) * 0.5
	await _wl_tool("draw")
	await _in_look(mid, 120.0)
	var paths0: int = game.field.plots.paths.size()
	await _in_click(_in_at(p0))
	await _in_click(_in_at(p1))
	var t0 := Time.get_ticks_msec()
	await _in_key(KEY_ENTER)
	var road_ms := Time.get_ticks_msec() - t0
	for fr in 6:
		await game.get_tree().process_frame
	var lane: PackedVector2Array = PackedVector2Array(game.field.plots.paths[-1].pts) if game.field.plots.paths.size() > paths0 else PackedVector2Array([p0, p1])
	var drawn: bool = game.field.plots.paths.size() > paths0
	var along := _p1_near(lane, 12.0)
	say.call("Roads clicked, two clicks on open ground and Enter: a lane of %.0f m drawn %s, in %d ms; plots suggested along it: %d" % [p0.distance_to(p1), "yes" if drawn else "NO", road_ms, along.size()])
	ok = ok and drawn and along.is_empty()
	await _in_key(KEY_ESCAPE)
	# 2. Change plots, Suggest plots, a drag along the left side from 15 m to 65 m
	await _wl_tool("edit")
	var pressed := await _in_press("Suggest_plots")
	var dir := (p1 - p0).normalized()
	var left := Vector2(-dir.y, dir.x)
	var a := p0 + dir * 8.0 + left * 3.0
	var b := p0 + dir * 42.0 + left * 3.0
	await _in_look(mid, 120.0)
	await _in_drag(_in_at(a), _in_at(b))
	for fr in 6:
		await game.get_tree().process_frame
	var got := _p1_near(lane, 12.0)
	var side_ok := true
	var range_ok := true
	var want_side := Suggest.side_of(lane, a)
	var wrong := []
	var asked_st: Dictionary = Suggest.stretches[-1] if not Suggest.stretches.is_empty() else {"pts": lane, "side": want_side}
	for q in got:                                            # the side, by the lane line the planner lays the plots along
		var sd := Suggest.side_of(asked_st.pts, q)
		if sd != float(asked_st.side):
			wrong.append(str(q) + " " + str(((q as Vector2) - p0).dot(dir)) + " m along")
		side_ok = side_ok and sd == float(asked_st.side)
		var t := ((q as Vector2) - p0).dot(dir)
		range_ok = range_ok and t > 8.0 - 9.0 and t < 42.0 + 9.0
	say.call("Change plots, then Suggest plots pressed (%s), the tool is '%s'; a drag along one side from 8 m to 42 m: %d plots suggested, all on that side: %s, all in that stretch: %s; asking took %d ms; the game said '%s'" % ["yes" if pressed else "NO", game.field.tool, got.size(), "yes" if side_ok else "NO", "yes" if range_ok else "NO", game.field.ask_ms, game.field.note])
	if not wrong.is_empty():
		say.call("on the other side: " + ", ".join(wrong))
	ok = ok and pressed and got.size() > 0 and side_ok and range_ok
	# 3. approve one by clicks: back to Change plots, click it, Approve
	await _in_press("Suggest_back")
	var pick = null
	for h in game.field._empty:
		if not Play.is_approved(h) and (h.m as Vector2).snapped(Vector2(0.1, 0.1)) == got[0]:
			pick = h
	var approved := false
	if pick != null:
		await _in_click(_in_at(pick.c))
		approved = await _in_press("Edit_approve")
		for fr in 6:
			await game.get_tree().process_frame
		approved = approved and Play.is_approved(pick)
	var after_ok := _p1_near(lane, 12.0)
	var town_n := game.field._empty.filter(func(h): return not Play.is_approved(h) and str(h.get("kind", "")) != "annex").size()
	say.call("one plot clicked and Approve pressed: approved %s; %d suggested plots left along the lane, %d in the whole town" % ["yes" if approved else "NO", after_ok.size(), town_n])
	ok = ok and approved and after_ok.size() == got.size() - 1
	# 4. a second road nearby: the plots along the first stay as they are, nothing new appears
	var q0: Vector2 = p1 + left * 40.0
	var q1: Vector2 = q0 + dir * 40.0
	await _in_key(KEY_ESCAPE)
	await _wl_tool("draw")
	await _in_click(_in_at(q0))
	await _in_click(_in_at(q1))
	var t1 := Time.get_ticks_msec()
	await _in_key(KEY_ENTER)
	var road2_ms := Time.get_ticks_msec() - t1
	for fr in 6:
		await game.get_tree().process_frame
	await _in_key(KEY_ESCAPE)
	var lane2 := PackedVector2Array([q0, q1])
	var still := _p1_near(lane, 12.0)
	var new2 := _p1_near(lane2, 12.0)
	var all_n := game.field._empty.filter(func(h): return not Play.is_approved(h) and str(h.get("kind", "")) != "annex").size()
	say.call("a second road 40 m away drawn by clicks in %d ms: plots along the first %d (the same spots: %s), along the second %d, suggested in the whole town %d" % [road2_ms, still.size(), "yes" if still == after_ok else "NO", new2.size(), all_n])
	ok = ok and still == after_ok and new2.is_empty() and all_n == town_n
	# planning time, the same town, both settings (the time finishing a road takes is mostly this)
	var tm := {}
	for m in ["every", "asked"]:
		Suggest.mode = m
		var tt := Time.get_ticks_msec()
		game.field.replan_plots()
		tm[m] = Time.get_ticks_msec() - tt
	Suggest.mode = "asked"
	game.field.replan_plots()
	say.call("planning the plots in this town: %d ms along every road, %d ms when asked" % [int(tm.every), int(tm.asked)])
	game.field.set_tool("edit")
	game.cam.set_view({"target": Vector3(mid.x, game.field.height(mid.x, mid.y), mid.y), "yaw": 200.0, "pitch": -55.0, "dist": 85.0, "fov": 50.0})
	for fr in 12:
		await game.get_tree().process_frame
	game.get_viewport().get_texture().get_image().save_png("/tmp/arr/p1-asked-one-side.png")
	# 5. save and load
	Engine.set_meta("p1_before", after_ok)
	Engine.set_meta("p1_lane", lane)
	Engine.set_meta("p1_out", out)
	Engine.set_meta("p1_ok", ok)
	Engine.set_meta("p1_n", Suggest.stretches.size())
	if not SaveGame.save(game.field, "p1test"):
		print("P1 test: FAIL: " + SaveGame.last_note)
		game.get_tree().quit()
		return
	game.field.load_game("p1test")


func _pe_shot(tag: String) -> void:
	for wa in OS.get_cmdline_user_args():
		if wa.begins_with("--ploteditshots="):
			for i in 6:
				await game.get_tree().process_frame
			game.get_viewport().get_texture().get_image().save_png(wa.trim_prefix("--ploteditshots=") + tag + ".png")


## Press the left button on one spot of the ground and drag to another; `let_go` false keeps the button down.
func _pe_drag(from_q: Vector2, to_q: Vector2, let_go := true) -> void:
	var a := _in_at(from_q)
	var b := _in_at(to_q)
	await _in_move(a)
	var dn := InputEventMouseButton.new()
	dn.button_index = MOUSE_BUTTON_LEFT
	dn.pressed = true
	dn.position = a
	dn.global_position = a
	Input.parse_input_event(dn)
	await game.get_tree().process_frame
	await game.get_tree().process_frame
	for k in 8:
		var mv := InputEventMouseMotion.new()
		mv.position = a.lerp(b, float(k + 1) / 8.0)
		mv.global_position = mv.position
		mv.button_mask = MOUSE_BUTTON_MASK_LEFT
		Input.parse_input_event(mv)
		await game.get_tree().process_frame
		await game.get_tree().process_frame
	if let_go:
		await _pe_up(b)


func _pe_up(at: Vector2) -> void:
	var up := InputEventMouseButton.new()
	up.button_index = MOUSE_BUTTON_LEFT
	up.pressed = false
	up.position = at
	up.global_position = at
	Input.parse_input_event(up)
	for fr in 6:
		await game.get_tree().process_frame


## The hand-made shapes, the bare ground and the stored hand-made plots, as one line to compare.
func _pe_sum() -> String:
	var t := PackedStringArray()
	for store in [PlotEdit.hand, PlotEdit.bare, Play.fixed]:
		var ids: Array = store.keys()
		ids.sort()
		for id in ids:
			if str(id).begins_with("hand:") or str(id).begins_with("bare:"):
				var pts := PackedStringArray()
				for q in store[id].poly:
					pts.append("%.1f,%.1f" % [(q as Vector2).x, (q as Vector2).y])
				t.append("%s%s[%s]" % ["stored " if store == Play.fixed else "", str(id), " ".join(pts)])
	return " | ".join(t)


func _pe_plot(id: String):
	for h in game.field._usable:
		if str(h.get("kind", "")) != "annex" and game.field.house_id(h) == id:
			return h
	return null


func _pe_btn(nm: String) -> Button:
	return game.field.game_ui.find_child(nm, true, false) as Button


## Plan G1 (v1.204): the Change plots tool in a real town, by input events. --ploteditshots=<prefix>.
func _pe_say(out: PackedStringArray, line: String) -> void:
	out.append(line)
	print("Plot edit step: " + line)


## Plan G2 (v1.205): Fewer plots and More plots on a run of suggested neighbours, by clicks. Leaves the
## town as it found it (every change undone by the Undo button).
func _pe_recut(out: PackedStringArray) -> bool:
	var W0 := float(PlotEdit.cfg.width_min)
	var W1 := float(PlotEdit.cfg.width_max)
	var cand: Array = game.field._empty.filter(func(h): return game.field.edit_can_pick(h) and (h.poly as Array).size() == 4 and game.field.edit_plot_at(h.c) == h)
	var best := []
	var best_score := -1
	for h0 in cand:
		var run := [h0]
		var grew := true
		while grew and run.size() < 4:
			grew = false
			for h1 in cand:
				if not (h1 in run) and PlotEdit.side_by_side(run[-1].poly, h1.poly):
					run.append(h1)
					grew = true
					break
		if run.size() < 2:
			continue
		var t := 0.0
		for h in run:
			t += float(h.w)
		var n0 := run.size()
		var score := n0 * 10 + (5 if t / float(n0 - 1) <= W1 else 0) + (3 if t / float(n0 + 1) >= W0 else 0)
		PlotEdit.picked = run.map(func(h): return game.field.house_id(h))
		if game.field.edit_recut_why(-1) != "" or game.field.edit_recut_why(1) != "":
			score -= 8
		PlotEdit.picked = []
		if score > best_score:
			best_score = score
			best = run
	if best.size() < 2:
		_pe_say(out, "G2: NO run of side-by-side suggested plots found")
		return false
	var ok := true
	var mid := Vector2.ZERO
	var corners := [best[0].poly[0], best[-1].poly[1], best[-1].poly[2], best[0].poly[3]]
	for h in best:
		mid += (h.c as Vector2) / float(best.size())
	await _in_look(mid, 46.0)
	for h in best:
		await _in_click(_in_at(h.c))
	for fr in 4:
		await game.get_tree().process_frame
	var widths := func() -> String:
		var t := PackedStringArray()
		for id in PlotEdit.picked:
			var h = _pe_plot(id)
			t.append("%.2f" % ((h.poly[0] as Vector2).distance_to(h.poly[1]) if h != null else -1.0))
		return " ".join(t)
	var even := func() -> bool:
		var lo := INF
		var hi := -INF
		for id in PlotEdit.picked:
			var h = _pe_plot(id)
			if h == null or PlotEdit.limits_why(h.poly) != "":
				return false
			lo = minf(lo, (h.poly[0] as Vector2).distance_to(h.poly[1]))
			hi = maxf(hi, (h.poly[0] as Vector2).distance_to(h.poly[1]))
		return hi - lo < 0.05 and lo >= W0 - 0.01 and hi <= W1 + 0.01
	var outline := func() -> bool:
		var first = _pe_plot(PlotEdit.picked[0])
		var last = _pe_plot(PlotEdit.picked[-1])
		if first == null or last == null:
			return false
		return (first.poly[0] as Vector2).distance_to(corners[0]) < 0.01 and (last.poly[1] as Vector2).distance_to(corners[1]) < 0.01 and (last.poly[2] as Vector2).distance_to(corners[2]) < 0.01 and (first.poly[3] as Vector2).distance_to(corners[3]) < 0.01
	var start := PlotEdit.picked.size()
	var fb := _pe_btn("Edit_fewer")
	var mb := _pe_btn("Edit_more")
	_pe_say(out, "G2: a run of %d suggested neighbours clicked (widths %s m): Fewer plots is %s ('%s'), More plots is %s ('%s')" % [start, widths.call(), "live" if fb != null and not fb.disabled else "greyed", fb.tooltip_text if fb else "?", "live" if mb != null and not mb.disabled else "greyed", mb.tooltip_text if mb else "?"])
	ok = ok and start == best.size() and fb != null and mb != null
	await _pe_shot("g2-1-run-of-%d-picked" % start)
	# down by one, up by two
	var want := [start - 1, start, start + 1]
	var names := ["Edit_fewer", "Edit_more", "Edit_more"]
	for i in 3:
		var b := _pe_btn(names[i])
		if b == null or b.disabled:
			_pe_say(out, "G2: %s is greyed with %d picked ('%s'): this run cannot show that step" % [names[i], PlotEdit.picked.size(), b.tooltip_text if b else "?"])
			ok = false
			break
		var t0 := Time.get_ticks_msec()
		await _in_press(names[i])
		for fr in 5:
			await game.get_tree().process_frame
		var good: bool = PlotEdit.picked.size() == int(want[i]) and even.call() and outline.call()
		_pe_say(out, "G2: %s clicked: %d plots, still picked, widths %s m, even and inside %.1f to %.1f m %s, outer corners in place %s (re-plan %d ms; the bar says '%s')" % ["Fewer plots" if i == 0 else "More plots", PlotEdit.picked.size(), widths.call(), W0, W1, "yes" if even.call() else "NO", "yes" if outline.call() else "NO", game.field.replan_ms, game.field.note])
		ok = ok and good
		if i != 1:
			await _pe_shot("g2-%d-now-%d" % [i + 2 if i == 0 else 3, PlotEdit.picked.size()])
	# to both limits
	var guard := 0
	while _pe_btn("Edit_more") != null and not _pe_btn("Edit_more").disabled and guard < 12:
		await _in_press("Edit_more")
		for fr in 5:
			await game.get_tree().process_frame
		guard += 1
	var most := PlotEdit.picked.size()
	var more_tip := _pe_btn("Edit_more").tooltip_text if _pe_btn("Edit_more") != null else "?"
	await _in_press("Edit_more")                              # a click on the greyed button does nothing
	for fr in 4:
		await game.get_tree().process_frame
	var most_after := PlotEdit.picked.size()
	var most_even: bool = even.call() and outline.call()
	guard = 0
	while _pe_btn("Edit_fewer") != null and not _pe_btn("Edit_fewer").disabled and guard < 12:
		await _in_press("Edit_fewer")
		for fr in 5:
			await game.get_tree().process_frame
		guard += 1
	var least := PlotEdit.picked.size()
	var fewer_tip := _pe_btn("Edit_fewer").tooltip_text if _pe_btn("Edit_fewer") != null else "?"
	await _in_press("Edit_fewer")
	for fr in 4:
		await game.get_tree().process_frame
	_pe_say(out, "G2: More plots pressed until greyed: %d plots ('%s'), a click on it greyed changes nothing %s; Fewer plots pressed until greyed: %d plots of %s m ('%s'), a click on it greyed changes nothing %s" % [most, more_tip, "yes" if most_after == most else "NO", least, widths.call(), fewer_tip, "yes" if PlotEdit.picked.size() == least else "NO"])
	ok = ok and most_after == most and most_even and PlotEdit.picked.size() == least and even.call() and outline.call() and more_tip.contains("the least is") and (fewer_tip.contains("the most is") or least == 1)
	# undo it all by the button
	var undone := 0
	while _pe_btn("Edit_undo") != null and not _pe_btn("Edit_undo").disabled and undone < 40:
		await _in_press("Edit_undo")
		for fr in 4:
			await game.get_tree().process_frame
		undone += 1
	var back := 0
	for h in best:
		var now = game.field.edit_plot_at(h.c)
		if now != null and str(now.poly) == str(h.poly):
			back += 1
	_pe_say(out, "G2: Undo pressed %d times: the %d plots first suggested are back %s" % [undone, best.size(), "yes" if back == best.size() and PlotEdit.hand.is_empty() else "NO (%d)" % back])
	return ok and back == best.size() and PlotEdit.hand.is_empty() and game.field.tool == "edit"


func _plotedit_test() -> void:
	if game._pe_before != "":                                      # the second pass, after the save was loaded
		if Engine.has_meta("pe_two"):
			return
		Engine.set_meta("pe_two", true)
		for fr in 10:
			await game.get_tree().process_frame
		var now := "saved: " + _pe_sum()
		_pe_out.append("after a save and a load: %s" % ("the same shapes" if now == game._pe_before else "DIFFERENT: " + now))
		_pe_ok = _pe_ok and now == game._pe_before
		for l in _pe_out:
			print("Plot edit test: " + l)
		print("Plot edit test: %s" % ("PASS" if _pe_ok else "FAIL"))
		game.get_tree().quit()
		return
	if Engine.has_meta("pe_done"):
		return
	Engine.set_meta("pe_done", true)
	var out := PackedStringArray()
	var ok := true
	var gu: GameUI = game.field.game_ui
	game.field.set_tool("select")
	game.field.close_picker()
	game.field.show_town(0)
	gu.update()
	for fr in 8:
		await game.get_tree().process_frame
	var tid: int = Towns.active
	# the scripted game approves nearly every plot it is offered, so the test draws one more lane on open
	# ground (by the rules, not the mouse) for a run of fresh suggestions, and a short lane into it at a slant
	var well: Vector2 = Towns.book(tid).at
	var count_run := func() -> int:
		var best := 0
		var runs0: Array = game.field._empty.filter(func(h): return game.field.edit_can_pick(h) and (h.poly as Array).size() == 4)
		for h0 in runs0:
			var k := 1
			var cur: Dictionary = h0
			var grew0 := true
			while grew0:
				grew0 = false
				for h1 in runs0:
					if (cur.poly[1] as Vector2).distance_to(h1.poly[0]) < 0.5 and (cur.poly[2] as Vector2).distance_to(h1.poly[3]) < 0.5:
						cur = h1
						k += 1
						grew0 = true
						break
			best = maxi(best, k)
		return best
	var lane_made := ""
	var cands := []                                           # the flattest dry stretches of 40 m round the town, flattest first
	for r in [35.0, 45.0, 55.0, 65.0, 75.0, 85.0, 95.0, 110.0]:
		for k in 24:
			var d := Vector2.from_angle(TAU * k / 24.0)
			for along in [d.orthogonal(), d]:
				var a0: Vector2 = well + d * r - along * 20.0
				var b0: Vector2 = well + d * r + along * 20.0
				var lo := INF
				var hi := -INF
				for f in 11:
					var q := a0.lerp(b0, f / 10.0)
					for off in [-9.0, 0.0, 9.0]:
						var hq: float = game.field.height_raw(q.x + along.orthogonal().x * off, q.y + along.orthogonal().y * off)
						lo = minf(lo, hq)
						hi = maxf(hi, hq)
				if lo > 1.5 and game.field.plots.lane_dist(a0) > 12.0 and game.field.plots.lane_dist(b0) > 12.0 and game.field.plots.lane_dist((a0 + b0) * 0.5) > 12.0:
					cands.append({"a": a0, "b": b0, "rise": hi - lo})
	cands.sort_custom(func(x, y): return float(x.rise) < float(y.rise))
	for c in cands.slice(0, 6):
		if lane_made != "":
			break
		var a0: Vector2 = c.a
		var b0: Vector2 = c.b
		var n_paths: int = game.field.plots.paths.size()
		game.field.plots.add_path([a0, b0], false)
		game.field.refresh()
		print("Plot edit setup: a lane tried at %s (the ground rises %.1f m round it): longest run of suggested neighbours %d, suggested %d" % [str(a0.round()), float(c.rise), count_run.call(), game.field._empty.filter(func(h): return game.field.edit_can_pick(h)).size()])
		if count_run.call() >= 3:
			lane_made = "a 40 m lane from %s to %s (the ground rises %.1f m round it)" % [str(a0.round()), str(b0.round()), float(c.rise)]
			var hit: Vector2 = a0.lerp(b0, 0.25)
			var from: Vector2 = hit + (b0 - a0).normalized().rotated(deg_to_rad(-140.0)) * 16.0
			if game.field.height_raw(from.x, from.y) > 1.5:
				game.field.plots.add_path([from, hit], false)
				game.field.refresh()
				if count_run.call() < 3:
					game.field.plots.remove_path(game.field.plots.paths.size() - 1)
					game.field.refresh()
				else:
					lane_made += ", and a 16 m lane into it at a slant"
		elif game.field.plots.paths.size() > n_paths:
			game.field.plots.remove_path(game.field.plots.paths.size() - 1)
			game.field.refresh()
	Trades.stock["stone"] = int(Trades.stock.get("stone", 0)) + 40   # (so that families can build on the plots approved below)
	Trades.stock["wood"] = int(Trades.stock.get("wood", 0)) + 80
	_pe_say(out, "set up by the test, by the rules: %s; the town is given 40 stone and 80 wood for the homes to come" % (lane_made if lane_made != "" else "NO lane could be drawn"))
	ok = ok and lane_made != ""
	for fr in 8:
		await game.get_tree().process_frame
	# the tool, from the tool bar
	var opened: bool = await _in_press("Tool_edit")
	for fr in 4:
		await game.get_tree().process_frame
	_pe_say(out, "'Change plots' on the tool bar: pressed %s, the tool is %s" % ["yes" if opened else "NO", game.field.tool])
	ok = ok and opened and game.field.tool == "edit"
	var sug: Array = game.field._empty.filter(func(h): return game.field.edit_can_pick(h))
	var kinds := {}
	for h in sug:
		kinds[str(h.kind)] = int(kinds.get(str(h.kind), 0)) + 1
	_pe_say(out, "suggested plots that can be picked: %d (%s); approved or built plots: %d" % [sug.size(), str(kinds), game.field._usable.filter(func(h): return h.kind != "annex" and Play.is_approved(h)).size()])
	# 1. pick one: a wedge if the town has one, else the least square of the suggested plots
	var one = null
	for h in sug:
		if one == null and str(h.kind) == "wedge":
			one = h
	if one == null:
		var worst := 0.0
		for h in sug:
			var lean := 0.0
			var q: Array = h.poly
			for k in q.size():
				lean = maxf(lean, absf(absf(rad_to_deg(((q[(k + 1) % q.size()] as Vector2) - q[k]).angle_to((q[(k + q.size() - 1) % q.size()] as Vector2) - q[k]))) - 90.0))
			if lean > worst:
				worst = lean
				one = h
	var one_kind := str(one.kind)
	await _in_look(one.c, 42.0)
	# a click on a built or approved plot picks nothing
	var builtp = null
	for h in game.field.plots.houses:
		if builtp == null and str(h.kind) != "annex":
			builtp = h
	if builtp != null:
		await _in_look(builtp.c, 42.0)
		await _in_click(_in_at(builtp.c))
		_pe_say(out, "a click on a built house's plot: %d picked (must be 0)" % PlotEdit.picked.size())
		ok = ok and PlotEdit.picked.is_empty()
		await _in_look(one.c, 42.0)
	await _in_click(_in_at(one.c))
	for fr in 4:
		await game.get_tree().process_frame
	var lab: Label = gu.find_child("Edit_count", true, false) as Label
	_pe_say(out, "a click on a suggested %s plot (%d corners, front %.1f m): %d picked, the bar says '%s', buttons: Delete %s, Undo %s, Approve %s, Merge %s" % [one_kind, (one.poly as Array).size(), float(one.w), PlotEdit.picked.size(), lab.text if lab else "?", "yes" if _pe_btn("Edit_delete") else "NO", "yes" if _pe_btn("Edit_undo") else "NO", "yes" if _pe_btn("Edit_approve") else "NO", "shown (WRONG)" if _pe_btn("Edit_merge") else "not shown"])
	ok = ok and PlotEdit.picked.size() == 1 and lab != null and lab.text == "1 plot picked" and _pe_btn("Edit_delete") != null and _pe_btn("Edit_merge") == null
	await _pe_shot("1-pick-one")
	# 2. drag a corner to a legal shape
	var corner := -1
	var target := Vector2.ZERO
	var first_poly: Array = (one.poly as Array).duplicate()
	for i in range(first_poly.size() - 1, -1, -1):
		for mv in [(one.back as Vector2) * 2.0, (one.back as Vector2) * 1.2, (one.back as Vector2) * -1.0, (one.dir as Vector2) * 1.0, (one.dir as Vector2) * -1.0, (one.back as Vector2) * 0.6]:
			if corner < 0 and game.field.edit_why(one, PlotEdit.moved(one, i, (first_poly[i] as Vector2) + mv)) == "":
				corner = i
				target = (first_poly[i] as Vector2) + mv
	if corner < 0:
		_pe_say(out, "NO legal drag found for this plot")
		ok = false
	else:
		await _pe_drag(first_poly[corner], target)
		var hp = _pe_plot(PlotEdit.picked[0]) if PlotEdit.picked.size() == 1 else null
		var moved_to: Vector2 = hp.poly[corner] if hp != null else Vector2.INF
		_pe_say(out, "corner %d dragged %.1f m: the plot is now hand-made %s, its corner is %.2f m from where the mouse let go, still picked %s, limits kept %s; the plots were planned again in %d ms with no town redraw" % [corner, (first_poly[corner] as Vector2).distance_to(target), "yes" if hp != null and bool(hp.get("hand", false)) else "NO", moved_to.distance_to(target), "yes" if hp != null else "NO", "yes" if hp != null and PlotEdit.limits_why(hp.poly) == "" else "NO", game.field.replan_ms])
		ok = ok and hp != null and bool(hp.get("hand", false)) and moved_to.distance_to(target) < 0.8 and PlotEdit.limits_why(hp.poly) == ""
		await _pe_shot("2-corner-dragged")
		# past the limit: red, and it stops at the last legal shape
		var far: Vector2 = (hp.poly[corner] as Vector2) + (hp.dir as Vector2) * 14.0 + (hp.back as Vector2) * 3.0
		await _pe_drag(hp.poly[corner], far, false)
		var red := str(game.field.edit_ghost_why)
		await _pe_shot("3-dragged-past-the-limit")
		await _pe_up(_in_at(far))
		var hq = _pe_plot(PlotEdit.picked[0]) if PlotEdit.picked.size() == 1 else null
		_pe_say(out, "dragged 14 m past: shown red with '%s'; let go, the plot stopped at a legal shape %s (its corner %.1f m short of the mouse)" % [red, "yes" if hq != null and PlotEdit.limits_why(hq.poly) == "" and game.field.edit_why(hq, hq.poly) == "" else "NO", (hq.poly[corner] as Vector2).distance_to(far) if hq != null else -1.0])
		ok = ok and red != "" and hq != null and PlotEdit.limits_why(hq.poly) == ""
	# 3. undo, by its button, back to the planner's suggestion
	var undone := 0
	while _pe_btn("Edit_undo") != null and not _pe_btn("Edit_undo").disabled and undone < 6:
		await _in_press("Edit_undo")
		for fr in 4:
			await game.get_tree().process_frame
		undone += 1
	var back_at = game.field.edit_plot_at(one.c)
	_pe_say(out, "Undo pressed %d times: hand-made plots left %d; the first suggestion is back %s" % [undone, PlotEdit.hand.size(), "yes" if back_at != null and str(back_at.poly) == str(first_poly) else "NO"])
	ok = ok and undone >= 1 and PlotEdit.hand.is_empty() and back_at != null and str(back_at.poly) == str(first_poly)
	# 3b. plan G2: a run of four neighbours cut again into three, then four, then five, by the bar's buttons
	ok = (await _pe_recut(out)) and ok
	# 4. pick four neighbours
	var runs: Array = game.field._empty.filter(func(h): return game.field.edit_can_pick(h) and (h.poly as Array).size() == 4)
	var chain := []
	for h0 in runs:
		if chain.size() >= 4:
			break
		var tryc := [h0]
		var grew := true
		while grew and tryc.size() < 4:
			grew = false
			for h1 in runs:
				if not (h1 in tryc) and ((tryc[-1].poly[1] as Vector2).distance_to(h1.poly[0]) < 0.5 and (tryc[-1].poly[2] as Vector2).distance_to(h1.poly[3]) < 0.5):
					tryc.append(h1)
					grew = true
					break
		if tryc.size() > chain.size():
			chain = tryc
	if chain.size() < 2:
		_pe_say(out, "NO run of neighbours found")
		ok = false
	else:
		var four: Array = chain.duplicate()                    # the run of neighbours, and the nearest other suggestions up to four
		var rest: Array = game.field._empty.filter(func(h): return game.field.edit_can_pick(h) and not (h in chain) and game.field.edit_plot_at(h.c) == h)
		rest.sort_custom(func(x, y): return (x.c as Vector2).distance_to(chain[0].c) < (y.c as Vector2).distance_to(chain[0].c))
		while four.size() < 4 and not rest.is_empty():
			four.append(rest.pop_front())
		var mid := Vector2.ZERO
		for h in four:
			mid += (h.c as Vector2) / float(four.size())
		var spread := 0.0
		for h in four:
			spread = maxf(spread, (h.c as Vector2).distance_to(mid))
		await _in_look(mid, maxf(48.0, spread * 3.2))
		for h in four:
			await _in_click(_in_at(h.c))
		for fr in 4:
			await game.get_tree().process_frame
		lab = gu.find_child("Edit_count", true, false) as Label
		var mbtn := _pe_btn("Edit_merge")
		var wsum := 0.0
		for h in four:
			wsum += float(h.w)
		_pe_say(out, "%d suggested plots clicked (%d of them neighbours in a run): the bar says '%s'; Merge into 1 is %s ('%s'; together %.1f m wide); Fewer plots and More plots are greyed %s" % [four.size(), chain.size(), lab.text if lab else "?", "greyed" if mbtn != null and mbtn.disabled else "live", mbtn.tooltip_text if mbtn else "?", wsum, "yes" if _pe_btn("Edit_fewer") != null and _pe_btn("Edit_fewer").disabled and _pe_btn("Edit_more").disabled else "NO"])
		ok = ok and PlotEdit.picked.size() == four.size() and four.size() == 4 and mbtn != null and mbtn.disabled and (mbtn.tooltip_text.contains("too wide") or mbtn.tooltip_text.contains("side by side"))
		await _pe_shot("4-pick-four")
		# a click on a picked plot drops it; Esc clears
		await _in_click(_in_at(four[-1].c))
		var after_drop := PlotEdit.picked.size()
		await _in_key(KEY_ESCAPE)
		_pe_say(out, "a click on a picked plot drops it (%d left); Esc clears the pick (%d left) and the tool stays %s" % [after_drop, PlotEdit.picked.size(), game.field.tool])
		ok = ok and after_drop == four.size() - 1 and PlotEdit.picked.is_empty() and game.field.tool == "edit"
		# 5. merge two: each narrowed first so the pair keeps the width limit
		var m1: Dictionary = chain[0]
		var m2: Dictionary = chain[1]
		var half := float(PlotEdit.cfg.width_max) * 0.5 - 0.3
		var narrowed := ""
		if float(m1.w) + float(m2.w) > float(PlotEdit.cfg.width_max):
			var c1 := maxf(0.0, float(m1.w) - half)
			var c2 := maxf(0.0, float(m2.w) - half)
			var w1: String = game.field.edit_reshape(m1, [m1.poly[0] + m1.dir * c1, m1.poly[1], m1.poly[2], m1.poly[3] + m1.dir * c1])
			var k1: String = PlotEdit.picked[0] if PlotEdit.picked.size() == 1 else ""
			m2 = game.field.edit_plot_at(m2.c)
			var w2: String = game.field.edit_reshape(m2, [m2.poly[0], m2.poly[1] - m2.dir * c2, m2.poly[2] - m2.dir * c2, m2.poly[3]]) if m2 != null else "gone"
			var k2: String = PlotEdit.picked[0] if PlotEdit.picked.size() == 1 else ""
			narrowed = " (the planner's two were %.1f m together, over the %.1f m limit, so the test first narrowed each to %.1f m by calling the reshape rule: %s / %s)" % [float(chain[0].w) + float(chain[1].w), float(PlotEdit.cfg.width_max), half, "ok" if w1 == "" else w1, "ok" if w2 == "" else w2]
			m1 = _pe_plot(k1)
			m2 = _pe_plot(k2)
			PlotEdit.clear_pick()
			game.field._draw_edit()
			gu.update()
		if m1 == null or m2 == null:
			_pe_say(out, "the two plots to merge could not be prepared%s" % narrowed)
			ok = false
		else:
			await _in_click(_in_at(m1.c))
			await _in_click(_in_at(m2.c))
			for fr in 4:
				await game.get_tree().process_frame
			await _pe_shot("5-two-picked-to-merge")
			var live: bool = _pe_btn("Edit_merge") != null and not _pe_btn("Edit_merge").disabled
			var pm: bool = await _in_press("Edit_merge")
			for fr in 6:
				await game.get_tree().process_frame
			var merged = _pe_plot(PlotEdit.picked[0]) if PlotEdit.picked.size() == 1 else null
			_pe_say(out, "two neighbours clicked%s: Merge into 1 is live %s, pressed %s: one plot %.1f m wide, hand-made %s, still picked %s" % [narrowed, "yes" if live else "NO", "yes" if pm else "NO", float(merged.w) if merged != null else -1.0, "yes" if merged != null and bool(merged.get("hand", false)) else "NO", "yes" if merged != null else "NO"])
			ok = ok and live and pm and merged != null and float(merged.w) <= float(PlotEdit.cfg.width_max) + 0.01
			await _pe_shot("6-merged")
			var merged_id: String = PlotEdit.picked[0] if merged != null else ""
			# 6. delete another plot
			await _in_key(KEY_ESCAPE)
			var del = null
			for h in game.field._empty:
				if del == null and game.field.edit_can_pick(h) and not bool(h.get("hand", false)) and (h.c as Vector2).distance_to(merged.c) > 12.0 and (h.c as Vector2).distance_to(merged.c) < 40.0:
					del = h
			var spot: Vector2 = del.c
			await _in_look(spot, 42.0)
			await _in_click(_in_at(spot))
			await _in_press("Edit_delete")
			for fr in 6:
				await game.get_tree().process_frame
			var on_it := 0
			for h in game.field._usable:
				if Plots._inside(h.poly, spot) or (h.c as Vector2).distance_to(spot) < 1.5:
					on_it += 1
			_pe_say(out, "a plot picked and Delete pressed: bare pieces %d, plots on that ground now %d (must be 0)" % [PlotEdit.bare.size(), on_it])
			ok = ok and PlotEdit.bare.size() == 1 and on_it == 0
			await _pe_shot("7-deleted")
			# 7. click the bare ground: 'Suggest plots here again', then Undo puts the bare ground back
			print("Plot edit step: (clicking the bare ground)")
			await _in_click(_in_at(spot))
			for fr in 4:
				await game.get_tree().process_frame
			print("Plot edit step: (clicked; bare piece picked: '%s')" % PlotEdit.picked_bare)
			var offered: bool = _pe_btn("Edit_restore") != null
			await _in_press("Edit_restore")
			for fr in 6:
				await game.get_tree().process_frame
			var again: bool = game.field.edit_plot_at(spot) != null
			print("Plot edit step: (restore pressed; replan %d ms)" % game.field.replan_ms)
			await _in_press("Edit_undo")
			for fr in 6:
				await game.get_tree().process_frame
			_pe_say(out, "a click on the bare ground offers 'Suggest plots here again' %s; pressed: a plot is suggested there %s; Undo: bare again %s" % ["yes" if offered else "NO", "yes" if again else "NO", "yes" if PlotEdit.bare.size() == 1 and game.field.edit_plot_at(spot) == null else "NO"])
			ok = ok and offered and again and PlotEdit.bare.size() == 1 and game.field.edit_plot_at(spot) == null
			# 8. approve the merged plot
			merged = _pe_plot(merged_id)
			await _in_look(merged.c, 42.0)
			await _in_click(_in_at(merged.c))
			for fr in 4:
				await game.get_tree().process_frame
			var t0 := Time.get_ticks_msec()
			var pa: bool = await _in_press("Edit_approve")
			for fr in 6:
				await game.get_tree().process_frame
			merged = _pe_plot(merged_id)
			_pe_say(out, "the merged plot picked and Approve pressed %s: approved %s, stored for good under '%s' %s, no longer a suggestion %s, Undo is greyed %s" % ["yes" if pa else "NO", "yes" if merged != null and Play.is_approved(merged) else "NO", merged_id, "yes" if Play.fixed.has(merged_id) else "NO", "yes" if not PlotEdit.hand.has(merged_id) else "NO", "yes" if _pe_btn("Edit_undo") != null and _pe_btn("Edit_undo").disabled else "NO"])
			ok = ok and pa and merged != null and Play.is_approved(merged) and Play.fixed.has(merged_id) and not PlotEdit.hand.has(merged_id)
			await _pe_shot("8-approved")
			# one more hand-made, unapproved shape to carry through the lane, the rent days and the save
			var keepp = null
			for h in game.field._empty:
				if keepp == null and game.field.edit_can_pick(h) and (h.poly as Array).size() == 4 and (h.c as Vector2).distance_to(merged.c) > 10.0 and game.field.edit_why(h, PlotEdit.moved(h, 2, (h.poly[2] as Vector2) + (h.back as Vector2) * 1.0)) == "":
					keepp = h
			if keepp != null:
				game.field.edit_reshape(keepp, PlotEdit.moved(keepp, 2, (keepp.poly[2] as Vector2) + (keepp.back as Vector2) * 1.0))
			# 9. a new lane nearby, rent days, families
			await _in_press("Tool_edit")                           # the tool is put down
			var sum0 := _pe_sum()
			var lane_at: Vector2 = (merged.c as Vector2) + (merged.back as Vector2) * (float(merged.d) + 14.0)
			game.field.plots.add_path([lane_at - (merged.dir as Vector2) * 8.0, lane_at + (merged.dir as Vector2) * 8.0], false)
			game.field.refresh()
			var sum1 := _pe_sum()
			_pe_say(out, "a new lane drawn %d m behind the merged plot: %s" % [roundi(float(merged.d) * 0.5 + 14.0), "the same shapes" if sum1 == sum0 else "DIFFERENT: " + sum1])
			ok = ok and sum1 == sum0
			var built_on := false
			for k in 10:
				if int(Play.homes.get(merged_id, 0)) > 0:
					built_on = true
					break
				game.field.arrive({tid: 1})
				_save_test_days(1)
			var sum2 := _pe_sum()
			_pe_say(out, "rent days played: %s; a family has built on the merged plot %s (%d families there)" % ["the same shapes" if sum2 == sum0 else "DIFFERENT: " + sum2, "yes" if built_on else "NO", int(Play.homes.get(merged_id, 0))])
			ok = ok and sum2 == sum0 and built_on
			for fr in 20:
				await game.get_tree().process_frame
			await _in_look(merged.c, 42.0)
			await _pe_shot("9-approved-and-built")
			game.cam.set_view({"target": Vector3((merged.c as Vector2).x, game.field.height((merged.c as Vector2).x, (merged.c as Vector2).y), (merged.c as Vector2).y), "yaw": 35.0, "pitch": -32.0, "dist": 38.0, "fov": 50.0})
			await _pe_shot("10-the-house-on-the-merged-plot")
			_pe_say(out, "what is carried into the save: %s" % sum0)
	# 10. save and load: the scene is rebuilt; the second pass compares
	_pe_out = out
	_pe_ok = ok
	game._pe_before = "saved: " + _pe_sum()
	if not SaveGame.save(game.field, "plotedit"):
		print("Plot edit test: FAIL: " + SaveGame.last_note)
		game.get_tree().quit()
		return
	PlotEdit.reset()
	game.field.load_game("plotedit")


# ---------------------------------------------------------------- plot drawing tests
## The rest of them (D1 to D5, 16 Dec 2026) went in C1 (v1.354): tests/qa/stories.gd plays the tool now, and tests/plot_draw_test.gd has its rules.
## A key with the real keyboard, with Ctrl held or not (the stories use it for undo and redo).
func _pd_keyc(code: Key, ctrl := false) -> void:
	for pressed in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = code
		ev.physical_keycode = code
		ev.ctrl_pressed = ctrl
		ev.pressed = pressed
		Input.parse_input_event(ev)
		await game.get_tree().process_frame
		await game.get_tree().process_frame


## v1.310: a zone's corner pulled (and its houses planned again) while drawing steps from the last change still wait: the
## town's houses must come through untouched, each with its floor height, and the waiting steps must draw.
func _corner_test() -> void:
	game.field.set_tool("select")
	game.field.close_picker()
	game.field.show_town(int(Towns.ids()[0]))
	game.field.zd_switch(true)
	for fr in 6:
		await game.get_tree().process_frame
	game.field.set_tool("zone")
	var ok := false
	for ln in game.field.plots.lines.duplicate():                  # a square beside a lane, the first that gets a house
		for k in range(2, (ln.pts as PackedVector2Array).size() - 2, 8):
			for side: float in [1.0, -1.0]:
				if ok:
					continue
				var n: Vector2 = ln.nrm[k] * side
				var t := Vector2(-n.y, n.x) * 9.0
				var at: Vector2 = ln.pts[k] + n * (game.field.plots.half_w + 0.2)
				PlotDraw.drawing.clear()
				for q in [at - t, at + t, at + t + n * 16.0, at - t + n * 16.0]:
					game.field._hover = q
					PlotDraw.drawing.append(game.field._zd_snapped())
				game.field.zd_finish()
				for zid in PlotDraw.zones:
					ok = ok or not (PlotDraw.zones[zid].houses as Dictionary).is_empty()
	print("Corner test: a zone drawn: %s, %d houses in the town" % ["yes" if ok else "NO", game.field.plots.houses.size()])
	var was := PlotField.spread
	PlotField.spread = true
	game.field._frames_up = 100
	for by_parts in [false, true]:
		game.field.finish_steps()
		game.field.refresh()
		game.field.finish_steps()
		var before := game.field.plots.houses.map(func(h): return game.field.house_id(h))
		var rows: int = game.field.plots.yard_rows.size()
		game.field.refresh(true, by_parts)
		game.field._f2_keys.clear()                                 # every waiting step really draws
		var waiting: int = game.field._steps.size()
		for zid in PlotDraw.zones:
			var z: Dictionary = PlotDraw.zones[zid]
			z.pts[2].p = (z.pts[2].p as Vector2).lerp(z.at, 0.12)
			game.field.zd_reshape(int(zid))
		var after := game.field.plots.houses.map(func(h): return game.field.house_id(h))
		var bare := game.field.plots.houses.filter(func(h): return not h.has("floor_y")).size()
		var good: bool = waiting > 0 and before.size() > 0 and after == before and bare == 0 and game.field.plots.yard_rows.size() == rows
		print("Corner test%s: %d steps waiting; houses %d before, %d after, %d without a floor height; yards %d, %d: %s" % [" (a road's way)" if by_parts else "", waiting, before.size(), after.size(), bare, rows, game.field.plots.yard_rows.size(), "PASS" if good else "FAIL"])
		ok = ok and good
		game.field.finish_steps()
		print("Corner test: the waiting steps drew")
	# every other plot tool, each followed by a whole redraw: what is planned and what stands (compare two versions line by line)
	game.field.refresh()
	game.field.finish_steps()
	var zid0: int = int(PlotDraw.zones.keys()[-1])
	for what in ["plus", "minus", "rotate", "undo", "redo", "bin one", "undo", "approve all", "road"]:
		PlotDraw.picked = zid0 if PlotDraw.zones.has(zid0) else -1
		match what:
			"plus": game.field.zd_more(1)
			"minus": game.field.zd_more(-1)
			"rotate": game.field.zd_rotate()
			"undo": game.field.zd_undo()
			"redo": game.field.zd_redo()
			"bin one":
				var l: Array = game.field._zd_list(-1)
				if not l.is_empty():
					game.field.zd_bin_one(str(l[0].pid))
			"approve all": game.field.zd_approve_all()
		game.field.refresh()
		game.field.finish_steps()
		var planned := game.field._zd_list(-1).map(func(h): return str(h.poly))
		var stand := game.field.plots.houses.map(func(h): return str(h.poly) + str(snappedf(float(h.get("floor_y", -99.0)), 0.01)))
		print("Corner tools: %s: %d planned (%d), %d houses (%d), %d approved, %d empty, paving %d (%d), yards %d" % [what, planned.size(), hash(planned), stand.size(), hash(stand), Play.approved.size(), game.field._empty.size(), game.field.plots.wedges.size(), hash(str(game.field.plots.wedges)), game.field.plots.yard_rows.size()])
	PlotField.spread = was
	print("Corner test: %s" % ("PASS" if ok else "FAIL"))
	game.get_tree().quit()
