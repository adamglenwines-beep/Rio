extends "res://tests/qa/terrace_crops.gd"
## O14 (28 Dec 2026): salt pans in the real game, with the real mouse. Lines begin with "Salt".
##   --play --plotdraw --askplots --qa=res://tests/qa/salt_pans.gd --do=rules,look,time,tool --out=DIR [--isle=palmaria] [--weeks=7,14] [--views=usual,near]
## rules = the button, the click, the families, the seasons, the way back, saving. look = pictures of three side by side through the year.
## tool = the outline under the pointer, green and red, with the game's panels. time = how long pictures take while the pointer moves.
var S := {}
var here := []                              # where the pointer is put, one after the other (the island's own metres)


func check(cond: bool, what: String) -> void:
	print("Salt: %s %s" % ["ok  " if cond else "FAIL", what])
	bad += int(not cond)


func run(main) -> void:
	print("Salt: begins")
	await super.run(main)
	print("Salt: %s" % ("PASS" if bad == 0 else "%d FAILED" % bad))


## A town with a lane behind the salt ground of the island, and coin and stone enough.
func _salt_town(homes := 8) -> void:
	_quick(true)
	Fertility.everywhere = false
	var name := QA.arg("isle", "palmaria")
	S = Island.isles[Island.index_of(name)]
	here = [Vector2(24, -46), Vector2(6, -52), Vector2(-12, -52)] if name == "palmaria" else [Vector2(6, -60), Vector2(-14, -56), Vector2(-10, -40)]
	var lane := [Vector2(-20, -18), Vector2(-6, -18), Vector2(10, -20), Vector2(24, -21), Vector2(33, -23)] if name == "palmaria" else [Vector2(26, -36), Vector2(16, -30), Vector2(4, -26), Vector2(-8, -20), Vector2(-20, -12)]
	await _town([], false)
	Chart.see(str(S.name))
	m._chart_look()
	var why := ""
	for r in 12:
		for k in 12:
			why = f.place_service("fountain", (S.at as Vector2) + (Vector2(36, -30) if name == "palmaria" else Vector2(2, -56)) + Vector2.from_angle(TAU * k / 12.0) * r * 1.5)
			if why == "":
				break
		if why == "":
			break
	check(why == "", "a town on %s: %s, %s" % [S.name, why, (f.services[-1].at as Vector2) - (S.at as Vector2) if why == "" else Vector2.ZERO])
	Towns.book(0).purse = 5000
	for k in ["stone", "wood", "lime"]:
		Towns.book(0).stock[k] = 500
	f.plots.add_path(PackedVector2Array(lane.map(func(q) -> Vector2: return (S.at as Vector2) + q)), false)
	f.refresh()
	f.finish_steps()
	f.show_town(0)
	await _frames(4)
	if homes > 0:
		var long: float = f.plots.lines[0].cum[-1]
		for side in [1.0, -1.0]:
			var a := 2.0
			while a < long - 14.0:
				_draw_quick(_along(0, a, minf(a + 26.0, long - 1.0), side))
				await _frames(1)
				a += 28.0
		f.zd_approve_all()
		f.finish_steps()
		await _until_homes(homes)
	print("Salt: %d homes, %d plots" % [_homes().size(), f.plots.houses.size()])
	Towns.book(0).purse = 5000


## The pans, with real clicks (the first with the button of the panel).
func _pans(n: int) -> void:
	await _tool("terrace")
	await P._in_press("Terrace_Salt")
	await _frames(2)
	check(f.salts().in_hand(), "the button is chosen")
	for k in n:
		var q: Vector2 = _room(k)
		await _cam(q, 172.0, -52.0, 80.0)
		await P._in_move(P._in_at(q))
		for i in 400:
			await _frames(1)
			if f.salts()._search == null or not f.salts()._search.out.is_empty():
				break
		var said: String = f.note
		var had := SaltPans.list.size()
		await P._in_click(P._in_at(q))
		await _frames(2)
		f.finish_steps()
		check(SaltPans.list.size() == had + 1, "salt pans %d: under the pointer '%s', then '%s'" % [k + 1, said, f.salts().said])


## The place for the next pans: the spot of the list, or the nearest to the first ones where there is room.
func _room(k: int) -> Vector2:
	var q: Vector2 = (S.at as Vector2) + here[k]
	if f.salts().find(q).ok or SaltPans.list.is_empty():
		return q
	var from: Vector2 = SaltPans.list[-1].at
	var best := [INF, q]
	for z in range(-40, 41, 4):
		for x in range(-40, 41, 4):
			var p := from + Vector2(x, z)
			if p.distance_to(from) < best[0] and f.salts().find(p).ok:
				best = [p.distance_to(from), p]
	return best[1]


func _views_of() -> Dictionary:
	var mid := Vector2.ZERO
	for s in SaltPans.list:
		mid += (s.at as Vector2) / SaltPans.list.size()
	var one: Dictionary = SaltPans.list[0]
	var yard := Vector2.ZERO
	for p in one.yard.ring:
		yard += (p as Vector2) / one.yard.ring.size()
	var yaw := 172.0 if str(S.name).to_lower() == "palmaria" else -35.0
	return {"usual": [mid, yaw, -40.0, 85.0], "far": [mid, yaw + 25.0, -46.0, 150.0], "near": [yard.lerp(one.at, 0.4), yaw - 28.0, -26.0, 30.0], "low": [one.at, yaw + 180.0, -22.0, 40.0], "top": [mid, yaw, -75.0, 80.0]}


func _do_look() -> void:
	await _salt_town(int(QA.arg("homes", "6")))
	await _pans(3)
	f.set_tool("select")
	_bare(true)
	var V := _views_of()
	await _cam(V.usual[0], V.usual[1], V.usual[2], V.usual[3])
	await _frames(300)                                         # (the grass is laid again a little in every picture)
	for w in QA.arg("weeks", "7,14").split(","):
		Records.today = int(w)
		SaltLook.season(int(w))
		for v in QA.arg("views", "usual,near").split(","):
			await _cam(V[v][0], V[v][1], V[v][2], V[v][3])
			await _pic("%s_%s_w%s" % [str(S.name).to_lower(), v, w])
			print("Salt: picture %s, week %s: %d draw calls, %d corners" % [v, w, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
	print("Salt: triangles of each work, in 4 pieces: %s" % _count())
	_bare(false)


func _do_tool() -> void:
	await _salt_town(6)
	await _pans(1)
	var q: Vector2 = (S.at as Vector2) + here[1]
	await _cam(q, 172.0, -46.0, 95.0)
	await P._in_move(P._in_at(q))
	await _frames(60)
	await _pic("tool_green")
	await P._in_move(P._in_at((S.at as Vector2) + here[0]))
	await _frames(60)
	await _pic("tool_beside")
	for k in 24:                                                # and where there is no room: the first such place round about
		await P._in_move(P._in_at(q + Vector2.from_angle(TAU * k / 12.0) * (45.0 if k < 12 else 60.0)))
		await _frames(40)
		if f.salts()._shown.has("ok") and not f.salts()._shown.ok:
			print("Salt: red: %s" % f.salts()._shown.words)
			break
	check(not bool(f.salts()._shown.get("ok", true)), "red where there is no room")
	await _pic("tool_red")
	await P._in_key(KEY_ESCAPE)
	f.set_tool("select")
	await P._in_click(P._in_at(SaltPans.list[0].at))
	await _frames(4)
	await _pic("tool_card")


func _salt_houses(n: int) -> Array:
	var near: Array = f.plots.houses.filter(func(h) -> bool: return _homes().has(f.house_id(h)))
	near.sort_custom(func(a, b) -> bool: return (a.m as Vector2).distance_to(SaltPans.list[0].at) < (b.m as Vector2).distance_to(SaltPans.list[0].at))
	return near.slice(0, n)


func _do_rules() -> void:
	await _salt_town(8)
	var coin := int(Towns.book(0).purse)
	var stone := int(Towns.book(0).stock.stone)
	var h0: Dictionary = f.plots.houses.filter(func(h) -> bool: return _homes().has(f.house_id(h)))[0]
	check(Uses.can(h0, "salt_worker") != "", "before: no salt worker: %s" % Uses.can(h0, "salt_worker"))
	await _pans(1)
	check(int(Towns.book(0).purse) == coin - Coin.cost("salt_pans") and int(Towns.book(0).stock.stone) == stone - Coin.cost_stone("salt_pans"), "they cost %s" % Coin.price("salt_pans"))
	check(f.terraces().take_back() and SaltPans.list.is_empty() and int(Towns.book(0).purse) == coin and int(Towns.book(0).stock.stone) == stone, "taken back, with all they cost: %s" % f.salts().said)
	f.finish_steps()
	await _pans(2)
	var s: Dictionary = SaltPans.list[0]
	print("Salt: %s" % str([s.area, s.pools.size(), s.shapes.size(), s.far, s.y]))
	# nobody walks through a pool, nothing is built on it
	var mid: Vector2 = s.at
	check(f.plots.houses.all(func(h) -> bool: return h.kind == "annex" or not s.shapes.any(func(q) -> bool: return Plots._overlap(h.poly, q))), "no house on them")
	check(f.place_service("shrine", mid, true) != "", "nothing can be placed on them: %s" % f.place_service("shrine", mid, true))
	var a := Vector2.ZERO
	var b := Vector2.ZERO
	for p in s.shapes[0]:                                       # right across it, from one side to the other
		if a == Vector2.ZERO or (p as Vector2).x < a.x:
			a = p
	for q in s.shapes:
		for p in q:
			if b == Vector2.ZERO or (p as Vector2).x > b.x:
				b = p
	a += (a - mid).normalized() * 3.0
	b += (b - mid).normalized() * 3.0
	var way: PackedVector2Array = f.track_way(a, b)
	var wet := 0
	for i in range(1, way.size()):
		for j in 20:
			wet += int(SaltPans.any_covers(way[i - 1].lerp(way[i], j / 20.0), -0.0))
	print("Salt: %s" % str(Array(way).map(func(q) -> Vector2: return (q - (S.at as Vector2)).snapped(Vector2.ONE * 0.1))))
	check(way.size() > 1 and wet == 0, "a way from one side to the other goes round: %.0f m for %.0f m straight, %d steps in a pool" % [Terraces.lengths(way)[-1] if way.size() > 1 else 0.0, a.distance_to(b), wet])
	# families
	var H := _salt_houses(3)
	for h in H:
		check(Uses.can(h, "salt_worker") == "", "a house near can be a salt worker's %s" % Uses.can(h, "salt_worker"))
		f.picked = h.m
		f.choose_function("salt_worker")
		f.finish_steps()
	Records.today = 5
	for d in [[1, 5], [6, 10], [10, 5], [14, 0]]:
		Records.today = int(d[0])
		f.refresh(false)
		f.finish_steps()
		var w: Dictionary = f.trade_by[0]
		var fams := int(w.get("jobs", {}).get("salt_worker", 0))
		print("Salt: week %d: made %d, idle %s, why %s" % [d[0], _made(w, "salt"), str(w.idle), str(w.why.filter(func(y) -> bool: return str(y.get("good", "")) == "salt").map(func(y) -> String: return str(y.words)))])
		check(_made(w, "salt") == int(d[1]) * mini(4, _fams(H)), "week %d: %d salt a day of %d families" % [d[0], _made(w, "salt"), _fams(H)])
	Records.today = 6
	f.refresh(false)
	f.finish_steps()
	var had := int(Towns.book(0).stock.get("salt", 0))
	await _days(2.0)
	check(int(Towns.book(0).stock.get("salt", 0)) > had, "it comes to the town's stock: %d, then %d after two days" % [had, int(Towns.book(0).stock.get("salt", 0))])
	print("Salt: card: %s" % " | ".join(f.salts().card(SaltPans.list[0]).map(func(l) -> String: return str(l.words))))
	check(f.salts().workers(SaltPans.list[0]) + f.salts().workers(SaltPans.list[1]) == mini(4, _fams(H)), "the cards count the same families")
	var g: Array = f.gatherers(0)
	check(not g.is_empty() and g.all(func(e) -> bool: return not SaltPans.any_covers(e.spot)), "they walk there and stand beside the pools: %d" % g.size())
	# saved and opened again
	var before := JSON.stringify(SaveGame._clean(SaltPans.list[0].pools))
	f._save_services()
	var kept: Array = PlotField.saved_services.filter(func(q) -> bool: return str(q.kind) == "salt_pans")
	check(kept.size() == 2 and JSON.stringify(SaveGame._clean(kept[0].pools)) == before, "they are in what is saved")
	# deleted: with the Delete tool, right on a pool
	f.set_tool("delete")
	check(f.remove_service(mid) and SaltPans.list.size() == 1, "deleted by a click in their middle: %s" % f.note)
	f.finish_steps()
	print("Salt: rules: %s" % ("PASS" if bad == 0 else "%d FAILED" % bad))


## A game with salt pans saved to a slot of its own and opened again: they are there, drawn, and have their workers.
static var was := ""                      # (opening a game makes the whole scene anew, this script's run too: this stays)
func _do_saved() -> void:
	if was != "":
		await _opened()
		return
	await _salt_town(6)
	await _pans(2)
	var h: Dictionary = _salt_houses(1)[0]
	f.set_tool("select")
	f.picked = h.m
	f.choose_function("salt_worker")
	f.finish_steps()
	was = JSON.stringify(SaltPans.list.map(func(s) -> Array: return [s.at, s.pools.size(), s.area, s.yard.y]))
	f.save_game("saltpans")
	print("Salt: %s" % f.note)
	SaltPans.list = []
	SaltLook._made = {}
	f.load_game("saltpans")
	await _frames(4000)
	check(false, "it opened")


func _opened() -> void:
	f.finish_steps()
	await _frames(10)
	check(JSON.stringify(SaltPans.list.map(func(s) -> Array: return [s.at, s.pools.size(), s.area, s.yard.y])) == was, "saved and opened again: the same two")
	check(SaltLook._made.size() == 2, "and they are drawn: %d" % SaltLook._made.size())
	check(f.plots.houses.any(func(q) -> bool: return str(q.get("use", "")) == "salt_worker"), "the salt worker's house is one still")
	check(SaltPans.for_town(0, 6).get("pan_yield", 0) == 10, "and has its work")


func _fams(H: Array) -> int:
	return H.reduce(func(n, h) -> int: return n + int(Play.homes.get(f.house_id(h), 0)), 0)


func _do_time() -> void:
	await _salt_town(6)
	await _pans(1)
	_quick(false)
	var q0: Vector2 = (S.at as Vector2) + here[1]
	await _cam(q0, 172.0, -46.0, 95.0)
	await _frames(120)
	var T: SaltTool = f.salts()
	var by := []
	var own := []
	var full := 0
	var most := {}
	for i in 400:
		var t := Time.get_ticks_usec()
		f._hover = q0 + Vector2(sin(i * 0.05) * 26.0, cos(i * 0.031) * 14.0)
		f._hover_ok = true
		f._draw_preview()
		own.append((Time.get_ticks_usec() - t) / 1000.0)
		for k in ["find", "draw", "look"]:
			most[k] = maxf(most.get(k, 0.0), float(T.last.get(k, 0.0)))
		most["over"] = maxf(most.get("over", 0.0), float(T.last.look) - float(T.last.get("find", 0.0)) - float(T.last.draw))
		full += int(T._search != null and not T._search.out.is_empty())
		await m.get_tree().process_frame
		by.append((Time.get_ticks_usec() - t) / 1000.0)
	own.sort()
	by.sort()
	print("Salt time: the pointer moves: the tool's own part %.2f ms in the middle, %.2f at 95 of 100, %.2f at most; pictures %.1f ms, longest %.1f; answered at once in %d of 400" % [own[200], own[380], own[-1], by[200], by[-1], full])
	print("Salt time: at most: %s" % str(most))
	# how long the whole outline takes when the pointer rests at a new place
	var waits := []
	for k in 12:
		f._hover = q0 + Vector2(k * 4.3 - 26.0, (k % 3) * 7.0 - 8.0)
		var t := Time.get_ticks_usec()
		for i in 400:
			f._draw_preview()
			await m.get_tree().process_frame
			if T._search == null or not T._search.out.is_empty():
				break
		waits.append([(Time.get_ticks_usec() - t) / 1000, int(T.last.get("looks", 0))])
	print("Salt time: until the outline is there [ms, pictures]: %s" % str(waits))


## What one work is made of, for the graphics card.
func _count() -> String:
	var out := []
	for M in SaltLook._made.values():
		var n := 0
		for mesh: ArrayMesh in M:
			for i in mesh.get_surface_count():
				n += mesh.surface_get_array_len(i) / 3
		out.append(n)
	return str(out)


## What they cost to draw: the same view with them and without, taking turns.
func _do_cost() -> void:
	await _salt_town(6)
	await _pans(3)
	f.set_tool("select")
	_bare(true)
	var V := _views_of()
	await _cam(V.usual[0], V.usual[1], V.usual[2], V.usual[3])
	_quick(true)
	await _frames(300)
	_quick(false)
	var own: Array = f.find_children("Pools", "MeshInstance3D", true, false).map(func(n) -> Node3D: return n.get_parent())
	await _frames(6)
	var with := []
	var bare := []
	for r in 12:
		for on in [true, false]:
			for n in own:
				n.visible = on
			await _frames(2)
			var t := Time.get_ticks_usec()
			await _frames(3)
			(with if on else bare).append((Time.get_ticks_usec() - t) / 3000.0)
	with.sort()
	bare.sort()
	print("Salt cost: %d works in view: a picture takes %.1f ms with them, %.1f without (middle of 12 turns each)" % [own.size(), with[6], bare[6]])
