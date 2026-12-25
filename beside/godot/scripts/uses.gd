class_name Uses
extends RefCounted
## What each plot is used for (v1.29): homes, shops, workshops. Rules only: this file draws
## nothing and knows nothing about the scene. Content and numbers are in data/uses.json.
##
## First zoning build: uses are chosen automatically from where a plot stands. Shops gather at
## junctions and on lanes that many others join; workshops sit at the edge of the town and by
## dead ends; everything else is homes. Upper floors are always homes.

static var cfg := {}
static var on := true            # uses on or off; kept while the scene is switched
static var auto := true          # shops and workshops chosen automatically; off in the game (v1.58): the player chooses
static var choices := []         # the player's own choices (v1.33): {"at": Vector2 (middle of the front), "use": String}
static var piazza_touch := Callable()   # O1: (house) -> does it touch a piazza or piazzetta? Set by the field, which knows the piazzas
static var refused := 0          # how many of those choices could not be kept at the last assign


static func ready() -> void:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/uses.json"))


## Give every house a "use" (the ground floor of its front) and "uses" (one entry per floor).
## `houses` are the plots from plots.gd; `lines` its lanes (each with "pts" and "closed").
## A house may carry "front_rise": how much the lane climbs along its front (0 on flat ground).
## Returns counts for the status line.
static func assign(houses: Array, lines: Array) -> Dictionary:
	ready()
	var out := {"home": 0, "shop": 0, "workshop": 0, "fishing": 0, "households": 0, "junctions": 0}
	for h in houses:
		h["use"] = "home"
	if on and auto and not houses.is_empty():
		# where lanes meet, where they simply stop, and how many lanes join each lane
		var junctions := []
		var dead_ends := []
		var busy := []
		for li in lines.size():
			busy.append(0)
		for li in lines.size():
			var pts: PackedVector2Array = lines[li].pts
			if lines[li].get("closed", false) or pts.size() < 2:
				continue
			for e in [pts[0], pts[pts.size() - 1]]:
				var joined := -1
				for lj in lines.size():
					if lj == li or joined >= 0:
						continue
					for q in lines[lj].pts:
						if (q as Vector2).distance_squared_to(e) < 9.0:
							joined = lj
							break
				if joined >= 0:
					junctions.append(e)
					busy[li] += 1
					busy[joined] += 1
				else:
					dead_ends.append(e)
		out.junctions = junctions.size()
		var busiest := 1
		for b in busy:
			busiest = maxi(busiest, b)
		var middle := Vector2.ZERO
		for h in houses:
			middle += h.m
		middle /= houses.size()
		var far := 1.0
		for h in houses:
			far = maxf(far, (h.m as Vector2).distance_to(middle))

		var S: Dictionary = cfg.shop
		var W: Dictionary = cfg.workshop
		var shop_scores := []
		var work_scores := []
		for i in houses.size():
			var h: Dictionary = houses[i]
			if h.kind == "annex":
				continue
			var m: Vector2 = h.m
			var rng := RandomNumberGenerator.new()
			rng.seed = int(h.seed) * 7919 + 3
			var rise: float = h.get("front_rise", 0.0)
			var near_j := 0.0
			for j in junctions:
				near_j = maxf(near_j, 1.0 - m.distance_to(j) / float(S.junction_reach))
			var near_d := 0.0
			for d in dead_ends:
				near_d = maxf(near_d, 1.0 - m.distance_to(d) / float(W.dead_end_reach))
			var li: int = h.get("path", -1)
			var lane_busy: float = float(busy[li]) / busiest if li >= 0 and li < busy.size() else 0.5
			if float(h.w) >= float(S.min_front) and rise <= float(S.max_front_rise):
				var sc: float = float(S.weights.junction) * near_j + float(S.weights.busy) * lane_busy \
					+ (float(S.weights.wedge) if h.kind == "wedge" else 0.0) \
					+ float(S.weights.wealth[h.wealth]) + float(S.weights.jitter) * rng.randf()
				shop_scores.append([sc, i])
			if float(h.w) >= float(W.min_front) and rise <= float(W.max_front_rise) and h.kind != "wedge":
				var wc: float = float(W.weights.edge) * m.distance_to(middle) / far + float(W.weights.dead_end) * near_d \
					+ float(W.weights.wealth[h.wealth]) + float(W.weights.jitter) * rng.randf()
				work_scores.append([wc, i])
		var real := 0
		for h in houses:
			if h.kind != "annex":
				real += 1
		shop_scores.sort_custom(func(a, b): return a[0] > b[0])
		for k in mini(shop_scores.size(), int(round(real * float(S.share)))):
			houses[shop_scores[k][1]].use = "shop"
		work_scores.sort_custom(func(a, b): return a[0] > b[0])
		var want := int(round(real * float(W.share)))
		for k in work_scores.size():
			if want <= 0:
				break
			var h: Dictionary = houses[work_scores[k][1]]
			if h.use == "home":
				h.use = "workshop"
				want -= 1
	# the player's own choices come last and win (v1.33). A choice belongs to the house whose
	# front is nearest to where it was made; if the lanes change and no house is there any
	# more, or the house can no longer take the use, the choice rests until one can.
	refused = 0
	out["chosen"] = 0
	if on:
		for c in choices:
			var h = house_near(houses, c.at)
			if h == null or can(h, c.use) != "":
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
	return ""
