class_name Gardens
extends RefCounted
## VEG1 (30 Dec 2026): the vegetable gardens people eat from: the vegetable plots of "Fill a gap" and the garden of a cottage on a plot of four corners. Rules only, no drawing; numbers in data/gardens.json.
## The gardens are not kept anywhere of their own: they are read from the filled gaps (gap_fills.gd), so those that stand already count too. Who tends which is found again only when a garden or a house
## came, went or stands empty (for_town asks at every look at the town).
## The day's sum gets town.gardens = {house id: crates this sunrise} (Trades.work: a pass of its own beside the house's trade, as for the tuna); from there on vegetables go as every food does.

const Fills := preload("res://scripts/gap_fills.gd")

static var cfg := {}
static var list: Array = []                  # [{"m": the filled gap, "at", "y", "area", "town", "home": who tends it ("" = nobody), "cottage": has it a cottage of its own?}]
static var _key := 0
static var helped := {}                      # DEMO-VEG: house id -> the garden (of list) that stands for one kind of food for its families


static func ready() -> void:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/gardens.json"))


static func reset() -> void:
	list = []
	_key = 0
	helped = {}


static func good() -> String:
	ready()
	return str(cfg.good)


static func words(k: String) -> String:
	ready()
	return str(cfg.words[k])


static func is_garden(m: Dictionary) -> bool:
	ready()
	return bool(cfg.on) and (cfg.fills as Array).has(str(m.get("fill", "")))


## The m2 that vegetables stand on: the floors with a row in them.
static func area_of(m: Dictionary) -> float:
	var out := 0.0
	for F in m.floors:
		if (m.rows as Array).any(func(r): return absf(float(r[2]) - float(F.y)) < 0.3 and Geometry2D.is_point_in_polygon((r[0] + r[1]) * 0.5, F.poly)):
			out += Suits.size_of(F.poly)
	return out


## Crates a sunrise from so many m2, on the average. season: 0 spring to 3 winter; -1 = without it.
static func rate(area: float, season := -1) -> float:
	ready()
	return minf(float(cfg.most), area / float(cfg.each_m2)) * (1.0 if season < 0 else float(cfg.seasons[season]))


## Whole crates on this day (from 1): half a crate a sunrise is one every second sunrise. Each garden has its own days (seed).
static func crates(area: float, day: int, seed_: int) -> int:
	var r := rate(area, SaltPans.season(day))
	var from := float(absi(seed_) % 97) / 97.0
	return int(floor(r * day + from + 0.0001)) - int(floor(r * (day - 1) + from + 0.0001))


## What the trades of a town need to know of its gardens: {} when it has none, so that nothing changes for the other towns. houses, services: of all towns, as households_town has them.
static func for_town(tid: int, day: int, houses: Array, services: Array) -> Dictionary:
	know(houses, services)
	var out := {}
	var some := false
	for g in list:
		if int(g.town) != tid:
			continue
		some = true
		if str(g.home) != "":
			out[g.home] = crates(float(g.area), day, int(g.m.seed))
	return {"gardens": out} if some else {}


## The gardens and who tends them, found again when something changed.
static func know(houses: Array, services: Array) -> void:
	if Fills.made.is_empty():
		list = []
		_key = 0
		helped = {}
		return
	var key := hash([Fills.version, houses.map(func(h): return [h.id, int(h.get("home_floors", 1)) > 0, h.get("town", 0)]),
		services.map(func(s): return s.own_plot.get("home", "") if s.has("own_plot") else "").filter(func(x): return x != "")])
	if key == _key:
		return
	_key = key
	list = []
	for m in Fills.made:
		if is_garden(m):
			var a := area_of(m)
			if a > 0.0:
				list.append({"m": m, "at": m.at, "y": float(m.floors[0].y), "area": a, "town": int(m.town), "home": "", "cottage": m.has("of")})
	_tend(houses, services)
	_help(houses)


static func _tend(houses: Array, services: Array) -> void:
	var lived := {}
	for h in houses:
		if int(h.get("home_floors", 1)) > 0:
			lived[h.id] = h
	var busy := {}
	for g in list:                                            # a cottage and its own garden
		if g.cottage:
			for s in services:
				if s.has("own_plot") and (s.at as Vector2).distance_squared_to(g.m.of) < 0.01:
					var hid := str(s.own_plot.get("home", ""))
					busy[hid] = true
					g.home = hid if lived.has(hid) else ""
	var pairs := []
	var near := float(cfg.near_m)
	for k in list.size():
		if list[k].cottage:
			continue
		for id in lived:
			var h: Dictionary = lived[id]
			if busy.has(id) or int(h.get("town", 0)) != int(list[k].town) or absf(h.at.x - list[k].at.x) > near or absf(h.at.y - list[k].at.y) > near:
				continue
			var d: float = (h.at as Vector2).distance_to(list[k].at) + absf(float(h.get("y", 0.0)) - float(list[k].y)) * float(cfg.climb)
			if d <= near:
				pairs.append([d, k, id])
	pairs.sort_custom(func(a, b): return a[0] < b[0] if a[0] != b[0] else a[1] < b[1] if a[1] != b[1] else str(a[2]) < str(b[2]))
	for p in pairs:
		if list[p[1]].home == "" and not busy.has(p[2]):
			list[p[1]].home = p[2]
			busy[p[2]] = true


## DEMO-VEG: how many houses a plot of so many m2 helps (data/gardens.json help).
static func houses_of(area: float) -> int:
	ready()
	var H: Dictionary = cfg.get("help", {})
	if H.is_empty() or not bool(H.get("on", true)):
		return 0
	return clampi(ceili(area / float(H.each_m2) - 0.0001), 1, int(H.most))


## DEMO-VEG: the houses each tended plot helps, the nearest first, one plot to a house. Lived houses of its own town only.
static func _help(houses: Array) -> void:
	helped = {}
	var H: Dictionary = cfg.get("help", {})
	for g in list:
		g["helps"] = []
	if H.is_empty() or not bool(H.get("on", true)) or not bool(cfg.on):
		return
	var near := float(H.reach_m)
	var pairs := []
	for k in list.size():
		var g: Dictionary = list[k]
		if str(g.home) == "":                                  # (nobody tends it: no harvest, no help)
			continue
		for h in houses:
			if int(h.get("home_floors", 1)) <= 0 or int(h.get("town", 0)) != int(g.town) or absf(h.at.x - g.at.x) > near or absf(h.at.y - g.at.y) > near:
				continue
			var d: float = (h.at as Vector2).distance_to(g.at) + absf(float(h.get("y", 0.0)) - float(g.y)) * float(H.climb)
			if d <= near:
				pairs.append([d, k, str(h.id)])
	pairs.sort_custom(func(a, b): return a[0] < b[0] if a[0] != b[0] else a[1] < b[1] if a[1] != b[1] else str(a[2]) < str(b[2]))
	for p in pairs:
		var g: Dictionary = list[p[1]]
		if helped.has(p[2]) or (g.helps as Array).size() >= houses_of(float(g.area)):
			continue
		(g.helps as Array).append(p[2])
		helped[p[2]] = g


## DEMO-VEG: does a plot stand for one kind of food for this family? fk = "house id/floor".
static func helps(fk: String) -> bool:
	return not helped.is_empty() and fk.contains("/") and helped.has(fk.substr(0, fk.rfind("/")))


## The kinds of food a family ate over its last `want` sunrises (ate: its ate_log, the last at the end): {good: true}. DEMO-VEG: a plot that helps it
## adds vegetables, once, and only beside something it ate (it still has to eat).
static func kinds_over(fk: String, ate: Array, want: int) -> Dictionary:
	var u := {}
	for i in range(maxi(0, ate.size() - want), ate.size()):
		u[ate[i]] = true
	if not u.is_empty() and helps(fk):
		u[good()] = true
	return u


## DEMO-VEG: the same for a whole house, by its id.
static func helps_house(id: String) -> bool:
	return helped.has(id)


## The garden this house tends, or {}.
static func of_home(id: String) -> Dictionary:
	for g in list:
		if str(g.home) == id:
			return g
	return {}


## The garden on this ground, or {}.
static func at(p: Vector2) -> Dictionary:
	for g in list:
		if (g.at as Vector2).distance_squared_to(p) < 1600.0 and Fills.covers(g.m, p):
			return g
	return {}
