class_name Haul
extends RefCounted
## C3 (depth run): land and sea joined up. Rules only; numbers and the plain-words account are
## in data/haul.json. Three things: what a boat can load and land with the carriers at each end,
## the effort of going overland between two spots, and the two lines the route panel shows
## ("By land: ... By sea: ...").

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
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/haul.json"))


## X1: the dock rules (switch "Docks matter"): a dockhouse speeds loading at its town's dock, and
## heavy goods (stone, timber) are loaded and landed only at a dock.
static var docks_on: bool:
	get:
		ready()
		return bool(cfg.dockhouse.on)
	set(v):
		ready()
		cfg.dockhouse.on = v


## How many times as fast a dock loads with a dockhouse of `level` (0 = a bare dock) beside it.
static func dock_speed(level: int) -> float:
	ready()
	if not docks_on or level <= 0:
		return 1.0
	var S: Array = cfg.dockhouse.speed
	return float(S[clampi(level, 0, S.size() - 1)])


## X1: units a day the crane of a dockhouse of `level` loads or lands at its town's dock without
## carriers (0 for a bare dock).
static func crane(level: int) -> int:
	ready()
	if not docks_on or level <= 0:
		return 0
	var C: Array = cfg.dockhouse.crane
	return int(C[clampi(level, 0, C.size() - 1)])


## Is this a heavy good, which needs a dock at both ends of a boat route?
static func heavy(good: String) -> bool:
	ready()
	return docks_on and (cfg.dockhouse.heavy as Array).has(good)


## How many of `n` units the carriers of one town get between its store and the boat. `tally` =
## that town's carrying tally for the day ({} = carrying is free); `dock` = it has a dock.
## X1: `level` = the town's dockhouse level (0 = none): its crane loads some units a day first.
static func side(n: int, good: String, tally: Dictionary, dock: bool, level := 0) -> int:
	ready()
	if not dock and heavy(good):                                # X1: stone and timber are not landed on a beach
		return 0
	if not on or n <= 0:
		return maxi(n, 0)
	if dock:
		if tally.is_empty():
			return n
		if not tally.has("crane"):                              # X1: the dockhouse's crane loads some itself, every day
			tally["crane"] = crane(level)
		var k := mini(n, int(tally.crane))
		tally.crane = int(tally.crane) - k
		return k + Carrying.move(tally, n - k, good, float(cfg.dock_effort))
	var m := mini(n, int(cfg.beach_most))                       # beached: porters wade out with small loads
	if tally.is_empty():
		return m
	var each := Carrying.weight(good) * Carrying.factor(float(cfg.beach_effort))
	var k := mini(m, int(floor(float(tally.get("porter", 0.0)) / each + 0.0001)))
	tally.porter = float(tally.get("porter", 0.0)) - float(k) * each
	tally.want = float(tally.get("want", 0.0)) + float(m) * each
	tally.used = float(tally.get("used", 0.0)) + float(k) * each
	tally.waiting = int(tally.get("waiting", 0)) + m - k
	return k


## What a boat really carries of `n`: loaded at one end and landed at the other.
static func through(n: int, good: String, tally_a: Dictionary, dock_a: bool, tally_b: Dictionary, dock_b: bool, level_a := 0, level_b := 0) -> int:
	if heavy(good) and not (dock_a and dock_b):                 # X1: not even loaded if it cannot land
		return 0
	return side(side(n, good, tally_a, dock_a, level_a), good, tally_b, dock_b, level_b)


## What goes overland of `n` units in a day over `effort`, by the sending town's carriers.
static func overland(n: int, good: String, tally: Dictionary, effort: float) -> int:
	ready()
	if n <= 0 or is_inf(effort):
		return 0
	if tally.is_empty():
		return mini(n, int(cfg.land_free_most))
	return Carrying.move(tally, n, good, effort)


## The least effort of walking from `a` to every spot that can be reached over dry ground, on a
## grid of `cell` metres out to `reach` metres: {Vector2i cell: effort}. `height` = the ground's
## height function (x, z). Each step counts `rough` times its length (no lane) plus the climb.
## With `stop_at` given, the search ends when that spot's cell is reached.
static func land_map(a: Vector2, height: Callable, stop_at := Vector2.INF) -> Dictionary:
	ready()
	var cell := float(cfg.cell)
	var reach := float(cfg.land_reach)
	var hs := {}
	var h_at := func(c: Vector2i) -> float:
		if not hs.has(c):
			hs[c] = float(height.call(a.x + c.x * cell, a.y + c.y * cell))
		return hs[c]
	var goal := Vector2i(roundi((stop_at.x - a.x) / cell), roundi((stop_at.y - a.y) / cell)) if stop_at != Vector2.INF else Vector2i(1 << 20, 0)
	var dist := {Vector2i.ZERO: 0.0}
	var heap := [[0.0, Vector2i.ZERO]]
	var most := int(reach / cell)
	while not heap.is_empty():
		var top: Array = Households._pop(heap)
		var c: Vector2i = top[1]
		if top[0] > float(dist[c]):
			continue
		if c == goal:
			break
		var yc: float = maxf(h_at.call(c), 0.0)
		for dx in [-1, 0, 1]:
			for dz in [-1, 0, 1]:
				if dx == 0 and dz == 0:
					continue
				var n := c + Vector2i(dx, dz)
				if absi(n.x) > most or absi(n.y) > most:
					continue
				var yn: float = h_at.call(n)
				if yn < 0.0 and n != goal:
					continue
				var d: float = top[0] + Households.effort(Vector2(c) * cell, yc, Vector2(n) * cell, maxf(yn, 0.0), float(cfg.rough))
				if d < float(dist.get(n, INF)):
					dist[n] = d
					Households._push(heap, [d, n])
	return dist


## The effort of walking from a to b over open ground by the easiest way. INF if the sea lies
## between (or b is further than land_reach).
static func land_effort(a: Vector2, b: Vector2, height: Callable) -> float:
	ready()
	var cell := float(cfg.cell)
	if a.distance_to(b) <= cell:
		return Households.effort(a, maxf(float(height.call(a.x, a.y)), 0.0), b, maxf(float(height.call(b.x, b.y)), 0.0), float(cfg.rough))
	var m := land_map(a, height, b)
	return float(m.get(Vector2i(roundi((b.x - a.x) / cell), roundi((b.y - a.y) / cell)), INF))


## Moving `units` of a good by land over `effort`: {"can", "hours", "trips", "who", "cost"}.
## `mules` = the sending town has mules. cost = carrier-hours (trips x hours).
static func by_land(units: int, good: String, effort: float, mules: bool) -> Dictionary:
	ready()
	if is_inf(effort):
		return {"can": false}
	var pack := float(cfg.mule_pack) if mules else float(cfg.porter_pack)
	var trips := maxi(1, int(ceil(float(units) * Carrying.weight(good) / pack - 0.0001)))
	var hours := effort / float(cfg.walk_per_hour)
	return {"can": true, "hours": hours, "trips": trips, "who": "mule" if mules else "porter", "cost": float(trips) * hours}


## The same by sea over `metres` of course in a boat with this hold.
## X1: level_a / level_b = the dockhouse levels at the two ends; `good` (if given) = heavy goods
## cannot go by sea unless both ends have a dock.
static func by_sea(units: int, metres: float, hold: int, dock_a: bool, dock_b: bool, level_a := 0, level_b := 0, good := "") -> Dictionary:
	ready()
	if good != "" and heavy(good) and not (dock_a and dock_b):
		return {"can": false, "why": "dock"}
	var trips := maxi(1, int(ceil(float(units) / float(maxi(1, hold)))))
	var hours := metres / float(cfg.sea_per_hour) + _load_hours(dock_a, level_a) + _load_hours(dock_b, level_b)
	return {"can": true, "hours": hours, "trips": trips, "cost": float(trips) * hours}


static func _load_hours(dock: bool, level: int) -> float:
	return float(cfg.load_hours_dock) / dock_speed(level) if dock else float(cfg.load_hours_beach)


static func _time(hours: float) -> String:
	if hours < 0.95:
		return "%d minutes" % maxi(5, int(round(hours * 12.0)) * 5)
	if hours < 9.5:
		var h := snappedf(hours, 0.5)
		return ("%d hours" % int(h)) if is_equal_approx(h, floorf(h)) and int(h) != 1 else ("1 hour" if is_equal_approx(h, 1.0) else "%.1f hours" % h)
	return "%d hours" % roundi(hours)


## Which is cheaper: "land", "sea" (or "" when the two are within a tenth of each other).
static func cheaper(land: Dictionary, sea: Dictionary) -> String:
	if not bool(sea.get("can", true)):
		return "land" if bool(land.get("can", false)) else ""
	if not bool(land.get("can", false)):
		return "sea"
	if float(land.cost) < float(sea.cost) * 0.9:
		return "land"
	if float(sea.cost) < float(land.cost) * 0.9:
		return "sea"
	return ""


## The route panel's lines: "By land: 6 hours, 14 mule trips. By sea: 2 hours, 1 boat trip."
static func words(land: Dictionary, sea: Dictionary) -> String:
	var t := ""
	if bool(land.get("can", false)):
		t = "By land: %s, %d %s trip%s." % [_time(float(land.hours)), int(land.trips), str(land.who), "" if int(land.trips) == 1 else "s"]
	else:
		t = "By land: no way (the sea lies between)."
	if not bool(sea.get("can", true)):                          # X1
		return t + " By sea: not until both towns have a dock (stone and timber are not landed on a beach)."
	t += " By sea: %s, %d boat trip%s." % [_time(float(sea.hours)), int(sea.trips), "" if int(sea.trips) == 1 else "s"]
	var c := cheaper(land, sea)
	if bool(land.get("can", false)):
		t += " About the same." if c == "" else " Cheaper by %s (%s carrier-hours against %s)." % [c, _n(float(land.cost if c == "land" else sea.cost)), _n(float(sea.cost if c == "land" else land.cost))]
	return t


static func _n(v: float) -> String:
	return ("%.1f" % v) if v < 10.0 else str(roundi(v))
