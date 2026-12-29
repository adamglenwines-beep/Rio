class_name Upgrades
extends RefCounted
## M6: houses move up a level only when the player says so (rules only, no drawing).
## A family that meets every need of its level makes its house "ready"; nothing happens until
## the house is approved, and then the town pays the cost as before. data/upgrades.json:
## automatic = true gives the old behaviour (a ready family moves up by itself).

static var cfg := {}
static var auto: bool:
	get:
		ready_cfg()
		return bool(cfg.automatic)
	set(v):
		ready_cfg()
		cfg.automatic = v

static var approved := {}          # house id -> true: approved for the next look at the families
static var ready := {}             # house id -> {"level": the level it would move to, "n": families ready}
## W1 (plots, checks and cliffs run): house id -> {"level" (the one it moves up to), "cost": {good: n}, "coin", "auto", "kept"}: the houses that were to move up and
## could not be paid for. By hand: from the player's click until it is paid; by itself: every ready house its town cannot pay. A quay, pier
## or breakwall still being built leaves their stone and wood in store (holds). kept = that is so in its town: one the player clicked then
## moves up by itself on the day all of it is there (payable), without a second click.
static var waiting := {}
## N6 (Adam, 27 Dec 2026): the levels whose houses move up by themselves, all others wait for the player: {"1": true} = every Level 1 house. Kept in a save.
static var auto_levels := {}
## N6: the marks over ready houses always shown (the switch in the Menu). Off = only while Shift is held. Kept in a save.
static var show_marks := false
static var _refused := {}          # those refused in this look


static func ready_cfg() -> void:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/upgrades.json"))


static func reset() -> void:
	approved = {}
	ready = {}
	waiting = {}
	auto_levels = {}


## N6: does a house of level `level` move up by itself?
static func by_itself(level: int) -> bool:
	return auto or auto_levels.has(str(level))


static func set_level(level: int, on: bool) -> void:
	LastActs.did("houses move up to level %d by themselves: %s" % [level, "on" if on else "off"])   # FR1
	if on:
		auto_levels[str(level)] = true
	else:
		auto_levels.erase(str(level))


## Before the families are looked at: forget who was ready (it is worked out afresh).
static func begin() -> void:
	ready = {}
	_refused = {}


## After the families were looked at: an approval is used up, whether or not the town could pay.
## W1: a house that waits for its materials stays on that list while it is ready. looked = false: a save is being loaded, nobody was asked.
static func end(looked := true) -> void:
	approved = {}
	for id in waiting.keys() if looked else []:
		if not _refused.has(id) and (bool(waiting[id].auto) or not ready.has(id)):
			waiting.erase(id)


## W1: this house was to move up to `level` now, and its town could not pay the cost and its builders' coin.
static func wait_for(house: String, level: int, cost: Dictionary, coin := 0, kept := false) -> void:
	waiting[house] = {"level": level, "cost": cost.duplicate(), "coin": coin, "auto": by_itself(level - 1), "kept": kept}
	_refused[house] = true


## W1: the stone and wood a town keeps for these waiting houses: only for those whose coin and other goods (lime, tiles) are there, the
## first first. The others could not use it yet, and a harbour site would stand still for as long as that takes.
static func holds(ids: Array, stock: Dictionary, purse: int) -> Dictionary:
	var out := {}
	for g in HarbourSite.GOODS:
		out[g] = 0
	var left := stock.duplicate()
	for id in ids:
		var w: Dictionary = waiting[id]
		var others: Dictionary = w.cost.duplicate()
		for g in HarbourSite.GOODS:
			others.erase(g)
		if int(w.get("coin", 0)) > purse or not Play.pay_goods(others, left):
			continue
		purse -= int(w.get("coin", 0))
		for g in out:
			out[g] += int(w.cost.get(g, 0))
	return out


## W1: which of these waiting houses, one after the other, the town could pay now with all they cost.
static func payable(ids: Array, stock: Dictionary, purse: int) -> Array:
	var out := []
	var left := stock.duplicate()
	for id in ids:
		var w: Dictionary = waiting[id]
		if int(w.get("coin", 0)) <= purse and Play.pay_goods(w.cost, left):
			purse -= int(w.get("coin", 0))
			out.append(id)
	return out


## May a family of this house move up to `level` now? If not, the house is noted as ready.
static func may(house: String, level: int) -> bool:
	if by_itself(level - 1) or approved.has(house):
		return true
	var r: Dictionary = ready.get(house, {"level": level, "n": 0})
	r.n = int(r.n) + 1
	r.level = mini(int(r.level), level)
	ready[house] = r
	return false


## What to say of a house that has just been paid for (WHY2: not "The builders have started" while its card says that they wait for the goods).
static func said(house: String) -> String:
	return str(cfg.words.moved if not BuildingWorks.has(house) else cfg.words.started if BuildingWorks.supplied(house) else cfg.words.carried)


static func approve(house: String) -> void:
	approved[house] = true


## How many houses in a list of house ids are ready.
static func count(houses: Array) -> int:
	var n := 0
	for id in houses:
		if ready.has(id):
			n += 1
	return n
