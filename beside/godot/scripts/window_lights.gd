class_name WindowLights
extends RefCounted
## V11 (26 Dec 2026): which room lies behind a window, and when its lamp is lit and put out. Rules only, no drawing (that is scripts/window_rooms.gd).
## Numbers: data/window_lights.json. Every choice comes from the house's seed and the window's place in it, never from the clock or from chance.

static var cfg := {}


static func ready() -> void:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/window_lights.json"))


## A number from 0 to 1 that is always the same for the same words.
static func pick(words: Array) -> float:
	return float(hash(words) & 0xffffff) / 16777216.0


## The hour the family on this floor goes to bed. house: {seed, use, wealth, families}.
static func bedtime(house: Dictionary, floor: int) -> float:
	ready()
	var B: Dictionary = cfg.bed
	var fam := floor % maxi(1, int(house.get("families", 1)))      # (several families in one house: each keeps its own hours)
	var s := int(house.get("seed", 1))
	if int(pick([s, fam, "owl"]) * float(B.owl_one_in)) == 0:
		return float(B.owl) + pick([s, fam, "owl2"]) * 0.4
	var r := (pick([s, fam, "bed"]) + pick([s, fam, "bed2"])) * 0.5
	var out := lerpf(float(B.from), float(B.to), r)
	if str(cfg.uses.get(str(house.get("use", "home")), "")) == "fisher":
		out -= float(B.fisher_earlier)
	return out


## The room behind a window. floor 0 is the ground floor.
static func room(house: Dictionary, floor: int, at: Array) -> String:
	ready()
	var use := str(house.get("use", "home"))
	if floor == 0 and cfg.uses.has(use) and use != "about":
		return str(cfg.uses[use])
	var H: Dictionary = cfg.homes.get(str(house.get("wealth", "middle")), cfg.homes.middle)
	var L: Array = H.ground if floor == 0 else (H.first if floor == 1 else H.above)
	return str(L[int(pick([int(house.get("seed", 1)), at, "room"]) * L.size())])


## Which of its two pictures a room has (K8): the same for all windows of that room on one floor. The second is the better furnished one of a bedroom or a
## parlour, so how often it comes depends on how well off the family is ("second" in the data).
static func look(house: Dictionary, what: String, floor: int) -> int:
	ready()
	var share: Dictionary = cfg.rooms[what].second
	return 1 if pick([int(house.get("seed", 1)), floor, what, "look"]) < float(share.get(str(house.get("wealth", "middle")), 0.5)) else 0


## Everything about one window. house: {seed, use, wealth, families, lived}; window: {wall, floor, u (metres along the wall), kind (the kit's word)}.
## Back: room, look (which of its two pictures), on and off (evening hours, past midnight above 24), up and out (the morning; up = 99: not), curtain (0 to 3), seed (0 to 1), lamp (how
## bright). on = 99: never lit.
static func plan(house: Dictionary, window: Dictionary) -> Dictionary:
	ready()
	var s := int(house.get("seed", 1))
	var floor := int(window.get("floor", 0))
	var at := [int(window.get("wall", 0)), floor, int(round(float(window.get("u", 0.0)) * 10.0))]
	var what := room(house, floor, at)
	var main := bool(window.get("main", false))                    # the window of the room they live in
	if main and what == "bedroom":
		what = "kitchen"                                           # (a home with no open window on the ground floor: they live upstairs)
	var wealth := str(house.get("wealth", "middle"))
	var lamp: float = float((cfg.look.lamp as Dictionary).get(wealth, 0.9)) if what != "osteria" else 1.1
	var out := {"room": what, "look": look(house, what, floor), "on": 99.0, "off": 100.0, "up": 99.0, "out": 100.0, "curtain": 0, "seed": pick([s, at, "seed"]), "lamp": lamp}
	var open := str(window.get("kind", "window")) in ["window", "window_small", "balcony"]     # (a pane over a door or a shop front has no curtain)
	if open and what != "osteria":
		out.curtain = _curtain(what, pick([s, at, "curtain"]))
	if not bool(house.get("lived", true)):
		return out
	if what == "osteria":
		out.on = float(cfg.osteria.lit) + pick([s, at, "on"]) * 0.3
		out.off = float(cfg.osteria.out) + pick([s, at, "off"]) * 0.15
		return out
	# never lit: some windows, but not the room the family lives in, which is lit in every home (its first window on that floor stands for it)
	if pick([s, at, "never"]) < float(cfg.never.get(wealth, 0.3)) and not main:
		return out
	var R: Dictionary = cfg.rooms[what]
	var beds: Dictionary = window.get("beds", {})                  # (worked out once for all windows of a floor, when the house is told as a whole)
	if not beds.has(floor):
		beds[floor] = bedtime(house, floor)
	var bed: float = beds[floor]
	var loose := float(R.loose)
	out.on = lerpf(float(cfg.dusk.from), float(cfg.dusk.to), pick([s, at, "on"]))
	if float(R.first) > 0.0:
		out.on = maxf(out.on, bed - float(R.first) + (pick([s, at, "first"]) * 2.0 - 1.0) * loose)
	out.off = maxf(out.on + 0.4, bed + float(R.last) + (pick([s, at, "off"]) * 2.0 - 1.0) * loose)
	var M: Dictionary = cfg.morning
	if what == "fisher" or (what == "kitchen" and pick([s, floor, "early"]) < float(M.kitchens)):
		out.up = float(M.fisher_up if what == "fisher" else M.up) + (pick([s, at, "up"]) * 2.0 - 1.0) * float(M.loose)
		out.out = float(M.out) + (pick([s, at, "out"]) * 2.0 - 1.0) * 0.2
	return out


static func _curtain(what: String, r: float) -> int:
	var L: Array = cfg.curtains.get(what, [100, 0, 0, 0])
	var sum := 0.0
	for i in L.size():
		sum += float(L[i]) / 100.0
		if r < sum:
			return i
	return 0


## How far a window is lit at this hour of the day (0 to 24): 0 dark, 1 full. shaders/window_rooms.gdshader works it out the same way.
static func lit(p: Dictionary, hour: float) -> float:
	ready()
	return lit_at(Vector4(p.on, p.off, p.up, p.out), hour)


## The same from the four hours alone: lit at, out at; in the morning lit at, out at.
static func lit_at(e: Vector4, hour: float) -> float:
	var soft := float(cfg.soft_hours.value)
	var h := hour + (24.0 if hour < 12.0 else 0.0)
	var eve := smoothstep(e.x, e.x + soft, h) * (1.0 - smoothstep(e.y, e.y + soft, h))
	var morn := smoothstep(e.z, e.z + soft, hour) * (1.0 - smoothstep(e.w, e.w + soft, hour))
	return maxf(eve, morn)
