class_name Goats
extends RefCounted
## GOAT1 (30 Dec 2026, Adam: "CHEESE!!!"): goat pens. Rules only: how many goats a pen has, how much cheese they give, and which cheesemaker works it. How a pen is laid out on its plot of
## four corners is scripts/own_plot.gd (_pen), what the goats do scripts/goat_herd.gd, how they are drawn scripts/goats_view.gd. Numbers: data/goats.json.
## A pen is one of the placed things (PlotField.services), kind "goat_pen", with `own_plot` {poly, gate, area, goats}. The goats themselves are never saved: they are worked out from it.

const KIND := "goat_pen"
const TRADE := "cheesemaker"

static var cfg := {}
static var list: Array = []               # the pens that stand: the same dictionaries as in PlotField.services (know)
static var version := 0                   # goes up when the list changes


static func ready() -> void:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/goats.json"))


## The pens that stand among the placed things. Asked before the houses are told what is near them. True: they are not the ones it knew.
static func know(services: Array) -> bool:
	var now := services.filter(func(s) -> bool: return str(s.kind) == KIND and s.has("own_plot"))
	var other := now.size() != list.size() or range(now.size()).any(func(i): return not is_same(now[i], list[i]))
	list = now
	if other:
		version += 1
	return other


## The pen on this ground, null = none.
static func at(p: Vector2):
	for s in list:
		if Geometry2D.is_point_in_polygon(p, PackedVector2Array(s.own_plot.poly)):
			return s
	return null


# ---------------------------------------------------------------- how many, and how much

## Goats in a pen of so many m2.
static func count(area: float) -> int:
	ready()
	var P: Dictionary = cfg.pen
	return clampi(roundi(area / float(P.m2_a_goat)), int(P.goats[0]), int(P.goats[1]))


## Crates of cheese a sunrise from so many goats.
static func crates(goats: int) -> int:
	ready()
	return maxi(1, roundi(float(goats) / float(cfg.pen.goats_a_crate))) if goats > 0 else 0


static func goats_of(s: Dictionary) -> int:
	return int((s.own_plot as Dictionary).get("goats", count(float(s.own_plot.area))))


## Its middle, and how far its ground reaches from there (a circle of the same size).
static func middle(s: Dictionary) -> Vector2:
	var P := PackedVector2Array(s.own_plot.poly)
	var m := Vector2.ZERO
	for p in P:
		m += p / P.size()
	return m


static func reach(s: Dictionary) -> float:
	return sqrt(float(s.own_plot.area) / PI)


## As a place of work like the clay bank (Terraces.grounds): how near a house is, what it gives, and where the cheesemaker stands (just inside the gate).
static func grounds() -> Array:
	return list.map(func(s) -> Dictionary:
		var g: Array = s.own_plot.gate
		var m := middle(s)
		return {"kind": "goats", "name": str(Households.cfg.services[KIND].name), "at": m, "radius": reach(s), "isle": Island.which(m.x, m.y) if Island.n > 0 else 0, "herd": crates(goats_of(s)),
			"spots": [(g[0] as Vector2) - (g[1] as Vector2) * float(cfg.pen.stand_in)]})


# ---------------------------------------------------------------- who works them

## What the trades of a town need to know of its pens: {} when it has none, so that nothing changes for the other towns.
static func for_town(tid: int) -> Dictionary:
	var own := []
	for s in list:
		if int(s.get("town", 0)) == tid:
			own.append([middle(s), reach(s), crates(goats_of(s))])
	return {} if own.is_empty() else {"herds": own}


## Who has work: {house id: {"n": how many of its families, "made": crates a sunrise, "pens": which of `herds`}}. One family to a pen; the house nearest to one comes first.
static func share(houses: Array, herds: Array) -> Dictionary:
	ready()
	Trades.ready()
	var most := float(Trades.cfg.trades[TRADE].near_within)
	var pairs := []
	for h in houses:
		if str(h.get("function", "home")) == TRADE and int(h.get("home_floors", 1)) > 0:
			for k in herds.size():
				var d := maxf(0.0, (herds[k][0] as Vector2).distance_to(h.at) - float(herds[k][1]))
				if d <= most:
					pairs.append([d, str(h.id), k, int(h.get("home_floors", 1))])
	pairs.sort_custom(func(a, b) -> bool: return a[0] < b[0] if a[0] != b[0] else a[1] < b[1] if a[1] != b[1] else a[2] < b[2])
	var room := PackedInt32Array()
	room.resize(herds.size())
	room.fill(int(cfg.pen.families))
	var out := {}
	for q in pairs:
		var had: Dictionary = out.get(q[1], {"n": 0, "made": 0, "pens": []})
		if room[q[2]] > 0 and int(had.n) < int(q[3]):
			room[q[2]] -= 1
			out[q[1]] = {"n": int(had.n) + 1, "made": int(had.made) + int(herds[q[2]][2]), "pens": had.pens + [q[2]]}
	return out


## Whose pen is this? The id of the house whose family works it, "" = nobody's. houses: as for `share`, those of its town.
static func worker(s: Dictionary, houses: Array) -> String:
	var own := list.filter(func(o) -> bool: return int(o.get("town", 0)) == int(s.get("town", 0)))
	var k := own.find_custom(func(o) -> bool: return is_same(o, s) or (o.at as Vector2).distance_squared_to(s.at) < 0.01)
	var by := share(houses, own.map(func(o) -> Array: return [middle(o), reach(o), crates(goats_of(o))]))
	for id in by:
		if k in by[id].pens:
			return str(id)
	return ""


static func words(k: String) -> String:
	ready()
	return str(cfg.words[k])
