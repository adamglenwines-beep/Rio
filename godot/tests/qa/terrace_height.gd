extends "res://tests/qa/terrace_build.gd"
## TH1 (29 Dec 2026): the height of a terrace, all with real clicks: a new wall as a plan at each height, dropped, drawn again, built; one that stands made higher and lower,
## planted; refused with the reason; two above each other; a game saved with a plan up and while a wall is being made higher, loaded, and a new game.
##   --play --plotdraw --askplots --qa=res://tests/qa/terrace_height.gd [--do=new,again,no,two,vines,stairs,time,save,delete] [--out=DIR] [--nopics]
## `three` and `beside` are the pictures (the PC renderer). `save` goes last: it loads a game. Lines begin with "Tool"; the last says how many were not right.
static var _after := {}


func run(main) -> void:
	spot = Vector2(84, 20)                                     # (steep enough for every height)
	if not _after.is_empty():                                  # the game that was saved is loaded: this script was started again
		m = main
		f = m.field
		P = m.play("play_test")
		out = QA.arg("out", "")
		bad = int(_after.bad)
		await _frames(5)
		m._set_time(10.5)
		await _loaded()
		return
	Fertility.everywhere = true
	m = main
	f = m.field
	Growth.speed = "slow"
	Play.ready()
	Play.cfg["autosave"] = false
	Play.cfg.arrivals.first_families = 400
	P = m.play("play_test")
	out = QA.arg("out", "")
	if QA.arg("spot") != "":
		spot = Vector2(float(QA.arg("spot").split(",")[0]), float(QA.arg("spot").split(",")[1]))
	await _frames(5)
	m.sun_follows = false
	m._set_time(10.5)
	for what in QA.arg("do", "new,again,no,two,vines,stairs,time,save").split(","):
		print("Tool: ---- ", what)
		await call("_do_" + what)
		if not _after.is_empty():
			return
	_done()


func _done() -> void:
	_after = {}
	print("Tool: heights: %s" % ("PASS" if bad == 0 else "%d NOT RIGHT" % bad))
	m.get_tree().quit(0 if bad == 0 else 1)


func T() -> TerraceTool:
	return f.terraces()


## Two clicks and nothing more: the plan.
func _drawn(K, a: float, b: float) -> void:
	await P._in_click(P._in_at(_on(K, a)))
	await P._in_move(P._in_at(_on(K, b)))
	await P._in_click(P._in_at(_on(K, b)))
	await _frames(5)                                            # (the other heights are looked at one in each picture)


func _begin(stone := 900) -> int:
	for i in 1500:                                             # (the drawing of the terraces gets ready some seconds after the game opens)
		if f.terrace_view._set_up:
			break
		await _frames(1)
	_quick(true)
	await _town([])
	_stock(stone)
	await _tool("terrace")
	await _cam(spot, 60, -60, 70)
	return Terraces.snap(spot).K


func _stands_() -> Dictionary:
	return Terraces.walls[-1] if not Terraces.walls.is_empty() else {}


func _laid_to(w: Dictionary, share: float) -> void:
	await super(w, share)
	check(absf(float(w.built) - TerraceWork.raised(w)) < 0.05 and float(w.built) > share - 0.2, "%.2f of its ground is raised at %.2f" % [w.built, share])


# ---- a new wall: a plan first, every height looked at, dropped, drawn again, built with the hammer and with Enter
func _do_new() -> void:
	var K: int = await _begin()
	var p := _flat_at_(K, 0.0, 0.3)
	var bare := PlotField.height(p.x, p.y)
	await _drawn(K, -12.0, 12.0)
	var up: bool = T().plans.up
	check(up and Terraces.walls.is_empty() and _stock() == 900, "the second click makes a plan, and nothing is built or paid")
	check(absf(T().plans.high - 2.4) < 0.01, "the normal height is chosen at first")
	var had := []
	for i in Terraces.heights().size():
		check(await P._in_press("Terrace_high_%d" % i), "the button of height %d is there" % i)
		var L: Dictionary = T().plans.look(T().plans.high)
		had.append([T().plans.high, L.stone, roundi(L.area), L.why])
		check(absf(T().plans.high - float(Terraces.heights()[i])) < 0.01 and str(L.why) == "", "%s m is chosen: %d stone, %d m2 (%s)" % [T().plans.high, L.stone, L.area, f.note])
		await _shot("new_%d" % i)
	check(had[0][1] < had[2][1] and had[0][2] < had[1][2] and had[1][2] < had[2][2], "higher takes more and gives more ground: %s" % [had])
	check(Terraces.walls.is_empty() and absf(PlotField.height(p.x, p.y) - bare) < 0.001, "the hill is as it was all the while")
	var at: Vector2 = (f.game_ui.find_child("Terrace_build", true, false) as Control).get_global_rect().get_center()
	await _cam(spot, 100, -45, 70)
	var then: Vector2 = (f.game_ui.find_child("Terrace_build", true, false) as Control).get_global_rect().get_center()
	check(T().plans.up and at.distance_to(then) > 5.0, "the plan stays while the view turns, and its buttons go with it")
	await _cam(spot, 60, -60, 70)
	await P._in_key(KEY_ESCAPE)
	check(not T().plans.up and f.tool == "terrace" and Terraces.walls.is_empty(), "Esc drops it, and the tool stays")
	await _drawn(K, -12.0, 12.0)
	check(absf(T().plans.high - float(Terraces.heights()[-1])) < 0.01, "the height he chose last is kept for the next wall (%s, wanted %s, %s)" % [T().plans.high, T().want(), T().fits(_on(K, -12.0))[0].high])
	await P._in_press("Terrace_drop")
	check(not T().plans.up and Terraces.walls.is_empty(), "its cross drops it too")
	await _drawn(K, -12.0, 12.0)
	await P._in_key(KEY_BACKSPACE)
	check(not T().plans.up and T().drawing(), "Backspace goes back to drawing its length")
	await P._in_click(P._in_at(_on(K, 8.0)))
	await _frames(3)
	check(T().plans.up, "a click makes it a plan again")
	await P._in_key(KEY_ESCAPE)
	for i in Terraces.heights().size():
		await _drawn(K, -12.0, 12.0)
		await P._in_press("Terrace_high_%d" % i)
		var stone := int(T().plans.look(T().plans.high).stone)
		var area_ := roundi(T().plans.look(T().plans.high).area)
		if i == 1:
			await P._in_key(KEY_ENTER)
		else:
			await P._in_press("Terrace_build")
		check(Terraces.walls.size() == 1 and _stock() == 900 - stone, "built at %s m for %d stone: %s" % [Terraces.heights()[i], stone, T().said])
		await _finish_walls()
		var w := _stands_()
		check(absf(Terraces.high_of(w) - float(Terraces.heights()[i])) < 0.01 and absi(roundi(Terraces.area(w)) - area_) <= 1, "it stands %s m high with %d m2, as the plan said (%d)" % [Terraces.high_of(w), Terraces.area(w), area_])
		var q := _on(K, 0.0)
		q += Terraces.grad(0, q).normalized() * 0.9
		check(absf(PlotField.height(q.x, q.y) - Terraces.top_of(w)) < 0.12, "the ground behind it is %.2f m, its top %.2f" % [PlotField.height(q.x, q.y), Terraces.top_of(w)])
		await _ctrl(KEY_Z)
		await _frames(3)
		check(Terraces.walls.is_empty() and _stock() == 900 and absf(PlotField.height(p.x, p.y) - bare) < 0.001, "Ctrl+Z takes it back")


# ---- DEMO-TERR2: the Terraces tool's own Delete button, then a click on the wall
func _do_delete() -> void:
	var K: int = await _begin()
	await P._in_press("Terrace_Olives")
	await _wall(K, -14.0, 14.0)
	await _finish_walls()
	var w := _stands_()
	check(not w.is_empty(), "a wall stands")
	check(await P._in_press("Terrace_Delete") and f.tool == "delete", "the Terraces tool has a Delete button, and it picks the delete tool")
	await P._in_click(P._in_at(_flat_at_(K, 0.0)))
	await _frames(5)
	check(_stands_().is_empty(), "a click on the wall deletes it (%s)" % f.note)


# ---- one that stands: higher, lower, Ctrl+Z, planted with olives
func _do_again() -> void:
	var K: int = await _begin()
	await P._in_press("Terrace_Olives")
	await _wall(K, -14.0, 14.0)
	await _finish_walls()
	var w := _stands_()
	var id := int(w.id)
	var paid := int(w.paid)
	var trees := Terraces.rows(w).size()
	var stock := _stock()
	check(await P._in_press("Terrace_Height") and T().reshape, "the button Height is chosen")
	await P._in_click(P._in_at(_flat_at_(K, 0.0)))
	await _frames(5)
	check(T().plans.up and is_same(T().plans.old, w) and absf(T().plans.high - 2.4) < 0.01, "a click on the terrace makes it a plan (%s)" % f.note)
	check((f.game_ui.find_child("Terrace_build", true, false) as Button).disabled, "nothing to build while its own height is chosen")
	await _shot("again_same")
	await P._in_press("Terrace_high_2")
	var L: Dictionary = T().plans.look(3.2)
	print("Tool: higher: ", f.note)
	await _shot("again_higher")
	check(int(L.stone) == Terraces.stone_for(w.len - 6.0, 3.2) - Terraces.stone_for(w.len - 6.0, 2.4), "higher costs only the stone more: %d" % int(L.stone))
	await P._in_press("Terrace_build")
	check(Terraces.walls.size() == 2 and _stock() == stock - int(L.stone) and Terraces.is_crop(str(Terraces.wall(id).crop)), "begun, and the old one goes on: %s" % T().said)
	var n := Terraces.new_of(Terraces.wall(id))
	print("Tool: card: ", str(T().card(n)[1]).replace("\n", " / "))
	for k in 3:
		await _laid_to(n, [0.25, 0.5, 0.8][k])
		await _shot("again_at_%d" % (k + 1))
	var both := f.trees._own_batches.values().reduce(func(a, b): return a + b.at.size(), 0) as int
	check(both > 0, "its olive trees stand meanwhile (%d)" % both)
	await _finish_walls()
	w = Terraces.wall(id)
	check(Terraces.walls.size() == 1 and absf(Terraces.high_of(w) - 3.2) < 0.01 and int(w.paid) == paid + int(L.stone) and str(w.crop) == "olives", "higher now, with its number and its olives: %s" % T().said)
	check(Terraces.rows(w).size() >= trees, "%d trees, there were %d" % [Terraces.rows(w).size(), trees])
	await _shot("again_done")
	await _ctrl(KEY_Z)
	await _frames(3)
	w = Terraces.wall(id)
	check(absf(Terraces.high_of(w) - 2.4) < 0.01 and _stock() == stock, "Ctrl+Z: as it was (%d stone): %s" % [_stock(), T().said])
	# lower
	if not T().reshape:
		await P._in_press("Terrace_Height")
	await P._in_click(P._in_at(_flat_at_(K, 0.0)))
	await _frames(5)
	await P._in_press("Terrace_high_0")
	L = T().plans.look(1.6)
	print("Tool: lower: ", f.note)
	await _shot("again_lower")
	check(int(L.stone) == 0 and int(L.back) > 0 and (int(L.trees) == 0 or f.note.contains("Lost")), "lower: %d stone back, %d trees go, and he is told" % [L.back, L.trees])
	await P._in_press("Terrace_build")
	check(Terraces.walls.size() == 2 and _stock() == stock, "the stone comes when it is done: %s" % T().said)
	n = Terraces.new_of(Terraces.wall(id))
	await _laid_to(n, 0.5)
	await _shot("again_lower_at")
	await _finish_walls()
	w = Terraces.wall(id)
	check(absf(Terraces.high_of(w) - 1.6) < 0.01 and _stock() == stock + int(L.back) and Terraces.rows(w).size() == trees - int(L.trees), "lower now: %d stone, %d trees: %s" % [_stock(), Terraces.rows(w).size(), T().said])
	await _shot("again_lower_done")
	await _ctrl(KEY_Z)
	await _frames(3)
	check(absf(Terraces.high_of(Terraces.wall(id)) - 2.4) < 0.01 and _stock() == stock, "Ctrl+Z: as it was (%d stone)" % _stock())
	# called off half way
	await P._in_press("Terrace_Height") if not T().reshape else null
	await P._in_click(P._in_at(_flat_at_(K, 0.0)))
	await _frames(5)
	await P._in_press("Terrace_high_2")
	await P._in_press("Terrace_build")
	await _laid_to(Terraces.new_of(Terraces.wall(id)), 0.6)
	await P._in_click(P._in_at(_flat_at_(K, 0.0)))
	check(not T().plans.up and str(T().said) != "", "being built it cannot be changed again: %s" % T().said)
	await _ctrl(KEY_Z)
	await _frames(3)
	f.terrace_view.all_now()
	check(Terraces.walls.size() == 1 and _stock() == stock and str(Terraces.wall(id).crop) == "olives", "Ctrl+Z half way: the old one is whole again")


# ---- refused, with the reason
func _do_no() -> void:
	var K: int = await _begin()
	await _wall(K, -14.0, 14.0)
	await _finish_walls()
	await _wall(K + 1, -10.0, 10.0)
	await _finish_walls()
	check(Terraces.walls.size() == 2, "two terraces, one above the other")
	await P._in_press("Terrace_Height")
	await P._in_click(P._in_at(_flat_at_(K, 0.0, 0.3)))
	await _frames(6)
	check(T().plans.up and float(T().plans.old.K) == K, "the lower one is a plan")
	var b := f.game_ui.find_child("Terrace_high_2", true, false) as Button
	check(b.disabled and "terrace above" in b.tooltip_text, "3.2 m is grey: %s" % b.tooltip_text.replace("\n", " "))
	await P._in_press("Terrace_high_2")
	check(absf(T().plans.high - 2.4) < 0.01, "and a click on it does nothing")
	await _shot("no_above")
	await P._in_press("Terrace_high_0")
	await P._in_press("Terrace_build")
	await _finish_walls()
	check(absf(Terraces.high_of(Terraces.walls.filter(func(w): return w.K == K)[0]) - 1.6) < 0.01, "lower it can be: %s" % T().said)
	# a lane on it
	for w in Terraces.walls.duplicate():
		if w.K != K:
			T().pull_down(w)
	var lane := [_flat_at_(K, 2.0, 0.35), _flat_at_(K, 6.0, 0.35), _flat_at_(K, 10.0, 0.35)]
	f.plots.add_path(lane, false)
	f.refresh()
	f.finish_steps()
	await _tool("terrace")
	await _cam(spot, 60, -60, 70)
	if not T().reshape:
		await P._in_press("Terrace_Height")
	await P._in_click(P._in_at(_flat_at_(K, -8.0, 0.3)))
	await _frames(5)
	check(not T().plans.up and "stands on it" in T().said, "with a lane on it: %s" % T().said)
	# no terrace there
	if not T().reshape:
		await P._in_press("Terrace_Height")
	await P._in_click(P._in_at(_flat_at_(K + 3, 0.0)))
	check(not T().plans.up and T().reshape, "a click on the bare hill: %s" % T().said)
	await P._in_key(KEY_ESCAPE)
	check(f.tool == "terrace" and not T().reshape, "Esc puts Height away, the tool stays")


# ---- two above each other, of different heights, on the first try with clicks; the upper one drawn on the top of the lower
func _do_two() -> void:
	var K: int = await _begin()
	await _drawn(K, -14.0, 14.0)
	await P._in_press("Terrace_high_2")
	await P._in_press("Terrace_build")
	await _finish_walls()
	var first := _stands_()
	var line := Terraces.snap(_flat_at_(K, 0.0), Terraces.line_no(Terraces.top_of(first)))
	check(not line.is_empty(), "a height line runs where the flat of a 3.2 m wall ends")
	if line.is_empty():
		return
	var a := Terraces.run(line, false, 9.0)[-1]
	var b := Terraces.run(line, true, 9.0)[-1]
	await P._in_click(P._in_at(a))
	await P._in_click(P._in_at(b))
	await _frames(5)
	check(T().plans.up, "one above it begins there: %s %s" % [T().said, f.note])
	await P._in_press("Terrace_high_0")
	await P._in_press("Terrace_build")
	await _finish_walls()
	check(Terraces.walls.size() == 2 and Terraces.foot_of(_stands_()) >= Terraces.top_of(first) - 0.01, "two, 3.2 and 1.6 m: %s" % T().said)
	await P._in_key(KEY_ESCAPE)
	_bare(true)
	await _cam(spot, 78, -24, 34)
	await _shot("two")
	_bare(false)


# ---- vines: they stand on the ground as it goes up under them
func _do_vines() -> void:
	var K: int = await _begin()
	await P._in_press("Terrace_Vines")
	await _wall(K, -14.0, 14.0)
	await _finish_walls()
	var id := int(_stands_().id)
	await P._in_press("Terrace_Height")
	await P._in_click(P._in_at(_flat_at_(K, 0.0)))
	await _frames(5)
	await P._in_press("Terrace_high_2")
	await P._in_press("Terrace_build")
	f.terrace_view.all_now()
	var W: TerraceWalls = f.terrace_view.walls[int(_stands_().isle)]
	for share in [0.0, 0.5]:
		if share > 0.0:
			await _laid_to(_stands_(), share)
		var n := 0
		var off := 0.0
		for key in W.own[id].vines:
			var V: Dictionary = W.own[id].vines[key]
			for i in V.xf.size():
				n += 1
				off = maxf(off, absf((V.xf[i] as Transform3D).origin.y + 0.03 - PlotField.height(V.at[i].x, V.at[i].y)))
		check(n > 10 and off < 0.12, "%d vines at %.1f, at most %.2f m off the ground" % [n, share, off])
	await _shot("vines_half")
	await _finish_walls()
	check(str(Terraces.wall(id).crop) == "vines" and not (W.own[id].vines as Dictionary).is_empty(), "and they grow on it: %s" % T().said)


# ---- his own stairs at the edge of a terrace go up with it
func _do_stairs() -> void:
	var K: int = await _begin()
	await _wall(K, -14.0, 14.0)
	await _finish_walls()
	f.stairs().patience_ms = 1000.0
	f.set_tool("logistics")
	await _frames(3)
	await P._in_press("Logistics_stairs")
	await _cam(spot, 60, -50, 30)
	var foot := _on(K, 0.0)
	await _stairs_click(P, foot + Terraces.grad(0, foot).normalized() * 0.3)
	var list: Array = f.stairs().on_ground()
	check(list.size() == 1, "his stairs at the terrace: %d (%s)" % [list.size(), f.note])
	if list.is_empty():
		return
	print("Tool: his stairs: up to %.2f m, the terrace is %.2f" % [float(list[0].y), Terraces.top_of(_stands_())])
	await _tool("terrace")
	await _cam(spot, 60, -60, 70)
	await P._in_press("Terrace_Height")
	await P._in_click(P._in_at(_flat_at_(K, -6.0)))
	await _frames(5)
	check(T().plans.up, "the terrace is a plan: %s" % T().said)
	await P._in_press("Terrace_high_2")
	await P._in_press("Terrace_build")
	await _laid_to(_stands_(), 0.5)
	await _shot("stairs_half")
	await _finish_walls()
	f.finish_steps()
	list = f.stairs().on_ground()
	check(list.size() == 1 and absf(float(list[0].y) - Terraces.top_of(_stands_())) < 0.1, "they go up with it: %s, the terrace is %.2f" % [list.map(func(F): return snappedf(F.y, 0.01)), Terraces.top_of(_stands_())])
	await P._in_key(KEY_ESCAPE)
	_bare(true)
	await _cam(_on(K, 0.0), 78, -24, 24)
	await _shot("stairs_done")
	_bare(false)


# ---- what the clicks and the pictures cost
func _do_time() -> void:
	var K: int = await _begin()
	var worst := {}
	for i in 5:
		await P._in_click(P._in_at(_on(K, -12.0 - i)))
		await P._in_move(P._in_at(_on(K, 12.0)))
		var t := Time.get_ticks_usec()
		T().finish()
		worst["second click"] = worst.get("second click", []) + [(Time.get_ticks_usec() - t) / 1000.0]
		for k in Terraces.heights().size():
			t = Time.get_ticks_usec()
			T().plans.look(Terraces.heights()[k])
			worst["another height"] = worst.get("another height", []) + [(Time.get_ticks_usec() - t) / 1000.0]
			t = Time.get_ticks_usec()
			T().plans.choose(Terraces.heights()[k])
			worst["choose"] = worst.get("choose", []) + [(Time.get_ticks_usec() - t) / 1000.0]
		t = Time.get_ticks_usec()
		f._draw_preview()
		worst["a move of the mouse"] = worst.get("a move of the mouse", []) + [(Time.get_ticks_usec() - t) / 1000.0]
		t = Time.get_ticks_usec()
		T().plans.build()
		worst["hammer"] = worst.get("hammer", []) + [(Time.get_ticks_usec() - t) / 1000.0]
		await _frames(2)
		T().take_back()
		await _frames(2)
	for k in worst:
		var l: Array = worst[k]
		l.sort()
		print("Tool: time: %s: %.1f ms, at most %.1f" % [k, l[l.size() / 2], l[-1]])


# ---- saved with a plan up and while one is made higher; loaded; a new game
func _do_save() -> void:
	var K: int = await _begin()
	await _wall(K, -14.0, 14.0)
	await _finish_walls()
	var w := _stands_()
	await P._in_press("Terrace_Height")
	await P._in_click(P._in_at(_flat_at_(K, 0.0)))
	await _frames(4)
	await P._in_press("Terrace_high_2")
	await P._in_press("Terrace_build")
	var n := Terraces.new_of(w)
	await _laid_to(n, 0.5)
	await P._in_press("Terrace_Height") if T().reshape else null
	await _drawn(K + 2, -10.0, 10.0)
	check(T().plans.up, "a plan is up as he saves")
	var ys := []
	for s in [-10.0, 0.0, 10.0]:
		var q := _flat_at_(K, s)
		ys.append(snappedf(PlotField.height(q.x, q.y), 0.01))
	f.save_game("terrace-height")
	_after = {"bad": bad, "K": K, "ys": ys, "built": float(n.built)}
	f.load_game("terrace-height")


func _loaded() -> void:
	_quick(true)
	var K: int = _after.K
	check(not T().plans.up and Terraces.walls.size() == 2, "loaded: no plan, the terrace and the one that takes its place (%d walls)" % Terraces.walls.size())
	var n := _stands_()
	check(not Terraces.old_of(n).is_empty() and Terraces.under_way(n) and float(n.built) >= float(_after.built) - 0.01, "it goes on being made higher (%.2f of it, %.2f when he saved)" % [n.built, _after.built])
	var k := 0
	for s in [-10.0, 0.0, 10.0]:
		var q := _flat_at_(K, s)
		check(absf(PlotField.height(q.x, q.y) - float(_after.ys[k])) < 0.35, "the ground there: %.2f, it was %.2f" % [PlotField.height(q.x, q.y), _after.ys[k]])
		k += 1
	await _finish_walls()
	check(Terraces.walls.size() == 1 and absf(Terraces.high_of(Terraces.walls[0]) - 3.2) < 0.01, "finished after the load: %s" % T().said)
	await _tool("terrace")
	await _cam(spot, 60, -60, 70)
	await _drawn(K + 2, -10.0, 10.0)
	check(T().plans.up, "a plan")
	f.new_game()
	await _frames(4)
	var p := _on(K, 0.0)
	print("Tool: new game: ", [T().plans.up, Terraces.walls.size(), f.game_ui.find_child("Terrace_build", true, false)])
	check(not T().plans.up and Terraces.walls.is_empty() and f.game_ui.find_child("Terrace_build", true, false) == null, "a new game: no plan, no walls, no buttons")
	check(absf(PlotField.height(p.x, p.y) - PlotField.bare_height(p.x, p.y)) < 0.001, "and the hill is bare")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SaveGame.path("terrace-height")))
	_done()


# ---- pictures: the three heights in the same place, as a plan and built, from his usual height and close by
const NEAR := [Vector2(2, 0), 78.0, -24.0, 34.0]
const USUAL := [Vector2(-4, 4), 60.0, -40.0, 85.0]

func _do_three() -> void:
	var K: int = await _begin()
	await P._in_press("Terrace_Vines")
	for i in Terraces.heights().size():
		await _tool("terrace")
		await _cam(spot, 60, -60, 70)
		await _drawn(K, -14.0, 14.0)
		await P._in_press("Terrace_high_%d" % i)
		for v in [["usual", USUAL], ["near", NEAR]]:
			await _cam(spot + v[1][0], v[1][1], v[1][2], v[1][3])
			await _shot("plan_%s_%d" % [v[0], i])
		await _cam(spot, 60, -60, 70)
		await P._in_press("Terrace_build")
		await _finish_walls()
		await P._in_key(KEY_ESCAPE)
		_bare(true)
		for v in [["usual", USUAL], ["near", NEAR]]:
			await _cam(spot + v[1][0], v[1][1], v[1][2], v[1][3])
			await _shot("built_%s_%d" % [v[0], i])
		_bare(false)
		T().pull_down(_stands_())
		await _frames(3)


# ---- one made higher, beside what it was, and half way
func _do_beside() -> void:
	var K: int = await _begin()
	await P._in_press("Terrace_Olives")
	await _wall(K, -14.0, 14.0)
	await _finish_walls()
	var views := func(tag: String) -> void:
		_bare(true)
		for v in [["usual", USUAL], ["near", NEAR]]:
			await _cam(spot + v[1][0], v[1][1], v[1][2], v[1][3])
			await _shot("%s_%s" % [tag, v[0]])
		_bare(false)
	await P._in_key(KEY_ESCAPE)                                # (the wash of what grows where goes with the tool)
	check(f.tool == "select", "Esc puts the tool away")
	await _frames(90)
	await views.call("old")
	await _tool("terrace")
	await _cam(spot, 60, -60, 70)
	for i in [2, 0]:
		await P._in_press("Terrace_Height") if not T().reshape else null
		await P._in_click(P._in_at(_flat_at_(K, 0.0)))
		await _frames(5)
		await P._in_press("Terrace_high_%d" % i)
		await _cam(spot + NEAR[0], NEAR[1], NEAR[2], NEAR[3])
		await _shot("ask_%d" % i)
		await _cam(spot, 60, -60, 70)
		await P._in_press("Terrace_build")
		await _laid_to(_stands_(), 0.5)
		await views.call("half_%d" % i)
		await _cam(spot, 60, -60, 70)
		await _finish_walls()
		await views.call("new_%d" % i)
		await _cam(spot, 60, -60, 70)
		await _ctrl(KEY_Z)
		await _frames(4)
