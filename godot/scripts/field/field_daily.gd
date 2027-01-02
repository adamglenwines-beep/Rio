@abstract
extends "res://scripts/field/field_live.gd"
## The field: the daily rules (F3). Families, needs, trade, building works, building sites and the end of the day.
## Part of PlotField: see field_base.gd.

var _works_done := {}                        # U1: houses whose work finished in this look at the families
var level_log: Array = []                    # G8: each town level reached, in words (for the scripted game)
var upgrades_today := {}                     # G7: town id -> families moved up since the last rent day
var left_note := ""
var _cam_t := 0.0
var _count_t := 0.0                        # U1: real seconds since the countdown to the next family was last written
var _tick_frame := -1                       # U1: the frame in which the clock last went on, and whether a test runs it on by itself
var _stock_fed := {}                          # town id -> families fed today from the settlers' own food (T2)
static var _pointed := 0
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


## W2: is this house on rainwater alone, and at the level where that holds it? (COT2: or a cottage, which never goes past it)
func house_capped(id: String, level: int) -> bool:
	return households.water_capped(id, level)


## The words for it, as a sentence.
func capped_words(id: String) -> String:
	var t := Cottages.say("capped", {"n": Cisterns.level_most()}) if Cottages.is_id(id) else Cisterns.say("capped", {"n": Cisterns.level_most()})
	return t.left(1).to_upper() + t.substr(1) + "."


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
		LiveFish.both_legs = walk_legs                         # DEMO-EFFORT3
		LiveFish.back_way = way_back                           # DEMO-EFFORT2: the way back has its own effort (going down costs nothing)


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
	RoughSea.turning = 0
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
				var reason := "store_full" if why.contains("at its limit") else "no_workers" if why.begins_with("No ") else ("no_coin" if why.contains("cannot pay") else ("no_boat" if why.contains("dock") else "rough_sea" if why == str(RoughSea.cfg.get("words", {}).get("outpost", "")) else "out_of_reach"))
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
			if not str(w.why) in CarryNow.NOBODY:                    # (IDLE1: what waits for a full load, for its own family or for the morning can go on)
				continue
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


## One day at every construction site (T2): carriers bring stone, wood (START1) and coin from the town that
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
				said = "The new town's site waits for a boat: it still wants %s. Send boats from a dock of %s." % [Founding.list_words(bw), str(fb.name)]
			continue
		var conn := site_connected(s)
		var can := {"stone": int(fb.stock.get("stone", 0)), "wood": int(fb.stock.get("wood", 0))} if not BuildLive.on() else {"stone": 0, "wood": 0}
		var none := Founding.lacking(s.site, fb.stock, int(fb.purse)) if conn else []   # START1: what the old town has none of
		var got := Founding.deliver(s.site, int(can.stone), int(can.wood), int(fb.purse), conn)
		var asked := found_ask(s) if BuildLive.on() and conn else {}
		Origins.pour(Stock.take(fb, "stone", int(got.stone), "founding_out", true), Origins.heap(s.site))   # M1: the site's stone keeps its origin
		Stock.take(fb, "wood", int(got.wood), "founding_out")
		fb.purse = int(fb.purse) - int(got.coin)
		Records.note(int(fb.id), "stone", "founding_out", int(got.stone))
		Records.note(int(fb.id), "wood", "founding_out", int(got.wood))
		Records.note(int(fb.id), "coin", "founding_out", int(got.coin))
		if not conn:
			said = "The new town's site is waiting: no lane joins it to %s. Draw one with Roads." % (str(fb.name) if str(fb.name) != "" else "the town")
		elif Founding.done(s.site):
			var free := jobless_homes(from).size()
			BuildLive.used(str(s.site.get("key", "")))
			var done_site: Dictionary = s.site
			s.erase("site")
			var nb := Towns.book(int(s.town))
			Founding.found(nb, free, done_site)
			Boatyard.found(boat_book(int(s.town)), "")
			said = "%s is founded! %d famil%s with no job will move there: %s round its well." % [str(nb.name) if str(nb.name) != "" else "A new town", int(nb.due), "y" if int(nb.due) == 1 else "ies", PlotDraw.how()]
			_save_services()
			services_changed()
			refresh(false)
		else:
			var w := Founding.wants(s.site)
			var went := {"coin": int(got.coin)}
			for g in ["stone", "wood"]:
				went[g] = int(got[g]) + int(asked.get(g, 0))
			var sent := Founding.list_words(went)
			said = "" if sent == "" else (("Carriers took %s to the new town's site; it still wants %s." if not BuildLive.on() else "%s leave for the new town's site; it still wants %s.") % [sent, Founding.list_words(w)])
			if not none.is_empty():                                # START1: the old town has none of it: the site waits, and says for what
				said += ("" if said == "" else " ") + str(Founding.cfg().words.waits) % [str(fb.name) if str(fb.name) != "" else "The town", " and no ".join(PackedStringArray(none))]
			elif said == "":                                       # (all it still wants is on its way there)
				said = "The last goods are on their way to the new town's site."
	return said


## O11 step 6: the day's stone and wood (START1) for a new town is set aside in the store of the one that founds it, and carried there by its people. Returns how much: {good: n}.
func found_ask(s: Dictionary) -> Dictionary:
	var fb := Towns.book(int(s.site.get("from", 0)))
	var out := {}
	for g in ["stone", "wood"]:
		var on_way := int(s.site.get("coming", {}).get(g, 0))
		var n := mini(int(Founding.cfg()[g + "_per_day"]) - on_way, mini(int(fb.stock.get(g, 0)), int(Founding.wants(s.site)[g]) - on_way))
		if n <= 0:
			continue
		if not BuildLive.orders.has(str(s.site.get("key", ""))):
			s.site["key"] = BuildLive.order(int(fb.id), "found", "", s.at, {})
		BuildLive.ask(str(s.site.key), {g: n}, Stock.take(fb, g, n, "founding_out", true))
		Records.note(int(fb.id), g, "founding_out", n)
		(s.site.get_or_add("coming", {}) as Dictionary)[g] = on_way + n
		out[g] = n
	return out


## O11 step 6: stone or wood has come to a new town's site: it is laid down at its well.
func found_got(key: String) -> void:
	for s in services:
		if Founding.is_site(s) and str(s.site.get("key", "")) == key:
			var came := BuildLive.pour(key)
			for g in ["stone", "wood"]:
				var n := int(came.get(g, 0))
				if n > 0:
					s.site[g] = int(s.site.get(g, 0)) + n
					s.site.coming[g] = maxi(0, int(s.site.coming.get(g, 0)) - n)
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
		s.site["key"] = BuildLive.order(int(b.id), "site", "", site_foot(s), {}, {"yard": s.site.get("yard", [])})
	BuildLive.ask(str(s.site.key), {good: n}, Stock.take(b, good, n, "site", true))
	Records.note(int(b.id), good, "building", n)
	var way: Dictionary = s.site.get_or_add("coming", {})
	way[good] = int(way.get(good, 0)) + n


## HARB1: a boat has put stone or wood down in the yard of this work: it never was in the stock (BoatsLive._yard). why = the records' word for how it came.
func yard_got(s: Dictionary, good: String, n: int, why: String, parts := {}) -> void:
	var tid := int(s.get("town", 0))
	var T: Dictionary = LiveFish.towns[tid]
	if not BuildLive.orders.has(str(s.site.get("key", ""))):
		s.site["key"] = BuildLive.order(tid, "site", "", site_foot(s), {}, {"yard": s.site.get("yard", [])})
	var key := str(s.site.key)
	BuildLive.brought(self, tid, T, key, good, n, parts)
	Records.note(tid, good, why, n)
	Records.note(tid, good, "building", n)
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
	if HarbourSite.paced(placed.site) and hill:                # HARB1: the roped yard beside it
		placed.site["yard"] = WorksYard.find(self, placed)
	services.append(placed)
	LastActs.did("began: " + str(placed.kind), placed.at)
	var left := site_spare(int(placed.town))
	for o in site_list(int(placed.town)):                      # one begun before it is served first
		if not is_same(o, placed):
			var w := HarbourSite.asks(o)
			for g in w:
				left[g] = maxi(0, int(left[g]) - int(w[g]))
	var enough := HarbourSite.short(placed.site.price, b.stock).is_empty()
	var want := HarbourSite.asks(placed)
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
	if enough and HarbourSite.paced(placed.site):              # HARB1: all of it lies in store: it only takes its time
		return str(HarbourSite.cfg.words.started) % [name, HarbourSite.sunrise_words(HarbourSite.left(placed))]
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
		for s in mine:
			s.site["lies"] = BuildLive.lies(str(s.site.get("key", ""))) if live else {}
		var loads := HarbourSite.day(mine.map(func(s): return s.site), b.stock, site_spare(tid), mine.map(works_name),
			HarbourSite.kept(houses_want(tid), Limits.of(b).reserves), mine.map(HarbourSite.asks))
		for i in mine.size():
			var s: Dictionary = mine[i]
			if HarbourSiteView.by_stones(s) or HarbourSite.paced(s.site):                      # K-quay: what comes now is laid from now on, on top of what is laid by now
				HarbourSite.lay_from(s.site, float(HarbourSite.laid(s)[0]))
			if live:
				var came := {}
				if BuildLive.orders.has(str(s.site.get("key", ""))) and not HarbourSite.paced(s.site):      # (HARB1: the masons fetch theirs as they lay it: works_go_on)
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
			if HarbourSite.done(s.site) and not HarbourSite.paced(s.site):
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


## HARB1: the masons go on by the game's clock: they fetch what they need from the yard beside the work, and what they have laid to the last stone is finished there and then.
func works_go_on() -> void:
	var over := []
	for s in services:
		if not s.has("site") or not HarbourSite.waits(s) or not HarbourSite.paced(s.site):
			continue
		var key := str(s.site.get("key", ""))
		if BuildLive.orders.has(key):
			var had := HarbourSite.share(s.site) > 0.0
			var n := HarbourSite.fetches(s, BuildLive.lies(key))
			if not n.is_empty():
				HarbourSite.lay_from(s.site, float(HarbourSite.laid(s)[0]))
				_built_in(s, BuildLive.pour(key, n))
				if not had and HarbourSite.share(s.site) > 0.0 and str(s.kind) == "quay":      # (its bed is dug with the first stone)
					_works_begun = true
		if HarbourSite.done(s.site) and float(HarbourSite.laid(s)[0]) >= 0.9999:
			over.append(s)
	if over.is_empty() and not _works_begun:
		return
	for s in over:
		_site_done(s)
	_works_begun = false
	_save_services()
	_moored_sig = ""
	if _tick_whole or not soon():
		sync_pads()
		_lane_heights()
		refresh(false, _by_parts())
	else:                                                      # (as for one that is placed: a little in each picture)
		refresh_soon()
	if _sites_said != "" and not over.is_empty():
		note = _sites_said
		_sites_said = ""
		if game_ui:
			game_ui.toast(note)


var _works_begun := false


## O11 step 6: what has been brought is built in: it belongs to the work from now on.
func _built_in(s: Dictionary, came: Dictionary) -> void:
	Origins.pour(BuildLive.orders[s.site.key].poured, Origins.heap(s.site))
	for g in came:
		s.site[g] = int(s.site.get(g, 0)) + int(came[g])
		s.site.coming[g] = int(s.site.coming.get(g, 0)) - int(came[g])


## Where the carriers bring its materials: dry ground by its beginning.
func site_foot(s: Dictionary) -> Vector2:
	if str(s.kind) == "terrace":
		return s.at
	if not (s.site.get("yard", []) as Array).is_empty():       # HARB1: into its yard
		return WorksYard.middle(s.site.yard)
	var at := harbour_sites().spots(s, 1)
	return at[0] if not at.is_empty() else HarbourSiteView.start(s)[0]


## W1: it has everything: from now on it is what it was to be, as if it had been built today.
func _site_done(s: Dictionary) -> void:
	BuildLive.used(str(s.site.get("key", "")))
	if str(s.kind) == "terrace":                              # N17: the masons have the last of its stone to lay; then it is told (TerraceTool.go_on)
		TerraceTool.all_in(s)
		return
	s["paid"] = (s.site.price as Dictionary).duplicate()
	if str(s.kind) == "quay" and HarbourSiteView.by_stones(s) and not HarbourSite.paced(s.site):                         # K-quay: the stones that came last are still to be laid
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
		"limits": Limits.of(Towns.book(tid)).limits if Towns.on else {}, "reserves": Limits.of(Towns.book(tid)).reserves if Towns.on else {}, "caps": Market.of(Towns.book(tid)) if Towns.on else {}, "caps_at": Market.at_all(Towns.book(tid)) if Towns.on else {}, "direct": sells_direct(tid), "live": _live_goods() if LiveFish.on() else {}}.merged(carry_for(tid, svs)).merged(_trade_picks(tid)).merged({"hulls": hulls_for_fishing(tid)} if Boatyard.on and Towns.on else {}).merged(SaltPans.for_town(tid, maxi(1, Records.today))).merged(Goats.for_town(tid)).merged(Gardens.for_town(tid, maxi(1, Records.today), town.houses, town.services)).merged(TunaRun.for_day(Records.today)).merged({"asked_only": TradePost.asked_only(Towns.book(tid))} if Towns.on and not TradePost.asked_only(Towns.book(tid)).is_empty() else {})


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
		w_in.erase("run")                                      # TUNA1: it is worked out for the week that begins at sunrise
		w_in.erase("run_words")
		w_in.merge(TunaRun.for_day(Records.today + 1))
		if w_in.has("gardens"):                                # VEG1: likewise, what the gardens give at that sunrise (in its place: the order counts for the sum)
			w_in["gardens"] = Gardens.for_town(tid, Records.today + 1, town.houses, town.services).gardens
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
	var veg := Gardens.good()                              # DEMO-VEG: a vegetable plot near stands for one kind of food (vegetables), once
	for fk in kinds:
		if Gardens.helps(str(fk)) and not (trade.get("had", {}).get(veg, {}) as Dictionary).has(fk):
			kinds[fk] = int(kinds[fk]) + 1
	for want in [2, 3]:
		var got := {}
		if NewTime.all_live() and LiveFish.on():             # T6: kinds eaten over the family's last `want` sunrises (one crate a sunrise)
			for ltid in LiveFish.towns:
				var logs: Dictionary = LiveFish.towns[ltid].get("ate_log", {})
				for fk in logs:
					var u := Gardens.kinds_over(str(fk), logs[fk], want)   # (DEMO-VEG: with a vegetable plot near, vegetables are one of them)
					if u.size() >= want:
						got[fk] = "%d kinds of food over its last %d weeks" % [u.size(), want]
		else:
			for fk in kinds:
				if int(kinds[fk]) >= want:
					got[fk] = "%d kinds of food" % int(kinds[fk])
		town["supply"]["food%d" % want] = got
	town["supply"]["delicacy"] = Households.delicacy(trade.get("had", {}))   # H1: shellfish or salted fish
	if NewTime.all_live() and LiveFish.on() and OwnFood.on:   # FOOD1: over its last sunrises, as "3 kinds of food" is: it eats one crate a sunrise, so with three kinds in turn it was unmet two days of three
		for T: Dictionary in LiveFish.towns.values():
			(town.supply.delicacy as Dictionary).merge(Households.delicacy_of(T.get("ate_log", {})))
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
			if int(BuildingWorks.list[wid].level) <= households.house_level_of(str(wid)) or Cottages.capped(str(wid), int(BuildingWorks.list[wid].level) - 1):   # (COT2: begun before the rule)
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
		Towns.note_top(Towns.book(tid), Coin.goals_of(tid).size(), Records.today)   # GOAL2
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
	if not day_ends:
		works_go_on()                                             # HARB1: and the masons at the harbour
	_fn = FreezeLog.fine("rules: builders", _fn)
	var began := (GameClock.day() if day_ends else Coin.clock) - seconds
	Lighthouse.look(self, began)                              # LH1: who keeps the light,
	LieOff.look(self, began)                                  # and which boats wait for daylight
	RoughSea.look(self)                                       # ROUGH1: boats that waited for a calmer sea set out
	sea_step(seconds, day_ends)                               # N34: the boats at sea
	if day_ends:
		LieOff.dawn(self)
		RoughSea.turning = 1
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
	preload("res://scripts/land_ahoy.gd").look()             # AHOY1: is one of them within sight of its island?
	_look_out()                                              # EXPLORE1
	charted = charted or not Chart.found.is_empty()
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
	TownBookFacts.day(self)                                   # BOOK1: and what is worth telling goes into its book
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
	TownBookFacts.arriving(coming)                            # BOOK1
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
		elif str(s.kind) in ["breakwall", "quay"] and HarbourSite.is_one(s) and HarbourSite.ready_stretch(s) > 0.0:   # HARB1: the finished stretch of one being built
			sig += "%s%.3f;" % [str(s.at), HarbourSite.ready_stretch(s)]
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
		TownBook.emptied(tid, id, "left")                      # BOOK2
	return true
