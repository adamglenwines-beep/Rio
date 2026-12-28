class_name Limits
extends RefCounted
## P4 (depth run): production limits and reserves, per good and per town. Rules only. Numbers
## are in data/limits.json. A town's settings live in its book: book.limits = {good: stock at
## which its makers stop adding to it}, book.reserves = {good: stock its workshops leave}.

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
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/limits.json"))


## Can this good have a limit?
static func can_limit(good: String) -> bool:
	ready()
	return (cfg.limit_goods as Array).has(good)


## Can this good have a reserve? Only goods some workshop uses.
static func can_reserve(good: String) -> bool:
	Trades.ready()
	for k in Trades.cfg.trades:
		var T = Trades.cfg.trades[k]
		if T is Dictionary and T.has("uses") and str(T.uses.good) == good:
			return true
	return false


## The town's limit on a good, or -1 for none (also when the system is off).
static func limit(book: Dictionary, good: String) -> int:
	if not on:
		return -1
	return _town_or_default(book, good)


## LIM1: what the town's book says about this good (-1 = none, or taken off by the player), else its default (limits.json defaults: furniture 20).
static func _town_or_default(book: Dictionary, good: String) -> int:
	ready()
	return int((book.get("limits", {}) as Dictionary).get(good, (cfg.defaults as Dictionary).get(good, -1)))


## The town's reserve of a good (0 = none).
static func reserve(book: Dictionary, good: String) -> int:
	if not on:
		return 0
	return int(book.get("reserves", {}).get(good, 0))


## What a town's day needs to know: {"limits": {good: n}, "reserves": {good: n}} (empty when off).
static func of(book: Dictionary) -> Dictionary:
	if not on:
		return {"limits": {}, "reserves": {}}
	var all: Dictionary = book.get("limits", {})
	if not all.has_all(cfg.defaults.keys()):                   # LIM1: a copy: a default is never written into the book
		all = (cfg.defaults as Dictionary).merged(all, true)
	return {"limits": all, "reserves": book.get("reserves", {})}


## How much more of a good may be made today: `limits` as in of(), `stock` now, `made` already
## made today. A big number when there is no limit.
static func room(limits: Dictionary, good: String, stock: int, made := 0) -> int:
	if not limits.has(good) or int(limits[good]) < 0:
		return 1 << 30
	return maxi(0, int(limits[good]) - stock - made)


## How much of a good the workshops may use: what is above the reserve.
static func usable(reserves: Dictionary, good: String, stock: int) -> int:
	return maxi(0, stock - int(reserves.get(good, 0)))


## N16: where the makers of a good stop when the player has set nothing: a lime kiln and the works have a number of their own (lime.json and works.json
## keep_most). -1 = they go on for ever.
static func by_rule(good: String) -> int:
	Lime.ready()
	if good == "lime":
		return int(Lime.cfg.keep_most) if Lime.on else -1
	Works.ready()
	for k in Works.cfg.works:
		if (Works.cfg.works[k].get("makes", {}) as Dictionary).has(good):
			return int(Works.cfg.works[k].keep_most)
	return -1


## Click + or - on a town's limit: none -> first -> first + step ...; down past `least` -> none.
## N16: a good whose makers have a number of their own starts from that number and is never without a limit; at 0 none is made.
## Returns the new limit (-1 = none).
static func change_limit(book: Dictionary, good: String, steps: int) -> int:
	ready()
	if not can_limit(good):
		return -1
	if not book.has("limits"):
		book["limits"] = {}
	var now := _town_or_default(book, good)
	var next := now
	var rule := by_rule(good)
	if rule >= 0:
		next = clampi((now if now >= 0 else rule) + steps * int(cfg.step), 0, int(cfg.most))
	elif now < 0 and Keeping.rests(good):                      # O8, O9: from where its makers stop by themselves
		next = clampi((ceili(Keeping.enough(book, good) / float(cfg.step)) + mini(steps, 0)) * int(cfg.step), int(cfg.least), int(cfg.most))
	elif now < 0:
		next = int(cfg.first) if steps > 0 else -1
	else:
		next = now + steps * int(cfg.step)
		if next < int(cfg.least):
			next = -1
		next = mini(next, int(cfg.most))
	if next < 0 and (cfg.defaults as Dictionary).has(good):
		book.limits[good] = -1                                 # LIM1: taken off: that is kept too, or the default would be back
	elif next < 0:
		book.limits.erase(good)
	else:
		book.limits[good] = next
	LastActs.did("limit: %s %s" % [good, "none" if next < 0 else str(next)])   # FR1
	return next


## Click + or - on a town's reserve. Returns the new reserve.
static func change_reserve(book: Dictionary, good: String, steps: int) -> int:
	ready()
	if not can_reserve(good):
		return 0
	if not book.has("reserves"):
		book["reserves"] = {}
	var next := clampi(int(book.reserves.get(good, 0)) + steps * int(cfg.reserve_step), 0, int(cfg.reserve_most))
	if next <= 0:
		book.reserves.erase(good)
	else:
		book.reserves[good] = next
	LastActs.did("reserve: %s %d" % [good, next])
	return next


## Give the other towns this town's limits and reserves (all goods). Returns how many towns
## were changed.
static func copy(from: Dictionary, to: Array) -> int:
	var n := 0
	for b in to:
		if b == from or int(b.get("id", -1)) == int(from.get("id", -2)):
			continue
		b["limits"] = (from.get("limits", {}) as Dictionary).duplicate()
		b["reserves"] = (from.get("reserves", {}) as Dictionary).duplicate()
		n += 1
	return n


## The setting in words, for a panel.
static func limit_words(book: Dictionary, good: String) -> String:
	var l := _town_or_default(book, good)
	if l < 0:
		l = by_rule(good)
	if l < 0 and Keeping.rests(good):                          # O8, O9: about three days of what the town uses
		return "auto %d" % Keeping.enough(book, good)
	return "no limit" if l < 0 else str(l)
