class_name Growth
extends RefCounted
## Growth over time (v1.34): the town is built family by family instead of all at once.
## Rules only: this file draws nothing and knows nothing about the scene. Numbers are in
## data/growth.json.
##
## The plan (plots.gd) says where plots are and how tall each may become. Here it is decided
## which of them are built yet and how many floors each has, from one number: how many
## families have arrived. The same number always gives the same town.

static var cfg := {}
static var on := false           # off = every plot is built to its full height, as before
static var families := 0         # how many families have arrived
static var speed := "slow"       # paused / slow / fast
static var room := 0             # how many families the whole plan has room for
static var settled := 0          # how many have a home (families, or room if that is less)


static func ready() -> void:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/growth.json"))


## Seconds between families at the current speed (0 = paused).
static func interval() -> float:
	ready()
	return float(cfg.speeds.get(speed, 0.0))


## `planned`: every plot of the plan. `origin`: where the town began. Returns
## {"houses": the plots built so far (copies, each with "floors" as built and "families"),
##  "empty": the plots not built yet (the plan's own entries, untouched)}.
## `cap` (optional): (plot) -> the most families that plot may hold now (household levels, v1.54).
static func apply(planned: Array, origin: Vector2, cap := Callable()) -> Dictionary:
	ready()
	var slots := []
	var rng := RandomNumberGenerator.new()
	for i in planned.size():
		var h: Dictionary = planned[i]
		if h.kind == "annex":
			continue
		rng.seed = int(h.seed) * 31 + 7
		var cost := (h.m as Vector2).distance_to(origin) + float(cfg.jitter) * rng.randf()
		var most := maxi(1, int(h.floors) - 1)
		if cap.is_valid():
			most = mini(most, maxi(1, int(cap.call(h))))
		for f in most:
			slots.append([cost + f * float(cfg.spread), i])
	slots.sort_custom(func(a, b): return a[0] < b[0])
	room = slots.size()
	settled = mini(families, room)
	var taken := {}
	for k in settled:
		taken[slots[k][1]] = taken.get(slots[k][1], 0) + 1
	var houses := []
	var empty := []
	var place := {}
	for i in planned.size():
		var h: Dictionary = planned[i]
		if h.kind == "annex":
			continue
		if not taken.has(i):
			empty.append(h)
			continue
		var c: Dictionary = h.duplicate(true)
		c["families"] = taken[i]
		c["floors"] = 1 + int(taken[i])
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
