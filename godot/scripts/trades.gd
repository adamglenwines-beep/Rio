class_name Trades
extends RefCounted
## Trades, first slice (v1.59): fishing families and the fish stall. Rules only: this file
## draws nothing and knows nothing about the scene. Numbers are in data/trades.json; the brief
## is claude/playable-plan.md.
##
## A house with the fishing function holds fishing families: one adult fishes (one boat per
## family), the other carries what the family does not eat to the fish stall, if one is within
## carrying reach. A fishing family eats its own catch. Everyone else gets fish only from a
## stall in reach of their door that has fish left and a seller: a family from a house with no
## function, living within reach of the stall. Reach is walking effort along the lanes, as in
## households.gd; nobody walks further, and nothing is sold from house to house.
##
## The town is the plain data households.gd takes; each house also carries "function"
## ("home", "fishing", ...).

static var cfg := {}


static func ready() -> void:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/trades.json"))


## Can a house `shore` metres from the sea (INF = no sea on this ground) take this trade?
## "" if it can, otherwise the reason in plain words.
static func can(trade: String, shore: float) -> String:
	ready()
	if not cfg.trades.has(trade):
		return ""
	var T: Dictionary = cfg.trades[trade]
	if T.has("shore_within"):
		if is_inf(shore):
			return "there is no sea in reach of this ground"
		if shore > float(T.shore_within):
			return "it is %d m from the sea; a fishing family must live within %d m of it" % [int(round(shore)), int(T.shore_within)]
	return ""


## One day's work, calculated (nobody is shown walking). `hh`: the household rules object,
## which does the walking sums. Returns
## {"fed": {"house id/floor": where the food came from}, "jobs": {house id: job name},
##  "boats": {house id: boats}, "stalls": [{"service": index in town.services, "kind", "good",
##  "seller": house id or "", "stock", "sold", "carriers"}],
##  "caught", "eaten_at_home", "carried", "no_stall", "sold", "left"} (all in families fed).
static func work(town: Dictionary, hh: Households) -> Dictionary:
	ready()
	Households.ready()
	var out := {"fed": {}, "jobs": {}, "boats": {}, "stalls": [], "caught": 0, "eaten_at_home": 0, "carried": 0,
		"no_stall": 0, "sold": 0, "left": 0}
	var houses: Array = town.get("houses", [])
	var services: Array = town.get("services", [])
	hh.set_lanes(town.get("lanes", []))
	var at := {}
	for h in houses:
		at[h.id] = hh._attach(h.at, float(h.get("y", 0.0)))
	# the stalls, and the effort from every door to each of them
	var stalls := []
	var efforts := []
	for si in services.size():
		var s: Dictionary = services[si]
		if not cfg.stalls.has(s.kind):
			continue
		var dist := hh.effort_map([s.kind], [s])
		var per := {}
		for h in houses:
			var a: Array = at[h.id]
			per[h.id] = INF if a[0] < 0 else a[1] + dist[a[0]]
		efforts.append(per)
		stalls.append({"service": si, "kind": s.kind, "good": cfg.stalls[s.kind].good, "seller": "", "stock": 0, "sold": 0, "carriers": 0})
	# 1. sellers: each stall takes the nearest house with no function within staffing reach;
	#    a house gives one seller, to one stall
	var busy := {}
	for k in stalls.size():
		var best := ""
		var bd := float(cfg.stalls[stalls[k].kind].staff_reach)
		for h in houses:
			if str(h.get("function", "home")) != "home" or busy.has(h.id) or int(h.get("home_floors", 1)) < 1:
				continue
			var e: float = efforts[k][h.id]
			if e < bd or (e == bd and best == ""):
				bd = e
				best = h.id
		if best != "":
			stalls[k].seller = best
			busy[best] = true
			out.jobs[best] = str(cfg.stalls[stalls[k].kind].job)
	# 2. the catch: each fishing family feeds itself, and carries the rest to the nearest stall in reach
	for h in houses:
		var fn := str(h.get("function", "home"))
		if not cfg.trades.has(fn) or not cfg.trades[fn].has("feeds"):
			continue
		var T: Dictionary = cfg.trades[fn]
		var fishers := int(h.get("home_floors", 1))
		out.boats[h.id] = fishers * int(T.boats_per_family)
		out.jobs[h.id] = str(T.job)
		out.caught += fishers * int(T.feeds)
		out.eaten_at_home += fishers
		for f in fishers:
			out.fed["%s/%d" % [h.id, f]] = str(T.own)
		var spare := fishers * (int(T.feeds) - 1)
		var to := -1
		var td := float(T.carry_reach)
		for k in stalls.size():
			if stalls[k].good == T.good and efforts[k][h.id] <= td:
				td = efforts[k][h.id]
				to = k
		if to < 0:
			out.no_stall += spare
		else:
			stalls[to].stock += spare
			stalls[to].carriers += 1
			out.carried += spare
	# 3. sales: every other family buys at a staffed stall in reach of its door, the nearest served first
	var pairs := []
	for k in stalls.size():
		if stalls[k].seller == "":
			continue
		var reach := float(Households.cfg.needs[cfg.goods[stalls[k].good].need].reach)
		for h in houses:
			var fn := str(h.get("function", "home"))
			if cfg.trades.has(fn) and cfg.trades[fn].has("feeds"):
				continue
			if efforts[k][h.id] <= reach:
				for f in int(h.get("home_floors", 1)):
					pairs.append([efforts[k][h.id], k, "%s/%d" % [h.id, f]])
	pairs.sort_custom(func(a, b):
		if a[0] != b[0]:
			return a[0] < b[0]
		if a[1] != b[1]:
			return a[1] < b[1]
		return a[2] < b[2])
	for p in pairs:
		var st: Dictionary = stalls[p[1]]
		if out.fed.has(p[2]) or st.sold >= st.stock:
			continue
		out.fed[p[2]] = str(cfg.goods[st.good].from)
		st.sold += 1
		out.sold += 1
	for st in stalls:
		out.left += st.stock - st.sold
	out.stalls = stalls
	return out


## The wall colour of a house by its function (v1.59): a shade of the function's colour, a
## little different for every house. {} if the function has no colour of its own.
static func colour(function: String, seed: int) -> Dictionary:
	ready()
	if not cfg.colours.has(function):
		return {}
	var C: Dictionary = cfg.colours[function]
	var rng := RandomNumberGenerator.new()
	rng.seed = seed * 9973 + 11
	var list: Array = C.shades
	if C.has("soft") and rng.randf() < float(C.soft_share):
		list = C.soft
	var b: Array = list[rng.randi() % list.size()]
	var base := Color(b[0], b[1], b[2])
	var v: Dictionary = cfg.colours.vary
	var c := Color.from_hsv(fposmod(base.h + rng.randf_range(-float(v.hue), float(v.hue)), 1.0),
		clampf(base.s * rng.randf_range(float(v.sat[0]), float(v.sat[1])), 0.0, 1.0),
		clampf(base.v * rng.randf_range(float(v.val[0]), float(v.val[1])), 0.0, 1.0))
	return {"tint": c}
