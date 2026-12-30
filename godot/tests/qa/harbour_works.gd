extends RefCounted
const QA := preload("res://tests/qa/qa.gd")
const Stories := preload("res://tests/qa/stories.gd")
## HARB1 (30 Dec 2026): a quay, a pier and a long breakwall with all their stone in store, begun by the game's own functions in a new town with families; then its days go by. Do they take the
## sunrises they should? Does the calm grow with the wall while boats keep off all of it? Do the goods go through the roped yard, and does that go when the work is done? The same after a save and
## a load; one taken away half built. No window is needed: godot --headless --path godot -- --play --qa=res://tests/qa/harbour_works.gd
## --late with --qasave=<slot>: a pier, a quay and a wall begun in that town: the longest moments of beginning, building and finishing them.
## --slow: what every moment of it costs (ms). Pictures instead, at each of --at=0.02,0.3,0.6,1 of the work: --out=<dir> (--hour=11.5 --frames=6 --view=name,x,z,yaw,pitch,dist; --only=quay,pier,breakwall)

const LANE := [Vector2(72, -58), Vector2(86, -58), Vector2(93, -46), Vector2(95, -28), Vector2(92, -8), Vector2(92, 12)]
const DOWN := [Vector2(92, 12), Vector2(94, 23), Vector2(97.6, 32)]
const CURVE := [Vector2(103, 4), Vector2(107, 14), Vector2(106, 25), Vector2(101, 35)]
const SLOT := "harbour-works"
static var loading := {}

var m
var f
var st
var checks := 0
var bad := 0


func run(main) -> void:
	m = main
	f = m.field
	st = Stories.new()
	st.m = m
	st.f = f
	Growth.speed = "slow"
	HarbourSite.cfg.masons.on = true                            # (tests/play/flags.gd turns it off for the other check scripts)
	Play.ready()
	Play.cfg.arrivals.first_families = 200
	if QA.arg("out") == "" or not QA.has("dry"):
		m.get_viewport().disable_3d = true
	if QA.has("late"):
		await _late()
		return
	if not loading.is_empty():
		await _after_load()
		return
	await st._town([LANE])
	f.plots.add_path(DOWN, false)
	f.refresh()
	f.finish_steps()
	await st._draw_quick(st._along(0, 24, 60, 1.0))
	f.zd_approve_all()
	f.set_tool("select")
	await st._until_homes(7)
	check(st._homes().size() >= 4, "only %d homes" % st._homes().size())
	_stock(900, 200)
	_begin()
	if QA.arg("out") != "":
		await _pictures()
		return
	await _build_all()


func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		bad += 1
		print("FAILED: %s (the game says: %s)" % [what, str(f.note).replace("\n", " / ")])


func _stock(stone: int, wood: int) -> void:
	Towns.book(0).stock["stone"] = stone
	Towns.book(0).stock["wood"] = wood
	Origins.settle_book(Towns.book(0))


func _one(kind: String) -> Dictionary:
	for s in f.services:
		if str(s.kind) == kind:
			return s
	return {}


func _begin() -> void:
	var P: Dictionary = f.quays().look(CURVE)
	var said: String = f.quays().build(P)
	check(said == "" and HarbourSite.is_one(_one("quay")), "the quay is begun: " + said)
	print("  quay, %.0f m: %s" % [Quay.length(P.pts), f.note])
	for z in [-16.0, -14.0, -12.0, -10.0, -8.0, -6.0, -18.0]:
		for x in [104.0, 102.0, 106.0, 100.0]:
			var L: Dictionary = f.pier_plan(Vector2(x, z), Vector2(x + 16.0, z))
			if str(L.why) == "" and _one("pier").is_empty():
				f.place_pier(L)
	check(HarbourSite.is_one(_one("pier")), "the pier is begun")
	print("  pier, %.1f m: %s" % [HarbourSite.metres(_one("pier")), f.note])
	f.set_tool("place")
	f.place_kind = "breakwall"
	var why := ""
	for w in [[Vector2(102.6, -40), Vector2(124, -42), Vector2(134, 34)], [Vector2(102.6, -40), Vector2(122, -42), Vector2(130, 20)], [Vector2(102.6, -40), Vector2(118, -41), Vector2(126, 5)], [Vector2(102.6, -40), Vector2(111, -41), Vector2(113, -27)]]:
		f.wall_pts = w.duplicate()
		f.wall_bent = [false, false]
		f.wall_why = f.wall_check(w)
		why = f.wall_why
		if why != "":
			print("  no breakwall of %.0f m: %s" % [Breakwall.length(w), why])
		if why == "" and f.wall_finish():
			break
	f.set_tool("select")
	check(HarbourSite.is_one(_one("breakwall")), "the breakwall is begun: " + why)
	print("  breakwall, %.0f m, %d stone: %s" % [HarbourSite.metres(_one("breakwall")), int(_one("breakwall").site.price.stone), f.note])
	f.finish_steps()
	for k in ["quay", "pier", "breakwall"]:
		var y: Array = _one(k).site.get("yard", [])
		check(not y.is_empty(), "a roped yard beside the " + k)
		print("  %s yard: %s, %.1f m from where it begins" % [k, str(y.map(func(v): return snappedf(v, 0.1))), WorksYard.middle(y).distance_to(HarbourSiteView.start(_one(k))[0]) if not y.is_empty() else -1.0])
		if not y.is_empty():
			check(f.site_under("shrine", WorksYard.middle(y), Vector2.ZERO, Array(WorksYard.ring(y))) != "", "nothing else goes on it")


## One day, in sixtieths; what the calm behind the wall is after it. --slow: the longest moments.
var _long := {}
func _day() -> void:
	var tick := float(Coin.cfg.rent.every_seconds) / 60.0
	var was: int = Coin.rent_days
	while Coin.rent_days == was:
		var step := HarbourSite.ready_stretch(_one("breakwall")) if _one("breakwall").has("site") else 1.0
		f._play_tick(tick)
		if QA.has("slow"):
			f.finish_steps()
			var t0 := Time.get_ticks_usec()
			f.works_go_on()
			var t1 := Time.get_ticks_usec()
			f.harbour_sites().look()
			var t2 := Time.get_ticks_usec()
			f.calm_share(Vector2(112, -10))
			var t3 := Time.get_ticks_usec()
			_most("masons, rules", t1 - t0)
			_most("their picture", t2 - t1)
			if _one("breakwall").has("site") and HarbourSite.ready_stretch(_one("breakwall")) != step:
				_most("calm after a new stretch, one spot", t3 - t2)
				t0 = Time.get_ticks_usec()
				for s in f.services:
					if str(s.kind) in ["dock", "pier", "slipway"]:
						f.calm_at((s.at as Vector2) + (s.get("dir", Vector2(1, 0)) as Vector2) * 10.0)
				f.town_calm(0)
				_most("calm after a new stretch, all landings", Time.get_ticks_usec() - t0)
				t0 = Time.get_ticks_usec()
				ShoreWaves.walls(f.services, func(p: Vector2) -> Vector2: return Island.to_map(p, 1))
				_most("the sea's picture is asked for", Time.get_ticks_usec() - t0)
				t0 = Time.get_ticks_usec()
				SeaWash.build(m.get_tree(), f.services, m.shore_rect_now, func(p: Vector2) -> Vector2: return Island.to_map(p, 1))
				(_long.get_or_add("foam", []) as Array).append((Time.get_ticks_usec() - t0) / 1000)
				var bits: PackedByteArray = SeaWash._d.duplicate()
				t0 = Time.get_ticks_usec()
				SeaWash._sig = ""
				SeaWash._plain = ""
				SeaWash.build(m.get_tree(), f.services, m.shore_rect_now, func(p: Vector2) -> Vector2: return Island.to_map(p, 1))
				_most("(all of the foam anew, for comparison)", Time.get_ticks_usec() - t0)
				var off := 0
				var more := 0                                    # (foam left at the end of the stretch before: it is under the wall now)
				if bits != SeaWash._d:
					for i in range(0, bits.size(), 5):
						off += 5 * int(bits[i] - SeaWash._d[i] > 12)
						more += 5 * int(SeaWash._d[i] - bits[i] > 12)
				check(off < 1000, "the foam put in bit by bit is the foam made anew: %d of %d squares lack it, %d have some more" % [off, bits.size(), more])
	f.finish_steps()
	await m.get_tree().process_frame
	await m.get_tree().process_frame


func _most(what: String, us: int) -> void:
	_long[what] = maxf(float(_long.get(what, 0.0)), us / 1000.0)


func _build_all() -> void:
	var began: int = Coin.rent_days
	var left := {"quay": HarbourSite.sunrises("quay", HarbourSite.metres(_one("quay"))), "pier": HarbourSite.sunrises("pier", HarbourSite.metres(_one("pier"))),
		"breakwall": HarbourSite.sunrises("breakwall", HarbourSite.metres(_one("breakwall")))}
	var price := {}
	for k in left:
		price[k] = (_one(k).site.price as Dictionary).duplicate()
	var spot: Vector2 = Breakwall.plain(_one("breakwall").pts)[1].lerp(Breakwall.plain(_one("breakwall").pts)[2], 0.3) + Vector2(-9, 0)
	var open: float = f.calm_share(spot)
	var calm := [open]
	var done := {}
	for d in 24:
		await _day()
		for k in left:
			if not done.has(k) and not _one(k).has("site"):
				done[k] = Coin.rent_days - began
				check(_one(k).get("paid", {}) == price[k], "the %s cost what it was to cost: %s" % [k, str(_one(k).get("paid"))])
				check(str(f.note) != "", "and it is told")
		var w := _one("breakwall")
		calm.append(snappedf(f.calm_share(spot), 0.01))
		if w.has("site"):
			check(f.in_sea_block((w.pts[-1] as Vector2)), "boats keep off its end from the first day")
			check(f.breakwalls().all().is_empty(), "nobody walks out on it yet")
			var node: Array = f.services_node.get_children().filter(func(c): return not c.is_queued_for_deletion() and c.get_meta("svc_at", Vector2.INF) == w.at)
			check(node.size() == 1 and node[0].get_node_or_null("Yard") != null, "its yard stands there")
		print("  sunrise %d: %s; stone in store %d; calm behind the wall %.2f" % [Coin.rent_days - began, ", ".join(left.keys().map(func(k): return "%s %s" % [k, "done" if not _one(k).has("site") else "%d%% laid, %d of %d stone fetched, %d in its yard%s" % [
			floori(HarbourSite.laid(_one(k))[0] * 100.0), _one(k).site.stone, _one(k).site.price.stone, int(BuildLive.lies(str(_one(k).site.get("key", ""))).get("stone", 0)), (" (%s)" % _one(k).site.why) if str(_one(k).site.get("why", "")) != "" else ""]])),
			int(Towns.book(0).stock.stone), calm[-1]])
		if d == 1:                                                # (half built)
			loading = {"calm": calm, "done": done, "began": began, "left": left, "spot": spot, "checks": checks, "bad": bad, "as": _as(), "long": _long}
			f.save_game(SLOT)
			f.load_game(SLOT)
			return
	_end(done, left, calm)


func _late() -> void:
	m.get_viewport().disable_3d = true
	f.finish_steps()
	PlotField.spread = true
	var tid := 0
	Towns.book(tid).stock["stone"] = 900
	Towns.book(tid).stock["wood"] = 200
	Towns.book(tid).purse = 5000
	Origins.settle_book(Towns.book(tid))
	var said := {}
	for z in range(-120, 121, 5):
		for x in range(60, 131, 4):
			var q := Vector2(x, z)
			if not said.has("quay") and f.quays().not_here(q) == "":
				var P: Dictionary = f.quays().look([q, q + Vector2(0, 12)])
				if str(P.why) == "" and f.quays().check(P, true) == "":
					said["quay"] = P
					f.quays().build(P)
					await _watch("a quay is begun")
			if not said.has("pier"):
				var P: Dictionary = f.pier_plan(q, q + Vector2(14, 0))
				if str(P.why) == "":
					said["pier"] = P
					f.place_pier(P)
					await _watch("a pier is begun")
			if not said.has("breakwall"):
				for to in [Vector2(26, 0), Vector2(20, 14), Vector2(20, -14), Vector2(14, 4)]:
					if f.wall_check([q, q + to]) == "":
						f.set_tool("place")
						f.place_kind = "breakwall"
						f.wall_pts = [q, q + to]
						f.wall_bent = [false]
						said["breakwall"] = f.wall_finish()
						f.set_tool("select")
						await _watch("a breakwall is begun")
						break
	PlotField.spread = true                                     # (as in play: a script has all drawn in one go otherwise)
	print("Works: ", f.services.filter(func(s): return s.has("site") and HarbourSite.paced(s.site)).map(func(s): return "%s %.0f m" % [s.kind, HarbourSite.metres(s)]))
	Growth.speed = "slow"
	for s in f.services.filter(func(s): return s.has("site") and HarbourSite.paced(s.site)):
		var at := func(x: float) -> void:                        # so much is laid now
			for g in HarbourSite.GOODS:
				s.site[g] = int(s.site.price.get(g, 0))
			s.site.was = x
			s.site.t0 = HarbourSite.now()
		await _watch("nothing happens")
		at.call(0.02)
		if str(s.kind) == "quay":
			f._works_begun = true
		await _watch("%s: the first stone lies" % s.kind)
		for x in [0.4, 0.6, 0.8]:
			at.call(x)
			await _watch("%s: %d%% laid" % [s.kind, x * 100])
		at.call(1.0)
		await _watch("%s: finished" % s.kind, 4.0)
		check(not s.has("site"), "it is finished")
	print("Harbour works, late: %d checks, %d failed" % [checks, bad])
	m.get_tree().quit()


func _watch(what: String, secs := 2.5) -> void:
	FreezeLog.recent.clear()
	var t0 := Time.get_ticks_usec()
	var last := t0
	var all := []
	while Time.get_ticks_usec() - t0 < int(secs * 1000000.0):
		await m.get_tree().process_frame
		all.append((Time.get_ticks_usec() - last) / 1000.0)
		last = Time.get_ticks_usec()
	all.sort()
	all.reverse()
	print("  %s: longest pictures %s ms; the usual one %.0f" % [what, " ".join(all.slice(0, 5).map(func(x): return "%.0f" % x)), all[all.size() / 2]])
	for l in FreezeLog.recent:
		print("     ", " | ".join(str(l).split(" | ").slice(3, 7)).left(260))


func _as() -> String:
	return JSON.stringify(f.services.filter(func(s): return str(s.kind) in ["quay", "pier", "breakwall"]).map(func(s): return [s.kind, s.at, snappedf(HarbourSite.laid(s)[0], 0.0001), s.get("site", {}).get("stone"), s.get("site", {}).get("yard", []).map(func(v): return roundi(v * 100.0))]), "", true)


func _after_load() -> void:
	var L := loading
	loading = {}
	checks = int(L.checks)
	bad = int(L.bad)
	_long = L.long
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SaveGame.path(SLOT)))
	check(_as() == str(L.as), "a half-built work is not the same after a save and a load:\n%s\n%s" % [L.as, _as()])
	var done: Dictionary = L.done
	var calm: Array = L.calm
	for d in 18:
		await _day()
		for k in L.left:
			if not done.has(k) and not _one(k).has("site"):
				done[k] = Coin.rent_days - int(L.began)
		calm.append(snappedf(f.calm_share(L.spot), 0.01))
		if done.size() == 3:
			break
	_end(done, L.left, calm)


func _end(done: Dictionary, left: Dictionary, calm: Array) -> void:
	print("  finished after so many sunrises: %s; the tools said %s" % [str(done), str(left)])
	print("  how much swell gets behind the wall, day by day: ", calm)
	for k in left:
		check(done.has(k) and absi(int(done[k]) - int(left[k])) <= 1, "the %s takes as long as it was said" % k)
	check(calm[-1] < calm[0] - 0.2, "it is calmer behind it in the end")
	check(calm.any(func(c): return c < calm[0] - 0.05 and c > calm[-1] + 0.05), "and calmer bit by bit before")
	check(BuildLive.orders.values().all(func(o): return o.kind != "site"), "no yard is left over")
	# one more, taken away half built
	_stock(200, 50)
	var had: int = f.services.size()
	var b := Towns.book(0)
	f.set_tool("place")
	f.place_kind = "breakwall"
	for w in [[Vector2(102.6, -40), Vector2(111, -41), Vector2(113, -27)], [Vector2(101, -4), Vector2(112, -4)], [Vector2(101, 50), Vector2(112, 50)], [Vector2(103, -26), Vector2(114, -26)], [Vector2(103, -22), Vector2(114, -20)]]:
		f.wall_pts = w.duplicate()
		f.wall_bent = [false, false]
		f.wall_why = f.wall_check(w)
		if f.wall_why == "" and f.wall_finish():
			break
	f.set_tool("select")
	if f.services.size() > had:
		await _day()
		await _day()
		var s: Dictionary = f.services[-1]
		if HarbourSite.is_one(s):
			var stone := int(b.stock.stone)
			var laid := ceili(int(s.site.price.stone) * float(HarbourSite.laid(s)[0]) - 0.0001)
			var in_ := int(s.site.stone)
			var way := HarbourSite.on_way(s.site, "stone")
			var node: Node = f.services_node.get_children().filter(func(c): return not c.is_queued_for_deletion() and c.get_meta("svc_at", Vector2.INF) == s.at)[0]
			check(f.remove_service(s.at, s), "it may be taken away")
			f.finish_steps()
			await _day()
			await _day()
			var gone := stone + 0
			print("  taken away: %d laid, %d fetched, %d put by or in the yard; the store had %d, now %d" % [laid, in_, way, gone, int(b.stock.stone)])
			check(absi(int(b.stock.stone) - (stone + laid / 2 + in_ - laid + way)) <= 2, "half of what was laid comes back and all of the rest")
			check(not is_instance_valid(node) or node.is_queued_for_deletion(), "nothing of it is left to be seen")
	else:
		print("  (no room for one more: %s)" % f.wall_why)
	# a short pier alone: one sunrise, the stone and the wood carried down the same day
	for s in f.services.duplicate():
		if str(s.kind) in ["pier", "breakwall", "quay"]:
			f.remove_service(s.at, s)
	f.finish_steps()
	_stock(2, 60)
	for z in [-16.0, -14.0, -12.0, -10.0, -8.0, -6.0, -18.0]:
		var L: Dictionary = f.pier_plan(Vector2(102.0, z), Vector2(118.0, z))
		if str(L.why) == "" and _one("pier").is_empty():
			f.place_pier(L)
	# a boat that lands stone there puts what the masons can use into the yard, the rest on the quay
	var p := _one("pier")
	var W: Dictionary = p.site
	if (W.yard as Array).is_empty():                             # (houses stand there by now: a yard for the test)
		W["yard"] = [p.at.x - 4.0, p.at.y, 0.0, 1.0, 1.7, 1.4]
	if LiveFish.towns.has(0) and not (LiveFish.towns[0].plan as Dictionary).is_empty():
		LiveFish.towns[0].plan["quay_at"] = (p.at as Vector2)      # (this town has no dock: its boats land here)
		var asks := int(HarbourSite.asks(p).get("stone", 0))
		var way := HarbourSite.on_way(W, "stone")
		var lies := int(BuildLive.lies(str(W.get("key", ""))).get("stone", 0))
		BoatsLive.land(f, 0, "stone", 30, "route_in", {"capraia": 30})
		print("  a boat lands 30 stone: %d of the %d it asked for went into the yard" % [HarbourSite.on_way(W, "stone") - way, asks])
		check(HarbourSite.on_way(W, "stone") - way == mini(asks, 30) and int(BuildLive.lies(str(W.key)).get("stone", 0)) - lies == mini(asks, 30), "it lies in the yard")
	else:
		print("  (this town has no live plan: a boat with stone was not tried)")
	var from: float = HarbourSite.now()
	for i in 200:
		if not _one("pier").has("site"):
			break
		f._play_tick(float(Coin.cfg.rent.every_seconds) / 60.0)
		f.finish_steps()
	print("  a pier alone: %.1f days" % ((HarbourSite.now() - from) / float(Coin.cfg.rent.every_seconds)))
	check(not _one("pier").has("site") and HarbourSite.now() - from < 1.5 * float(Coin.cfg.rent.every_seconds), "a pier alone takes about a day")
	if QA.has("slow"):                                          # a wall of 100 m: what drawing it costs at once, and moving it on
		var big := {"kind": "breakwall", "at": Vector2(140, -40), "pts": [Vector2(140, -40), Vector2(170, -40), Vector2(170, 30)], "town": 0, "site": HarbourSite.begin(Breakwall.cost(100.0), HarbourSite.pace("breakwall", 100.0))}
		big.site.stone = 120
		big.site.was = 0.4
		for i in 2:
			var t0 := Time.get_ticks_usec()
			var n := Node3D.new()
			f.services_node.add_child(n)
			f.harbour_sites().draw(n, big)
			_most("a wall of 100 m drawn, %s" % ["first", "again"][i], Time.get_ticks_usec() - t0)
			n.queue_free()
		var whole: Dictionary = big.duplicate()
		whole.erase("site")
		whole.at = Vector2(141, -40)
		var t0 := Time.get_ticks_usec()
		var n := Node3D.new()
		f.services_node.add_child(n)
		f._draw_breakwall(n, whole)
		_most("(a finished one drawn, as before)", Time.get_ticks_usec() - t0)
	for k in _long:
		print("  longest, ms: %s %s" % [k, str(_long[k])])
	print("Harbour works: %d checks, %d failed" % [checks, bad])
	m.get_tree().quit(0 if bad == 0 else 1)


# ---- pictures

func _pictures() -> void:
	m.sun_follows = false
	m._set_time(float(QA.arg("hour", "11.5")))
	f.game_ui.goal_card.modulate.a = 0.0
	f.game_ui.toast_panel.modulate.a = 0.0
	for i in 6:                                                 # (the first stones come)
		f._play_tick(float(Coin.cfg.rent.every_seconds) / 60.0)
	var V := {"quay": [Vector2(103.5, 16), 62.0, -30.0, 46.0], "pier": [Vector2(108, -14), 40.0, -26.0, 32.0], "breakwall": [Vector2(112, -38), 40.0, -24.0, 40.0], "all": [Vector2(108, -6), 62.0, -38.0, 120.0]}
	for k in ["quay", "breakwall"]:                             # the yards, with something in them
		f.yard_got(_one(k), "stone", 14, "back", {})
		f.yard_got(_one(k), "wood", 5, "back", {})
		var c := WorksYard.middle(_one(k).site.yard)
		V["yard " + k] = [c, 62.0 if k == "quay" else 40.0, -28.0, 17.0]
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--view="):
			var t := a.trim_prefix("--view=").split(",")
			V[t[0]] = [Vector2(float(t[1]), float(t[2])), float(t[3]), float(t[4]), float(t[5])]
	var only := QA.arg("only", "all,quay,pier,breakwall").split(",")
	for share in QA.arg("at", "0.02,0.3,0.6,1").split(","):
		for kind in ["quay", "pier", "breakwall"]:
			var s := _one(kind)
			if not HarbourSite.is_one(s):
				continue
			var W: Dictionary = s.site
			for g in HarbourSite.GOODS:
				W[g] = mini(ceili(int(W.price[g]) * minf(1.0, float(share) + 0.08)), int(W.price[g]))
			W.was = float(share)
			W.t0 = HarbourSite.now()
			if float(share) >= 1.0:
				f._site_done(s)
		f.refresh(false)
		f.finish_steps()
		for i in 20:
			await m.get_tree().process_frame
		m.get_viewport().disable_3d = QA.has("dry")
		for kind in V:
			if not kind in only:
				continue
			var at: Vector2 = V[kind][0]
			QA.look(m, Vector3(at.x, maxf(0.0, PlotField.height(at.x, at.y)), at.y), V[kind][1], V[kind][2], V[kind][3])
			await m.get_tree().process_frame
			await QA.snap(m, "%s/%s-%s.jpg" % [QA.arg("out"), kind, share], int(QA.arg("frames", "6")))
			print("Picture: %s %s" % [kind, share])
		m.get_viewport().disable_3d = true
	m.get_tree().quit()
