class_name RealCarry
## Real carrying run (claude/real-carrying-plan.md). One switch for the run; numbers in data/real_carry.json.
## RC1: one walking speed for what is seen and what is counted, and a 12 minute day. Rather than a second set of
## rules, apply() writes this file's numbers into the existing clock (coin.json day), New time (time.json, which it
## switches on: walking per real second) and the drawn movers (movers.json), and remembers what they were, so the
## switch off gives v1.297 back.

static var cfg := {}
static var on := false                 # until the game sets it up (ready(), called from main): the rule tests of the older rules run without it
static var night_looks_only := false
static var _was := {}


static func ready() -> void:
	if not cfg.is_empty():
		return
	cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/real_carry.json"))
	on = bool(cfg.get("on", true))
	night_looks_only = bool(cfg.get("night_looks_only", {}).get("on", false))
	var ua := OS.get_cmdline_user_args()
	if "--norealcarry" in ua:
		on = false
	if "--nightlooks" in ua:
		night_looks_only = true


## Put the run's numbers into the clock, New time and the movers (or give the old ones back).
static func apply() -> void:
	ready()
	Coin.ready()
	NewTime.ready()
	Movers.ready()
	Trades.ready()
	LiveFish.ready()
	Routes.ready()
	Voyages.ready()
	Outposts.ready()
	if _was.is_empty():
		_was = {"every": float(Coin.cfg.rent.every_seconds), "day": (Coin.cfg.day as Dictionary).duplicate(),
			"nt_on": NewTime.on, "nt_speed": (NewTime.cfg.get("speed", {}) as Dictionary).duplicate(),
			"mv_speed": (Movers.cfg.get("speed", {}) as Dictionary).duplicate(),
			"mv_hours": {"water_hours": Movers.cfg.water_hours, "seller_out": Movers.cfg.seller_out, "seller_back": Movers.cfg.seller_back, "carry_hours": Movers.cfg.carry_hours},
			"mv_trip": (Movers.cfg.get("per_trip", {}) as Dictionary).duplicate(),
			"nb": (Trades.cfg.night_boats as Dictionary).duplicate(),
			"loads": (LiveFish.cfg.loads as Dictionary).duplicate(),
			"holds": [_holds(Routes.cfg.boats), _holds(Voyages.cfg.boats), _holds(Outposts.cfg.boats)]}
	if not on:
		Coin.cfg.rent.every_seconds = _was.every
		Coin.cfg.day = (_was.day as Dictionary).duplicate()
		NewTime.on = bool(_was.nt_on)
		NewTime.cfg["speed"] = (_was.nt_speed as Dictionary).duplicate()
		Movers.cfg["speed"] = (_was.mv_speed as Dictionary).duplicate()
		Trades.cfg.night_boats = (_was.nb as Dictionary).duplicate()
		for k in _was.mv_hours:
			Movers.cfg[k] = _was.mv_hours[k]
		Movers.cfg["per_trip"] = (_was.mv_trip as Dictionary).duplicate()
		LiveFish.cfg.loads = (_was.loads as Dictionary).duplicate()
		_set_holds(Routes.cfg.boats, _was.holds[0])
		_set_holds(Voyages.cfg.boats, _was.holds[1])
		_set_holds(Outposts.cfg.boats, _was.holds[2])
		return
	var D: Dictionary = cfg.day
	Coin.cfg.rent.every_seconds = float(D.seconds)
	for k in ["dawn_hour", "dusk_hour", "night_from"]:
		Coin.cfg.day[k] = float(D[k])
	var S: Dictionary = cfg.speed
	NewTime.on = true
	NewTime.cfg["speed"] = {"person": float(S.person), "child": float(S.person), "mule": float(S.mule), "cart": float(S.cart)}
	Movers.cfg["speed"] = {"people": float(S.person), "mule": float(S.mule), "cart": float(S.cart)}
	var LD: Dictionary = cfg.loads                             # RC2: loads for one trip
	LiveFish.cfg.loads = {"child": int(LD.child), "person": int(LD.person), "mule": int(LD.mule), "cart": int(LD.cart)}
	for k in ["water_hours", "seller_out", "seller_back", "carry_hours"]:   # the other people's hours, for the new dusk
		Movers.cfg[k] = (cfg.others_night if night_looks_only else cfg.others)[k]
	Movers.cfg["per_trip"] = {"people": int(LD.person), "mule": int(LD.mule), "cart": int(LD.cart)}   # the acted-out runs of the other goods too
	var BH: Dictionary = cfg.boats                             # RC2: one hold for every kind of boat trip
	var hh := {}
	for b in BH:
		if b != "about":
			hh[b] = int(BH[b])
	for t in [Routes.cfg.boats, Voyages.cfg.boats, Outposts.cfg.boats]:
		_set_holds(t, hh)
	for k in ["from", "span", "lit_from", "lit_to"]:          # the anchovy boats leave halfway through the night
		Trades.cfg.night_boats[k] = float(cfg.fish.anchovy_boats[k])


## Metres a real second for a walker of this kind (person, child, mule, cart).
static func speed(who: String) -> float:
	ready()
	return float(cfg.speed.get("person" if who in ["child", "people"] else who, cfg.speed.person))


## The switch pressed in mid-game: the clock keeps its hour (it counts seconds, and the day changes length), and a speed
## only the long day has goes back to x4.
static func turn(to: bool) -> void:
	apply()
	var hour := NewTime.hour_at(Coin.clock)
	on = to
	apply()
	Coin.clock = clampf(NewTime.real_at(hour), 0.0, float(Coin.cfg.rent.every_seconds) - 0.5)
	if not on and Growth.speed == "fastest":
		Growth.speed = "fast"
	LiveFish.look_again()


## RC1: the season's words for a sunrise counted from 1 ("Spring, week 2").
static func season_words(day: int) -> String:
	ready()
	var Z: Dictionary = cfg.seasons
	var per := maxi(1, int(Z.per_season))
	var d0 := maxi(0, day - 1)
	var names: Array = Z.names
	return str(Z.words) % [str(names[(d0 / per) % names.size()]), d0 % per + 1]


## RC1: the written table: a walk of `metres` takes this many real seconds, and this many clock hours if it starts at `hour`.
static func walk_table(metres: float, hour: float) -> Dictionary:
	var secs := metres / speed("person")
	return {"metres": metres, "real_s": secs, "rule_hours": NewTime.trip_hours(metres, "person", hour), "clock_hours": NewTime.hour_at(NewTime.real_at(hour) + secs) - hour}


static func _holds(boats: Dictionary) -> Dictionary:
	var o := {}
	for b in boats:
		if boats[b] is Dictionary and (boats[b] as Dictionary).has("hold"):
			o[b] = int(boats[b].hold)
	return o


static func _set_holds(boats: Dictionary, h: Dictionary) -> void:
	for b in h:
		if boats.has(b) and boats[b] is Dictionary:
			boats[b]["hold"] = int(h[b])


## RC2: how many of a good fit in a boat's hold: stone takes 2 spaces "due to weight" (live_fish.json space), every
## other good 1. With Real carrying off the hold counts every good as 1, as before.
static func hold_for(hold: int, good: String) -> int:
	if not on:                                                # (before ready(): only the game itself switches it on)
		return hold
	LiveFish.ready()
	var sp := maxi(1, int(LiveFish.cfg.space.get(good, LiveFish.cfg.space.get("default", 1))))
	return hold / sp


## RC2: the spaces one unit of a good takes in a boat (1 with Real carrying off).
static func space_of(good: String) -> int:
	if not on:                                                # (before ready(): only the game itself switches it on)
		return 1
	LiveFish.ready()
	return maxi(1, int(LiveFish.cfg.space.get(good, LiveFish.cfg.space.get("default", 1))))


## RC6: how much longer to wait for the next family, so that as many come each sunrise as before the day was made
## longer (3.4 times). The first play.json first_families come at the old quick pace, so a new game does not open with minutes of nobody.
static func arrival_wait(n_families: int) -> float:
	if not on or _was.is_empty() or n_families < int(Play.cfg.arrivals.first_families):
		return 1.0
	return float(cfg.day.seconds) / maxf(1.0, float(_was.every))
