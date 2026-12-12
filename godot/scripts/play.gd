class_name Play
extends RefCounted
## The first playable's own rules (v1.58 on): which plots the player has approved, who lives
## where, and when the next family comes. Rules only: this file draws nothing and knows nothing
## about the scene. Numbers are in data/play.json. The brief is claude/playable-plan.md.
##
## With play on, a house is built only on a plot the player has approved, and only when a
## family arrives to live in it. Families stay where they settled: approving another plot later
## moves nobody. A family whose plot disappears (its lane was deleted, something was placed on
## it) waits and takes the next free place.

static var cfg := {}
static var on := false               # the game rules; off = the test field as before
static var approved := []            # spots (Vector2) the player approved: a plot is approved when one lies in it
static var approved_town := []       # F1: for each of those spots, the town (id) the plot was approved for; it never changes
static var homes := {}               # plot id -> how many families live there
static var home_town := {}           # F1: plot id -> the town its families belong to
static var waiting_by := {}          # F1: town id -> families who lost their house and have no place yet
static var room_by := {}             # F1: town id -> free places on that town's approved plots after the last settle
static var arrived := 0              # families that have ever come
static var origins := {}             # F1: town id -> where that town fills from (its well); a town not listed fills from the first town's start
static var waiting: int:             # all towns together
	get:
		var n := 0
		for t in waiting_by:
			n += int(waiting_by[t])
		return n
	set(v): waiting_by = {0: v}
static var room: int:
	get:
		var n := 0
		for t in room_by:
			n += int(room_by[t])
		return n
	set(v): room_by = {0: v}
static var blocked := Callable()     # T2: (plot) -> true if nobody may settle there yet (it lies by a town still being founded)
static var colours := true           # trade colours (v1.59): the function sets the wall colour


static func ready() -> void:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/play.json"))


## A new game: nobody lives anywhere and nothing is approved.
static func reset() -> void:
	approved = []
	approved_town = []
	homes = {}
	home_town = {}
	waiting_by = {}
	room_by = {}
	origins = {}
	stone_of = {}
	roof_of = {}
	arrived = 0


## A name for a plot that stays the same while the lanes do: where the middle of its front is.
static func plot_id(h: Dictionary) -> String:
	return "%.1f,%.1f" % [(h.m as Vector2).x, (h.m as Vector2).y]


static func is_approved(h: Dictionary) -> bool:
	for a in approved:
		if Plots._inside(h.poly, a):
			return true
	return false


## The town (id) a plot was approved for; 0 if it is not approved or nothing was recorded.
static func plot_town(h: Dictionary) -> int:
	for i in approved.size():
		if Plots._inside(h.poly, approved[i]):
			return int(approved_town[i]) if i < approved_town.size() else 0
	return 0


## What a home for one more family costs the town in stored goods (G7): {} while the town has
## fewer than home_cost.free_families (the first settlers build with what they find).
static func home_cost(n_families: int) -> Dictionary:
	ready()
	var C: Dictionary = cfg.home_cost
	if not bool(C.on) or n_families < int(C.free_families):
		return {}
	return C.goods


## Why the town cannot build that home, or "" if it can. `stock`: the town's stored goods.
static func home_short(cost: Dictionary, stock: Dictionary) -> String:
	var lacks := PackedStringArray()
	for g in cost:
		if int(stock.get(g, 0)) < int(cost[g]):
			lacks.append("%d %s (the town has %d)" % [int(cost[g]), g, int(stock.get(g, 0))])
	return "" if lacks.is_empty() else "a home needs " + " and ".join(lacks)


static var roof_of := {}         # M2: {plot id: "slate" or "tile"}, decided the day the house is built
static var stone_of := {}        # M1: {plot id: the origin of the stone its house is built of}


## Are a home's materials in the stock?
static func can_pay_goods(cost: Dictionary, stock: Dictionary) -> bool:
	for g in cost:
		if int(stock.get(g, 0)) < int(cost[g]):
			return false
	return true


## Take a home's materials out of the stock. False (and nothing taken) if they are not there.
static func pay_goods(cost: Dictionary, stock: Dictionary) -> bool:
	for g in cost:
		if int(stock.get(g, 0)) < int(cost[g]):
			return false
	for g in cost:
		stock[g] = int(stock[g]) - int(cost[g])
	return true


## How fast a house goes up, as a share of the plain speed (G7): the materials are carried to
## the site by families with no job. With carriers_wanted of them it is the plain speed; with
## fewer it is slower, never under no_carrier_speed (the family carries for itself).
static func carry_speed(jobless: int) -> float:
	ready()
	var C: Dictionary = cfg.home_cost
	if not bool(C.on):
		return 1.0
	return clampf(float(jobless) / maxf(1.0, float(C.carriers_wanted)), float(C.no_carrier_speed), 1.0)


## Take one plot's approval back (F3: a building placed on it with the player's say-so).
static func unapprove(h: Dictionary) -> void:
	for i in range(approved.size() - 1, -1, -1):
		if Plots._inside(h.poly, approved[i]):
			approved.remove_at(i)
			if i < approved_town.size():
				approved_town.remove_at(i)


## Families housed: in every town, or (tid >= 0) in one.
static func families(tid := -1) -> int:
	var n := 0
	for id in homes:
		if tid < 0 or int(home_town.get(id, 0)) == tid:
			n += int(homes[id])
	return n


## The brush: approve (or take back) every plot whose middle is within `radius` of `at`, or that
## `at` lies in. Added pieces follow their house and are skipped here. A plot with a family in
## it cannot be taken back. Returns how many plots changed.
## F1: `town_for` (optional): (plot) -> the town it is approved for; without it, town 0.
static func brush(planned: Array, at: Vector2, radius: float, add: bool, town_for := Callable()) -> int:
	var n := 0
	for h in planned:
		if h.kind == "annex":
			continue
		if (h.c as Vector2).distance_to(at) > radius and not Plots._inside(h.poly, at):
			continue
		if add:
			if not is_approved(h):
				approved.append(h.c)
				approved_town.append(int(town_for.call(h)) if town_for.is_valid() else 0)
				n += 1
		elif is_approved(h) and not homes.has(plot_id(h)):
			for i in range(approved.size() - 1, -1, -1):
				if Plots._inside(h.poly, approved[i]):
					approved.remove_at(i)
					if i < approved_town.size():
						approved_town.remove_at(i)
			n += 1
	return n


## Who lives where now. `planned`: the plots that may be built on. `origin`: where the first
## town began (new families settle near it first, as in growth.gd, with its numbers). `cap`
## (optional): (plot) -> the most families that plot may hold now. `arrivals`: new families
## coming this time: a number (they come to town 0) or {town id: families} (F1). Families
## already housed stay put; waiting and new ones take the cheapest free places on their own
## town's approved plots; those who find none wait. Returns what Growth.apply returns:
## {"houses": the plots built (copies, with "floors" as built, "families" and "town"), "empty": the rest}.
static func settle(planned: Array, origin: Vector2, cap := Callable(), arrivals = 0) -> Dictionary:
	ready()
	Growth.ready()
	var by_id := {}
	for i in planned.size():
		if planned[i].kind != "annex":
			by_id[plot_id(planned[i])] = i
	for id in homes.keys():                                  # a plot that has gone: its families wait
		if not by_id.has(id):
			var t0 := int(home_town.get(id, 0))
			waiting_by[t0] = int(waiting_by.get(t0, 0)) + int(homes[id])
			homes.erase(id)
			home_town.erase(id)
	var slots := {}                                          # town id -> [[cost, plot]]
	var rng := RandomNumberGenerator.new()
	for i in planned.size():
		var h: Dictionary = planned[i]
		if h.kind == "annex" or not is_approved(h) or (blocked.is_valid() and bool(blocked.call(h))):
			continue
		rng.seed = int(h.seed) * 31 + 7
		var t := plot_town(h)
		var from: Vector2 = origins.get(t, origin)
		var cost := (h.m as Vector2).distance_to(from) + float(Growth.cfg.jitter) * rng.randf()
		var most := maxi(1, int(h.floors) - 1)
		if cap.is_valid():
			most = maxi(1, int(cap.call(h))) if bool(cfg.levels_show.get("level_is_storeys", false)) else mini(most, maxi(1, int(cap.call(h))))   # H1: a level N house holds N families, whatever height the plan drew
		if not slots.has(t):
			slots[t] = []
		for f in range(int(homes.get(plot_id(h), 0)), most):
			slots[t].append([cost + f * float(Growth.cfg.spread), i])
	var coming: Dictionary = arrivals if arrivals is Dictionary else {0: int(arrivals)}
	for t in coming:
		arrived += int(coming[t])
		waiting_by[t] = int(waiting_by.get(t, 0)) + int(coming[t])
	room_by = {}
	for t in slots:
		var list: Array = slots[t]
		list.sort_custom(func(a, b): return a[0] < b[0])
		var k := 0
		while int(waiting_by.get(t, 0)) > 0 and k < list.size():
			var id := plot_id(planned[list[k][1]])
			homes[id] = int(homes.get(id, 0)) + 1
			home_town[id] = t
			waiting_by[t] = int(waiting_by[t]) - 1
			k += 1
		room_by[t] = list.size() - k
	var houses := []
	var empty := []
	var place := {}
	for i in planned.size():
		var h: Dictionary = planned[i]
		if h.kind == "annex":
			continue
		var n := int(homes.get(plot_id(h), 0))
		if n <= 0:
			empty.append(h)
			continue
		var c: Dictionary = h.duplicate(true)
		c["families"] = n
		c["town"] = int(home_town.get(plot_id(h), 0))
		c["floors"] = 1 + n
		c["key"] = "%sg%d" % [h.key, c.floors]
		place[i] = houses.size()
		houses.append(c)
	for h in planned:                                        # added pieces follow their house
		if h.kind != "annex":
			continue
		if not h.has("owner") or not place.has(int(h.owner)):
			empty.append(h)
			continue
		var c: Dictionary = h.duplicate(true)
		c["owner"] = place[int(h.owner)]
		c["floors"] = mini(int(h.floors), int(houses[c.owner].floors))
		c["key"] = "%sg%d" % [h.key, c.floors]
		houses.append(c)
	return {"houses": houses, "empty": empty}


## How fast families come, as a multiple of the plain pace: the first few come at the plain
## pace whatever the town is like; after that the pace follows how well the families already
## there have their needs met (`wealth`, 0 to 1). 0 = nobody comes.
static func arrival_rate(n_families: int, wealth: float) -> float:
	ready()
	var A: Dictionary = cfg.arrivals
	if n_families < int(A.first_families):
		return 1.0
	if wealth < float(A.stop_below) - 0.00001:
		return 0.0
	return lerpf(float(A.rate_no_needs), float(A.rate_all_needs), clampf(wealth, 0.0, 1.0))


## Seconds until the next family at this speed setting (0 = nobody is coming).
static func arrival_seconds(n_families: int, wealth: float, speed: String) -> float:
	ready()
	var rate := arrival_rate(n_families, wealth) * float(cfg.arrivals.speeds.get(speed, 1.0))
	if rate <= 0.0:
		return 0.0
	return float(cfg.arrivals.seconds) / rate
