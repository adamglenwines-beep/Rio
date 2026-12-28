class_name Boatyard
extends RefCounted
## S3: boats are built at a boatyard and belong to their home town (rules only, no drawing).
## A town's book carries "boats" {kind: owned} and "boat_orders" [{kind, left}]. Numbers:
## data/boatyard.json. With `on` false every boat is free, as before.

static var cfg := {}
static var on: bool:
	get:
		ready()
		return bool(cfg.on)
	set(v):
		ready()
		cfg.on = v


static func ready() -> void:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/boatyard.json"))


## The town's boats {kind: owned}; a book that has none yet gets `first` (the game's first town
## starts with cfg.start, any other with nothing until given some).
static func fleet(book: Dictionary, first := false) -> Dictionary:
	ready()
	if not book.has("boats"):
		book["boats"] = (cfg.start as Dictionary).duplicate() if first else {}
	return book.boats


static func owned(book: Dictionary, kind: String) -> int:
	return int(fleet(book).get(kind, 0))


## Boats of this kind not in use. used = {kind: n} in use by fishers, routes, camps.
static func spare(book: Dictionary, kind: String, used: Dictionary) -> int:
	return owned(book, kind) - int(used.get(kind, 0))


## "" if the town has a free boat of this kind (or boats are free), else why not, in words.
static func cannot_take(book: Dictionary, kind: String, used: Dictionary) -> String:
	ready()
	if not bool(cfg.on) or spare(book, kind, used) > 0:
		return ""
	var have := owned(book, kind)
	var name := str(cfg.build.get(kind, {}).get("name", kind))
	if have == 0:
		return "The town has no %s. Order one at a boatyard." % name
	return "Every %s of the town is in use (%d owned). Order another at a boatyard." % [name, have]


static func add(book: Dictionary, kind: String, n := 1) -> void:
	var f := fleet(book)
	f[kind] = maxi(0, int(f.get(kind, 0)) + n)


static func orders(book: Dictionary) -> Array:
	if not book.has("boat_orders"):
		book["boat_orders"] = []
	return book.boat_orders


## "" or why this boat cannot be ordered now.
static func cannot_order(book: Dictionary, kind: String, yards: int) -> String:
	ready()
	if not cfg.build.has(kind):
		return "No such boat."
	if yards <= 0:
		return "The town has no finished boatyard."
	if orders(book).size() >= int(cfg.queue_most):
		return "%d boats are on order already, the most it takes: wait for one to be launched." % orders(book).size()
	var B: Dictionary = cfg.build[kind]
	var free := maxi(0, int(book.get("stock", {}).get("wood", 0)) - WorksLive.yard_owed(book))   # O11 step 5: what other boats on order still wait for is spoken for
	if free < int(B.wood):
		return "A %s takes %d wood; the town has %d." % [str(B.name), int(B.wood), free]
	if int(book.get("purse", 0)) < int(B.coin):
		return "A %s costs %d coin; the town has %d." % [str(B.name), int(B.coin), int(book.get("purse", 0))]
	return ""


## Order a boat: the coin is paid now, and the wood too; O11 step 5: with live carriers the wood is brought to the yard, crate by crate ("wood": so much must lie there before the work begins). Returns "" or why not.
static func order(book: Dictionary, kind: String, yards: int) -> String:
	var why := cannot_order(book, kind, yards)
	if why != "":
		return why
	var B: Dictionary = cfg.build[kind]
	var brought: bool = WorksLive.on() and LiveFish.towns.has(int(book.get("id", -1)))
	if not brought:
		Stock.take(book, "wood", int(B.wood), "new_boat")
	book["purse"] = int(book.get("purse", 0)) - int(B.coin)
	orders(book).append({"kind": kind, "left": int(B.days)}.merged({"wood": int(B.wood)} if brought else {}))
	return ""


## One rent day at the town's boatyards: each staffed yard does a day's work on one order, the
## oldest first. A finished boat joins the town's boats. Returns the kinds launched today. ready_for(order): has its timber come (O11 step 5)? One that waits for it lets the next go first.
static func day(book: Dictionary, staffed_yards: int, ready_for := Callable()) -> Array:
	ready()
	var launched := []
	var q := orders(book)
	var at_work := 0
	for o in q:
		if at_work < staffed_yards and (int(o.get("wood", 0)) <= 0 or not ready_for.is_valid() or bool(ready_for.call(o))):
			o.left = int(o.left) - 1
			at_work += 1
	var k := 0
	while k < q.size():
		if int(q[k].left) <= 0:
			add(book, str(q[k].kind))
			launched.append(str(q[k].kind))
			q.remove_at(k)
		else:
			k += 1
	return launched


## A founding boat leaves its home town for good and becomes the new town's.
static func sail_away(home: Dictionary, kind: String) -> void:
	ready()
	if bool(cfg.on):
		add(home, kind, -1)


static func found(new_book: Dictionary, kind: String) -> void:
	ready()
	var f := fleet(new_book)
	for g in cfg.found_with:
		f[g] = int(f.get(g, 0)) + int(cfg.found_with[g])
	if kind != "":
		f[kind] = int(f.get(kind, 0)) + 1


## The town's boats in words: "3 gozzi (2 in use), 1 tartana".
static func words(book: Dictionary, used: Dictionary) -> String:
	ready()
	var parts := []
	for kind in cfg.build:
		var n := owned(book, kind)
		if n > 0 or int(used.get(kind, 0)) > 0:
			parts.append("%d %s (%d in use)" % [n, str(cfg.build[kind].name), mini(n, int(used.get(kind, 0)))])
	return "no boats" if parts.is_empty() else ", ".join(parts)
