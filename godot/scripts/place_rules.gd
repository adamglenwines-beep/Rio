class_name PlaceRules
extends RefCounted
## PL1 (28 Dec 2026, Adam): what the Build tool knows about levels, and about the others of a kind. Rules only: no drawing, no mouse. Numbers: data/place_help.json.
##
##   Levels   "have the option of choosing which level you want, rather than having to place then upgrade". A building placed at level 3 costs what it costs at level 1 and all the steps
##            up to 3, and takes the room of level 3. If a level ever needs more than goods (a town level), it belongs in short(): that one is asked before anything is placed.
##   Others   the buildings of the same kind in one town, whatever their level: for the arrows and for the right-click in the Build menu.

static var cfg := {}
static var chosen := {}                   # kind -> the level picked for the next one of it (1 while nothing is picked); a new game and a load begin at 1


static func ready() -> void:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/place_help.json"))


static func reset() -> void:
	chosen = {}


# ---------------------------------------------------------------- levels

## How many levels a kind has (1 = there is nothing to choose).
static func most(kind: String) -> int:
	ready()
	if kind == "dockhouse":
		return (PlotField.harbour_cfg().dockhouse.levels as Array).size() if PlotField.land == "island" else 1
	if StoreRules.on() and StoreRules.is_kind(kind):
		return StoreRules.levels(kind)
	if not looks(kind).is_empty():
		return looks(kind).size()
	return int(cfg.levels.get(kind, 1))


## SHR1: the looks a kind comes in, one price for all: [{name, kit, node, pic}], or [] (then its choice, if it has one, is a level).
static func looks(kind: String) -> Array:
	ready()
	return cfg.looks.get(kind, []) if kind != "about" else []


## The look of a placed thing ({} for a kind without looks). One this version does not know is drawn as the first.
static func look_of(s: Dictionary) -> Dictionary:
	var L := looks(str(s.kind))
	return {} if L.is_empty() else L[clampi(int(s.get("look", 1)), 1, L.size()) - 1]


static func picked(kind: String) -> int:
	return clampi(int(chosen.get(kind, 1)), 1, most(kind)) if chosen.has(kind) else 1


## True if that is another level than before.
static func pick(kind: String, level: int) -> bool:
	if level < 1 or level > most(kind) or level == picked(kind):
		return false
	chosen[kind] = level
	return true


## What the steps from level 1 up to this one cost: the same numbers as on the building's own card.
static func steps(kind: String, level: int) -> Dictionary:
	var out := {}
	for lv in range(1, mini(level, most(kind))):
		var c := {}
		if kind == "dockhouse":
			var L: Dictionary = PlotField.harbour_cfg().dockhouse.levels[lv]
			c = {"coin": int(L.coin), "stone": int(L.stone)}
		elif StoreRules.is_kind(kind):
			c = StoreRules.next_cost(kind, lv)
		for g in c:
			if int(c[g]) > 0:
				out[g] = int(out.get(g, 0)) + int(c[g])
	return out


## The whole price of a building at this level: {"coin", "stone", "wood", "lime"}, only what it costs. footing: the stone more that it takes where it stands out over the water (X4).
static func price(kind: String, level: int, footing := 0) -> Dictionary:
	var up := steps(kind, level)
	var out := {}
	for q in [["coin", Coin.cost(kind)], ["stone", Coin.cost_stone(kind) + footing], ["wood", 0], ["lime", Coin.cost_lime(kind)]]:
		var n := int(q[1]) + int(up.get(q[0], 0))
		if n > 0:
			out[q[0]] = n
	return out


static func price_words(kind: String, level: int, footing := 0) -> String:
	if level <= 1 and footing == 0:
		return Coin.price(kind)
	var bits := PackedStringArray()
	var P := price(kind, level, footing)
	for g in P:
		bits.append("%d %s" % [int(P[g]), str(cfg.words.good[g])])
	return " + ".join(bits) if not bits.is_empty() else Coin.price(kind)


static func held(book: Dictionary, good: String) -> int:
	return int(book.purse) if good == "coin" else int((book.stock as Dictionary).get(good, 0))


## Which goods of the price this town has too little of.
static func lacks(kind: String, level: int, book: Dictionary, footing := 0) -> Array:
	var P := price(kind, level, footing)
	return P.keys().filter(func(g): return int(P[g]) > held(book, str(g)))


## Why this level cannot be had, or "".
static func short(kind: String, level: int, tid: int) -> String:
	if level <= 1:
		return ""
	var b := Towns.book(tid)
	var no := lacks(kind, level, b)
	if no.is_empty():
		return ""
	return str(cfg.words.short) % [level, int(price(kind, level)[no[0]]), str(cfg.words.good[no[0]]), str(b.name) if str(b.name) != "" else "this town", held(b, str(no[0]))]


## The steps above level 1 are paid (level 1 itself: Coin.pay). The caller has asked short() first.
static func pay_steps(kind: String, level: int, tid: int) -> void:
	var c := steps(kind, level)
	var b := Towns.book(tid)
	for g in c:
		if g == "coin":
			b.purse = int(b.purse) - int(c[g])
		else:
			Stock.take(b, str(g), int(c[g]), "building", true)
		Records.note(int(b.id), str(g), "building", int(c[g]))


# ---------------------------------------------------------------- the others of its kind

## All of a kind in one town: [{"at", "s" (the placed thing) or "h" (the house)}]. An olive press is a house's work, so its houses are meant.
static func others(services: Array, houses: Array, kind: String, tid: int) -> Array:
	var out := []
	var use := PressYard.as_use(kind)
	if use != "":
		for h in houses:
			if str(h.get("use", "home")) == use and int(h.get("town", 0)) == tid and str(h.get("kind", "")) != "annex":
				out.append({"at": h.m, "h": h})
		return out
	for s in services:
		if str(s.kind) == kind and int(s.get("town", 0)) == tid:
			out.append({"at": middle(s), "s": s})
	return out


## Where one looks at a placed thing: what is drawn from the shore (a pier, a breakwall) at its middle, not at its start.
static func middle(s: Dictionary) -> Vector2:
	match str(s.kind):
		"pier", "dock":
			if s.has("dir"):
				return (s.at as Vector2) + (s.dir as Vector2).normalized() * PlotField.dock_reach(s) * 0.5
		"breakwall":
			var line := Array(s.get("pts", []))
			if line.size() > 1:
				return ((line[(line.size() - 1) / 2] as Vector2) + (line[line.size() / 2] as Vector2)) * 0.5
	return s.at


static func nearest(list: Array, at: Vector2, n: int) -> Array:
	var by := list.duplicate()
	by.sort_custom(func(a, b): return (a.at as Vector2).distance_squared_to(at) < (b.at as Vector2).distance_squared_to(at))
	return by.slice(0, n)


## The round of a visit: the nearest first, then each time the nearest of those that are left.
static func tour(list: Array, from: Vector2) -> Array:
	var left := list.duplicate()
	var out := []
	var at := from
	while not left.is_empty():
		var k := 0
		for i in left.size():
			if (left[i].at as Vector2).distance_squared_to(at) < (left[k].at as Vector2).distance_squared_to(at):
				k = i
		out.append(left[k])
		at = left[k].at
		left.remove_at(k)
	return out


## DEMO-ROTATE (2 Jan 2027): a building in hand turned one notch more (`by` = +1 or -1) by `step_deg` degrees. The turn is kept as
## [quarter turns 0..3, radians past them, from 0 up to a quarter]: the quarters are what the old R turned (the "turn" a placed building keeps),
## the rest goes into its facing ("face"). A whole number of degrees stays exact, so 24 notches of 15 come back to [0, 0.0].
static func turned(turn: int, rest: float, by: int, step_deg: float) -> Array:
	var deg := fposmod(turn * 90.0 + rad_to_deg(rest) + by * step_deg, 360.0)
	deg = snappedf(deg, 0.001)
	if deg >= 359.9995:
		deg = 0.0
	var q := int(floor(deg / 90.0 + 0.00001)) % 4
	var left := maxf(0.0, deg - q * 90.0)
	if left < 0.0005:
		left = 0.0
	return [q, deg_to_rad(left)]
