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
static var homes := {}               # plot id -> how many families live there
static var waiting := 0              # families who lost their house and have no place yet
static var room := 0                 # free places on approved plots after the last settle
static var arrived := 0              # families that have ever come
static var origins := []             # T2: the wells of towns founded later; a plot's cost is its distance to the nearest of these or the first town's start
static var blocked := Callable()     # T2: (plot) -> true if nobody may settle there yet (it lies by a town still being founded)
static var colours := true           # trade colours (v1.59): the function sets the wall colour


static func ready() -> void:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/play.json"))


## A new game: nobody lives anywhere and nothing is approved.
static func reset() -> void:
	approved = []
	homes = {}
	waiting = 0
	room = 0
	arrived = 0


## A name for a plot that stays the same while the lanes do: where the middle of its front is.
static func plot_id(h: Dictionary) -> String:
	return "%.1f,%.1f" % [(h.m as Vector2).x, (h.m as Vector2).y]


static func is_approved(h: Dictionary) -> bool:
	for a in approved:
		if Plots._inside(h.poly, a):
			return true
	return false


static func families() -> int:
	var n := 0
	for id in homes:
		n += int(homes[id])
	return n


## The brush: approve (or take back) every plot whose middle is within `radius` of `at`, or that
## `at` lies in. Added pieces follow their house and are skipped here. A plot with a family in
## it cannot be taken back. Returns how many plots changed.
static func brush(planned: Array, at: Vector2, radius: float, add: bool) -> int:
	var n := 0
	for h in planned:
		if h.kind == "annex":
			continue
		if (h.c as Vector2).distance_to(at) > radius and not Plots._inside(h.poly, at):
			continue
		if add:
			if not is_approved(h):
				approved.append(h.c)
				n += 1
		elif is_approved(h) and not homes.has(plot_id(h)):
			for i in range(approved.size() - 1, -1, -1):
				if Plots._inside(h.poly, approved[i]):
					approved.remove_at(i)
			n += 1
	return n


## Who lives where now. `planned`: the plots that may be built on. `origin`: where the town
## began (new families settle near it first, as in growth.gd, with its numbers). `cap`
## (optional): (plot) -> the most families that plot may hold now. `arrivals`: new families
## coming this time. Families already housed stay put; waiting and new ones take the cheapest
## free places on approved plots; those who find none wait. Returns what Growth.apply returns:
## {"houses": the plots built (copies, with "floors" as built and "families"), "empty": the rest}.
static func settle(planned: Array, origin: Vector2, cap := Callable(), arrivals := 0) -> Dictionary:
	ready()
	Growth.ready()
	var by_id := {}
	for i in planned.size():
		if planned[i].kind != "annex":
			by_id[plot_id(planned[i])] = i
	for id in homes.keys():                                  # a plot that has gone: its families wait
		if not by_id.has(id):
			waiting += int(homes[id])
			homes.erase(id)
	var slots := []
	var rng := RandomNumberGenerator.new()
	for i in planned.size():
		var h: Dictionary = planned[i]
		if h.kind == "annex" or not is_approved(h) or (blocked.is_valid() and bool(blocked.call(h))):
			continue
		rng.seed = int(h.seed) * 31 + 7
		var near := (h.m as Vector2).distance_to(origin)
		for o in origins:
			near = minf(near, (h.m as Vector2).distance_to(o))
		var cost := near + float(Growth.cfg.jitter) * rng.randf()
		var most := maxi(1, int(h.floors) - 1)
		if cap.is_valid():
			most = mini(most, maxi(1, int(cap.call(h))))
		for f in range(int(homes.get(plot_id(h), 0)), most):
			slots.append([cost + f * float(Growth.cfg.spread), i])
	slots.sort_custom(func(a, b): return a[0] < b[0])
	arrived += arrivals
	waiting += arrivals
	var k := 0
	while waiting > 0 and k < slots.size():
		var id := plot_id(planned[slots[k][1]])
		homes[id] = int(homes.get(id, 0)) + 1
		waiting -= 1
		k += 1
	room = slots.size() - k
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
