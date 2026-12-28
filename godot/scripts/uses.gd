class_name Uses
extends RefCounted
## What each plot is used for (v1.29): homes, shops, workshops. Rules only: this file draws
## nothing and knows nothing about the scene. Content and numbers are in data/uses.json.
##
## The player chooses; every other house is a home. Upper floors are always homes.

static var cfg := {}
static var choices := []         # the player's own choices (v1.33): {"at": Vector2 (middle of the front), "use": String}
static var piazza_touch := Callable()   # O1: (house) -> does it touch a piazza or piazzetta? Set by the field, which knows the piazzas
static var refused := 0          # how many of those choices could not be kept at the last assign


static func ready() -> void:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/uses.json"))


## Give every house a "use" (the ground floor of its front) and "uses" (one entry per floor).
## `houses` are the plots from plots.gd.
## A house may carry "front_rise": how much the lane climbs along its front (0 on flat ground).
## Returns counts for the status line.
static func assign(houses: Array) -> Dictionary:
	ready()
	var out := {"home": 0, "shop": 0, "workshop": 0, "fishing": 0, "households": 0}
	for h in houses:
		h["use"] = "home"
	# the player's own choices (v1.33). A choice belongs to the house whose
	# front is nearest to where it was made; if the lanes change and no house is there any
	# more, or the house can no longer take the use, the choice rests until one can.
	refused = 0
	out["chosen"] = 0
	for c in choices:
		var h = house_near(houses, c.at)
		if h == null or (can(h, c.use) != "" and not Trades.planted(c.use)):      # (K7: a grower whose terrace is gone stays one, and stands idle)
			refused += 1
			continue
		h.use = c.use
		out.chosen += 1
	for h in houses:
		var floors: int = h.get("floors", 1)
		var uses := []
		for f in floors:
			uses.append(h.use if f == 0 else "home")
		h["uses"] = uses
		if h.kind == "annex":
			continue
		out[h.use] = int(out.get(h.use, 0)) + 1
		out.households += (floors if h.use == "home" else floors - 1) * int(cfg.homes_per_floor)
	return out


## The house (not an added piece) whose front is nearest to `at`, within choice_reach metres.
static func house_near(houses: Array, at: Vector2):
	ready()
	var best = null
	var best_d: float = cfg.choice_reach
	for h in houses:
		if h.kind == "annex":
			continue
		var d := (h.m as Vector2).distance_to(at)
		if d < best_d:
			best_d = d
			best = h
	return best


## Can this house take this use? "" if it can, otherwise the reason in plain words.
static func can(h: Dictionary, use: String) -> String:
	ready()
	if use == "home":
		return ""
	Trades.ready()
	if Trades.cfg.trades.has(use):                           # a trade (v1.59): the land decides, not the house front
		return Trades.can(use, float(h.get("shore", INF)), h.get("near", {}))
	var R: Dictionary = cfg[use]
	if bool(R.get("needs_piazza", false)) and piazza_touch.is_valid() and not bool(piazza_touch.call(h)):   # O1: an osteria house
		return str(R.why)
	if float(h.w) < float(R.min_front):
		return "its front is too narrow for a %s (%.1f m, needs %.1f m)" % [use, float(h.w), float(R.min_front)]
	if float(h.get("front_rise", 0.0)) > float(R.max_front_rise):
		return "the lane climbs too much along its front for a %s" % use
	return ""


## The function brush (A4): every house within `radius` of `at` (or under it) takes `use`, if
## it can. Returns {"set": houses changed, "skipped": houses that cannot take it,
## "why": the first reason met}. Houses that already have the use are left alone.
static func brush(houses: Array, at: Vector2, radius: float, use: String) -> Dictionary:
	var out := {"set": 0, "skipped": 0, "why": ""}
	for h in houses:
		if h.kind == "annex":
			continue
		if (h.m as Vector2).distance_to(at) > radius and not Plots._inside(h.poly, at):
			continue
		if str(h.get("use", "home")) == use:
			continue
		var why := choose(houses, h, use)
		if why != "":
			out.skipped += 1
			if out.why == "":
				out.why = why
			continue
		h.use = use
		out.set += 1
	return out


## The player picks a use for a house (v1.33). Returns "" if done, otherwise why not.
static func choose(houses: Array, h: Dictionary, use: String) -> String:
	var why := can(h, use)
	if why != "":
		return why
	for i in range(choices.size() - 1, -1, -1):
		if house_near(houses, choices[i].at) == h:
			choices.remove_at(i)
	choices.append({"at": h.m, "use": use})
	LastActs.did("function: " + use, h.m)                          # FR1
	return ""
