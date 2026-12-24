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
## W1 (plots, checks and cliffs run): house id -> {"level", "cost": {good: n}, "auto"}: the houses that were to move up and could not be paid
## for. By hand: from the player's click until it is paid; by itself: every ready house its town cannot pay. A quay, pier or breakwall
## still being built leaves their stone and wood in store (plot_field's houses_want).
static var waiting := {}
static var _refused := {}          # those refused in this look


static func ready_cfg() -> void:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/upgrades.json"))


static func reset() -> void:
	approved = {}
	ready = {}
	waiting = {}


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


## W1: this house was to move up to `level` now, and its town could not pay the cost.
static func wait_for(house: String, level: int, cost: Dictionary) -> void:
	waiting[house] = {"level": level, "cost": cost.duplicate(), "auto": auto}
	_refused[house] = true


## May a family of this house move up to `level` now? If not, the house is noted as ready.
static func may(house: String, level: int) -> bool:
	if auto or approved.has(house):
		return true
	var r: Dictionary = ready.get(house, {"level": level, "n": 0})
	r.n = int(r.n) + 1
	r.level = mini(int(r.level), level)
	ready[house] = r
	return false


static func approve(house: String) -> void:
	approved[house] = true


## How many houses in a list of house ids are ready.
static func count(houses: Array) -> int:
	var n := 0
	for id in houses:
		if ready.has(id):
			n += 1
	return n
