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
			by[k] = {"key": k, "routes": [], "to": int(r.to), "good": str(r.good), "boat": str(r.boat), "land": Routes.is_land(r), "every": Routes.every(r), "paused": Routes.paused(r), "stuck": "", "load": 0, "hold": 0, "name": str(names.get(int(r.to), "?")),
				"last": 0, "aboard": 0, "waiting": 0, "short": 0, "costs": 0, "there": "", "from_store": str(r.get("from_store", "")), "to_store": str(r.get("to_store", ""))}
			out.append(by[k])
		var g: Dictionary = by[k]
		g.routes.append(r)
		g.last += int(r.get("last", 0))
		g.waiting += int(r.get("waiting", 0))
		g.short += int(r.get("short", 0))
		g.costs += Routes.route_upkeep(r)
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
static func no_new(f, tid: int) -> String:
	if not bool(Routes.cfg.on):
		return _say("off")
	if others(f, tid).is_empty():
		return _say("no_other")
	if Routes.sent(tid) >= int(Routes.cfg.most_routes):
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
	if site and day_good(str(P.good)):
		P.good = "stone"                                       # N37: what it wants first; nobody lives there yet to eat fish
	# the way by land
	var eff: float = f.land_effort_between(tid, to)
	if Haul.roads_on and not is_inf(eff):                      # carts plan D3: along the roads
		eff = float(f.land_way_between(tid, to, str(P.from_store), str(P.to_store)).effort)
	var coin := Routes.is_coin(str(P.good))
	O["land"] = {"can": Haul.on and not is_inf(eff), "effort": eff, "why": _say("why.coin") if coin else ""}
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
		elif Routes.list.any(func(r): return int(r.from) == tid and int(r.to) == to and str(r.good) == str(g) and Routes.is_land(r) == bool(P.land) and str(r.get("from_store", "")) == (str(P.from_store) if day_good(str(g)) else "") and str(r.get("to_store", "")) == (str(P.to_store) if day_good(str(g)) else "")):
			why = _say("why.twice")
		elif bool(P.land) and Routes.is_coin(str(g)):
			why = _say("why.coin")
		O.goods.append([str(g), why])
	O["whole"] = Routes.cannot(tid, to, str(P.good), str(P.boat), docks, opts)
	if O.whole == "" and not bool(P.land):                    # S3: the route needs a boat of the town's
		O.whole = f.boat_free_why(tid, str(P.boat))
	O["why"] = ""
	if O.whole != "":
		O.why = no_new(f, tid)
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
		return {"units": units, "hours": float(L.get("hours", 0.0)), "trips": int(L.get("trips", 0)), "who": str(L.get("who", "")), "can": bool(L.get("can", false))}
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
