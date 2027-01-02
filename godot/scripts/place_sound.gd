class_name PlaceSound
extends RefCounted
## SOUND1 (29 Dec 2026, Claude's own project with Adam's yes; what it wants to be: claude/sound-of-the-place.md): what there is to be heard where one looks. Rules only: no player, no node; it reads the
## town and changes nothing. Who plays it: place_player.gd. Numbers: data/place_sound.json.
##
## look() does one small part each time, so that no picture has to wait for it (the parts: PARTS). What it finds:
##   level   {"cove", "open", "far", "wind", "cicadas", "crickets", "people": 0 to 1}: the sounds that go on, how strong
##   spots   [{"key", "kind": stone / wood / hooves / gulls / shore_gulls, "at": Vector3, "near": 0 to 1}]: the sounds of a place, the nearest first (of each part)
##   bell    {"file", "at", "near", "first"} once, when it rings; whoever plays it takes it away (take_bell)
## People, mules and boats are counted from the rules (LiveFish, Movers' trips), never from who is drawn.

const PARTS := ["sea", "air", "trees", "work", "people", "mules", "boats", "bell", "shore"]
const Steps := preload("res://scripts/step_works.gd")

static var cfg := {}
static var known := {}                 # the churches there were when this town was first looked at, and those that have rung: spot -> true
static var fresh := true               # a new or a loaded game: whatever stands now has rung before

var field                              # the town (PlotField; a test brings its own)
var ear := Vector3.ZERO
var at := Vector3.ZERO                 # the spot in the middle of the view
var level := {}
var spots := []
var bell := {}
var us := 0                            # microseconds of the last part (for the timing)
var _part := 0
var _by := {}                          # "work" / "mules" / "boats" -> the spots of that part
var _open := {}                        # square of coast -> how open it is (0 to 1)
var _shore := Vector2.ZERO             # the nearest shore, waiting for the part "shore"
var _woods := {}                       # square -> how many trees
var _woods_of := -1                    # for how many groups of trees that was counted
var _houses := {}                      # house id -> where it stands
var _houses_of := -1
var _was_t := {}                       # a house going up -> [how far it was, how often it has not gone on since]
var _hour := -1.0
var _ways := {}


static func ready() -> void:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/place_sound.json"))


## A new game, or another one loaded.
static func forget() -> void:
	known = {}
	fresh = true


func _init(f = null) -> void:
	ready()
	field = f


## How strong something is at d metres: all of it up to `near`, half at twice that, nothing from `reach` on.
static func near(d: float, C: Dictionary) -> float:
	var n := float(C.near)
	return n / maxf(n, d) * (1.0 - smoothstep(float(C.reach) * 0.55, float(C.reach), d))


static func season() -> String:
	RealCarry.ready()
	var Z: Dictionary = RealCarry.cfg.seasons
	return str(Z.names[(maxi(0, Records.today - 1) / maxi(1, int(Z.per_season))) % (Z.names as Array).size()])


## 0 to 1: how much of a sound of the hours there is (`from` and `to` may pass midnight: 20.5 to 29.5).
static func hours(C: Dictionary, h: float) -> float:
	var x := h + 24.0 if h < float(C.from) - float(C.soft) else h
	return clampf(minf(x - float(C.from), float(C.to) - x) / float(C.soft) + 0.5, 0.0, 1.0)


## One look: where the camera stands and what is in the middle of its view.
func look(middle: Vector3, cam: Vector3) -> void:
	var t := Time.get_ticks_usec()
	at = middle
	ear = middle.lerp(cam, float(cfg.ear))
	call("_look_" + PARTS[_part])
	_part = (_part + 1) % PARTS.size()
	us = Time.get_ticks_usec() - t


## All parts at once (tests).
func look_round(middle: Vector3, cam: Vector3) -> void:
	for i in PARTS.size() * 2:
		look(middle, cam)


func _put(part: String, list: Array) -> void:
	list.sort_custom(func(a, b): return a.near > b.near)
	_by[part] = list.slice(0, int(cfg[{"work": "work", "mules": "hooves", "boats": "gulls"}[part]].get("most", 1)))
	_all_spots()


func _all_spots() -> void:
	spots = _by.get("work", []) + _by.get("mules", []) + _by.get("boats", []) + _by.get("shore", [])


func _night(C: Dictionary) -> float:
	var h: float = field.day_hour()
	return db_to_linear(float(C.night_db)) if h < 6.5 or h > 19.5 else 1.0


# ---------------------------------------------------------------- what goes on

## The nearest shore: near it small waves on stones or the open sea; from high up one soft breath of it.
func _look_sea() -> void:
	var C: Dictionary = cfg.sea
	var p := Vector2(ear.x, ear.z)
	var c := Island.coast(p.x, p.y)
	var h := maxf(0.0, ear.y)
	var n := _night(C)
	var s := near(Vector2(c, h).length(), C) if c > -900.0 and not UnknownSea.hides(p) else 0.0      # (FOG1: no surf where nobody knows of a shore)
	_shore = p + Island.seaward(p.x, p.y) * c
	var o: float = _open.get(Vector2i((_shore / float(C.cell)).floor()), level.get("_o", 0.5))
	level["_o"] = o
	level["cove"] = s * n * cos(o * PI * 0.5)
	level["open"] = s * n * sin(o * PI * 0.5)
	var F: Array = C.far
	var hi := smoothstep(float(F[0]), float(F[1]), h) * minf(1.0, 2.0 * float(F[1]) / maxf(1.0, h))
	level["far"] = hi * n * (1.0 - smoothstep(0.0, float(C.land), maxf(0.0, c)))
	_look_shore_gulls(c > -900.0 and not UnknownSea.hides(p))


## DEMO-SOUNDS1 (2 Jan 2027, Adam: "Add the sound of seagulls"): gulls now and then over the nearest shore by day, with no boat landing. One spot, a few
## metres over that shore: heard well from close by and low, faintly from high up or inland, not at all at night (data: shore_gulls).
func _look_shore_gulls(known: bool) -> void:
	var C: Dictionary = cfg.shore_gulls
	var out := []
	var day := hours(C, field.day_hour()) if bool(C.on) and known and not season() in C.none else 0.0
	if day > 0.0:
		_spot(out, "shore", "shore_gulls", _shore, C, float(C.high))
		for s in out:
			s.near *= day
	_by["shore"] = out
	_all_spots()


## How open the shore is there that is nearest: how far the sea is free, all round. Each square of the coast once.
func _look_shore() -> void:
	var C: Dictionary = cfg.sea
	var key := Vector2i((_shore / float(C.cell)).floor())
	if _open.has(key):
		return
	if _open.size() > 600:
		_open = {}
	var from := _shore + Island.seaward(_shore.x, _shore.y) * 7.0
	var far := float(C.out)
	var sum := 0.0
	for k in int(C.rays):
		var d := Vector2.from_angle(TAU * k / int(C.rays))
		var s := 0.0
		for i in 24:
			var q := from + d * s
			var c := Island.coast(q.x, q.y)
			if c > -0.5 and s > 0.0 or s >= far:
				break
			s += clampf(-c, 4.0, 60.0)
		sum += minf(s, far) / far
	_open[key] = smoothstep(float(C.open[0]), float(C.open[1]), sum / int(C.rays))


## The wind of the heights, and the insects of the season and the hour.
func _look_air() -> void:
	var C: Dictionary = cfg.wind
	var ground := maxf(0.0, at.y)
	var w := maxf(smoothstep(float(C.rise[0]), float(C.rise[1]), ear.y), smoothstep(float(C.hill[0]), float(C.hill[1]), ground) * float(C.low))
	var t := Time.get_ticks_msec() / 1000.0 / float(C.drift_s) * TAU
	level["wind"] = w * _night(C) * lerpf(float(C.drift), 1.0, 0.5 + 0.3 * sin(t) + 0.2 * sin(t * 2.7 + 1.0))
	var s := season()
	var h := fposmod(DayLength.light(field.day_hour()), 24.0)     # (the insects go by the sun: WINTER1)
	var over := maxf(0.0, ear.y - ground)
	var K: Dictionary = cfg.crickets
	level["crickets"] = float(K.seasons.get(s, 0.0)) * hours(K, h) * (1.0 - smoothstep(float(K.high[0]), float(K.high[1]), over)) * smoothstep(-15.0, 10.0, Island.coast(at.x, at.z))
	var I: Dictionary = cfg.cicadas
	var i := float(I.seasons.get(s, 0.0)) * hours(I, h) * (1.0 - smoothstep(float(I.high[0]), float(I.high[1]), over))
	level["cicadas"] = i * _trees_near() if i > 0.0 else 0.0


const WOOD := 24.0                     # metres of a square in which the trees are counted

func _trees_near() -> float:
	var r := float(cfg.cicadas.round)
	var k := int(ceil(r / WOOD))
	var m := Vector2i((Vector2(at.x, at.z) / WOOD).floor())
	var n := 0.0
	for x in range(-k, k + 1):
		for z in range(-k, k + 1):
			var c: int = _woods.get(m + Vector2i(x, z), 0)
			if c > 0:
				n += c * clampf(1.4 - Vector2(x, z).length() * WOOD / r, 0.0, 1.0)
	return clampf(n / float(cfg.cicadas.trees), 0.0, 1.0)


## Where trees stand: one group of them each time, until all are counted.
func _look_trees() -> void:
	if field.trees == null:
		return
	var all: Array = field.trees._batches
	if _woods_of < 0 or _woods_of > all.size():
		_woods = {}
		_woods_of = 0
	for i in 3:
		if _woods_of >= all.size():
			return
		var b: Dictionary = all[_woods_of]
		_woods_of += 1
		if str(b.kind) in cfg.cicadas.kinds:
			for p: Vector2 in b.at:
				var q := Vector2i((p / WOOD).floor())
				_woods[q] = int(_woods.get(q, 0)) + 1


## Many people together: the nearest piazza, and who is there by the rules.
func _look_people() -> void:
	var C: Dictionary = cfg.people
	level["people"] = 0.0
	level["_n"] = 0
	var best := {}
	var d := float(C.reach)
	for s in field.services:
		if Towns.has_piazza(str(s.kind)) and not s.has("site"):
			var e := ear.distance_to(Vector3(s.at.x, float(s.get("y", 0.0)), s.at.y))
			if e < d:
				d = e
				best = s
	if best.is_empty():
		return
	var n := people_at(best.at)
	level["_n"] = n
	level["_people_at"] = Vector3(best.at.x, float(best.get("y", 0.0)), best.at.y)
	level["people"] = near(d, C) * smoothstep(float(C.few) - 1.0, float(C.many), n)


## How many people are on the piazza round that spot, or almost there: somebody on the way to or from one of its stalls is as far from it as he has seconds left to walk.
func people_at(p: Vector2) -> int:
	var C: Dictionary = cfg.people
	var r := Towns.radius_at(p) + float(C.round)
	var n := 0
	var T: Dictionary = LiveFish.towns.get(Towns.nearest_id(p, field.services), {})
	if not T.is_empty():
		var hour: float = field.live_hour()
		var now := NewTime.real_at(hour)
		var walk := float(C.walk) / maxf(0.1, float(NewTime.cfg.speed.person))
		var in_it := {}                                        # place -> is it on this piazza?
		for list in [T.get("loads", []), T.get("returns", [])]:
			for ld in list:
				if float(ld.left) > hour or float(ld.arrive) < hour - 1.0 or str(ld.who) in ["mule", "cart"]:
					continue
				for end in ["to", "from"]:
					var key := str(ld[end])
					if not (key.begins_with("stall:") or key.begins_with("store:")):
						continue
					if not in_it.has(key):
						var s = field.live_spot(key, T)
						in_it[key] = s != null and (s as Vector2).distance_to(p) <= r
					if in_it[key] and absf(NewTime.real_at(float(ld.arrive if end == "to" else ld.left)) - now) <= walk:
						n += 1
						break
	if field.movers != null:
		var now2 := Coin.clock
		for t in field.movers.trips:
			var e := now2 - float(t.start)
			if e < 0.0 or str(t.kind) != "people" or (t.path[-1] as Vector2).distance_squared_to(p) > r * r:
				continue
			var go := float(t.len) / maxf(0.1, float(t.speed))
			var off := go - e if e < go else e - go - float(t.stay)      # seconds from the far end
			if off * float(t.speed) <= float(C.walk) and e <= go * 2.0 + float(t.stay):
				n += 1
	return n


# ---------------------------------------------------------------- what is at a place

func _spot(out: Array, key: String, kind: String, p: Vector2, C: Dictionary, y := INF) -> void:
	if absf(p.x - ear.x) > float(C.reach) or absf(p.y - ear.z) > float(C.reach):
		return
	var q := Vector3(p.x, y if y != INF else field.cam.ground_h(p.x, p.y) if field.cam != null and field.cam.has_method("ground_h") else 0.0, p.y)
	var s := near(ear.distance_to(q), C)
	if s > 0.0:
		out.append({"key": key, "kind": kind, "at": q, "near": s})


## Houses, stairs, quays that are really being worked on at this moment. (One that waits for its stone is silent.)
func _look_work() -> void:
	var C: Dictionary = cfg.work
	var out := []
	var h: float = field.day_hour()
	if h >= float(C.from) and h <= float(C.to):
		if not BuildingWorks.list.is_empty() or not field.sites.is_empty():
			_know_houses()
		for id in BuildingWorks.list:
			var w: Dictionary = BuildingWorks.list[id]
			if float(w.left) > 0.0 and ((w.get("need", {}) as Dictionary).is_empty() or BuildingWorks.supplied(str(id))) and _houses.has(id):
				_spot(out, "house:" + str(id), "stone" if 1.0 - float(w.left) / maxf(0.001, float(BuildingWorks.cfg.days)) < float(C.wood_from) else "wood", _houses[id], C)
		var t_now := {}
		for s in field.sites:
			var t := float(s.t)
			var was: Array = _was_t.get(s.id, [t - 1.0, 0])
			t_now[s.id] = [t, 0 if t > float(was[0]) else int(was[1]) + 1]      # (looked at four times and no further: it waits for its stone)
			if int(t_now[s.id][1]) < 4 and _houses.has(s.id):
				_spot(out, "site:" + str(s.id), "stone" if t / float(Play.cfg.building.seconds) < float(C.wood_from) else "wood", _houses[s.id], C)
		_was_t = t_now
		for w in Steps.list:
			var p = w.F.get("top", w.F.get("at"))
			if p is Vector2 and Steps.share(w) < 1.0:
				_spot(out, "steps:%d" % int(w.no), "stone", p, C)
		for s in field.services:
			if HarbourSite.is_one(s) or s.has("laying"):
				var L := HarbourSite.laid(s)
				if float(L[4]) < 1.0 and float(L[2]) > 0.0:
					_spot(out, "quay:%s" % str(s.at), "stone", s.at, C)
	_put("work", out)


func _know_houses() -> void:
	var sig: int = field.plots.houses.size() * 1000 + BuildingWorks.version % 1000
	if sig == _houses_of:
		return
	_houses_of = sig
	_houses = {}
	for h in field.plots.houses:
		_houses[PlotField.house_id(h)] = h.m


## Mules on their way.
func _look_mules() -> void:
	var C: Dictionary = cfg.hooves
	var out := []
	var hour: float = field.live_hour()
	var now := NewTime.real_at(hour)
	if ear.y < at.y + float(C.reach):
		for tid in LiveFish.towns:
			var T: Dictionary = LiveFish.towns[tid]
			for list in [T.get("loads", []), T.get("returns", [])]:
				for ld in list:
					if str(ld.who) != "mule" or float(ld.left) > hour or float(ld.arrive) <= hour:
						continue
					var a = field.live_spot(str(ld.from), T)
					var b = field.live_spot(str(ld.to), T)
					if a == null or b == null:
						continue
					var t0 := NewTime.real_at(float(ld.left))
					var u := clampf((now - t0) / maxf(0.001, NewTime.real_at(float(ld.arrive)) - t0), 0.0, 1.0)
					_spot(out, "mule:%s" % str(ld.carrier), "hooves", _along(a, b, u), C)
	_put("mules", out)


## A spot on the way from a to b. The way is asked for only once (the walkers have looked for it already).
func _along(a: Vector2, b: Vector2, u: float) -> Vector2:
	var key := "%s>%s>%s" % [a, b, str(field._live_sig).hash()]
	if not _ways.has(key):
		if _ways.size() > 60:
			_ways = {}
		_ways[key] = field.track_way(a, b)
	var p: PackedVector2Array = _ways[key]
	return BoatRoutes.along(p, u).at if p.size() >= 2 else a.lerp(b, u)


## How long gulls cry before and after a landing (GULL1: gulls_view.gd asks it for who lands fish from the shore).
static func gulls() -> Dictionary:
	ready()
	return cfg.gulls


## Fishing boats that land their fish just now. (GULL1: only fish, not the bread and the lemons that are landings in the rules too.)
func _look_boats() -> void:
	var C: Dictionary = cfg.gulls
	var out := []
	if not season() in C.none:
		var hour: float = field.live_hour()
		for tid in LiveFish.towns:
			for L in LiveFish.towns[tid].get("plan", {}).get("landings", []):
				var t := float(L.get("ashore", L.get("hour", 99.0)))
				if Gulls.fishy(L) and hour >= t - float(C.before) and hour <= t + float(C.after):
					_spot(out, "boat:%s" % str(L.house), "gulls", L.at, C, 6.0)
	_put("boats", out)


## The nearest chapel or church that stands rings at its hours, each time once.
func _look_bell() -> void:
	var C: Dictionary = cfg.bell
	var h: float = field.day_hour()
	var was := _hour
	_hour = h
	var best := {}
	var d := INF
	for s in field.services:
		if C.kinds.has(str(s.kind)) and not s.has("site"):
			var key := str(s.at)
			if fresh:
				known[key] = true
			var q := Vector3(s.at.x, float(s.get("y", 0.0)) + 8.0, s.at.y)
			var e := ear.distance_to(q)
			if not known.has(key):
				e = minf(e, float(C.first_near))               # the first time of a new one: heard from anywhere
			if e < d:
				d = e
				best = {"file": str(C.kinds[str(s.kind)]), "at": q, "near": near(e, C), "first": not known.has(key), "key": key, "town": int(s.get("town", 0))}
	if fresh and not field.services.is_empty():
		fresh = false
	if best.is_empty() or was < 0.0 or GameClock.times() <= 0.0 or GameClock.times() > 1.0:
		return                                                 # (faster than normal nothing is rung; the first time waits for it)
	for x in (C.hours as Array) + ([Feast.bell_hour(int(best.town))] if not Feast.plans.is_empty() else []):   # (FEAST1: once more when the first light is on the water)
		if was < float(x) and h >= float(x) and h - was < 1.5:
			bell = best
			known[best.key] = true


func take_bell() -> Dictionary:
	var b := bell
	bell = {}
	return b
