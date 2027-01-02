class_name Chart
extends RefCounted
## X3: the unexplored sea chart. Rules only; numbers and the account in data/chart.json. Which
## islands a boat of the player's has reached ("known"), and the exploring boats at sea.
##   An exploring trip: {"id", "from": town id, "isle": island name, "boat": kind, "secs": how long the way
##   out takes, and the way home again (N34, sea_speed.gd), "gone": how long it has been away; both in seconds of the game's clock,
##   "a": Vector2 dock, "b": Vector2 off the island, "path": the course (optional)}
## EXPLORE1, round 2: a boat steered by him (helm.gd) has isle "" and "own"; "plan": the course as he drew it ("path" ends where she must stop: nothing may tell of that before); "says": how long the whole
## trip would take by that plan. "start", "head", "swings": how she begins a course that she got while she was under way.
## EXPLORE1: a trip with "back" sails home another way than it came: "back": that way, from the dock to where it turns, and "secs_back"; "wait": seconds it lies there before. "round": it sails round an island
## until that is charted (UnknownSea.look_from -> charts), then it turns for home where it is (field.turn_home).
## N37: a route's boat whose route is given up while it is at sea sails home as such a trip, too: isle "", "home": the route's number.

static var cfg := {}
static var seen := {}                 # island name -> true
static var trips: Array = []
static var version := 0               # goes up whenever an island becomes known (for the drawing)
static var found := []                # EXPLORE1: islands of which a boat has just seen enough to chart them; news() tells of them
static var beasts := 0                # CHART3: the game's own number for the monsters of the sea chart (0 = none given yet: the chart gives one when it is made)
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
	found = []
	Finds.reset()
	beasts = 0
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


## EXPLORE1: nearly all of its coast has been seen from his boats: it is charted, and told with the next news.
static func charts(isle: String) -> void:
	if see(isle):
		found.append(isle)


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


## N37: a boat of this town is at `path`'s end and sails home along it, the way it came; it is the town's again when it is there. turns = it has to
## swing round first. Returns the trip.
static func call_home(from: int, boat: String, path: PackedVector2Array, turns: bool, whose: int) -> Dictionary:
	var t := send(from, "", boat, SeaSpeed.seconds(boat, SeaLanes.length(path)), path[0], path[-1], path)
	t["home"] = whose
	t.gone = float(t.secs) + (0.0 if turns else float(SeaSpeed.cfg.explore.turn))
	return t


## Why a town cannot send this boat to chart this island, or "". `has` = boats of that kind
## the town owns (-1 = boats are free), `purse` = its coin, `dock` = it has a dock.
static func cannot(isle: String, boat: String, has: int, purse: int, dock: bool) -> String:
	ready()
	if known(isle):
		return "%s is already charted." % isle.capitalize()
	if going(isle):
		return "A boat is already on its way there."
	return cannot_sail(boat, has, purse, dock)


## The same for a boat that he steers himself.
static func cannot_sail(boat: String, has: int, purse: int, dock: bool) -> String:
	ready()
	if not dock:
		return "An exploring boat sails from a dock."
	if has == 0:
		return "The town has no %s." % boat
	if purse < int(cfg.provisions):
		return "Provisions for the trip cost %d coin." % int(cfg.provisions)
	return ""


## Send a boat. `secs` = how long it needs to get there. Returns the trip.
static func send(from: int, isle: String, boat: String, secs: float, a: Vector2, b: Vector2, path := PackedVector2Array()) -> Dictionary:
	ready()
	var t := {"id": _next, "from": from, "isle": isle, "boat": boat, "secs": secs, "gone": 0.0, "a": a, "b": b}
	if path.size() >= 2:
		t["path"] = path
	_next += 1
	trips.append(t)
	return t


## The whole trip: out, round, and home.
static func whole(t: Dictionary) -> float:
	SeaSpeed.ready()
	if t.has("lies"):                                          # LH1: it lies off the harbour until first light
		return float(t.lies.go) + float(t.lies.takes)
	return turns(t) + float(t.get("secs_back", t.secs))


## The same as far as it may be told: a boat steered by him may have to stop sooner than he thinks.
static func told_whole(t: Dictionary) -> float:
	return float(t.says) if t.has("says") and float(t.gone) < float(t.secs) else whole(t)


## So long after it sailed it has gone round and begins its way home.
static func turns(t: Dictionary) -> float:
	SeaSpeed.ready()
	return float(t.secs) + float(t.get("wait", 0.0)) + float(SeaSpeed.cfg.explore.turn)


## Its way home, from its dock to where it turns. (For most boats the way they came.)
static func way_home(t: Dictionary) -> PackedVector2Array:
	return t.get("back", t.get("path", PackedVector2Array([t.a, t.b])))


## The course it is on now: its way out or, when it has turned, its way home from its dock on (LH1: only as far as where it lies off).
static func course(t: Dictionary) -> PackedVector2Array:
	if float(t.gone) <= turns(t):
		return t.get("path", PackedVector2Array([t.a, t.b]))
	return t.lies.way if t.has("lies") else way_home(t)


## So many seconds go by for every boat away. True when one of them has reached its island or is home.
static func go(seconds: float) -> bool:
	var news := not found.is_empty()
	for t in trips:
		if t.has("rough"):                                     # ROUGH1: it waits in its harbour for a calmer sea
			continue
		t.gone = float(t.gone) + seconds
		news = news or float(t.gone) >= whole(t) or (float(t.gone) >= float(t.secs) and str(t.isle) != "" and not seen.has(str(t.isle)))
	return news


## What has happened by now: {"charted": [island names], "home": [trips that are home: they leave the list]}.
static func news() -> Dictionary:
	var charted := found
	found = []
	for t in trips:
		if float(t.gone) >= float(t.secs) and str(t.isle) != "" and see(str(t.isle)):
			charted.append(str(t.isle))
	var home := trips.filter(func(t): return float(t.gone) >= whole(t))
	trips = trips.filter(func(t): return float(t.gone) < whole(t))
	return {"charted": charted, "home": home}


## SAIL1: how the way of such a boat ends (SailPace.ends), at home and at its other end. back: on its way home. It goes round at the island with its sail up; one that lies off its
## harbour until first light takes it in there; one that was called home sets it if it lay at a berth.
static func legs(t: Dictionary, course: PackedVector2Array, back: bool) -> Vector2:
	if t.has("start") and not back:                            # EXPLORE1: it was under way when it got its new course
		return Vector2(float(t.start), SailPace.REST)
	return SailPace.ends(course, "lane" if t.has("berth") and not (back and t.has("lies")) else 0.0, 0.0 if bool(t.get("tied", false)) else SailPace.REST)


## Where an exploring boat is, `more` seconds after the rules last looked: out along its course (it casts off
## `waits` seconds after it was sent, and is there at its hour all the same), round, and back.
## {"at", "heading", "back": it is on its way home}
static func at(t: Dictionary, more := 0.0, course := PackedVector2Array(), waits := 0.0, ends := {}, way_in := PackedVector2Array(), ends_in := {}) -> Dictionary:
	var off := LieOff.at(t, float(t.gone) + more, way_in, ends_in)   # LH1
	if not off.is_empty():
		return off
	SeaSpeed.ready()
	var secs := maxf(0.001, float(t.secs))
	var turn := float(SeaSpeed.cfg.explore.turn)
	var off_home := turns(t)                                    # (EXPLORE1: it may lie there for a while first)
	var home := float(t.lies.reach) - off_home if t.has("lies") else float(t.get("secs_back", secs))   # (LH1: its way home ends where it lies off)
	var s := float(t.gone) + more
	var round_ := smoothstep(0.0, 1.0, (s - off_home + turn) / maxf(0.001, turn))
	var p: PackedVector2Array = course if course.size() >= 2 else ((t.lies.way if t.has("lies") else way_home(t)) if s > off_home else t.get("path", PackedVector2Array([t.a, t.b])))
	var long := SeaLanes.length(p)
	var e := legs(t, p, s > off_home)                           # SAIL1
	var u := SailPace.gone((s - waits) / maxf(0.001, secs - waits), SeaSpeed.gather(secs), secs - waits, long, str(t.boat), e)
	if s > secs:
		u = 1.0 - SailPace.behind(ends, (s - off_home) / maxf(0.001, home), SeaSpeed.gather(home), home, long, str(t.boat), SailPace.turned(e))
	var w := SeaLanes.along(p, u)
	var head := (w.heading as Vector2).rotated(PI * round_)
	if t.has("back") and s > secs and s <= off_home:            # (it swings from its way out onto its way home, which begins another way)
		head = Vector2.from_angle(lerp_angle((SeaLanes.along(t.path, 1.0).heading as Vector2).angle(), (-(SeaLanes.along(way_home(t), 1.0).heading as Vector2)).angle(), round_))
	if t.has("head") and s < float(t.swings):                   # (and swings onto it)
		head = Vector2.from_angle(lerp_angle(float(t.head), head.angle(), smoothstep(0.0, 1.0, s / float(t.swings))))
	return {"at": w.at, "heading": head, "back": s > off_home, "t": u}
