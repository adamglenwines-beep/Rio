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


## O11 step 7: how many men a dockhouse has of its own that lifts `most` units a day.
static func dock_men(most: int) -> int:
	ready()
	return ceili(float(most) / maxf(1.0, float(cfg.dockhouse.get("man_lifts", 12))))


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
	var calm := float(tally.get("calm", 1.0))                   # W1: calm water: the crane and the hands load faster
	if dock:
		if tally.is_empty():
			return n
		if not tally.has("crane"):                              # X1: the dockhouse's crane loads some itself, every day
			tally["crane"] = int(floor(float(crane(level)) * calm))
		var k := mini(n, int(tally.crane))
		tally.crane = int(tally.crane) - k
		return k + Carrying.move(tally, n - k, good, float(cfg.dock_effort) / calm)
	var m := mini(n, int(floor(float(cfg.beach_most) * calm)))  # beached: porters wade out with small loads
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
## Carts plan D3: `way` (see land_way / with_change; {} = as before) gives the way a cart can take and a
## changeover at a store house: carts first, then mules, then porters, as inside a town.
static func overland(n: int, good: String, tally: Dictionary, effort: float, way := {}) -> int:
	ready()
	if not way.is_empty() and roads_on:
		effort = float(way.effort)
	if n <= 0 or is_inf(effort):
		return 0
	if tally.is_empty():
		return mini(n, int(cfg.land_free_most))
	if way.is_empty() or not roads_on:
		return Carrying.move(tally, n, good, effort)
	var legs: Array = way.get("legs", [])
	if legs.size() == 2:                                        # D2: one carrier to the store house, another on from it
		var n1 := Carrying.move(tally, n, good, float(legs[0].effort), [], float(legs[0].cart) if not is_inf(float(legs[0].cart)) else -1.0)
		return Carrying.move(tally, n1, good, float(legs[1].effort), [], float(legs[1].cart) if not is_inf(float(legs[1].cart)) else -1.0)
	return Carrying.move(tally, n, good, effort, [], float(way.get("cart", INF)))


## Carts plan D3: land routes follow the drawn lanes and cart roads (haul.json "roads").
static var roads_on: bool:
	get:
		ready()
		return bool(cfg.get("roads", {}).get("on", false))
	set(v):
		ready()
		cfg.roads.on = v


## Carts plan D3: the way by land from a to b: along the lanes of `hh` (set_lanes already called with every
## lane of the island) where they help, over open ground (the grid of land_map, at the rough rate) where
## there is none, or both. {"effort": the least effort (INF = the sea lies between), "cart": the effort of
## the way a cart can take, all on lanes with no steps (INF = none), "road": the least effort keeping to the
## lanes (INF = they do not join the two ends), "open": the least effort over open ground alone}.
static func land_way(a: Vector2, b: Vector2, height: Callable, hh: Households) -> Dictionary:
	ready()
	var cell := float(cfg.cell)
	var rough := float(cfg.rough)
	var ya := maxf(float(height.call(a.x, a.y)), 0.0)
	var yb := maxf(float(height.call(b.x, b.y)), 0.0)
	var open := land_effort(a, b, height)
	var out := {"effort": open, "cart": INF, "road": INF, "open": open}
	if hh == null or hh._p.is_empty():
		return out
	var end := [{"kind": "_end", "at": b, "y": yb}]
	var hk_a := hh.hooks(a, ya)
	out.road = Households.over(hh.effort_map(["_end"], end), hk_a)
	out.cart = Households.over(hh.effort_map(["_end"], end, float(Carrying.cfg.cart_grade)), hk_a, float(Carrying.cfg.cart_grade))
	out.effort = minf(open, float(out.road))
	if a.distance_to(b) <= cell:
		return out
	# both together: the grid's cells and the lanes' points in one search; a lane point is stepped on to
	# from the cell it lies in, at the rough rate
	var hk_b := {}
	for h in hh.hooks(b, yb):
		hk_b[int(h[0])] = float(h[1])
	var in_cell := {}
	for i in hh._p.size():
		var c := Vector2i(roundi((hh._p[i].x - a.x) / cell), roundi((hh._p[i].y - a.y) / cell))
		if not in_cell.has(c):
			in_cell[c] = PackedInt32Array()
		in_cell[c].append(i)
	if not hh._kept.has("gaps"):                                # (kept with this road map: another one has other points) a break in a road: from each lane's end straight to the nearest point of every other network near it
		var gaps := {}
		var reach := float(cfg.roads.get("gap_most", 60.0))
		for i in hh._p.size():
			if (hh._nb[i][0] as PackedInt32Array).size() != 1:
				continue
			var near := {}
			for j in hh._p.size():
				if hh._net[j] == hh._net[i]:
					continue
				var dj := hh._p[i].distance_to(hh._p[j])
				if dj <= reach and (not near.has(hh._net[j]) or dj < float(near[hh._net[j]][1])):
					near[hh._net[j]] = [j, dj]
			for nt in near:
				var j: int = near[nt][0]
				var dry := true
				for s in range(1, int(float(near[nt][1]) / 4.0) + 1):
					var q := hh._p[i].lerp(hh._p[j], float(s) * 4.0 / maxf(float(near[nt][1]), 0.01))
					dry = dry and float(height.call(q.x, q.y)) >= 0.0
				if dry:
					var e := Households.effort(hh._p[i], hh._y[i], hh._p[j], hh._y[j], rough)
					for pr in [[i, j], [j, i]]:
						if not gaps.has(pr[0]):
							gaps[pr[0]] = []
						gaps[pr[0]].append([pr[1], e])
		hh._kept["gaps"] = gaps
	var gaps: Dictionary = hh._kept.gaps
	var hs := {}
	var h_at := func(c: Vector2i) -> float:
		if not hs.has(c):
			hs[c] = float(height.call(a.x + c.x * cell, a.y + c.y * cell))
		return hs[c]
	var goal := Vector2i(roundi((b.x - a.x) / cell), roundi((b.y - a.y) / cell))
	var most := int(float(cfg.land_reach) / cell)
	var dc := {Vector2i.ZERO: 0.0}                              # cells
	var dl := {}                                                # lane points
	var heap := [[0.0, 0, Vector2i.ZERO]]                       # [effort, lane point or -1... , cell]: second = 0 a cell, 1 a lane point
	for h in hk_a:
		dl[int(h[0])] = float(h[1])
		Households._push(heap, [float(h[1]), 1, int(h[0])])
	var best := float(out.effort)
	while not heap.is_empty():
		var top: Array = Households._pop(heap)
		var d := float(top[0])
		if d >= best:
			break
		if int(top[1]) == 1:
			var i := int(top[2])
			if d > float(dl.get(i, INF)):
				continue
			if hk_b.has(i):
				best = minf(best, d + float(hk_b[i]))
			var nb: PackedInt32Array = hh._nb[i][0]
			var ne: PackedFloat32Array = hh._nb[i][1]
			for k in nb.size():
				var nd := d + ne[k]
				if nd < float(dl.get(nb[k], INF)):
					dl[nb[k]] = nd
					Households._push(heap, [nd, 1, nb[k]])
			for gp in gaps.get(i, []):
				var ng := d + float(gp[1])
				if ng < float(dl.get(int(gp[0]), INF)):
					dl[int(gp[0])] = ng
					Households._push(heap, [ng, 1, int(gp[0])])
			var c := Vector2i(roundi((hh._p[i].x - a.x) / cell), roundi((hh._p[i].y - a.y) / cell))
			var yc: float = h_at.call(c)
			if yc >= 0.0 and absi(c.x) <= most and absi(c.y) <= most:
				var nd2 := d + Households.effort(hh._p[i], hh._y[i], a + Vector2(c) * cell, yc, rough)
				if nd2 < float(dc.get(c, INF)):
					dc[c] = nd2
					Households._push(heap, [nd2, 0, c])
			continue
		var c: Vector2i = top[2]
		if d > float(dc.get(c, INF)):
			continue
		if c == goal:
			best = minf(best, d)
			continue
		var yc: float = maxf(h_at.call(c), 0.0)
		for i in in_cell.get(c, PackedInt32Array()):
			var nd := d + Households.effort(a + Vector2(c) * cell, yc, hh._p[i], hh._y[i], rough)
			if nd < float(dl.get(i, INF)):
				dl[i] = nd
				Households._push(heap, [nd, 1, i])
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
				if is_cliff_step(a + Vector2(c) * cell, a + Vector2(n) * cell, yc, maxf(yn, 0.0), height):   # N2: no way over a cliff
					continue
				var nd := d + Households.effort(Vector2(c) * cell, yc, Vector2(n) * cell, maxf(yn, 0.0), rough)
				if nd < float(dc.get(n, INF)):
					dc[n] = nd
					Households._push(heap, [nd, 0, n])
	out.effort = best
	return out


## Carts plan D3 (with D2): the way with a changeover at a store house, if that is how a cart gets to carry.
## `straight` = land_way(a, b); `via` = [{"name", "first": land_way(a, store), "then": land_way(store, b)}].
## Used only when no cart can go all the way: the store whose two legs are least effort, one of them a cart's,
## and no more than roads.change_most times the straight way. Returns `straight`, with "legs" and "at" added.
static func with_change(straight: Dictionary, via: Array) -> Dictionary:
	ready()
	var out := straight.duplicate()
	if not is_inf(float(straight.cart)) or not Carrying.cfg.get("changeover", {}).get("on", true):
		return out
	var best := float(straight.effort) * float(cfg.roads.change_most)
	for v in via:
		var f: Dictionary = v.first
		var t: Dictionary = v.then
		if is_inf(float(f.cart)) and is_inf(float(t.cart)):
			continue
		var e1 := float(f.cart) if not is_inf(float(f.cart)) else float(f.effort)
		var e2 := float(t.cart) if not is_inf(float(t.cart)) else float(t.effort)
		if e1 + e2 <= best:
			best = e1 + e2
			out["legs"] = [{"effort": e1, "cart": float(f.cart)}, {"effort": e2, "cart": float(t.cart)}]
			out["at"] = str(v.name)
			out["effort"] = e1 + e2
	return out


## N2 (v1.210): is the step from p to q (heights yp, yq) over a cliff? It is when the step itself rises or
## falls more than cliff_grade metres a metre, or when the ground at its middle or its end is that steep
## (the slope of the ground itself over 2 m, as the Roads tool measures a cliff). cliff_grade 0 = never.
static func is_cliff_step(p: Vector2, q: Vector2, yp: float, yq: float, height: Callable) -> bool:
	var cliff := float(cfg.get("cliff_grade", 0.0))
	if cliff <= 0.0:
		return false
	if absf(yq - yp) > cliff * p.distance_to(q):
		return true
	for at in [q, (p + q) * 0.5, p.lerp(q, 0.25), p.lerp(q, 0.75)]:
		var gx := (float(height.call(at.x + 1.0, at.y)) - float(height.call(at.x - 1.0, at.y))) * 0.5
		var gz := (float(height.call(at.x, at.y + 1.0)) - float(height.call(at.x, at.y - 1.0))) * 0.5
		if Vector2(gx, gz).length() > cliff:
			return true
	return false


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
	var cliff := float(cfg.get("cliff_grade", 0.0))            # N2: a step steeper than this (rise over run) is a cliff; 0 = no such rule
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
				if cliff > 0.0 and is_cliff_step(a + Vector2(c) * cell, a + Vector2(n) * cell, yc, maxf(yn, 0.0), height):   # N2: no way over a cliff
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
## Carts plan D3: with `way` given (land_way / with_change) and `carts` (the sending town has a cart) the
## load goes by cart where the way lets one through: "who" says so, and "parts" has a line for each leg.
static func by_land(units: int, good: String, effort: float, mules: bool, way := {}, carts := false) -> Dictionary:
	ready()
	if not way.is_empty() and roads_on:
		effort = float(way.effort)
	if is_inf(effort):
		return {"can": false}
	if not way.is_empty() and roads_on and carts:
		var legs: Array = way.get("legs", [{"effort": effort, "cart": float(way.cart)}])
		if legs.any(func(l): return not is_inf(float(l.cart))):
			var cost := 0.0
			var hours_all := 0.0
			var parts := []
			var trips_most := 0
			for l in legs:
				var cart: bool = not is_inf(float(l.cart))
				var p := float(cfg.cart_pack) if cart else (float(cfg.mule_pack) if mules else float(cfg.porter_pack))
				var tr := maxi(1, int(ceil(float(units) * Carrying.weight(good) / p - 0.0001)))
				var hr := (float(l.cart) if cart else float(l.effort)) / float(cfg.walk_per_hour)
				cost += float(tr) * hr
				hours_all += hr
				trips_most = maxi(trips_most, tr)
				parts.append({"who": "cart" if cart else ("mule" if mules else "porter"), "trips": tr, "hours": hr})
			var who := "cart"
			if parts.size() == 2:
				who = "%s to %s, then %s" % [str(parts[0].who), str(way.get("at", "the store house")), str(parts[1].who)]
			return {"can": true, "hours": hours_all, "trips": int(parts[0].trips) if parts.size() == 1 else trips_most, "who": who, "cost": cost, "parts": parts}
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
		if (land.get("parts", []) as Array).size() == 2:          # D3: a changeover at a store house
			var P: Array = land.parts
			t = "By land: %s, %d %s trip%s to %s, then %d %s trip%s." % [_time(float(land.hours)), int(P[0].trips), str(P[0].who), "" if int(P[0].trips) == 1 else "s", str(land.who).get_slice(" to ", 1).get_slice(", then", 0), int(P[1].trips), str(P[1].who), "" if int(P[1].trips) == 1 else "s"]
		else:
			t = "By land: %s, %d %s trip%s." % [_time(float(land.hours)), int(land.trips), str(land.who), "" if int(land.trips) == 1 else "s"]
	else:
		t = "By land: no way (the sea lies between)."
	if not bool(sea.get("can", true)):                          # X1
		return t + " By sea: not until both towns have a dock (stone and timber are not landed on a beach)."
	t += " By sea: %s, %d boat trip%s." % [str(sea.get("there", _time(float(sea.hours)))), int(sea.trips), "" if int(sea.trips) == 1 else "s"]
	var c := cheaper(land, sea)
	if bool(land.get("can", false)):
		t += " About the same." if c == "" else " Cheaper by %s (%s carrier-hours against %s)." % [c, _n(float(land.cost if c == "land" else sea.cost)), _n(float(sea.cost if c == "land" else land.cost))]
	return t


static func _n(v: float) -> String:
	return ("%.1f" % v) if v < 10.0 else str(roundi(v))
