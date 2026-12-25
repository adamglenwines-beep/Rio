class_name Chart
extends RefCounted
## X3: the unexplored sea chart. Rules only; numbers and the account in data/chart.json. Which
## islands a boat of the player's has reached ("known"), and the exploring boats at sea.
##   An exploring trip: {"id", "from": town id, "isle": island name, "boat": kind, "out": days
##   until it gets there, "back": days until it is home again, "total": days of the whole trip,
##   "a": Vector2 dock, "b": Vector2 off the island, "path": the course (optional)}

static var cfg := {}
static var seen := {}                 # island name -> true
static var trips: Array = []
static var version := 0               # goes up whenever an island becomes known (for the drawing)
static var _next := 1


static func ready() -> void:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/chart.json"))


static var on: bool:
	get:
		ready()
		return bool(cfg.on)
	set(v):
		ready()
		cfg.on = v
		version += 1


## A new game: only the home island is known.
static func reset(home: String) -> void:
	ready()
	seen = {home: true}
	trips = []
	_next = 1
	version += 1


static func known(isle: String) -> bool:
	return not on or seen.has(isle)


## Mark an island known. True if it was not known before.
static func see(isle: String) -> bool:
	if seen.has(isle):
		return false
	seen[isle] = true
	version += 1
	return true


## Is a trip to this island already under way?
static func going(isle: String) -> bool:
	return trips.any(func(t): return str(t.isle) == isle)


## The boats of each kind away exploring from a town: {kind: n}.
static func boats_away(tid: int) -> Dictionary:
	var out := {}
	for t in trips:
		if int(t.from) == tid:
			out[str(t.boat)] = int(out.get(str(t.boat), 0)) + 1
	return out


## Why a town cannot send this boat to chart this island, or "". `has` = boats of that kind
## the town owns (-1 = boats are free), `purse` = its coin, `dock` = it has a dock.
static func cannot(isle: String, boat: String, has: int, purse: int, dock: bool) -> String:
	ready()
	if known(isle):
		return "%s is already charted." % isle.capitalize()
	if going(isle):
		return "A boat is already on its way there."
	if not dock:
		return "An exploring boat sails from a dock."
	if has == 0:
		return "The town has no %s." % boat
	if purse < int(cfg.provisions):
		return "Provisions for the trip cost %d coin." % int(cfg.provisions)
	return ""


## Send a boat. `days_out` = days to get there. Returns the trip.
static func send(from: int, isle: String, boat: String, days_out: int, a: Vector2, b: Vector2, path := PackedVector2Array()) -> Dictionary:
	ready()
	var t := {"id": _next, "from": from, "isle": isle, "boat": boat, "out": maxi(1, days_out), "back": maxi(1, days_out) * 2, "total": maxi(1, days_out) * 2, "a": a, "b": b}
	if path.size() >= 2:
		t["path"] = path
	_next += 1
	trips.append(t)
	return t


## A rent day passes. Returns {"charted": [island names known today], "home": [trips home today]}.
static func day() -> Dictionary:
	var charted := []
	var home := []
	for t in trips:
		t.out = int(t.out) - 1
		t.back = int(t.back) - 1
		if int(t.out) == 0 and see(str(t.isle)):
			charted.append(str(t.isle))
		if int(t.back) <= 0:
			home.append(t)
	trips = trips.filter(func(t): return int(t.back) > 0)
	return {"charted": charted, "home": home}


## Where an exploring boat is (phase 0 dawn to 1 dusk): out along the course, then back.
static func at(t: Dictionary, phase: float) -> Dictionary:
	var done := float(int(t.total) - int(t.back)) + clampf(phase, 0.0, 1.0)
	var half := float(t.total) * 0.5
	var f := clampf(done / maxf(0.5, half), 0.0, 2.0)
	var u := f if f <= 1.0 else 2.0 - f
	var a: Vector2 = t.a
	var b: Vector2 = t.b
	if t.has("path"):
		var w := SeaLanes.along(t.path, u)
		return {"at": w.at, "heading": w.heading if f <= 1.0 else -(w.heading as Vector2)}
	return {"at": a.lerp(b, u), "heading": (b - a).normalized() if f <= 1.0 else (a - b).normalized()}
