@abstract
extends "res://scripts/field/field_screens.gd"
## The field: the daily rules (F3). Families, needs, trade, carrying, building works, live goods, day by day.
## Part of PlotField: see field_base.gd.

var _works_done := {}                        # U1: houses whose work finished in this look at the families
var level_log: Array = []                    # G8: each town level reached, in words (for the scripted game)
var upgrades_today := {}                     # G7: town id -> families moved up since the last rent day
var left_note := ""
var _cam_t := 0.0
var _count_t := 0.0                        # U1: real seconds since the countdown to the next family was last written
var _tick_frame := -1                       # U1: the frame in which the clock last went on, and whether a test runs it on by itself
var _tick_whole := false
var _stock_fed := {}                          # town id -> families fed today from the settlers' own food (T2)
static var _pointed := 0
var _haul_spot_memo := {}
var _land_effort := {}
var ship_note := ""
var _night_trade := {}                       # T8: town id -> {"sig", "w"}: its trades worked out during the night
var night_hits := 0                          # T8: sunrises that used the night's work (for the tests)
var night_runs := 0
var house_fn := {}                       # F3: house id -> its function, for the upgrade's boat requirements
## W1 (v1.225): is this spot land or a breakwall (for calm water: what blocks the view out to sea)? Piers on posts do not.
var _walls_for := ""
var _walls := []
## W1: how calm the water is at a spot ("open", "half", "calm"), remembered until a wall, dock or pier changes.
var _calm_cache := {}
var _calm_sig := ""
var _calm_segs := PackedVector2Array()    # BW1: what stands in the waves' way (Calm.segments), and what was worked out for it
var _calm_spots := {}


## W2: the ids of the houses that draw from this cistern (as the household rules last found them).
func cistern_houses(s: Dictionary) -> Array:
	return households.cistern_fed.get(str(s.at), [])


## W2: is this house on rainwater alone, and at the level where that holds it?
func house_capped(id: String, level: int) -> bool:
	return Cisterns.capped(str(households.water_from.get(id, {}).get("by", "")), level)


## O1 (v1.215): where a house touches a piazza or piazzetta: {"at": the point of the piazza's edge in front of
## it, "dir": from there into the piazza, "piazza": the piazza's centre}, or {} if it touches none.
func osteria_front(h: Dictionary) -> Dictionary:
	var R: Dictionary = Uses.cfg.get("osteria_house", {})
	var tol := float(R.get("touch_m", 1.5))
	var best := {}
	var bd := INF
	for sv in services:
		if not Towns.has_piazza(str(sv.kind)) or sv.has("site") or sv.has("house"):
			continue
		var c: Vector2 = sv.at
		for v in h.get("poly", []):
			var d := (v as Vector2).distance_to(c) - Towns.rim(c, ((v as Vector2) - c).angle())
			if d <= tol and d < bd:
				bd = d
				var mid: Vector2 = h.get("c", h.m)
				var a := (mid - c).angle()
				var q := c + Vector2.from_angle(a) * (Towns.rim(c, a) - 0.4)
				best = {"at": q, "dir": (c - q).normalized(), "piazza": c, "town": int(sv.get("town", 0))}
	return best


func _point_uses_here() -> void:
	if _pointed != get_instance_id() or Households.level_at.is_null():   # after a load the old field is gone: point at this one (v1.330: known by its number, as asking a rule whose field is gone is an error itself)
		_pointed = get_instance_id()
		Uses.piazza_touch = _touches_piazza                    # A4: named functions, never "func(...): ..." here: a nameless one that another script keeps can crash the game as it closes (claude/engine-facts.md)
		Households.level_at = feet().stand                     # W1: the height somebody at a spot stands at (P1: on a deck, its planks)
		Households.deck_at = feet().deck_at
		Households.dry = feet().dry                            # P1: nobody wades to a lane
		Households.round_it = feet().round
		Households.clear = feet().clear
		Households.beside = feet().beside
		Households.steepest = feet().steepest
		Households.no_way = feet().note
		Movers.across = feet().across


func _touches_piazza(h: Dictionary) -> bool:
	return not osteria_front(h).is_empty()


## O1: keep one osteria record at the piazza's edge for each osteria house, and none for any other house.
func _sync_osteria_houses() -> void:
	_point_uses_here()
	var want := {}
	for h in plots.houses:
		if h.kind != "annex" and str(h.get("use", "home")) == "osteria_house":
			var f := osteria_front(h)
			if not f.is_empty():
				want[house_id(h)] = f
	var changed := false
	for i in range(services.size() - 1, -1, -1):
		var sv: Dictionary = services[i]
		if sv.has("house") and (not want.has(str(sv.house)) or (want[str(sv.house)].at as Vector2).distance_to(sv.at) > 0.5):
			_place_gone(i)
			services.remove_at(i)
			changed = true
	for id in want:
		if not services.any(func(sv): return str(sv.get("house", "")) == str(id)):
			var f: Dictionary = want[id]
			services.append({"kind": "osteria", "at": f.at, "y": height((f.at as Vector2).x, (f.at as Vector2).y), "town": int(f.town), "house": str(id), "dir": f.dir})
			changed = true
	if changed:
		_save_services()
		services_changed.call_deferred()


func _carry_place(key: String, _tid: int) -> String:
	if key.begins_with("site:"):                              # O11 step 6
		return str(RealCarry.cfg.card.site)
	if key.begins_with("aside:"):                             # (set aside for a site in this store house, else on the heap)
		var at = live_spot(key, LiveFish.towns.get(_tid, {}))
		for s in services:
			if at != null and (s.at as Vector2).distance_squared_to(at) < 1.0 and Trades.cfg.stores.has(str(s.kind)):
				return "the " + str(Households.cfg.services[str(s.kind)].name).to_lower()
		return str(RealCarry.cfg.card.heap)
	if key.begins_with("quay:") or key.begins_with("land:boat:"):
		return str(RealCarry.cfg.card.quay)
	if key.begins_with("land:works:"):                        # (O11: what a kiln or a mill has made)
		return _carry_place(StockLive.OWN[0] + ":" + key.get_slice(":", 2).get_slice("#", 0), _tid)
	if key.begins_with("land:"):                              # O11 step 8: only what came by boat starts at a boat; all else at its maker's house
		for L in LiveFish.towns.get(_tid, {}).get("plan", {}).get("landings", []):
			if "land:" + str(L.house) == key and str(L.get("park", "anchor")) == "house":
				return _house_of(key.substr(5).get_slice("#", 0))
		return str(RealCarry.cfg.card.landing)
	if key.begins_with("home:"):
		return str(RealCarry.cfg.card.home)
	if key == StockLive.HEAP:
		return str(RealCarry.cfg.card.heap)
	var i := int(key.get_slice(":", 1))
	if key.get_slice(":", 0) in StockLive.OWN:                 # O11 step 5: the door of a works or a workshop, by its spot
		var at = live_spot(key, LiveFish.towns.get(_tid, {}))
		i = -1
		for k in services.size():
			if at != null and (services[k].at as Vector2).distance_squared_to(at) < 0.25:
				i = k
		if i < 0:
			for h in plots.houses:
				if at != null and str(h.get("kind", "")) != "annex" and (h.m as Vector2).distance_squared_to(at) < 0.25:
					return _house_of(house_id(h))
			return str(RealCarry.cfg.card.workshop)
	return "the " + str(Households.cfg.services[str(services[i].kind)].name).to_lower() if i >= 0 and i < services.size() else "a building"


## O11 step 8: what the family of a house does, in one word ("potter"), "" = nothing of its own.
func job_of(hid: String) -> String:
	for h in plots.houses:
		if str(h.get("kind", "")) != "annex" and house_id(h) == hid:
			var T = Trades.cfg.trades.get(str(h.get("use", "home")), {})
			return str(T.get("job", "")).to_lower().trim_suffix(" (placeholder)") if T is Dictionary else ""
	return ""


func _house_of(hid: String) -> String:
	var j := job_of(hid)
	return str(RealCarry.cfg.card.house_of).replace("{job}", j) if j != "" else "a house"


func _cart_way(a: Vector2, b: Vector2) -> bool:
	walk_facts()                                              # (F1: forgets the ways found on another map)
	var k := "%s>%s" % [a.snapped(Vector2.ONE), b.snapped(Vector2.ONE)]
	if not _cart_ways.has(k):
		if _ways_open:                                         # (as in track_way: it only says that it will want to know)
			_ways_wanted.append([a, b, "can"])
			return true
		_cart_ways[k] = Movers.route(walk_map(), a, b, float(Carrying.cfg.get("cart_grade", 0.2))).size() >= 2
	return _cart_ways[k]


func _osteria_looks() -> Dictionary:
	ShopFronts.ready()
	var out := {}
	var by_id := {}
	for h in plots.houses:
		if h.kind != "annex" and str(h.get("use", "home")) == "osteria_house":
			by_id[house_id(h)] = h
	var svs := services.filter(func(sv): return sv.has("house") and by_id.has(str(sv.house)))
	svs.sort_custom(func(x, y): return str(x.house) < str(y.house))
	var used_by_town := {}
	for sv in svs:
		var h: Dictionary = by_id[str(sv.house)]
		var f := shop_front_for(h, sv, used_by_town.get_or_add(int(sv.get("town", 0)), {}))
		if not f.is_empty():
			out[str(sv.house)] = f
	return out


## The town as the household rules want it (scripts/households.gd): lanes with heights, the
## houses that stand now with how many floors hold families, and the services.
func households_town() -> Dictionary:
	_sync_osteria_houses()
	var W := walk_facts()
	var houses := []
	var _real := []
	for hi in plots.houses.size():
		var h: Dictionary = plots.houses[hi]
		if h.kind == "annex":
			continue
		_real.append(hi)
		# one family per home floor; the ground floor is not a home in a house of two floors or more (as in growth.gd)
		var homes: int = int(h.get("families", maxi(1, int(h.floors) - 1)))
		house_fn[house_id(h)] = str(h.get("use", "home"))         # F3
		houses.append({"id": house_id(h), "at": h.m, "y": float(h.get("floor_y", 0.0)) if hill else 0.0, "home_floors": homes, "function": h.get("use", "home"), "near": _near_with_landing(h), "level": households.house_level_peek(house_id(h))})   # F3: the fishing house's boats follow its level
	house_town = {}
	# F1: every house carries the town it was approved for
	for k in houses.size():
		houses[k]["town"] = int(plots.houses[_real[k]].get("town", 0))
		house_town[houses[k].id] = int(houses[k].town)
	return {"lanes": W.lanes, "piazzas": W.piazzas, "walk_key": W.walk_key, "houses": houses, "services": (W.services as Array).duplicate()}


## Is this site joined by lanes to the well of the town that founds it (T2)? Carriers walk the lanes.
func site_connected(s: Dictionary) -> bool:
	var w := Towns.well_of(int(s.site.get("from", 0)), services)
	if w < 0:
		return false
	walk_map()
	var dist := households.effort_map([str(services[w].kind)], [services[w]])
	return Households.over(dist, households.hooks(s.at, float(s.get("y", 0.0)))) < INF


## The families of a town with no job: plain homes that are not a stall's seller (T2).
## Returns plot ids, the furthest from the town's well first.
## C1: what a town's day needs to know about its carriers: its mules and carts (from what is built), and what waits at its makers' houses (O11 step 8: their work is not reckoned here any more:
## they carry it, LiveFish).
func carry_for(tid: int, svs: Array) -> Dictionary:
	if not Towns.on:
		return {}
	var mules_n := 0                                         # M1: each stable brings its own number of mules
	var sheds := 0
	var keys := {}                                           # mules plan C1: locks hold only for buildings that still stand
	for s in svs:
		if s.has("site"):
			continue
		mules_n += Carrying.stable_mules(str(s.kind))
		sheds += 1 if str(s.kind) == "cart_shed" else 0
		keys[Carrying.key_service(s.at)] = true
	for h in plots.houses:
		if h.has("pid"):
			keys[Carrying.key_house(house_id(h))] = true
	Carrying.drop_locks(Towns.book(tid), "mule", keys, mules_n)
	Carrying.drop_locks(Towns.book(tid), "cart", keys, Carrying.carts(sheds))   # SH1
	Carrying.drop_locks(Towns.book(tid), "porter", keys, 1 << 30)   # (their number changes from day to day: how many there really are is asked in the plan)
	return {"carry": {"mules": mules_n, "carts": Carrying.carts(sheds), "queue": StockLive.queue(LiveFish.towns[tid]) if LiveFish.towns.has(tid) else {}}}


## Mules plan C1: how many mules a town has.
func town_mules(tid: int) -> int:
	var n := 0
	for s in services:
		if Carrying.is_stable(str(s.kind)) and not s.has("site") and int(s.get("town", 0)) == tid:
			n += Carrying.stable_mules(str(s.kind))
	return n


## O11 step 4: where a town without a store house has its loose heap: at its well, else where it was founded.
func heap_spot(tid: int) -> Vector2:
	for s in services:
		if Towns.is_well(str(s.kind)) and not s.has("site") and int(s.get("town", 0)) == tid:
			return s.at
	return Towns.book(tid).at


func jobless_homes(tid: int) -> Array:
	var sellers := {}
	for st in trade.get("stalls", []):
		sellers[str(st.seller)] = true
	var out := []
	var well: Vector2 = Towns.book(tid).at
	for h in plots.houses:
		if h.kind == "annex" or str(h.get("use", "")) != "home" or sellers.has(house_id(h)):
			continue
		if int(h.get("town", 0)) != tid or int(Play.homes.get(Play.plot_id(h), 0)) <= 0:
			continue
		for k in int(Play.homes[Play.plot_id(h)]):
			out.append([-(h.m as Vector2).distance_to(well), Play.plot_id(h)])
	out.sort_custom(func(a, b): return a[0] < b[0])
	return out.map(func(e): return e[1])


## The end of a rent day at every outpost: the workers who went and what the boat brought home.
## P1: the end of the day: every town writes down what it made, used and holds, and who stood
## idle and why (Records has the rule; this gathers what the outposts, routes and building say).
func records_day() -> void:
	if not Records.on:
		return
	Records.today += 1
	for tid in Towns.ids():
		var b := Towns.book(tid)
		Choices.tidy(b, _stands)                               # O12
		var idle := []
		for s in services:                                    # outposts that brought nothing home
			if s.has("outpost") and int(s.outpost.home) == tid and str(s.outpost.get("last", {}).get("why", "")) != "":
				var K: Dictionary = Outposts.cfg.kinds[s.outpost.kind]
				var why := str(s.outpost.last.why)
				var reason := "store_full" if why.contains("at its limit") else "no_workers" if why.begins_with("No ") else ("no_coin" if why.contains("cannot pay") else ("no_boat" if why.contains("dock") else "out_of_reach"))
				idle.append({"good": str(K.good), "reason": reason, "soft": reason == "store_full", "n": int(s.outpost.workers), "at": s.at, "id": "outpost", "words": "The %s brought nothing home: %s" % [str(K.name), why]})
		for r in Routes.list:                                  # boats that sailed empty
			if int(r.from) == tid and int(r.get("short", 0)) > 0:    # C3: the carriers could not load or land it all
				var q_at: Vector2 = b.at
				var qd = _dock_of(tid)
				if qd != null:
					q_at = qd.at
				var sg := str(r.good)
				idle.append({"good": sg if Records.is_stored(sg) else Records.day_key(sg), "reason": "no_carrier", "n": int(r.short), "at": q_at, "id": "route %d" % int(r.id),
					"words": ("%d %s for %s stayed behind: waiting for a carrier on the way" if Routes.is_land(r) else "%d %s for %s stayed on the quay: waiting for a carrier to load or land it") % [int(r.short), str(Routes.cfg.goods[r.good].name), str(Towns.book(int(r.to)).name)]})
			if int(r.from) == tid and bool(r.get("no_dock", false)):   # X1: stone or timber with no dock at one end
				var nd_at: Vector2 = b.at
				var nd = _dock_of(tid)
				if nd != null:
					nd_at = nd.at
				idle.append({"good": str(r.good) if Records.is_stored(str(r.good)) or Routes.is_coin(str(r.good)) else Records.day_key(str(r.good)), "reason": "no_boat", "n": 1, "at": nd_at, "id": "route %d" % int(r.id),
					"words": "The %s route to %s has stopped: %s. Build a dock there, or delete the route and set it up with a gozzo" % [str(Routes.cfg.goods[r.good].name), str(Towns.book(int(r.to)).name), Routes.no_dock_words(int(r.get("no_dock_town", r.to)), town_names())]})
			if int(r.from) == tid and (bool(r.get("no_depth", false)) or bool(r.get("no_berth", false))):   # H2
				var bd = _dock_of(tid)
				var bt := int(r.get("berth_town", tid))
				idle.append({"good": str(r.good) if Records.is_stored(str(r.good)) or Routes.is_coin(str(r.good)) else Records.day_key(str(r.good)), "reason": "no_boat", "n": 1, "at": bd.at if bd != null else b.at, "id": "route %d" % int(r.id),
					"words": ("The %s route to %s did not sail: %s" % [str(Routes.cfg.goods[r.good].name), str(Towns.book(int(r.to)).name), Routes.no_depth_words(bt, str(r.boat), town_names()) if bool(r.get("no_depth", false)) else Routes.no_berth_words(bt, town_names())])})
			if int(r.from) == tid and bool(r.get("empty", false)) and int(r.get("short", 0)) == 0 and not bool(r.get("no_dock", false)):
				var dock_at: Vector2 = b.at
				if _dock_of(tid) != null:
					dock_at = _dock_of(tid).at
				var rg := str(r.good)
				idle.append({"good": rg if Records.is_stored(rg) else Records.day_key(rg), "reason": "nothing_to_sell", "n": 1, "at": dock_at, "id": "route %d" % int(r.id),
					"words": "The boat to %s sailed empty: no spare %s to carry" % [str(Towns.book(int(r.to)).name), str(Routes.cfg.goods[r.good].name)]})
		if home_short.has(tid):                                # homes waiting for materials
			idle.append({"good": "wood" if str(home_short[tid]).contains("wood") else "stone", "reason": "no_input", "n": 1, "at": b.at, "id": "homes", "words": "No new homes: %s" % str(home_short[tid])})
		if BuildLive.on():                                       # O11 step 6
			var late := BuildLive.late(tid)
			if not late.is_empty():
				idle.append({"good": "stone", "reason": "no_carrier", "n": late.size(), "at": BuildLive.orders[late[0]].at, "id": "sites",
					"words": "%d building site%s waiting for a carrier" % [late.size(), " is" if late.size() == 1 else "s are"]})
		# O11 step 8: what still waited for a carrier at dusk, heap by heap
		var LT := CarryNow.town(tid)
		for w in CarryNow.last_day(LT).get("late_at", []) if BuildLive.on() else []:
			if str(w.at).begins_with("aside:") or float(w.since) < float(RealCarry.cfg.waits.red_after_h):   # (building sites have their own line)
				continue
			var wat = live_spot(str(w.at), LT)
			if wat != null:
				idle.append({"key": str(w.good), "good": str(w.good), "reason": "no_carrier", "n": int(w.n), "at": wat, "id": "waits %s" % str(w.at), "words": "%s: %s" % [Records.name_of(str(w.good)).capitalize(), str(RealCarry.cfg.waits.words[w.why]) % int(w.n)]})
		var shipped := shipped_today(tid)
		var work: Dictionary = (trade_by.get(tid, {}) as Dictionary).duplicate()
		work["kept"] = b.get("carry_note", {})                 # issue 19
		var makers: Array = (work.get("makers", []) as Array).duplicate()
		for s in services:                                    # P3: the outposts that brought something home are makers too
			if s.has("outpost") and int(s.outpost.home) == tid and int(s.outpost.get("last", {}).get("made", 0)) > 0:
				makers.append({"good": str(s.outpost.last.good), "stored": true, "job": "The %s" % str(Outposts.cfg.kinds[s.outpost.kind].name), "id": "outpost", "at": s.at, "n": 0, "made": int(s.outpost.last.made)})
		work["makers"] = makers
		var entry := Records.close(tid, Records.today, b.stock, int(b.purse), work, idle, shipped)
		for key in entry.get("goods", {}):                    # v1.170: how many families wanted what this good gives, and how many got it
			var nt := need_tally([tid], str(key))
			if not nt.is_empty():
				entry.goods[key]["wanted"] = int(nt.wanted)
				entry.goods[key]["got"] = int(nt.got)
		_live_told(tid, entry)
		if not entry.is_empty():                               # v1.172: the day's store houses and carrying, so the chain screen can look back
			entry["stores"] = Chain.stores_today(self, tid)
			entry["carry"] = Chain.carry_today(self, tid)


## O5 (28 Dec 2026): in the entry just written from the day's sum, the foods take what really became of them, crate by crate (the live day ended a moment
## ago: live_tick). With the records off the count starts again all the same.
func _live_told(tid: int, entry: Dictionary) -> void:
	if LiveFish.on() and LiveFish.towns.has(tid):
		Records.live_day(entry, LiveFish.close_day(LiveFish.towns[tid]), trade_by.get(tid, {}))


## One day at every construction site (T2): carriers bring stone and coin from the town that
## founds it (out of that town's own stock and purse, F1); a finished site becomes a town.
## Returns what happened, in words ("" = nothing).
func sites_day() -> String:
	var said := ""
	for s in services:
		if not Founding.is_site(s):
			continue
		var from := int(s.site.get("from", 0))
		var fb := Towns.book(from)
		if bool(s.site.get("boat", false)):                      # J3: a site supplied by boat; nothing is carried along lanes
			if not Voyages.list.any(func(v): return (v.site as Vector2).distance_to(s.at) < 0.5):
				if Routes.list.any(func(r): return int(r.to) == int(s.town)):   # N37: a route brings it
					continue
				var bw := Founding.wants(s.site)
				said = "The new town's site waits for a boat: it still wants %d stone and %d coin. Send boats from a dock of %s." % [int(bw.stone), int(bw.coin), str(fb.name)]
			continue
		var conn := site_connected(s)
		var can_stone := int(fb.stock.get("stone", 0))
		var got := Founding.deliver(s.site, can_stone if not BuildLive.on() else 0, int(fb.purse), conn)
		var asked := found_ask(s) if BuildLive.on() and conn else 0
		Origins.pour(Stock.take(fb, "stone", int(got.stone), "founding_out", true), Origins.heap(s.site))   # M1: the site's stone keeps its origin
		fb.purse = int(fb.purse) - int(got.coin)
		Records.note(int(fb.id), "stone", "founding_out", int(got.stone))
		Records.note(int(fb.id), "coin", "founding_out", int(got.coin))
		if not conn:
			said = "The new town's site is waiting: no lane joins it to %s. Draw one with Roads." % (str(fb.name) if str(fb.name) != "" else "the town")
		elif Founding.done(s.site):
			var free := jobless_homes(from).size()
			BuildLive.used(str(s.site.get("key", "")))
			s.erase("site")
			var nb := Towns.book(int(s.town))
			Founding.found(nb, free)
			Boatyard.found(boat_book(int(s.town)), "")
			said = "%s is founded! %d famil%s with no job will move there: approve plots round its well." % [str(nb.name) if str(nb.name) != "" else "A new town", int(nb.due), "y" if int(nb.due) == 1 else "ies"]
			_save_services()
			services_changed()
			refresh(false)
		else:
			var w := Founding.wants(s.site)
			said = ("Carriers took %d stone and %d coin to the new town's site; it still wants %d stone and %d coin." if not BuildLive.on() else "%d stone and %d coin leave for the new town's site; it still wants %d stone and %d coin.") % [int(got.stone) + asked, int(got.coin), int(w.stone), int(w.coin)]
	return said


## O11 step 6: the day's stone for a new town is set aside in the store of the one that founds it, and carried there by its people. Returns how much.
func found_ask(s: Dictionary) -> int:
	var fb := Towns.book(int(s.site.get("from", 0)))
	var on_way := int(s.site.get("coming", 0))
	var n := mini(int(Founding.cfg().stone_per_day) - on_way, mini(int(fb.stock.get("stone", 0)), int(Founding.wants(s.site).stone) - on_way))
	if n <= 0:
		return 0
	if not BuildLive.orders.has(str(s.site.get("key", ""))):
		s.site["key"] = BuildLive.order(int(fb.id), "found", "", s.at, {})
	BuildLive.ask(str(s.site.key), {"stone": n}, Stock.take(fb, "stone", n, "founding_out", true))
	Records.note(int(fb.id), "stone", "founding_out", n)
	s.site["coming"] = on_way + n
	return n


## O11 step 6: stone has come to a new town's site: it is laid down at its well.
func found_got(key: String) -> void:
	for s in services:
		if Founding.is_site(s) and str(s.site.get("key", "")) == key:
			var n := int(BuildLive.pour(key).get("stone", 0))
			s.site.stone = int(s.site.stone) + n
			s.site["coming"] = maxi(0, int(s.site.get("coming", 0)) - n)
			Origins.pour(BuildLive.orders[key].poured, Origins.heap(s.site))


## W1: the houses of a town that were to move up and could not be paid (Upgrades.waiting). (Never by asking Upgrades.may again: that counts the
## house as ready once more.)
func _waiting_in(tid: int) -> Array:
	return Upgrades.waiting.keys().filter(func(id): return int(house_town.get(id, 0)) == tid and not BuildingWorks.has(str(id)))


## W1: is a quay, pier or breakwall of this town still being built?
func has_site(tid: int) -> bool:
	return not site_list(tid).is_empty()


## W1, N17: everything still being built that wants stone or wood day by day, the first begun first: quays, piers, breakwalls and terraces. (tid = -1: of every town.)
func site_list(tid := -1) -> Array:
	var out := services.filter(func(s): return HarbourSite.waits(s) and (tid < 0 or int(s.get("town", 0)) == tid))      # (N11: a boat ramp wants nothing more)
	if not Terraces.at_work:
		return out
	var all := []
	for s in out + Terraces.walls.filter(func(w): return HarbourSite.is_one(w) and (tid < 0 or int(w.town) == tid)):
		all.append([float(s.site.get("since", 0.0)), all.size(), s])
	all.sort()
	return all.map(func(e): return e[2])


## W1: what it is called.
func works_name(s: Dictionary) -> String:
	return TerraceTool.say("name") if str(s.kind) == "terrace" else str(Households.cfg.services[s.kind].name)


## W1: before the families' day in a town with a harbour site: what its houses wait for was kept back, so those the player has clicked
## move up today if all of it is there now. (In a town without one a click that could not be paid is used up, as ever.)
func _clicked_before() -> void:
	for tid in Towns.ids():
		var mine := _waiting_in(tid).filter(func(id): return not bool(Upgrades.waiting[id].auto))
		if mine.is_empty():
			continue
		if has_site(tid):
			for id in mine:
				Upgrades.waiting[id]["kept"] = true
		var b := Towns.book(tid)
		for id in Upgrades.payable(mine.filter(func(i): return bool(Upgrades.waiting[i].get("kept", false))), b.stock, int(b.purse)):
			Upgrades.approve(str(id))


## W1: the stone and wood the houses of a town wait for: those that were to move up and lack nothing else, and the homes of the families that
## will come before the next day ends. A quay, pier or breakwall still being built leaves this much in store.
func houses_want(tid: int) -> Dictionary:
	var book := Towns.book(tid)
	var out := Upgrades.holds(_waiting_in(tid), book.stock, int(book.purse))
	var n := 0
	var wait := arrival_wait(tid)                                # (in seconds of the game, at any speed and also while it is paused)
	if wait > 0.0:
		n = mini(int(Play.room_by.get(tid, 0)), ceili(float(Coin.cfg.rent.every_seconds) / wait))
	for k in n:
		var cost := Towns.trim(Play.home_cost(Play.families(tid) + int(Play.waiting_by.get(tid, 0)) + k), tid)
		out.stone += int(cost.get("stone", 0))
		out.wood += int(cost.get("wood", 0))
	return out


## W1: what a town can spare for its harbour sites.
func site_spare(tid: int) -> Dictionary:
	var b := Towns.book(tid)
	return HarbourSite.spare(b.stock, houses_want(tid), Limits.of(b).reserves)


## W1: goods go from a town's store into a site.
func _into_site(s: Dictionary, good: String, n: int) -> void:
	if n <= 0:
		return
	var b := Towns.book(int(s.get("town", 0)))
	var parts := Stock.take(b, good, n, "site", true)
	if good == "stone":
		Origins.pour(parts, Origins.heap(s.site))   # (it keeps the island it came from)
	Records.note(int(b.id), good, "building", n)
	s.site[good] = int(s.site.get(good, 0)) + n


## O11 step 6: the same goods are set aside in the store for the site, and carried there; what has come is built in at dawn (harbour_sites_day).
func ask_site(s: Dictionary, good: String, n: int) -> void:
	if not BuildLive.on() or not StockLive.has(good):
		_into_site(s, good, n)
		return
	if n <= 0:
		return
	var b := Towns.book(int(s.get("town", 0)))
	if not BuildLive.orders.has(str(s.site.get("key", ""))):
		s.site["key"] = BuildLive.order(int(b.id), "site", "", site_foot(s), {})
	BuildLive.ask(str(s.site.key), {good: n}, Stock.take(b, good, n, "site", true))
	Records.note(int(b.id), good, "building", n)
	var way: Dictionary = s.site.get_or_add("coming", {})
	way[good] = int(way.get(good, 0)) + n


## W1: a quay, pier or breakwall is begun with too little stone or wood in store: its coin is paid, what the town can spare goes in at
## once, the rest is carried there day by day. Returns what to say.
func begin_site(placed: Dictionary) -> String:
	var b := Towns.book(int(placed.town))
	var coin := int(placed.site.price.coin)
	b.purse = int(b.purse) - coin
	if coin > 0:
		Records.note(int(b.id), "coin", "building", coin)
	services.append(placed)
	LastActs.did("began: " + str(placed.kind), placed.at)
	var left := site_spare(int(placed.town))
	for o in site_list(int(placed.town)):                      # one begun before it is served first
		if not is_same(o, placed):
			var w := HarbourSite.lacks(o.site)
			for g in w:
				left[g] = maxi(0, int(left[g]) - int(w[g]))
	var want := HarbourSite.wants(placed.site)
	for g in want:
		ask_site(placed, g, mini(int(want[g]), int(left[g])))
	_save_services()
	_pier_sig = "-"
	_sync_pier_blocks()
	if str(placed.kind) in ["pier", "breakwall"]:             # BW1
		_built_out(placed)
	else:
		refresh(false)
	var name := str(Households.cfg.services[placed.kind].name)
	var got := {}
	for g in HarbourSite.GOODS:
		got[g] = int(placed.site.get(g, 0)) + int(placed.site.get("coming", {}).get(g, 0))
	return str(HarbourSite.cfg.words.begun) % [name, HarbourSite.words(got), HarbourSite.words(HarbourSite.lacks(placed.site)), str(b.name) if str(b.name) != "" else "the town"]


## W1: the day's loads to every town's harbour sites, out of its own store, refresh() asks for it once
## the families' day is done (_sites_due), so that the houses have paid for theirs. What is finished is a quay, pier or breakwall from now on.
func harbour_sites_day() -> void:
	var grew := false
	for tid in Towns.ids():
		var mine := site_list(tid)
		if mine.is_empty():
			continue
		var b := Towns.book(tid)
		var live := BuildLive.on()                               # O11 step 6: what has come since yesterday is built in now, and today's is set aside
		var steps := mine.map(func(s): return HarbourSite.step(s.site))
		var had := mine.map(func(s): return HarbourSite.share(s.site) > 0.0)
		var loads := HarbourSite.day(mine.map(func(s): return s.site), b.stock, site_spare(tid), mine.map(works_name),
			HarbourSite.kept(houses_want(tid), Limits.of(b).reserves))
		for i in mine.size():
			var s: Dictionary = mine[i]
			if HarbourSiteView.by_stones(s):                      # K-quay: what comes now is laid from now on, on top of what is laid by now
				HarbourSite.lay_from(s.site, float(HarbourSite.laid(s)[0]))
			if live:
				var came := {}
				if BuildLive.orders.has(str(s.site.get("key", ""))):
					came = BuildLive.pour(str(s.site.key))
					Origins.pour(BuildLive.orders[s.site.key].poured, Origins.heap(s.site))
				for g in came:
					s.site[g] = int(s.site.get(g, 0)) + int(came[g])
					s.site.coming[g] = int(s.site.coming.get(g, 0)) - int(came[g])
				if not came.is_empty():
					s.site["why"] = ""
				elif HarbourSite.on_way(s.site) > 0:                 # (what was asked yesterday is still on its way)
					s.site["why"] = "carry"
				for g in loads[i]:
					ask_site(s, g, int(loads[i][g]))
				s.site["came"] = came
			for g in (loads[i] if not live else {}):
				_into_site(s, g, int(loads[i][g]))
			grew = grew or (HarbourSite.step(s.site) != steps[i] if not HarbourSiteView.by_stones(s) else (HarbourSite.share(s.site) > 0.0) != had[i])   # (K-quay: a quay's bed is dug with the first stone)
			if HarbourSite.done(s.site):
				_site_done(s)
		for i in mine.size():                                     # K-quay: how far it is, over it: nothing else of it has to be drawn again
			if HarbourSite.is_one(mine[i]) and services_node != null:
				for q in services_node.get_children():
					if q.get_meta("svc_at", Vector2.INF) == mine[i].at and not q.is_queued_for_deletion():
						harbour_sites().say(q, mine[i])
	if grew:
		sync_pads()
		_lane_heights()
	_save_services()
	if Terraces.at_work:                                      # N17: a terrace whose last stone was laid today
		var t := terraces().go_on(true)
		if t != "":
			_sites_said += (" " if _sites_said != "" else "") + t


## Where the carriers bring its materials: dry ground by its beginning.
func site_foot(s: Dictionary) -> Vector2:
	if str(s.kind) == "terrace":
		return s.at
	var at := harbour_sites().spots(s, 1)
	return at[0] if not at.is_empty() else HarbourSiteView.start(s)[0]


## W1: it has everything: from now on it is what it was to be, as if it had been built today.
func _site_done(s: Dictionary) -> void:
	BuildLive.used(str(s.site.get("key", "")))
	if str(s.kind) == "terrace":                              # N17: the masons have the last of its stone to lay; then it is told (TerraceTool.go_on)
		TerraceTool.all_in(s)
		return
	s["paid"] = (s.site.price as Dictionary).duplicate()
	if HarbourSiteView.by_stones(s):                         # K-quay: the stones that came last are still to be laid
		s["laying"] = HarbourSite.last_part(float(s.get("area", 200.0)), float(HarbourSite.laid(s)[0]), bool(s.site.get("far_end", false)))
	elif str(s.kind) == "quay":
		quays().forget()
	s.erase("site")
	sync_pads()                                               # (boats kept off it already)
	var b := Towns.book(int(s.get("town", 0)))
	var said := str(HarbourSite.cfg.words.done) % [str(Households.cfg.services[s.kind].name), str(b.name) if str(b.name) != "" else "the town"]
	if str(s.kind) == "quay" and not quays().joined(s):
		said += " " + str(Quay.cfg.words.no_way)
	if str(s.kind) == "breakwall":
		for e in breakwalls().all():
			if e[0] == s:
				said += " " + breakwalls().words(e[1])
	_sites_said += (" " if _sites_said != "" else "") + said


## N11: a boat ramp is placed and paid for: how long the masons take (0 = it stands at once: a ramp of before the new stonework).
func ramp_secs() -> float:
	BoatRamp.ready()
	return float(BoatRamp.cfg.build.days) * float(Coin.cfg.rent.every_seconds) if hill and BoatRamp.on() and StoneRun.on("stone") else 0.0


## N11: asked in every picture: a boat ramp whose last stone lies is one from now on, for the boats, the winch and all rules.
func ramps_done() -> void:
	var said := ""
	for s in services:
		if s.has("site") and HarbourSite.timed_over(s):
			s.erase("site")
			var b := Towns.book(int(s.get("town", 0)))
			said = str(HarbourSite.cfg.words.done) % [str(Households.cfg.services[s.kind].name), str(b.name) if str(b.name) != "" else "the town"]
	if said == "":
		return
	_save_services()
	_moored_sig = ""
	refresh(false, _by_parts())
	note = said
	if game_ui:
		game_ui.toast(said)


## J4: every town's name by id, for the route lines.
func town_names() -> Dictionary:
	var out := {}
	for tid in Towns.ids():
		out[tid] = str(Towns.book(tid).name) if str(Towns.book(tid).name) != "" else "the town"
	for tid in town_sites():                                   # N37: and those still being built
		out[tid] = site_name(tid)
	return out


## K3: the store houses of a town, as [{"key": its place as text, "name": "store house 2"}].
func town_stores(tid: int) -> Array:
	var out := []
	for sv in services:
		if Trades.cfg.get("stores", {}).has(sv.kind) and not sv.has("site") and int(sv.get("town", 0)) == tid:
			out.append({"key": str(sv.at), "name": "%s %d" % [str(Households.cfg.services[sv.kind].name), out.size() + 1]})
	return out


## K3: a store's name from its key ("" = the quay / the stalls).
func store_name(tid: int, key: String, none: String) -> String:
	for st in town_stores(tid):
		if str(st.key) == key:
			return str(st.name)
	return none


## M1: a town's day, before its stone goes into the stock: every quarry family's pieces take
## the origin of its quarry (the island's rock, or the special spot its house is by).
func stone_day(tid: int, stock_before: int) -> void:
	if not Origins.on:
		return
	Origins.ready()
	var b := Towns.book(tid)
	b["stone_origin"] = Origins.of_island(isle_name(b.at))
	Origins.settle(Origins.heap(b), stock_before, str(b.stone_origin))
	if StockLive.has("stone"):                                 # O11 step 4: it comes into the stock load by load, each of its own quarry (_quarried)
		return
	for m in (trade_by.get(tid, {}) as Dictionary).get("makers", []):
		if str(m.good) != "stone" or int(m.made) <= 0:
			continue
		var parts := _quarried(b, m.at, int(m.made))
		for o in parts:
			Origins.add(Origins.heap(b), o, int(parts[o]))


## M1: the origins of the next `n` pieces from the quarry of the house at this spot: {origin: pieces}. (O11 step 4: one by one as before, so that a quarry changes its stone after as many pieces as ever.)
func _quarried(b: Dictionary, at: Vector2, n: int) -> Dictionary:
	var spot := stone_spot_origin(at)
	var counts: Dictionary = b.get_or_add("spot_pieces", {})
	var parts := {}
	for i in n:
		var o := Origins.quarried(spot, isle_name(at), int(counts.get(spot, 0)))
		parts[o] = int(parts.get(o, 0)) + 1
		counts[spot] = int(counts.get(spot, 0)) + 1
	return parts


## M1: the stone a house is built of: the origin recorded when its town paid for it (the oldest
## unclaimed one), kept for the house from then on.
func house_stone(h: Dictionary) -> String:
	var pid := Play.plot_id(h)
	if not Play.stone_of.has(pid):
		var b := Towns.book(int(h.get("town", 0)))
		var hq: Array = b.get("home_stone", [])
		Play.stone_of[pid] = str(hq.pop_front()) if not hq.is_empty() else str(b.get("stone_origin", Origins.of_island(isle_name(h.m))))
	return str(Play.stone_of[pid])


## M6: the player approves one ready house. "" if it moved up, or why it did not. N6: a town that cannot pay now only says so, as the house's
## card does: the house stays ready, keeps its mark, and nothing is promised to it.
func approve_upgrade(id: String) -> String:
	if not Upgrades.ready.has(id):
		return "This house is not ready to move up."
	var short := str(upgrade_price(id, int(Upgrades.ready[id].level)).short)
	if short != "":
		return short
	FreezeLog.cause("an upgrade approved")
	var tid := int(house_town.get(id, 0))
	upgrade_short.erase(tid)
	LastActs.did("house upgrade: " + id)
	Upgrades.approve(id)
	refresh(false)
	if BuildingWorks.has(id):                                # U1: paid; the builders are at work
		return ""
	if Upgrades.ready.has(id) or upgrade_short.has(tid):
		return str(upgrade_short.get(tid, "It could not move up."))
	return ""


## M6: every ready house of a town at once. Returns how many moved up.
func approve_all_upgrades(tid: int) -> int:
	FreezeLog.cause("an upgrade approved")
	LastActs.did("all ready houses upgraded, town %d" % tid)
	var ids := ready_houses(tid)
	if ids.is_empty():
		return 0
	upgrade_short.erase(tid)
	var was := {}
	for id in ids:
		was[id] = households.house_level_of(str(id))
		Upgrades.approve(str(id))
	refresh(false)
	return ids.filter(func(id): return BuildingWorks.has(str(id)) or households.house_level_of(str(id)) > int(was[id])).size()   # (W1: one that could not be paid was counted too)


## M6: the ids of a town's houses that are ready to move up.
func ready_houses(tid: int) -> Array:
	var out := []
	for id in Upgrades.ready:
		if int(house_town.get(id, 0)) == tid:
			out.append(id)
	return out


## M4: a town's lime kilns burn a day's stone and wood into lime. What they did is kept in
## book.kiln_last for the kiln's pop-up.
func lime_day(tid: int) -> void:
	if WorksLive.on() and LiveFish.towns.has(tid):           # O11 step 5: they burn at an hour of the live day, from what was carried to them (WorksLive.after tells the book)
		kiln_smoke_update(tid)
		return
	var b := Towns.book(tid)
	var kilns := (b.get("kept", []) as Array).count("lime_kiln")
	var r := Lime.burn(b.stock, kilns, Limits.of(b).limits, b.get("reserves", {}))
	b["kiln_last"] = r
	if int(r.made) > 0:
		Records.note(tid, "lime", "kiln_made", int(r.made))
		Records.note(tid, "stone", "kiln", int(r.stone))
		Records.note(tid, "wood", "kiln", int(r.wood))
	kiln_smoke_update(tid)


## The lime kilns smoke, and glow in the mouth, only on days they burned: a town whose kilns made lime
## today shows that many kilns working (book.kiln_last: kilns minus idle ones). tid = -1: every town.
## --kilnsmoke: every kiln smokes (for pictures).
func kiln_smoke_update(tid := -1) -> void:
	var by_town := {}
	for c in services_node.get_children():
		if c.is_queued_for_deletion() or not c.has_node("Smoke") or str(c.get_meta("svc_kind", "")) != "lime_kiln":
			continue
		var t := owner_town(c.get_meta("svc_at"))
		if tid >= 0 and t != tid:
			continue
		if not by_town.has(t):
			by_town[t] = []
		by_town[t].append(c.get_node("Smoke"))
	for t in by_town:
		var working := 0
		if flag("--kilnsmoke"):
			working = (by_town[t] as Array).size()
		elif int(t) >= 0 and Lime.on:
			var kl: Dictionary = Towns.book(int(t)).get("kiln_last", {})
			if int(kl.get("made", 0)) > 0:
				working = (Towns.book(int(t)).get("kept", []) as Array).count("lime_kiln") - int(kl.get("idle", 0))
		var i := 0
		for ks in by_town[t]:
			(ks as KilnSmoke).set_working(i < working)
			i += 1


## S5: what a home in this town pays to move up to `level`: households.json's cost, the lime
## (M4), and no roof tiles where the town roofs in slate (it holds slate stone; Origins).
func upgrade_cost_in(tid: int, level: int) -> Dictionary:
	var cost := Lime.with_lime(Households.upgrade_cost(level), level)
	if cost.has("tiles") and Towns.on and Origins.on and Origins.roof_for(Towns.book(tid)) == "slate":
		cost = cost.duplicate()
		cost.erase("tiles")
	return cost


## S1: a town's works (the mill) turn the day's stored goods into others. What they did is
## kept in book.works_last for their pop-ups.
func works_day(tid: int) -> void:
	var b := Towns.book(tid)
	if WorksLive.on() and LiveFish.towns.has(tid):           # O11 step 5: as for the kilns
		return
	var r := Works.day(b.stock, b.get("kept", []), Limits.of(b).limits, b.get("reserves", {}))
	for kind in Works.cfg.works:                             # O7: the salting houses work at night, on what was carried there (Salting.take): their last night stays
		if Works.on and Works.cfg.works[kind].has("takes_live") and (b.get("kept", []) as Array).has(kind):
			r[kind] = b.get("works_last", {}).get(kind, {"n": 0, "made": {}, "used": {}, "idle": 0, "why": ""})
			r[kind].n = (b.kept as Array).count(kind)
	b["works_last"] = r
	for kind in r:
		var W: Dictionary = Works.cfg.works[kind]
		if W.has("takes_live"):
			continue
		for g in r[kind].made:
			Records.note(tid, str(g), str(W.made_reason), int(r[kind].made[g]))
		for g in r[kind].used:
			Records.note(tid, str(g), str(W.used_reason), int(r[kind].used[g]))


## Plan T3: the way a load goes between two spots, along the lanes and paving where they join them, else
## straight. Uses the lanes land routes already keep (land_way_at); looked up once a pair of ends.
func track_way(a: Vector2, b: Vector2) -> PackedVector2Array:
	walk_facts()                                              # (F1: forgets the ways found on another map)
	var key := _way_key(a, b)
	if not _way_known(key, a, b):
		if _ways_open:                                         # (it only says which ways it will want)
			_ways_wanted.append([a, b])
			return PackedVector2Array([a, b])
		var _fn := FreezeLog.now()
		var w := Movers.route(walk_map(), a, b)
		_fn = FreezeLog.fine("way: by the lanes", _fn)
		w = feet().shorter(a, b, w) if w.size() >= 2 else feet().across(a, b)
		_fn = FreezeLog.fine("way: shorter", _fn)
		_way_found(key, w, a, b)
		FreezeLog.fine("way: round terraces", _fn)
	return _land_ways[key]


## Is the way for this pair of ends there? LD1: ends less than a metre apart share one way, the one that was found for whoever asked first. A way that came with the save is taken only when he
## who asks first now stands at the very ends it was found for; else it is found afresh, as it would be without the save's.
func _way_known(key: String, a: Vector2, b: Vector2) -> bool:
	if not _land_ways.has(key):
		return false
	if _way_unsure.has(key):
		var same: bool = _way_unsure[key] == Vector4(a.x, a.y, b.x, b.y)
		_way_unsure.erase(key)
		if not same:
			_land_ways.erase(key)
			_led_near.erase(key)
		return same
	return true


## The way `w` that the lanes give (track_way), led round what stands in it, is the one for this pair of ends.
func _way_found(key: String, w: PackedVector2Array, a: Vector2, b: Vector2) -> void:
	_land_ways[key] = feet().led_round(w)
	_way_ends[key] = Vector4(a.x, a.y, b.x, b.y)
	if feet().led.has_area():
		_led_near[key] = feet().led


## Which ways will `who` ask track_way for that nobody has found yet: [[from, to], ...]? (With a third word where a cart is to go: "can" = _cart_way, "cart" = cart_way.) It is called with a straight line in the place of each of them, and what it
## makes of that is thrown away; with none missing its answer stands. So the ways a whole town asks for at once (1 to 2 s after a load, 0.1 s after a lane) can be
## found a few in each picture before they are wanted, whoever wants them.
var _ways_open := false                    # track_way only writes down what it is asked for
var _ways_wanted := []

func ways_missing(who: Callable) -> Array:
	walk_facts()                                              # (forgets the ways found on another map)
	_ways_open = true
	_ways_wanted = []
	var efforts := _way_cache                                 # (no effort of a straight line is kept)
	var berths := live_parking
	_way_cache = efforts.duplicate()
	live_parking = berths.duplicate()
	who.call()
	_ways_open = false
	if not _ways_wanted.is_empty():
		_way_cache = efforts
		live_parking = berths
	return _ways_wanted


## One such way found ahead, a little at a time (`breathe`: FootWays.led_ahead). If the lanes or the ground change meanwhile nothing is kept.
func way_ahead(a: Vector2, b: Vector2, breathe: Callable) -> void:
	walk_facts()
	if _way_known(_way_key(a, b), a, b):
		return
	var w := Movers.route(walk_map(), a, b)
	w = feet().shorter(a, b, w) if w.size() >= 2 else feet().across(a, b)
	var seen := _walk_seen
	await feet().led_ahead(w, false, _as_long_as(seen, breathe))
	if _walk_marks() == seen and seen == _walk_seen:
		_way_found(_way_key(a, b), w, a, b)


## The same for a cart (cart_way).
func cart_ahead(a: Vector2, b: Vector2, breathe: Callable) -> void:
	walk_facts()
	if _way_known("c" + _way_key(a, b), a, b):
		return
	var w := Movers.route(walk_map(), a, b, float(Carrying.cfg.get("cart_grade", 0.2)))
	var seen := _walk_seen
	if w.size() < 2:                                           # (it goes as those on foot do)
		await way_ahead(a, b, breathe)
	else:
		await feet().led_ahead(w, true, _as_long_as(seen, breathe))
	if _walk_marks() == seen:
		cart_way(a, b)


## `breathe`, which also says true (not wanted any more) when the lanes or the ground have changed since `seen` (looked at once in each picture).
func _as_long_as(seen: int, breathe: Callable) -> Callable:
	var at := [Engine.get_process_frames()]
	return func() -> bool:
		if await breathe.call():
			return true
		if at[0] == Engine.get_process_frames():
			return false
		at[0] = Engine.get_process_frames()
		return _walk_marks() != seen


## The ways of `list` ([[from, to], ...]) are found, for as long as spread.ways_ms says in this picture; what is found is taken off it. Asked again in every picture until it
## says false: all of them are there.
var _ways_pace := Pace.new()
var _ways_on := []                         # the list that is being worked on now (the very one, not its content)
var _ways_busy := false

func _ways_go(list: Array) -> bool:
	if list.is_empty():
		return false
	var until := Time.get_ticks_usec() + int(float(Play.cfg.get("spread", {}).get("ways_ms", 40.0)) * 1000.0)
	if _ways_busy and is_same(_ways_on, list):
		_ways_pace.share(until)
	else:
		_ways_pace.drop()
		_ways_on = list
		_ways_pace.share(until, _find_ways.bind(list))
	return true


func _find_ways(list: Array) -> void:
	_ways_busy = true
	var me := _ways_pace.begin("ways")
	var since := _ways_pace.drops()
	var breathe := func() -> bool: return _ways_pace.over() and await _ways_pace.gone("ways", me)
	while not list.is_empty():
		var q: Array = list[-1]
		if q.size() > 2 and q[2] == "can":
			_cart_way(q[0], q[1])
		elif q.size() > 2:
			await cart_ahead(q[0], q[1], breathe)
			if not _ways_pace.lost("ways", me, since) and _land_ways.has("c" + _way_key(q[0], q[1])):
				cart_effort(q[0], q[1])
		else:
			await way_ahead(q[0], q[1], breathe)
			if not _ways_pace.lost("ways", me, since) and _land_ways.has(_way_key(q[0], q[1])):
				way_effort(q[0], q[1])                             # N5c: and how much effort it is, which the plan asks next: all of them together took 0.12 s of the plan
		if _ways_pace.lost("ways", me, since):      # (somebody else's list has begun)
			return
		list.pop_back()
		if await breathe.call():
			return
	_ways_busy = false


## The effort of track_way, over a deck at the height of its planks (P1). Reckoned once for each way while the ground and the decks are the same.
var _efforts := {}                         # its name -> [the way, its effort]
var _efforts_for := 0
func way_effort(a: Vector2, b: Vector2) -> float:
	return _effort_of(_way_key(a, b), track_way(a, b))


func cart_effort(a: Vector2, b: Vector2) -> float:
	return _effort_of("c" + _way_key(a, b), cart_way(a, b))


func _effort_of(key: String, p: PackedVector2Array) -> float:
	var had: Array = _efforts.get(key, [])
	if had.is_empty() or had[0] != p:
		had = [p, Track.effort_of(p, feet().heights(p))]
		_efforts[key] = had
	return had[1]


## N5b: the way a cart goes: the shortest without steps (it was seen on the way of those on foot, up and down any steps on it); track_way where there is none.
func cart_way(a: Vector2, b: Vector2) -> PackedVector2Array:
	walk_facts()                                              # (F1: forgets the ways found on another map)
	var key := "c" + _way_key(a, b)
	if not _way_known(key, a, b):
		if _ways_open:                                         # (as in track_way)
			_ways_wanted.append([a, b, "cart"])
			return PackedVector2Array([a, b])
		var w := Movers.route(walk_map(), a, b, float(Carrying.cfg.get("cart_grade", 0.2)))
		if w.size() >= 2:
			var round_ := feet().led_round(w, true)
			var led := feet().led
			w = feet().round_pans(w)                   # (O11: round a house only where a cart can go: no steps, nor steeper than what it goes up anyway)
			if round_ != w and feet().steepest(round_) <= maxf(float(Carrying.cfg.get("cart_grade", 0.2)), feet().steepest(w)) and not range(round_.size() - 1).any(func(i): return stairs().over(round_[i], round_[i + 1])):
				w = round_
			if led.has_area():
				_led_near[key] = led
			_land_ways[key] = w
		else:
			_land_ways[key] = track_way(a, b)
		_way_ends[key] = Vector4(a.x, a.y, b.x, b.y)
	return _land_ways[key]


func _way_key(a: Vector2, b: Vector2) -> String:
	return "t%s>%s" % [str(a.snapped(Vector2.ONE)), str(b.snapped(Vector2.ONE))]


## P2 (27 Dec 2026): the way they are seen to walk: track_way (which the rules reckon with), but on a boat ramp from the side of the winch, and round the bow of the boat, not through it.
func seen_way(a: Vector2, b: Vector2) -> PackedVector2Array:
	var a0 := feet().seen_to_land(a)
	var b0 := feet().seen_to_land(b)
	var pa := feet().past_bow(a0)
	var pb := feet().past_bow(b0)
	if pa.is_empty() and pb.is_empty():
		return track_way(a, b)
	var w := track_way(pa[-1] if not pa.is_empty() else a, pb[-1] if not pb.is_empty() else b)
	var all := PackedVector2Array([a0]) if not pa.is_empty() else PackedVector2Array()
	for i in pa.size() - 1:
		all.append(pa[i])
	all.append_array(w)
	for i in range(pb.size() - 2, -1, -1):
		all.append(pb[i])
	if not pb.is_empty():
		all.append(b0)
	return all


## C3: where a town's goods leave from and land: its dock, or its well with no dock.
func haul_spot(tid: int) -> Vector2:
	var d = _dock_of(tid)
	var dh = _dockhouse_of(tid)
	if dh != null and str(dh.get("on", "")) == "quay":         # Q3: on its quay, behind it
		var qy := quays().at(dh.at, 0.6)
		return (qy.at as Vector2) if not qy.is_empty() else (dh.at as Vector2)
	if dh != null and str(dh.get("on", "")) == "pier":         # H3: where the dockhouse's own dock or pier meets the shore
		var key := "%d:%d:%s" % [tid, services.size(), str(dh.at)]
		if _haul_spot_memo.has(key):
			return _haul_spot_memo[key]
		var best = null
		for grp in harbours():
			var mine := false
			for o in grp:
				mine = mine or Piers.dist(Piers.line_of(o, dock_length() - Piers.head()), dh.at) <= float(Piers.cfg.joined_within)
			if mine:
				for o in grp:
					if (str(o.kind) == "dock" or str(o.get("from", "")) in ["shore", "wall"]) and (best == null or (o.at as Vector2).distance_to(dh.at) < (best.at as Vector2).distance_to(dh.at)):
						best = o
		if best != null:
			d = best
		if _haul_spot_memo.size() > 64:
			_haul_spot_memo.clear()
		_haul_spot_memo[key] = (d.at as Vector2) if d != null else (Towns.book(tid).at as Vector2)
	return (d.at as Vector2) if d != null else (Towns.book(tid).at as Vector2)


## C3: the effort of going overland between two towns (INF = the sea lies between).
func land_effort_between(a: int, b: int) -> float:
	var key := "%s>%s" % [str(haul_spot(a).snapped(Vector2.ONE)), str(haul_spot(b).snapped(Vector2.ONE))]
	if not _land_effort.has(key):                              # worked out once: it searches the island
		_land_effort[key] = Haul.land_effort(haul_spot(a), haul_spot(b), func(x: float, z: float) -> float: return PlotField.height(x, z))
	return float(_land_effort[key])


## N2 (v1.210): true when the two spots are on one island and no way by land joins them (a cliff
## stands between, as between Gorgona's two plains). Worked out once for each pair of spots.
func no_land_way(a: Vector2, b: Vector2) -> bool:
	if not hill or Island.which(a.x, a.y) != Island.which(b.x, b.y):
		return false
	var key := "%s>%s" % [str(a.snapped(Vector2.ONE)), str(b.snapped(Vector2.ONE))]
	if not _land_effort.has(key):
		_land_effort[key] = Haul.land_effort(a, b, func(x: float, z: float) -> float: return PlotField.height(x, z))
	return is_inf(float(_land_effort[key]))


## Carts plan D3: where a land route starts or ends in a town: the named store house, else as haul_spot.
func route_end(tid: int, store_key := "") -> Vector2:
	if store_key != "":
		for sv in services:
			if str(sv.at) == store_key and int(sv.get("town", 0)) == tid:
				return sv.at
	return haul_spot(tid)


## Carts plan D3: the way by land between two spots along the drawn lanes and cart roads, over open ground
## where there is none (Haul.land_way). Worked out once, and again when a lane or a building changes.
func land_way_at(a: Vector2, b: Vector2) -> Dictionary:
	walk_facts()                                              # (F1: forgets the ways found on another map)
	var key := "%s>%s" % [str(a.snapped(Vector2.ONE)), str(b.snapped(Vector2.ONE))]
	if not _land_ways.has(key):
		_land_ways[key] = Haul.land_way(a, b, func(x: float, z: float) -> float: return PlotField.height(x, z), walk_map())
	return _land_ways[key]


## Carts plan D3: the way a land route between two towns takes today: straight, or with a changeover at a
## store house of either town when the sending town has a cart and no cart can go all the way.
func land_way_between(from_t: int, to_t: int, from_store := "", to_store := "") -> Dictionary:
	var a := route_end(from_t, from_store)
	var b := route_end(to_t, to_store)
	var straight := land_way_at(a, b)
	if not town_has_carts(from_t) or not is_inf(float(straight.cart)) or is_inf(float(straight.effort)):
		return straight
	var via := []
	for tid in [from_t, to_t]:
		for st in town_stores(tid):
			var at := route_end(tid, str(st.key))
			if at.distance_to(a) < 1.0 or at.distance_to(b) < 1.0:
				continue
			via.append({"name": str(st.name).to_lower(), "first": land_way_at(a, at), "then": land_way_at(at, b)})
	return Haul.with_change(straight, via)


## Carts plan D3: has this town a cart?
func town_has_carts(tid: int) -> bool:
	return services.any(func(s): return str(s.kind) == "cart_shed" and int(s.get("town", 0)) == tid and not s.has("site"))


## Carts plan D3: who carries a land route between these ends, in a few words, for the panel and the list.
func land_who(from_t: int, to_t: int, good: String, from_store := "", to_store := "") -> String:
	if not Haul.roads_on:
		return "porters and mules"
	var w := land_way_between(from_t, to_t, from_store, to_store)
	var L := Haul.by_land(1, good, float(w.effort), town_has_mules(from_t), w, town_has_carts(from_t))
	if not bool(L.get("can", false)):
		return "no way"
	var who := str(L.who)
	if who == "cart":
		return "by cart along the road, then mules and porters"
	if who.contains(", then"):
		return "by %s" % who
	if town_has_carts(from_t):
		return "mules and porters (no cart: steps or open ground break the way)" if town_has_mules(from_t) else "porters (no cart: steps or open ground break the way)"
	return "mules and porters" if town_has_mules(from_t) else "porters"


## C3: has this town mules?
func town_has_mules(tid: int) -> bool:
	return services.any(func(s): return Carrying.is_stable(str(s.kind)) and int(s.get("town", 0)) == tid and not s.has("site"))


## How far through the day it is, 0 (dawn) to 1 (dusk): the day is one rent day (C1).
func day_phase() -> float:
	Coin.ready()
	return clampf(Coin.clock / maxf(1.0, float(Coin.cfg.rent.every_seconds)), 0.0, 1.0)


## The hour the top bar shows in the game: dawn to dusk over one rent day (C1).
func day_hour() -> float:
	return Coin.hour(day_phase())


## A2 (v1.184): does this town sell from the maker's door? Only while it is at the lowest town level.
func sells_direct(tid: int) -> bool:
	Trades.ready()
	var D: Dictionary = Trades.cfg.get("direct", {})
	return bool(D.get("on", false)) and Towns.on and int(Towns.book(tid).get("level", 1)) <= int(D.get("level", 1))


## One turn of the households (v1.54): families with every need
## met move up a level, and each house takes the look of its families' average wealth.
## The input of a town's day of trades (Trades.work), built in one place so the night's work (T8) and the day's
## own are made from exactly the same thing.
## K3: what is carried by its own loads, not by the day's sum: good -> is its carriers' work still taken off what they can carry that day?
func _live_goods() -> Dictionary:
	var out := {"fish": false}
	if RealCarry.on:
		for g in NewTime.foods():
			out[str(g)] = not (RealCarry.cfg.live_foods.get("no_work", []) as Array).has(str(g))
		for g in GoodsLive.keys():
			out[GoodsLive.sum_name(str(g))] = true
	return out


func _trade_input(tid: int, town: Dictionary, svs: Array) -> Dictionary:
	var out := _trade_input_of(tid, town, svs)
	if not StockLive.goods().is_empty() and Towns.on and LiveFish.towns.has(tid):   # O11 step 4
		out["live_stock"] = {"outside": StockLive.outside(LiveFish.towns[tid]), "on_stalls": StockLive.on_stalls(LiveFish.towns[tid]),
			"doors": WorksLive.doors(LiveFish.towns[tid], day_hour() < float(Coin.cfg.day.dawn_hour) or day_hour() >= float(Coin.cfg.day.dusk_hour))}   # step 5
	return out


## O12: what he has picked and switched off, for the day's sum too (who may carry is no matter of its).
func _trade_picks(tid: int) -> Dictionary:
	var C := Choices.of(Towns.book(tid)).duplicate()
	C.erase("who")
	return {} if C.is_empty() else {"choices": C}


func _trade_input_of(tid: int, town: Dictionary, svs: Array) -> Dictionary:
	return {"lanes": town.lanes, "piazzas": town.piazzas, "walk_key": town.walk_key, "houses": town.houses.filter(func(h): return int(h.get("town", 0)) == tid), "services": svs, "stock": Towns.book(tid).stock if Towns.on else {}, "yields": Towns.yields(tid) if Towns.on else {}, "brought": Towns.book(tid).get("brought", {}) if Towns.on else {}, "kept_in": Keeping.carried(Towns.book(tid)) if Towns.on else {}, "rest": Keeping.resting(Towns.book(tid)) if Towns.on else {}, "brought_store": Towns.book(tid).get("brought_store", {}) if Towns.on else {},
		"limits": Limits.of(Towns.book(tid)).limits if Towns.on else {}, "reserves": Limits.of(Towns.book(tid)).reserves if Towns.on else {}, "caps": Market.of(Towns.book(tid)) if Towns.on else {}, "caps_at": Market.at_all(Towns.book(tid)) if Towns.on else {}, "direct": sells_direct(tid), "live": _live_goods() if LiveFish.on() else {}}.merged(carry_for(tid, svs)).merged(_trade_picks(tid)).merged({"hulls": hulls_for_fishing(tid)} if Boatyard.on and Towns.on else {}).merged(SaltPans.for_town(tid, maxi(1, Records.today)))


## All that a town's trades are worked out from, as one number (the walking map by the number it is known by).
func _trade_sig(w_in: Dictionary) -> int:
	var c := w_in.duplicate()
	c.erase("lanes")
	c.erase("piazzas")
	return var_to_str(c).hash()


## T8 (time.json spread_night): during the night, one town a frame, work out each town's trades ahead, as the sunrise
## will. At sunrise they are used only if what they were made from is exactly the same (else worked out again), so the
## game plays the same to the last coin and crate.
func night_pump() -> void:
	if not bool(NewTime.cfg.get("spread_night", {}).get("on", false)):
		return
	var h := day_hour()
	var night_from := float(Coin.cfg.day.dusk_hour)
	if h < night_from and h >= float(Coin.cfg.day.dawn_hour):
		_night_trade = {}                                    # by day: nothing kept
		return
	for tid in (Towns.ids() if Towns.on else [0]):
		if _night_trade.has(tid):
			continue
		var town := households_town()
		var svs := []
		for si in town.services.size():
			if int(town.services[si].get("town", 0)) == tid:
				svs.append(town.services[si])
		var w_in := _trade_input(tid, town, svs)
		var parts := {}
		if OS.get_cmdline_user_args().has("--spreadwhy"):
			for k in w_in:
				parts[k] = var_to_str(w_in[k]).hash()
		_night_trade[tid] = {"sig": _trade_sig(w_in), "w": Trades.work(w_in, households), "parts": parts}
		night_runs += 1
		return                                               # one town a frame


## O4 (28 Dec 2026): when a change of the town is worked out in parts, each town's trades are worked out before the families have their turn, a little in
## each picture (they were 0.2 to 0.3 s of the stop at every change of a grown town). _households_turn uses them if what they were made from is still exactly
## the same then, else it works them out itself as before: the same numbers either way.
var ahead_hits := 0                         # how often they were (for checks)
var _trade_ahead := {}                      # town -> {"sig", "w"}
func _trades_ahead(houses_new: Array) -> void:
	_trade_ahead = {}
	if households == null or Pace.old:
		return
	var me := pace.begin("trades")
	var houses_was: Array = plots.houses
	plots.houses = houses_new                                   # (only while they are asked: between two pictures the old ones are back)
	var town := households_town()
	var asked := {}
	for tid in (Towns.ids() if Towns.on else [0]):
		var w_in := _trade_input(tid, town, town.services.filter(func(s): return int(s.get("town", 0)) == tid))
		var map := {"lanes": w_in.lanes, "piazzas": w_in.piazzas}
		w_in.erase("lanes")
		w_in.erase("piazzas")
		asked[tid] = w_in.duplicate(true).merged(map)             # (as it is now, whatever happens in the pictures between)
	plots.houses = houses_was
	for tid in asked:
		if pace.over() and await pace.gone("trades", me):
			return
		var sig := _ahead_sig(asked[tid])
		var w: Dictionary = Trades.work(asked[tid], households)
		_trade_ahead[tid] = {"sig": sig, "w": w}


static func _ahead_sig(w_in: Dictionary) -> int:
	var c := w_in.duplicate()
	c.erase("lanes")                                           # (the walking map goes by its number, "walk_key")
	c.erase("piazzas")
	return hash(c)


func _households_turn() -> void:
	_households_trades()
	_households_needs()
	_households_after()


## DAYEND1 (28 Dec 2026): the families' look in three parts, one after the other, or each in a picture of its own (PlotField._re_settle). No rule has its turn in between, and a click does the rest at once
## (finish_rules).
var _turn := {}                          # what one part leaves for the next: {"town", "fams", "T3", "t3"}
func _households_trades() -> void:
	var _t3 := Time.get_ticks_usec()
	var T3 := {}
	var _fn := FreezeLog.now()
	var town := households_town()
	T3["town data"] = Time.get_ticks_usec() - _t3
	_fn = FreezeLog.fine("town data", _fn)
	trade = {}
	trade_by = {}
	# fish reaches only those the trades supply (v1.59)
	var parts := []                                        # F1: each town works its own day, with its own houses, stalls and stores
	_stock_fed = {}
	var ids := Towns.ids() if Towns.on else [0]
	for tid in ids:
		var idx := []
		var svs := []
		for si in town.services.size():
			if int(town.services[si].get("town", 0)) == tid:
				idx.append(si)
				svs.append(town.services[si])
		var _tw := Time.get_ticks_usec()
		var w_in := _trade_input(tid, town, svs)
		var w: Dictionary = {}
		var pre: Dictionary = _night_trade.get(tid, {})
		if _trade_ahead.has(tid) and int(_trade_ahead[tid].sig) == _ahead_sig(w_in):   # O4
			w = _trade_ahead[tid].w
			ahead_hits += 1
		elif not pre.is_empty() and int(pre.sig) == _trade_sig(w_in):   # T8: worked out during the night, and nothing it reads has changed
			w = (pre.w as Dictionary).duplicate(true)
			night_hits += 1
		else:
			if not pre.is_empty() and OS.get_cmdline_user_args().has("--spreadwhy"):
				var diff := []
				for k in w_in:
					if var_to_str(w_in[k]).hash() != int(pre.parts.get(k, 0)):
						diff.append(k)
				print("T8: night work not used for town %d: changed %s" % [tid, str(diff)])
			w = Trades.work(w_in, households)
		_night_trade.erase(tid)
		T3["trades town %d" % tid] = Time.get_ticks_usec() - _tw
		if LiveFish.on():                          # L2: fish is live; the other foods stay on the daily sum
			_live_join(tid, w)
		var b := Towns.book(tid)
		_stock_fed[tid] = 0
		if int(b.food) > 0:                                    # T2: a new town's families eat what they brought
			for h in town.houses:
				if int(h.get("town", 0)) != tid:
					continue
				for f in int(h.get("home_floors", 1)):
					var fk := "%s/%d" % [h.id, f]
					if not w.supplied.food.has(fk) and int(_stock_fed[tid]) < int(b.food):
						w.supplied.food[fk] = "the food they brought"
						_stock_fed[tid] = int(_stock_fed[tid]) + 1
		trade_by[tid] = w
		parts.append([w, idx])
	_trade_ahead = {}
	trade = Trades.merge(parts)
	town["supply"] = {"food": trade.fed}
	if wood_rules():                                       # fuel comes from woodcutters through the wood store (A1)
		town["supply"]["fuel"] = trade.supplied.get("fuel", {})
	for need in trade.supplied:                            # G3 on: every other need a good meets (wine at the osteria)
		if need != "food" and need != "fuel":
			town["supply"][need] = trade.supplied[need]
	var kinds := {}                                        # G7: how many kinds of food each family had today
	for g in trade.get("had", {}):
		if str(Trades.cfg.goods[g].get("need", "")) == "food":
			for fk in trade.had[g]:
				kinds[fk] = int(kinds.get(fk, 0)) + 1
	for fk in trade.fed:                                   # food the settlers brought is one kind
		if not kinds.has(fk):
			kinds[fk] = 1
	for want in [2, 3]:
		var got := {}
		if NewTime.all_live() and LiveFish.on():             # T6: kinds eaten over the family's last `want` sunrises (one crate a sunrise)
			for ltid in LiveFish.towns:
				var logs: Dictionary = LiveFish.towns[ltid].get("ate_log", {})
				for fk in logs:
					var lg: Array = logs[fk]
					var u := {}
					for i in range(maxi(0, lg.size() - want), lg.size()):
						u[lg[i]] = true
					if u.size() >= want:
						got[fk] = "%d kinds of food over its last %d weeks" % [u.size(), want]
		else:
			for fk in kinds:
				if int(kinds[fk]) >= want:
					got[fk] = "%d kinds of food" % int(kinds[fk])
		town["supply"]["food%d" % want] = got
	town["supply"]["delicacy"] = Households.delicacy(trade.get("had", {}))   # H1: shellfish or salted fish
	if Towns.on:
		town["town_levels"] = {}                             # H1: the piazza need looks at the town's level
		for tid2 in Towns.ids():
			town.town_levels[tid2] = int(Towns.book(tid2).get("level", 1))
	households.pay_upgrade = _pay_upgrade
	T3["before needs"] = Time.get_ticks_usec() - _t3
	FreezeLog.fine("trades of the towns", _fn)
	_turn = {"town": town, "T3": T3, "t3": _t3}


func _households_needs() -> void:
	var _fn := FreezeLog.now()
	if BuildingWorks.on() and SaveGame.pending.is_empty():
		for wid in BuildingWorks.list.keys():
			if int(BuildingWorks.list[wid].level) <= households.house_level_of(str(wid)):
				works_call_off(str(wid))                            # v1.275: loading used to pay again for a level the house already had: paid back
			elif BuildingWorks.done(str(wid)):                    # paid for and built: the house moves up, even if a need has gone short since
				households.house_levels[str(wid)] = maxi(households.house_level_of(str(wid)), mini(int(BuildingWorks.list[wid].level), Households.top_level()))
				_works_done[str(wid)] = true
	Upgrades.begin()                                         # M6: who is ready is worked out afresh
	_turn["fams"] = households.step(_turn.town)
	Upgrades.end(SaveGame.pending.is_empty())
	_turn.T3["needs (step)"] = Time.get_ticks_usec() - int(_turn.t3)
	FreezeLog.fine("families' needs", _fn)


func _households_after() -> void:
	var fams: Array = _turn.fams
	var T3: Dictionary = _turn.T3
	var _t3: int = _turn.t3
	_turn = {}
	var _fn := FreezeLog.now()
	_works_after()                                           # U1: the finished works' scaffolding comes down
	last_fams = fams
	fams_by = {}
	town_sum = {}
	for fam in fams:
		var ft := int(house_town.get(fam.house, 0))
		fam["town"] = ft
		if not fams_by.has(ft):
			fams_by[ft] = []
		fams_by[ft].append(fam)
	for tid in Towns.ids(false):
		town_sum[tid] = Households.summary(fams_by.get(tid, []))
		# G6: each town's own approval
		approval_by[tid] = Approval.score(approval_facts(tid))
		Towns.book(tid)["approval"] = int(approval_by[tid].score)
	# G8: a town's level, from its families and buildings
	for tid in Towns.ids():
		var lv_was := int(Towns.book(tid).get("level", 1))
		if Towns.raise(Towns.book(tid), town_counts(tid), town_kinds(tid)) > 0:
			var lux_used := Origins.take_of(Towns.book(tid), str(Origins.cfg.get("luxury", {}).get("origin", "")), Towns.level_portoro(lv_was, int(Towns.book(tid).level)))   # X2: the Portoro goes into the fountain
			if lux_used > 0:
				Stock.take(tid, "stone", lux_used, "fountain")
				Records.note(tid, "stone", "building", lux_used)
				level_log.append("%s set %d pieces of Portoro into its fountain" % [str(Towns.book(tid).name), lux_used])
			level_log.append("%s reached level %d (%s) with %s; the well's look goes to %d" % [str(Towns.book(tid).name), int(Towns.book(tid).level), Towns.level_name(int(Towns.book(tid).level)), str(town_counts(tid)), int(Towns.book(tid).level)])
			note = "%s is now a %s (town level %d). It has a development point to spend: click its well." % [str(Towns.book(tid).name) if str(Towns.book(tid).name) != "" else "The town", Towns.level_name(int(Towns.book(tid).level)), int(Towns.book(tid).level)]
			if game_ui:
				game_ui.toast(note)
	if _well_looks() != well_looks:                           # a town grew into its next well (W1)
		services_changed.call_deferred()
	# goals (v1.60); each town has its own list (F1)
	for tid in Towns.ids():
		var reached := Coin.check_goals(fams_by.get(tid, []), tid)
		if not reached.is_empty():
			note = "Goal reached%s: %s" % [(" in " + str(Towns.book(tid).name)) if Towns.ids().size() > 1 else "", reached[-1]]
			if game_ui:
				game_ui.toast(note)
	fam_by_house = {}
	for fam in fams:
		if not fam_by_house.has(fam.house):
			fam_by_house[fam.house] = []
		fam_by_house[fam.house].append(fam)
	hh = Households.summary(fams)
	var look: Dictionary = Households.cfg.shows.look
	for h in plots.houses:
		var own: Dictionary = plots.houses[h.owner] if h.kind == "annex" and h.has("owner") else h
		var id := house_id(own)
		if hh.house_wealth.has(id):
			h["wealth"] = look[Households.band_of(hh.house_wealth[id])]   # M5
			if int(hh.house_level.get(id, 1)) >= int(Households.cfg.shows.get("grand_from", 99)):
				h["wealth"] = "rich"                               # H1: a level 5 house keeps its rich face (its reward)
	window_facts_all()                                       # V11: somebody has moved in or gone
	T3["after needs"] = Time.get_ticks_usec() - _t3
	_fn = FreezeLog.fine("after needs", _fn)
	_draw_ready_marks()                                      # M6
	if flag("--wealthdemo"):                                # M5, for pictures: poor, middle, rich, house after house
		var wi := 0
		for h in plots.houses:
			if h.kind != "annex":
				h["wealth"] = ["poor", "middle", "rich"][wi % 3]
				wi += 1
	_households_panel()
	T3["panel"] = Time.get_ticks_usec() - _t3
	_fn = FreezeLog.fine("panel", _fn)
	if OS.get_cmdline_user_args().has("--f3time"):
		var o := PackedStringArray()
		for k in T3:
			o.append("%s %.0f" % [k, T3[k] / 1000.0])
		print("Families' day (ms, running): " + ", ".join(o))


## G8: what a town's level is counted from: its families, and those at house level 2 and 3 or more.
func town_counts(tid: int) -> Dictionary:
	var out := {"families": 0, "l2": 0, "l3": 0, "l4": 0, "l5": 0}
	out["portoro"] = Origins.luxury_held(Towns.book(tid))      # X2
	for s in services:                                        # L2: the town's piazza: its size, and how much of its edge is built on
		if Towns.is_well(str(s.kind)) and not s.has("site") and int(s.get("town", 0)) == tid:
			var pts := []
			for h in plots.houses:
				pts.append(h.m)
			for o in services:
				if not Towns.is_stall(str(o.kind)) and not Towns.has_piazza(str(o.kind)) and not o.has("site"):
					pts.append(o.at)
			out["piazza_area"] = Towns.area_of(Towns.radius_at(s.at))
			out["piazza_main"] = int(out.piazza_area)
			out["piazza_front"] = Towns.fronted(s.at, Towns.radius_at(s.at), pts)
	if out.has("piazza_main"):                                # B3 (v1.189): the town's piazzettas count too: the total, not the largest
		var extra := []
		for s in services:
			if Towns.is_piazzetta(str(s.kind)) and not s.has("site") and int(s.get("town", 0)) == tid:
				extra.append(float(s.get("piazza_area", 0.0)))
			elif Towns.is_second(str(s.kind)) and int(s.get("town", 0)) == tid:   # B4: a second well's piazza counts too
				extra.append(float(Towns.area_of(Towns.radius_at(s.at))))
				out["second_wells"] = int(out.get("second_wells", 0)) + 1
		var T := Towns.piazza_total(int(out.piazza_main), extra)
		out["piazza_area"] = int(T.total)
		out["piazzettas"] = int(T.n)
		out["piazzetta_area"] = int(T.extra)
	var top := {}                                             # overnight 2: each house's level (its top family's)
	for fam in fams_by.get(tid, []):
		out.families += 1
		top[fam.house] = maxi(int(top.get(fam.house, 1)), int(fam.level))
	for id in top:                                            # (Adam) houses at each level or more, as Manor Lords counts burgage plots
		for k in [2, 3, 4, 5]:
			if int(top[id]) >= k:
				out["l%d" % k] = int(out["l%d" % k]) + 1
	return out


## G8: a town spends a development point on a perk. "" or why not.
func take_perk(tid: int, id: String) -> String:
	var why := Towns.take_perk(Towns.book(tid), id)
	if why == "":
		_save_services()
		refresh(false)
		if game_ui:
			game_ui.toast("%s now has %s: %s" % [str(Towns.book(tid).name), str(Towns.perk(id).name), str(Towns.perk(id).text)])
	return why


## G8: the kinds of building standing in a town: {kind: true}.
func town_kinds(tid: int) -> Dictionary:
	var out := {}
	for s in services:
		if int(s.get("town", 0)) == tid and not s.has("site"):
			out[str(s.kind)] = true
	return out


## The look of each town's well: its town level (G8), or the one picked in Test tools: {place in services: 1 to 5}.
func _well_looks() -> Dictionary:
	Towns.ready()
	if Towns.look <= 0:
		var by_level := {}
		for i in Towns.wells(services):
			by_level[i] = clampi(int(Towns.book(int(services[i].get("town", 0))).get("level", 1)), 1, (Towns.cfg.levels as Array).size())
		return by_level
	var counts := {}
	for tid in fams_by:
		counts[tid] = (fams_by[tid] as Array).size()
	return Towns.looks_by(services, counts)


## The game's clock (v1.58): a family arrives when its wait is up, if an approved plot has room.
## The wait follows how well the families already there are served (play.gd).
## U1: the clock goes on by the speed chosen; the rules go by it in equal steps (GameClock), the same ones at any speed.
## O4 (28 Dec 2026): `played` = asked by the game's own picture, not by a test. A stop of over 0.25 s in play was taken for a test that runs the clock on:
## all that was due was then done in one go in the next picture, and one stop made another.
func _play_tick(delta: float, played := false) -> void:
	var frame := Engine.get_process_frames()
	_tick_whole = (delta > 0.25 and not played) or frame == _tick_frame       # a test that runs the clock on by itself: nothing is drawn in between, so nothing waits for it
	_tick_frame = frame
	if _tick_whole and town_behind():                         # N5c (in play the rules wait for the drawing: _rules_wait)
		finish_rules()
	GameClock.go(delta, _tick_whole)
	if not _day_parts.is_empty():
		GameClock.stand()
	var until := 0 if not _by_parts() or not spread or _frames_up <= 5 else Time.get_ticks_usec() + int(float(Play.cfg.get("spread", {}).get("frame_ms", 12.0)) * 1000.0)
	_in_turn = true
	while true:
		if not _day_parts.is_empty():                         # V3: first what is left of the day's end. (A part need not wait for the drawing, only for the rules' own work)
			if until > 0 and (Time.get_ticks_usec() >= until or rules_due() or crowded(_part_waits)):
				_part_waits += 1
				break
			_part_waits = 0
			if until > 0 and _dawn_out.is_empty() and (_day_parts[0] as Callable).get_method() in [&"_dawn_evening", &"_dawn_plan", &"_dawn_day"] and _harbour_first():
				break
			finish_rules()
			_day_part()
			continue
		if _rules_wait() or (played and spread and _frames_up <= 5 and not Pace.old) or _live_plans_ahead():   # (O11: the rules begin with the sixth picture, so the first plan after a load is made a little in each, too)
			break
		var st := GameClock.next()
		if st.is_empty():
			break
		_rules_step(float(st.seconds), bool(st.day_ends))
	_in_turn = false
	GameClock.done()
	_tick_whole = false
	_cam_t += delta
	if _cam_t > 0.4:
		_cam_t = 0.0
		_follow_camera()
	_count_t += delta
	if _count_t >= 1.0:                                       # the countdown to the next family, once a second
		_count_t = 0.0
		if not GameClock.paused() and Towns.ids().any(func(tid): return float(Towns.book(tid).grow_t) > 0.0):
			_households_panel()


## V3: is the rules' work to be spread over frames now?
func _by_parts() -> bool:
	return not _tick_whole and not Pace.old


var _in_turn := false                       # V3: the rules have their turn (not a test or a button)


## U1: is the town still being drawn after its last change (v1.278: over several frames)? Then the rules wait with their next step, at every speed.
func _rules_wait() -> bool:
	return spread and _frames_up > 5 and not _steps.is_empty() and not _tick_whole and not _only_ground()


## V3 (25 Dec 2026): are only the plants, rocks and trees round the town still to be drawn? No rule looks at them, so the rules need not wait for them.
func _only_ground() -> bool:
	return _steps.all(func(st: Array) -> bool: return after_parts.has(st[0]))


## One step of the game's clock: `seconds` of the day have gone by since the last one; at its last moment the day ends.
func _rules_step(seconds: float, day_ends: bool) -> void:
	var _fn := FreezeLog.now()
	works_tick(seconds / GameClock.day())                     # U1 (v1.222): the builders work by the game's clock
	_fn = FreezeLog.fine("rules: builders", _fn)
	sea_step(seconds, day_ends)                               # N34: the boats at sea
	_fn = FreezeLog.fine("rules: boats at sea", _fn)
	if not day_ends:
		live_tick(false)                                      # L2: the live fish's hours move on
	else:                                                     # rent day (v1.60): every town does its own sums (F1)
		_day_parts = [_day_sums]
		for tid in Towns.ids():
			_day_parts.append(_dawn_evening.bind(int(tid)))           # L2: a new day for the live fish: first the last hours of the old one ...
			_day_parts.append(_dawn_plan.bind(int(tid)))              # ... then its plan (DAYEND1: a little in each picture) ...
			_day_parts.append(_dawn_day.bind(int(tid)))               # ... and in the next picture the day itself
		_dawn_plans = {}
		_dawn_out = {}
		_dawn_half = {}
		_day_parts.append_array([_day_saved, _day_routes, _day_boats, _day_told_all, func(): refresh(false, _by_parts()), _day_sites, _day_done.bind(seconds)])
		_day_note = ""
		return
	_fn = FreezeLog.now()
	_day_arrivals(seconds)
	FreezeLog.fine("rules: arrivals", _fn)


## N34 (27 Dec 2026): one step of the rules' clock for the boats at sea. Whatever a boat brings is there at the moment the boat is, not at the next dawn.
## day_ends: this step ends the day; then what has arrived is told with the rest of the day's news (_day_boats, _day_told_all).
func sea_step(seconds: float, day_ends: bool) -> void:
	var landed := Voyages.go(seconds)
	var charted := Chart.go(seconds)
	if day_ends:
		return
	var phase := day_phase()
	if not Routes.list.is_empty():
		_routes_ashore(phase, _in_turn and _by_parts())
	Outposts.ready()
	if phase >= float(Outposts.cfg.sail.home) and phase - seconds / float(Coin.cfg.rent.every_seconds) < float(Outposts.cfg.sail.home):
		camps_home()
	var said := voyages_landed(_in_turn and _by_parts()) if landed else ""
	if charted:
		var c := charts_day()
		said = c if said == "" else said
		refresh(false, _in_turn and _by_parts())               # (a boat that is home is the town's again)
	if said != "":
		note = said
		if game_ui:
			game_ui.toast(said)


## V3 (25 Dec 2026): the end of a day is a lot of work at once, so in play it is done a part at a time, each in a picture of its own: the clock stands
## at sunrise until all of it is done, and no other rule has its turn. Whatever the player does with a click or a key comes after it (_input): then the
## rest is done at once. A test that runs the clock on by itself gets it all in one go.
var _day_parts: Array = []                  # what is left of the day's end, in order
var _part_waits := 0                        # pictures the next part has waited in
var _day_told := ""                         # what it has to say
var _day_note := ""

func _input(e: InputEvent) -> void:
	if not _dawn_out.is_empty() and _day_parts.is_empty() and (_is_act(e) or (e is InputEventMouseButton and not e.pressed) or (e is InputEventKey and not e.pressed)):
		_dawn_out = {}                                           # DAYEND1: a plan half made in the middle of the day is begun again: he may be changing what it goes by
	if town_behind() and _is_act(e):                          # N5c: the player does the next thing: first the town follows the last one
		finish_rules()
	if _day_parts.is_empty() or not (e is InputEventKey or (e is InputEventMouseButton and (e as InputEventMouseButton).button_index <= MOUSE_BUTTON_MIDDLE)):
		return
	finish_day()


## N5c: may this key or button do something to the town? (Not: the pointer moves, the wheel, the view turned, moved or tilted, Shift or Control held.)
const VIEW_KEYS := [KEY_W, KEY_A, KEY_S, KEY_D, KEY_Q, KEY_E, KEY_R, KEY_F, KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT, KEY_SHIFT, KEY_CTRL, KEY_ALT, KEY_META, KEY_TAB]
func _is_act(e: InputEvent) -> bool:
	if e is InputEventMouseButton:
		return e.button_index == MOUSE_BUTTON_LEFT and e.pressed and not e.alt_pressed or e.button_index == MOUSE_BUTTON_RIGHT and not e.pressed
	return e is InputEventKey and e.pressed and not e.echo and (e.ctrl_pressed or e.meta_pressed or not e.keycode in VIEW_KEYS) and not e.keycode in [KEY_CTRL, KEY_META, KEY_SHIFT, KEY_ALT]


## All that is left of the day's end, now.
func finish_day() -> void:
	if _day_parts.is_empty() or _day_on:
		return
	var was := _tick_whole
	_tick_whole = true
	GameClock.stand()
	while not _day_parts.is_empty():
		finish_rules()
		_day_part()
	GameClock.done()
	_tick_whole = was


var _day_on := false                        # a part of it is being done now
func _day_part() -> void:
	_day_on = true
	(_day_parts.pop_front() as Callable).call()
	_day_on = false


## 1. Rent, stone, trades and mills of every town.
func _day_sums() -> void:
	FreezeLog.cause("end of day")
	var _fn := FreezeLog.now()
	for tid in Towns.ids():
		var b := Towns.book(tid)
		b.kept = []
		for s in services:
			if int(s.get("town", 0)) == tid and not s.has("site"):
				b.kept.append(str(s.kind))
		Coin.rent_day(fams_by.get(tid, []), tid)
		stone_day(tid, int(b.stock.get("stone", 0)))          # M1: (before the day's stone goes in) what the quarries made is of their own quarry
		Trades.day(trade_by.get(tid, {}), tid)                # the quarries' stone goes into that town's stock (A1)
		lime_day(tid)                                         # M4: the kilns burn
		works_day(tid)                                        # S1: the mills grind
		boatyard_day(tid)                                     # S3: the boatwrights work
		Origins.settle_book(b)
		Founding.eat(b, int(_stock_fed.get(tid, 0)))          # the settlers' own food goes down (T2)
		var ship_said := trade_post_day(tid)                  # J6: the trade post puts unsold goods by; the ship may call
		if ship_said != "":
			ship_note = ship_said
		var going := Approval.day(b, float(approval_by.get(tid, {}).get("score", 50)), Play.families(tid))   # G6: very low approval, days running
		for k in going:
			if family_leaves(tid):
				left_note = "A family has left %s: approval has been under %d%% for %d days." % [str(b.name) if str(b.name) != "" else "the town", int(Approval.cfg.leave_below), int(b.low_days)]
	FreezeLog.fine("rent day sums", _fn)


## 2. (live_tick, town by town) 3. The game is saved.
func _day_saved() -> void:
	var _fn := FreezeLog.now()
	if bool(Play.cfg.get("autosave", true)):                # v1.141: the game is saved every rent day
		var _fa := Time.get_ticks_usec()
		if spread and _by_parts():
			SaveGame.save_aside(self, "auto")                      # V3
		else:
			SaveGame.save(self, "auto")
		FreezeLog.part("autosave", _fa)
	_fn = FreezeLog.fine("autosave", _fn)


func _exit_tree() -> void:
	SaveGame.settle()                                       # V3: (a game that closes has written down its last autosave)


## 4. The boats between towns, the building sites and the boats that land today.
func _day_routes() -> void:
	var _fn := FreezeLog.now()
	var route_said := routes_day()                         # J4: the player's boats carry goods between towns
	BoatsLive.today(self)                                  # O11 step 7: now it is known who sails today
	_fn = FreezeLog.fine("routes of the day", _fn)
	if route_said != "" or ship_note != "":
		FreezeLog.cause("a ship or route's news")
	if route_said != "" and ship_note == "":
		ship_note = route_said
	var ab := Towns.book()
	note = "Rent day%s: %d coin came in, %d went on upkeep." % [(" in " + str(ab.name)) if Towns.ids().size() > 1 else "", int(ab.last_rent), int(ab.last_upkeep)]
	var told := sites_day()
	_fn = FreezeLog.fine("building sites of the day", _fn)
	if ship_note != "":
		told = ship_note
		ship_note = ""
		refresh(false, _by_parts())
	_day_told = told


func _day_boats() -> void:
	var told := _day_told
	var _fn := FreezeLog.now()
	var landed := voyages_landed()                            # J3: boats that land at this very step (all others: sea_step)
	_fn = FreezeLog.fine("voyages of the day", _fn)
	if landed != "":
		told = landed
	_day_told = told


## 5. Exploring boats, outposts, what is left over, and the day's records.
func _day_told_all() -> void:
	var told := _day_told
	var _fn := FreezeLog.now()
	var charted := charts_day()                               # X3: exploring boats reach an island
	if charted != "" and told == "":
		told = charted
	_fn = FreezeLog.fine("charts of the day", _fn)
	var camps := outposts_day()                               # J5: the outposts' boats come home
	_fn = FreezeLog.fine("outposts of the day", _fn)
	if camps != "" and told == "":
		told = camps
	if left_note != "":
		told = left_note
		left_note = ""
		refresh(false)
	if told != "":
		note = told
		if game_ui:
			game_ui.toast(told)
	for ktid in Towns.ids():                                # issue 19: what is left keeps until it spoils
		if trade_by.has(ktid):
			Keeping.day(Towns.book(ktid), (trade_by[ktid] as Dictionary).get("goods", {}), shipped_today(ktid))
			if LiveFish.on() and LiveFish.towns.has(ktid):         # O8, O9
				Keeping.live(Towns.book(ktid), Salting.less(LiveFish.towns[ktid], LiveFish.there(LiveFish.towns[ktid])))
	_fn = FreezeLog.fine("what is left keeps", _fn)
	records_day()                                           # P1: every town writes the day down
	_fn = FreezeLog.fine("records", _fn)
	_day_note = note                                        # K1: every family's day is worked out again each rent day, not only at an arrival or a new building
	_sites_due = services.any(HarbourSite.waits) or Terraces.at_work           # W1: in that look, after the houses have had theirs, the quays, piers and breakwalls still being built get what is left
	_sites_said = ""


## 6. (the rebuild) 7. W1: a quay, pier or breakwall that was finished in it works from now on.
func _day_sites() -> void:
	if _sites_said == "":
		return
	_day_note = _sites_said
	refresh(false, _by_parts())
	if game_ui:
		game_ui.toast(_day_note)


## 8. The end of it, and the families that arrive at this hour.
func _day_done(seconds: float) -> void:
	note = _day_note
	_households_panel()
	_status()
	_day_arrivals(seconds)


func _day_arrivals(seconds: float) -> void:
	var coming := {}                                          # each town has its own arrival clock (F1)
	for tid in Towns.ids():
		var b := Towns.book(tid)
		var wait := arrival_wait(tid)
		if wait <= 0.0 or int(Play.room_by.get(tid, 0)) <= 0:
			b.grow_t = 0.0
			continue
		b.grow_t = float(b.grow_t) + seconds
		if float(b.grow_t) >= wait:
			b.grow_t = 0.0
			coming[tid] = 1
	if not coming.is_empty():
		arrive(coming)


## Seconds of the game between two families in this town (0 = nobody comes). G6: approval sets the pace; G8: perks.
func arrival_wait(tid: int) -> float:
	return Approval.arrival_seconds(Play.families(tid), float(approval_by.get(tid, {}).get("score", 50)), "slow") * Towns.effect("arrival_wait_factor", tid)


## Families arrive now: {town id: how many} (the clock, or a scripted game).
func arrive(coming: Dictionary) -> void:
	FreezeLog.cause("a family arriving")
	if Towns.on:                                              # G7: each new home costs the town stone and wood
		var can := {}
		for tid in coming:
			var n := 0
			for k in int(coming[tid]):
				var cost := Towns.trim(Play.home_cost(Play.families(tid) + int(Play.waiting_by.get(tid, 0)) + n), tid)
				var home_parts := Origins.spend(Towns.book(tid), int(cost.get("stone", 0))) if Play.can_pay_goods(cost, Towns.book(tid).stock) else {}   # M1
				if not Play.pay_goods(cost, Towns.book(tid).stock):
					home_short[tid] = Play.home_short(cost, Towns.book(tid).stock)
					break
				if Origins.on and int(cost.get("stone", 0)) > 0:      # the next house to go up in this town is of this stone
					var hq: Array = Towns.book(tid).get("home_stone", [])
					hq.append(Origins.main(home_parts))
					Towns.book(tid)["home_stone"] = hq
				for g in cost:
					Records.note(tid, g, "homes", int(cost[g]))
				if BuildLive.on():                                    # O11 step 6: carried there once the family has a house (BuildLive.housed)
					(BuildLive.paid.get_or_add(tid, []) as Array).append(cost)
				home_short.erase(tid)
				n += 1
			if n > 0:
				can[tid] = n
		coming = can
		if coming.is_empty():
			_status()
			return
	_arrivals = coming
	_arrive_refresh = true
	refresh(false, _in_turn and _by_parts())                   # (V3: in parts when the clock brought them)
	_arrive_refresh = false


## F3: a house drops one level (no rule of the game does this yet; a test and Test tools can). "" or why not.
func drop_house_level(id: String) -> String:
	var hl: int = households.house_level_of(id)
	if hl <= 1:
		return "This house is at level 1."
	var tid := int(house_town.get(id, 0))
	households.house_levels[id] = hl - 1
	fleet_dropped(tid, str(house_fn.get(id, "home")), hl, hl - 1)
	refresh(false)
	return ""


## G7, H1: a house has one storey more than its level. U1 (v1.222): worked out again right after the
## families' look, so a house that has just moved up shows its new height in the same refresh, not the next one.
func _level_floors() -> void:
	for h in plots.houses:
		if h.kind == "annex":
			continue
		var id := house_id(h)
		var lv := int(households.house_level_of(id)) if households != null else 1
		h["level"] = lv
		h.floors = mini(lv + 1, int(Play.cfg.levels_show.max_floors))   # H1: house level = storeys minus 1
		if lv >= int(Households.cfg.shows.get("grand_from", 99)):
			h["grand"] = true


## L2 (v1.223): the daily sum's fish meals are replaced by the live ones: a family has fish when it ate fish from
## its larder at the last meal. Every other food the day's sum gave it stays. Tuna stays on the daily sum.
func _live_join(tid: int, w: Dictionary) -> void:
	var T: Dictionary = LiveFish.towns.get(tid, {})
	var fed: Dictionary = LiveFish.fed(T) if not T.is_empty() else {}
	w["fish_sum"] = (w.had.get("fish", {}) as Dictionary).duplicate()   # L6: whom the daily sum would have given fish: they shop first
	if NewTime.on:
		w["sum_had"] = w.had.duplicate(true)                    # T5: whom the daily sum gave each food (they may walk further for it)
	var doors: Dictionary = w.get("door_had", {})               # K3: who bought at the maker's own door (the smallest towns) has it: those crates never reach a carrier
	w.had["fish"] = (doors.get("fish", {}) as Dictionary).duplicate()
	var live_goods := {"fish": true}                           # only foods that really have live sources here today
	if NewTime.on:                                            # T5: every food is live: what each family ate at sunrise
		var ate: Dictionary = T.get("ate_food", {}) if not T.is_empty() else {}
		for L in (T.get("plan", {}).get("landings", []) if not T.is_empty() else []):
			live_goods[str(L.get("good", "fish"))] = true
		live_goods.merge(LiveFish.there(T) if not T.is_empty() else {})   # O8: and what lies there from earlier days while its makers rest
		for g in NewTime.foods():
			if live_goods.has(str(g)):
				w.had[str(g)] = (doors.get(str(g), {}) as Dictionary).duplicate()
		for fk in fed:
			var g := str(ate.get(fk, "fish"))
			if not w.had.has(g):
				w.had[g] = {}
			w.had[g][str(fk)] = str(LiveFish.cfg.words.get("source", "fish from the larder")).replace("fish", Trades.cfg.goods.get(g, {}).get("name", g) if Trades.cfg.goods.get(g, {}) is Dictionary else g)
	else:
		for fk in fed:
			w.had.fish[str(fk)] = str(LiveFish.cfg.words.get("source", "fish from the larder"))
	var food := {}
	for g0 in w.had:
		for fk in w.had[g0]:
			if fed.has(fk) and (g0 == "fish" or NewTime.on):
				food[str(fk)] = w.had[g0][fk]
	for g in w.had:
		if str(Trades.cfg.goods.get(g, {}).get("need", "")) != "food":
			continue
		for fk in w.had[g]:
			if live_goods.has(str(g)) and not (doors.get(g, {}) as Dictionary).has(fk):
				continue                                          # K3: a crate it ate from its larder: counted above
			if not food.has(fk):
				food[fk] = w.had[g][fk]
				if RealCarry.on and not T.is_empty():             # fish only: this family ate another food, from the daily sum: it is not hungry
					(T.get_or_add("ate_food", {}) as Dictionary)[str(fk)] = str(g)
					(T.get_or_add("hungry", {}) as Dictionary).erase(str(fk))
			if RealCarry.on and not T.is_empty():
				(T.get_or_add("spare", {}) as Dictionary).erase(str(fk))   # nor is it on its last crate of food
	w.supplied["food"] = food
	w.fed = food
	if not GoodsLive.keys().is_empty():                        # O11: firewood, wine, oil, pottery, clothing: who really bought them
		GoodsLive.join(T, w)


func _efforts_ground() -> int:
	return hash([Levelling.pads, Levelling.stands, Terraces.turn, feet()._seen, hill])


## LD1: the efforts that came with the save, of ways known to be the right ones for the ground as it is now (KeptWays).
func efforts_known(of: Dictionary, ways: Dictionary) -> void:
	var ground := _efforts_ground()
	if ground != _efforts_for:
		_efforts_for = ground
		_efforts = {}
	for k in of:
		_efforts[k] = [ways[k], of[k]]


## LD1: is the plan of the day still to be made after a load, or for something built just now? (It decides when the fish is landed, and so when the boats sail.)
func day_plan_due() -> bool:
	return LiveFish.on() and spread and not Pace.old and _live_sig != _live_key()


## L2: the day's plan for the live fish of a town, from what the daily sum decided (trade_by) and the town as it
## stands: where each boat lands and where its catch goes, which stalls each store house serves, which stall each
## family shops at, and the carriers. Ways are found along the lanes (track_way) and remembered until they change.
func live_plan(tid: int) -> Dictionary:
	_plan_ready(tid)
	var out := {}
	_walk_held += 1                                            # (it asks for hundreds of ways: a third of its time went into looking each time whether a lane had changed)
	_live_plan_of(tid, out, func() -> bool: return false)
	_walk_held -= 1
	return out.plan


func _plan_ready(tid: int) -> void:
	if land == "island" and not (trade_by.get(tid, {}) as Dictionary).is_empty():
		moorings().refresh()
	feet().look()
	walk_facts()
	var ground := _efforts_ground()
	if ground != _efforts_for:
		_efforts_for = ground
		_efforts = {}


## DAYEND1: the plan of `tid`, put into `out` as "plan" when it is ready. `breathe` is asked between two houses, ways or goods: it says true when the plan is not wanted any more, and may wait for the next
## picture before it answers (_dawn_plan). Everything is asked in the same order either way: ends less than a metre apart share the way that was found first.
func _live_plan_of(tid: int, out: Dictionary, breathe: Callable) -> void:
	var w: Dictionary = trade_by.get(tid, {})
	var plan := {"landings": [], "links": [], "shoppers": [], "carriers": {"mule": 0, "cart": 0, "porter": 0}, "places": [], "fallback": {}}
	if w.is_empty():
		out["plan"] = plan
		return
	if Choices.any(Towns.book(tid)):                           # O12: what he has decided about carrying here; only while the plan is made (it goes again below)
		plan["book"] = Towns.book(tid)
	var idx := []
	var svs := []
	for i in services.size():
		if int(services[i].get("town", 0)) == tid:
			idx.append(i)
			svs.append(services[i])
	var key_of := func(kind: String, si: int) -> String: return "%s:%d" % [kind, int(idx[si]) if si >= 0 and si < idx.size() else -1]
	var at_key := {}
	var at_of := {}
	for h in plots.houses:
		if str(h.get("kind", "")) != "annex":
			at_of[house_id(h)] = h.m
	var eff := way_effort
	var stalls: Array = w.get("stalls", [])
	var fish_stalls := []
	for st in stalls:
		if str(st.good) == "fish" and int(st.service) < idx.size():
			var k: String = key_of.call("stall", int(st.service))
			plan.places.append(k)
			at_key[k] = services[idx[int(st.service)]].at
			fish_stalls.append(k)
	for so in w.get("stores", []):
		if int(so.service) < idx.size():
			var k: String = key_of.call("store", int(so.service))
			plan.places.append(k)
			at_key[k] = services[idx[int(so.service)]].at
			for gk in so.get("gave", {}):
				var kk := int(str(gk).get_slice("/", 1))
				if str(gk).get_slice("/", 0) == "fish" and kk < stalls.size():
					var sk: String = key_of.call("stall", int(stalls[kk].service))
					if at_key.has(sk):
						plan.links.append({"from": k, "to": sk, "eff": eff.call(at_key[k], at_key[sk]), "cart": true, "goods": ["fish"]})
	for k in fish_stalls:                                     # a stall that goes: the nearest other one takes what was on its way
		var best := ""
		var bd := INF
		for o in fish_stalls:
			if o != k and (at_key[o] as Vector2).distance_to(at_key[k]) < bd:
				bd = (at_key[o] as Vector2).distance_to(at_key[k])
				best = o
		if best != "":
			plan.fallback[k] = best
	LiveFish.ready()
	var H := harbour_cfg()
	if land == "island":
		moorings().refresh()
	var taken := {"used": berths_of(tid).used}                  # L3: route and outpost boats have first claim on the berths
	for tr in w.get("trips", []):
		if str(tr.good) != "fish" or not at_of.has(str(tr.id)):
			continue
		if await breathe.call():
			return
		var hid := str(tr.id)
		var rod: Dictionary = w.get("rods", {}).get(hid, {})     # N1: what its men with rods bring is a landing of its own, below
		if not rod.is_empty() and not w.boats.has(hid):
			continue
		var to: String = key_of.call("store" if tr.has("store") else "stall", int(tr.get("store", tr.get("stall", -1))))
		var dv := deliver_key(hid, "fish", tid)                               # RC4: the player's choice of drop-off, if it is still there
		if dv != "" and plan.places.has(dv):
			to = dv
		var park := _live_park(hid, at_of[hid], at_key.get(to, null), tid, eff, taken)   # L3: anchored, a ramp or a berth: the quickest to the drop-off
		var land: Vector2 = park.get("at", at_of[hid])
		var own := []
		for m in w.get("makers", []):
			if str(m.get("id", "")) == hid and str(m.get("good", "")) == "fish":
				for f in int(m.get("n", 1)) - int(rod.get("n", 0)):
					own.append("%s/%d" % [hid, f])
		plan.landings.append({"house": hid, "at": land, "n": int(tr.n) - Angling.part(rod, int(tr.n)), "own": own, "to": to, "park": str(park.get("kind", "anchor")),
			"row": float(park.get("row", 0.0)), "eff": float(park.get("eff", INF)), "hour": LiveFish.landing_hour(hid)})   # T2: boats land 9:00 to 10:30
		plan.landings[-1]["ashore"] = Berthing.ashore(float(plan.landings[-1].hour) + float(plan.landings[-1].row), berth_wait(hid, str(park.get("kind", ""))))   # Y2: that is when the boat arrives; its fish waits until it has berthed
	angling().plan(w, plan.landings, key_of, at_key, at_of, eff, tid)   # N1
	if await breathe.call():
		return
	if not fish_stalls.is_empty():                            # person 2 of each family not fishing shops at its nearest fish stall in reach
		var reach := float(Households.cfg.needs.food.reach)
		for h in plots.houses:
			if str(h.get("kind", "")) == "annex" or int(h.get("town", 0)) != tid or str(h.get("use", "home")) == "fishing":
				continue
			if await breathe.call():
				return
			var hid := house_id(h)
			var best := ""
			var be := INF
			for k in fish_stalls:
				if (at_key[k] as Vector2).distance_to(h.m) > reach * 1.5:
					continue
				var e: float = eff.call(h.m, at_key[k])
				if e < be:
					be = e
					best = k
			var fs: Dictionary = w.get("fish_sum", {})
			for f in int(h.get("families", 1)):                   # L6: a family the daily sum reaches with fish shops too, by the nearest stall,
				var fk := "%s/%d" % [hid, f]                          # even where the lanes alone are longer than the reach (the piazza is open ground)
				if best != "" and (be <= reach or fs.has(fk)):
					plan.shoppers.append({"fam": fk, "stall": best, "eff": minf(be, reach), "first": fs.has(fk)})
		var firsts: Array = plan.shoppers.filter(func(x): return bool(x.first))   # L6: those the daily sum would feed fish set out first
		var rest: Array = plan.shoppers.filter(func(x): return not bool(x.first))
		plan.shoppers = firsts + rest
	if NewTime.on:                                            # T5: every food carried live, as crates, by the same rules
		await _live_plan_foods(tid, w, plan, idx, key_of, at_key, at_of, eff, breathe, taken)
		if await breathe.call():
			return
		_live_plan_town(tid, w, plan, idx, key_of, at_key)
	var C: Dictionary = carry_for(tid, svs).get("carry", {})
	plan.carriers = {"mule": int(C.get("mules", 0)), "cart": int(C.get("carts", 0)), "porter": 0 if int(C.get("mules", 0)) + int(C.get("carts", 0)) > 0 else int(LiveFish.cfg.porters)}
	if RealCarry.on and NewTime.on:                          # O11
		await GoodsLive.plan(tid, w, plan, at_of, at_key, key_of, func(a, b): return _way_eff(a, b, eff), func(hid, g): return deliver_key(hid, g, tid), breathe)
	if await breathe.call():
		return
	if RealCarry.on:                                          # RC4: a mule goes only where it is given: a leg is carried by the mules locked to it
		var locks := Carrying.locks(Towns.book(tid))
		for L in plan.landings:                               # the boat leg: a mule locked to the fishing house carries instead of the family
			if str(L.get("park", "")) == "shore":                 # (N1: one fish needs no mule)
				continue
			L["mules"] = int(locks.get(Carrying.key_house(str(L.house).get_slice("#", 0)), 0))
			if int(C.get("carts", 0)) > 0 and str(L.to) != "" and at_key.has(str(L.to)):   # O11: a town cart may fetch a full load where there are no steps
				L["cart"] = _cart_way(L.at, at_key[str(L.to)])
			if await breathe.call():
				return
		var old_links: Array = plan.links                     # RC4: a store house supplies every fish stall in its reach that its card leaves on,
		plan.links = []                                        # not only those the daily sum sent fish to (it may be the player's choice of drop-off)
		for so in w.get("stores", []):
			if int(so.service) >= idx.size():
				continue
			var fk: String = key_of.call("store", int(so.service))
			var so_name := Choices.name_at("store", services[idx[int(so.service)]].at)
			for l in so.get("links", []):
				var ks := int(l.stall)
				if ks >= stalls.size() or not NewTime.goods().has(GoodsLive.key_of(str(stalls[ks].good))) or int(stalls[ks].service) >= idx.size() or \
						not Choices.allows(Towns.book(tid), GoodsLive.key_of(str(stalls[ks].good)), so_name, Choices.name_at("stall", services[idx[int(stalls[ks].service)]].at)):   # K3: from his own table, not from the day's sum: a switch counts at once
					continue
				if await breathe.call():
					return
				var tk: String = key_of.call("stall", int(stalls[ks].service))
				if not at_key.has(fk) or not at_key.has(tk):
					continue
				var e0 := INF
				for ol in old_links:
					if str(ol.from) == fk and str(ol.to) == tk:
						e0 = float(ol.eff)
				if is_inf(e0):
					e0 = _way_eff(at_key[fk], at_key[tk], eff)
				plan.links.append({"from": fk, "to": tk, "eff": e0, "cart": _cart_way(at_key[fk], at_key[tk]), "goods": [GoodsLive.key_of(str(stalls[ks].good))]})
		if NewTime.on and not StockLive.goods().is_empty():   # O11 step 4: stone, timber, clay and all else of the stock
			var stores := []
			for so in w.get("stores", []):
				if int(so.service) < idx.size():
					stores.append([key_of.call("store", int(so.service)), services[idx[int(so.service)]].at, so.get("way_from", {})])
			var stall_keys := []
			for st in stalls:
				if bool(st.get("staffed", false)) and int(st.service) < idx.size():
					stall_keys.append([key_of.call("stall", int(st.service)), str(st.good)])
			await StockLive.plan(LiveFish.towns.get(tid, {}), w, plan, Towns.book(tid).stock, at_of, at_key, stores, stall_keys, haul_spot(tid), heap_spot(tid), func(a, b): return _way_eff(a, b, eff),
				func(hid, g): return deliver_key(hid, g, tid), func(n): return Carrying.queue_most(n), breathe)
			if await breathe.call():
				return
			var way_eff := func(a: Vector2, b: Vector2) -> float: return _way_eff(a, b, eff)
			await WorksLive.plan(self, tid, w, plan, stores, way_eff, breathe)   # O11 step 5: potters, bakers, kilns, mills ... have what they need brought to them
			BuildLive.plan(self, tid, w, plan, stores, way_eff)   # step 6: building sites
			if await breathe.call():
				return
			await BoatsLive.plan(self, tid, w, plan, stores, way_eff, breathe)   # step 7: boats and roads
			if await breathe.call():
				return
			for L in plan.landings:
				if await breathe.call():
					return
				if L.has("stock"):
					L["mules"] = int(locks.get(Carrying.key_house(str(L.house).get_slice("#", 0)), 0))
					if int(C.get("carts", 0)) > 0 and at_key.has(str(L.to)):
						L["cart"] = _cart_way(L.at, at_key[str(L.to)])
		if StoreRules.on() and not StockLive.goods().is_empty():
			await _lay_stores(tid, w, plan, idx, key_of, at_key, eff, int(C.get("carts", 0)) > 0, breathe)   # SH1
			if await breathe.call():
				return
		GoodsLive.keepers(w, plan, stalls.filter(func(st): return bool(st.get("staffed", false)) and int(st.service) < idx.size()).map(func(st): return [key_of.call("stall", int(st.service)), st]))   # step 9: who keeps a stall fetches for it too
		if plan.has("book"):
			_lay_choices(tid, plan, at_key)                      # O12
		var given := {}                                        # SH1: store house -> the porters, mules and carts that work only for it: they fetch for it too
		for kd in ["porter", "mule", "cart"]:
			var Lk := Carrying.locks(Towns.book(tid), kd)
			var left_g := live_porters(w) if kd == "porter" else 1 << 30
			for k in (plan.get("stores", {}) if not Lk.is_empty() else {}):
				var ng := mini(left_g, int(Lk.get(Carrying.key_service(at_key[k]), 0)))
				if ng > 0:
					left_g -= ng
					(given.get_or_add(k, {}) as Dictionary)[kd] = ng
		for L in (plan.landings if not given.is_empty() else []):
			if given.has(str(L.get("to", ""))) and not str(L.get("crew", "")) in ["rod", "porters"] and str(L.get("park", "")) != "shore":
				L["given"] = given[str(L.to)]
		for li in plan.links:                                 # the store house leg: mules locked to the store house; otherwise the town's porters
			if await breathe.call():
				return
			var of_ := str(li.of) if li.has("of") else str(li.from)   # (step 6: goods set aside in a store house are carried by its mules too)
			var sv_i := int(of_.get_slice(":", 1)) if of_.begins_with("store:") else -1   # (step 4: the loose heap has no mules of its own)
			li["mules"] = int(locks.get(Carrying.key_service(services[sv_i].at), 0)) if sv_i >= 0 and sv_i < services.size() else 0
			if given.has(of_):
				li["given"] = given[of_]                          # SH1: and its own porters and carts
			if int(C.get("carts", 0)) > 0 and bool(li.get("cart", false)) and at_key.has(str(li.from)) and at_key.has(str(li.to)):
				li["eff_cart"] = _cart_eff(at_key[str(li.from)], at_key[str(li.to)])   # N5b: its own way, without steps, may be longer
		if int(C.get("carts", 0)) > 0:
			for L in plan.landings:
				if await breathe.call():
					return
				if bool(L.get("cart", false)) and at_key.has(str(L.get("to", ""))):
					L["eff_cart"] = _cart_eff(L.at, at_key[str(L.to)])
		var g_p := mini(live_porters(w), Carrying.locked_count(Towns.book(tid), "porter"))   # SH1: who is given to a store house does not roam
		var g_c := Carrying.locked_count(Towns.book(tid), "cart")
		plan.carriers.porter = maxi(0, live_porters(w) - g_p)
		plan.carriers.cart = maxi(0, int(C.get("carts", 0)) - g_c)
		plan["given"] = {"porter": g_p, "cart": g_c}
		plan.carriers.mule = maxi(0, int(C.get("mules", 0)) - Carrying.locked_count(Towns.book(tid)))   # K3: (it was 0: only fish was carried)
		plan["caps"] = _live_caps(tid, w, idx, key_of)
		await _live_near(tid, plan, stalls.filter(func(st): return bool(st.get("staffed", false)) and int(st.service) < idx.size()).map(func(st): return [key_of.call("stall", int(st.service)), GoodsLive.key_of(str(st.good))]), at_key, eff, int(C.get("carts", 0)) > 0, breathe)
		if await breathe.call():
			return
		var by_eff: Array = range(plan.links.size()).map(func(i): return [float(plan.links[i].eff), i])   # where two are in equal need the shortest way goes first
		by_eff.sort()
		plan.links = by_eff.map(func(e): return plan.links[e[1]])
		await Salting.plan(self, tid, w, plan, at_key, idx, eff, breathe)      # O7
		if plan.has("book"):
			_lay_salting(tid, plan, at_key)
		if await breathe.call():
			return
		var carts := int(C.get("carts", 0)) > 0
		var spots: Dictionary = plan.get("spots", {})             # O6: how far it is from one stop of a round to the next
		var by_hand := {}                                        # HC1: the ends of the ways from the quay on which a hand cart goes: from one of them to the next it goes too
		for li in plan.links:
			if li.has("hand_cart"):
				by_hand[at_key.get(str(li.to), spots.get(str(li.to)))] = true
		await Rounds.plan(plan, _hops_of.get_or_add(tid, {}) as Dictionary, func(k: String) -> Variant: return at_key.get(k, spots.get(k)), func(a: Vector2, b: Vector2) -> float: return _way_eff(a, b, eff),
			func(a: Vector2, b: Vector2) -> float: return _cart_eff(a, b) if (carts or by_hand.has(a) and by_hand.has(b)) and _cart_way(a, b) else INF, breathe)
		if await breathe.call():
			return
	plan.erase("book")
	out["plan"] = plan


# ---------------------------------------------------------------- SH1: what the store houses take in

## The stores of the plan with their space and ranges, and for each maker's (or boat's) goods the store they go to: the nearest that takes them now (StoreRules.choose); the others stay in reserve, and so do the stalls
## that sell the good, for when no store has room (LiveFish._elsewhere).
func _lay_stores(tid: int, w: Dictionary, plan: Dictionary, idx: Array, key_of: Callable, at_key: Dictionary, eff: Callable, carts: bool, breathe: Callable) -> void:
	var b := Towns.book(tid)
	plan["stores"] = {}
	var known := {}                                            # store or stall -> {house: effort}, as the day's sum knows it
	var name_ := {}
	for so in w.get("stores", []):
		if int(so.service) < idx.size():
			var k: String = key_of.call("store", int(so.service))
			var sv: Dictionary = services[idx[int(so.service)]]
			name_[k] = Choices.name_at("store", sv.at)
			plan.stores[k] = StoreRules.in_plan(b, name_[k], str(sv.kind), int(sv.get("level", 1)))
			known[k] = so.get("way_from", {})
	if plan.stores.is_empty():
		return
	var sells := {}                                            # good -> the stalls that sell it: those somebody keeps, and those nobody keeps that the store houses serve (else it would lie at the maker's for good)
	var served := {}
	for li in plan.links:
		if str(li.to).begins_with("stall:"):
			served[str(li.to) + "|" + str(li.goods[0])] = true
	for st in w.get("stalls", []):
		if int(st.service) < idx.size():
			var k: String = key_of.call("stall", int(st.service))
			if at_key.has(k) and (bool(st.get("staffed", false)) or served.has(k + "|" + GoodsLive.key_of(str(st.good)))):
				(sells.get_or_add(GoodsLive.key_of(str(st.good)), []) as Array).append(k)
				name_[k] = Choices.name_at("stall", at_key[k])
				known[k] = st.get("way_from", {})
	var first := {}                                            # the goods whose first crates always find room in a store: what the works use, and what no stall sells
	for li in plan.links:
		if str(li.to).begins_with("in:"):
			for g in li.goods:
				first[str(g)] = true
	for L in plan.landings:
		if plan.stores.has(str(L.get("to", ""))) and not sells.has(str(L.get("good", "fish"))):
			first[str(L.get("good", "fish"))] = true
	for k in plan.stores:
		plan.stores[k]["first"] = first
	var T: Dictionary = LiveFish.towns.get(tid, {})
	var there := StoreRules.tally(T, plan.stores)
	var steered: bool = plan.has("book") and Choices.any(b)
	var ways := func(L: Dictionary, keys: Array) -> Dictionary:   # {place: effort} (a door's way is known to the day's sum; only a boat's is looked for: to the two nearest in a straight line, unless the player has a say in it. All of them cost 60 ms more in a town with four stores)
		var out := {}
		var ask := []
		for k: String in keys:
			var e := float(known[k].get(str(L.house).get_slice("#", 0), INF)) if str(L.get("park", "")) == "house" else INF
			out[k] = float(L.eff) if k == str(L.to) else e if not is_inf(e) else float(_way_cache.get(_eff_key(L.at, at_key[k]), INF))
			if is_inf(out[k]):
				ask.append([(at_key[k] as Vector2).distance_squared_to(L.at), k])
		ask.sort()
		for i in (ask.size() if steered else mini(ask.size(), 2)):
			out[ask[i][1]] = _way_eff(L.at, at_key[ask[i][1]], eff)
		return out
	for L in plan.landings:
		var to := str(L.get("to", ""))
		if not plan.stores.has(to) or bool(L.get("there", false)) or str(L.get("crew", "")) == "porters":
			continue
		if await breathe.call():
			return
		var good := str(L.get("good", "fish"))
		var me := "land:" + str(L.house)
		var all := []
		var e_to: Dictionary = ways.call(L, plan.stores.keys())
		for k in plan.stores:
			all.append([name_[k], e_to[k], k])
		all.sort_custom(func(x, y): return [x[1], x[2]] < [y[1], y[2]])
		if plan.has("book"):
			all = Choices.targets(b, good, me, all)
		if all.is_empty():
			continue                                             # (_lay_choices says it: barred)
		var order := all.map(func(o): return [o[2], o[1]])
		var stops: bool = L.has("door_most") and LiveFish.held(T, me) + int(L.n) > int(L.door_most)
		var pick: Array = StoreRules.choose(T, plan, there, order, good, stops)
		if pick[0] != to:
			L.to = pick[0]
			L.eff = float(pick[1]) if not is_inf(float(pick[1])) else _way_eff(L.at, at_key[pick[0]], eff)
			if carts and str(L.get("park", "")) != "shore":
				L["cart"] = _cart_way(L.at, at_key[pick[0]])
		StoreRules.comes(plan, str(pick[0]), good)
		L["others"] = order.filter(func(o): return o[0] != pick[0] and not is_inf(o[1]))
		L["far"] = []
		if not L.has("stock"):
			var e_st: Dictionary = ways.call(L, sells.get(good, []).filter(func(k): return not plan.has("book") or Choices.allows(b, good, me, name_[k])))
			for k in e_st:
				if not is_inf(e_st[k]):
					L.far.append([e_st[k], k, INF])
			L.far.sort_custom(func(x, y): return [x[0], x[1]] < [y[0], y[1]])
	for li in plan.links:                                      # from a quay, or from the loose heap: the nearest that has room
		if not plan.stores.has(str(li.to)) or li.has("named") or not (str(li.from).begins_with("quay:") or str(li.from) == StockLive.HEAP):
			continue
		if await breathe.call():
			return
		var from: Vector2 = plan.get("spots", {}).get(str(li.from), plan.get("heap_at", Vector2.ZERO))
		var order := StockLive.by_way(plan.stores.keys().map(func(k): return [k, at_key[k]]), from, func(x, y): return _way_eff(x, y, eff), "", 3)
		if plan.has("book"):
			order = order.filter(func(o): return Choices.allows(b, str(li.goods[0]), CarryNow.by_spot(str(li.from), from), name_[o[0]]))
		if order.is_empty():
			continue
		var pick: Array = StoreRules.choose(T, plan, there, order, str(li.goods[0]), true)
		StoreRules.comes(plan, str(pick[0]), str(li.goods[0]))
		if pick[0] != str(li.to):
			li.to = pick[0]
			li.eff = _way_eff(from, pick[1], eff)
			if str(li.from).begins_with("quay:"):                   # (HC1: how far it is for a cart is another thing too now)
				BoatsLive.cart_ways(self, plan, li, from, pick[1], not li.has("beasts"))
			elif carts and bool(li.get("cart", false)):
				li["cart"] = _cart_way(from, pick[1])


# ---------------------------------------------------------------- O12: the player's choices in the plan

## Every way of the plan hears what he has decided about it: one he has closed goes, and each says who may carry (WhoCarries).
func _lay_choices(tid: int, plan: Dictionary, at_key: Dictionary) -> void:
	var b := Towns.book(tid)
	var spots: Dictionary = plan.get("spots", {})
	var kept := []
	for li in plan.links:
		var f = at_key.get(str(li.from), spots.get(str(li.from)))
		var t = at_key.get(str(li.to), spots.get(str(li.to)))
		if f == null or t == null:
			kept.append(li)
		elif Choices.allows(b, str(li.goods[0]), CarryNow.by_spot(str(li.from), f), CarryNow.by_spot(str(li.to), t)):
			lay_who(tid, plan, li, f, t)
			kept.append(li)
	plan.links = kept
	for L in plan.landings:
		var t = at_key.get(str(L.get("to", "")))
		if t == null:
			continue
		if not Choices.allows(b, str(L.get("good", "fish")), "land:" + str(L.house), CarryNow.by_spot(str(L.to), t)):
			L["barred"] = true
			L.eff = INF
		lay_who(tid, plan, L, L.at, t)


## Who may carry on this one way (a link or a landing of the plan, from a to b). Once he has set anything here, carts come too unless he forbids them, wherever there are no steps.
func lay_who(tid: int, _plan: Dictionary, W: Dictionary, a: Vector2, b: Vector2) -> void:
	var book := Towns.book(tid)
	if not Choices.of(book).has("who") or str(W.get("crew", "")) == "rod":
		return
	var good := str(W.goods[0]) if W.has("goods") else str(W.get("good", "fish"))
	var may := Choices.may(book, good, "%s>%s" % [CarryNow.by_spot(str(W.from), a) if W.has("from") else "land:" + str(W.house), CarryNow.by_spot(str(W.to), b)])
	if may.is_empty():
		return
	W["may"] = may.duplicate()
	W["cart"] = int(may.get("cart", 0)) >= 0 and town_has_carts(tid) and _cart_way(a, b)


## The same for the salting houses' own carrying (O7): late in the day from the stalls and boats, in the morning to the store house.
func _lay_salting(tid: int, plan: Dictionary, at_key: Dictionary) -> void:
	var book := Towns.book(tid)
	if not Choices.of(book).has("who") or not plan.has("salting"):
		return
	var may := {}
	var land := {}
	for L in plan.landings:
		land["land:" + str(L.house)] = L.at
	for H in plan.salting.houses:
		var sat: Vector2 = services[int(str(H.key).get_slice(":", 1))].at
		var me := CarryNow.by_spot(str(H.key), sat)
		for k in H.ways:
			var from := CarryNow.by_spot(str(k), at_key.get(k, land.get(k)))
			var m := Choices.may(book, "fish", "%s>%s" % [from, me])
			if not m.is_empty() and not may.has(str(k)):
				may[str(k)] = m.duplicate()
		if str(H.store) != "":
			var m := Choices.may(book, "salted_fish", "%s>%s" % [me, CarryNow.by_spot(str(H.store), at_key.get(str(H.store)))])
			if not m.is_empty():
				may[str(H.key)] = m.duplicate()
	if not may.is_empty():
		plan.salting["may"] = may


## Does this building or house still stand? (names of Choices)
func _stands(place: String) -> bool:
	var kind := place.get_slice(":", 0)
	var rest := place.substr(kind.length() + 1).get_slice("#", 0)
	if kind in ["store", "stall", "salt"]:
		return services.any(func(s): return Choices.name_at(kind, s.at) == place)
	if kind == "land" and not rest.begins_with("works:") and not rest.begins_with("boat:"):
		return plots.houses.any(func(h): return str(h.get("kind", "")) != "annex" and house_id(h) == rest)
	if kind in ["site", "aside"]:
		return BuildLive.orders.has("site:" + place.get_slice("#", 1) if kind == "aside" else place)
	return true


var _hops_of := {}                                            # O6: town -> which of its places are near each other (Rounds.plan)


## O11 (29 Dec 2026): a maker's goods, or a catch, go to a store house. The stalls that sell them and are nearer than it (`near` of a landing, the nearest first) get what they need on the way: nobody
## walks past a stall in need, and nobody has to bring it back there (LiveFish._to_the_near). Not where the player has said where to (Deliver to). stall_keys: [[key, good], ...] of the stalls with somebody at them.
func _live_near(tid: int, plan: Dictionary, stall_keys: Array, at_key: Dictionary, eff: Callable, carts: bool, breathe: Callable) -> void:
	plan["sellers"] = {}
	for s in stall_keys:
		(plan.sellers.get_or_add(s[1], []) as Array).append(s[0])
	if not bool(GoodsLive.cfg().get("near_first", true)):
		return
	for L in plan.landings:
		var good := str(L.get("good", "fish"))
		if not str(L.get("to", "")).begins_with("store:") or L.has("stock") or bool(L.get("there", false)) or not plan.sellers.has(good) or is_inf(float(L.eff)) or deliver_key(str(L.house).get_slice("#", 0), good, tid) != "":
			continue
		var out := []
		for k in plan.sellers[good]:
			if await breathe.call():
				return
			var name_ := CarryNow.by_spot(str(k), at_key.get(k))
			if at_key.has(k) and (at_key[k] as Vector2).distance_to(L.at) < float(L.eff) and (not plan.has("book") or Choices.allows(plan.book, good, "land:" + str(L.house), name_)):   # (O12: not where he has said no)
				var e := _way_eff(L.at, at_key[k], eff)
				if e < float(L.eff):
					out.append([e, k, (_cart_eff(L.at, at_key[k]) if _cart_way(L.at, at_key[k]) else INF) if carts else INF,
						Choices.may(plan.book, good, "land:%s>%s" % [str(L.house), name_]) if plan.has("book") else {}])
		if not out.is_empty():
			out.sort_custom(func(x, y): return [x[0], x[1]] < [y[0], y[1]])
			L["near"] = out


var _angling: Angling
## N1: the families without a boat, who fish from the shore.
func angling() -> Angling:
	if _angling == null:
		_angling = Angling.new(self)
	return _angling


## The effort of the way between two spots, found once and kept while the lanes stay the same.
func _way_eff(a: Vector2, b: Vector2, eff: Callable) -> float:
	var k := _eff_key(a, b)
	if not _way_cache.has(k):
		_way_cache[k] = eff.call(a, b)
	return float(_way_cache[k])


static func _eff_key(a: Vector2, b: Vector2) -> String:
	return "%d,%d>%d,%d" % [int(a.x), int(a.y), int(b.x), int(b.y)]


## N5b: how hard a cart's own way is.
func _cart_eff(a: Vector2, b: Vector2) -> float:
	var k := "c%d,%d>%d,%d" % [int(a.x), int(a.y), int(b.x), int(b.y)]
	if not _way_cache.has(k):
		_way_cache[k] = cart_effort(a, b)
	return float(_way_cache[k])


## T5: the foods other than fish join the live plan: where each is made (its maker's house) and the hour it is ready,
## its stalls and the store houses that send to them; and each family's choices: the nearest stall of every food in
## reach. The way between two spots is worked out once per town and kept while the lanes stay the same.
func _live_plan_foods(tid: int, w: Dictionary, plan: Dictionary, idx: Array, key_of: Callable, at_key: Dictionary, at_of: Dictionary, eff: Callable, breathe: Callable, taken := {}) -> void:
	walk_facts()                                              # (F1: forgets the ways found on another map)
	var way := func(a: Vector2, b: Vector2) -> float: return _way_eff(a, b, eff)
	var foods: Array = NewTime.foods()
	var stalls: Array = w.get("stalls", [])
	var by_good := {}
	var far_of := {}                                          # stall -> {house: how far}: the day's sum knows it (O11: so the nearest two are the nearest on foot, not in a straight line)
	for st in stalls:
		var g := str(st.good)
		if g == "fish" or not (foods.has(g) or GoodsLive.has(GoodsLive.key_of(g))) or int(st.service) >= idx.size():
			continue
		var k: String = key_of.call("stall", int(st.service))
		if not plan.places.has(k):
			plan.places.append(k)
		at_key[k] = services[idx[int(st.service)]].at
		if not foods.has(g):                                     # O11: (GoodsLive.plan: who buys there)
			continue
		if not by_good.has(g):
			by_good[g] = []
		if not (by_good[g] as Array).has(k):
			by_good[g].append(k)
			far_of[k] = st.get("way_from", {})
	for so in w.get("stores", []):
		if int(so.service) >= idx.size():
			continue
		var k: String = key_of.call("store", int(so.service))
		if not plan.places.has(k):
			plan.places.append(k)
		at_key[k] = services[idx[int(so.service)]].at
		for gk in so.get("gave", {}):
			var g := str(gk).get_slice("/", 0)
			var kk := int(str(gk).get_slice("/", 1))
			if g == "fish" or not foods.has(g) or kk >= stalls.size():
				continue
			var sk: String = key_of.call("stall", int(stalls[kk].service))
			var have = null
			for li in plan.links:
				if str(li.from) == k and str(li.to) == sk:
					have = li
			if not at_key.has(sk):
				continue
			if have == null:
				plan.links.append({"from": k, "to": sk, "eff": way.call(at_key[k], at_key[sk]), "cart": true, "goods": [g]})
			elif not (have.get("goods", ["fish"]) as Array).has(g):
				have["goods"] = (have.get("goods", ["fish"]) as Array) + [g]
	var use_of := {}
	var at_fams := {}
	for h in plots.houses:
		if str(h.get("kind", "")) != "annex":
			use_of[house_id(h)] = str(h.get("use", "home"))
			at_fams[house_id(h)] = int(h.get("families", 1))
	for tr in w.get("trips", []):
		var g := str(tr.good)
		if g == "fish" or not foods.has(g) or not at_of.has(str(tr.id)):
			continue
		var to: String = key_of.call("store" if tr.has("store") else "stall", int(tr.get("store", tr.get("stall", -1))))
		if not at_key.has(to):
			continue
		var hid := str(tr.id)
		var dv := deliver_key(hid, g, tid)                            # K3: the player's choice of drop-off, as for fish
		if dv != "" and plan.places.has(dv):
			to = dv
		if await breathe.call():
			return
		var own := []                                            # K3: the makers' own families eat of it first, at home, as the fishers do
		for mk in w.get("makers", []):
			if str(mk.get("id", "")) == hid and str(mk.get("good", "")) == g:
				for f in int(mk.get("n", 1)):
					own.append("%s/%d" % [hid, f + (int(at_fams.get(hid, 0)) - int(mk.n) if g == "tuna" else 0)])   # (tuna: the upper families, the tartana's crew)
		var L := {"house": hid + "#" + g, "at": at_of[hid], "n": int(tr.n), "own": own, "to": to, "good": g,
			"park": "house", "row": 0.0, "eff": INF, "hour": LiveFish.ready_hour(hid, g)}
		var boat := {}                                           # K3: what a boat brings starts at the boat. Tuna comes with the fish of its house, in the same hour
		for F in plan.landings:
			if str(F.house) == hid and g == "tuna":
				boat = F
		if not boat.is_empty():
			for k in ["at", "park", "row", "hour", "ashore"]:
				L[k] = boat[k]
			L.eff = way.call(L.at, at_key[to])
		elif str(use_of.get(hid, "")) == "anchovy":
			var park := _live_park(hid, at_of[hid], at_key[to], tid, eff, taken)
			L.at = park.get("at", at_of[hid])
			L.park = str(park.get("kind", "anchor"))
			L.row = float(park.get("row", 0.0))
			L.eff = float(park.get("eff", INF))
		else:
			L.eff = way.call(L.at, at_key[to])
		if not L.has("ashore"):
			L["ashore"] = Berthing.ashore(float(L.hour) + float(L.row), berth_wait(hid, str(L.park)))   # Y2: anchovies come by boat too; what has no boat waits for nothing
		plan.landings.append(L)
	# each family's choices: its fish stall (already there) and the nearest stall of every other food in reach
	var reach := float(Households.cfg.needs.food.reach)
	var by_fam := {}
	for S in plan.shoppers:
		by_fam[str(S.fam)] = S
		S["options"] = [{"stall": str(S.stall), "eff": float(S.eff), "good": "fish"}]
	for h in plots.houses:
		if str(h.get("kind", "")) == "annex" or int(h.get("town", 0)) != tid:
			continue
		if await breathe.call():
			return
		var hid := house_id(h)
		var opts := []
		for g in by_good:
			var best := ""
			var be := INF
			var near: Array = (by_good[g] as Array).filter(func(k): return (at_key[k] as Vector2).distance_to(h.m) <= reach * 3.0)
			near.sort_custom(func(a, b): return [float(far_of[a].get(hid, INF)), (at_key[a] as Vector2).distance_squared_to(h.m)] < [float(far_of[b].get(hid, INF)), (at_key[b] as Vector2).distance_squared_to(h.m)])
			for k in near.slice(0, int(NewTime.cfg.get("ways_tried", 2))):   # T5: the ways to the nearest two stalls only
				var e: float = way.call(h.m, at_key[k])
				if e < be:
					be = e
					best = k
			var summed := false                                  # T5: as for fish, a family the daily sum fed this food may walk further
			for f0 in int(h.get("families", 1)):
				summed = summed or (w.get("sum_had", {}).get(g, {}) as Dictionary).has("%s/%d" % [hid, f0])
			if best != "" and (be <= reach or summed):
				opts.append({"stall": best, "eff": minf(be, reach), "good": g})
		if opts.is_empty():
			continue
		for f in int(h.get("families", 1)):
			var fk := "%s/%d" % [hid, f]
			if by_fam.has(fk):
				(by_fam[fk].options as Array).append_array(opts)
			elif str(h.get("use", "home")) != "fishing":
				var o0: Dictionary = opts[0]
				plan.shoppers.append({"fam": fk, "stall": str(o0.stall), "eff": float(o0.eff), "first": true, "options": opts.duplicate()})
	if NewTime.all_live():                                    # K3: only who has a food the sum still gives (one nobody carries here: no stall for it) waits until noon for the others
		var live := {}
		for L in plan.landings:
			live[str(L.get("good", "fish"))] = true
		live.merge(LiveFish.there(LiveFish.towns.get(tid, {"places": {}, "loads": []})))   # O8: what lies there from earlier days
		for S in plan.shoppers:
			S["first"] = not w.get("sum_had", {}).keys().any(func(g): return not live.has(str(g)) and str(Trades.cfg.goods[g].get("need", "")) == "food" and (w.sum_had[g] as Dictionary).has(S.fam))


## K3 (26 Dec 2026): how many people of a town carry from its store houses: everybody without a trade of their own (the same porters the day's sum
## counts), never fewer than live_fish.json porters.
func live_porters(w: Dictionary) -> int:
	return maxi(int(LiveFish.cfg.porters), int((w.get("carry", {}) as Dictionary).get("porters", 0)))


## K3: the foods that no house of the town brings today: what a boat route landed (it waits at the dock and the town's porters take it to the store house or
## stall the route names, else as the maker's own), and salted fish out of the town's stock (which lies in its first store house already).
func _live_plan_town(tid: int, w: Dictionary, plan: Dictionary, idx: Array, key_of: Callable, at_key: Dictionary) -> void:
	if not RealCarry.on:
		return
	var foods: Array = NewTime.goods()                        # (O11: and the goods sold besides)
	var stalls: Array = w.get("stalls", [])
	var store := ""                                            # the town's first store house: where its stock lies
	for so in w.get("stores", []):
		if store == "" and int(so.service) < idx.size():
			store = key_of.call("store", int(so.service))
	var b := Towns.book(tid)
	var came := []                                             # [good, n, to]
	for g in b.get("brought", {}) if not bool(BoatsLive.cfg().get("on", false)) or StockLive.goods().is_empty() else {}:   # (O11 step 7: it lies on the quay already)
		if not foods.has(str(g)) or int(b.brought[g]) <= 0:
			continue
		var to := ""
		for st in stalls:
			if GoodsLive.key_of(str(st.good)) == str(g) and int(st.service) < idx.size() and (to == "" or bool(st.get("staffed", false))):
				to = key_of.call("stall", int(st.service))
		if to != "":
			came.append([str(g), int(b.brought[g]), to])
	for sk in b.get("brought_store", {}):
		for so in w.get("stores", []):
			if str(so.get("key", "")) == str(sk) and int(so.service) < idx.size():
				for g in b.brought_store[sk]:
					if foods.has(str(g)) and int(b.brought_store[sk][g]) > 0:
						came.append([str(g), int(b.brought_store[sk][g]), key_of.call("store", int(so.service))])
	var quay := haul_spot(tid)
	var there := {}                                            # N34: good -> the hour its boat has been there
	for r in Routes.list:
		if int(r.to) == tid and not Routes.is_land(r) and bool(r.get("sails", true)) and r.has("go"):
			there[str(r.good)] = maxf(float(there.get(str(r.good), 0.0)), Coin.hour(minf(float(r.go.ashore) + float(r.go.late), float(Coin.cfg.day.night_from))))
	for c in came:
		if not at_key.has(c[2]):
			continue
		var p := track_way(quay, at_key[c[2]])
		plan.landings.append({"house": "boat:%s>%s#%s" % [str(tid), str(c[2]), str(c[0])], "at": quay, "n": int(c[1]), "own": [], "to": str(c[2]), "good": str(c[0]), "park": "quay",
			"row": 0.0, "eff": Track.effort_of(p, feet().heights(p)), "hour": maxf(float(there.get(c[0], 0.0)), float(Coin.cfg.day.dawn_hour) + 0.5), "crew": "porters"})
	for st in stalls if not StockLive.has("salted_fish") else []:   # (O11 step 4: its crates lie in the store house already)
		var g := str(st.good)
		var n := int(st.get("from_stock", 0)) - mini(int(st.get("from_stock", 0)), int(st.stock) - int(st.get("sold", 0)))   # O9: only what goes beyond the crates that lie there already (as Trades counts it off the stock)
		if g == "salted_fish" and foods.has(g) and n > 0 and int(st.service) < idx.size() and store != "":
			plan.landings.append({"house": "stock:%d#%s" % [tid, g], "at": at_key[store], "n": n, "own": [], "to": store, "good": g, "park": "store",
				"row": 0.0, "eff": 0.0, "hour": LiveFish.ready_hour(store, g), "there": true})


## K3: A1's caps for the live goods: what each market may sell of a good in a day: {"stall key|good": {"market", "good", "most"}} (only the stalls that have one).
func _live_caps(tid: int, w: Dictionary, idx: Array, key_of: Callable) -> Dictionary:
	var out := {}
	if not Towns.on:
		return out
	var b := Towns.book(tid)
	var main: Dictionary = Market.of(b)
	var at_all: Dictionary = Market.at_all(b)
	for st in w.get("stalls", []):
		var m := str(st.get("market", ""))
		var c: Dictionary = main if m == "" else (at_all.get(m, {}) as Dictionary)
		var g := GoodsLive.key_of(str(st.good))
		if c.has(st.good) and NewTime.goods().has(g) and int(st.service) < idx.size():
			out["%s|%s" % [key_of.call("stall", int(st.service)), g]] = {"market": m, "good": g, "most": int(c[st.good])}
	return out


func _calm_walls() -> Array:
	var sig := ""
	for s in services:
		if str(s.kind) == "breakwall" and s.has("pts") and not s.has("site"):   # (W1: one still being built calms nothing)
			sig += str(s.pts)
	if sig != _walls_for:
		_walls_for = sig
		_walls = []
		for s in services:
			if str(s.kind) == "breakwall" and s.has("pts") and not s.has("site"):
				_walls.append_array(Breakwall.shapes(s.pts, 0.5).map(func(poly): return Mooring.boxed(PackedVector2Array(poly))))
	return _walls


## BW1: how much of the swell gets to a spot (Calm.share: exactly what the sea is painted by), with the walls that stand. Looked at again only when a breakwall or a
## quay changes. more = pieces of a wall that is only being drawn (Calm.pieces).
func calm_share(q: Vector2, more := PackedVector2Array()) -> float:
	_calm_now()
	var at := Island.to_map(q, 1)
	if more.is_empty():
		return Calm.share(at, _calm_segs, _calm_spots)
	var all := _calm_segs.duplicate()
	all.append_array(more)
	return 1.0 if is_inf(at.x) else Calm.bare(at) * (1.0 - Calm.kept_out(at, all, Calm.isles(), Calm.cfg.walls))


func _calm_now() -> void:
	var sig := ""
	for s in services:
		if str(s.kind) in ["breakwall", "quay"] and not s.has("site"):
			sig += "%s%d;" % [str(s.at), hash(s.get("pts", s.get("n", 0)))]
	if sig != _calm_sig:
		_calm_sig = sig
		_calm_cache = {}
		_calm_spots = {}
		_calm_segs = Calm.segments(services, func(p: Vector2) -> Vector2: return Island.to_map(p, 1))


func calm_at(q: Vector2) -> String:
	_calm_now()
	var k := str(q.snapped(Vector2(2, 2)))
	if not _calm_cache.has(k):
		_calm_cache[k] = Calm.band(Calm.share(Island.to_map(q, 1), _calm_segs, _calm_spots))
	return str(_calm_cache[k])


## The calmest water right beside a breakwall that lies in more than a hand of water, on either side.
func wall_calm(s: Dictionary) -> String:
	var rank := {"open": 0, "half": 1, "calm": 2}
	var best := "open"
	var line := Breakwall.plain(s.pts)
	for i in line.size() - 1:
		var out := (line[i + 1] - line[i]).normalized().orthogonal() * 9.0
		for u: float in [0.25, 0.75]:
			for q: Vector2 in [line[i].lerp(line[i + 1], u) + out, line[i].lerp(line[i + 1], u) - out]:
				if height(q.x, q.y) < -1.0 and int(rank[calm_at(q)]) > int(rank[best]):
					best = calm_at(q)
	return best


## W1: a town's harbour water: how calm it is at the head of its first dock (open with no dock).
func town_calm(tid: int) -> String:
	var d = _dock_of(tid)
	if d == null:
		return "open"
	var L := Piers.line_of(d, dock_length() - Piers.head())
	return calm_at((L.at as Vector2) + (L.dir as Vector2) * (float(L.len) + float(harbour_cfg().berths.off)))


## L5 (v1.226): with live fish, the fish marks are the fish there at this moment: where each boat landed, each store
## house and each stall; the day's sum's words stay on the cards.
## K3 (26 Dec 2026): the same for every live food, and its arrows come from the carriers' own rules (LiveFish.flows), not from the day's sum: before, a
## changed "Deliver to" sent the fish to the new place and left the arrows where they were.
func _live_marks(F: Dictionary, tid: int, key := "fish") -> void:
	var T: Dictionary = LiveFish.towns[tid]
	var land_of := {}
	for L in T.plan.get("landings", []):
		if str(L.get("good", "fish")) == key:
			land_of["land:" + str(L.house)] = L
	F.stalls = []
	F.stores = []
	var stalls := {}                                          # spot -> crates: O11 step 8: one number a spot, whatever the piles there are for (a store house's own and what is put by in it; on the quay)
	var heaps := {}
	for i in services.size():                                 # (the town's store houses and the stalls that sell it have their mark when they are empty too)
		for kind in ["store", "stall"]:
			if (T.plan.get("places", []) as Array).has("%s:%d" % [kind, i]) and (kind == "store" or _stall_takes(str(services[i].kind), key)):
				(heaps if kind == "store" else stalls)[services[i].at] = 0
	for k in T.places:
		var n := LiveFish.held_food(T, str(k), key)
		if n <= 0:
			continue
		var at = land_of[k].at if land_of.has(k) else live_spot(str(k), T)
		if at == null and str(k).begins_with("land:"):          # (a maker who brings nothing today: what is left lies at his house all the same)
			at = live_spot("home:%s/0" % str(k).substr(5).get_slice("#", 0), T)
		if at != null:
			var of: Dictionary = stalls if str(k).begins_with("stall:") else heaps
			of[at] = int(of.get(at, 0)) + n
	for at in stalls:
		F.stalls.append({"at": at, "stock": stalls[at], "sold": 0})
	for at in heaps:
		F.stores.append({"at": at, "n": heaps[at]})
	for w in CarryNow.waits_of(tid):                         # what has lain there for long because nobody is free to fetch it: red
		if str(w.good) != key or not str(w.why) in ["none", "busy", "no_way", "barred"] or (not str(w.why) in ["no_way", "barred"] and float(w.since) < float(RealCarry.cfg.waits.red_after_h)):
			continue
		var at = land_of[w.at].at if land_of.has(w.at) else live_spot(str(w.at), T)
		if at != null:
			F.idle.append({"at": at, "reason": "no_way" if str(w.why) == "no_way" else "no_carrier", "n": 0, "soft": false, "say": str(RealCarry.cfg.waits.words[w.why]) % int(w.n)})
	var keep: Array = F.hauls.filter(func(h): return str(h.get("kind", "")) == "gather")   # (from the trees and rocks to the house: who picks is acted out)
	for f in LiveFish.flows(tid):
		if str(f.good) != key:
			continue
		var a = live_spot(str(f.from), T)
		var b = live_spot(str(f.to), T)
		if a == null or b == null:
			continue
		var h := {"path": track_way(a, b), "n": int(f.n), "now": int(f.now), "kind": str(f.to).get_slice(":", 0), "key": "%s>%s" % [CarryNow.by_spot(str(f.from), a), CarryNow.by_spot(str(f.to), b)]}
		var by_cart := int(f.get("cart", 0)) + int(f.get("cart_now", 0)) > 0   # O11 step 8: what goes by cart goes the cart's own way (N5b), without steps
		var way: PackedVector2Array = cart_way(a, b) if by_cart else h.path
		var L = land_of.get(str(f.from), null)
		if L != null:                                          # X4: what a boat brings sets out from the boat, not from the fisherman's house
			var hid := str(L.house).get_slice("#", 0)
			var hm = live_spot("home:" + hid + "/0", T)
			h["id"] = hid
			if hm == null:                                       # (a boat route's load: from the quay)
				h["home"] = a
			elif Track.from_boat(track_way(hm, b), a):
				h["home"] = hm
		if by_cart and way != h.path:                          # a line of its own, unless nobody else goes there
			var c := h.duplicate()
			c.merge({"path": way, "n": int(f.get("cart", 0)), "now": int(f.get("cart_now", 0)), "key": str(h.key) + "#cart"}, true)
			c.n = maxi(int(c.n), int(c.now))
			keep.append(c)
			h.n = int(h.n) - int(f.get("cart", 0))
			h.now = int(h.now) - int(f.get("cart_now", 0))
			h.n = maxi(int(h.n), int(h.now))
			if int(h.n) <= 0:
				continue
		elif by_cart:
			h["cart"] = true                                      # (one way for all of them)
		keep.append(h)
	for h in lands_soon(tid, key):                            # O11 step 8: and from the quay, what the boats on their way will land
		if not keep.any(func(o): return str(o.get("key", "")).trim_suffix("#cart") == h.key):
			keep.append(h)
	var set_: Dictionary = Choices.of(Towns.book(tid)).get("who", {}).get(key, {})
	if not set_.is_empty():                                   # O12: a way where he has forbidden somebody keeps its arrow, also when nothing goes there today: or he could not put it back
		var ways: Dictionary = CarryChoices.ways(self, tid).get(key, {})
		for k in set_:
			if ways.has(k) and (set_[k] as Dictionary).values().has(-1) and not keep.any(func(o): return Choices.way_key(str(o.get("key", ""))) == k):
				keep.append({"path": track_way(ways[k].a, ways[k].b), "n": 1, "now": 0, "still": true, "kind": str(k).get_slice(">", 1).get_slice(":", 0), "key": k})
	var one: String = deliver_view.only_now() if deliver_view != null else ""
	if one != "":                                             # O12: the way he has just chosen shows at once, also when nothing has gone it yet
		var me := "land:" + one + ("" if key == "fish" else "#" + key)
		if not keep.any(func(o): return str(o.get("key", "")).get_slice(">", 0) == me):
			for L in LiveFish.towns.get(tid, {}).get("plan", {}).get("landings", []):
				var to = live_spot(str(L.get("to", "")), T) if str(L.house) == me.trim_prefix("land:") else null
				if to != null:
					keep.append({"path": track_way(L.at, to), "n": 1, "now": 0, "still": true, "kind": str(L.to).get_slice(":", 0), "key": "%s>%s" % [me, CarryNow.by_spot(str(L.to), to)]})
	F.hauls = keep
	F.idle = F.idle.filter(func(q): return str(q.reason) != "nothing_to_sell" or not q.has("at") or not F.hauls.any(func(h): return (h.path[-1] as Vector2).distance_to(q.at) < 1.0))   # (the day's sum gave this stall nothing, but the carriers do bring it some: no red mark)


## O11 step 8: what boats will land here by tomorrow's end and nobody carries yet: a line from the quay to each place the plan has for it, n = what the boat has aboard, else what it
## brought the last time (a ship: what is ordered of it).
func lands_soon(tid: int, key: String) -> Array:
	var T: Dictionary = LiveFish.towns.get(tid, {})
	var P: Dictionary = T.get("plan", {})
	var n := 0
	for r in Routes.list:
		if int(r.to) != tid or Routes.is_land(r) or (str(r.good) if Routes.stored(str(r.good)) else GoodsLive.key_of(str(r.good))) != key:
			continue
		var gone := int(r.get("days", 0))
		if int(r.get("aboard", 0)) > 0:
			n += int(r.aboard)
		elif bool(r.get("sails", true)) and Routes.every(r) - gone <= 1:
			n += int(r.get("last", 0))
	if P.has("ship") and int(P.ship.day) <= int(T.day) + 1:
		n += int((Towns.book(tid).get("post", {}) as Dictionary).get("import", {}).get(key, 0))
	if n <= 0:
		return []
	var ways: Array = P.get("links", []).filter(func(li): return BoatsLive.is_landed(str(li.from)) and (li.get("goods", []) as Array).has(key) and not is_inf(float(li.eff)))
	var out := []
	for li in ways:
		var a = live_spot(str(li.from), T)
		var b = live_spot(str(li.to), T)
		if a != null and b != null:
			out.append({"path": track_way(a, b), "n": maxi(1, roundi(float(n) / ways.size())), "now": 0, "soon": true, "kind": str(li.to).get_slice(":", 0), "home": a,
				"key": "%s>%s" % [CarryNow.by_spot(str(li.from), a), CarryNow.by_spot(str(li.to), b)]})
	return out


## K3: where a place of the live rules stands ("store:12", "stall:7", "land:<house>", "home:<family>"), or null.
func live_spot(key: String, T: Dictionary):
	if key == StockLive.HEAP:
		return T.get("plan", {}).get("heap_at")
	if key.get_slice(":", 0) in StockLive.OWN:
		return StockLive.own_spot(key, T)
	var kind := key.get_slice(":", 0)
	var rest := key.substr(kind.length() + 1)
	match kind:
		"store", "stall", "salt":
			var i := int(rest)
			return services[i].at if i >= 0 and i < services.size() else null
		"land":
			for L in T.get("plan", {}).get("landings", []):
				if str(L.house) == rest:
					return L.at
		"home":
			var hid := rest.get_slice("/", 0)
			for h in plots.houses:
				if str(h.get("kind", "")) != "annex" and house_id(h) == hid:
					return h.m
	return null


## K3: the player has just changed where a town's goods go (Deliver to, a store house's stalls, a mule's lock): the carriers' plan is made again now, not at
## the rules' next step (in a pause there is none), so that the arrows on the map tell the truth at once.
func live_replan(tid: int) -> void:
	_live_sig = ""                                             # (and once more when the day's sum has been made again, if the change was one for the sum too)
	if not LiveFish.on() or not LiveFish.towns.has(tid):
		return
	LiveFish.set_plan(LiveFish.towns[tid], live_plan(tid))
	if track_view != null:
		track_view.look_now()


## v1.281: the families of a town that pick their good where it grows today: [{"home", "spot", "good", "n", "id"}],
## from what the day's sum made (Gather has the rules).
func gatherers(tid: int) -> Array:
	var out := []
	if land != "island":
		return out
	var work: Dictionary = trade_by.get(tid, {})
	var res := Terraces.grounds()
	for m in work.get("makers", []):
		var g := str(m.get("good", ""))
		if not Gather.has(g) or not m.has("at"):
			continue
		var sp = Gather.spot(m.at, g, res)
		if sp == null:
			continue
		var total := int(m.get("made", 0))
		for tr in work.get("trips", []):
			if str(tr.id) == str(m.id) and str(tr.good) == g:
				total = maxi(total, int(tr.n))
		if total > 0:
			out.append({"home": m.at, "spot": sp, "good": g, "n": total, "id": str(m.id)})
			if Terraces.some:                                      # K7: round the walls of the player's terraces
				out[-1]["way"] = track_way(m.at, sp)
	return out


## K3: while the game is paused and the map shows foods: something was built, taken away or switched, and the day's sum has been made again since: the
## carriers' plan follows at once (with the game going on, live_tick sees to it).
func live_look() -> void:
	if LiveFish.on() and GameClock.paused() and not _rules_wait() and _live_sig != _live_key():
		_live_tick(false)


## K3: number `i` of the placed things is about to be taken away: what the carriers know of it goes to the nearest other of its kind.
func _place_gone(i: int) -> void:
	if not LiveFish.on() or LiveFish.towns.is_empty():
		return
	var kind := str(services[i].kind)
	var store: bool = Trades.cfg.get("stores", {}).has(kind)
	var best := -1
	var bd := INF
	if store or Trades.sells(kind) or kind == "salting_house":
		for k in services.size():
			var o: Dictionary = services[k]
			if k == i or int(o.get("town", 0)) != int(services[i].get("town", 0)) or o.has("site"):
				continue
			if (Trades.cfg.get("stores", {}).has(str(o.kind)) if store else str(o.kind) == kind) and (o.at as Vector2).distance_to(services[i].at) < bd:
				bd = (o.at as Vector2).distance_to(services[i].at)
				best = k
	var other := {}                                           # O11: it was the last of its kind: what lies there goes to the nearest store house or the dockhouse, where there is room for any amount; with none to the nearest stall that sells it
	var near := {}
	for k in services.size() if best < 0 and (store or Trades.sells(kind) or kind == "salting_house") else 0:
		var o: Dictionary = services[k]
		if k == i or int(o.get("town", 0)) != int(services[i].get("town", 0)) or o.has("site"):
			continue
		var d := (o.at as Vector2).distance_to(services[i].at)
		if Trades.cfg.get("stores", {}).has(str(o.kind)):
			if d < float(near.get("*", INF)):
				near["*"] = d
				other["*"] = "store:%d" % k
		elif Trades.sells(str(o.kind)):
			for g in [str(Trades.cfg.stalls[str(o.kind)].good)] + Trades.cfg.stalls[str(o.kind)].get("also", []):
				g = GoodsLive.key_of(str(g))
				if d < float(near.get(g, INF)):
					near[g] = d
					other[g] = "stall:%d" % k
	if other.has("*"):
		other = {"*": other["*"]}
	var went := LiveFish.place_gone(i, best, other)
	for kk in ["store", "stall", "salt"]:                       # O12: and nothing he has decided names it any more
		Choices.gone(Towns.book(int(services[i].get("town", 0))), Choices.name_at(kk, services[i].at))
	StoreRules.gone(Towns.book(int(services[i].get("town", 0))), Choices.name_at("store", services[i].at))   # SH1
	_say_gone(str(Households.cfg.services[kind].name) if Households.cfg.services.has(kind) else kind, went[0], went[1], str(other.get("*", "")) != "")


## What became of the goods that lay in the last store house or stall of its kind: a short message.
func _say_gone(nm: String, moved: Dictionary, lost: Dictionary, stored: bool) -> void:
	var W: Dictionary = RealCarry.cfg.gone
	var said := []
	for e in [[moved, W.moved if stored else W.to_stalls], [lost, W.lost]]:
		var goods: Array = (e[0] as Dictionary).keys()
		if goods.is_empty():
			continue
		goods.sort_custom(func(a, b): return int(e[0][a]) > int(e[0][b]) if e[0][a] != e[0][b] else str(a) < str(b))
		said.append(str(e[1]) % ", ".join(goods.map(func(g): return "%d %s" % [int(e[0][g]), Records.name_of(str(g)).to_lower()])))
	if said.is_empty():
		return
	note = str(W.words) % [nm.left(1).to_upper() + nm.substr(1), " ".join(said)]
	if game_ui != null:
		game_ui.toast(note)


## K3 (26 Dec 2026): is something on this way at this moment? For the arrows (`ln`: a line of Track.marks). A load of the live rules; a picker on the way home (he is acted out); a
## route's boat at sea. `on_the_way` = moving_ends(), asked for once.
func moving_on(ln: Dictionary, on_the_way: Dictionary) -> bool:
	if ln.has("route"):
		return bool(on_the_way.sailing)
	if str(ln.get("kind", "")) == "gather":
		var a: Vector2 = ln.path[0]
		var b: Vector2 = ln.path[-1]
		return (on_the_way.ends as Array).any(func(e): return str(e[2]) == str(ln.get("good", "")) and (e[0] as Vector2).distance_squared_to(a) < 16.0 and (e[1] as Vector2).distance_squared_to(b) < 16.0)
	var live: Dictionary = on_the_way.live
	return live.has("%d|%s|%s" % [int(ln.get("town", 0)), str(ln.get("key", "")), str(ln.get("good", ""))]) or bool(ln.get("cart", false)) and live.has("%d|%s#cart|%s" % [int(ln.get("town", 0)), str(ln.get("key", "")), str(ln.get("good", ""))])


func moving_ends() -> Dictionary:
	var live := {}
	for tid in (LiveFish.towns if LiveFish.on() else {}):
		var T: Dictionary = LiveFish.towns[tid]
		var named := {}
		var nm := func(k: String) -> String:
			if not named.has(k):
				named[k] = CarryNow.by_spot(k, live_spot(k, T)) if k.get_slice(":", 0) in ["store", "stall", "salt"] else k
			return named[k]
		for ld in T.get("loads", []):
			if str(ld.who) != "shopper":
				for b in ld.items:
					live["%d|%s>%s%s|%s" % [int(tid), nm.call(str(ld.from)), nm.call(str(ld.to)), "#cart" if WhoCarries.rolls(str(ld.who)) else "", LiveFish.food_of(b)]] = true
	var ends := []
	var now := Coin.clock
	if movers != null and MoversView.on:
		for t in movers.trips:
			if str(t.get("why", "")) == "gather" and now >= float(t.start) and now <= float(t.end) and int(t.get("n", 0)) > 0 and t.has("good") and bool(Movers.where(t, now).back):
				var p: PackedVector2Array = t.path
				ends.append([p[-1], p[0], str(t.good)])
	return {"live": live, "ends": ends, "sailing": BoatRoutes.state(day_phase(), Trades.cfg.boats.sail) != "moored"}


## v1.281: the goods each picker has now, where the picker is: [{"id", "at", "n"}] (drawn by live_view like the boats' catch).
func gather_now(good: String) -> Array:
	var out := []
	if movers == null or not MoversView.on or not Gather.has(good):
		return out
	var now := Coin.clock
	for t in movers.trips:
		if str(t.get("why", "")) != "gather" or str(t.good) != good or now < float(t.start) or now > float(t.end):
			continue
		var n := Gather.count(t, now, int(t.n), float(t.get("beat", 0.0)))
		if n <= 0:
			continue
		var w := Movers.where(t, now)
		if bool(w.seen):
			out.append({"id": "pick:%s:%s" % [str(t.id), good], "at": w.at, "n": n, "land": true})
	return out


## L2: the live fish's hour of the day: from dawn (the rent day starts at dawn) on, past midnight as 24 and over.
func live_hour() -> float:
	var h := day_hour()
	return h + 24.0 if h < float(Coin.cfg.day.dawn_hour) - 0.001 else h


## L2: every rent day each town starts its live fish day; between, the hours move on; when the lanes or buildings
## change, the plan's ways are found again (loads on the road keep theirs).
func live_tick(new_day: bool, only := -1) -> void:          # (`only`: V3, this town alone)
	if not LiveFish.on():
		return
	var _lf := Time.get_ticks_usec()                          # L6: a named part of the freeze log
	var _fn := FreezeLog.now()
	_live_tick(new_day, only)
	FreezeLog.fine("live fish", _fn)
	FreezeLog.part("live fish", _lf)


## Are plans made before the rules' next step, a little in each picture? (Not in a test, at a button, in the old pace, or while a day ends.)
func plans_ahead() -> bool:
	return spread and _frames_up > 5 and not _tick_whole and not Pace.old and _day_parts.is_empty()


## V3 (25 Dec 2026): a lane or a building has changed, so every town's live fish needs a new plan: one town in each picture, before the rules' next step
## (which would make them all at once). True: one was made just now, so the step waits for the next picture.
var _plans_for := ""
var _plans_left := []
var _plan_waits := 0                     # pictures it has waited in
var live_planned := -1                   # the picture in which the last one was made (MoversView then waits for the next with who walks where)

var _plan_ways := []                     # the ways the next one will ask for that are not found yet
var _plan_looks := 0                     # how often it has been looked which (with the real ways another stall can be the nearest one, and it asks for others)
func _live_plans_ahead() -> bool:
	if not plans_ahead() or not LiveFish.on():
		return false
	var _fk := FreezeLog.now()
	var sig := _live_key()
	FreezeLog.fine("rules: has anything changed", _fk)
	if sig == _live_sig and _plans_for != sig + "/boats":      # O11: nothing built: is there a town whose boats ask for another plan (a new route, goods nobody expected, a founding boat)?
		var due := Towns.ids().filter(func(tid): return LiveFish.towns.has(tid) and BoatsLive.stale(int(tid), LiveFish.towns[tid]))
		if due.is_empty():
			return false
		_plans_for = sig + "/boats"
		_plan_ways = []
		_plan_looks = 0
		_plans_left = due
	elif sig != _live_sig and _plans_for != sig:
		_plans_for = sig
		_plan_ways = []
		_plan_looks = 0
		_plans_left = Towns.ids().filter(func(tid): return LiveFish.towns.has(tid))
	var at := GameClock.due()
	if _plans_left.is_empty() or at < 0.0:
		return false
	if crowded(_plan_waits):
		_plan_waits += 1
		return true
	_plan_waits = 0
	_fk = FreezeLog.now()
	var wait := _harbour_first()
	FreezeLog.fine("rules: is the harbour ready", _fk)
	if wait:
		return true
	Coin.clock = at                                            # (every rule sees the hour of its own step; done() puts the clock back)
	var _fn := FreezeLog.now()
	if LiveFish.towns.has(_plans_left[0]) and _ways_go(_plan_ways):      # the ways the plan will ask for, a few in each picture
		FreezeLog.fine("live fish: ways ahead", _fn)
		return true
	var tid = _plans_left[0]
	if LiveFish.towns.has(tid):                                # DAYEND1: the look at the whole plan a little in each picture too (0.4 s in one picture when a stair opened a way in a town of 270 families)
		if not _plan_in_parts(int(tid), Time.get_ticks_usec() + int(float(Play.cfg.get("spread", {}).get("dawn_ms", 25.0)) * 1000.0), _plan_looks < 4):
			FreezeLog.fine("live fish: which ways", _fn)
			return true
		var made := _dawn_out
		_dawn_out = {}
		_plan_ways = (made.get("look", {}) as Dictionary).get("wanted", [])
		_plan_looks += 1
		if not _plan_ways.is_empty():                             # (once more when they are found)
			FreezeLog.fine("live fish: which ways", _fn)
			return true
		LiveFish.set_plan(LiveFish.towns[tid], made.plan)
		FreezeLog.fine("live fish", _fn)
	_plans_left.pop_front()
	_plan_looks = 0
	if _plans_left.is_empty():
		_live_sig = sig
		_plans_for = ""
	live_planned = Engine.get_process_frames()
	return true


## V3: the live fish's plan asks the harbour master where each boat lies. If a boat, a deck or the ground has changed since he last looked, he does that
## first, a little in each picture (the boats' step of a redraw), and the plan waits for him. (A boat route set up just before a plan was due: 2 s in one go.)
func _harbour_first() -> bool:
	if land != "island" or Pace.old:
		return false
	if not _only_ground():                                    # (nothing left to draw counts as only the ground)
		return true
	if not moorings().changed():
		return false
	_steps.insert(0 if _step_on.is_empty() else 1, [_boats_step, "buildings", "boats"])   # (before the plants; a step in the middle ends first)
	return true


func _live_key() -> String:
	return "%d/%d/%d/%d/%d" % [plots.paths.size(), services.size(), str(plots.paths.map(func(p): return p.pts.size())).hash(), _fish_berths(), Ramps.version]   # (N5b: with the stairs and ramps he placed: carriers and shoppers went on by the old ways until a lane was drawn or the next day's sum came)


## Y2 (26 Dec 2026): where the fishing boats lie, as one number: a boat that gets another berth in the middle of a day lands its fish by that one. Worked out again only when a
## place has changed.
var _fish_berths_for := -1
var _fish_berths_are := 0
func _fish_berths() -> int:
	if land != "island":
		return 0
	var M: Mooring = moorings()
	if _fish_berths_for != M.version:
		_fish_berths_for = M.version
		var all := []
		for k: String in M.spots:
			if k.begins_with("fish:"):
				all.append([k, Berthing.kind(M.spots[k])])
		all.sort()
		_fish_berths_are = hash(all)
	return _fish_berths_are


var _dawn_plans := {}                    # town -> the plan of the day that begins, until it does (in the next picture)
var _dawn_out := {}                      # DAYEND1: the plan that is being made: {"tid", "on": what it was begun on, "plan": once it is ready}; {} = none
var _dawn_pace := Pace.new()

## The end of the old day in a town: what is left of its hours, and what its boats took.
func _dawn_evening(tid: int) -> void:
	if not LiveFish.on():
		return
	var _lr := Time.get_ticks_usec()
	var _fr := FreezeLog.now()
	if not LiveFish.towns.has(tid):
		LiveFish.towns[tid] = LiveFish.blank(Records.today)
	var T: Dictionary = LiveFish.towns[tid]
	_live_hours(tid, T, float(Coin.cfg.day.dawn_hour) + 24.0)
	if NewTime.on:                                            # T5: food taken by boat routes and the trade post leaves the live stores
		var shp := shipped_today(tid)
		for g in shp:
			if NewTime.goods().has(str(g)) and int(shp[g]) > 0 and not StockLive.has(str(g)):   # (O11 step 4: those boats took it from the stock)
				LiveFish.ship_food(T, str(g), int(shp[g]))
	BoatsLive.dawn(T)
	FreezeLog.fine("dawn: the rest of the day", _fr)
	FreezeLog.part("live fish: the rest of the day", _lr)


## DAYEND1 (28 Dec 2026): the plan of the day that begins, for as long as spread.dawn_ms says in this picture; what is left comes first in the next one. All of it in one go was the longest stop of the day (0.3 to
## 0.4 s in a town of 270 families: most of it ways to places where goods had not gone before). The clock stands meanwhile, and whatever the player does ends it at once (finish_day), so nothing it asks about changes;
## should something have changed all the same it is begun again.
func _dawn_plan(tid: int) -> void:
	if not LiveFish.on() or _dawn_plans.has(tid):
		return
	var _lp := Time.get_ticks_usec()
	var _fn := FreezeLog.now()
	var until := 0
	if spread and _frames_up > 5 and _by_parts():
		until = _lp + int(float(Play.cfg.get("spread", {}).get("dawn_ms", 25.0)) * 1000.0)
	if _plan_in_parts(tid, until):
		_dawn_plans[tid] = _dawn_out.plan
		_dawn_out = {}
	else:
		_day_parts.push_front(_dawn_plan.bind(tid))
	FreezeLog.fine("  live plan", _fn)
	FreezeLog.part("live fish: the day's plan", _lp)


## A town's plan is worked on until `until` (0: to its end). True: it is ready, _dawn_out.plan.
## `look`: it is only looked at which ways it asks for that nobody has found yet (_dawn_out.look.wanted); if there are none, it is the plan itself.
func _plan_in_parts(tid: int, until: int, look := false) -> bool:
	if not _dawn_out.is_empty() and int(_dawn_out.tid) == tid and _dawn_out.has("look") == look and _dawn_out.on == _dawn_on():
		_dawn_pace.share(until)
	else:
		var again := int(_dawn_out.get("again", 0)) + 1 if int(_dawn_out.get("tid", -1)) == tid else 0
		if again > 3:                                             # (something goes on changing: all of it now)
			until = 0
		_dawn_pace.drop()
		_dawn_out = {"tid": tid, "again": again}
		if look:
			_dawn_out["look"] = {"wanted": [], "efforts": _way_cache.duplicate(), "berths": live_parking.duplicate()}
		_dawn_pace.share(until, _dawn_begin.bind(tid, _dawn_out))
	return _dawn_out.has("plan")


## DAYEND1: the new day of a town begins. Its first moment, when everybody sets out at once, goes on in the next picture when it takes long, as such a moment does at any other hour (live_fish.slice_until). No
## other part of the day's end comes in between.
var _dawn_day_on := false
func _dawn_day(tid: int) -> void:
	_dawn_day_on = true
	live_tick(not _dawn_half.has(tid), tid)
	_dawn_day_on = false
	_dawn_half = {}
	if LiveFish.on() and (LiveFish.towns.get(tid, {}) as Dictionary).has("half"):
		_dawn_half[tid] = true
		_day_parts.push_front(_dawn_day.bind(tid))


var _dawn_half := {}                     # the town whose first moment is not over yet


## What a half made plan was begun on: the lanes and the ground (a drawing step may still be at them), the boats' berths, the day's sum, and that nobody has put another plan in its place meanwhile. (What
## the player does in the middle of it: _input.)
func _dawn_on() -> Array:
	return [_live_key(), _walk_marks(), _f2_no, LiveFish.plans]


func _dawn_begin(tid: int, out: Dictionary) -> void:
	var look: Dictionary = out.get("look", {})
	_look_on(look)
	_plan_ready(tid)
	out["on"] = _dawn_on()
	var me := _dawn_pace.begin("plan")
	var gone := [false]
	_walk_held += 1
	await _live_plan_of(tid, out, func() -> bool:
		if not gone[0] and _dawn_pace.over():
			_walk_held -= 1                                      # (others may ask for ways while it waits, and see only what is really known)
			_look_off(look)
			gone[0] = await _dawn_pace.gone("plan", me)
			_look_on(look)
			_walk_held += 1
		return gone[0])
	_walk_held -= 1
	_look_off(look)
	if not gone[0] and not look.is_empty() and look.wanted.is_empty():   # (nothing was missing: what it found out is true)
		_way_cache.merge(look.efforts, true)
		live_parking.merge(look.berths, true)


## DAYEND1: while such a look works, track_way only writes down which ways it is asked for (as in ways_missing), and what is worked out with the missing ones is kept on the side.
func _look_on(look: Dictionary) -> void:
	if look.is_empty():
		return
	look["true"] = [_way_cache, live_parking]
	_way_cache = look.efforts
	live_parking = look.berths
	_ways_wanted = look.wanted
	_ways_open = true


func _look_off(look: Dictionary) -> void:
	if look.is_empty():
		return
	look.efforts = _way_cache
	look.berths = live_parking
	_way_cache = look["true"][0]
	live_parking = look["true"][1]
	_ways_wanted = []
	_ways_open = false


func _live_tick(new_day: bool, only := -1) -> void:
	var sig := _live_key()
	var wait_sig := false
	for tid in Towns.ids():
		if only >= 0 and int(tid) != only:
			continue
		if not LiveFish.towns.has(tid):
			LiveFish.towns[tid] = LiveFish.blank(Records.today)
			new_day = true
		var T: Dictionary = LiveFish.towns[tid]
		if new_day:
			if not _dawn_plans.has(tid):
				_dawn_evening(int(tid))
				_dawn_plans[tid] = live_plan(tid)
			var lp: Dictionary = _dawn_plans[tid]
			_dawn_plans.erase(tid)
			var _ln := Time.get_ticks_usec()
			LiveFish.new_day(T, Records.today, lp)
			FreezeLog.part("live fish: the new day", _ln)
		elif sig != _live_sig:
			if _rules_wait() or (_in_turn and plans_ahead()):  # DAYEND1: (it changed in this very step, such as with the last stone of a stair: _live_plans_ahead makes the plan before the next one) v1.278: after the town has been drawn. (U1: and their hours wait with it, so that all after the change goes by the new plan)
				wait_sig = true
				continue
			LiveFish.set_plan(T, live_plan(tid))
		var _la := Time.get_ticks_usec()
		_live_hours(int(tid), T, live_hour())
		FreezeLog.part("live fish: the hours", _la)
	if not wait_sig:
		_live_sig = sig


var _carts_for := {}                       # town id -> _walk_seen when it was last looked whether the hand carts that are out can go on (BoatsLive.hand_carts)
## O7: the live hours of a town move on. Its salting houses take salt from the stock and what they made comes into it: told before, taken after.
func _live_hours(tid: int, T: Dictionary, hour: float) -> void:
	var b := Towns.book(tid)
	if _carts_for.get(tid, 0) != _walk_seen:                   # HC1: the lanes, steps and ramps are not what they were
		_carts_for[tid] = _walk_seen
		BoatsLive.hand_carts(self, T)
	BuildLive.before(self, tid, T, b)
	BoatsLive.before(self, tid, T, b)
	StockLive.settle(T, b)                                     # O11 step 4: whoever took from the stock or put into it since the last time did so by its number: the crates follow
	if LiveFish.due(T, hour):                                  # (only what a moment asks for; in more than half of all steps there is none)
		WorksLive.before(self, tid, T, b)
		Salting.tell(T, b)
		GoodsLive.take_over(T, b, T.get("plan", {}))
	if spread and _frames_up > 5 and not _tick_whole and not Pace.old and (_day_parts.is_empty() or _dawn_day_on) and hour < float(Coin.cfg.day.dawn_hour) + 24.0:
		LiveFish.slice_until = Time.get_ticks_usec() + int(float(GoodsLive.cfg().slice_ms if not _dawn_day_on else Play.cfg.get("spread", {}).get("dawn_ms", 25.0)) * 1000.0)   # O11: a long moment goes on in the next picture
	LiveFish.advance(T, hour)
	LiveFish.slice_until = 0
	CarryNow.evening(T)                                        # step 8: once a day, what still waited at dusk
	var said := StockLive.follow(T, b, func(house: String, n: int) -> Dictionary:   # ... and now the number follows the crates
		if house.begins_with("site:"):
			return BuildLive.parts_of(T, house, n, b)
		for h in plots.houses:
			if str(h.get("kind", "")) != "annex" and house_id(h) == house:
				return _quarried(b, h.m, n)
		return {})
	for g in said:
		for r in said[g]:
			if int(said[g][r]) > 0:
				Records.note(int(b.id), str(g), str(r), int(said[g][r]))
	Salting.take(T, tid, b)
	WorksLive.after(self, tid, T, b)
	BuildLive.after(self, tid, T, b)
	BoatsLive.after(self, tid, T, b)


## U1 (v1.222): the town has paid: the builders start, and the family stays at its old level until they finish.
## Returns whether the family moves up now (only when the works are switched off).
func _works_start(hid: String, level: int, tid: int, cost := {}, coin := 0) -> bool:
	if not BuildingWorks.on():
		return true
	var at: Vector2 = Towns.book(tid).at
	for h in plots.houses:
		if str(h.get("kind", "")) != "annex" and house_id(h) == hid:
			at = h.m
	BuildingWorks.start(hid, level, tid, cost, coin, at)      # U2: the goods paid for are set aside, to be carried there
	Upgrades.ready.erase(hid)
	return false


## U1: time passes for the builders; a house whose work is done moves up at once (one refresh).
func works_tick(days: float) -> void:
	if not BuildingWorks.on() or BuildingWorks.list.is_empty():
		return
	walk_facts()                                               # (forgets the ways found on another map. Asked once for all sites: to see that no lane has changed takes longer than all the rest)
	_walk_held += 1
	var from := {}                                             # town -> where its building goods lie
	for id in BuildingWorks.list:                              # U2: the materials are carried there first (BuildLive)
		var o: Dictionary = BuildLive.orders.get(str(BuildingWorks.list[id].get("key", "")), {})
		var there := true
		if not o.is_empty():
			var tid := int(o.town)
			if not from.has(tid):
				from[tid] = works_spot(tid)
			var known: Array = _way_cache.get("up " + str(o.key), [])
			if known.is_empty() or known[0] != from[tid] or known[1] != o.at:
				known = [from[tid], o.at, is_finite(build_way(from[tid], o.at, "up"))]
				_way_cache["up " + str(o.key)] = known
			there = known[2]
		BuildingWorks.list[id]["why"] = "" if there else str(BuildingWorks.cfg.words.no_way)
	_walk_held -= 1
	if not BuildingWorks.tick(days).is_empty():
		FreezeLog.cause("a house made bigger")
		refresh(false, _by_parts())                            # (V3: in parts)


## O11 step 6: how hard the way is from where building goods lie to a site, along the lanes. A house made bigger waits where no lane leads there (its card says so); everything else is reached over open ground too.
func build_way(a: Vector2, b: Vector2, kind := "") -> float:
	if kind == "up":
		var k := "lane %s>%s" % [str(a.round()), str(b.round())]
		walk_facts()                                            # (forgets the ways found on another map)
		if not _way_cache.has(k):
			_way_cache[k] = lane_reaches(a, b)
		if not _way_cache[k]:
			return INF
	return _way_eff(a, b, func(p: Vector2, q: Vector2) -> float:
		var w := track_way(p, q)
		return Track.effort_of(w, feet().heights(w)))


## U2: where a town's building goods lie: its first store house, else the heap at its well.
func works_spot(tid: int) -> Vector2:
	for s in services:
		if int(s.get("town", 0)) == tid and Trades.cfg.get("stores", {}).has(str(s.kind)) and not s.has("site"):
			return s.at
	return Towns.book(tid).at


## U2: does a lane join these two spots (the carriers keep to the lanes)?
func lane_reaches(a: Vector2, b: Vector2) -> bool:
	return Movers.route(walk_map(), a, b).size() >= 2


## U2: the upgrade is called off (the card's button, or the house is gone): the coin and what still lies in the store go back at once, the rest by carrier (BuildLive.call_off).
func works_call_off(id: String) -> bool:
	if not BuildingWorks.has(id):
		return false
	var w: Dictionary = BuildingWorks.list[id]
	var b := Towns.book(int(w.get("town", 0)))
	var coin := int(w.get("coin", 0))
	if BuildLive.orders.has(str(w.get("key", ""))):
		BuildLive.call_off(self, str(w.key))
	else:                                                      # (nothing is carried: the switch is off)
		for g in w.get("need", {}):
			var n := int(w.need[g])
			Stock.put(b, str(g), n, "upgrade", str(b.get("stone_origin", "plain")) if str(g) == "stone" else null)
			Records.note(int(b.id), str(g), "back", n)
	BuildingWorks.finish(id)
	b.purse = int(b.purse) + coin
	return true


## U1: after the families were looked at: the finished works go, so their scaffolding comes down.
func _works_after() -> void:
	for id in _works_done:
		BuildingWorks.finish(str(id))
	_works_done = {}


## A family is ready to move up a level (G7): its town pays the level's materials from its
## stock, or the family waits. `upgrade_short` keeps what each town is waiting for, for the panels.
func _pay_upgrade(fam: Dictionary, level: int) -> bool:
	var tid := int(house_town.get(fam.house, 0))
	var hid := str(fam.house)
	if not SaveGame.pending.is_empty():                        # v1.275: a save being loaded: the houses' levels are not back yet
		return false
	if BuildingWorks.on() and BuildingWorks.has(hid):   # U1: being made bigger
		if BuildingWorks.done(hid):
			_works_done[hid] = true                              # the work is finished and paid for: the family moves up now
			return true
		Upgrades.ready.erase(hid)                                # not ready again while the builders are at work
		return false
	if not Upgrades.may(str(fam.house), level):              # M6: nothing moves up until the player approves the house
		if fam.has("house_families"):                          # overnight 1: the whole house is ready
			Upgrades.ready[str(fam.house)].n = int(fam.house_families)
		return false
	Upgrades.waiting.erase(hid)                               # W1: asked now; it goes back on the list below if it cannot be paid
	var P := upgrade_price(hid, level)
	var cost: Dictionary = P.cost
	var coin := int(P.coin)
	if str(P.short) != "":
		upgrade_short[tid] = str(P.short)
		if bool(P.payable_later):
			_upgrade_waits(hid, level, cost, coin, tid)
		if not Upgrades.by_itself(level - 1) and not Upgrades.waiting.has(hid):   # N6: approved, not paid, and nothing is kept back for it: still ready, with its mark
			Upgrades.ready[hid] = {"level": level, "n": int(fam.get("house_families", 1))}
		return false
	var fn := str(house_fn.get(hid, "home"))
	if bool(P.free):
		fleet_upgraded(tid, fn, level)
		return _works_start(hid, level, tid, {}, 0)
	var b := Towns.book(tid)
	Origins.spend(b, int(cost.get("stone", 0)))              # M1
	Play.pay_goods(cost, b.stock, "upgrade", true)
	if coin > 0:
		b.purse = int(b.purse) - coin
		Records.note(tid, "coin", "homes", coin)
	for g in cost:
		Records.note(tid, g, "homes", int(cost[g]))
	upgrades_today[tid] = int(upgrades_today.get(tid, 0)) + 1
	upgrade_short.erase(tid)
	fleet_upgraded(tid, fn, level)
	return _works_start(hid, level, tid, cost, coin)


## What this house's move up to `level` costs its town, and whether the town can pay it now: {"cost": {good: n}, "coin", "free": nothing to
## pay, "short": "" or why not in words, "payable_later": only goods or coin are missing (not a boat or a berth)}. Changes nothing.
func upgrade_price(hid: String, level: int) -> Dictionary:
	var tid := int(house_town.get(hid, 0))
	var cost := Towns.trim(upgrade_cost_in(tid, level), tid)   # G8: the town's perks; M4: lime for the plaster; S5: tiles or slate
	var fn := str(house_fn.get(hid, "home"))
	var unmet := PackedStringArray()                           # F3: a fishing house's boats
	for n in fleet_needs(tid, fn, level):
		if not bool(n.met):
			unmet.append(str(n.words).left(1).to_lower() + str(n.words).substr(1))
	if not unmet.is_empty():
		return {"cost": cost, "coin": 0, "free": false, "short": str(Trades.cfg.trades[fn].fleet.words.short) % [level, "; ".join(unmet)], "payable_later": false}
	var fc := fleet_cost(fn, level)
	if int(fc.get("wood", 0)) > 0:
		cost = cost.duplicate()
		cost["wood"] = int(cost.get("wood", 0)) + int(fc.wood)
	if (cost.is_empty() and fc.is_empty()) or not Towns.on:
		return {"cost": {}, "coin": 0, "free": true, "short": "", "payable_later": false}
	var b := Towns.book(tid)
	var coin := int((Households.cfg.get("ladder", {}).get("coin", {}) as Dictionary).get(str(level), 0))   # overnight 1: the builders' wages, once per house
	coin += int(fc.get("coin", 0))
	var short := ""
	if coin > int(b.purse):
		short = "A house is ready for level %d, but its builders want %d coin and %s has %d." % [level, coin, str(b.name), int(b.purse)]
	elif not Play.can_pay_goods(cost, b.stock):
		short = "A house is ready for level %d, but %s." % [level, Play.home_short(cost, b.stock).replace("a home needs", "the bigger home needs")]
	return {"cost": cost, "coin": coin, "free": false, "short": short, "payable_later": short != ""}


## W1: the town could not pay for this house now. Where a harbour site is being built what it needs is kept back for it (Upgrades.holds), and
## a house the player clicked moves up by itself when all of it is there: he is told so.
func _upgrade_waits(hid: String, level: int, cost: Dictionary, coin: int, tid: int) -> void:
	var kept := has_site(tid)
	if not kept and not Upgrades.by_itself(level - 1):       # N6: a click that nothing is kept back for is used up: no promise in the top bar
		return
	Upgrades.wait_for(hid, level, cost, coin, kept)
	if kept and not Upgrades.by_itself(level - 1):
		HarbourSite.ready()
		upgrade_short[tid] = str(upgrade_short.get(tid, "")) + " " + str(HarbourSite.cfg.words.by_itself)


## A family leaves a town whose approval has stayed very low (G6): one with no job first, the
## furthest from the well. Returns true if one went.
func family_leaves(tid: int) -> bool:
	var from := jobless_homes(tid)
	if from.is_empty():
		for h in plots.houses:
			if h.kind != "annex" and int(h.get("town", 0)) == tid and int(Play.homes.get(Play.plot_id(h), 0)) > 0:
				from.append(Play.plot_id(h))
	if from.is_empty():
		return false
	var id: String = from[0]
	Play.homes[id] = int(Play.homes[id]) - 1
	if int(Play.homes[id]) <= 0:
		Play.homes.erase(id)
		Play.home_town.erase(id)
	return true
