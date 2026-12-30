extends "res://tests/qa/terrace_tool.gd"
## K7, step 3 (26 Dec 2026): what grows on the terraces the player builds, and who lives of it. Lines begin with "Crops".
##   --play --plotdraw --askplots --qa=res://tests/qa/terrace_crops.gd --do=growers,town,look --out=DIR
## growers = a town with the island's own vines, lemons and olives taken away: a family of each kind lives of a terrace drawn with real clicks; then it is
## replanted and pulled down under them. (Where the trees stand: tests/terrace_crops_test.gd.) town = pictures of that town. look = pictures of terraces alone.
var bad := 0

func check(cond: bool, what: String) -> void:
	print("Crops: %s %s" % ["ok  " if cond else "FAIL", what])
	bad += int(not cond)


func run(main) -> void:
	print("Crops: begins")
	Fertility.everywhere = true                                # (O13: every crop grows everywhere for this test)
	await super.run(main)


## The island as it will be without its own terraces' crops: nobody can live of those.
func _none_of_its_own() -> void:
	for s in Island.isles:
		s.cfg.resources = (s.cfg.resources as Array).filter(func(r): return not Terraces.is_crop(str(r.kind)))


func _crop(name: String) -> void:
	await _tool("terrace")
	await P._in_press("Terrace_" + name)
	await _frames(2)
	check(Terraces.crop_of(f.terraces().crop).name == name, "the button %s is chosen" % name)


func _growers() -> Dictionary:
	var out := {}
	for h in f.plots.houses:
		if h.kind != "annex" and Trades.planted(str(h.get("use", "home"))):
			out[str(h.use)] = h
	return out


func _put(kind: String) -> bool:
	var mid := Vector2(86, -44)
	for r in range(6, 60, 2):
		for k in 24:
			var q: Vector2 = f.place_spot(kind, mid + Vector2.from_angle(TAU * k / 24.0) * r) if f.faces_lane(kind) else mid + Vector2.from_angle(TAU * k / 24.0) * r
			if f.place_service(kind, q, false, true) == "" and f.place_service(kind, q) == "":
				return true
	return false


func _make_town() -> Dictionary:
	_quick(true)
	spot = Vector2(84, 20)
	await _town([SHORE])
	Towns.book(0).stock["stone"] = 900
	for li in 1:
		var long: float = f.plots.lines[li].cum[-1]
		for side in [1.0, -1.0]:
			var a := 4.0
			while a < long - 14.0:
				_draw_quick(_along(li, a, minf(a + 26.0, long - 2.0), side))
				await _frames(1)
				a += 28.0
	f.zd_approve_all()
	f.finish_steps()
	await _until_homes(10)
	print("Crops: %d homes" % _homes().size())
	var near := []
	for h in f.plots.houses:
		if _homes().has(f.house_id(h)):
			near.append(h)
	near.sort_custom(func(a, b): return (a.m as Vector2).distance_to(spot) < (b.m as Vector2).distance_to(spot))
	return {"near": near}


func _walls3() -> void:
	var K: int = Terraces.snap(spot).K
	await _cam(spot, 60, -70, 80)
	var r := 0
	for name in ["Lemons", "Vines", "Olives"]:
		await _crop(name)
		await _wall(K + r, -15.0, 19.0)
		r += 1
	print("Crops: walls %s" % str(Terraces.walls.map(func(w): return [w.crop, roundi(w.len), roundi(Terraces.area(w)), Terraces.deep_of(w).map(func(d): return snappedf(d, 0.1)), Terraces.rows(w).size()])))


func _day(n := 1.0) -> Dictionary:
	await _days(n)
	return f.trade_by[0]


func _made(w: Dictionary, good: String) -> int:
	return (w.makers as Array).filter(func(q): return str(q.good) == good).reduce(func(s, q): return s + int(q.made), 0)


func _why(w: Dictionary, use: String) -> String:
	var h = _growers().get(use)
	for y in w.why:
		if h != null and str(y.get("id", "")) == f.house_id(h) and not bool(y.get("soft", false)):
			return str(y.words)
	return ""


func _tab(use: String) -> String:
	for l in f.card_tabs(_growers()[use]).function:
		if str(l.label) == "Idle":
			return str(l.words)
	return ""


func _do_growers() -> void:
	_none_of_its_own()
	var T := await _make_town()
	var uses := ["lemon_grower", "winemaker", "olive_grower"]
	for u in uses:
		var why := Uses.can(T.near[0], u)
		check(why.contains("Terraces tool"), "before: no %s: %s" % [u, why])
	await _walls3()
	for i in 3:                                                # (the houses are made anew when the town is worked out)
		T.near[i] = f.plots.houses.filter(func(h) -> bool: return h.kind != "annex" and (h.m as Vector2).distance_to(T.near[i].m) < 0.1)[0]
		check(Uses.can(T.near[i], uses[i]) == "", "now a house can be a %s (%s)" % [uses[i], Uses.can(T.near[i], uses[i])])
		f.picked = T.near[i].m
		f.choose_function(uses[i])
		f.finish_steps()
	var press_why: String = f.presses().make(T.near[3])          # O2: the press is a house
	check(press_why == "", "a house becomes the olive press: %s" % press_why)
	for k in ["lemon_stall", "osteria", "oil_stall"]:
		check(_put(k) or k == "oil_stall", "a place for the %s" % k)
	f.refresh()
	f.finish_steps()
	# ---- GROW1: they grow first, and everything that speaks of a harvest says so
	var w := await _day()
	for e in [["lemons", "lemon_grower", 0], ["wine", "winemaker", 1], ["oil", "olive_grower", 2]]:
		check(_made(w, e[0]) == 0 and not (w.idle as Dictionary).has(e[1]), "young: no %s made, and he does not stand idle" % e[0])
		var tab: Array = f.card_tabs(_growers()[e[1]]).function
		check(tab.any(func(l) -> bool: return l.has("growth")) and _tab(e[1]) == "", "young: the %s's card shows how far they are: %s" % [e[1], str(tab.map(func(l): return l.get("words", "")))])
		check(f.terraces().waiting(Terraces.walls[e[2]]) == 1, "young: his terrace knows who waits for it: %s" % f.terraces().card(Terraces.walls[e[2]])[1])
		print("Crops: young: production says: ", ProdFacts.growing([0], e[0]))
	check(f.gatherers(0).is_empty(), "young: nobody goes to pick")
	print("Crops: young: the goal card says: %s | %s" % [f.terraces_next(), str(GoalBox._after(f))])
	check(f.terraces_next().contains("sunrise"), "young: the goal card says how long")
	load("res://tests/qa/qa.gd").grown(f)
	w = await _day(4.0)
	for e in [["lemons", 0], ["wine", 1], ["oil", 2]]:
		check(_made(w, e[0]) > 0, "%s made in a day: %d; %s" % [e[0], _made(w, e[0]), str(w.goods.get(e[0]))])
	_vines()
	for wl in Terraces.walls:
		print("Crops: card: ", f.terraces().card(wl)[1])
		check(f.terraces().workers(wl) == 1, "one family works on the %s" % wl.crop)
	# where the lemon grower picks
	var g: Array = f.gatherers(0)
	print("Crops: pickers %s" % str(g))
	check(g.size() == 1 and Terraces.wall_at(g[0].spot).get("crop", "") == "lemons", "he picks on the terrace with the lemons")
	if g.size() == 1:
		var trees: Array = Terraces.rows(Terraces.walls[0]).map(func(t): return (t.at as Vector2).distance_to(g[0].spot))
		check(trees.min() > 0.6, "and stands beside a tree, not in it (%.1f m)" % trees.min())
		var way: PackedVector2Array = f.track_way(g[0].home, g[0].spot)
		var climb := 0.0
		for i in way.size() - 1:
			var n := ceili(way[i].distance_to(way[i + 1]) / 0.3)
			for j in n:
				var a := way[i].lerp(way[i + 1], float(j) / n)
				var b := way[i].lerp(way[i + 1], float(j + 1) / n)
				if absf(f.height(a.x, a.y) - f.height(b.x, b.y)) / maxf(a.distance_to(b), 0.01) > 1.5:
					print("Crops:   steep at %s, steps %s, in a wall's face %s" % [a, f.plots.lane_dist(a), Terraces.spot(a).y > 1.5 or Terraces.spot(b).y > 1.5])
				climb = maxf(climb, absf(f.height(a.x, a.y) - f.height(b.x, b.y)) / maxf(a.distance_to(b), 0.01))
		var up := 0.0
		for i in way.size() - 1:
			up = maxf(up, f.feet().rise_of(way[i], way[i + 1]))
		check(up < 0.9, "his way goes round the walls: at most %.2f m up in a metre" % up)
		print("Crops: his way: %d m, straight %d m, steepest %.1f" % [Terraces.lengths(way)[-1], (g[0].home as Vector2).distance_to(g[0].spot), climb])
	# ---- replanted under the lemon grower, from the card
	var ids := Terraces.walls.map(func(q): return q.id)
	f.set_tool("select")
	f.open_terrace(Terraces.wall(ids[0]))
	await _frames(3)
	await P._in_press("TerraceCrop_Bare", f.picker)
	f.finish_steps()
	print("Crops: told: ", f.terraces().said)
	check(Terraces.wall(ids[0]).crop == "", "the card's button cleared it")
	w = await _day()
	check(str(_growers().keys()).contains("lemon_grower") and _made(w, "lemons") == 0 and int(w.idle.get("lemon_grower", 0)) > 0, "the lemon grower stays and stands idle: %s" % _why(w, "lemon_grower"))
	check(_tab("lemon_grower") != "", "his card: %s" % _tab("lemon_grower"))
	check(f.gatherers(0).is_empty(), "and goes to pick nothing")
	f.terraces().plant(Terraces.wall(ids[0]), "lemons")
	f.finish_steps()
	w = await _day()
	check(_made(w, "lemons") == 0, "GROW1: planted again a day later, they are new trees")
	load("res://tests/qa/qa.gd").grown(f)
	w = await _day()
	check(_made(w, "lemons") > 0, "planted again he works again: %d" % _made(w, "lemons"))
	check(f.terraces().pull_down(Terraces.wall(ids[1])), "the wall with the vines pulled down: %s" % f.terraces().said)
	f.finish_steps()
	w = await _day()
	check(_made(w, "wine") == 0 and _why(w, "winemaker") != "", "the winemaker is idle: %s" % _why(w, "winemaker"))
	# ---- a lane right along the flat with the lemons: the trees go, and he has nothing left to pick
	var wl: Dictionary = Terraces.wall(ids[0])
	var had := Terraces.free_area(wl)
	var lane := PackedVector2Array()
	for k in 5:
		var q: Vector2 = Terraces.at_length(wl.line, Terraces.lengths(wl.line), float(wl.len) * (0.12 + 0.19 * k))
		lane.append(q + Terraces.grad(wl.isle, q).normalized() * 3.0)
	await _cam(spot, 60, -70, 80)
	await _tool("draw")
	for q in lane:
		await P._in_click(P._in_at(q))
	await P._in_key(KEY_ENTER)
	await _frames(4)
	f.finish_steps()
	await P._in_key(KEY_ESCAPE)
	w = await _day()
	print("Crops: card: ", f.terraces().card(wl)[1])
	check(Terraces.free_area(wl) < had * 0.6, "a lane on the lemons: %.0f of %.0f m2 are still free" % [Terraces.free_area(wl), had])
	check(f.terraces().over_words(wl) == "a lane" and f.terraces().card(wl)[1].contains("still free"), "the card says so")
	check(_made(w, "lemons") == 0 and f.terraces().workers(wl) == 0 and _why(w, "lemon_grower") != "" and f.gatherers(0).is_empty(), "the lemon grower is idle: %s" % _why(w, "lemon_grower"))
	print("Crops: growers: %s" % ("PASS" if bad == 0 else "%d FAILED" % bad))


## The vines on the walls as they stand: on their flat, and none in a lane or a house.
func _vines() -> void:
	var v := 0
	var off := 0.0
	for i in f.terrace_view.walls:
		for id in f.terrace_view.walls[i].own:
			for key in f.terrace_view.walls[i].own[id].vines:
				for x: Transform3D in f.terrace_view.walls[i].own[id].vines[key].xf:
					v += 1
					off = maxf(off, absf(x.origin.y - PlotField.height(x.origin.x, x.origin.z)))
	check(v > 0 and off < 0.06, "%d vines, at most %.2f m off the ground" % [v, off])
	var stand := 0
	for b in f.trees._own_batches.values():
		for i in b.at.size():
			if f.trees.taken(b.at[i]):
				continue
			stand += 1
			var high: float = b.y[i] - PlotField.height(b.at[i].x, b.at[i].y)
			if absf(high) > 0.05:
				check(false, "a tree at %s stands %.2f m over the ground" % [b.at[i], high])
	check(stand > 0, "%d trees stand" % stand)


# ---- pictures
func _do_town() -> void:
	var T := await _make_town()
	await _walls3()
	f.set_tool("select")
	for i in 3:
		f.picked = T.near[i].m
		f.choose_function(["lemon_grower", "winemaker", "olive_grower"][i])
		f.finish_steps()
	f.close_picker()
	f.presses().make(T.near[3])                                # O2
	for k in ["lemon_stall", "osteria", "oil_stall"]:
		_put(k)
	f.refresh()
	f.finish_steps()
	await _days(3.0)
	await _views("town", [["usual", Vector2(2, -8), 60.0, -40.0, 95.0], ["near", Vector2(2, 2), 70.0, -24.0, 38.0], ["low", Vector2(0, 0), 110.0, -14.0, 26.0]])
	f.open_terrace(Terraces.walls[0])
	await _cam(spot, 60, -40, 62)
	await _pic("card")
	f.close_picker()
	await _crop("Olives")
	var K: int = Terraces.snap(spot).K
	await P._in_click(P._in_at(_on(K - 1, -14.0)))
	await P._in_move(P._in_at(_on(K - 1, 6.0)))
	await _frames(12)
	await _pic("tool")
	# the lemons cleared, and no others about: the grower's own card
	_none_of_its_own()
	f.refresh()
	f.set_tool("select")
	f.terraces().plant(Terraces.walls[0], "")
	await _days(1.0)
	var home: Vector2 = _growers()["lemon_grower"].m
	await _cam(home, 60, -40, 50)
	f.picked = home
	f._fill_picker()
	for t in [["people", "family_0"], ["function", "work"]]:      # UI3: the boxes beside the card
		(f.picker_box.get_node("HomeCard") as HomeCard).open_side(t[1], true)
		await _frames(12)
		await _pic("idle_" + t[0])
	f.close_picker()


func _views(tag: String, views: Array) -> void:
	f.set_tool("select")
	_bare(true)
	for h in [12.0, 15.8]:
		m._set_time(h)
		for v in views:
			await _cam(spot + v[1], v[2], v[3], v[4])
			await _pic("%s_%s_%s" % [tag, v[0], "mid" if h < 14.0 else "eve"])
	m._set_time(10.5)
	_bare(false)


## Terraces beside the island's own (where the map has lemons, vines and olives), and four rows on the open hill.
func _do_look() -> void:
	_quick(true)
	await _town([])
	Towns.book(0).stock["stone"] = 900
	var K: int = Terraces.snap(spot).K
	var r := 0
	for name in ["Vines", "Lemons", "Olives", "Bare"]:
		await _crop(name)
		await _cam(spot, 60, -70, 70)
		await _wall(K + r, -16.0 + r, 15.0 - r)
		r += 1
	await _views("look", [["usual", Vector2(-4, 4), 60.0, -40.0, 85.0], ["near", Vector2(2, 0), 78.0, -24.0, 34.0]])
	m._set_time(12.0)
	_bare(true)
	for v in [["own_lemons", Vector2(56, -16), 60.0, -24.0, 38.0], ["own_vines", Vector2(34, 10), 60.0, -24.0, 38.0], ["own_olives", Vector2(56, -38), 60.0, -24.0, 38.0]]:
		await _cam(v[1], v[2], v[3], v[4])
		await _pic(v[0])
	_bare(false)


## GROW1: the same three terraces on the day they are planted and as the years go by, and what the cards show meanwhile.
func _do_grow() -> void:
	var T := await _make_town()
	await _walls3()
	f.set_tool("select")
	for i in 3:
		f.picked = T.near[i].m
		f.choose_function(["lemon_grower", "winemaker", "olive_grower"][i])
		f.finish_steps()
	f.close_picker()
	await _days(1.0)
	for age in [1, 12, 20, 34, 48]:
		_aged(age)
		_bare(true)
		m._set_time(12.0)
		await _cam(spot + Vector2(2, 0), 70.0, -30.0, 46.0)
		await _pic("grow_%02d" % age)
		if age in [1, 20]:
			await _cam(spot + Vector2(2, 4), 78.0, -20.0, 24.0)
			await _pic("grow_near_%02d" % age)
		_bare(false)
	_aged(6)
	await _cam(spot, 60, -40, 62)
	for i in 3:
		f.open_terrace(Terraces.walls[i])
		await _frames(6)
		await _pic("grow_card_%s" % Terraces.walls[i].crop)
	_aged(22)
	f.open_terrace(Terraces.walls[1])
	await _frames(6)
	await _pic("grow_card_part")
	f.close_picker()
	_aged(6)
	for use in ["lemon_grower", "winemaker"]:
		var home: Vector2 = _growers()[use].m
		await _cam(home, 60, -40, 50)
		f.picked = home
		f._fill_picker()
		for t in [["people", "family_0"], ["function", "work"]]:
			(f.picker_box.get_node("HomeCard") as HomeCard).open_side(t[1], true)
			await _frames(12)
			await _pic("grow_%s_%s" % [use, t[0]])
		f.close_picker()
	await _crop("Vines")
	await _pic("grow_tool")
	print("Crops: grow: PASS")


## Every terrace planted so many sunrises ago.
func _aged(days: int) -> void:
	for w in Terraces.walls:
		w["since"] = Records.today - days
		w.erase("fields")
	Terraces.version += 1
	Terraces.turn += 1
	f.terrace_view._day = -1
	f.refresh()
	f.finish_steps()
	f.terrace_view.all_now()
