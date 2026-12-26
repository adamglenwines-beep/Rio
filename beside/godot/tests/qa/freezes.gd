extends "res://tests/qa/stories.gd"
## V3 (25 Dec 2026): how long does the game stand still after each kind of change? The late save is played in frames as in play, a change is made, and
## the longest frame that follows is written down with what it was made of, in the game's own computing time (other programs on the machine do not count).
##   godot --headless --path godot -- --play --plotdraw --askplots --qa=res://tests/qa/freezes.gd --qasave=late [--rounds=2] [--only=lane,shape,quay,pier,wall,crowded,away,piazza]

const Words := preload("res://tests/qa/picture_words.gd")
var at_word := 0
var rows := {}                     # what was done -> [[longest frame ms, all of the change's frames ms, the longest frame's pieces], ...]


func run(main) -> void:
	m = main
	f = m.field
	Play.ready()
	Play.cfg["autosave"] = QA.has("withsave")
	Growth.speed = "slow"
	PlotField.spread = not QA.has("atonce")                    # (a run with flags does it all in one go; he plays with it spread over frames)
	MoversView.on = PlotField.spread
	m.get_viewport().disable_3d = true
	for tid in Towns.ids():
		var b := Towns.book(tid)
		b.purse = 9000
		for g in ["stone", "wood", "lime"]:
			b.stock[g] = 500
	FreezeLog.fine_on = true
	await _watch("", 40)
	await _watch("nothing happens", 20)
	if QA.has("digest"):
		Growth.speed = "paused"
	var only := QA.arg("only")
	var towns: Array = Towns.ids()
	for r in int(QA.arg("rounds", "2")):
		var tid: int = towns[r % towns.size()]
		if _want(only, "day"):
			Growth.speed = "slow"
			if QA.has("digest"):
				Coin.clock = float(Coin.cfg.rent.every_seconds) - 0.001
			else:                                                  # (in play the night goes by before it: the trades are worked out ahead, the fish eaten hour by hour)
				Coin.clock = float(Coin.cfg.rent.every_seconds) - 6.0
				await _watch("", 60)
				while Coin.clock > 60.0 and float(Coin.cfg.rent.every_seconds) - Coin.clock > 0.15:
					await m.get_tree().process_frame
			await _watch("the end of a day", 0 if QA.has("digest") else 40)
			await _watch("")
		if _want(only, "family"):
			await _frames(1)
			FreezeLog.fine_parts = {}
			var t1 := FreezeLog.now()
			f.set("_in_turn", true)                              # (as the rules bring one in play, not as a test does)
			f.arrive({tid: 1})
			f.set("_in_turn", false)
			await _watch("a family arrives", 0, t1)
		if _want(only, "bigger"):
			var h = _house_of(tid)
			await _frames(1)
			FreezeLog.fine_parts = {}
			var t1 := FreezeLog.now()
			households_up(h)
			await _watch("a house goes up a level", 0, t1)
		if _want(only, "trade"):
			await _frames(1)
			FreezeLog.fine_parts = {}
			var t1 := FreezeLog.now()
			_give(tid)
			await _watch("a house's trade is changed", 0, t1)
		if _want(only, "lane"):
			var lane := _free_lane(tid)
			if not lane.is_empty():
				f.set_tool("draw")
				f.drawing = lane
				await _frames(1)
				FreezeLog.fine_parts = {}
				var t1 := FreezeLog.now()
				f.finish_path()
				await _watch("a lane is drawn", 0, t1)
				var li: int = f.plots.lines.size() - 1
				if _want(only, "shape"):
					f.set_tool("zone")                              # (picking the tool is a click of its own)
					await _frames(4)
					var t0 := FreezeLog.now()
					await _draw_quick(_along(li, 4, 36, 1.0))
					await _watch("a shape is ticked", 0, t0)
					t0 = FreezeLog.now()
					f.zd_approve(PlotDraw.all_houses())
					await _watch("its plots are approved", 0, t0)
				f.set_tool("select")
		if _want(only, "building"):
			f.set_tool("place")
			var well: Vector2 = Towns.book(tid).at
			for k in range(r * 7, 160):
				var q: Vector2 = f.place_spot("shrine", well + Vector2.from_angle(k * 0.7) * (12.0 + k * 0.8))
				if f.place_service("shrine", q, false, true) == "":
					await _frames(2)
					FreezeLog.fine_parts = {}
					var t0 := FreezeLog.now()
					f.place_service("shrine", q)
					await _watch("a building is placed", 0, t0)
					break
			f.set_tool("select")
		await _harbour(only, tid, r)
	print("Freezes: %d towns, %d houses, %d lanes. Longest single frame after each change, in ms of the game's own computing (all its frames over the usual, together)" % [towns.size(), f.plots.houses.size(), f.plots.lines.size()])
	for what in rows:
		var L: Array = rows[what].map(func(x): return float(x[0]))
		var A: Array = rows[what].map(func(x): return float(x[1]))
		print("Freezes: %-28s longest %s   together %s" % [what, ", ".join(L.map(func(x): return "%.0f" % x)), ", ".join(A.map(func(x): return "%.0f" % x))])
	m.get_tree().quit()


## The harbour's own changes (V3, second try): a quay, a pier, a breakwater, a boat ramp; then a building on land with that harbour full of boats; then the
## quay is taken away again; and a piazza is moved up.
func _harbour(only: String, tid: int, r: int) -> void:
	var one := func(what: String, act: Callable) -> void:
		await _watch("")
		await _frames(3)
		FreezeLog.fine_parts = {}
		var t0 := FreezeLog.now()
		var why = act.call()
		if why is String and why != "":
			print("   %s: %s" % [what, why])
		print("   %s: the click itself %.0f ms: %s" % [what, (FreezeLog.now() - t0) / 1000.0, _made(FreezeLog.fine_parts)])
		await _watch(what, 0, t0)
	if _want(only, "quay"):
		var P := _free_quay(r)
		if not P.is_empty():
			await one.call("a quay is built", func(): return f.quays().build(P))
	if _want(only, "pier"):
		var P := _free_pier(r)
		if not P.is_empty():
			await one.call("a pier is built", func(): return f.place_pier(P))
	if _want(only, "wall"):
		var L := _free_wall(r)
		if not L.is_empty():
			f.set_tool("place")
			f.place_kind = "breakwall"
			f.wall_pts = L
			await one.call("a breakwater is built", func(): return "" if f.wall_finish() and f.wall_pts.is_empty() else str(f.note))
			f.set_tool("select")
	if _want(only, "crowded"):
		for kind in ["cistern", "wood_store"]:
			var at: Vector2 = Towns.book(tid).at
			for k in 160:
				var q := at + Vector2.from_angle(k * 0.7) * (16.0 + k * 0.4)
				if f.place_service(kind, q, false, true) == "":
					await one.call("a building, harbour full", func(): return f.place_service(kind, q))
					break
	if _want(only, "route"):
		var D: Dictionary = f.docks_by_town()
		var towns: Array = Towns.ids()
		for k in 40:
			var a := int(towns[k % towns.size()])
			var b := int(towns[(k / 5 + k + 1) % towns.size()])
			var good: String = ["stone", "wood", "fish", "wine", "lime"][k % 5]
			Boatyard.add(Towns.book(a), "gozzo")
			if a != b and Routes.cannot(a, b, good, "gozzo", D) == "":
				if r % 2 == 1:                                  # every other time just when the live fish's new plan is due (it asks where each boat lies)
					f.set("_live_sig", "")
				await one.call("a route is set up", func():
					if QA.has("race"):                          # (--race: while the boats still look for their places)
						f._moorings._sig = ""
						f._moorings._ground_sig = ""
						f._steps = [[f._boats_step, "buildings", "boats"]]
						for part in 40:
							f._one_step(Time.get_ticks_usec() + 5000)
							if not f._moorings._next.is_empty():
								break
					return str(Routes.add(a, b, good, "gozzo", D).why))
				await _watch("a route is set up", 60)          # (its boat gets its place half a second later)
				break
	if _want(only, "away"):
		var Q: Array = f.quays().standing()
		if not Q.is_empty() and f.quays().holds(Q[-1]) == "":
			await one.call("a quay is taken away", func(): return "" if f.remove_service(Q[-1].at, Q[-1]) else "no")
	if _want(only, "piazza"):
		for s in f.services:
			if Towns.is_well(str(s.kind)) and not s.has("site") and int(s.get("town", 0)) == tid:
				await one.call("a piazza is raised", func(): return f.nudge_piazza(s, r % 2 == 0))
				break


func _shores() -> Array:
	var out := []
	for tid in Towns.ids():
		var c: Vector2 = Towns.book(tid).at
		for far in range(20, 130, 8):
			for a in 24:
				var sn: Dictionary = f.shore_snap(c + Vector2.from_angle(TAU * a / 24.0) * far)
				if sn.ok:
					out.append(sn)
	return out


func _free_quay(r: int) -> Dictionary:
	for sn in _shores():
		var d: Vector2 = (sn.dir as Vector2).orthogonal() * (5.0 + 1.5 * (r % 3))
		var P: Dictionary = f.quays().look([sn.at - d + sn.dir * 1.5, sn.at + sn.dir * 1.5, sn.at + d + sn.dir * 1.5])
		if not P.is_empty() and str(P.get("why", "")) == "" and f.quays().check(P, true) == "":
			return P
	return {}


func _free_pier(r: int) -> Dictionary:
	for sn in _shores():
		var P: Dictionary = f.pier_plan(sn.at, sn.at + sn.dir * (12.0 + 3.0 * (r % 3)))
		if str(P.why) == "":
			return P
	return {}


func _free_wall(r: int) -> Array:
	for sn in _shores():
		var L := [sn.at, sn.at + sn.dir * (14.0 + 2.0 * (r % 3)), sn.at + sn.dir * (14.0 + 2.0 * (r % 3)) + (sn.dir as Vector2).orthogonal() * 12.0]
		if f.wall_start(L[0]) != null and f.wall_check(L) == "":
			return L
	return []


func _want(only: String, what: String) -> bool:
	return only == "" or what in only.split(",")


## Frames go by until the town has been drawn again (or `n` frames); `t0`: when a change made between two frames began.
func _watch(what: String, n := 0, t0 := 0) -> void:
	var first := t0 if t0 > 0 else FreezeLog.now()
	var all := []
	var quiet := 0
	var most := 0.0
	var made := {}
	if t0 == 0:
		FreezeLog.fine_parts = {}
	while (n > 0 and all.size() < n) or (n == 0 and (quiet < 6 or not f.get("_day_parts") in [null, []] or all.size() < 12) and all.size() < 900):
		await m.get_tree().process_frame
		var t := FreezeLog.now()
		var ms := (t - first) / 1000.0
		all.append(ms)
		if ms > most and all.size() > (3 if what == "" else 0):
			most = ms
			made = FreezeLog.fine_parts
		if QA.has("eachframe") and ms > 40.0:
			print("   %s, frame %d: %.0f ms: %s" % [what, all.size(), ms, _made(FreezeLog.fine_parts)])
		FreezeLog.fine_parts = {}
		if QA.has("digest"):                                   # (the same hour for each picture word, however long the plants take)
			Growth.speed = "paused"
		quiet = quiet + 1 if f._steps.is_empty() else 0
		first = FreezeLog.now()
	if what == "a shape is ticked":
		print("   the tick alone, on the clock: %d ms, its own shape planned by %d ms" % [int(f.zd_ms.get("tick", 0)), int(f.zd_ms.get("t_zones", 0))])
	if what == "":
		return
	var usual: Array = all.duplicate()
	usual.sort()
	var mid := float(usual[usual.size() / 2])
	var sum := 0.0
	for ms in all:
		sum += maxf(0.0, ms - mid)
	if QA.has("digest"):                                       # the town as it stands now, part by part (tests/qa/picture_words.gd)
		var o: Dictionary = Words.words(f)
		for k in o:
			print("DIGEST %d %s %s: %s" % [at_word, what, k, o[k]])
		at_word += 1
	if not rows.has(what):
		rows[what] = []
	rows[what].append([most, sum, made])
	print("Freeze: %-28s longest %5.0f ms, together %5.0f ms over the usual %.1f, %d frames | the longest: %s" % [what, most, sum, mid, all.size(), _made(made)])


func _made(parts: Dictionary) -> String:
	var ks: Array = parts.keys().filter(func(k): return int(parts[k]) >= 3000)
	ks.sort_custom(func(a, b): return int(parts[a]) > int(parts[b]))
	return ", ".join(ks.map(func(k): return "%s %.0f" % [k, int(parts[k]) / 1000.0]))


func _house_of(tid: int) -> Dictionary:
	for h in f.plots.houses:
		if h.kind != "annex" and not h.has("cottage") and int(Play.home_town.get(f.house_id(h), -1)) == tid and f.households.house_level_of(f.house_id(h)) < 4:
			return h
	return {}


## A house moves up, as when its builders are done.
func households_up(h: Dictionary) -> void:
	if h.is_empty():
		return
	var id: String = f.house_id(h)
	f.households.house_levels[id] = f.households.house_level_of(id) + 1
	f.refresh(false)


func _give(tid: int) -> void:
	for h in f.plots.houses:
		if h.kind == "annex" or h.has("cottage") or int(Play.home_town.get(f.house_id(h), -1)) != tid or not str(h.use) in ["home", "woodcutter", "winemaker", "workshop"]:
			continue
		f.picked = h.m
		f.choose_function("winemaker" if str(h.use) != "winemaker" else "woodcutter")
		f.close_picker()
		return


## A straight lane of about 40 m from this town's own lanes out over free ground.
func _free_lane(tid: int) -> Array:
	var well: Vector2 = Towns.book(tid).at
	var order := range(f.plots.lines.size())
	order.sort_custom(func(a, b): return (f.plots.lines[a].pts[0] as Vector2).distance_to(well) < (f.plots.lines[b].pts[0] as Vector2).distance_to(well))
	for li in order:
		var L: Dictionary = f.plots.lines[li]
		for i in [L.pts.size() - 1, 0, L.pts.size() / 2]:
			for k in 16:
				var to: Vector2 = L.pts[i] + Vector2.from_angle(TAU * k / 16.0) * 40.0
				var ok := true
				for t in range(3, 20):
					var q: Vector2 = (L.pts[i] as Vector2).lerp(to, t / 19.0)
					var y := PlotField.height(q.x, q.y)
					ok = ok and y > 1.0 and absf(y - PlotField.height(L.pts[i].x, L.pts[i].y)) < 9.0 and f.plots.lane_dist(q) > (4.0 if t > 4 else 0.0)
					for h in f.plots.houses:
						ok = ok and (h.c as Vector2).distance_to(q) > 12.0
					for s in f.services:
						ok = ok and (s.at as Vector2).distance_to(q) > 16.0
				if ok:
					return [L.pts[i], (L.pts[i] as Vector2).lerp(to, 0.5), to]
	return []
