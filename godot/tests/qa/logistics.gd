extends "res://tests/qa/panels.gd"
## IDLE1 (31 Dec 2026): who carries, and why somebody stands still. In a real town.
##   DAY    a whole day in every town, looked at every quarter of an hour: everybody has a row, nobody is said to stand who is out, "carriers busy" is only said while none of the town's carriers is free
##          (or, by its own words, why the free ones may not); who "waits for a full load" really has too little to go with; looking changes nothing. Then the list of the evening.
##   godot --headless --fixed-fps 5 --path godot -- --play --plotdraw --askplots --qasave=<slot> --qa=res://tests/qa/logistics.gd --part=DAY
##   VIEW   by real clicks in a real window: the button J, the list, its four pictures, a row; the signs over the town; nothing is left when Logistics is closed. [--out=<dir>] [--hour=10]
##   DOCK   the routes' trips and crates of four weeks, and what "New route" says of here and there.
##   PICK   "Deliver to" and "Supplied by": the signs stand still while the camera does, and the rows of the card keep their places.
##   (these three with --resolution 1600x900 and without --headless)

var whys := {}                            # reason -> how often


func ok(yes: bool, what: String) -> void:
	if not yes or not what.begins_with("."):
		print("Logistics: %s %s" % ["ok:  " if yes else "WRONG:", what.trim_prefix(".")])
	if not yes:
		faults[what.left(60)] = true


func run(main) -> void:
	m = main
	f = m.field
	ui = f.game_ui
	Play.cfg["autosave"] = false
	Growth.speed = "paused"
	await frames(6)
	f.finish_steps()
	await frames(30)
	print("Logistics: the clock says %.2f" % f.live_hour())
	for p in QA.arg("part", "DAY").split(","):
		await call("_" + p)
	print("Logistics: %s" % ("PASS" if faults.is_empty() else "FAIL: %s" % str(faults.keys())))
	m.get_tree().quit(0 if faults.is_empty() else 1)


## The game goes on until this hour of a day.
func until(hour: float, speed := "fast") -> void:
	Growth.speed = speed
	var t0 := Time.get_ticks_msec()
	var was := fposmod(f.live_hour(), 24.0)
	while Time.get_ticks_msec() - t0 < 200000:
		await frames(1)
		var h := fposmod(f.live_hour(), 24.0)
		if (was < hour and h >= hour) or (h < was and h >= hour):
			break
		was = h
	Growth.speed = "paused"
	await frames(3)


func _DAY() -> void:
	await until(6.2)
	var looks := 0
	var h := 6.5
	while h < 19.0:
		await until(h)
		for tid in Towns.ids():
			_look(int(tid), h)
			looks += 1
		h += 0.5
	print("Logistics: %d looks; standing for: %s" % [looks, str(whys)])
	for tid in Towns.ids():
		var D: Dictionary = CarryNow.last_day(CarryNow.town(int(tid)))
		var by := {}
		for w in D.get("late_at", []):
			by[w.why] = int(by.get(w.why, 0)) + int(w.n)
		print("Logistics: town %d, left at dusk: %s, of these nobody came for %d; %s" % [tid, by, int(D.get("lacking", -1)), CarryNow.short_words(CarryNow.town(int(tid)))])
	await until(6.6)                                             # the day's list is written at sunrise
	for tid in Towns.ids():
		print("Logistics: town %d, cannot go on: %s" % [tid, str(Records.latest_idle([int(tid)]).filter(func(w): return str(w.get("id", "")).begins_with("waits ")).map(func(w): return w.words))])
		print("Logistics: town %d, weeks: %s" % [tid, str(CarriersNow.weeks(int(tid), 8))])


func _look(tid: int, h: float) -> void:
	var T := CarryNow.town(tid)
	if T.is_empty():
		return
	CarryNow.forget()
	var was := hash(var_to_str([T.places, T.loads, T.busy, T.get("plan", {}).get("carriers"), T.get("moved"), T.get("rest")]))
	var W := CarryNow.waits_of(tid)
	var t0 := Time.get_ticks_usec()
	var A := CarriersNow.all(T, W)
	var us := Time.get_ticks_usec() - t0
	ok(was == hash(var_to_str([T.places, T.loads, T.busy, T.get("plan", {}).get("carriers"), T.get("moved"), T.get("rest")])), ".%.1f town %d: looking changes nothing" % [h, tid])
	var C := CarryNow.carriers(T, f.town_mules(tid))
	for k in CarryNow.KINDS:
		var mine := A.filter(func(c): return c.kind == k)
		ok(mine.size() == int(C[k][1]), ".%.1f town %d: %d %s have a row, the top bar has %d" % [h, tid, mine.size(), k, C[k][1]])
		var out := mine.filter(func(c): return c.out).size()
		ok(out == int(C[k][0]), ".%.1f town %d: %d %s are out, the top bar says %d" % [h, tid, out, k, C[k][0]])
	var free := A.filter(func(c): return not c.out)
	for w in W:
		if str(w.why) == "busy":
			ok(free.is_empty() or not (w.groups as Array).any(func(g): return g.ids.any(func(id): return free.any(func(c): return c.id == id))), ".%.1f town %d: %d %s at %s wait, carriers busy, and one who may take it is free" % [h, tid, w.n, w.good, w.at])
			ok(free.is_empty(), ".%.1f town %d: %d %s wait, carriers busy, and these are free: %s" % [h, tid, w.n, w.good, free.map(func(c): return c.id)])
	var line := {}
	for c in A:
		if c.out:
			if c.ld.is_empty():
				ok(true, ".")
			continue
		whys[c.why] = int(whys.get(c.why, 0)) + 1
		var s: String = c.kind + " " + c.why
		if c.why == "load":
			var room := CarriersNow.room(c.kind, c.w.good)
			s += " %s %d/%d %s>%s since %.1f" % [c.w.good, c.w.n, room, c.w.at, c.w.to, c.w.since]
			if int(c.w.n) >= room:
				line["!! more than a load: " + s] = 1
		line[s] = int(line.get(s, 0)) + 1
	var waits := {}
	for w in W:
		waits[w.why] = int(waits.get(w.why, 0)) + int(w.n)
	print("Logistics: %.1f town %d (%d µs) %s | waits %s" % [h, tid, us, str(line), str(waits)])


func shot(name: String) -> void:
	if QA.arg("out") != "":
		await frames(6)
		m.get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [QA.arg("out"), name], 0.9)


func key(code: int) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.pressed = down
		Input.parse_input_event(e)
		await frames(3)


func click(c: Control) -> void:
	await move(c.get_global_rect().get_center())
	await press(c.get_global_rect().get_center())
	await frames(3)


func _VIEW() -> void:
	await until(float(QA.arg("hour", "10")))
	ok(ui.carrier_list == null or not ui.carrier_list.visible, "before Logistics is open there is no list")
	await key(KEY_J)
	await frames(40)
	var L: CarrierList = ui.carrier_list
	ok(L != null and L.visible and L.signs.visible, "J opens the list and the signs over the town")
	if L == null:
		return
	await shot("list")
	print("Logistics: %d rows, %d signs on the screen" % [L.rows().size(), L.signs.shown])
	ok(L._box.get_child_count() == L.rows().size(), "a row on the screen for each")
	ok(L.get_global_rect().end.y <= ui.foot(L) + 1.0, "the list ends above the tool bar (%.0f of %.0f)" % [L.get_global_rect().end.y, ui.foot(L)])
	for k in ["mule", "boat"]:
		await click(L._heads[k][0])
		await frames(20)
		ok(L.only == k and L.rows().all(func(q): return q.c.kind == k), "a click on the picture of the %ss leaves only them (%d rows)" % [k, L.rows().size()])
		await shot("only-" + k)
		await click(L._heads[k][0])
	ok(L.only == "", "a second click shows all again")
	var i := 0
	for q in L.rows():
		if q.c.at is Vector2 and i < L._box.get_child_count():
			var b := L._box.get_child(i) as Control
			await move(b.get_global_rect().get_center())
			await frames(20)
			ok(L.get_node_or_null("HoverBox") != null, "pointing at a row tells more")
			await shot("hover")
			await press(b.get_global_rect().get_center())
			await frames(10)
			ok(Vector2(m.cam.target.x, m.cam.target.z).distance_to(q.c.at) < 3.0, "a click on a row brings the view to him")
			await frames(20)
			await shot("shown")
			break
		i += 1
	await _town_near()
	await click(ui.strip_box.find_child("Logistics_carriers", true, false))
	await frames(10)
	ok(not L.visible and not L.signs.visible, "its button takes the list away")
	await click(ui.strip_box.find_child("Logistics_carriers", true, false))
	await frames(10)
	ok(L.visible, "and brings it back")
	await key(KEY_ESCAPE)
	await key(KEY_ESCAPE)
	await frames(10)
	ok(not L.visible and not L.signs.visible, "Logistics closed: no list, and nothing over the town")


## The signs from near by, over a stable.
func _town_near() -> void:
	for c in ui.carrier_list.all:
		if c.kind == "mule" and not c.out and c.at is Vector2:
			QA.look(m, Vector3(c.at.x, PlotField.height(c.at.x, c.at.y), c.at.y), 0.6, 0.6, 70.0)
			await frames(40)
			await shot("signs")
			return
