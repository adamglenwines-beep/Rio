extends RefCounted
const QA := preload("res://tests/qa/qa.gd")
## O16: the furniture maker in a saved town, with the real mouse (--qasave=): a house becomes one by clicks; then days go by: timber is brought, pieces are made, families fetch them, the makers rest at the limit;
## a boat takes furniture to a second town, whose families fetch it at the store house; saved and loaded, all goes on. Prints "Furniture: ...". --days=16
var m
var f
var fails := 0
var _at_five := {}                           # how each family stood late in the afternoon that was still due
var _asked := {}                             # the families in yesterday's plan of who goes for furniture


func ok(yes: bool, what: String) -> void:
	print("Furniture: %s %s" % ["ok:  " if yes else "WRONG:", what])
	fails += 0 if yes else 1


func run(main) -> void:
	m = main
	f = m.field
	if QA.has("flat"):
		m.get_viewport().disable_3d = true
	Play.ready()
	Play.cfg["autosave"] = false
	Trades.ready()
	Trades.cfg.trades.furniture_maker.uses["stock_from"] = 0   # (28 Dec 2026: only the fetching is judged here; that no spare pieces are made while timber is low is a rule Adam takes away)
	m.sun_follows = false
	m._set_time(10.0)
	await _frames(6)
	var tid := int(Towns.active)
	var live: Array = f.plots.houses.filter(func(h): return h.kind != "annex" and int(h.get("town", 0)) == tid and str(h.get("use", "home")) != "furniture_maker" and int(Play.homes.get(Play.plot_id(h), 0)) > 0 and int(h.get("level", 1)) <= 2)
	live.sort_custom(func(a, b): return (1 if str(a.get("use", "home")) == "home" else 2 if str(a.use) == "woodcutter" else 3) < (1 if str(b.get("use", "home")) == "home" else 2 if str(b.use) == "woodcutter" else 3))
	if QA.has("after"):
		print("Furniture: after loading: %d families have a piece, %d lie there, %d on the road" % _state(tid))
		ok(int(_state(tid)[0]) > 0, "the pieces are still in their homes after loading")
		for d in 6:
			_day()
			_say(tid, d)
		var nn: Dictionary = f.need_tally([tid], "furniture")
		ok(int(nn.got) >= mini(int(nn.wanted), 3 * _makers(tid)) and LiveFish.balance(LiveFish.towns[tid]).ok, "six days on: %d a day wanted, %d got; every crate is somewhere" % [int(nn.wanted), int(nn.got)])
		print("Furniture: %s" % ("PASS" if fails == 0 else "%d WRONG" % fails))
		m.get_tree().quit(0 if fails == 0 else 1)
		return
	print("Furniture: town %d, %d plain homes, levels %s" % [tid, live.size(), str(f.town_sum[tid].levels)])
	# 1. two houses become furniture makers' by clicks
	f.set_tool("use")
	f.game_ui.update()
	var M = f.game_ui.function_menu
	ok(M.squares.has("furniture_maker"), "it has a square in the menu of functions")
	var ids := []
	for h0 in live:
		if ids.size() == 3:
			break
		f.set_tool("")                                         # (the menu of the last house stands where the next one is)
		f.set_tool("use")
		f.game_ui.update()
		QA.look(m, f._g3(h0.m, 0.0), 200.0, -62.0, 60.0)
		await _frames(4)
		await _click(m.cam.unproject_position(f._g3(h0.m, 3.0)))
		var h = f.picked_house()
		if h == null or h.m != h0.m:
			print("Furniture: (another house stands before that one: the next)")
			continue
		f.game_ui.update()
		await _frames(3)
		await _click(M.squares["furniture_maker"].get_global_rect().get_center())
		if str(f.picked_house().get("use", "")) == "furniture_maker":
			ids.append(f.house_id(f.picked_house()))
	ok(ids.size() == 3, "three houses are made furniture makers' by clicks: %s" % str(ids.size()))
	for i in 4:
		await _frames(1)
	var b := Towns.book(tid)
	var days := int(QA.arg("days", "16"))
	var since := {}                                            # a family that lacks one -> for how many sunrises running
	var long := 0
	for d in days:
		_day()
		_say(tid, d)
		since = _still(tid, since)
		if d >= 6:                                               # (the makers begin with nothing: a week to catch up)
			for id in since:
				if int(since[id]) > 1 and int(LiveFish.there(LiveFish.towns[tid]).get("furniture", 0)) > 0:
					long += 0 if str(_at_five.get(id, "")).contains('"food"') else 1   # (its grown-up was out buying food until the evening: it goes the next day)
					print("Furniture: (%s goes without for the %dth sunrise; at 17:00 it %s)" % [id, int(since[id]), str(_at_five.get(id, "was not in the plan"))])
		await _frames(1)
	# (28 Dec 2026: this asked for as many pieces a day as are wanted. A house that has just moved up asks at sunrise and has its piece by the evening, so one short is no fault; one that goes without while
	# pieces lie ready is: families with no food for the day never went)
	ok(long == 0, "nobody goes without for a second day while pieces lie ready (%d times)" % long)
	var T: Dictionary = LiveFish.towns[tid]
	var got := _sum(tid, "bought", days)
	ok(got > 0 and _sum(tid, "made", days) >= got, "pieces are made (%d) and fetched (%d)" % [_sum(tid, "made", days), got])
	var n: Dictionary = f.need_tally([tid], "furniture")
	ok(int(n.got) >= mini(int(n.wanted) - ceili(since.size() / float(Furniture.lasts("furniture"))), 3 * _makers(tid)), "%d a day are wanted, %d got (%d families make 3 each)" % [int(n.wanted), int(n.got), _makers(tid)])
	ok(LiveFish.balance(T).ok, "every crate is somewhere")
	var hm = f.plots.houses.filter(func(h): return h.kind != "annex" and f.house_id(h) == ids[0])[0] if not ids.is_empty() else null
	if hm != null:
		print("Furniture: the maker's card: ", JSON.stringify(f.card_facts(hm)).left(1500))
	# 2. a limit: they rest
	Limits.of(b).limits["furniture"] = 5
	for d in 8:
		_day()
	_say(tid, days + 8)
	ok(int(LiveFish.there(T).get("furniture", 0)) <= 5 + 6, "with a limit of 5 they rest: %d lie there" % int(LiveFish.there(T).get("furniture", 0)))
	Limits.of(b).limits["furniture"] = 40
	# 3. a boat to the second town: it gets a store house and four families at level 3 when it has none
	var to := -1
	for o in Towns.ids():
		if int(o) != tid and f.docks_by_town().has(o) and to < 0:
			var there: Array = f.plots.houses.filter(func(h): return h.kind != "annex" and int(h.get("town", 0)) == int(o))
			if f.town_stores(o).is_empty():
				Towns.book(int(o)).purse = int(Towns.book(int(o)).purse) + 500
				Towns.book(int(o)).stock["stone"] = 60
				Towns.book(int(o)).stock["wood"] = 60
				f.show_town(int(o))
				for i in 160:
					if f.place_service("store_house", (Towns.book(int(o)).at as Vector2) + Vector2.from_angle(TAU * i / 16.0) * (6.0 + 3.0 * (i / 16))) == "":
						break
				f.show_town(tid)
			for h in there.slice(0, 4):
				f.households.house_levels[f.house_id(h)] = 3
				h["level"] = 3
			print("Furniture: second town %d: %d houses, store houses %s, levels %s" % [int(o), there.size(), str(f.town_stores(o)), str(f.town_sum[o].levels)])
	for o in Towns.ids():
		if int(o) != tid and f.docks_by_town().has(o) and not f.town_stores(o).is_empty() and to < 0:
			to = int(o)
	if to >= 0:
		var r: Dictionary = {"why": "no boat"}
		for old in Routes.from_town(tid).slice(int(Routes.cfg.most_routes) - 1):   # (room for one more)
			Routes.remove(int(old.id))
		for boat in Routes.cfg.boats:
			var bb: Dictionary = f.boat_book(tid)
			bb["boats"] = bb.get("boats", {})
			bb.boats[boat] = int(b.boats.get(boat, 0)) + 1
			r = Routes.add(tid, to, "furniture", str(boat), f.docks_by_town(), {})
			print("Furniture: with a %s: %s" % [str(boat), "yes" if str(r.why) == "" else str(r.why)])
			if str(r.why) == "":
				break
		ok(str(r.why) == "", "a route of furniture is set up: %s" % str(r.why))
		for d in 14:
			_day()
			await _frames(1)
		_say(to, 99)
		ok(_sum(to, "route_in", 14) > 0, "it brings %d pieces to the second town" % _sum(to, "route_in", 14))
		var tn: Dictionary = f.need_tally([to], "furniture")
		print("Furniture: second town: wanted %d, got %d, fetched %d, levels %s" % [int(tn.wanted), int(tn.got), _sum(to, "bought", 14), str(f.town_sum[to].levels)])
		ok(int(tn.wanted) == 0 or _sum(to, "bought", 14) > 0, "and its families from level 3 up fetch it at the store house")
	else:
		print("Furniture: no second town with a dock and a store house here")
	# 4. saved (then: --qasave=furniture_check --after)
	ok(SaveGame.save(f, "furniture_check"), "saved")
	print("Furniture: at the save: %d families have a piece, %d lie there, %d on the road" % _state(tid))
	print("Furniture: %s" % ("PASS" if fails == 0 else "%d WRONG" % fails))
	m.get_tree().quit(0 if fails == 0 else 1)


func _day() -> void:
	var was := 24.0
	for i in 160:
		f._play_tick(float(Coin.cfg.rent.every_seconds) / 160.0)
		if was < 17.0 and f.live_hour() >= 17.0:                 # (after the last look at who goes: how each family stands that is still due)
			var T: Dictionary = LiveFish.towns[int(Towns.active)]
			_at_five = {}
			for e in T.plan.get("fetch", {}).get("furniture", []):
				if Furniture.due(T, "furniture", str(e[0])):
					_at_five[str(e[0])] = "%s, crates in its larder %d, on the road %s; pieces at its doors %s" % ["has been shopping" if T.shopped.has(e[0]) else "has not been shopping", LiveFish._larder_n(T, str(e[0])),
						str(T.loads.filter(func(ld): return str(ld.get("fam", "")) == str(e[0])).map(func(ld): return ["piece" if ld.has("piece") else "food", str(ld.leg), snappedf(float(ld.left), 0.1), snappedf(float(ld.arrive), 0.1)])),
						str((e[1] as Array).map(func(o): return LiveFish.held_food(T, str(o[1]), "furniture")))]
		was = f.live_hour()


func _sum(tid: int, why: String, days: int) -> int:
	var n := 0
	for v in Records.series([tid], "furniture", why, days).values:
		n += int(v)
	return n


func _say(tid: int, d: int) -> void:
	var n: Dictionary = f.need_tally([tid], "furniture")
	var T: Dictionary = LiveFish.towns[tid]
	print("Furniture: day %d, town %d: wanted %d got %d; made %d fetched %d; lying %d; timber %d; rent %d; level 4 houses %d; %s" % [d, tid, int(n.wanted), int(n.got), _sum(tid, "made", 1), _sum(tid, "bought", 1), int(LiveFish.there(T).get("furniture", 0)),
		int(Towns.book(tid).stock.get("wood", 0)), int(Towns.book(tid).last_rent), int(f.town_sum[tid].levels.get(4, 0)), _lacking(tid)])


func _makers(tid: int) -> int:
	var n := 0
	for h in f.plots.houses:
		if h.kind != "annex" and int(h.get("town", 0)) == tid and str(h.get("use", "home")) == "furniture_maker":
			n += int(Play.homes.get(Play.plot_id(h), 0))
	return n


## The families that ask for a piece and have none: how many, and of those how many live too far from every maker.
func _lacking(tid: int) -> String:
	var T: Dictionary = LiveFish.towns[tid]
	var can := {}
	for e in T.plan.get("fetch", {}).get("furniture", []):
		can[e[0]] = true
	var n := 0
	var far := 0
	for hid in f.fam_by_house:
		if int(f.house_town.get(hid, -1)) == tid:
			for fam in f.fam_by_house[hid]:
				if fam.needs.has("furniture") and not bool(fam.needs.furniture.met):
					n += 1
					if not can.keys().any(func(k): return str(k).begins_with(str(hid) + "/")):
						far += 1
	return "%d families lack one, %d of them out of reach" % [n, far]


## Who lacks one now, and for how many sunrises running (of those whom the day's plan knows: a house that moves up at sunrise is in the next day's).
func _still(tid: int, was: Dictionary) -> Dictionary:
	var out := {}
	var known := _asked
	_asked = {}
	for e in LiveFish.towns[tid].plan.get("fetch", {}).get("furniture", []):
		_asked[str(e[0])] = true
	for hid in f.fam_by_house:
		if int(f.house_town.get(hid, -1)) == tid:
			for i in f.fam_by_house[hid].size():
				var fam: Dictionary = f.fam_by_house[hid][i]
				if fam.needs.has("furniture") and not bool(fam.needs.furniture.met):
					var id := "%s/%d" % [str(hid), i]
					out[id] = int(was.get(id, 0)) + 1 if known.has(id) else 1
	return out


func _state(tid: int) -> Array:
	var T: Dictionary = LiveFish.towns[tid]
	return [(T.get("pieces", {}).get("furniture", {}) as Dictionary).size(), int(LiveFish.there(T).get("furniture", 0)), T.loads.filter(func(ld): return ld.has("piece")).size()]


func _frames(n: int) -> void:
	for i in n:
		await m.get_tree().process_frame


func _mouse(at: Vector2) -> void:
	at = m.get_viewport().get_screen_transform() * at
	var e := InputEventMouseMotion.new()
	e.position = at
	e.global_position = at
	Input.parse_input_event(e)
	await _frames(3)


func _click(at: Vector2) -> void:
	await _mouse(at)
	at = m.get_viewport().get_screen_transform() * at
	for down in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.position = at
		e.global_position = at
		e.pressed = down
		Input.parse_input_event(e)
		await _frames(3)
