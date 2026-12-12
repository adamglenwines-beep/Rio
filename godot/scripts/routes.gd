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


static func ready() -> void:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/routes.json"))


static func reset() -> void:
	list = []
	_next = 1


static func stored(good: String) -> bool:
	ready()
	return cfg.goods.has(good) and bool(cfg.goods[good].get("stored", false))


static func is_coin(good: String) -> bool:
	ready()
	return cfg.goods.has(good) and bool(cfg.goods[good].get("coin", false))


## The routes a town sends.
static func from_town(tid: int) -> Array:
	return list.filter(func(r): return int(r.from) == tid)


## Why this route cannot be set up, in plain words, or "". `docks` = {town id: true} for the
## towns that have a dock.
static func cannot(from: int, to: int, good: String, boat: String, docks: Dictionary) -> String:
	ready()
	if from == to:
		return "A route needs two different towns."
	if not cfg.goods.has(good):
		return "No route can carry that."
	if not cfg.boats.has(boat):
		return "There is no such boat."
	if not docks.has(from):
		return "The sending town needs a dock."
	if not docks.has(to):
		return "The receiving town needs a dock."
	if from_town(from).size() >= int(cfg.most_routes):
		return "A town can send %d routes at most." % int(cfg.most_routes)
	for r in list:
		if int(r.from) == from and int(r.to) == to and str(r.good) == good:
			return "There is already a route for that between these towns."
	return ""


## Set a route up. Returns {"why": "" or the reason, "route": the route}.
static func add(from: int, to: int, good: String, boat: String, docks: Dictionary) -> Dictionary:
	var why := cannot(from, to, good, boat, docks)
	if why != "":
		return {"why": why, "route": {}}
	var r := {"id": _next, "from": from, "to": to, "good": good, "boat": boat, "days": 0, "waiting": 0, "last": 0}
	_next += 1
	list.append(r)
	return {"why": "", "route": r}


static func remove(id: int) -> void:
	list = list.filter(func(r): return int(r.id) != id)


## Routes whose town has gone are dropped.
static func drop_town(tid: int) -> void:
	list = list.filter(func(r): return int(r.from) != tid and int(r.to) != tid)


## What the routes cost a town each day.
static func upkeep(tid: int) -> int:
	ready()
	var n := 0
	for r in from_town(tid):
		n += int(cfg.boats[r.boat].upkeep)
	return n


## The end of a rent day for every route. `books` = {town id: book}; `left` = {town id:
## {good: units of the day's goods left unsold there}}. Each route first puts by what its
## town left unsold of its good (routes share a town's leftovers in the order they were
## made); a boat whose trip time is up then carries its load across. Changes the books
## (stock, purse, brought) and the routes. Returns the trips made:
## [{"id", "from", "to", "good", "units"}].
static func day(books: Dictionary, left: Dictionary) -> Array:
	ready()
	var trips := []
	var spare := {}
	for tid in left:
		spare[tid] = (left[tid] as Dictionary).duplicate()
	for r in list:
		if not books.has(int(r.from)) or not books.has(int(r.to)):
			continue
		var B: Dictionary = cfg.boats[r.boat]
		var g := str(r.good)
		if not stored(g) and not is_coin(g):                  # the day's unsold goods wait on the quay
			var have := int(spare.get(int(r.from), {}).get(g, 0))
			var take := mini(have, int(B.hold) - int(r.waiting))
			if take > 0:
				r.waiting = int(r.waiting) + take
				spare[int(r.from)][g] = have - take
		r.days = int(r.days) + 1
		if int(r.days) < int(B.days):
			continue
		r.days = 0
		var a: Dictionary = books[int(r.from)]
		var b: Dictionary = books[int(r.to)]
		var n := 0
		if is_coin(g):
			n = clampi(int(a.purse) - int(cfg.keep.get("coin", 0)), 0, int(B.hold))
			a.purse = int(a.purse) - n
			b.purse = int(b.purse) + n
		elif stored(g):
			n = clampi(int(a.stock.get(g, 0)) - int(cfg.keep.get(g, 0)), 0, int(B.hold))
			a.stock[g] = int(a.stock.get(g, 0)) - n
			b.stock[g] = int(b.stock.get(g, 0)) + n
		else:
			n = int(r.waiting)
			r.waiting = 0
			if n > 0:
				if not b.has("brought"):
					b["brought"] = {}
				b.brought[g] = int(b.brought.get(g, 0)) + n
		r.last = n
		if n > 0:
			trips.append({"id": int(r.id), "from": int(r.from), "to": int(r.to), "good": g, "units": n})
	return trips


## A town's day has used what the boats brought (Trades.work put it on the stalls): clear it.
static func used(book: Dictionary) -> void:
	book["brought"] = {}


## One route in words.
static func words(r: Dictionary, names: Dictionary) -> String:
	ready()
	var B: Dictionary = cfg.boats[r.boat]
	var t := "%s to %s: %s by %s (up to %d a trip, every %s, %d coin a day)" % [str(names.get(int(r.from), "a town")), str(names.get(int(r.to), "a town")), str(cfg.goods[r.good].name), str(B.name), int(B.hold),
		"day" if int(B.days) == 1 else "%d days" % int(B.days), int(B.upkeep)]
	if int(r.last) > 0:
		t += "; last trip carried %d" % int(r.last)
	if int(r.waiting) > 0:
		t += "; %d waiting on the quay" % int(r.waiting)
	return t
