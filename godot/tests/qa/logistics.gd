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
	if QA.arg("keep") != "":
		_keep(int(QA.arg("keep")))
	for p in QA.arg("part", "DAY").split(","):
		await call("_" + p)
	print("Logistics: %s" % ("PASS" if faults.is_empty() else "FAIL: %s" % str(faults.keys())))
	m.get_tree().quit(0 if faults.is_empty() else 1)


## --keep=N: so many mules of the town are kept for its dockhouse (or its first store house), as by a click on the lock of its card.
func _keep(n: int) -> void:
	var tid := int(Towns.active)
	var best := {}
	for s in f.services:
		if int(s.get("town", 0)) == tid and str(s.kind) in ["dockhouse", "store_house"] and not s.has("site") and (best.is_empty() or str(s.kind) == "dockhouse"):
			best = s
	var got := Carrying.lock(Towns.book(tid), "mule", Carrying.key_service(best.at), n, f.town_mules(tid))
	print("Logistics: %d of %d mules are kept for the %s" % [got, f.town_mules(tid), best.kind])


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


func who_button() -> Control:
	await move(Vector2(view().size.x * 0.6, view().size.y * 0.4))   # (the row of buttons may just be made anew)
	return ui.strip_box.find_child("Logistics_carriers", true, false)


func click(c: Control) -> void:
	await move(c.get_global_rect().get_center())
	await press(c.get_global_rect().get_center())
	await frames(3)


## COST: what the parts of a look take, in ms (headless is good enough for that).
func _COST() -> void:
	await until(float(QA.arg("hour", "8")))
	var tid := int(Towns.active)
	var T := CarryNow.town(tid)
	var A := [CarriersNow.all(T, CarryNow.waits_of(tid))]
	var what := {"waits, asked again": func(): CarryNow.waits_of(tid), "waits, new": func(): CarryNow.forget(); CarryNow.waits_of(tid), "everybody": func(): A[0] = CarriersNow.all(T, CarryNow.waits_of(tid)),
		"where they are": func(): CarriersNow.place(f, tid, T, A[0]), "boats": func(): CarriersNow.boats(f, tid), "boats: free": func(): DockFacts._free(f, tid), "boats: fishing": func(): DockFacts._fishing(f, tid),
		"boats: routes": func(): DockFacts._on_routes(f, tid), "boats: camps": func(): DockFacts._camps(f, tid), "boats: trips": func(): DockFacts._trips(f, tid), "boats: ordered": func(): DockFacts._ordered(f, tid),
		"porters' homes": func(): CarriersNow.at_home(f, tid, "porter"), "jobless": func(): f.jobless_homes(tid)}
	for k in what:
		var t0 := Time.get_ticks_usec()
		for i in 10:
			(what[k] as Callable).call()
		print("Logistics: %s: %.2f ms" % [k, (Time.get_ticks_usec() - t0) / 10000.0])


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
	if QA.arg("keep") != "":
		var kept := L.all.filter(func(c): return str(c.of) != "")
		ok(kept.size() == int(QA.arg("keep")), "%d mules are shown as kept for a building: %s" % [kept.size(), kept.map(func(c): return [c.id, c.out, c.get("why", "")])])
		ok(kept.all(func(c): return c.out or str(c.why) in ["kept", "load", "own", "full", "rest", "no_way", "night"]), "and those who stand say so")
	var times := [0, 0]                                       # what the open list costs: a look with nothing new, and with every row made anew
	for again in [0, 1]:
		for i in 10:
			if again == 1:
				L._said = ""
				L._made = {}
			var t0 := Time.get_ticks_usec()
			L.look()
			times[again] += Time.get_ticks_usec() - t0
	print("Logistics: a look takes %.1f ms, with all rows made anew %.1f ms; one every %.1f s" % [times[0] / 10000.0, times[1] / 10000.0, CarriersNow.cfg.look_s])
	await frames(4)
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
			var box := L.get_node_or_null("Over/HoverBox") as Control
			ok(box != null, "pointing at a row tells more")
			if box != null:
				var R := box.get_global_rect()
				ok(R.size.y < L.size.y * 0.5 and view().encloses(R) and not R.intersects(b.get_global_rect().grow(-4)), "its box is small, on the screen, and not over the row itself: %s, the row %s" % [R, b.get_global_rect()])
			await shot("hover")
			await press(b.get_global_rect().get_center())
			await frames(10)
			ok(Vector2(m.cam.target.x, m.cam.target.z).distance_to(q.c.at) < 3.0, "a click on a row brings the view to him")
			await frames(20)
			await shot("shown")
			break
		i += 1
	var gone := L.rows().filter(func(q): return q.c.out and q.c.kind == "porter")
	if not gone.is_empty():                                   # (one who walks is found when his row is clicked)
		var at = CarriersNow.where(f, int(Towns.active), gone[0].c)
		L._show(gone[0].key)
		ok(at is Vector2 and Vector2(m.cam.target.x, m.cam.target.z).distance_to(at) < 3.0, "and to one who is on the road")
	var kept := L._box.get_children()                           # rows that say the same are not made anew
	Growth.speed = "fast"
	await frames(240)
	Growth.speed = "paused"
	var same := L._box.get_children().filter(func(b): return kept.has(b)).size()
	var R := L.rows()
	ok(same > 0 and range(R.size()).all(func(j): return L._box.get_child(j) == L._made.get("%s x%d" % [R[j].key, R[j].n])), "the rows are in their order")
	ok(same > 0 and same < R.size(), "the game goes on: %d of %d rows stayed as they were" % [same, L._box.get_child_count()])
	ok(L._box.get_child_count() == L.rows().size(), "and there is still a row for each")
	await _town_near()
	await click(await who_button())
	await frames(10)
	ok(not L.visible and not L.signs.visible, "its button takes the list away")
	await click(await who_button())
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


# ---------------------------------------------------------------- the dock's routes

func _DOCK() -> void:
	var tid := int(Towns.active)
	var mine := Routes.from_town(tid)
	print("Logistics: %d routes: %s" % [mine.size(), mine.map(func(r): return [r.id, r.good, r.boat, Routes.is_land(r)])])
	if QA.arg("days") != "":
		var want := {}
		for d in int(QA.arg("days")):
			await until(12.0)
			await until(5.9)
		for r in mine:
			want[int(r.id)] = Routes.lately(r)
			print("Logistics: route %d %s: %s, %s" % [r.id, r.good, r.get("log"), Routes.lately(r)])
			ok((r.get("log", []) as Array).size() <= int(Routes.cfg.log_days), ".four weeks at most are kept")
		ok(mine.any(func(r): return int(Routes.lately(r)[1]) > 0), "crates were brought")
	else:                                                     # (a picture without waiting for days)
		for r in mine:
			r["log"] = [[int(Records.today), 3, 41 + int(r.id)]]
	var box: Control = (ui.bar_items.gozzo as Control)
	await click(box)
	await frames(20)
	var C := f.picker_box.find_child("DockCard", true, false) as DockCard
	ok(C != null, "the dock card is open")
	if C == null:
		return
	if str(f.dock_tab) != "routes":
		for t in C.find_children("*", "Button", true, false):
			if str(t.name).to_lower().contains("routes"):
				await click(t)
				break
	await frames(20)
	for g in DockFacts.routes(f, tid):
		var row := C.list.get_node_or_null("Route_%d" % int(g.routes[0].id))
		ok(row != null and row.find_child("Did", true, false) != null, ".route to %s says its trips and crates: %d, %d" % [g.name, g.trips, g.brought])
	await shot("routes")
	if DockFacts.no_new(f, tid) != "":                          # (four is the most: one goes, so that there is room for a new one)
		f.end_route(Routes.from_town(tid)[-1])
		await frames(40)
	await click(C.under_list.get_node("RouteNew"))
	await frames(20)
	var N := C.over.find_child("NewRoute", true, false)
	ok(N != null, "New route is open")
	if N == null:
		return
	var P: Dictionary = f.route_pick
	print("Logistics: to %s, which is short of %s" % [f.town_names().get(int(P.to)), str(DockFacts.lacks(f, int(P.to)))])
	for b in N.find_children("RouteGood_*", "Button", true, false):
		var g := str(b.name).trim_prefix("RouteGood_")
		var l := b.find_child("Here", true, false) as Label
		var n := DockFacts.here_now(f, tid, g)
		ok((l == null) == (n < 0) and (l == null or l.text == TownBar.short(n)), ".%s: %s lie here" % [g, n])
	await shot("new")
	var L := N.find_child("RouteLacks", true, false)
	ok((L != null) == (not DockFacts.lacks(f, int(P.to)).is_empty()), "what the other town is short of stands there")
	if L != null:
		var b := L.get_child(1) as Button
		var g := str(b.name).trim_prefix("Lack_")
		await click(b)
		await frames(5)
		ok(str(f.route_pick.good) == g, "a click on %s takes it" % g)
		await shot("new-picked")


# ---------------------------------------------------------------- places that keep still

func _PICK() -> void:
	var tid := int(Towns.active)
	var s := {}
	for sv in f.services:
		if str(sv.kind) in ["store_house", "dockhouse"] and int(sv.get("town", 0)) == tid and not sv.has("site") and (s.is_empty() or StoreFacts.options(f, sv, "to").size() > 2):
			s = sv
	f.open_store_card(s)
	await frames(30)
	var C := f.picker_box.find_child("StoreCard", true, false) as StoreCard
	ok(C != null, "the store house's card is open")
	if C == null:
		return
	C.pick_on_map("to")
	for i in 200:
		await frames(1)
		if f.deliver_view.is_open():
			break
	var V = f.deliver_view
	ok(V.is_open(), "Deliver to is open on the map, %d places" % V.items.size())
	await frames(2)
	var at := {}
	for it in V.items:
		at[it.id] = it.tile.position
	await shot("map-1")
	await frames(90)
	var far := 0.0
	for it in V.items:
		far = maxf(far, (at[it.id] as Vector2).distance_to(it.tile.position))
	ok(far < 0.5, "after a second and a half no sign has moved (%.1f)" % far)
	var picked := 0
	for it in V.items:                                         # click three signs, each where it stood at the beginning
		if str(it.id) == "" or str(it.why) != "" or not it.seen or picked >= 3:
			continue
		var p: Vector2 = at[it.id] + it.size * 0.5
		await move(p)
		await press(p)
		await frames(20)
		ok(StoreFacts.picks(Towns.book(tid), "to", StoreFacts.name_of(s)).has(str(it.id)), "a click on the sign of %s takes that place" % it.id)
		picked += 1
	far = 0.0
	for it in V.items:
		far = maxf(far, (at[it.id] as Vector2).distance_to(it.tile.position))
	ok(far < 0.5, "and still none has moved (%.1f)" % far)
	await shot("map-2")
	StoreFacts.clear(f, s, "to")
	V.finish()
	await frames(30)
	# the card's own list
	C = f.picker_box.find_child("StoreCard", true, false) as StoreCard
	ok(C != null, "the card is back")
	for side in ["from", "to"]:
		C.beside({"what": "route", "side": side, "key": "*"})
		await frames(20)
		var names: Array = C.D[side].map(func(p): return p.name)
		print("Logistics: %s: %s" % [side, names])
		for i in names.size():
			var b := C.side.find_child("Only_%d" % i, true, false) as Button
			if b == null or i > 3:
				continue
			var y := b.global_position.y
			await click(b)
			await frames(15)
			ok(C.D[side].map(func(p): return p.name).slice(0, names.size()) == names, "%s: every row is where it was" % side)
			var o := C.side.find_child("Off_%d" % i, true, false) as Button
			ok(o != null and absf(o.global_position.y - y) < 1.0 and C.D[side][i].picked and StoreFacts.picks(Towns.book(tid), side, StoreFacts.name_of(s)).has(names[i]), "%s: a click on row %d picked that place, and its button stands where it stood" % [side, i])
		await shot("card-" + side)
		StoreFacts.clear(f, s, side)
