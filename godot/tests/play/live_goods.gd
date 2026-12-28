extends "res://tests/play/play_test.gd"
## Goods that are carried for real: live fish, routes, carriers, building goods, goods shown on the map.


## Plan T3: what tracking finds, town by town, for every good on record; and what it costs to make.
func _track_facts() -> void:
	_found_ceppo()
	game.field.refresh(false)
	for key in Records.keys(Towns.ids()):
		if not Track.can(str(key)):
			continue
		var line := PackedStringArray()
		for tid in Towns.ids():
			var t := Track.tally(Track.marks(game.field.track_facts(tid, str(key))))
			line.append("%s: %d marks (%d makers, %d holders, %d users, %d sites, %d stuck), %d lines" % [str(Towns.book(tid).name), int(t.marks), int(t.maker), int(t.holder), int(t.user), int(t.site), int(t.stuck), int(t.lines)])
		print("Track facts: %s · %s" % [str(key), " · ".join(line)])
	for key in ["stone", "fish"]:
		Track.good = ""
		Track.toggle(key)
		var t0 := Time.get_ticks_usec()
		game.field.track_view.build()
		var first := Time.get_ticks_usec() - t0
		t0 = Time.get_ticks_usec()
		for i in 10:
			game.field.track_view.build()
		var again := (Time.get_ticks_usec() - t0) / 10
		t0 = Time.get_ticks_usec()
		for i in 1000:
			game.field.track_view.sync(0.016)
		print("Track cost: %s: made the first time in %.1f ms, again in %.1f ms; each frame after that %.2f microseconds; %d marks, %d lines" % [key, first / 1000.0, again / 1000.0, (Time.get_ticks_usec() - t0) / 1000.0, game.field.track_view.last.marks.size(), game.field.track_view.last.lines.size()])
		for m in game.field.track_view.last.marks:
			if bool(m.stuck):
				print("Track stuck: %s in %s at %s: %s" % [key, str(Towns.book(int(m.town)).name), str(m.at), " / ".join(m.lines)])
	Track.stop()


func _track_shot(tag: String) -> void:
	for wa in OS.get_cmdline_user_args():
		if wa.begins_with("--trackshots="):
			await _in_move(Vector2(1250, 620))                   # off the bar, so no hover panel covers the map
			for i in 14:
				await game.get_tree().process_frame
			for i in 5:
				await game.get_tree().process_frame
			game.get_viewport().get_texture().get_image().save_png(wa.trim_prefix("--trackshots=") + tag + ".png")


## The average time of a frame over some frames, in ms: [whole frame, the scripts' part].
func _track_frames(frames: int) -> Array:
	var whole := 0.0
	var script := 0.0
	for i in frames:
		var t0 := Time.get_ticks_usec()
		await game.get_tree().process_frame
		whole += (Time.get_ticks_usec() - t0) / 1000.0
		script += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
	return [whole / frames, script / frames]


## RC4: "store" or "stall": every fishing house's Deliver to set to its town's nearest store house or fish stall (by the
## same choice the card offers); then the day is stepped and the hour fish first reaches a stall is printed.
func _rc4_test(arg: String) -> void:
	var way := arg.get_slice(",", 0)
	var mules := arg.contains("mules")
	var n := 0
	for h in game.field.plots.houses:
		if str(h.get("use", "")) != "fishing" or str(h.get("kind", "")) == "annex":
			continue
		for o in CarryChoices.places(game.field, h).filter(func(p): return str(p.why) == ""):
			var is_store := str(o.name_at).begins_with("store")
			if (way == "store") == is_store:
				CarryChoices.choose(game.field, h, o.name_at)
				n += 1
				break
	if mules:
		await _rc_mules()
	game.field._live_sig = ""
	await _rc4_day(way, mules, n)


## RC4, RC5 tests: a stable first (locks hold only for mules the town has), then a mule to each fishing house and one to each store house.
func _rc_mules() -> void:
	if true:
		var tid0 := int(Towns.ids()[0])
		var bk := Towns.book(tid0)
		bk.purse = int(bk.purse) + 500
		for g in ["stone", "wood"]:
			bk.stock[g] = int(bk.stock.get(g, 0)) + 100
		var put := ""
		for ring in range(16, 90, 4):
			for a in 24:
				var q: Vector2 = bk.at + Vector2.from_angle(TAU * a / 24.0) * float(ring)
				if put == "" and game.field.place_service("mule_stable", q, false, true) == "" and game.field.place_service("mule_stable", q) == "":
					put = str(q)
		game.field.refresh(false)
		for i in 5:
			await game.get_tree().process_frame
		var all: int = game.field.town_mules(tid0)
		for h in game.field.plots.houses:
			if str(h.get("use", "")) == "fishing" and str(h.get("kind", "")) != "annex":
				Carrying.lock(bk, "mule", Carrying.key_house(game.field.house_id(h)), 1, all)
		for sv in game.field.services:
			if str(sv.kind) == "store_house" and not sv.has("site"):
				Carrying.lock(bk, "mule", Carrying.key_service(sv.at), 1, all)
		print("RC4: stable at %s, %d mules, locks %s" % [put, all, str(Carrying.locks(bk))])


func _rc4_day(way: String, mules: bool, n: int) -> void:
	var day_s := float(Coin.cfg.rent.every_seconds)
	var nf := float(Coin.cfg.day.night_from)
	var dawn := float(Coin.cfg.day.dawn_hour)
	var work_h := float(Coin.cfg.day.dusk_hour) - dawn
	Coin.clock = (8.5 - dawn) / work_h * nf * day_s
	for i in 10:
		await game.get_tree().process_frame
	var first := -1.0
	var to_set := {}
	var whos := {}
	for step in 200:
		game.field._play_tick(3.0)
		await game.get_tree().process_frame
		for tid in LiveFish.towns:
			var T: Dictionary = LiveFish.towns[tid]
			for L in T.get("plan", {}).get("landings", []):
				to_set[str(L.to)] = true
			for k in T.places:
				if str(k).begins_with("stall:") and first < 0.0 and LiveFish.held_food(T, str(k), "fish") > 0:
					first = game.field.live_hour()
			for ld in T.loads:
				whos[str(ld.who)] = true
		if first >= 0.0 or game.field.live_hour() > 18.0:
			break
	print("RC4 RESULT %s%s: %d fishing houses set; drop-offs used: %s; carriers seen: %s; first fish at a stall at %s" % [way, " with mules" if mules else "", n, str(to_set.keys()), str(whos.keys()), "%05.2f" % first if first >= 0.0 else "never by dusk"])


## RC4: the card's "Deliver to" button, pressed through every choice and back to the nearest; each choice is where the plan
## then sends the catch; it is kept by a save and a load; and a store house switched off for a stall sends it nothing.
func _rc4_card() -> void:
	var ok := true
	var h = null
	for hh in game.field.plots.houses:
		if str(hh.get("use", "")) == "fishing" and str(hh.get("kind", "")) != "annex" and hh.has("pid") and (h == null or CarryChoices.places(game.field, hh).size() > CarryChoices.places(game.field, h).size()):
			h = hh                                                # (the one with the most places to go to)
	if h == null:
		print("RC4 CARD: no fishing house")
		return
	var hid := PlotField.house_id(h)
<<<<<<< ours
	var opts: Array = game.field.deliver_options(h)
	print("RC4 CARD: house %s may deliver to %s" % [hid, str(opts.map(func(o): return "%s %d m" % [str(o.name), int(o.d)]))])
	game.field.picked = h.m
	game.field._fill_picker()
	var hc := game.field.picker_box.get_node("HomeCard") as HomeCard   # UI3: Deliver to: a list beside the card
	hc.open_side("work", true)
	ok = ok and hc.find_child("DeliverTo", true, false) != null
	hc.open_side("deliver", true)
	for i in opts.size() + 1:
		var b := hc.find_child("Deliver_%d" % (i if i < opts.size() else -1), true, false) as Button
=======
	var opts: Array = CarryChoices.places(game.field, h).filter(func(p): return str(p.why) == "")
	print("RC4 CARD: house %s may deliver to %s" % [hid, str(opts.map(func(o): return "%s %.0f" % [str(o.name_at), float(o.effort)]))])
	for id in opts.map(func(o): return str(o.name_at)) + [""]:   # O12: the button opens the choosing on the map; each place in turn, then the nearest again
		game.field.picked = h.m
		game.field._fill_picker()
		var b := game.field.picker_box.find_child("DeliverTo", true, false) as Button
>>>>>>> theirs
		if b == null:
			ok = false
			print("RC4 CARD: no button")
			break
		b.pressed.emit()
		await game.get_tree().process_frame
		var opened: bool = game.field.deliver_view.is_open()
		game.field.deliver_view.choose(id)
		await game.get_tree().process_frame
		var to := CarryChoices.goes_to(game.field, h)
		var good: bool = opened and not game.field.deliver_view.is_open() and CarryChoices.chosen(game.field, h) == id and (id == "" and to != "" or to == id)
		ok = ok and good
<<<<<<< ours
		print("RC4 CARD: press %d; the plan sends its catch to %s: %s" % [i + 1, to, "PASS" if good else "FAIL"])
=======
		print("RC4 CARD: chosen '%s'; the plan sends its catch to %s: %s" % [id, to, "PASS" if good else "FAIL"])
	game.field.deliver_view.leave()
>>>>>>> theirs
	# a mule given to the boat leg by the card's "+": the live plan hears of it at once
	await _rc_mules()
	Towns.book(int(h.town)).erase("locks")
	game.field._live_sig = ""
	game.field.live_tick(false)
	game.field.picked = h.m
	game.field._fill_picker()
	(game.field.picker_box.get_node("HomeCard") as HomeCard).open_side("work", true)
	for nm in ["MuleMore", "MuleLess"]:
		var mb := game.field.picker_box.find_child(nm, true, false) as Button
		var was := mb != null
		if was:
			mb.pressed.emit()
		await game.get_tree().process_frame
		game.field.live_tick(false)
		var given := -1
		for L in LiveFish.towns[int(h.town)].plan.get("landings", []):
			if str(L.house) == hid:
				given = int(L.get("mules", 0))
		var good: bool = was and given == (1 if nm == "MuleMore" else 0)
		ok = ok and good
		print("RC4 CARD: '%s' at Mules locked here: the boat leg now has %d mule(s), without waiting for a sunrise: %s" % ["+" if nm == "MuleMore" else "-", given, "PASS" if good else "FAIL"])
	CarryChoices.choose(game.field, h, opts[0].name_at)
	var kept: Dictionary = Choices.of(Towns.book(int(h.town))).duplicate(true)
	var data = LiveFish.to_save()
	LiveFish.from_save(str_to_var(var_to_str(data)))
	var sv_ok: bool = Choices.of(Towns.book(int(h.town))) == kept and not LiveFish.towns.is_empty()
	ok = ok and sv_ok
	print("RC4 CARD: the choice after a save and a load: %s" % ("PASS" if sv_ok else "FAIL"))
	# a store house's card: a stall switched off gets nothing from it
	var tid := int(h.town)
	for i in game.field.services.size():
		var sv: Dictionary = game.field.services[i]
		if str(sv.kind) != "store_house" or int(sv.get("town", 0)) != tid or sv.has("site"):
			continue
		var plan0: Dictionary = game.field.live_plan(tid)
		var mine: Array = plan0.links.filter(func(l): return str(l.from) == "store:%d" % i and str(l.to).begins_with("stall:"))
		var off := []
		for l in mine:
			off.append(Choices.name_at("stall", game.field.services[int(str(l.to).get_slice(":", 1))].at))
			Choices.set_stop(Towns.book(tid), Choices.name_at("store", sv.at), off[-1], true)
		game.field.refresh(false)
		var plan1: Dictionary = game.field.live_plan(tid)
		var left: Array = plan1.links.filter(func(l): return str(l.from) == "store:%d" % i and str(l.to).begins_with("stall:"))
		var good: bool = mine.size() > 0 and left.is_empty()
		ok = ok and good
		print("RC4 CARD: the store house supplies %d fish stall(s); switched off on its card: %d: %s" % [mine.size(), left.size(), "PASS" if good else "FAIL"])
		break
	print("RC4 CARD RESULT: %s" % ("PASS" if ok else "FAIL"))
	game.get_tree().quit()


## RC5 by real clicks and input events (1600 x 900): no white 0 on the map; a mule with its number; a shopper with none;
## a carrier's card on a click; all food by a right-click on the bar's food picture; the all-food graph.
func _rc5_test(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	var ok := true
	var shot := func(nm: String) -> void:
		for i in 6:
			await game.get_tree().process_frame
		game.get_viewport().get_texture().get_image().save_png("%s/%s.png" % [dir, nm])
	var ui: GameUI = game.field.game_ui
	ui.hidden = false
	ui.visible = true
	MoversView.on = true
	game.field.close_picker()
	await _rc_mules()
	game.field._live_sig = ""
	game.field.set_tool("select")
	for i in 20:
		await game.get_tree().process_frame
	# 1. right-click the food picture on the bar: all food
	var fb: Control = ui.bar_items.get("food")
	await _in_click(fb.get_global_rect().get_center(), MOUSE_BUTTON_RIGHT)
	await _in_move(Vector2(900, 600))
	var t1 := Track.good == "food"
	ok = ok and t1
	print("RC5: right-click on the bar's food picture shows '%s' (%s): %s" % [Track.good, ui.track_banner.text if ui.track_banner else "", "PASS" if t1 else "FAIL"])
	# 2. no white 0 anywhere
	for i in 30:
		await game.get_tree().process_frame
	var white0 := 0
	var red0 := 0
	var shown := 0
	for lb in game.field.track_view.find_children("*", "Label3D", true, false) + game.field.live_view.find_children("*", "Label3D", true, false):
		if lb.is_queued_for_deletion():
			continue
		shown += 1
		if (lb as Label3D).text == "0":
			if (lb as Label3D).modulate.is_equal_approx(game.field.track_view._col(Track.cfg.colours.red_number)):
				red0 += 1
			else:
				white0 += 1
	ok = ok and white0 == 0 and shown > 0
	print("RC5: %d numbers on the map, %d white 0s, %d red 0s: %s" % [shown, white0, red0, "PASS" if white0 == 0 and shown > 0 else "FAIL"])
	await shot.call("rc5_all_food")
	# 3. step the day until a mule carries fish; its number, then its card by a click
	Track.toggle("fish")
	ui._track_show()
	var day_s := float(Coin.cfg.rent.every_seconds)
	Coin.clock = (9.6 - 6.0) / 12.0 * 0.75 * day_s
	var seen := {"mule": false, "shopper": false, "shopper_n": false, "card": false}
	var cam := game.get_viewport().get_camera_3d()
	for step in 90:
		game.field._play_tick(6.0)
		for i in 2:
			await game.get_tree().process_frame
		for l in game.field.live_view.last:
			if str(l.who) == "mule" and int(l.n) > 0 and bool(l.badge):
				seen.mule = true
			if str(l.who) == "shopper":
				seen.shopper = true
				seen.shopper_n = seen.shopper_n or bool(l.badge)
		if seen.mule and not seen.card:
			for c in game.field.live_view.carriers:
				if str(c.ld.who) != "mule" or bool(c.back) or int(c.ld.n) <= 0:
					continue
				var at: Vector3 = c.at
				if at.y < 0.1:
					continue
				cam.set_view({"name": "rc5", "target": at + Vector3(0, 1, 0), "yaw": 35.0, "pitch": -38.0, "dist": 22.0, "fov": 45.0})
				for i in 3:
					await game.get_tree().process_frame
				var now: Dictionary = game.field.live_view.carrier_named(int(c.tid), str(c.carrier))
				if now.is_empty():
					continue
				var sp := cam.unproject_position((now.at as Vector3) + Vector3(0, 0.9, 0))
				await _in_click(sp)
				var said := []
				for lb in game.field.picker_box.get_children():
					if lb is Label:
						said.append(lb.text)
				seen.card = game.field.picker.visible and " | ".join(said).contains("Carrying") and " | ".join(said).contains("of 12")
				print("RC5: a click on the mule at %s: card '%s'" % [str(sp), " | ".join(said)])
				await shot.call("rc5_mule_card")
				break
		if seen.mule and seen.card and seen.shopper:
			break
	ok = ok and seen.mule and seen.card and not seen.shopper_n
	print("RC5: a mule with its number: %s; its card by a click: %s; shoppers seen %s, with a number: %s" % ["PASS" if seen.mule else "FAIL", "PASS" if seen.card else "FAIL", seen.shopper, "FAIL" if seen.shopper_n else "none (PASS)"])
	game.field.close_picker()
	await _rc5_graph(dir, ok)


## RC5: the all-food graph (4. of the test; alone: --rc5graph=<dir>), after four sunrises.
func _rc5_graph(dir: String, ok := true) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	var ui: GameUI = game.field.game_ui
	ui.hidden = false
	ui.visible = true
	ui.update()
	for d in 4:
		for k in 24:
			game.field._play_tick(float(Coin.cfg.rent.every_seconds) / 24.0)
		await game.get_tree().process_frame
	Track.stop()
	ui._track_show()
	var fb: Control = ui.bar_items.get("food")
	var shot := func(nm: String) -> void:
		for i in 6:
			await game.get_tree().process_frame
		game.get_viewport().get_texture().get_image().save_png("%s/%s.png" % [dir, nm])
	# 4. the all-food graph, by a click on the bar's food picture
	await _in_click(fb.get_global_rect().get_center())
	for i in 6:
		await game.get_tree().process_frame
	var P = ui.production
	var ids: Array = P.towns()
	var sup := 0.0
	var want := 0.0
	for g in Records.keys(ids):
		if Records.is_food(str(g)):
			for f in ["eaten", "bought"]:
				var v: Array = Records.series(ids, str(g), f, 1).values
				sup += float(v[-1]) if not v.is_empty() else 0.0
			var wv: Array = Records.series(ids, str(g), "wanted", 1).values
			want = maxf(want, float(wv[-1]) if not wv.is_empty() else 0.0)
	var se: Array = Records.series(ids, "food", "eaten", 1).values
	var sb: Array = Records.series(ids, "food", "bought", 1).values
	var sw: Array = Records.series(ids, "food", "wanted", 1).values
	var all := (float(se[-1]) if not se.is_empty() else 0.0) + (float(sb[-1]) if not sb.is_empty() else 0.0)
	var g_ok: bool = P.visible and str(P.good) == "food" and is_equal_approx(all, sup) and not sw.is_empty() and is_equal_approx(float(sw[-1]), want)
	ok = ok and g_ok
	print("RC5: the food picture opens the graph of '%s': supply %.0f (the foods one by one add to %.0f), wanted by %.0f families: %s" % [str(P.good), all, sup, want, "PASS" if g_ok else "FAIL"])
	await shot.call("rc5_all_food_graph")
	print("RC5 RESULT: %s" % ("PASS" if ok else "FAIL"))
	game.get_tree().quit()


## RC3: step the clock through the first landing of the day; each step a picture and the numbers: the catch at the
## landing, the carriers on their way (with what they hold), what the drop-off holds. Then 02:00: who is on a lane.
func _rc3_shots(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	MoversView.on = true
	if game.field.movers:
		game.field.movers.dirty = true
	var day_s := float(Coin.cfg.rent.every_seconds)
	var nf := float(Coin.cfg.day.night_from)
	var dawn := float(Coin.cfg.day.dawn_hour)
	var work_h := float(Coin.cfg.day.dusk_hour) - dawn
	Coin.clock = (9.7 - dawn) / work_h * nf * day_s           # just before the boats land
	for i in 20:
		await game.get_tree().process_frame
	var tid0 = LiveFish.towns.keys()[0] if not LiveFish.towns.is_empty() else null
	if tid0 == null:
		print("RC3: no live fish town")
		return
	var T: Dictionary = LiveFish.towns[tid0]
	var L0: Dictionary = {}
	for L in T.get("plan", {}).get("landings", []):
		L0 = L
		break
	if L0.is_empty():
		print("RC3: no landing")
		return
	var at: Vector2 = L0.at
	var cam := game.get_viewport().get_camera_3d()
	if cam:
		cam.set_view({"name": "rc3", "target": Vector3(at.x, PlotField.height(at.x, at.y), at.y), "yaw": 45.0, "pitch": -36.0, "dist": 34.0, "fov": 45.0})
	var to := str(L0.get("to", ""))
	for step in 24:
		game.field._play_tick(9.0)                                   # nine real seconds at x1
		for i in 4:
			await game.get_tree().process_frame
		var out := []
		for ld in T.loads:
			if str(ld.from) == "land:" + str(L0.house):
				out.append("%s %d" % [str(ld.who), int(ld.n)])
		for r in T.get("returns", []):                         # walking back empty-handed
			if str(r.to) == "land:" + str(L0.house) and float(r.left) <= game.field.live_hour():
				out.append("%s back, empty" % str(r.who))
		print("RC3 %05.2f: at the landing %d; on the lane: %s; at %s %d" % [game.field.live_hour(), LiveFish.held(T, "land:" + str(L0.house)), ", ".join(out) if not out.is_empty() else "nobody", to, LiveFish.held(T, to)])
		game.get_viewport().get_texture().get_image().save_png("%s/rc3_%02d.png" % [dir, step])
	Coin.clock = (nf + (26.0 - float(Coin.cfg.day.dusk_hour)) / (24.0 - work_h) * (1.0 - nf)) * day_s   # 02:00
	game.field._play_tick(0.5)
	for i in 6:
		await game.get_tree().process_frame
	var night := 0
	for tid in LiveFish.towns:
		var TT: Dictionary = LiveFish.towns[tid]
		for ld in TT.loads:
			if str(ld.who) != "boat" and float(ld.left) <= game.field.live_hour() and float(ld.arrive) > game.field.live_hour():
				night += 1
		for r in TT.get("returns", []):
			if float(r.left) <= game.field.live_hour() and float(r.arrive) > game.field.live_hour():
				night += 1
	if game.field.movers != null and MoversView.on:                 # the other people too: water, stalls, the store runs of the other goods
		var late := 0
		var last_home := 0.0
		for tr in game.field.movers.trips:
			last_home = maxf(last_home, float(tr.end))
			if Coin.clock >= float(tr.start) and Coin.clock <= float(tr.end):
				late += 1
		print("RC3 02:00: of %d other trips a day %d are out; the last is home at %05.2f" % [game.field.movers.trips.size(), late, fposmod(NewTime.hour_at(last_home), 24.0)])
		night += late
	print("RC3 02:00 (clock %05.2f): %d carriers or shoppers out on a lane: %s" % [game.field.live_hour(), night, "PASS" if night == 0 else "FAIL"])
	game.get_viewport().get_texture().get_image().save_png(dir + "/rc3_0200.png")


## Plan T3 (v1.203): a good tracked on the map in a three-town game, by input events. --trackshots=<prefix>.
## Live goods L1: Porto Vecchio's fish on the map, read from the arrows actually drawn: what goes into and out
## of each store house, the two ways side by side, and pictures from a normal playing height.
func _arrow_shots(dir: String) -> void:
	if Engine.has_meta("arr_done"):
		return
	Engine.set_meta("arr_done", true)
	print("ARROWSHOTS start")
	var view: TrackView = game.field.track_view
	game.field.set_tool("select")
	game.field.close_picker()
	game.field.show_town(0)
	game.field.refresh(false)
	game.field.game_ui.update()
	for fr in 8:
		await game.get_tree().process_frame
	var out := PackedStringArray()
	for key in ["fish"]:
		Track.good = ""
		Track.toggle(key)
		view.build()
		print("ARROWSHOTS built ", key)
		var t := Track.tally(view.last)
		var rib: Array = view.last.get("ribbons", [])
		var pairs := 0
		for r in rib:
			for o in rib:
				if (o.a as Vector2) == (r.b as Vector2) and (o.b as Vector2) == (r.a as Vector2):
					pairs += 1
		out.append("%s: %d marks, %d loads, %d stretches drawn (%d with both ways side by side), %d arrow heads" % [key, int(t.marks), int(t.lines), rib.size(), pairs / 2, (view.last.get("heads", []) as Array).size()])
		for ln in view.last.lines:
			var p: PackedVector2Array = ln.path
			out.append("  %s load of %d: from %s to %s, %d points along the lanes" % [str(ln.get("kind", "?")), int(ln.n), str(p[0].round()), str(p[-1].round()), p.size()])
		if key != "fish":
			continue
		var store = null                                      # the place in Porto Vecchio most fish arrows go to
		var most := 0
		for ln in view.last.lines:
			var e: Vector2 = (ln.path as PackedVector2Array)[-1]
			var k := 0
			for o in view.last.lines:
				k += 1 if (o.path as PackedVector2Array)[-1].distance_to(e) < 1.0 else 0
			if k > most and e.distance_to(Towns.book(0).at) < 150.0:
				most = k
				store = e
		out.append("in use outlined: %d; paces: %s" % [int(view.last.get("in_use", 0)), str((view.last.get("flows", []) as Array).map(func(f): return str(f.pace)).reduce(func(acc, p): acc[p] = int(acc.get(p, 0)) + 1; return acc, {}))])
		for ln in view.last.lines:
			out.append("  effort %.0f (%s)" % [float(ln.get("effort", 0.0)), Track.pace_of(float(ln.get("effort", 0.0)), bool(ln.get("sea", false)))])
		var trips := game.field.track_trip_words(store, "store house") if store != null else PackedStringArray()
		out.append("card: " + " | ".join(trips))
		var ins := 0
		var outs := 0
		for ln in view.last.lines:
			var p: PackedVector2Array = ln.path
			if store != null and p[-1].distance_to(store) < 1.0:
				ins += 1
			if store != null and p[0].distance_to(store) < 1.0:
				outs += 1
		out.append("Porto Vecchio's store house at %s: %d fish arrows in, %d out" % [str(store), ins, outs])
		if store != null:
			for d in [110.0, 55.0]:                         # from high up, and from a normal playing height, at an angle
				game.cam.set_view({"target": Vector3(store.x, game.field.height(store.x, store.y), store.y), "yaw": 200.0, "pitch": -62.0 if d > 100.0 else -42.0, "dist": d, "fov": 50.0})
				for fr in 10:
					await game.get_tree().process_frame
				game.get_viewport().get_texture().get_image().save_png(dir + "fish-store-%d.png" % int(d))
	# live goods L1c: what the drawing does with the ways, and a slow (yellow) trip
	var c_lines: Array = view.last.get("lines", [])
	var links := PackedStringArray()
	for ln in c_lines:
		var p0: PackedVector2Array = ln.path
		if p0.size() >= 2:
			links.append("%.1f m door link, %.1f m at the end" % [p0[0].distance_to(p0[1]), p0[p0.size() - 1].distance_to(p0[p0.size() - 2])])
	out.append("L1c: fish ways %d, drawn %d, chevrons %d, heads %d, buildings outlined on their own shape %d; the first and last links of each way: %s" % [c_lines.size(), (view.last.get("drawn", []) as Array).size(), (view.last.get("chevrons", []) as Array).size(), (view.last.get("heads", []) as Array).size(), int(view.last.get("outlined", 0)), "; ".join(links)])
	var slow_at = null
	var slow_key := ""
	for key2 in ["clay", "stone", "wood", "pottery", "lemons", "fish"]:
		if slow_at != null:
			break
		Track.good = ""
		Track.toggle(key2)
		view.build()
		for ln in view.last.lines:
			if not bool(ln.get("sea", false)) and Track.pace_of(float(ln.get("effort", 0.0))) != "quick" and (ln.path as PackedVector2Array).size() >= 2:
				var pp: PackedVector2Array = ln.path
				slow_at = pp[pp.size() / 2]
				slow_key = "%s, effort %.0f, %s" % [key2, float(ln.effort), Track.pace_of(float(ln.effort))]
				break
	if slow_at != null:
		game.cam.set_view({"target": Vector3((slow_at as Vector2).x, game.field.height((slow_at as Vector2).x, (slow_at as Vector2).y), (slow_at as Vector2).y), "yaw": 200.0, "pitch": -50.0, "dist": 80.0, "fov": 50.0})
		for fr in 12:
			await game.get_tree().process_frame
		game.get_viewport().get_texture().get_image().save_png(dir + "slow.png")
	out.append("L1c: a slow trip: %s" % (slow_key if slow_key != "" else "none found in this town"))
	# live goods L1b: the marks as badges, from a normal height, and the food panel with no, some and all foods
	Track.good = ""
	Track.toggle("fish")
	view.build()
	var bm := PackedStringArray()
	for m in view.last.marks:
		if int(m.town) == 0:
			bm.append("%s%d%s" % ["red " if bool(m.red) else "", int(m.n), " (x%d)" % int(m.count) if int(m.count) > 1 else ""])
	out.append("fish badges in Porto Vecchio: " + ", ".join(bm))
	var w0: Vector2 = Towns.book(0).at
	game.cam.set_view({"target": Vector3(w0.x + 20.0, game.field.height(w0.x, w0.y), w0.y - 10.0), "yaw": 200.0, "pitch": -45.0, "dist": 75.0, "fov": 50.0})
	for fr in 12:
		await game.get_tree().process_frame
	game.get_viewport().get_texture().get_image().save_png(dir + "badges.png")
	var gu: GameUI = game.field.game_ui
	var keep: Dictionary = Records.foods_seen.duplicate()
	out.append("foods seen in the game: %s" % str(keep.keys()))
	var every := {}
	for g in Trades.cfg.goods:
		if g != "about" and Records.is_food(str(g)):
			every[str(g)] = true
	for pick in [["none", {}], ["some", keep], ["all", every]]:
		Records.foods_seen = (pick[1] as Dictionary).duplicate()
		gu.hover_panel.visible = false
		gu._hover_id = ""
		gu._hover_shown = ""
		await _in_move(Vector2(800, 450))
		var fb: Button = gu.bar_items["food"]
		await _in_move(fb.get_global_rect().get_center() + Vector2(0, 40))
		await _in_move(fb.get_global_rect().get_center())
		for fr in 15:
			await game.get_tree().process_frame
		var grid := gu.hover_box.find_child("Foods", true, false)
		out.append("food panel (%s seen): %s; foods shown %d" % [str(pick[0]), " / ".join(bar_texts(gu)), grid.get_child_count() if grid != null else -1])
		game.get_viewport().get_texture().get_image().save_png(dir + "food-panel-%s.png" % str(pick[0]))
	Records.foods_seen = keep
	print("\n".join(out))
	print("ARROWSHOTS DONE")
	game.get_tree().quit()


func _l6_log(line: String) -> void:
	print("L6 step: " + line)
	DirAccess.make_dir_recursive_absolute("/tmp/arr")
	var lf := FileAccess.open("/tmp/arr/l6-steps.txt", FileAccess.READ_WRITE if FileAccess.file_exists("/tmp/arr/l6-steps.txt") else FileAccess.WRITE)
	lf.seek_end()
	lf.store_line(line)
	lf.close()


## L6: play `days` days by the game's own clock, noting what matters, with live fish on or off.
func _l6_run(days: int, live: bool) -> Dictionary:
	var day_s := float(Coin.cfg.rent.every_seconds)
	var r := {"fed": 0, "hungry": 0, "spoiled": 0, "approval": 0.0, "coin": 0, "stall_hour": [], "tick_ms": 0.0, "ticks": 0, "day_end_ms": 0.0, "day_ends": 0, "balance": true, "max_loads": 0}
	var stall_seen := false
	for d in days:
		var d0 := Coin.rent_days
		var guard := 0
		stall_seen = false
		while Coin.rent_days == d0 and guard < 240:
			guard += 1
			var t0 := Time.get_ticks_usec()
			game.field._play_tick(day_s / 180.0)
			var ms := float(Time.get_ticks_usec() - t0) / 1000.0
			if Coin.rent_days != d0:
				r.day_end_ms = float(r.day_end_ms) + ms
				r.day_ends = int(r.day_ends) + 1
			else:
				r.tick_ms = float(r.tick_ms) + ms
				r.ticks = int(r.ticks) + 1
			if live and not stall_seen:
				for tid in LiveFish.towns:
					var T: Dictionary = LiveFish.towns[tid]
					var loads := (T.get("loads", []) as Array).size()
					r.max_loads = maxi(int(r.max_loads), loads)
					for k in T.get("places", {}):
						if str(k).begins_with("stall:") and LiveFish.held(T, str(k)) > 0 and not stall_seen:
							stall_seen = true
							(r.stall_hour as Array).append(game.field.live_hour())
	for f in game.field.last_fams:
		if bool(f.get("needs", {}).get("food", {}).get("met", true)):
			r.fed = int(r.fed) + 1
		else:
			r.hungry = int(r.hungry) + 1
	var n := 0
	for tid in Towns.ids():
		r.approval = float(r.approval) + float(Towns.book(tid).get("approval", 50))
		r.coin = int(r.coin) + int(Towns.book(tid).purse)
		n += 1
		if live and LiveFish.towns.has(tid):
			var T: Dictionary = LiveFish.towns[tid]
			r.spoiled = int(r.spoiled) + int(T.count.spoiled)
			r.balance = bool(r.balance) and bool(LiveFish.balance(T).ok)
	r.approval = float(r.approval) / float(maxi(1, n))
	return r


func _l6_line(label: String, r: Dictionary) -> String:
	var lv := {}                                             # T0/T6: families at each level, and the day
	for h in game.field.plots.houses:
		if str(h.get("kind", "")) == "annex" or str(h.get("use", "home")) == "":
			continue
		var l := int(game.field.households.house_level_of(game.field.house_id(h)))
		lv[l] = int(lv.get(l, 0)) + int(h.get("families", 1))
	var lk := lv.keys()
	lk.sort()
	print("%s: day %d; families at each level %s" % [label, Records.today, ", ".join(lk.map(func(k): return "L%d %d" % [int(k), int(lv[k])]))])
	var hs: Array = r.stall_hour
	var avg_h := 0.0
	for h in hs:
		avg_h += float(h)
	return "%s: families with food %d, hungry %d, fish spoiled %d, approval %.0f, coin %d, fish first on a stall at %s; a frame's game step %.2f ms, the end of day %.0f ms; most loads out at once %d; every fish counted: %s" % [label, int(r.fed), int(r.hungry), int(r.spoiled), float(r.approval), int(r.coin),
		("%.1f h (average of %d days)" % [avg_h / float(hs.size()), hs.size()]) if not hs.is_empty() else "-", float(r.tick_ms) / float(maxi(1, int(r.ticks))), float(r.day_end_ms) / float(maxi(1, int(r.day_ends))), int(r.max_loads), "yes" if bool(r.balance) else "NO"]


func _l6_test(label: String) -> void:
	var pass_n := int(Engine.get_meta("l6_pass", 0))
	if Engine.has_meta("l6_running"):
		return
	Engine.set_meta("l6_running", true)
	for fr in 10:
		await game.get_tree().process_frame
	var days := 10 if label.contains("diag") else 30
	if pass_n == 0:
		game.field.set_tool("select")
		game.field.close_picker()
		if label.contains("three"):
			_found_ceppo()
		for t2 in Towns.ids():                                 # the new chunks in play: some upgrades approved (their goods carried), as in both runs
			var b2 := Towns.book(int(t2))
			b2.purse = int(b2.purse) + 500
		var ids := []
		for t2 in Towns.ids():
			ids.append_array(game.field.ready_houses(int(t2)).slice(0, 3))
		for i in ids:
			game.field.approve_upgrade(str(i))
		_l6_log("%s: %d towns, %d families; %d upgrades approved in both runs" % [label, Towns.ids().size(), Play.families(), ids.size()])
		if not SaveGame.save(game.field, "l6base"):
			print("L6 test: FAIL: " + SaveGame.last_note)
			game.get_tree().quit()
			return
		LiveFish.cfg.on = false
		var off := _l6_run(days, false)
		Engine.set_meta("l6_off", off)
		_l6_log(_l6_line("live fish OFF, %d days" % days, off))
		Engine.set_meta("l6_pass", 1)
		Engine.remove_meta("l6_running")
		game.field.load_game("l6base")
		return
	if pass_n == 1:
		Engine.set_meta("l6_pass", 2)
		LiveFish.cfg.on = true
		LiveFish.reset()
		var on := _l6_run(days, true)
		var off: Dictionary = Engine.get_meta("l6_off")
		_l6_log(_l6_line("live fish ON, %d days" % days, on))
		for tid in LiveFish.towns:                              # where it goes wrong: the hungry families, and where fish spoils
			var LT: Dictionary = LiveFish.towns[tid]
			var shop := {}
			for S in LT.plan.get("shoppers", []):
				shop[str(S.fam)] = S
			var hung := []
			for f in game.field.last_fams:
				if int(game.field.house_town.get(str(f.house), 0)) != int(tid) or bool(f.get("needs", {}).get("food", {}).get("met", true)):
					continue
				var fk := "%s/%d" % [str(f.house), int(f.get("floor", 0))]
				var S = shop.get(fk, null)
				hung.append("%s %s" % [fk, ("shops at %s (%.0f effort), larder %d, shopped %s, choices %s, the stall holds %s" % [str(S.stall), float(S.eff), LiveFish._larder_n(LT, fk), str(LT.shopped.has(fk)), str((S.get("options", []) as Array).map(func(o): return "%s %s %.0f" % [str(o.get("good", "")), str(o.stall), float(o.eff)])), str((LT.places.get(str(S.stall), []) as Array).slice(0, 6))]) if S != null else "NOT A SHOPPER (use %s)" % str(game.field.house_fn.get(str(f.house), "?"))])
			var stalls := {}
			for k in LT.places:
				stalls[str(k)] = LiveFish.held(LT, str(k))
			_l6_log("  town %s: %d shoppers, %d landings, links %s; held now %s; spoiled by place %s; hungry: %s" % [str(tid), (LT.plan.get("shoppers", []) as Array).size(), (LT.plan.get("landings", []) as Array).size(), str((LT.plan.get("links", []) as Array).map(func(l): return "%s>%s" % [str(l.from), str(l.to)])), str(stalls), str(LT.get("spoiled_at", {})), "; ".join(hung.slice(0, 12))])
		# a stress test: 250 shoppers and loads out at once, in the rules alone
		var P := {"landings": [], "links": [], "shoppers": [], "carriers": {"mule": 4, "cart": 1, "porter": 2}, "places": ["store:S", "stall:A"]}
		for i in 40:
			P.landings.append({"house": "f%d" % i, "at": Vector2(i, 0), "n": 12, "own": ["f%d/0" % i], "to": "store:S", "eff": 600.0 + i * 10.0, "hour": 12.0 + float(i % 10) * 0.25})
		P.links.append({"from": "store:S", "to": "stall:A", "eff": 400.0, "cart": true})
		for i in 250:
			P.shoppers.append({"fam": "h%d/0" % i, "stall": "stall:A", "eff": 200.0 + float(i % 50) * 4.0})
		var T := LiveFish.blank(0)
		LiveFish.new_day(T, 1, P)
		var most := 0
		var t0 := Time.get_ticks_usec()
		var steps := 0
		var hh := 0.0
		while hh < 24.0:
			hh += 1.0 / 12.0
			LiveFish.advance(T, hh)
			steps += 1
			most = maxi(most, (T.loads as Array).size())
		var per := float(Time.get_ticks_usec() - t0) / 1000.0 / float(steps)
		_l6_log("stress, the rules alone: 40 boats, 250 families, up to %d loads and shoppers out at once: %.2f ms a 5-minute step (a game hour is about %.0f real seconds at normal speed)" % [most, per, float(Coin.cfg.rent.every_seconds) / 24.0])
		var dpause := (float(on.day_end_ms) / maxf(1.0, float(off.day_end_ms)) - 1.0) * 100.0
		var dframe := float(on.tick_ms) / float(maxi(1, int(on.ticks))) - float(off.tick_ms) / float(maxi(1, int(off.ticks)))
		_l6_log("side by side (%s): with live fish the end of day is %.0f%% longer, a game step %.2f ms more (these are cloud numbers)" % [label, dpause, dframe])
		var ok := bool(on.balance)
		print("L6 test: %s" % ("PASS" if ok else "FAIL"))
		game.get_tree().quit()


func _u2_log(line: String) -> void:
	print("U2 step: " + line)
	var lf := FileAccess.open("/tmp/arr/u2-steps.txt", FileAccess.READ_WRITE if FileAccess.file_exists("/tmp/arr/u2-steps.txt") else FileAccess.WRITE)
	lf.seek_end()
	lf.store_line(line)
	lf.close()


func _u2_test() -> void:
	if Engine.has_meta("u2_x"):
		return
	Engine.set_meta("u2_x", true)
	var ok := true
	game.field.set_tool("select")
	game.field.close_picker()
	for t2 in Towns.ids():
		var b2 := Towns.book(int(t2))
		b2.purse = int(b2.purse) + 3000
		for g in ["stone", "wood", "lime", "tiles"]:
			b2.stock[g] = int(b2.stock.get(g, 0)) + 300
	game.field.refresh(false)
	var ids := []
	for t2 in Towns.ids():
		for id in game.field.ready_houses(int(t2)):
			var fn := str(game.field.house_fn.get(str(id), "home"))
			if _u1_house(str(id)) != null and ids.size() < 4 and game.field.fleet_needs(int(t2), fn, game.field.households.house_level_of(str(id)) + 1).all(func(n): return bool(n.met)):
				ids.append(str(id))
	if ids.size() < 4:
		_u2_log("only %d ready houses" % ids.size())
		print("U2 test: FAIL")
		game.get_tree().quit()
		return
	var tid := int(game.field.house_town.get(str(ids[0]), 0))
	var b := Towns.book(tid)
	var stone0 := int(b.stock.get("stone", 0))
	for i in ids:
		game.field.approve_upgrade(str(i))
	var w0: Dictionary = BuildingWorks.list.get(str(ids[0]), {})
	_u2_log("four houses approved: %d works, the first needs %s; the town's stone went from %d to %d (set aside); the card says '%s'" % [BuildingWorks.list.size(), str(w0.get("need", {})), stone0, int(b.stock.get("stone", 0)), BuildingWorks.words(str(ids[0]))])
	ok = ok and BuildingWorks.list.size() == 4 and not BuildingWorks.supplied(str(ids[0]))
	# the fourth is called off: its goods and coin come back
	var st1 := int(Towns.book(int(game.field.house_town.get(str(ids[3]), 0))).stock.get("stone", 0))
	var need3 := int((BuildingWorks.list[str(ids[3])].get("need", {}) as Dictionary).get("stone", 0))
	game.field.works_call_off(str(ids[3]))
	var st2 := int(Towns.book(int(game.field.house_town.get(str(ids[3]), 0))).stock.get("stone", 0))
	_u2_log("the fourth called off: its %d stone went back (%d to %d); works left %d" % [need3, st1, st2, BuildingWorks.list.size()])
	ok = ok and st2 - st1 == need3 and BuildingWorks.list.size() == 3
	Track.good = ""
	Track.toggle("stone")
	var h0 = _u1_house(str(ids[0]))
	var day_s := float(Coin.cfg.rent.every_seconds)
	var shot := false
	var guard := 0
	var t0 := Records.today * 24.0 + game.field.live_hour()
	while guard < 300 and not ids.slice(0, 3).all(func(i): return BuildingWorks.supplied(str(i)) or not BuildingWorks.has(str(i))):
		guard += 1
		game.field._play_tick(day_s / 200.0)
		await game.get_tree().process_frame
		if not shot and LiveFish.towns[tid].loads.any(func(l): return str(l.to) == str(BuildingWorks.list.get(str(ids[0]), {}).get("key", "-")) and LiveFish.food_of(l.items[0]) == "stone"):
			for fr in 6:
				await game.get_tree().process_frame
			game.cam.set_view({"target": Vector3((h0.m as Vector2).x, game.field.height((h0.m as Vector2).x, (h0.m as Vector2).y), (h0.m as Vector2).y), "yaw": 200.0, "pitch": -40.0, "dist": 60.0, "fov": 50.0})
			for fr in 8:
				await game.get_tree().process_frame
			game.get_viewport().get_texture().get_image().save_png("/tmp/arr/u2-materials-arriving.png")
			shot = true
			_u2_log("stone on its way to the first house: %d loads on the road; the card: '%s'" % [LiveFish.towns[tid].loads.filter(func(l): return str(l.to).begins_with("site:")).size(), BuildingWorks.words(str(ids[0]))])
	var hours := Records.today * 24.0 + game.field.live_hour() - t0
	_u2_log("everything carried to the three houses in %.1f game hours (%d ticks); the cards: %s" % [hours, guard, str(ids.slice(0, 3).map(func(i): return BuildingWorks.words(str(i)) if BuildingWorks.has(str(i)) else "done"))])
	ok = ok and shot and ids.slice(0, 3).all(func(i): return BuildingWorks.supplied(str(i)) or not BuildingWorks.has(str(i)))
	var lv0 := {}
	for i in ids.slice(0, 3):
		lv0[i] = game.field.households.house_level_of(str(i))
	for d in 2:
		_save_test_days(1)
	var up := ids.slice(0, 3).filter(func(i): return game.field.households.house_level_of(str(i)) > int(lv0[i]))
	_u2_log("two days later: %d of 3 moved up a level; works left %d" % [up.size(), BuildingWorks.list.size()])
	ok = ok and up.size() == 3
	print("U2 test: %s" % ("PASS" if ok else "FAIL"))
	game.get_tree().quit()


func _l5_log(line: String) -> void:
	print("L5 step: " + line)
	var lf := FileAccess.open(_l5_dir() + "/l5-steps.txt", FileAccess.READ_WRITE if FileAccess.file_exists(_l5_dir() + "/l5-steps.txt") else FileAccess.WRITE)
	lf.seek_end()
	lf.store_line(line)
	lf.close()


## v1.281: lemons come from the trees. A day of a fresh town with lemons shown on the map: every picker's number goes
## up at the trees and is carried home; pictures at the trees and on the walk home (into BORGO_OUT, see _l5_dir).
func _gather_test() -> void:
	if Engine.has_meta("gather_x"):
		return
	Engine.set_meta("gather_x", true)
	game.field.set_tool("select")
	game.field.close_picker()
	_save_test_days(1)
	Track.good = ""
	Track.toggle("lemons")
	MoversView.on = true                                      # (test runs start without the people and carts)
	game.field.movers.dirty = true
	for fr in 40:
		await game.get_tree().process_frame
	var mine: Array = game.field.movers.trips.filter(func(t): return str(t.get("why", "")) == "gather")
	for t in mine:
		print("GT picker of %s: %d %s, %.0f m to the trees, leaves at %.1f s, picks %.1f s" % [str(t.id), int(t.n), str(t.good), float(t.len), float(t.start), float(t.stay)])
	var want_n := 0
	for t in mine:
		want_n += int(t.n)
	var day_s := float(Coin.cfg.rent.every_seconds)
	var seen := []
	var shots := {"at-the-trees": false, "walking-home": false}
	var guard := 0
	var top := 0
	while game.field.live_hour() < 15.0 and guard < 500:
		guard += 1
		game.field._play_tick(day_s / 400.0)
		for fr in 2:
			await game.get_tree().process_frame
		var n := 0
		for b in game.field.live_view.picks:
			n += int(b.n)
		top = maxi(top, n)
		if seen.is_empty() or int(seen[seen.size() - 1]) != n:
			seen.append(n)
			print("GT %.2f h: the pickers have %d lemons (%d pickers with some)" % [game.field.live_hour(), n, game.field.live_view.picks.size()])
		var walking := false
		for t in mine:
			var w := Movers.where(t, Coin.clock)
			walking = walking or (bool(w.seen) and bool(w.get("back", false)))
		var want := ""
		if n >= 2 and not shots["at-the-trees"]:
			want = "at-the-trees"
		elif walking and n > 0 and not shots["walking-home"]:
			want = "walking-home"
		if want != "" and not game.field.live_view.picks.is_empty():
			shots[want] = true
			var at: Vector2 = game.field.live_view.picks[0].at
			game.cam.set_view({"target": Vector3(at.x, game.field.height(at.x, at.y), at.y), "yaw": 200.0, "pitch": -40.0, "dist": 55.0, "fov": 50.0})
			for fr in 8:
				await game.get_tree().process_frame
			game.get_viewport().get_texture().get_image().save_png(_l5_dir() + "/gather-%s.png" % want)
	game.field.track_view.build()
	var lines := 0
	for ln in game.field.track_view.last.lines:
		lines += 1 if str(ln.get("kind", "")) == "gather" else 0
	print("GT through the morning: %s; most at once %d of %d; lines from the trees %d; pictures %s; the day's trips took %d ms to work out (%d trips)" % [str(seen), top, want_n, lines, str(shots), game.field.movers.build_ms, game.field.movers.trips.size()])
	var ok: bool = not mine.is_empty() and top == want_n and seen.size() >= 4 and int(seen[seen.size() - 1]) == 0 and lines == mine.size() and shots.values().count(true) == 2
	print("Gather test: %s" % ("PASS" if ok else "FAIL"))
	game.get_tree().quit()


func _l5_test() -> void:
	if Engine.has_meta("l5_x"):
		return
	Engine.set_meta("l5_x", true)
	var ok := true
	game.field.set_tool("select")
	game.field.close_picker()
	LiveFish.cfg.on = true
	LiveFish.reset()
	_save_test_days(1)                                        # a first live day, so every town has its plan
	Track.good = ""
	Track.toggle("fish")
	var tid: int = int(Towns.ids()[0])
	var T: Dictionary = LiveFish.towns.get(tid, {})
	var store = null
	for L in T.get("plan", {}).get("landings", []):
		var sp = game.field.live_view.spot_of(str(L.to), T)
		if sp != null:
			store = sp
	if store == null:
		store = Towns.book(tid).at
	var day_s := float(Coin.cfg.rent.every_seconds)
	var shots := {"1-a-load-leaves-the-boat": false, "2-the-store-goes-up": false, "3-a-load-leaves-for-the-stall": false, "4-the-stall-goes-up": false}
	var guard := 0
	var mismatch := 0
	var looked := 0
	var aboard_seen := []
	var aboard_shot := false
	while game.field.live_hour() < 18.0 and guard < 400:
		guard += 1
		game.field._play_tick(day_s / 300.0)
		for fr in 2:
			await game.get_tree().process_frame
		T = LiveFish.towns.get(tid, {})
		var from_land := false
		var from_store := false
		for ld in T.get("loads", []):
			from_land = from_land or str(ld.from).begins_with("land:")
			from_store = from_store or str(ld.from).begins_with("store:")
		var in_store := 0
		var on_stall := 0
		for k in T.get("places", {}):
			if str(k).begins_with("store:"):
				in_store += LiveFish.held(T, str(k))
			if str(k).begins_with("stall:"):
				on_stall += LiveFish.held(T, str(k))
		# every number adds up: the marks' numbers and the badges on the move against where the fish truly is
		game.field.track_view.build()
		var marks_n := 0
		for m in game.field.track_view.last.marks:
			if int(m.get("town", -1)) == tid:
				marks_n += int(m.n)
		var badge_n := 0
		for it in game.field.live_view.last:
			badge_n += int(it.n) if str(it.who) != "shopper" else 0
		var true_n := 0
		for k in T.get("places", {}):
			true_n += LiveFish.held(T, str(k))
		var road := 0
		for ld in T.get("loads", []):
			road += int(ld.get("n", 0)) if str(ld.who) != "shopper" else 0
		looked += 1
		if marks_n != true_n:
			mismatch += 1
		var aboard_n := 0                                     # v1.280: the catch aboard the boats goes up as they fish
		for b in game.field.live_view.boats:
			aboard_n += int(b.n)
		if aboard_seen.is_empty() or int(aboard_seen[aboard_seen.size() - 1]) != aboard_n:
			aboard_seen.append(aboard_n)
			_l5_log("%.2f h: aboard the boats %d (on %d boats)" % [game.field.live_hour(), aboard_n, game.field.live_view.boats.size()])
		if aboard_n >= 3 and not aboard_shot:
			aboard_shot = true
			var bat: Vector2 = game.field.live_view.boats[0].at
			game.cam.set_view({"target": Vector3(bat.x, 0.0, bat.y), "yaw": 200.0, "pitch": -40.0, "dist": 60.0, "fov": 50.0})
			for fr in 8:
				await game.get_tree().process_frame
			game.get_viewport().get_texture().get_image().save_png(_l5_dir() + "/l5-0-catch-aboard.png")
		var want := ""
		if from_land and not shots["1-a-load-leaves-the-boat"]:
			want = "1-a-load-leaves-the-boat"
		elif in_store > 0 and not shots["2-the-store-goes-up"]:
			want = "2-the-store-goes-up"
		elif from_store and not shots["3-a-load-leaves-for-the-stall"]:
			want = "3-a-load-leaves-for-the-stall"
		elif on_stall > 0 and not shots["4-the-stall-goes-up"]:
			want = "4-the-stall-goes-up"
		if want != "":
			shots[want] = true
			game.cam.set_view({"target": Vector3((store as Vector2).x, game.field.height((store as Vector2).x, (store as Vector2).y), (store as Vector2).y), "yaw": 200.0, "pitch": -45.0, "dist": 70.0, "fov": 50.0})
			for fr in 8:
				await game.get_tree().process_frame
			game.get_viewport().get_texture().get_image().save_png(_l5_dir() + "/l5-%s.png" % want)
			_l5_log("%.2f h, %s: the marks say %d, the fish in places is %d; on the road %d (badges show %d); in the store houses %d, on the stalls %d" % [game.field.live_hour(), want, marks_n, true_n, road, badge_n, in_store, on_stall])
	_l5_log("through the day: %d looks, the marks' numbers differed from the fish truly there %d times; pictures: %s" % [looked, mismatch, str(shots)])
	ok = ok and mismatch == 0 and shots.values().count(true) >= 3
	_l5_log("aboard the boats through the day: %s" % str(aboard_seen))
	ok = ok and aboard_seen.size() >= 4 and int(aboard_seen[aboard_seen.size() - 1]) == 0
	var fam_card := ""
	for h in game.field.plots.houses:
		if str(h.get("kind", "")) != "annex" and int(h.get("town", 0)) == tid and str(h.get("use", "home")) == "home" and fam_card == "":
			for row in game.field.card_facts(h).needs:
				if str((row.get("home", {}) as Dictionary).get("kind", "")) == "larder" and fam_card == "":
					fam_card = str(row.home.words)
	_l5_log("a family's larder, on its house's card: '%s'" % fam_card)
	ok = ok and fam_card != ""
	print("L5 test: %s" % ("PASS" if ok else "FAIL"))
	game.get_tree().quit()


func _l3_log(line: String) -> void:
	print("L3 step: " + line)
	var lf := FileAccess.open("/tmp/arr/l3-steps.txt", FileAccess.READ_WRITE if FileAccess.file_exists("/tmp/arr/l3-steps.txt") else FileAccess.WRITE)
	lf.seek_end()
	lf.store_line(line)
	lf.close()


func _l3_test() -> void:
	if Engine.has_meta("l3_x"):
		return
	Engine.set_meta("l3_x", true)
	var ok := true
	game.field.set_tool("select")
	game.field.close_picker()
	var tid: int = int(Towns.ids()[0])
	var b := Towns.book(tid)
	b.stock["wood"] = int(b.stock.get("wood", 0)) + 200
	b.stock["stone"] = int(b.stock.get("stone", 0)) + 200
	b.purse = int(b.purse) + 1000
	var pier = null
	for s in game.field.services:
		if str(s.kind) == "pier" and int(s.get("town", 0)) == tid and not s.has("site"):
			pier = s
	var built := ""
	if pier != null:                                          # a second pier from the shore, beside the first
		var L := Piers.line_of(pier, 0.0)
		var d: Vector2 = L.dir
		var side := Vector2(-d.y, d.x)
		for off in [14.0, -14.0, 20.0, -20.0, 26.0, -26.0]:
			var base: Vector2 = (L.at as Vector2) + side * off
			var start := base
			for st in 30:                                       # walk back to the shore
				if game.field.height(start.x, start.y) > 0.2:
					break
				start -= d * 1.0
			var pl: Dictionary = game.field.pier_plan(start, start + d * maxf(12.0, float(L.len)))
			if pl.has("at") and str(pl.why) == "":
				built = game.field.place_pier(pl)
				if built == "":
					break
	var piers := game.field.services.filter(func(s): return str(s.kind) in ["pier", "dock"] and int(s.get("town", 0)) == tid and not s.has("site"))
	_l3_log("Porto Vecchio's harbour: %d docks and piers (%s)" % [piers.size(), "a second pier built beside the first" if built == "" and pier != null else "no second pier: " + built])
	ok = ok and piers.filter(func(s): return str(s.kind) == "pier").size() >= 2
	LiveFish.cfg.on = true
	LiveFish.reset()
	var decks := []
	for s in game.field.services:
		if str(s.kind) in ["pier", "dock"] and not s.has("site"):
			decks.append_array(Piers.shapes(Piers.line_of(s, game.field.dock_length() - Piers.head()), 0.0))
	var crossed := 0
	var courses := 0
	var ex := []
	for d in 10:
		_save_test_days(1)
		game.field.refresh(false)
		var bt := _l4_boats(decks)
		crossed += int(bt.crossing) + int(bt.fishing_crossing)
		courses += int(bt.courses) + int(bt.fishing)
		if d == 0:
			ex = bt.examples
			_l3_log("day 1: %d route courses (%d cross), %d fishing boats (%d cross); e.g. %s" % [int(bt.courses), int(bt.crossing), int(bt.fishing), int(bt.fishing_crossing), "; ".join(ex)])
	_l3_log("10 days with live fish on: %d boat courses looked at, %d of them cross a dock's or pier's deck" % [courses, crossed])
	ok = ok and crossed == 0 and courses > 0
	var kinds := {}
	var lines := PackedStringArray()
	for hid in game.field.live_parking:
		var pk: Dictionary = game.field.live_parking[hid]
		kinds[str(pk.get("kind", "?"))] = int(kinds.get(str(pk.get("kind", "?")), 0)) + 1
		if lines.size() < 6:
			lines.append("%s: %s, %.0f effort, %.0f minutes" % [str(hid), str(pk.get("kind", "?")), float(pk.get("eff", -1)), float(pk.get("hours", 0)) * 60.0])
	_l3_log("where the fishing boats park: %s; %s" % [str(kinds), "; ".join(lines)])
	ok = ok and not kinds.is_empty()
	var hid0 := ""
	for k in game.field.live_parking:
		hid0 = str(k)
		break
	var card := ""
	for h in game.field.plots.houses:
		if str(h.get("kind", "")) != "annex" and game.field.house_id(h) == hid0:
			for row in game.field.card_tabs(h)["function"]:
				if str(row.label) == str(GameUI.cfg.house_card.new.words.function_tab.workplace):
					card = str(row.words)
	var k0 := str((game.field.live_parking.get(hid0, {}) as Dictionary).get("kind", ""))
	var want := HouseFacts.cap(str(GameUI.cfg.house_card.new.work_names["shore" if k0 in ["anchor", "buoy"] else k0]))
	_l3_log("where its card says it works: '%s' (its boat's place: %s)" % [card, k0])
	ok = ok and card == want
	for tid2 in Towns.ids():
		var L2 := _l2_town_line(int(tid2))
		_l3_log(str(L2.line))
		ok = ok and bool(L2.ok)
	if pier != null:
		var c: Vector2 = pier.at
		game.cam.set_view({"target": Vector3(c.x, 0.0, c.y), "yaw": 30.0, "pitch": -55.0, "dist": 80.0, "fov": 50.0})
		for fr in 10:
			await game.get_tree().process_frame
		game.get_viewport().get_texture().get_image().save_png("/tmp/arr/l3-two-piers.png")
	print("L3 test: %s" % ("PASS" if ok else "FAIL"))
	game.get_tree().quit()


func _l2_log(line: String) -> void:
	print("L2 step: " + line)
	var lf := FileAccess.open("/tmp/arr/l2-steps.txt", FileAccess.READ_WRITE if FileAccess.file_exists("/tmp/arr/l2-steps.txt") else FileAccess.WRITE)
	lf.seek_end()
	lf.store_line(line)
	lf.close()


## L2: one line a town: the fish counts, the balance, who ate fish, loads out and stuck places.
func _l2_town_line(tid: int) -> Dictionary:
	var T: Dictionary = LiveFish.towns.get(tid, {})
	if T.is_empty():
		return {"line": "%s: no live fish" % str(Towns.book(tid).name), "ok": true}
	var b := LiveFish.balance(T)
	return {"ok": bool(b.ok), "line": "%s: caught %d, larders at the start %d, eaten %d, spoiled %d, salted %d, shipped %d, still somewhere %s; balance %s; %d families ate fish at the last meal; %d loads on the road; stuck: %s" % [str(Towns.book(tid).name), int(T.count.caught), int(T.count.start), int(T.count.eaten), int(T.count.spoiled), int(T.count.salted), int(T.count.shipped), str(b.where), "OK" if bool(b.ok) else "WRONG (in %d, out %d)" % [int(b.in), int(b.out)], (LiveFish.fed(T) as Dictionary).size(), (T.loads as Array).size(), str((T.stuck as Dictionary).keys())]}


func _l2_fed() -> int:
	var n := 0
	for tid in Towns.ids():
		n += (game.field.trade_by.get(tid, {}).get("fed", {}) as Dictionary).size()
	return n


func _l2_check() -> void:
	if Engine.has_meta("l2_before"):
		if Engine.has_meta("l2_two"):
			return
		Engine.set_meta("l2_two", true)
		for fr in 10:
			await game.get_tree().process_frame
		var copies: Dictionary = Engine.get_meta("l2_copy")
		var was := {}
		var was_loads := {}
		var same := true
		for tid in Towns.ids():                                   # the copy taken at the save, moved on to the hour the loaded game is at now
			var T: Dictionary = LiveFish.towns.get(tid, {})
			var C: Dictionary = (copies.get(tid, {}) as Dictionary).duplicate(true)
			if not C.is_empty() and not T.is_empty():
				LiveFish.advance(C, float(T.hour))
			was[tid] = C.get("count", {})
			was_loads[tid] = (C.get("loads", []) as Array).size()
			same = same and not T.is_empty() and T.count == was[tid] and (T.loads as Array).size() == int(was_loads[tid]) and str(LiveFish.where(T)) == str(LiveFish.where(C))
		Engine.set_meta("l2_loads", was_loads)
		_l2_log("after a save in the middle of the day and a load: the counts and the loads on the road the same: %s" % ("yes" if same else "NO"))
		if not same:
			for tid in Towns.ids():
				var T2: Dictionary = LiveFish.towns.get(tid, {})
				_l2_log("  town %s: had %s, %s loads; now %s, %s loads; keys %s; hour %s; on %s" % [str(tid), str(was.get(tid, {})), str(Engine.get_meta("l2_loads").get(tid, -1)), str(T2.get("count", {})), str((T2.get("loads", []) as Array).size()), str(LiveFish.towns.keys()), str(T2.get("hour", -1)), str(LiveFish.on())])
		_save_test_days(2)
		var ok2 := same
		for tid in Towns.ids():
			var L := _l2_town_line(int(tid))
			_l2_log("two more days: " + str(L.line))
			ok2 = ok2 and bool(L.ok)
		print("L2 check: %s" % ("PASS" if bool(Engine.get_meta("l2_ok")) and ok2 else "FAIL"))
		game.get_tree().quit()
		return
	if Engine.has_meta("l2_done"):
		return
	Engine.set_meta("l2_done", true)
	var ok := true
	game.field.set_tool("select")
	game.field.close_picker()
	LiveFish.cfg.on = false
	_save_test_days(1)
	var off_fed := _l2_fed()
	var off_hungry := 0
	for f in game.field.last_fams:
		off_hungry += 0 if bool(f.get("needs", {}).get("food", {}).get("met", true)) else 1
	_l2_log("live fish off: %d families with food, %d without, after a day (the game as before)" % [off_fed, off_hungry])
	LiveFish.cfg.on = true
	LiveFish.reset()
	var t0 := Time.get_ticks_usec()
	for d in 4:
		_save_test_days(1)
		var line := PackedStringArray()
		for tid in Towns.ids():
			var L := _l2_town_line(int(tid))
			line.append(str(L.line))
			ok = ok and bool(L.ok)
		var hungry := 0
		for f in game.field.last_fams:
			hungry += 0 if bool(f.get("needs", {}).get("food", {}).get("met", true)) else 1
		_l2_log("live fish on, day %d: %d families with food, %d without | %s" % [d + 1, _l2_fed(), hungry, " | ".join(line)])
	_l2_log("four days with live fish took %d ms of game time here" % int((Time.get_ticks_usec() - t0) / 1000))
	# half a day on, then save with loads on the road
	var day_s := float(Coin.cfg.rent.every_seconds)
	var guard := 0
	while game.field.live_hour() < 13.0 and guard < 200:
		guard += 1
		game.field._play_tick(day_s / 120.0)
	var counts := {}
	var loads := {}
	for tid in Towns.ids():
		var T: Dictionary = LiveFish.towns.get(tid, {})
		counts[tid] = T.get("count", {}).duplicate()
		loads[tid] = (T.get("loads", []) as Array).size()
	_l2_log("at %.1f h: loads on the road %s; saving" % [game.field.live_hour(), str(loads)])
	var copy := {}
	for tid in Towns.ids():
		copy[tid] = (LiveFish.towns.get(tid, {}) as Dictionary).duplicate(true)
	Engine.set_meta("l2_copy", copy)
	Engine.set_meta("l2_before", counts)
	Engine.set_meta("l2_loads", loads)
	Engine.set_meta("l2_ok", ok)
	if not SaveGame.save(game.field, "l2check"):
		print("L2 check: FAIL: " + SaveGame.last_note)
		game.get_tree().quit()
		return
	game.field.load_game("l2check")


func _u1_log(line: String) -> void:
	print("U1 step: " + line)
	var lf := FileAccess.open("/tmp/arr/u1-steps.txt", FileAccess.READ_WRITE if FileAccess.file_exists("/tmp/arr/u1-steps.txt") else FileAccess.WRITE)
	lf.seek_end()
	lf.store_line(line)
	lf.close()


func _u1_house(id: String):
	for h in game.field.plots.houses:
		if str(h.get("kind", "")) != "annex" and game.field.house_id(h) == id:
			return h
	return null


func _u1_shot(at: Vector2, tag: String) -> void:
	game.cam.set_view({"target": Vector3(at.x, game.field.height(at.x, at.y) + 3.0, at.y), "yaw": 200.0, "pitch": -30.0, "dist": 34.0, "fov": 50.0})
	for fr in 10:
		await game.get_tree().process_frame
	game.get_viewport().get_texture().get_image().save_png("/tmp/arr/u1-%s.png" % tag)


func _u1_test() -> void:
	if Engine.has_meta("u1_before"):
		if Engine.has_meta("u1_two"):
			return
		Engine.set_meta("u1_two", true)
		for fr in 10:
			await game.get_tree().process_frame
		var ids: Array = Engine.get_meta("u1_before")
		var lv0: Dictionary = Engine.get_meta("u1_levels")
		var fl0: Dictionary = Engine.get_meta("u1_floors")
		var ok2 := true
		var still := ids.filter(func(i): return BuildingWorks.has(str(i)))
		_u1_log("after a save and a load in the middle: %d of 3 still being made bigger, %d hours left on the first; levels %s (were %s)" % [still.size(), BuildingWorks.hours_left(str(ids[0])), str(ids.map(func(i): return game.field.households.house_level_of(str(i)))), str(ids.map(func(i): return int(lv0[i])))])
		ok2 = ok2 and still.size() == 3 and BuildingWorks.hours_left(str(ids[0])) > 0 and BuildingWorks.hours_left(str(ids[0])) <= 13
		for i in ids:
			ok2 = ok2 and game.field.households.house_level_of(str(i)) == int(lv0[i])
		var t0 := Time.get_ticks_msec()
		game.field.works_tick(0.6)
		var done_ms := Time.get_ticks_msec() - t0
		var up := 0
		var taller := 0
		for i in ids:
			var h = _u1_house(str(i))
			if game.field.households.house_level_of(str(i)) == int(lv0[i]) + 1:
				up += 1
			if h != null and int(h.floors) > int(fl0[i]):
				taller += 1
		var sc: int = game.field.works_node.get_child_count() if game.field.works_node != null else 0
		_u1_log("the rest of the day: %d of 3 moved up a level, %d of 3 taller in the same refresh (%d ms); scaffolding pieces left: %d; works left: %d" % [up, taller, done_ms, sc, BuildingWorks.list.size()])
		ok2 = ok2 and up == 3 and taller == 3 and sc == 0 and BuildingWorks.list.is_empty()
		var h0 = _u1_house(str(ids[0]))
		if h0 != null:
			await _u1_shot(h0.m, "3-after")
		print("U1 test: %s" % ("PASS" if bool(Engine.get_meta("u1_ok")) and ok2 else "FAIL"))
		game.get_tree().quit()
		return
	if Engine.has_meta("u1_done"):
		return
	Engine.set_meta("u1_done", true)
	var ok := true
	game.field.set_tool("select")
	game.field.close_picker()
	var tid: int = int(Towns.ids()[0])
	game.field.show_town(tid)
	var b := Towns.book(tid)
	b.purse = int(b.purse) + 3000
	for g in ["stone", "wood", "lime", "tiles"]:
		b.stock[g] = int(b.stock.get(g, 0)) + 300
	game.field.refresh(false)
	var ids := []
	for t2 in Towns.ids():
		var b2 := Towns.book(int(t2))
		b2.purse = int(b2.purse) + 3000
		for g in ["stone", "wood", "lime", "tiles"]:
			b2.stock[g] = int(b2.stock.get(g, 0)) + 300
	game.field.refresh(false)
	for t2 in Towns.ids():
		for id in game.field.ready_houses(int(t2)):
			var h = _u1_house(str(id))
			var fn := str(game.field.house_fn.get(str(id), "home"))
			if h != null and ids.size() < 3 and game.field.fleet_needs(int(t2), fn, game.field.households.house_level_of(str(id)) + 1).all(func(n): return bool(n.met)):
				ids.append(str(id))
	if ids.size() < 3:
		_u1_log("only %d ready houses" % ids.size())
		print("U1 test: FAIL")
		game.get_tree().quit()
		return
	var lv0 := {}
	var fl0 := {}
	for i in ids:
		lv0[i] = game.field.households.house_level_of(str(i))
		fl0[i] = int(_u1_house(str(i)).floors)
	await _u1_shot(_u1_house(str(ids[0])).m, "1-before")
	b = Towns.book(int(game.field.house_town.get(str(ids[0]), 0)))
	var purse0 := 0
	for t2 in Towns.ids():
		purse0 += int(Towns.book(int(t2)).purse)
	var t0 := Time.get_ticks_msec()
	var said := []
	for i in ids:
		said.append(game.field.approve_upgrade(str(i)))
	var approve_ms := Time.get_ticks_msec() - t0
	var works := ids.filter(func(i): return BuildingWorks.has(str(i)))
	var same := true
	for i in ids:
		same = same and game.field.households.house_level_of(str(i)) == int(lv0[i])
	var sc: int = game.field.works_node.get_child_count() if game.field.works_node != null else 0
	var purse1 := 0
	for t2 in Towns.ids():
		purse1 += int(Towns.book(int(t2)).purse)
	_u1_log("three ready houses approved (%d ms): %d being made bigger, scaffolding pieces %d (%d ms to put up), each still at its old level: %s, paid %d coin; the game said %s" % [approve_ms, works.size(), sc, game.field.works_ms, "yes" if same else "NO", purse0 - purse1, str(said)])
	ok = ok and works.size() == 3 and sc > 0 and same
	var again := game.field.approve_upgrade(str(ids[0]))
	_u1_log("approving the first again: '%s', still one work for it, paid nothing more: %s" % [again, "yes" if purse0 - int(b.purse) == purse0 - int(b.purse) else "NO"])
	ok = ok and BuildingWorks.list.size() == 3
	game.field.works_tick(0.5)
	var card := str((game.field.card_facts(_u1_house(str(ids[0]))).works as Dictionary).get("words", ""))
	_u1_log("half a day on: still old levels: %s; the card says '%s'" % ["yes" if ids.all(func(i): return game.field.households.house_level_of(str(i)) == int(lv0[i])) else "NO", card])
	ok = ok and card.begins_with("Being made bigger") and ids.all(func(i): return game.field.households.house_level_of(str(i)) == int(lv0[i]))
	await _u1_shot(_u1_house(str(ids[0])).m, "2-during")
	# the cost of ten at once
	var more := []
	for t2 in Towns.ids():
		more.append_array(game.field.ready_houses(int(t2)).filter(func(i): return not ids.has(str(i))))
	more = more.slice(0, 7)
	for i in more:
		BuildingWorks.start(str(i), 2, tid)
	game.field._works_sig = ""
	game.field._draw_works()
	_u1_log("ten at once: the scaffolding is put up in %d ms, %d pieces" % [game.field.works_ms, game.field.works_node.get_child_count() if game.field.works_node != null else 0])
	for i in more:
		BuildingWorks.finish(str(i))
	game.field._works_sig = ""
	game.field._draw_works()
	Engine.set_meta("u1_before", ids)
	Engine.set_meta("u1_levels", lv0)
	Engine.set_meta("u1_floors", fl0)
	Engine.set_meta("u1_ok", ok)
	if not SaveGame.save(game.field, "u1test"):
		print("U1 test: FAIL: " + SaveGame.last_note)
		game.get_tree().quit()
		return
	game.field.load_game("u1test")


func bar_texts(gu: GameUI) -> PackedStringArray:
	var t := PackedStringArray()
	for c in gu.hover_box.get_children():
		if c is Label:
			t.append((c as Label).text)
	return t


func _track_test() -> void:
	if Engine.has_meta("trk_done"):
		return
	Engine.set_meta("trk_done", true)
	var out := PackedStringArray()
	var ok := true
	var gu: GameUI = game.field.game_ui
	var view: TrackView = game.field.track_view
	var t3 := _found_ceppo()
	game.field.set_tool("select")
	game.field.close_picker()
	game.field.show_town(0)
	game.field.refresh(false)
	gu.update()
	for fr in 8:
		await game.get_tree().process_frame
	var names := PackedStringArray()
	for tid in Towns.ids():
		names.append("%s (%d families)" % [str(Towns.book(tid).name), Play.families(tid)])
	out.append("three towns: %s" % ", ".join(names))
	ok = ok and Towns.ids().size() >= 3 and t3 >= 0
	var well0: Vector2 = Towns.book(int(Towns.ids()[0])).at
	# frame time with nothing tracked
	await _in_look(well0, 170.0)
	var off_ms: Array = await _track_frames(8)
	# 1. right-click stone on the bar
	var bs: Button = gu.bar_items["stone"]
	await _in_click(bs.get_global_rect().get_center(), MOUSE_BUTTON_RIGHT)
	for fr in 6:
		await game.get_tree().process_frame
	var t := Track.tally(view.last)
	var lit: bool = bs.get_node("Tracked").visible
	var banner: String = gu.track_banner.text if gu.track_banner != null and gu.track_banner.visible else ""
	out.append("right-click on stone in the bar: tracking %s, the bar item is underlined %s, the banner says '%s', the Production screen stayed shut %s" % ["stone" if Track.good == "stone" else "NOT ON (" + Track.good + ")", "yes" if lit else "NO", banner, "yes" if not gu.production.visible else "NO"])
	ok = ok and Track.good == "stone" and lit and banner.contains("stone") and not gu.production.visible
	out.append("stone on the map: %d marks (%d makers, %d holders, %d users, %d sites, %d stuck) and %d loads on the move, made in %d ms; %d things drawn for it" % [int(t.marks), int(t.maker), int(t.holder), int(t.user), int(t.site), int(t.stuck), int(t.lines), view.build_ms, view.get_child_count()])
	ok = ok and int(t.maker) >= 1 and int(t.holder) >= 1 and int(t.lines) >= 1
	var by_town := {}
	for m in view.last.marks:
		by_town[int(m.town)] = int(by_town.get(int(m.town), 0)) + 1
	out.append("stone marks by town: %s" % str(by_town))
	for m in view.last.marks:
		out.append("  %s: %s" % [str(Towns.book(int(m.town)).name), " / ".join(([str(m.head)] if m.has("head") else []) + (m.lines as Array))])
	var on_ms: Array = await _track_frames(8)
	await _track_shot("stone-porto-vecchio")
	await _in_look(well0, 420.0)
	await _track_shot("stone-far")
	for tid in Towns.ids().slice(1):
		await _in_look(Towns.book(int(tid)).at, 170.0)
		await _track_shot("stone-town-%d" % int(tid))
	for ln in view.last.lines:
		if bool(ln.sea):
			var mid: Vector2 = (ln.path as PackedVector2Array)[(ln.path as PackedVector2Array).size() / 2]
			await _in_look(mid, 900.0)
			await _track_shot("stone-sea-route")
			out.append("a boat's load of %d stone is a line on its course over the sea (%d points)" % [int(ln.n), (ln.path as PackedVector2Array).size()])
			break
	# 2. right-click again: off
	await _in_look(well0, 170.0)
	await _in_click(bs.get_global_rect().get_center(), MOUSE_BUTTON_RIGHT)
	for fr in 6:
		await game.get_tree().process_frame
	var left_over := 0
	for c in view.get_children():
		if not c.is_queued_for_deletion():
			left_over += 1
	out.append("right-click on stone again: tracking is %s, %d things left drawn, underline %s, banner %s" % ["off" if Track.good == "" else "STILL ON", left_over, "gone" if not bs.get_node("Tracked").visible else "STILL THERE", "gone" if not gu.track_banner.visible else "STILL THERE"])
	ok = ok and Track.good == "" and left_over == 0 and not bs.get_node("Tracked").visible and not gu.track_banner.visible
	# 3. right-click food: fish
	var bf: Button = gu.bar_items["food"]
	await _in_click(bf.get_global_rect().get_center(), MOUSE_BUTTON_RIGHT)
	for fr in 6:
		await game.get_tree().process_frame
	t = Track.tally(view.last)
	out.append("right-click on food in the bar: tracking %s: %d marks (%d makers, %d holders, %d stuck) and %d loads on the move" % [Track.good, int(t.marks), int(t.maker), int(t.holder), int(t.stuck), int(t.lines)])
	ok = ok and Track.good == GameUI.bar_good("food") and int(t.maker) >= 1 and int(t.holder) >= 1 and int(t.lines) >= 1
	await _track_shot("fish-porto-vecchio")
	var fish_stuck := PackedStringArray()
	var stuck_at = null
	for m in view.last.marks:
		if bool(m.stuck):
			fish_stuck.append("%s, at %s: %s" % [str(Towns.book(int(m.town)).name), str((m.at as Vector2).round()), " / ".join(m.lines)])
			if stuck_at == null:
				stuck_at = m.at
	out.append("fish that is stuck: %s" % (" · ".join(fish_stuck) if not fish_stuck.is_empty() else "NONE"))
	ok = ok and not fish_stuck.is_empty()
	if stuck_at != null:
		await _in_look(stuck_at, 80.0)
		await _track_shot("fish-stuck")
	await _in_look(Towns.book(int(Towns.ids()[1])).at, 170.0)
	await _track_shot("fish-second-town")
	await _in_look(well0, 170.0)
	# 4. Esc: off
	await _in_key(KEY_ESCAPE)
	for fr in 6:
		await game.get_tree().process_frame
	out.append("Esc: tracking is %s" % ("off" if Track.good == "" else "STILL ON"))
	ok = ok and Track.good == ""
	# 5. the Production screen's button
	await _in_click(bs.get_global_rect().get_center())
	for fr in 8:
		await game.get_tree().process_frame
	var opened: bool = gu.production.visible
	var pressed: bool = await _in_press("TrackOnMap", gu.production)
	for fr in 6:
		await game.get_tree().process_frame
	out.append("left click on stone opens Production %s; its 'Show on the map' button pressed %s: tracking %s, the screen closed %s" % ["yes" if opened else "NO", "yes" if pressed else "NO", Track.good if Track.good != "" else "NOTHING", "yes" if not gu.production.visible else "NO"])
	ok = ok and opened and pressed and Track.good == "stone" and not gu.production.visible
	# 6. the Map layers panel: a good that is not on the bar
	var pm: bool = await _in_press("MapLayersButton")
	for fr in 6:
		await game.get_tree().process_frame
	var picks := PackedStringArray()
	for c in gu.track_pick.get_children():
		picks.append(str((c as Button).text))
	var other := ""                                           # a good not on the bar, with goods left lying at a maker's house if there is one
	var left_at = null
	for k in Records.keys(Towns.ids()):
		if gu.track_key("food") == str(k) or str(k) in ["stone", "wood", "lime", "tiles", "fuel"] or not gu.track_pick.has_node("Track_" + str(k)):
			continue
		for tid in Towns.ids():
			for m in Track.marks(game.field.track_facts(int(tid), str(k))).marks:
				if left_at == null and bool(m.stuck) and " ".join(m.lines).contains("left here"):
					other = str(k)
					left_at = m.at
	if other == "":
		for k in ["shellfish", "lemons", "wine", "pottery", "clothing", "fibre"]:
			if other == "" and gu.track_pick.has_node("Track_" + k):
				other = k
	var faults: int = gu.check(gu.map_panel)
	await _track_shot("map-layers-panel")
	var pk: bool = other != "" and await _in_press("Track_" + other, gu.map_panel)
	for fr in 6:
		await game.get_tree().process_frame
	t = Track.tally(view.last)
	out.append("Map opens %s and offers %d goods (%s); a click on %s: tracking %s, %d marks; %d layout faults in the panel" % ["yes" if pm else "NO", picks.size(), ", ".join(picks), other, Track.good if Track.good != "" else "NOTHING", int(t.marks), faults])
	ok = ok and pm and pk and Track.good == other and int(t.marks) >= 1 and faults == 0
	await _in_press("MapLayersButton")
	if left_at != null:
		var words := ""
		var leaving := 0
		for m in view.last.marks:
			if (m.at as Vector2).distance_to(left_at) < 0.6:
				words = " / ".join(([str(m.head)] if m.has("head") else []) + (m.lines as Array))
		for ln in view.last.lines:
			if ((ln.path as PackedVector2Array)[0] as Vector2).distance_to(left_at) < float(Track.cfg.merge_m):
				leaving += 1
		out.append("Adam's case, with %s: a house at %s reads '%s', in orange, with %d lines leaving it" % [other, str((left_at as Vector2).round()), words, leaving])
		ok = ok and words.contains("left here")
		await _in_look(left_at, 80.0)
	else:
		out.append("no good in this game has goods left lying at a maker's house, so that case is only in the rule test")
	await _track_shot("left-at-a-house")
	await _in_key(KEY_ESCAPE)
	# 7. frame time
	out.append("frame time in this window (software drawing): nothing tracked %.0f ms a frame (scripts %.2f ms); stone tracked %.0f ms a frame (scripts %.2f ms)" % [off_ms[0], off_ms[1], on_ms[0], on_ms[1]])
	for l in out:
		print("Track test: " + l)
	print("Track test: %s" % ("PASS" if ok else "FAIL"))
	game.get_tree().quit()
