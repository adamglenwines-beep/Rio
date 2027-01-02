class_name Routes
extends RefCounted
## The player's own boat routes between their towns (J4). Rules only; numbers in
## data/routes.json. Nothing here draws.
##
## A route: {"id", "from": town id, "to": town id, "good", "boat": type, "days": rent days
## since the boat last sailed, "waiting": day goods put by for it, "last": units last carried}.
## Goods and coin move between towns only along routes: the towns stay separate otherwise.
## What a boat brings of a day good is kept in the receiving town's book under "brought"
## ({good: units}); that town's own day (Trades.work) puts it on its stall of that good.

static var cfg := {}
static var list: Array = []
static var _next := 1
static var took := {}           # P1: {town: {day good: units put by for the boats today}}, for the records


static func ready() -> void:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/routes.json"))


static func reset() -> void:
	list = []
	_next = 1
	took = {}
	berths = {}
	berths_taken = {}


static func stored(good: String) -> bool:
	ready()
	return cfg.goods.has(good) and bool(cfg.goods[good].get("stored", false))


static func is_coin(good: String) -> bool:
	ready()
	return cfg.goods.has(good) and bool(cfg.goods[good].get("coin", false))


## C3: does this route go by land (no boat)?
static func is_land(r: Dictionary) -> bool:
	return bool(r.get("land", false))


## The routes a town sends.
static func from_town(tid: int) -> Array:
	return list.filter(func(r): return int(r.from) == tid)


## UI1: what makes two boats' routes one route to the player: the same towns and stores, the same good, the same boat.
static func key_of(r: Dictionary) -> String:
	return "%d>%d %s %s %s %s%s" % [int(r.from), int(r.to), str(r.good), "land" if is_land(r) else str(r.boat), str(r.get("from_store", "")), str(r.get("to_store", "")), " once" if once(r) else ""]


## TRADE2: a boat sent once: it makes one trip with its load, comes home, and the route is gone (Field.routes_day ends it at the next dawn).
static func once(r: Dictionary) -> bool:
	return bool(r.get("once", false))


## TRADE2: a regular route whose boat has been sent once (r.lent = the id of that one trip): it stays at home as if paused until that trip is over.
static func lent(r: Dictionary) -> bool:
	return r.has("lent")


## TRADE2: the one trips whose boat has sailed and whose load is there: they end now.
static func done_once() -> Array:
	return list.filter(func(r): return once(r) and bool(r.get("went", false)) and not bool(r.get("loading", false)) and int(r.get("aboard", 0)) <= 0)


## TRADE2: a regular route of this town whose boat of this kind can be sent once: a paused one first (its boat lies idle), else the first. {} = none.
## `prefer` = a route the player started from (its key): that one, if it can.
static func lendable(tid: int, boat: String, prefer := "") -> Dictionary:
	var can := from_town(tid).filter(func(r): return not is_land(r) and not once(r) and not lent(r) and str(r.boat) == boat)
	for r in can:
		if key_of(r) == prefer:
			return r
	for r in can:
		if bool(r.get("paused", false)):
			return r
	return {} if can.is_empty() else can[0]


## UI1: how many routes a town sends, as the player counts them (a route with two boats is one).
static func sent(tid: int) -> int:
	var seen := {}
	for r in from_town(tid):
		if not once(r):                                         # (TRADE2: a trip sent once is not one of the town's routes)
			seen[key_of(r)] = true
	return seen.size()


## UI1: a route the player has stopped for a while: its boat stays at home and costs nothing, and nobody brings it a load.
static func paused(r: Dictionary) -> bool:
	return bool(r.get("paused", false)) or lent(r)                # (TRADE2: its boat is away on a trip sent once)


static func pause(r: Dictionary, yes: bool) -> void:
	if yes:
		r["paused"] = true
	else:
		r.erase("paused")
	LastActs.did("route %d %s" % [int(r.id), "paused" if yes else "goes on"])


## A3 (v1.185): is the gozzo rule on? (Only with boat loading not free: a beached boat is a C3 thing.)
static func beach_rule() -> bool:
	ready()
	return Haul.on and bool(cfg.get("beach", {}).get("on", false))


## A3: may this kind of boat be run up a beach (a town with no dock)?
## Plan H2: berths and depth. `berths` = {town id: [depth of each berth, shallowest first]} for every town with
## a dock or pier, set by the game before a day and before a route is offered; `berths_taken` = {town id: how
## many berths other boats (outposts) hold all day}. Empty = no berth rule (the rule tests of older chunks).
static var berths := {}
static var berths_taken := {}

static func berth_rule() -> bool:
	ready()
	return bool(cfg.get("berths", {}).get("on", true)) and not berths.is_empty()


## Metres of water this boat needs at its berth.
static func depth_need(boat: String) -> float:
	ready()
	return float(cfg.boats.get(boat, {}).get("depth", 0.0)) * BoatSizes.scale(boat)   # B1: a boat drawn smaller draws less water


## The deepest berth a town has (-1 = it has none).
static func deepest(tid: int) -> float:
	var d: Array = berths.get(tid, [])
	return float(d[-1]) if not d.is_empty() else -1.0


## The end of a sea route whose harbour has no berth deep enough for this boat, or -1. An end with no dock
## is not asked (the boat is beached there, A3).
static func no_depth_end(from: int, to: int, boat: String, docks: Dictionary) -> int:
	if not berth_rule():
		return -1
	for tid in [from, to]:
		if docks.has(tid) and berths.has(tid) and deepest(tid) < depth_need(boat):
			return tid
	return -1


static func no_depth_words(tid: int, boat: String, names: Dictionary) -> String:
	ready()
	var nm := str(names.get(tid, ""))
	return str(cfg.berths.words.depth) % [nm if nm != "" else "That town", str(cfg.boats[boat].name), _m(depth_need(boat)), _m(maxf(0.0, deepest(tid)))]


static func no_berth_words(tid: int, names: Dictionary) -> String:
	ready()
	var nm := str(names.get(tid, ""))
	return str(cfg.berths.words.berth) % [nm if nm != "" else "that town", (berths.get(tid, []) as Array).size()]


static func _m(v: float) -> String:
	return ("%.1f" % v).trim_suffix(".0")


## How many of a town's berths this boat could lie at.
static func berths_for(tid: int, boat: String) -> int:
	var n := 0
	for d in berths.get(tid, []):
		n += 1 if float(d) >= depth_need(boat) else 0
	return n


## Take the shallowest free berth that is deep enough out of `free` (a list of depths). False = none.
static func _take_berth(free: Array, need: float) -> bool:
	for i in free.size():
		if float(free[i]) >= need:
			free.remove_at(i)
			return true
	return false


static func beachable(boat: String) -> bool:
	ready()
	return (cfg.get("beach", {}).get("boats", []) as Array).has(boat)


## A3: the end of a sea route that stops this boat, or -1: a town with no dock, for a boat that
## cannot be beached. `docks` as for cannot().
static func no_dock_end(from: int, to: int, boat: String, docks: Dictionary) -> int:
	if not beach_rule() or beachable(boat):
		return -1
	if not docks.has(from):
		return from
	if not docks.has(to):
		return to
	return -1


## A3: the reason in plain words. `names` = {town id: name}.
static func no_dock_words(tid: int, names: Dictionary) -> String:
	ready()
	var nm := str(names.get(tid, ""))
	return str(cfg.beach.words) % (nm if nm != "" else "That town")


## Why this route cannot be set up, in plain words, or "". `docks` = {town id: true} for the
## towns that have a dock.
static func cannot(from: int, to: int, good: String, boat: String, docks: Dictionary, opts := {}) -> String:
	ready()
	if from == to:
		return "A route needs two different towns."
	if not cfg.goods.has(good):
		return "No route can carry that."
	if bool(opts.get("site", false)) and not stored(good) and not is_coin(good):   # N37: a town still being built
		return str(cfg.site.words.nobody)
	if not cfg.boats.has(boat):
		return "There is no such boat."
	if bool(opts.get("land", false)):                         # C3: a route by land: no boat, no dock, dry ground all the way
		if is_coin(good):
			return "Coin goes by boat."
		if is_inf(float(opts.get("land_effort", INF))):
			return "There is no way by land between these towns."
	else:
		if str(opts.get("no_beach", "")) != "":                  # N37: no beach there for a gozzo, or no way up from it
			return str(cfg.site.words.no_beach) % str(opts.no_beach)
		if beach_rule():                                        # A3: no dock at either end = a gozzo, beached; a bigger boat needs both docks
			var stop := no_dock_end(from, to, boat, docks)
			if stop >= 0:
				return no_dock_words(stop, opts.get("names", {})) + "."
		else:
			if not docks.has(from) and not (Haul.on and bool(opts.get("beach", false))):
				return "The sending town needs a dock."
			if not docks.has(to) and not Haul.on:                   # C3: with no dock at the far end the boat is beached and porters unload it
				return "The receiving town needs a dock."
		var shallow := no_depth_end(from, to, boat, docks)       # H2: every end with a dock needs a berth deep enough
		if shallow >= 0:
			return no_depth_words(shallow, boat, opts.get("names", {})) + "."
		if Haul.heavy(good) and not (docks.has(from) and docks.has(to)):   # X1: stone and timber need a quay at both ends
			return "%s needs a dock at both ends (the %s town has none)." % [str(cfg.goods[good].name).capitalize(), "sending" if not docks.has(from) else "receiving"]
	if bool(opts.get("more", false)) or bool(opts.get("once", false)):   # UI1: one more boat on a route that is there already; TRADE2: a trip sent once
		return ""
	if sent(from) >= int(cfg.most_routes):
		return "A town can send %d routes at most." % int(cfg.most_routes)
	for r in list:
		if not once(r) and int(r.from) == from and int(r.to) == to and str(r.good) == good and bool(r.get("land", false)) == bool(opts.get("land", false)) and str(r.get("from_store", "")) == str(opts.get("from_store", "")) and str(r.get("to_store", "")) == str(opts.get("to_store", "")):
			return "There is already a route for that between these %s." % ("stores" if opts.has("from_store") or opts.has("to_store") else "towns")
	return ""


## Set a route up. Returns {"why": "" or the reason, "route": the route}.
## K3: `opts` may hold "from_store" and "to_store" (the place of a store house, as text; left
## out = the town's quay and stalls, as before) and "every" (days between sailings; at least
## the boat's own trip time).
static func add(from: int, to: int, good: String, boat: String, docks: Dictionary, opts := {}) -> Dictionary:
	var why := cannot(from, to, good, boat, docks, opts)
	if why != "":
		return {"why": why, "route": {}}
	var r := {"id": _next, "from": from, "to": to, "good": good, "boat": boat, "days": 0, "waiting": 0, "last": 0, "sails": false}   # (sails: today; from the next dawn on)
	r["every"] = clampi(int(opts.get("every", int(cfg.boats[boat].days))), int(cfg.boats[boat].days), int(cfg.every_most))
	for k in ["from_store", "to_store"]:
		if str(opts.get(k, "")) != "":
			r[k] = str(opts[k])
	if bool(opts.get("land", false)):                         # C3
		r["land"] = true
		r["effort"] = float(opts.land_effort)
		r["every"] = 1
	if bool(opts.get("once", false)) and not bool(opts.get("land", false)):   # TRADE2: it sails at the next dawn, once
		r["once"] = true
		r["every"] = int(cfg.boats[boat].days)
		r.days = int(r.every) - 1
		for x in list:
			if int(x.id) == int(opts.get("borrow", -1)):             # the boat of a regular route goes; that route waits for it at home
				x["lent"] = _next
	_next += 1
	list.append(r)
	LastActs.did("route: town %d to town %d, %s, by %s" % [from, to, good, boat])   # FR1
	return {"why": "", "route": r}


## N34: `books` as for day(): what its boat had aboard goes back to the town that sent it.
static func remove(id: int, books := {}) -> void:
	LastActs.did("route %d ended" % id)
	for r in list:                                             # TRADE2: a route whose boat that was goes on as before
		if int(r.get("lent", -1)) == id:
			r.erase("lent")
	for r in list:
		if int(r.id) == id and books.has(int(r.from)):
			_ashore(r, int(r.from), books[int(r.from)], "back")
	list = list.filter(func(r): return int(r.id) != id)


## N34: a load at sea is there: it becomes the other town's. (Stone, wood and all that a town keeps, and coin; food and the other goods of the day are
## sold in the town on the day their boat is there: Trades.work, PlotField._live_plan_town.) Returns how much it was.
## N37: `site` = the site of a town still being built: it takes what it wants of the load, the rest is the new town's stock (as with a founding boat).
static func land(r: Dictionary, books: Dictionary, site := {}) -> int:
	if not site.is_empty() and books.has(int(r.to)):
		var n := int(r.get("aboard", 0))
		r.erase("aboard")
		brought(r, n)
		if n > 0:
			Voyages.unload({"cargo": {("coin" if is_coin(str(r.good)) else str(r.good)): n}, "settlers": 0, "stone_from": r.get("stone_from", {}) if str(r.good) == "stone" else {}}, site, Founding.wants(site), books[int(r.to)])
		return n
	return _ashore(r, int(r.to), books[int(r.to)], "route_in") if books.has(int(r.to)) else 0


static func _ashore(r: Dictionary, tid: int, b: Dictionary, word: String) -> int:
	var n := int(r.get("aboard", 0))
	r.erase("aboard")
	if word == "route_in":
		brought(r, n)
	if n <= 0:
		return 0
	var g := str(r.good)
	if is_coin(g):
		b.purse = int(b.purse) + n
	elif not stored(g):                                       # (O11 step 7: a day's good, landed in a town whose goods are not carried live)
		(b.get_or_add("brought", {}) as Dictionary)[g] = int(b.get("brought", {}).get(g, 0)) + n
		return n
	else:
		Stock.put(b, g, n, "route_in", r.get("stone_from", {}))   # M1: the stone keeps its origin across the sea
	Records.note(tid, g if not is_coin(g) else "coin", word, n)
	return n


## IDLE1: a load (or an empty boat: n = 0) has come to the other town: what the dock card tells of the last weeks. r.log = [[day, trips, crates], ...]; only the days it tells of are kept.
static func brought(r: Dictionary, n: int) -> void:
	var L: Array = r.get_or_add("log", [])
	var day := int(Records.today)
	if L.is_empty() or int(L[-1][0]) != day:
		L.append([day, 0, 0])
	L[-1][1] = int(L[-1][1]) + 1
	L[-1][2] = int(L[-1][2]) + n
	while int(L[0][0]) <= day - int(cfg.log_days):
		L.pop_front()


## [trips, crates] of the last weeks (routes.json log_days).
static func lately(r: Dictionary) -> Array:
	var out := [0, 0]
	for e in r.get("log", []):
		if int(e[0]) > int(Records.today) - int(cfg.log_days):
			out[0] += int(e[1])
			out[1] += int(e[2])
	return out


## Routes whose town has gone are dropped.
static func drop_town(tid: int) -> void:
	list = list.filter(func(r): return int(r.from) != tid and int(r.to) != tid)


## How often a route sails: every this many days (K3; the player sets it).
static func every(r: Dictionary) -> int:
	ready()
	if not bool(cfg.get("store_routes", true)):               # K3 switched off: every boat sails as often as it can
		return int(cfg.boats[r.boat].days)
	return maxi(int(cfg.boats[r.boat].days), int(r.get("every", int(cfg.boats[r.boat].days))))


## The player's − and + on a route's frequency.
static func change_every(r: Dictionary, by: int) -> void:
	r["every"] = clampi(every(r) + by, int(cfg.boats[r.boat].days), int(cfg.every_most))
	r.days = mini(int(r.days), int(r.every) - 1)
	LastActs.did("route %d: every %d days" % [int(r.id), int(r.every)])


## What one route costs its town each day: the boat's upkeep for its own trip time, spread
## over the days between sailings (a boat that sails less often costs less), at least 1.
static func route_upkeep(r: Dictionary) -> int:
	if is_land(r) or paused(r):
		return 0
	var B: Dictionary = cfg.boats[r.boat]
	return maxi(1, int(ceil(float(int(B.upkeep) * int(B.days)) / float(every(r)))))


## What the routes cost a town each day.
static func upkeep(tid: int) -> int:
	ready()
	var n := 0
	for r in from_town(tid):
		n += route_upkeep(r)
	return n


## The end of a rent day for every route. `books` = {town id: book}; `left` = {town id:
## {good: units of the day's goods left unsold there}}. Each route first puts by what its
## town left unsold of its good (routes share a town's leftovers in the order they were
## made); a boat whose trip time is up then carries its load across. Changes the books
## (stock, purse, brought) and the routes. Returns the trips made:
## [{"id", "from", "to", "good", "units"}].
## K3: `store_left` = {town id: {store place as text: {good: units left unsold out of that
## store}}}. A route that names a sending store takes only from that store's leftovers; one
## that names a receiving store lands its goods in that store (book.brought_store), which
## passes them to the stalls it supplies.
## C3: `opts` = {"docks": {town id: true, or (X1) the level of its dockhouse, 0 for a bare dock}}. opts.live = {town id: true}: its goods are carried crate by crate (BoatsLive); this only sends the boats.
## ROUGH1: opts.rough = {route id: true}: these stay in today (RoughSea.routes).
## N37: opts.sites = the towns still being built: a load for one waits in r.aboard for land(), by land too.
## N34: opts.by_sea = true: a boat has just loaded: what a town keeps, and coin, is at sea (r.aboard) until land().
static func day(books: Dictionary, left: Dictionary, store_left := {}, opts := {}) -> Array:
	ready()
	var trips := []
	var spare := {}
	for tid in left:
		spare[tid] = (left[tid] as Dictionary).duplicate()
	var sspare: Dictionary = store_left.duplicate(true)
	took = {}
	var free := {}                                            # H2: each harbour's berths still free today (depths)
	if berth_rule():
		for tid in berths:
			free[tid] = (berths[tid] as Array).duplicate()
			for k in int(berths_taken.get(tid, 0)):               # an outpost's boat lies at the shallowest
				if not (free[tid] as Array).is_empty():
					(free[tid] as Array).remove_at(0)
	var k3 := bool(cfg.get("store_routes", true))             # off = every route runs quay to stalls, as before v1.97
	var order := list.duplicate()                             # H2: a boat that waited for a berth yesterday goes first today
	if berth_rule():
		var first := order.filter(func(x): return int(x.get("waited", 0)) > 0)
		if not first.is_empty():
			order = first + order.filter(func(x): return int(x.get("waited", 0)) <= 0)
	for r in order:
		if not books.has(int(r.from)) or not books.has(int(r.to)):
			continue
		var B: Dictionary = cfg.boats[r.boat]
		var g := str(r.good)
		if once(r) and bool(r.get("went", false)):             # TRADE2: it has sailed its one trip (and is ended when its load is there)
			continue
		r["no_dock"] = false
		r["rough"] = false
		r["sails"] = false                                     # N34: does its boat sail today
		if paused(r):                                          # UI1: it stays at home, and what lies on the quay for it stays there
			r["short"] = 0
			r["empty"] = false
			r["no_depth"] = false
			r["no_berth"] = false
			if is_land(r):                                       # (what was still on the road yesterday)
				r.last = int(r.get("came", 0))
				r["came"] = 0
			continue
		if not is_land(r) and opts.has("docks") and no_dock_end(int(r.from), int(r.to), str(r.boat), opts.docks) >= 0:
			r["no_dock"] = true                                  # A3: a bigger boat and a town with no dock: the route stops and says why
			r["no_dock_town"] = no_dock_end(int(r.from), int(r.to), str(r.boat), opts.docks)
			r["short"] = 0
			r.last = 0
			r["empty"] = false
			continue
		var live: bool = (opts.get("live", {}) as Dictionary).has(int(r.from)) and not is_coin(g)   # O11 step 7: carriers bring its load to the quay; the boat takes what lies there when it casts off (BoatsLive)
		if not live and not stored(g) and not is_coin(g):     # the day's unsold goods wait on the quay
			var have := int(spare.get(int(r.from), {}).get(g, 0))
			if k3 and r.has("from_store"):                              # only what that store has left
				have = mini(have, int(sspare.get(int(r.from), {}).get(str(r.from_store), {}).get(g, 0)))
			var take := mini(have, (9999 if is_land(r) else RealCarry.hold_for(int(B.hold), str(g))) - int(r.waiting))
			if take > 0:
				r.waiting = int(r.waiting) + take
				if not took.has(int(r.from)):
					took[int(r.from)] = {}
				took[int(r.from)][g] = int(took[int(r.from)].get(g, 0)) + take
				spare[int(r.from)][g] = int(spare[int(r.from)].get(g, 0)) - take
				if k3 and r.has("from_store"):
					sspare[int(r.from)][str(r.from_store)][g] = int(sspare[int(r.from)][str(r.from_store)].get(g, 0)) - take
		r.days = int(r.days) + 1
		r["no_depth"] = false
		r["no_berth"] = false
		if int(r.days) < every(r):
			continue
		if (opts.get("rough", {}) as Dictionary).has(int(r.id)):   # ROUGH1: the sea is rough and one of its berths is not calm: it goes tomorrow, its load waits on the quay
			r["rough"] = true
			r.days = every(r) - 1
			r["short"] = 0
			r.last = 0
			r["empty"] = false
			continue
		if not is_land(r) and berth_rule() and opts.has("docks"):   # H2: a berth at each end that has a dock or pier
			var need := depth_need(str(r.boat))
			var stop := -1
			var why_depth := false
			for tid in [int(r.from), int(r.to)]:
				if stop < 0 and (opts.docks as Dictionary).has(tid) and free.has(tid):
					if deepest(tid) < need:
						stop = tid
						why_depth = true
					else:
						var can := false
						for dd in free[tid]:
							can = can or float(dd) >= need
						if not can:
							stop = tid
			if stop >= 0:
				r["no_depth" if why_depth else "no_berth"] = true
				r["berth_town"] = stop
				r["waited"] = int(r.get("waited", 0)) + 1
				r.days = every(r) - 1                              # it tries again tomorrow; the load waits on the quay
				r["short"] = 0
				r.last = 0
				r["empty"] = false
				continue
			for tid in [int(r.from), int(r.to)]:
				if (opts.docks as Dictionary).has(tid) and free.has(tid):
					_take_berth(free[tid], need)
			r["waited"] = 0
		r.days = 0
		r["sails"] = true
		if once(r):
			r["went"] = true                                     # TRADE2
		if live:
			r["short"] = 0 if is_land(r) else int(r.get("short", 0))
			if is_land(r):                                         # what got there yesterday
				r.last = int(r.get("came", 0))
				r["came"] = 0
				r["by"] = {}
				r["empty"] = int(r.last) == 0
				if int(r.last) > 0:
					trips.append({"id": int(r.id), "from": int(r.from), "to": int(r.to), "good": g, "units": int(r.last)})
			else:
				r["loading"] = true
			continue
		var at_sea := bool(opts.get("by_sea", false)) and not is_land(r) or (opts.get("sites", []) as Array).has(int(r.to))   # (N37: land() knows the site)
		var a: Dictionary = books[int(r.from)]
		var b: Dictionary = books[int(r.to)]
		var n := 0
		var hold := 9999 if is_land(r) else RealCarry.hold_for(int(B.hold), str(g))   # RC2: stone takes 2 spaces
		var has_docks: bool = opts.has("docks")
		r["short"] = 0
		if is_coin(g):
			n = clampi(int(a.purse) - int(cfg.keep.get("coin", 0)), 0, int(B.hold))
			a.purse = int(a.purse) - n
			Records.note(int(r.from), "coin", "route_out", n)
			r["aboard"] = n
		elif stored(g):
			n = clampi(int(a.stock.get(g, 0)) - int(cfg.keep.get(g, 0)), 0, hold)
			var want := n
			if is_land(r):
				n = _overland(r, n, opts)
			elif has_docks:
				n = Haul.through(n, g, opts.docks.has(int(r.from)), opts.docks.has(int(r.to)))
				if Haul.heavy(g) and not (opts.docks.has(int(r.from)) and opts.docks.has(int(r.to))):   # X1 (the list of heavy goods is empty since A3)
					r["no_dock"] = true
					r["no_dock_town"] = int(r.from) if not opts.docks.has(int(r.from)) else int(r.to)
			r["short"] = 0 if bool(r.get("no_dock", false)) else ((want - n) if is_land(r) or has_docks else 0)   # what the carriers could not take; it stays in the stock
			var parts := Stock.take(a, g, n, "route_out", true)
			if g == "stone" and Origins.on:                      # M1: the stone keeps its origin across the sea
				r["stone_from"] = parts
			Records.note(int(r.from), g, "route_out", n)
			r["aboard"] = n
		else:
			n = int(r.waiting)
			r.waiting = 0
			var want2 := n
			if is_land(r):
				n = _overland(r, n, opts)
			elif has_docks:
				n = Haul.through(n, g, opts.docks.has(int(r.from)), opts.docks.has(int(r.to)))
			r["short"] = (want2 - n) if is_land(r) or has_docks else 0   # day goods left on the quay are lost
			if n > 0 and k3 and r.has("to_store"):
				if not b.has("brought_store"):
					b["brought_store"] = {}
				if not b.brought_store.has(str(r.to_store)):
					b.brought_store[str(r.to_store)] = {}
				b.brought_store[str(r.to_store)][g] = int(b.brought_store[str(r.to_store)].get(g, 0)) + n
			elif n > 0:
				if not b.has("brought"):
					b["brought"] = {}
				b.brought[g] = int(b.brought.get(g, 0)) + n
		if not at_sea:
			_ashore(r, int(r.to), b, "route_in")
			if not stored(g) and not is_coin(g):                   # (a day's good is on the other town's stalls already)
				r.log[-1][2] += n
		r.last = n
		r["empty"] = n == 0                                    # P1: it sailed with nothing aboard
		if n > 0:
			trips.append({"id": int(r.id), "from": int(r.from), "to": int(r.to), "good": g, "units": n})
	return trips


## Carts plan D3: a land route's load for the day, by the way found for it today (opts.ways = {route id: way};
## none = over the effort fixed when it was set up), where no live carriers take it.
static func _overland(r: Dictionary, n: int, opts: Dictionary) -> int:
	var way: Dictionary = opts.get("ways", {}).get(int(r.id), {})
	r["by"] = {}
	r["via"] = str(way.get("at", ""))
	return Haul.overland(n, float(r.get("effort", INF)), way)


## A town's day has used what the boats brought (Trades.work put it on the stalls): clear it.
static func used(book: Dictionary) -> void:
	book["brought"] = book.get("landed", {})                  # (O11 step 7: what its boats landed since yesterday: the day's sum counts on as much again)
	book.erase("landed")
	book["brought_store"] = {}


## One route in words.
static func words(r: Dictionary, names: Dictionary) -> String:
	ready()
	var B: Dictionary = cfg.boats[r.boat]
	var t := "%s%s to %s%s: %s by %s (up to %d a trip, every %s, %d coin a day)" % [str(names.get(int(r.from), "a town")), " (a store house)" if r.has("from_store") else "", str(names.get(int(r.to), "a town")), " (a store house)" if r.has("to_store") else "", str(cfg.goods[r.good].name), str(B.name), RealCarry.hold_for(int(B.hold), str(r.good)),
		"day" if every(r) == 1 else "%d days" % every(r), route_upkeep(r)]
	if once(r):
		t = t.replace("every day", "once").replace("every %d days" % every(r), "once")   # TRADE2
	if int(r.last) > 0:
		t += "; last trip carried %d" % int(r.last)
	if int(r.waiting) > 0:
		t += "; %d waiting on the quay" % int(r.waiting)
	return t
