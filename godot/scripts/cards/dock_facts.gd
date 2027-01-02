class_name DockFacts
extends RefCounted
## UI1 (28 Dec 2026): what the dock card says, read from the game (routes, boats, berths); no drawing and nothing kept. f = the PlotField.
## Asked only while the card is open. Short reasons: data/cards.json -> words.why.


static func _say(path: String) -> String:
	return CardKit.say(path)


## The boats along the top: [{"kind", "free", "all"}], and the berths {"used", "total"}. With boats free for all (Test tools) "all" is -1.
static func fleet(f, tid: int) -> Array:
	Routes.ready()
	var own: Dictionary = f.boat_book(tid).get("boats", {})
	var used: Dictionary = f.boats_used(tid)
	var out := []
	for k in Routes.cfg.boats:
		var n := int(own.get(k, 0))
		out.append({"kind": str(k), "all": n if Boatyard.on else -1, "free": maxi(0, n - int(used.get(k, 0)))})
	return out


## The routes a town sends, as the player sees them: boats that do the same are one route. [{"key", "routes": [..], "to", "good", "boat", "land", "every",
## "paused", "stuck": short reason or "", "load", "hold" (-1 = by land: what they can carry), "aboard", "there": "11:20" or ""}]
static func routes(f, tid: int) -> Array:
	var by := {}
	var out := []
	var docks: Dictionary = f.docks_by_town()
	var names: Dictionary = f.town_names()
	for r in Routes.from_town(tid):
		var k := Routes.key_of(r)
		if not by.has(k):
			by[k] = {"key": k, "routes": [], "to": int(r.to), "good": str(r.good), "boat": str(r.boat), "land": Routes.is_land(r), "every": Routes.every(r), "paused": bool(r.get("paused", false)), "once": Routes.once(r), "lent": false, "stuck": "", "load": 0, "hold": 0, "name": str(names.get(int(r.to), "?")),
				"last": 0, "aboard": 0, "waiting": 0, "short": 0, "costs": 0, "there": "", "trips": 0, "brought": 0, "from_store": str(r.get("from_store", "")), "to_store": str(r.get("to_store", ""))}
			out.append(by[k])
		var g: Dictionary = by[k]
		g.routes.append(r)
		g.lent = g.lent or Routes.lent(r)                        # TRADE2: one of its boats is away, sent once
		g.last += int(r.get("last", 0))
		g.waiting += int(r.get("waiting", 0))
		g.short += int(r.get("short", 0))
		g.costs += Routes.route_upkeep(r)
		var L := Routes.lately(r)                                # IDLE1
		g.trips += int(L[0])
		g.brought += int(L[1])
		if g.land:
			g.hold = -1
			g.load += int(r.get("last", 0))
			continue
		var on := int(r.get("aboard", 0))
		g.aboard += on
		g.load += on if on > 0 else int(r.get("last", 0))
		g.hold += RealCarry.hold_for(int(Routes.cfg.boats[r.boat].hold), str(r.good))
		if on > 0 and r.has("go") and g.there == "":
			g.there = clock(f.route_now(r).get("there", 0.0))
		if g.stuck == "":
			g.stuck = stuck(r, docks, names)
			if g.stuck == "" and bool(r.get("empty", false)) and not g.paused and str(r.get("from_store", "")) != "" and day_good(str(r.good)):   # (it loads at a store house he has chosen, and what the town has over lies elsewhere)
				g.stuck = _say("why.store_none")
	return out


## The hour something is there or home ("11:20").
static func clock(secs: float) -> String:
	return str(SeaSpeed.clock_at(Coin.clock, secs)[1])


## Why a route's boat does not sail, in two or three words, or "".
static func stuck(r: Dictionary, docks: Dictionary, names: Dictionary) -> String:
	if Routes.is_land(r) or Routes.paused(r):
		return ""
	var end := Routes.no_dock_end(int(r.from), int(r.to), str(r.boat), docks)
	if end >= 0 or bool(r.get("no_dock", false)):
		return _say("why.no_dock") % str(names.get(end if end >= 0 else int(r.get("no_dock_town", r.to)), "?"))
	if bool(r.get("no_depth", false)):
		return _say("why.depth") % str(names.get(int(r.get("berth_town", r.from)), "?"))
	if bool(r.get("no_berth", false)):
		return _say("why.berth") % str(names.get(int(r.get("berth_town", r.from)), "?"))
	if bool(r.get("rough", false)):                            # ROUGH1
		return _say("boat.rough")
	return ""


## Why one more boat of this kind cannot be had, short, or "".
static func no_boat(f, tid: int, kind: String) -> String:
	if f.boat_free_why(tid, kind) == "":
		return ""
	return _say("why.none" if Boatyard.owned(f.boat_book(tid), kind) == 0 else "why.busy") % str(Routes.cfg.boats[kind].name)


## The towns a route can go to from here: those there are, and those still being built (N37).
static func others(f, tid: int) -> Array:
	var building: Dictionary = f.town_sites()
	var docks: Dictionary = f.docks_by_town()
	return Towns.ids(false).filter(func(t): return t != tid and (Towns.ids().has(t) or building.has(t)) and (docks.has(t) or Haul.on))   # C3: a town with no dock can be reached too (the boat is beached there)


## Why no new route can be begun at all, short, or "".
static func no_new(f, tid: int, once := false) -> String:
	if not bool(Routes.cfg.on):
		return _say("off")
	if others(f, tid).is_empty():
		return _say("no_other")
	if Routes.sent(tid) >= int(Routes.cfg.most_routes) and not once:   # (TRADE2: a trip sent once is not one of the routes)
		return _say("full") % int(Routes.cfg.most_routes)
	return ""


static func day_good(g: String) -> bool:
	return not Routes.stored(g) and not Routes.is_coin(g)


## How much of a good a route could take from here at this moment, or -1 where the game does not count it so.
static func here_now(f, tid: int, g: String) -> int:
	var b := Towns.book(tid)
	if Routes.is_coin(g):
		return int(b.purse)
	if Routes.stored(g):
		return int(b.stock.get(g, 0))
	var n: int = f.live_held(tid, g)
	return n if n < 1 << 29 else -1


## IDLE1: what this town went short of on its last day, of the goods a route can bring, the worst first: [[good, families without it, makers idle for want of it]]; [0, 0] = no new home can be built for want of it.
static func lacks(f, tid: int) -> Array:
	var days: Array = Records.days.get(tid, [])
	var idle := {}
	for w in Records.latest_idle([tid]):
		if str(w.get("input", "")) != "" and not bool(w.get("soft", false)):
			idle[str(w.input)] = int(idle.get(str(w.input), 0)) + maxi(1, int(w.get("n", 1)))
	var homes: Array = f.home_lack(tid).get("goods", [])
	var out := []
	for g in Routes.cfg.goods:
		if Routes.is_coin(str(g)):
			continue
		var key := Records.day_key(str(g)) if ProdFacts.other(str(g)) and str(g) != "wood" else str(g)   # (wood here is timber: what families want of it is firewood)
		var n := ceili(ProdFacts.without(days[-1], key)) if not days.is_empty() else 0
		var i := int(idle.get(str(g), 0))
		if n > 0 or i > 0 or homes.has(g):
			out.append([str(g), n, i])
	out.sort_custom(func(a, b): return [-a[1] - a[2], a[0]] < [-b[1] - b[2], b[0]])
	return out


## What the box for a new route offers, and what stands in the way. P = field.route_pick, put right here where it no longer fits.
## {"others", "names", "building", "goods": [[good, why]], "boats": [[kind, why]], "land": {"can", "effort", "why"}, "from": [[key, name]], "into": [[key, name]],
##  "days": the fewest between two sailings, "opts": for Routes.add, "why": why not as it stands (short), "whole": the same in the rules' own words, "wants": {good: n} of a town being built}
static func offer(f, tid: int, P: Dictionary) -> Dictionary:
	Routes.ready()
	var O := {"others": others(f, tid), "names": f.town_names()}
	if (O.others as Array).is_empty():
		return O
	if not O.others.has(int(P.to)):
		P.to = O.others[0]
		P.to_store = ""
		P.from_store = ""
	var to := int(P.to)
	var docks: Dictionary = f.docks_by_town()
	var site: bool = f.town_sites().has(to)
	O["building"] = site
	O["wants"] = f.site_wants_left(to) if site else {}
	O["lacks"] = lacks(f, to) if not site else []
	if site and day_good(str(P.good)):
		P.good = "stone"                                       # N37: what it wants first; nobody lives there yet to eat fish
	# the way by land
	var eff: float = f.land_effort_between(tid, to)
	if Haul.roads_on and not is_inf(eff):                      # carts plan D3: along the roads
		eff = float(f.land_way_between(tid, to, str(P.from_store), str(P.to_store)).effort)
	var coin := Routes.is_coin(str(P.good))
	var once := bool(P.get("once", false))                     # TRADE2: a boat sent once (never by land)
	O["land"] = {"can": Haul.on and not is_inf(eff) and not once, "effort": eff, "why": _say("why.coin") if coin else ""}
	if not bool(O.land.can) or coin:
		P.land = false
	# the store houses at both ends: only for what is sold day by day
	var dg := day_good(str(P.good))
	O["from"] = [["", _say("make.quay")]] + (f.town_stores(tid).map(func(x): return [str(x.key), str(x.name)]) if dg else [])
	O["into"] = [["", _say("make.stalls")]] + (f.town_stores(to).map(func(x): return [str(x.key), str(x.name)]) if dg else [])
	for e in [["from_store", "from"], ["to_store", "into"]]:
		if not (O[e[1]] as Array).any(func(x): return str(x[0]) == str(P[e[0]])):
			P[e[0]] = ""
	# the boats
	var beached: bool = not docks.has(to) and site and not f.can_beach(to)
	O["boats"] = []
	for k in Routes.cfg.boats:
		var why := ""
		var end := Routes.no_dock_end(tid, to, str(k), docks)
		var shallow := Routes.no_depth_end(tid, to, str(k), docks)
		if beached:
			why = _say("why.beach") % str(O.names.get(to, "?"))
		elif end >= 0:
			why = _say("why.no_dock") % str(O.names.get(end, "?"))
		elif shallow >= 0:
			why = _say("why.depth") % str(O.names.get(shallow, "?"))
		else:
			why = no_boat(f, tid, str(k))
			if why != "" and once and not Routes.lendable(tid, str(k)).is_empty():   # TRADE2: the boat of a regular route can go once
				why = ""
		O.boats.append([str(k), why])
	if not bool(P.land):                                      # one that can go is taken for him, the smallest first
		var now: Array = O.boats.filter(func(b): return b[0] == str(P.boat))
		if now.is_empty() or now[0][1] != "":
			for b in O.boats:
				if b[1] == "":
					P.boat = b[0]
					break
	O["days"] = int(Routes.cfg.boats[P.boat].days)
	P.every = clampi(int(P.every), int(O.days), int(Routes.cfg.every_most))
	var opts := {"every": int(P.every), "names": O.names}
	if once:
		opts["once"] = true
	if site:
		opts["site"] = true
		if not bool(P.land) and beached:
			opts["no_beach"] = f.site_name(to)
	if bool(P.land):
		opts["land"] = true
		opts["land_effort"] = eff
	for k in ["from_store", "to_store"]:
		if str(P[k]) != "":
			opts[k] = str(P[k])
	O["opts"] = opts
	# the goods
	O["goods"] = []
	for g in Routes.cfg.goods:
		var why := ""
		if site and day_good(str(g)):
			why = _say("why.nobody")
		elif not once and Routes.list.any(func(r): return not Routes.once(r) and int(r.from) == tid and int(r.to) == to and str(r.good) == str(g) and Routes.is_land(r) == bool(P.land) and str(r.get("from_store", "")) == (str(P.from_store) if day_good(str(g)) else "") and str(r.get("to_store", "")) == (str(P.to_store) if day_good(str(g)) else "")):
			why = _say("why.twice")
		elif bool(P.land) and Routes.is_coin(str(g)):
			why = _say("why.coin")
		O.goods.append([str(g), why])
	O["whole"] = Routes.cannot(tid, to, str(P.good), str(P.boat), docks, opts)
	if O.whole == "" and not bool(P.land):                    # S3: the route needs a boat of the town's
		O.whole = f.boat_free_why(tid, str(P.boat))
		if once and O.whole != "" and not Routes.lendable(tid, str(P.boat)).is_empty():
			O.whole = ""                                         # TRADE2: the boat of a regular route goes
	O["why"] = ""
	if O.whole != "":
		O.why = no_new(f, tid, once)
		for e in [[O.goods, str(P.good)], [O.boats if not bool(P.land) else [], str(P.boat)]]:
			for x in e[0]:
				if O.why == "" and x[0] == e[1]:
					O.why = x[1]
		if O.why == "":
			O.why = str(O.whole)
	return O


## The same load by boat and by land: {"units", "boat": {"there" or "hours", "trips", "costs"}, "land": {"hours", "trips", "who"}}. kind = the boat, or "land".
static func compare(f, tid: int, P: Dictionary, kind: String) -> Dictionary:
	var to := int(P.to)
	var g := str(P.good)
	var B: Dictionary = Routes.cfg.boats[str(P.boat) if kind == "land" else kind]
	var units := RealCarry.hold_for(int(B.hold), g)            # RC2: stone takes 2 spaces
	if kind == "land":
		var w: Dictionary = f.land_way_between(tid, to, str(P.from_store), str(P.to_store)) if Haul.roads_on else {}
		var L := Haul.by_land(units, g, float(w.effort) if Haul.roads_on else f.land_effort_between(tid, to), f.town_has_mules(tid), w, f.town_has_carts(tid))
		return {"units": units, "hours": float(L.get("hours", 0.0)), "trips": int(L.get("trips", 0)), "who": str(L.get("who", "")), "parts": L.get("parts", [{"who": str(L.get("who", "")), "trips": int(L.get("trips", 0))}]), "can": bool(L.get("can", false))}
	var metres := SeaLanes.length(f.sea_path(f.haul_spot(tid), f.haul_spot(to)))
	var day_s := float(Coin.cfg.rent.every_seconds)
	var go := SeaSpeed.route_day(kind, metres, day_s)
	var D: Dictionary = f.docks_by_town()
	var most := int(Haul.cfg.beach_most) if Haul.on and (not D.has(tid) or not D.has(to)) else 0   # A3: porters carry it over the beach
	return {"beach": most, "units": units, "there": str(SeaSpeed.clock_at(0.0, float(go.ashore) * day_s)[1]), "costs": Routes.route_upkeep({"boat": kind, "every": maxi(int(P.every), int(B.days))})}


## Where a town is on the sea chart: its dock, or its well.
static func town_at(f, tid: int) -> Vector2:
	var d = f._dock_of(tid)
	return d.at as Vector2 if d != null else Towns.book(tid).at as Vector2


# ---- UI5: the Boats page ----

## "There about 11:20", and when it is another day "Home tomorrow, about 9:10". word: a path under words.
static func about(word: String, secs: float) -> String:
	if int(SeaSpeed.clock_at(Coin.clock, secs)[0]) == 0:
		return "%s %s %s" % [_say(word), _say("boat.about"), clock(secs)]
	return "%s %s" % [_say(word), SeaSpeed.there(Coin.clock, secs)]


## Every boat that works for a town, those that do the same in one row:
## [{"key", "job": free / fish / route / camp / explore / home / found / build, "pic", "title", "sub", "ink", "good": picture or "", "n": text, "dim",
##   "boats": [{"id", "at", "where": sea / home / away / yard / load (at the quay with its load), "town": whose harbour it lies in, "text": for the chart}], and what its job knows: "routes", "camp", "trip", "voyage", "order"}]
static func boats(f, tid: int) -> Array:
	Routes.ready()
	Voyages.ready()
	Outposts.ready()
	return _free(f, tid) + _fishing(f, tid) + _on_routes(f, tid) + _camps(f, tid) + _trips(f, tid) + _founding(f, tid) + _ordered(f, tid)


static func _row(key: String, job: String, kind: String, title: String, more := {}) -> Dictionary:
	return {"key": key, "job": job, "pic": kind, "title": title, "sub": "", "ink": "ink", "good": "", "n": "", "dim": false, "boats": []}.merged(more, true)


static func _free(f, tid: int) -> Array:
	var by := {}
	for e in f.moored_boats():
		if int(e.town) == tid:
			by[str(e.kind)] = int(by.get(str(e.kind), 0)) + 1
	var out := []
	for k in Routes.cfg.boats:
		if not by.has(k):
			continue
		var r := _row("free:" + str(k), "free", str(k), _say("boat.free"), {"ink": "good", "kind": str(k)})
		var how := {}
		for i in int(by[k]):
			var id := "idle:%d:%s:%d" % [tid, k, i]
			var sp: Dictionary = f.moorings().spot(id) if f.land == "island" else {}
			how[str(sp.get("how", ""))] = true
			r.boats.append({"id": id, "at": sp.get("at", town_at(f, tid)), "where": "home", "town": tid, "text": _say("boat.free")})
		r.sub = _say("boat.lies." + (str(how.keys()[0]) if how.size() == 1 and CardKit.cfg.words.boat.lies.has(how.keys()[0]) else "else"))
		out.append(r)
	return out


## The fishing families' boats. Their hours are those they are drawn by (field.boat_hours).
static func _fishing(f, tid: int) -> Array:
	var mine: Dictionary = f.trade_by.get(tid, f.trade if tid == Towns.active else {}).get("boats", {})
	if mine.is_empty():
		return []
	var S0: Dictionary = f.fish_hours()
	var day_s := float(Coin.cfg.rent.every_seconds)
	var phase: float = f.day_phase()
	var by := {}
	for b in f.boats_node.get_children():
		if b.is_queued_for_deletion() or not mine.has(str(b.get_meta("house", ""))):
			continue
		var kind := "tartana" if b.has_meta(&"big_boat") else "gozzo"
		var night: bool = b.has_meta("night")
		var g := "anchovies" if night else ("tuna" if kind == "tartana" else "fish")
		var key := "fish:%s:%s" % [kind, g]
		var r: Dictionary = by.get_or_add(key, _row(key, "fish", kind, _say("boat.fishing"), {"good": g, "back": -INF, "leaves": INF}))
		var S: Dictionary = f.boat_hours(b, S0) if bool(b.get_meta("sails", false)) else {}
		var e := {"id": "f%d" % b.get_instance_id(), "at": Vector2(b.position.x, b.position.z), "where": "home", "town": tid, "text": _say("boat.home")}
		if not S.is_empty():
			var ph := phase + 1.0 if phase + 1.0 < float(S.back_to) + 0.01 else phase   # (a trip that began last evening)
			if ph >= float(S.out_from) and ph < float(S.back_to):
				var home := (float(S.back_to) - ph) * day_s
				e.where = "sea"
				e.text = clock(home)
				r.back = maxf(r.back, home)
			elif ph < float(S.out_from):
				r.leaves = minf(r.leaves, (float(S.out_from) - ph) * day_s)
		r.boats.append(e)
	var more: int = mine.values().reduce(func(n, x): return n + int(x), 0) - by.values().reduce(func(n, r): return n + r.boats.size(), 0)
	if more > 0:                                              # (no place was found for them, so they are not drawn; they are the town's all the same)
		var r: Dictionary = by.get_or_add("fish:gozzo:fish", _row("fish:gozzo:fish", "fish", "gozzo", _say("boat.fishing"), {"good": "fish", "back": -INF, "leaves": INF}))
		for i in more:
			r.boats.append({"id": "n%d" % i, "at": town_at(f, tid), "where": "home", "town": tid, "text": _say("boat.home")})
	for r in by.values():
		r.sub = about("boat.home", r.back) if r.back > -INF else (about("boat.out", r.leaves) if r.leaves < INF else _say("boat.home"))
	return by.values()


static func _on_routes(f, tid: int) -> Array:
	var by := {}
	var docks: Dictionary = f.docks_by_town()
	var names: Dictionary = f.town_names()
	for r in Routes.from_town(tid):
		if Routes.is_land(r) or Routes.lent(r):                 # (TRADE2: that boat is the one on the trip sent once)
			continue
		var N: Dictionary = f.route_now(r)
		var st := str(N.get("st", "moored"))
		var S: Dictionary = r.get("go", {})
		var why := stuck(r, docks, names)
		var leaves := (float(S.get("out_from", 0.0)) + float(S.get("late", 0.0))) * float(Coin.cfg.rent.every_seconds) - Coin.clock
		var e := {"id": "r%d" % int(r.id), "at": N.get("at", town_at(f, tid)), "where": "sea", "town": tid, "text": _say("boat.home"), "route": r}
		var sub := ""
		match st:
			"out":
				sub = about("boat.there", N.there)
				e.text = clock(N.there)
			"back", "fishing":
				sub = about("boat.home", N.home)
				e.text = clock(N.home)
				if st == "fishing":
					e.where = "away"
					e.town = int(r.to)
			"lies":                                             # LH1: off the harbour until first light
				sub = off_words()
				e.text = clock(N.home)
			_:
				e.where = "home"
				sub = why if why != "" else _say("paused") if Routes.paused(r) else about("boat.sails", leaves) if bool(r.get("sails", false)) and leaves > 0.0 else _say("boat.home")
		var key := "%s|%s" % [Routes.key_of(r), st]
		var wait := st == "lies"
		var g: Dictionary = by.get_or_add(key, _row(key, "route", str(r.boat), str(names.get(int(r.to), "?")), {"good": str(r.good), "routes": [], "load": 0}))
		g.sub = sub
		g["mark"] = "moon" if wait else ""
		g.load += int(r.get("aboard", 0))
		if st == "moored" and (why != "" or Routes.paused(r)):
			g.ink = "bad" if why != "" else "off"
			g.dim = Routes.paused(r)
		g.routes.append(r)
		g.boats.append(e)
	for g in by.values():
		g.n = str(int(g.load))
	return by.values()


static func _camps(f, tid: int) -> Array:
	var out := []
	for s in f.services:
		if not s.has("outpost") or int(s.outpost.home) != tid:
			continue
		var o: Dictionary = s.outpost
		var K: Dictionary = Outposts.cfg.kinds[o.kind]
		var N: Dictionary = f.outpost_now(s)
		var r := _row("camp:" + str(s.at), "camp", str(o.boat), DockRoutes._first_big(str(K.name)), {"good": str(K.good), "camp": s, "n": "0", "way": N.get("way", PackedVector2Array())})
		var e := {"id": "o" + str(s.at), "at": N.get("at", town_at(f, tid)), "where": "home", "town": tid, "text": _say("boat.home")}
		var made := int(o.get("last", {}).get("made", 0))
		if N.is_empty():
			r.sub = _say("why.no_dock") % str(f.town_names().get(tid, "?"))
			r.ink = "bad"
		elif bool(N.get("idle", false)):
			r.sub = _say("boat.no_workers")
			r.ink = "off"
		else:
			match str(N.st):
				"out":
					r.sub = about("boat.there", N.there)
					e.where = "sea"
					e.text = clock(N.there)
				"camp", "back":
					r.sub = about("boat.home", N.home)
					e.where = "sea" if str(N.st) == "back" else "away"
					e.town = -1
					e.text = clock(N.home)
				_:
					r.sub = about("boat.sails", N.leaves) if float(N.leaves) > 0.0 else _say("boat.home")
		if made > 0 and str(o.get("last", {}).get("why", "")) == "" and str(N.get("st", "")) == "home" and float(N.get("leaves", 1.0)) <= 0.0:
			r.n = str(made)                                         # (what it brought today; what a camp makes is known when the boat is home)
		r.boats.append(e)
		out.append(r)
	return out


## Boats away to chart an island, and those of a route given up at sea, on their way home.
static func _trips(f, tid: int) -> Array:
	var out := []
	for t in Chart.trips:
		if int(t.from) != tid:
			continue
		var gone: float = float(t.gone) + f._since_step()
		var home: bool = t.has("home")
		var isle := "" if home or t.has("own") else isle_words(str(t.isle))
		var r := _row("x%d" % int(t.id), "home" if home else "explore", str(t.boat), _say("boat.on_way") if home else _say("boat.own") if t.has("own") else _say("boat.exploring") % isle, {"trip": t, "way": UnknownSea.told_way(t, Chart.course(t))})
		var out_: bool = not home and not t.has("own") and gone < float(t.secs) and (Chart.known(str(t.isle)) or not UnknownSea.on())      # (FOG1: when it is there nobody knows; when it is home it is said)
		var secs := (float(t.secs) if out_ else Chart.told_whole(t)) - gone
		r.sub = about("boat.there" if out_ else "boat.home", secs)
		_lies_off(r, t, gone)
		if t.has("rough"):                                     # ROUGH1: it has not left yet
			r.sub = _say("boat.rough_off")
		r.boats.append({"id": r.key, "at": _at_sea(f, r.key, t, true), "where": "sea", "town": tid, "text": clock(secs)})
		out.append(r)
	return out


static func isle_words(isle: String) -> String:
	return UnknownSea.called(isle)                            # (FOG1: "the north-east" until somebody has been there)


static func _at_sea(f, id: String, v: Dictionary, trip: bool) -> Vector2:
	var node = f._voyage_boats.get(id)
	if node != null and is_instance_valid(node):
		return Vector2(node.position.x, node.position.z)
	return (Chart.at(v) if trip else Voyages.at(v)).at


## Boats that found a town.
static func _founding(f, tid: int) -> Array:
	var out := []
	for v in Voyages.list:
		if int(v.get("from", -1)) != tid:
			continue
		var to := -1
		var sites: Dictionary = f.town_sites()
		for t in sites:
			if (sites[t].at as Vector2).distance_to(v.site) < 0.5:
				to = int(t)
		var r := _row("v%d" % int(v.id), "found", str(v.boat), _say("boat.founding") % (f.site_name(to) if to >= 0 else _say("boat.a_town")), {"voyage": v, "way": v.get("path", PackedVector2Array([v.a, v.b]))})
		_aboard(r, v.cargo)
		var lies := Voyages.waits(v)
		var secs: float = float(v.secs) - float(v.gone) - f._since_step()
		r.sub = _say("boat.rough_off") if v.has("rough") else _say("boat.loading") if lies else about("boat.there", secs)
		_lies_off(r, v, float(v.gone) + f._since_step())
		r.boats.append({"id": r.key, "at": _at_sea(f, str(int(v.id)), v, false), "where": "load" if lies else "sea", "town": tid, "text": _say("boat.loading") if lies else clock(secs)})
		out.append(r)
	return out


## What a boat that lies off its harbour waits for (ROUGH1: a calm sea, or daylight).
static func off_words() -> String:
	return _say("boat.rough_off" if RoughSea.rough(RoughSea.day()) else "boat.lies_off")


## LH1: does this boat lie off a harbour until first light? Then its row says so, with a moon at its picture.
static func _lies_off(r: Dictionary, v: Dictionary, gone: float) -> void:
	var L: Dictionary = v.get("lies", {})
	if not L.is_empty() and gone >= float(L.reach) and gone < float(L.go):
		r.sub = off_words()
		r["mark"] = "moon"


## The biggest part of a load, for the row; the rest is in its box.
static func _aboard(r: Dictionary, cargo: Dictionary) -> void:
	for g in cargo:
		if int(cargo[g]) > 0 and (r.good == "" or int(cargo[g]) > int(r.n)):
			r.good = str(g)
			r.n = str(int(cargo[g]))


## The boats on order, each with the days until it is afloat (the oldest first, one a day for each yard with a boatwright).
static func _ordered(f, tid: int) -> Array:
	var book: Dictionary = f.boat_book(tid)
	var orders := Boatyard.orders(book)
	if orders.is_empty():
		return []
	var men: int = f.boatwrights(tid).size()
	var days := ready_in(orders.map(func(o): return int(o.left)), men)
	var yards: Array = f.town_boatyards(tid)
	var out := []
	var by := {}
	var lies := {}                                             # yard -> the timber there that no older order takes
	for i in orders.size():
		var o: Dictionary = orders[i]
		var lacks := 0
		if int(o.get("wood", 0)) > 0 and LiveFish.towns.has(tid):
			var at := str(o.get("yard", ""))
			if not lies.has(at):
				lies[at] = WorksLive.at_door(LiveFish.towns[tid], at, "wood")
			lacks = maxi(0, int(o.wood) - int(lies[at]))
			lies[at] = maxi(0, int(lies[at]) - int(o.wood))
		var key := "build:%s:%s" % [o.kind, "wood" if lacks > 0 else str(days[i])]
		if not by.has(key):
			by[key] = _row(key, "build", str(o.kind), _say("boat.built"), {"ink": "wait", "dim": true, "order": o, "days": days[i], "men": men, "lacks": 0})
			var r: Dictionary = by[key]
			if yards.is_empty() or men == 0:
				r.sub = _say("why.no_yard" if yards.is_empty() else "why.no_wright")
				r.ink = "bad"
			elif lacks > 0:
				r.sub = _say("boat.wood")
				r.good = "wood"
			else:
				r.sub = in_days("boat.ready", days[i])
			out.append(r)
		by[key].lacks += lacks
		if by[key].good != "":
			by[key].n = str(int(by[key].lacks))
		by[key].boats.append({"id": "b%d" % i, "at": yards[0].at if not yards.is_empty() else town_at(f, tid), "where": "yard", "town": tid, "text": _say("boat.stands") if int(days[i]) < 0 or lacks > 0 else in_days("boat.short", days[i])})
	return out


static func in_days(word: String, n: int) -> String:
	return _say(word + ("_1" if n == 1 else "")) if n == 1 else _say(word) % n


## In how many days each of these is ready (Boatyard.day: every boatwright does a day's work on one, the oldest first). -1 = never: nobody builds.
static func ready_in(left: Array, men: int) -> Array:
	var out := left.map(func(_x): return -1)
	if men <= 0:
		return out
	var l := left.duplicate()
	var day := 0
	while out.has(-1):
		day += 1
		var n := 0
		for i in l.size():
			if int(l[i]) > 0 and n < men:
				n += 1
				l[i] = int(l[i]) - 1
				if int(l[i]) == 0:
					out[i] = day
			elif int(l[i]) <= 0 and out[i] < 0:
				out[i] = day
	return out


## The towns a boat can be ordered for, each with why it cannot be, short: [{"tid", "name", "why"}]. The card's own town first.
static func yards(f, tid: int) -> Array:
	var names: Dictionary = f.town_names()
	var out := []
	for t in [tid] + Towns.ids().filter(func(x): return x != tid):
		out.append({"tid": int(t), "name": str(names.get(t, "?")), "why": no_order(f, int(t))})
	return out


static func no_order(f, tid: int) -> String:
	if f.town_boatyards(tid).is_empty():
		return _say("why.yard_works" if f.services.any(func(s): return str(s.kind) == "boatyard" and int(s.get("town", 0)) == tid) else "why.no_yard")
	if f.boatwrights(tid).is_empty():
		return _say("why.no_wright")
	Boatyard.ready()
	if Boatyard.orders(f.boat_book(tid)).size() >= int(Boatyard.cfg.queue_most):
		return _say("why.orders") % int(Boatyard.cfg.queue_most)
	return ""


## Why no boat can be ordered at all, or "": with a boatyard somewhere, what keeps that town from it.
static func no_orders(Y: Array) -> String:
	if Y.is_empty() or Y.any(func(y): return y.why == ""):
		return ""
	for y in Y:
		if y.why != _say("why.no_yard"):
			return y.why
	return _say("why.no_yard")


## What the box "Order a boat" offers. P = field.order_pick, put right where it no longer fits.
## {"towns": yards(), "kinds": [kind], "most": how many more it takes, "needs": rows for CardKit.need_have, "why": short or "", "days": until the last of them is ready}
static func order(f, tid: int, P: Dictionary) -> Dictionary:
	Boatyard.ready()
	var Y := yards(f, tid)
	var can := Y.filter(func(y): return y.why == "")
	if not can.any(func(y): return y.tid == int(P.town)):
		P.town = can[0].tid if not can.is_empty() else -1
	var O := {"towns": Y, "kinds": Boatyard.cfg.build.keys(), "why": no_orders(Y)}
	if can.is_empty():
		return O
	var book: Dictionary = f.boat_book(int(P.town))
	O["most"] = int(Boatyard.cfg.queue_most) - Boatyard.orders(book).size()
	P.n = clampi(int(P.n), 1, int(O.most))
	var B: Dictionary = Boatyard.cfg.build[P.kind]
	var wood := maxi(0, int(book.get("stock", {}).get("wood", 0)) - WorksLive.yard_owed(book))   # (as Boatyard.cannot_order: what other boats on order still wait for is spoken for)
	O["needs"] = [{"pic": "wood", "name": _say("order.wood"), "need": int(B.wood) * int(P.n), "have": wood}, {"pic": "coin", "name": _say("order.coin"), "need": int(B.coin) * int(P.n), "have": int(book.get("purse", 0))}]
	for r in O.needs:
		if O.why == "" and int(r.have) < int(r.need):
			O.why = _say("why.short_" + str(r.pic))
	var left := Boatyard.orders(book).map(func(o): return int(o.left))
	for i in int(P.n):
		left.append(int(B.days))
	O["days"] = int(ready_in(left, f.boatwrights(int(P.town)).size())[-1])
	return O


## Sending a boat to an island nobody has been to. want = a kind that was picked, or "". The game's own rule (Chart.cannot), and no boat that is on a route or at a camp.
## {"boat", "from_fishing": it is one of the fishing families', "why", "cost", "purse", "secs", "home": seconds until it is there and home}
static func exploring(f, tid: int, isle: String, want: String, way: Dictionary) -> Dictionary:
	Chart.ready()
	var O := {"boat": "", "from_fishing": false, "why": "", "cost": int(Chart.cfg.provisions), "purse": int(Towns.book(tid).purse)}
	var own: Dictionary = f.boat_book(tid).get("boats", {})
	var used: Dictionary = f.boats_used(tid)
	var held: Dictionary = f.boats_held(tid)
	for step in [used, held]:                                 # a free one; else one of the fishing families', as before: they fish from the shore meanwhile
		for k in ([want] if want != "" else []) + Chart.cfg.boats:
			if O.boat == "" and (not Boatyard.on or int(own.get(k, 0)) > int(step.get(k, 0))):
				O.boat = str(k)
				O.from_fishing = is_same(step, held) and Boatyard.on
	if f._dock_of(tid) == null:
		O.why = _say("why.no_dock") % str(f.town_names().get(tid, "?"))
	elif Chart.going(isle):
		O.why = _say("why.going")
	elif O.boat == "":
		O.why = _say("why.no_boat")
		O.boat = "gozzo"
	elif int(O.purse) < int(O.cost):
		O.why = _say("why.short_coin")
	if not way.is_empty():
		O["secs"] = SeaSpeed.seconds(O.boat, float(way.metres))
		O["home"] = Chart.whole({"secs": O.secs, "secs_back": SeaSpeed.seconds(O.boat, float(way.get("metres_back", way.metres)))})
	return O
