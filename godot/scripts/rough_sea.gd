class_name RoughSea
extends RefCounted
## ROUGH1 (31 Dec 2026): the days with a rough sea, and which boats wait for its end. Rules only: nothing here draws. Numbers: data/rough_sea.json. How calm a spot is: calm.gd.
## Which days: worked out from the game's own number and the season, so nothing has to be remembered and loading changes nothing. A day begins at dawn, and so does its sea.
## A rough day closes every berth where the water is not calm. Boats that would tie up there lie off the harbour (lie_off.gd: the second reason beside the dark), boats that would leave stay (holds).

static var cfg := {}
static var number := 0                      # this game's own number: kept in the save
static var asked := {}                      # day -> true: made rough with the button in Test tools
static var turning := 0                     # 1 while a day is ending: the new one has begun, but Records.today still says the old one (field_daily.gd)
static var version := 0                     # goes up when a day is made rough by hand: boats plan their evening anew


static func ready() -> void:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/rough_sea.json"))


## A new game: a number of its own (--seanumber=<n>: that one, for scripted games).
static func reset() -> void:
	number = absi(hash([Time.get_unix_time_from_system(), Time.get_ticks_usec()])) % 1000000
	for a in OS.get_cmdline_user_args():
		if a == "--freshstart":                                 # (the scripted game: the same days every time, so that two runs can be compared)
			number = 0
		if a.begins_with("--seanumber="):
			number = int(a.trim_prefix("--seanumber="))
	asked = {}
	turning = 0
	version += 1


static func to_save() -> Dictionary:
	return {"number": number, "asked": asked.keys()}


static func from_save(d) -> void:
	number = int(d.get("number", 0)) if d is Dictionary else 0
	asked = {}
	for k in (d.get("asked", []) if d is Dictionary else []):
		asked[int(k)] = true
	turning = 0
	version += 1


# ------------------------------------------------------------------ which days

## The day it is, also while one ends and the next begins.
static func day() -> int:
	return Records.today + turning


## Is the sea rough on this day (as the top bar counts: Records.today)?
static func rough(d: int) -> bool:
	if asked.has(d):
		return true
	return by_season(d)


## The same without the button.
static func by_season(d: int) -> bool:
	ready()
	if d <= int(cfg.first_free) or not RealCarry.on or not GameStart.rough_sea():   # (without Real carrying there are no seasons)
		return false
	RealCarry.ready()
	var Z: Dictionary = RealCarry.cfg.seasons
	var per := maxi(1, int(Z.per_season))
	var names: Array = Z.names
	var n := (d - 1) / per
	var every := int(cfg.seasons.get(str(names[n % names.size()]), 0))
	if every <= 0 or (n / names.size() + _pick([number, n % names.size()], every)) % every != 0:
		return false
	return (d - 1) % per == (1 + _pick([number, n], per - 1) if per > 1 else 0)


static func _pick(what: Array, of: int) -> int:
	return absi(hash(what)) % maxi(1, of)


## Is it to be seen? Rough today, or tomorrow and it is past noon. "" / "tomorrow" / "today". phase = how much of today is over.
static func seen(phase: float) -> String:
	ready()
	if rough(day()):
		return "today"
	return "tomorrow" if rough(day() + 1) and (phase > float(Coin.cfg.day.night_from) or Coin.hour(phase) >= float(cfg.seen_from)) else ""


## How rough the sea looks now, 0 to 1: it gets up in the night before, and goes down in the first hours after (sea.gd draws it).
static func storm(phase: float) -> float:
	var d := day()
	if rough(d):
		return 1.0
	var night := float(Coin.cfg.day.night_from)
	var up := smoothstep(night, 1.0, phase) if phase > night and rough(d + 1) else 0.0
	return maxf(up, 1.0 - smoothstep(0.0, 0.12, phase) if phase < 0.12 and rough(d - 1) else 0.0)


## The button in Test tools.
static func tomorrow() -> void:
	asked[day() + 1] = true
	version += 1


# ------------------------------------------------------------------ who waits

## Is this berth closed on day d? tid: the town, where the spot is not known (its first dock); neither: open water.
static func closed(f, d: int, at: Vector2, tid := -1) -> bool:
	if not rough(d) or f.land != "island":
		return false
	return (f.town_calm(tid) if tid >= 0 else "open") != "calm" if is_inf(at.x) else f.calm_at(at) != "calm"


## Is it closed now?
static func holds(f, at: Vector2, tid := -1) -> bool:
	return closed(f, day(), at, tid)


## The first moment from `when` on (in days from today's dawn, as in lie_off.gd) at which a boat may tie up there.
static func opens(when: float, f, tid: int, at: Vector2) -> float:
	var t := when
	while closed(f, day() + int(floorf(t)), at, tid):
		t = floorf(t) + 1.0
	return t


## Does everybody who lives by the sea stay home today?
static func home_today() -> bool:
	return PlotField.land == "island" and rough(day())


## The day's plan of a town (field_live.gd, when it is ready): what the sea would have given is not caught. The landings stay, as if they were over, so that what still lies there from yesterday is carried.
static func calls_off(plan: Dictionary) -> void:
	if not home_today():
		return
	for L in plan.get("landings", []):
		if str(L.get("good", "fish")) in cfg.stay_home:
			L["n"] = 0
			L["landed"] = true
			L["rough"] = true
			if L.has("men"):
				L["men"] = []


## Does this fishing boat stay home? One that fishes at night goes by the day it would come home on, a little after dawn.
static func boat_home(night: bool, phase: float) -> bool:
	return PlotField.land == "island" and rough(day() + (1 if night and phase > 0.4 else 0))


## The routes whose boats stay in today: {id: true}.
static func routes(f) -> Dictionary:
	var out := {}
	if not rough(day()):
		return out
	for r in Routes.list:
		if not Routes.is_land(r) and route_waits(f, r, f._route_course(r)):
			out[int(r.id)] = true
	return out


static func route_waits(f, r: Dictionary, course: PackedVector2Array) -> bool:
	return holds(f, course[0]) or holds(f, course[-1]) if course.size() >= 2 else holds(f, Vector2.INF, int(r.from))


## At every step of the rules: founding boats and exploring ones that waited for this set out.
static func look(f) -> void:
	for t in Chart.trips:
		if t.has("rough") and not holds(f, t.a, int(t.from)):
			t.erase("rough")
			LieOff.plan_trip(f, t, Coin.clock)
	for v in Voyages.list:
		if v.has("rough") and not holds(f, v.a, int(v.from)):
			for o in fleet(v):
				o.erase("rough")
			f.founding_sails(v)


## The boats that sail with this one, itself too.
static func fleet(v: Dictionary) -> Array:
	return Voyages.list.filter(func(o): return is_same(o, v) or v.has("fleet") and int(o.get("fleet", 0)) == int(v.fleet))
