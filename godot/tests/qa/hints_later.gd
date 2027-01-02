extends "res://tests/qa/hints.gd"
## HELP1 v2 (3 Jan 2027): the four hints that never came up in a played new game: homes, far, steps, grow. A saved town of a few days is brought to each one's moment by the game's own rules; then nobody does anything until the
## hint comes (in a window). Is it the right one, does it point at the right thing, does a click on that thing open what the words speak of, and is it gone once the need is?
##   1. a town of five days:  tools/run/fresh_start.sh --old --freshdays=5 --pdsave=day5   (20 seconds). For far and steps Adam's own town on a hillside: claude/jobs/demo/saves/EFFORT1.save, with --land=manarola
##   2. xvfb-run -a -s "-screen 0 1600x900x24" godot --path godot --rendering-driver opengl3 --rendering-method gl_compatibility --resolution 1600x900 -- --play --plotdraw --askplots --hints --qasave=day5
##        --qa=res://tests/qa/hints_later.gd [--only=homes,nobody_free,grow; of EFFORT1 far,steps] [--out=<dir>] [--draw]
var tid := 0
var book: Dictionary


func run(m_) -> void:
	m = m_
	f = m.field
	ui = f.game_ui
	hv = ui.hint
	P = m.play("play_test")
	Play.ready()
	Play.cfg["autosave"] = false
	m.get_viewport().disable_3d = true
	await frames(10)
	m.sun_follows = false
	m._set_time(10.0)
	Growth.speed = "paused"
	tid = Towns.active
	book = Towns.book(tid)
	Hints.on = true
	Upgrades.auto = false                                       # (a run with --play has houses move up by themselves, main.gd)
	ok(Play.families(tid) > 3, "%d families" % Play.families(tid))
	var only := QA.arg("only", "homes,nobody_free,grow,far,steps").split(",")
	for what in only:
		print("Hints: ---- %s" % what)
		Hints.done = {}
		for H in Hints.cfg.hints:
			if str(H.id) != what and not (what == "nobody_free" and str(H.id) == "homes"):
				Hints.done[str(H.id)] = true
		Hints._slow = {}
		await call(what)
		f.close_picker()
		await P._in_key(KEY_ESCAPE)
		await P._in_key(KEY_ESCAPE)
	print("Hints: done, %d wrong" % fails)
	m.get_tree().quit(0)


## Waits for the hint `id`, looks at it, and returns the spot on the ground it shows now (null = it did not come).
func comes(id: String, near: Vector2) -> Variant:
	f.refresh(false)
	ui.update()
	await look(near, 70.0)
	await P._in_move(Vector2(800, 430))
	var up: bool = await wait_for(30.0)
	ok(up and hv.now == id, "%s comes: '%s'" % [id, Hints.words(hv.now, hv.N) if hv.now != "" else "nothing"])
	if not up or hv.now != id:
		print("Hints: needs %s" % str(Hints.needs(f, ui.goal_rows.rows, ui.bar_facts.get("homes", {})).get(id)))
		return null
	await judge()
	await snap(id)
	var A: Dictionary = hv.N.at
	return hv._mark if A.has("maps") else A.get("map")


func house_at(q) -> Variant:
	for h in f.plots.houses:
		if q is Vector2 and str(h.get("kind", "")) != "annex" and (h.m as Vector2).distance_to(q) < 0.5:
			return h
	return null


func set_work(h: Dictionary, use: String) -> void:
	var why: String = Uses.choose(f.plots.houses, h, use)
	if why != "":
		print("Hints: %s cannot be %s: %s" % [f.house_id(h), use, why])


func cutters() -> Array:
	return f.plots.houses.filter(func(h): return str(h.get("use", "home")) == "woodcutter" and int(h.get("town", 0)) == tid)


## Free places, no wood, and nobody who cuts any.
func homes() -> void:
	for h in cutters():
		set_work(h, "home")
	(book.stock as Dictionary)["wood"] = 0
	f.refresh(false)
	await hours(0.5)
	(book.stock as Dictionary)["wood"] = 0
	var H: Dictionary = f.bar_facts(tid).homes
	ok(not (H.get("need", {}) as Dictionary).is_empty() and not bool(H.waits), "homes wait for wood that nobody makes: %s" % str(H))
	var h0 = WhyGo.free_home(f, tid, "woodcutter")
	var at = await comes("homes", h0.m if h0 != null else Vector2(book.at))
	var h = house_at(at)
	ok(h != null and Uses.can(h, "woodcutter") == "", "the house it shows can take up that work")
	if h == null:
		return
	await P._in_click(hv._spot())
	await frames(4)
	ok(f.picker.visible and f.picked is Vector2 and (f.picked as Vector2).distance_to(at) < 0.5, "a click there opens that house")
	ok(await wait_for(8.0, "homesspot") and hv.step == "card", "and the next step shows where its work is chosen: %s %s" % [hv.now, hv.step])
	await snap("homes-card")
	await choose("woodcutter")
	await hours(0.2)
	ok(not await wait_for(6.0), "with a woodcutter it is over")
	ok(Hints.done.has("homes"), "and done")


func choose(use: String) -> void:
	await P._in_press("Work", f.picker_box)
	await frames(4)
	var fb := m.get_tree().root.find_child("Fn_" + use, true, false) as Control
	ok(fb != null and fb.is_visible_in_tree(), "the work '%s' is there to be chosen" % use)
	if fb != null:
		await P._in_click(fb.get_global_rect().get_center())
	await frames(3)
	await P._in_key(KEY_ESCAPE)
	f.close_picker()


## The same, and every family has some work already: a house whose work could be changed.
func nobody_free() -> void:
	for h in f.plots.houses:
		if str(h.get("kind", "")) == "annex" or int(h.get("town", 0)) != tid or int(Play.homes.get(Play.plot_id(h), 0)) <= 0 or not str(h.get("use", "home")) in ["home", "woodcutter"]:
			continue
		for use in ["fishing", "anchovy", "shellfish", "weaver", "quarry"]:
			if Trades.cfg.trades.has(use) and Uses.can(h, use) == "":
				set_work(h, use)
				break
	(book.stock as Dictionary)["wood"] = 0
	f.refresh(false)
	await hours(0.5)
	(book.stock as Dictionary)["wood"] = 0
	ok(WhyGo.free_home(f, tid, "woodcutter") == null, "nobody is free to cut wood")
	var at = await comes("homes", Vector2(book.at))
	var h = house_at(at)
	ok(h != null and Uses.can(h, "woodcutter") == "", "it shows a house whose work can be changed to that")


## Houses are ready, and the town has all they cost.
func grow() -> void:
	await hours(1.0)                                            # (who is ready is worked out afresh after loading)
	ok(not Upgrades.ready.is_empty(), "houses are ready to move up: %d" % Upgrades.ready.size())
	for g in ["wood", "stone", "lime"]:
		(book.stock as Dictionary)[g] = 20
	book.purse = 200
	f.refresh(false)
	var at = await comes("grow", Vector2(book.at))
	var h = house_at(at)
	ok(h != null and Upgrades.ready.has(f.house_id(h)), "it shows a house that is ready")
	if h == null:
		return
	await P._in_click(hv._spot())
	await frames(4)
	ok(f.picker.visible and f.picked is Vector2 and (f.picked as Vector2).distance_to(at) < 0.5, "a click there opens that house")
	await snap("grow-card")
	await P._in_key(KEY_ESCAPE)
	f.close_picker()
	for g in ["wood", "stone", "lime"]:
		(book.stock as Dictionary)[g] = 0
	f.refresh(false)
	Hints._slow = {}
	await frames(3)
	ok(not await wait_for(6.0), "the goods are gone: so is the hint")


## The only shrine stands at the far end of the lanes.
func far() -> void:
	book.purse = 500
	(book.stock as Dictionary)["stone"] = 50
	for s in f.services.filter(func(q): return str(q.kind) in ["shrine", "chapel", "church", "church_rustic"]):
		f.remove_service(s.at)
	var best = null
	for ln in f.plots.lines:
		for q in [ln.pts[0], ln.pts[-1]]:
			if best == null or (q as Vector2).distance_to(book.at) > (best as Vector2).distance_to(book.at):
				best = q
	var why := "x"
	for r in [3.0, 5.0, 7.0, 9.0]:
		for k in 12:
			if why != "":
				why = f.place_service("shrine", f.place_spot("shrine", best + Vector2.from_angle(TAU * k / 12.0) * r))
	ok(why == "", "a shrine stands %.0f m from the piazza %s" % [(best as Vector2).distance_to(book.at), why])
	f.refresh(false)
	await hours(0.5)
	var n := 0
	for fam in f.fams_by.get(tid, []):
		var e: Dictionary = fam.needs.get("faith", {})
		if not e.is_empty() and not bool(e.met) and not is_inf(float(e.effort)):
			n += 1
	ok(n > 0, "%d families have a way to it, but too long a one" % n)
	var at = await comes("far", Vector2(book.at))
	var h = house_at(at)
	ok(h != null and hv.N.get("pic") == "shrine", "it shows a house and names the shrine: '%s'" % (Hints.words(hv.now, hv.N) if hv.now != "" else ""))
	var said := str(WhyGo.need(f, tid, "faith").get("cause", ""))
	ok((said == "too_steep") == (hv.step == "steep"), "and gives the goal box's own reason: %s, %s" % [said, hv.step])
	if h != null:
		for fam in f.fams_by.get(tid, []):
			if str(fam.house) == f.house_id(h):
				var e: Dictionary = fam.needs.faith
				ok(not bool(e.met) and float(e.effort) > float(e.reach), "that family walks %d, %d is the most" % [int(e.effort), int(e.reach)])
				break


## A cart shed is built, and goods go over steps.
func steps() -> void:
	book.purse = 900
	for g in ["wood", "stone", "timber", "planks"]:
		(book.stock as Dictionary)[g] = 90
	var why := "x"
	for r in [12.0, 16.0, 20.0, 26.0, 32.0, 40.0]:
		for k in 16:
			if why != "":
				why = f.place_service("cart_shed", f.place_spot("cart_shed", Vector2(book.at) + Vector2.from_angle(TAU * k / 16.0) * r))
	ok(why == "" and f.town_has_carts(tid), "a cart shed stands %s" % why)
	f.refresh(false)
	await hours(3.0)
	var t := Time.get_ticks_usec()
	var S: Dictionary = Hints._steps(f, tid)
	print("Hints: looking for steps took %.2f ms: %s" % [(Time.get_ticks_usec() - t) / 1000.0, str(S)])
	ok(not S.is_empty(), "there are steps on a way that goods take")
	if S.is_empty():
		return
	var at = await comes("steps", S.at.maps[0][0])
	ok(at is Vector2 and Hints._step_at(f, at) != null, "it shows steps")
	hv.away()
	ok(not await wait_for(5.0), "clicked away, it does not come back")
