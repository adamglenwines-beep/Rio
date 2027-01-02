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
static var rod_off := false             # flag --norod: a fishing family without a boat is idle, as before v1.465 (N1)
static var fleet_off := false           # flag --nofleet: every fishing family has a gozzo and there is no tuna, as before v1.212
static var quiet_own_off := false       # flag --noquietown: a fishing family's own food comes out of its catch, as before v1.211


static func ready() -> void:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/trades.json"))


## K7: does this trade work a crop that grows on terraces (vines, lemons, olives)?
static func planted(trade: String) -> bool:
	ready()
	return cfg.trades.get(trade, null) is Dictionary and bool(cfg.trades[trade].get("planted", false))


## K7: such a grower with no planted terrace near enough to his house: he stands idle.
static func no_ground(trade: String, near: Dictionary) -> bool:
	return planted(trade) and float(near.get(cfg.trades[trade].near, INF)) > float(cfg.trades[trade].near_within)


## GROW1: a grower whose trees stand near enough but bear nothing yet: {d, left (sunrises until the first harvest), what}; {} = he is none. Until then he carries for the town, like a
## family without a trade.
static func growing(trade: String, near: Dictionary) -> Dictionary:
	if not no_ground(trade, near):
		return {}
	var G: Dictionary = (near.get("growing", {}) as Dictionary).get(cfg.trades[trade].near, {})
	return G if float(G.get("d", INF)) <= float(cfg.trades[trade].near_within) else {}


static func growing_words(trade: String, near: Dictionary) -> String:
	var G := growing(trade, near)
	return "" if G.is_empty() else str(cfg.grow.words[0 if int(G.left) == 1 else 1]).format({"what": G.what, "n": G.left})


## K7: what is wrong with the planted terrace near this house that feeds nobody ({} = there is none in reach): {d, why, area, least, what} (Terraces.lacks).
static func lack(trade: String, near: Dictionary) -> Dictionary:
	if not no_ground(trade, near):
		return {}
	var L: Dictionary = (near.get("lacks", {}) as Dictionary).get(cfg.trades[trade].near, {})
	return L if float(L.get("d", INF)) <= float(cfg.trades[trade].near_within) else {}


## The same in words (trades.json `lack`), "" = nothing planted in reach.
static func lack_words(trade: String, near: Dictionary) -> String:
	var L := lack(trade, near)
	return "" if L.is_empty() else str(cfg.lack[L.why]).format({"what": L.what, "who": cfg.trades[trade].name, "area": L.area, "least": L.least, "best": L.get("best", "")})


## Can a house `shore` metres from the sea (INF = no sea on this ground) take this trade?
## "" if it can, otherwise the reason in plain words.
static func can(trade: String, shore: float, near := {}) -> String:
	ready()
	if not cfg.trades.has(trade):
		return ""
	var T: Dictionary = cfg.trades[trade]
	if T.has("near"):                                        # woods or stone (A1): `near` = {kind: metres from the edge of the nearest such area}
		var d := float(near.get(T.near, INF))
		if not growing(trade, near).is_empty():               # GROW1: he may take it up while they grow
			return ""
		if bool(T.get("planted", false)) and d > float(T.near_within):
			var lack_ := lack_words(trade, near)
			if lack_ != "":
				return lack_
			d = minf(d, float((near.get("lacks", {}) as Dictionary).get(T.near, {}).get("d", INF)))
			return str(T.none if is_inf(d) else T.far % int(round(d)))
		if is_inf(d):
			return "there is no %s on this ground" % str(T.near_name).trim_prefix("an ").trim_prefix("a ")
		if d > float(T.near_within):
			return "it is %d m from %s; a %s must live within %d m" % [int(round(d)), "the " + str(T.near_name) if not str(T.near_name).begins_with("a ") else str(T.near_name), str(T.name), int(T.near_within)]
	if T.has("shore_within"):
		if is_inf(shore):
			return "there is no sea in reach of this ground"
		if shore > float(T.shore_within):
			return "it is %d m from the sea; a fishing family must live within %d m of it" % [int(round(shore)), int(T.shore_within)]
	return ""


## F2 (v1.212), F3 (v1.213): the boats of a house of this trade at this level, from the trade's `fleet` table
## (trades.json), and who sails them when `families` live there (-1 = as many as the level): leudos are
## crewed first (crew.leudo families each), gozzos take the rest. {"boats": {kind: n} (what the house has),
## "leudo_sail": leudos crewed, "gozzo_crews": gozzos it wants from the town, "extra": {good: units a day
## beyond the trade's own good, from the crewed leudos}, "extra_crew": the families who eat of the extra
## themselves (the whole house: none of them buys it back)}. {} for a trade with no table, or the table off.
## TUNA1: run = {good: what one tartana brings of it while it runs (TunaRun)}: never less than the everyday number.
static func fleet_of(trade: String, level: int, families := -1, run := {}) -> Dictionary:
	ready()
	if fleet_off or not cfg.trades.has(trade) or not (cfg.trades[trade] is Dictionary):
		return {}
	var F: Dictionary = cfg.trades[trade].get("fleet", {})
	if F.is_empty() or not bool(F.get("on", true)) or level <= 0:
		return {}
	var fam := level if families < 0 else families
	var n := clampi(level, 1, int(F.level_most))
	var boats: Dictionary = F.by_families.get(str(n), {})
	var lc := int(F.crew.get("tartana", 2))
	var sail_l := mini(int(boats.get("tartana", 0)), fam / maxi(1, lc))
	var gz := mini(int(boats.get("gozzo", 0)), maxi(0, fam - sail_l * lc))
	var extra := {}
	for g in F.catch.get("tartana", {}):
		if g != str(cfg.trades[trade].good) and sail_l > 0:
			extra[g] = sail_l * maxi(int(F.catch.tartana[g]), int(run.get(g, 0)))
	return {"boats": boats, "leudo_sail": sail_l, "gozzo_crews": gz, "extra": extra, "extra_crew": fam if not extra.is_empty() else 0}


## F2: the boats of such a house in words ("Its boats: 1 gozzo and 1 leudo. Each leudo also brings 5 tuna a day."), or "".
static func fleet_words(trade: String, level: int) -> String:
	var fl := fleet_of(trade, level)
	if fl.is_empty():
		return ""
	var W: Dictionary = cfg.trades[trade].fleet.words
	var parts := PackedStringArray()
	for kind in fl.boats:
		parts.append("%d %s" % [int(fl.boats[kind]), str(W.boats[kind][0 if int(fl.boats[kind]) == 1 else 1])])
	var t := str(W.line) % " and ".join(parts)
	for g in fl.extra:
		t += " " + str(W.tuna) % int(cfg.trades[trade].fleet.catch.tartana[g])
	return t


## F4: is the lampara lit at this point of the day?
static func lampara_lit(phase: float) -> bool:
	ready()
	var N: Dictionary = cfg.night_boats
	return phase >= float(N.lit_from) or phase < float(N.lit_to)


## F4: where in a fishing boat's day an anchovy boat is, at this point of the real day: it leaves at
## night_boats.from, is out all night and is home by dawn; the rest of the day it lies at its mooring (0).
static func night_phase(phase: float, S: Dictionary) -> float:
	ready()
	var N: Dictionary = cfg.night_boats
	var q := fposmod(phase - float(N.from), 1.0) / maxf(0.01, float(N.span))
	if q >= 1.0:
		return 0.0
	return lerpf(float(S.out_from) - 0.02, float(S.back_to) + 0.02, q)

## F3 (v1.213): what moving a house of this trade up to `level` asks of its boats (trades.json fleet.upgrade), or {}.
static func fleet_upgrade(trade: String, level: int) -> Dictionary:
	ready()
	if fleet_off or not cfg.trades.has(trade) or not (cfg.trades[trade] is Dictionary):
		return {}
	var F: Dictionary = cfg.trades[trade].get("fleet", {})
	if not bool(F.get("on", false)):
		return {}
	var U = F.get("upgrade", {}).get(str(level), {})
	return U if U is Dictionary else {}


## N1 (28 Dec 2026): does a family of this trade that has no boat fish from the shore with a rod (trades.json `rod`)?
static func has_rod(trade: String) -> bool:
	ready()
	return not rod_off and cfg.trades.has(trade) and cfg.trades[trade] is Dictionary and bool(cfg.trades[trade].get("rod", {}).get("on", false))


## F2: the highest level a house of this trade reaches (0 = no limit of its own).
static func level_most(trade: String) -> int:
	ready()
	if fleet_off or not cfg.trades.has(trade) or not (cfg.trades[trade] is Dictionary):
		return 0
	var F: Dictionary = cfg.trades[trade].get("fleet", {})
	return int(F.get("level_most", 0)) if bool(F.get("on", false)) else 0


## How many families one family of this trade supplies (itself included) from a house with
## these distances: fewer with distance from the woods (A1).
static func supplies(trade: String, near := {}) -> int:
	ready()
	var T: Dictionary = cfg.trades[trade]
	if not T.has("feeds"):
		return 0
	if T.has("herd") and near.has("herd"):
		return int(near.herd)                                # GOAT1: as much as its goats give
	if T.has("feeds_no_dock") and near.has("landing") and not bool(near.landing):
		return int(T.feeds_no_dock)                          # beached boat, catch carried by hand (B1)
	if not T.has("full_within"):
		return int(T.feeds)
	if near.has("growing") and not growing(trade, near).is_empty():      # GROW1
		return 0
	var d := float(near.get(T.near, INF))
	var t := clampf((d - float(T.full_within)) / maxf(0.001, float(T.near_within) - float(T.full_within)), 0.0, 1.0)
	return int(round(lerpf(float(T.feeds), float(T.least), t) * Fertility.harvest(str(T.near), near)))      # O13: half of it on yellow ground


## Stored goods (stone), added to every rent day (A1). F1: each town has its own stock, kept
## in its book (towns.gd); this name is the ACTIVE town's.
static var stock: Dictionary:
	get: return Towns.book().stock
	set(v): Stock.set_all(-1, v)


static func reset() -> void:
	for id in Towns.ids(false):
		Stock.clear(id)
	Founding.first_store(Towns.book(0))                       # START1: the first town begins with a small store


## The end of a day in one town: what its trades made goes into its stock. `w` = that town's
## own day (work() is run town by town).
static func day(w: Dictionary, tid := -1) -> void:
	ready()
	var st: Dictionary = Towns.book(tid).stock
	var rid := int(Towns.book(tid).id)
	var live: bool = w.has("live_stock")                     # O11 step 4: what the makers made is carried to the store houses by live carriers, and what a stall sells of the stock too (StockLive)
	for g in w.get("used", {}):                              # G4: what the workshops used up today
		if live and StockLive.has(str(g)) and WorksLive.on():   # O11 step 5: it left the stock when it was carried to them
			continue
		Records.note(rid, g, "bought" if bool(cfg.goods.get(g, {}).get("kept", false)) and not live else "workshops", mini(int(st.get(g, 0)), int(w.used[g])))   # S4: a kept good is sold from the stock
		Stock.take(tid, g, mini(int(w.used[g]), Stock.lying(tid, g)), "workshops")
	for g in w.get("made", {}):
		if live and StockLive.has(str(g)):
			continue
		Stock.put(tid, g, int(w.made[g]), "made")
		Records.note(rid, g, "made", int(w.made[g]))
		if (w.get("stores", []) as Array).is_empty() and cfg.has("stores"):   # no store house: only a loose heap is kept (A2)
			Records.note(rid, g, "heap_full", maxi(0, int(st[g]) - int(cfg.stores.loose_stone)))
			Stock.take(tid, g, maxi(0, Stock.lying(tid, g) - int(cfg.stores.loose_stone)), "heap_full")


## Several towns' days put together for drawing and for the whole-island lists (F1). Each
## entry of `parts` is [work() result, that town's services as places in the full list].
## Stall and store "service" numbers are turned back into places in the full list.
static func merge(parts: Array) -> Dictionary:
	var out := {"fed": {}, "jobs": {}, "boats": {}, "stalls": [], "stores": [], "caught": 0, "eaten_at_home": 0, "carried": 0,
		"no_stall": 0, "sold": 0, "left": 0, "supplied": {}, "goods": {}, "made": {}, "had": {}, "used": {}, "idle": {}}
	for part in parts:
		var w: Dictionary = part[0]
		var idx: Array = part[1]
		for k in ["jobs", "boats", "made", "used", "idle"]:
			for id in w.get(k, {}):
				out[k][id] = (int(out[k].get(id, 0)) + int(w[k][id])) if k in ["made", "used", "idle"] else w[k][id]
		if w.has("boat_kinds"):                                 # F2
			if not out.has("boat_kinds"):
				out["boat_kinds"] = {}
			out.boat_kinds.merge(w.boat_kinds)
		if w.has("rods"):                                       # N1
			(out.get_or_add("rods", {}) as Dictionary).merge(w.rods)
		for need in w.supplied:
			if not out.supplied.has(need):
				out.supplied[need] = {}
			out.supplied[need].merge(w.supplied[need])
		for g in w.get("had", {}):
			if not out.had.has(g):
				out.had[g] = {}
			out.had[g].merge(w.had[g])
		for g in w.goods:
			if not out.goods.has(g):
				out.goods[g] = w.goods[g].duplicate()
			else:
				for k in w.goods[g]:
					out.goods[g][k] = int(out.goods[g].get(k, 0)) + int(w.goods[g][k])
		for k in ["caught", "eaten_at_home", "carried", "no_stall", "sold", "left"]:
			out[k] = int(out[k]) + int(w[k])
		var base: int = out.stalls.size()
		for st in w.stalls:
			var c: Dictionary = st.duplicate()
			c.service = idx[int(st.service)]
			if c.has("twin"):                                    # F2
				c.twin = int(c.twin) + base
			out.stalls.append(c)
		for st in w.get("stores", []):
			var c2: Dictionary = st.duplicate(true)
			c2.service = idx[int(st.service)]
			for l in c2.links:
				l.stall = int(l.stall) + base
			out.stores.append(c2)
	out.fed = out.supplied.get("food", {})
	return out


## B2: is this kind of placed thing a seller (a stall of any sort, the wood store included)?
static func sells(kind: String) -> bool:
	ready()
	return cfg.stalls.has(kind) and kind != "about"


## O2: the family of an olive press house works the press.
static func _press_jobs(houses: Array, jobs: Dictionary) -> void:
	PressYard.ready()
	for h in houses:
		if str(h.get("function", "home")) == PressYard.USE and int(h.get("home_floors", 1)) > 0:
			jobs[h.id] = str(PressYard.cfg.words.job)


## O8, O9 (28 Dec 2026): who rests today: {house id: families of it}. town.rest = {good: [held, enough, wanted today, used in a day]} (Keeping.resting). The families that work are spread
## evenly over the houses of the trade, so that every stall has a maker near it that works.
static func _resting(town: Dictionary, houses: Array) -> Dictionary:
	var out := {}
	var by_good := {}
	for h in houses:
		var fn := str(h.get("function", "home"))
		var n := int(h.get("home_floors", 1))
		if n <= 0 or not cfg.trades.has(fn) or not (town.get("rest", {}) as Dictionary).has(cfg.trades[fn].get("good", "")) or (h.has("near") and no_ground(fn, h.near)):
			continue
		var each := supplies(fn, h.get("near", {})) + int(town.get("yields", {}).get(fn, 0)) - (0 if Furniture.lasts(str(cfg.trades[fn].good)) > 0 else 1)   # (one is its own; O16: not of what lasts)
		(by_good.get_or_add(cfg.trades[fn].good, []) as Array).append([h.id, n, maxi(1, each)])
	for good in by_good:
		var can := 0
		for m in by_good[good]:
			can += int(m[1]) * int(m[2])
		var part := float(town.rest[good][2]) / float(can)
		if part >= 1.0:
			continue
		var due := 0.0
		var work := 0
		for m in by_good[good]:
			due += float(m[1]) * part
			var w := clampi(ceili(due - 0.0001) - work, 0, int(m[1]))
			work += w
			out[m[0]] = int(m[1]) - w
	return out


## O8, O9: why it rests, for its card and the Production screen (soft: no alarm).
static func _rests(how: String, good: String, n: int, of: int, held: Array, h: Dictionary) -> Dictionary:
	var little := how in ["rest", "all"] and int(held[0]) * 2 < int(held[1])   # (it does not hold much, but it uses less than they can make)
	var words := str(cfg.keeping.rest.words["little" if little else how])
	if Furniture.lasts(good) > 0 and int(held[0]) < int(held[1]):   # LIM1: not at the limit yet, but the others make all that is missing
		return {"good": good, "how": "little", "name": str(cfg.goods[good].get("name", good)), "reason": "enough", "n": n, "of": of, "held": int(held[0]), "soft": true, "at": h.at, "id": h.id, "words": str(cfg.keeping.rest.words.missing) % [n, of, int(held[1]) - int(held[0])]}
	var gname := str(cfg.keeping.rest.get("names", {}).get(good, cfg.goods[good].get("name", good))).trim_suffix(" (placeholder)")
	return {"good": good, "how": "little" if little else how, "name": gname, "reason": "enough", "n": n, "of": of, "held": int(held[0]), "soft": true, "at": h.at, "id": h.id, "words": words % ([n, of, int(held[3]), gname] if little else ([n, of] if how == "rest" else []) + [int(held[0]), gname])}


## Issue 19: `n` of a good kept from earlier days goes back on its stalls: O9: shared evenly over all that have a seller (it was all on one: now that the makers rest
## while there is enough, the families by the other stalls would get none).
static func _put_out(stalls: Array, good: String, n: int, G: Dictionary) -> void:
	var all := range(stalls.size()).filter(func(k): return stalls[k].good == good)
	var open := all.filter(func(k): return stalls[k].staffed)
	if open.is_empty():
		open = all.slice(0, 1)
	G["kept_in"] = n
	if open.is_empty() and not bool(cfg.goods[good].get("kept", false)):
		G.no_stall += n
	for i in open.size():
		stalls[open[i]].stock += n / open.size() + (1 if i < n % open.size() else 0)


## One day's work, calculated (nobody is shown walking). `hh`: the household rules object,
## which does the walking sums. Returns
## {"fed": {"house id/floor": where the food came from}, "jobs": {house id: job name},
##  "boats": {house id: boats}, "stalls": [{"service": index in town.services, "kind", "good",
##  "seller": house id or "", "stock", "sold", "carriers"}],
##  "caught", "eaten_at_home", "carried", "no_stall", "sold", "left"} (all in families fed).
## O11 step 8: it is a plan: who works, how much is made, what is sold and at which price. Who carries it and when it gets there is no part of it: the live carriers do that (LiveFish).
static func work(town: Dictionary, hh: Households) -> Dictionary:
	ready()
	Households.ready()
	var out := {"fed": {}, "jobs": {}, "boats": {}, "stalls": [], "caught": 0, "eaten_at_home": 0, "carried": 0,
		"no_stall": 0, "sold": 0, "left": 0, "supplied": {}, "goods": {}, "made": {}, "had": {}, "used": {}, "idle": {}, "why": [], "makers": [], "users": [], "trips": []}   # live goods L1: trips = [{id (maker house), good, n, store or stall (index in town.services)}]; P1: `why` = every maker, stall or store that stood idle or held back: [{"good", "reason", "n", "words", "at", "id"}]
	# G4: a trade with `uses` {"good", "each"} takes that much of a stored good from the town's
	# stock (town.stock) for each family that works; with none left the family stands idle.
	# `used` = {stored good: used today}; `idle` = {trade: families with nothing to work with}.
	var stock_left: Dictionary = (town.get("stock", {}) as Dictionary).duplicate()
	# O11 step 4: town.live_stock = {"outside": {good: crates at the makers' doors and on the road, not in the stock yet}, "on_stalls": {good: portions on the stalls, no longer in the stock}}: the stock's goods
	# are carried by live carriers; this sum only says who works, how much he can make, and what lies ready to be sold.
	var live_stock: bool = town.has("live_stock")
	var at_door := {}                                        # O11 step 5: {house: {good: n, "done"}}: what a workshop has at its own door or on its way there (WorksLive.doors)
	var all_held: Dictionary = town.get("stock", {})         # what the player's limits count
	if live_stock:
		out["live_stock"] = true
		all_held = all_held.duplicate()
		at_door = town.live_stock.get("doors", {})
		for g in town.live_stock.outside:
			all_held[g] = int(all_held.get(g, 0)) + int(town.live_stock.outside[g])
	# A1 (v1.183): town.caps = {good: the most this market may sell of it in a day} (market.gd). No entry =
	# no limit; 0 = not sold. What is over the cap stays in the store house (or on the stall), counted
	# as left, so a boat route can take it. A family that makes the good still feeds itself.
	var caps: Dictionary = town.get("caps", {})
	var cap_passed := {}                                     # "market|good" -> units the stores (and doors) have sent to that market today
	# B2 (v1.187): a piazzetta is a market of its own: town.caps_at = {piazzetta's key: {good: cap}}. A stall's
	# market is "" on the main piazza, or the key of the piazzetta it stands on (Towns.market_of). Each
	# market's cap counts only what its own stalls sell. Doors (A2) count with the main piazza.
	var caps_at: Dictionary = town.get("caps_at", {})
	var caps_of := func(m: String) -> Dictionary:
		return caps if m == "" else (caps_at.get(m, {}) as Dictionary)
	var msold := {}                                          # "market|good" -> sold there today
	# A2 (v1.184): town.direct = true while the town is at the lowest town level: a maker's neighbours take
	# the good straight from its door (reach measured from the maker's house), with no stall. `doors` =
	# [{"door": house id, "at", "good", "stock", "sold", "eff": {house id: effort from that door}}].
	var direct: bool = bool(town.get("direct", false)) and bool(cfg.get("direct", {}).get("on", false))
	var doors := []
	var door_takes := {}                                     # good -> {family key: true}: who some door already counts on
	# G1: `had` = {good: {"house id/floor": where from}}: every good a family got today. Two goods
	# can meet one need (fish and shellfish are both food); `supplied` keeps the first.
	# A1: `supplied` = {need: {"house id/floor": where from}} for every good; `goods` = the same
	# counts as the fish ones, per good; `made` = {stored good: made today}. "fed" and the counts
	# at the top stay as they were: they are the fish.
	for g in cfg.goods:
		if g == "about":
			continue
		out.goods[g] = {"caught": 0, "own": 0, "carried": 0, "no_stall": 0, "sold": 0, "left": 0, "makers": 0, "in_store": 0}
		out.had[g] = {}
		if not out.supplied.has(cfg.goods[g].need):
			out.supplied[cfg.goods[g].need] = {}
	var houses: Array = town.get("houses", [])
	var services: Array = town.get("services", [])
	hh.set_lanes(town.get("lanes", []), Households.piazzas_in(town), int(town.get("walk_key", 0)))   # R3: a piazza is open ground for carrying too
	var at := {}
	for h in houses:
		at[h.id] = hh.hooks(h.at, float(h.get("y", 0.0)))
	var second_goods := {}                                   # F2: the second catches some house of the town brings today (tuna): only then does a stall count them
	for h in houses:
		for g2 in fleet_of(str(h.get("function", "home")), int(h.get("level", h.get("home_floors", 1))), int(h.get("home_floors", 1))).get("extra", {}):
			second_goods[str(g2)] = true
		second_goods[str(cfg.trades.get(str(h.get("function", "home")), {}).get("good", ""))] = true      # GOAT1: and what a family here makes, where a stall sells it besides its own good (cheese at the bread stall)
	var gardens: Dictionary = town.get("gardens", {})          # VEG1: house id -> crates of vegetables its garden gives this sunrise (Gardens.for_town)
	if town.has("gardens") or [town.get("brought", {}), town.get("kept_in", {})].any(func(D): return int(D.get(Gardens.good(), 0)) > 0) or town.get("brought_store", {}).values().any(func(D): return D.has(Gardens.good())):
		second_goods[Gardens.good()] = true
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
			per[h.id] = INF if int(h.get("town", -1)) != int(s.get("town", -1)) else Households.over(dist, at[h.id])   # T2: towns are not linked
		efforts.append(per)
		stalls.append({"service": si, "kind": s.kind, "good": cfg.stalls[s.kind].good, "way_from": per, "seller": "", "stock": 0, "sold": 0, "carriers": 0,
			"own": str(s.get("house", "")),                    # O1: an osteria house keeps its own inn
			"market": Towns.market_of(s.at, services),
			"staffed": not cfg.stalls[s.kind].has("staff_reach")})
		for g2 in (cfg.stalls[s.kind].get("also", []) as Array).filter(func(g): return second_goods.has(str(g))):   # F2: a second good on the same stall (tuna on the fish stall): its own counts, the same seller
			efforts.append(per)
			stalls.append({"service": si, "kind": s.kind, "good": str(g2), "way_from": per, "seller": "", "stock": 0, "sold": 0, "carriers": 0,
				"market": Towns.market_of(s.at, services), "twin": stalls.size() - 1,
				"staffed": not cfg.stalls[s.kind].has("staff_reach")})
	# the store houses (A2), and the effort from every door and every stall to each of them
	var stores := []
	var store_eff := []
	for si in services.size():
		var s: Dictionary = services[si]
		if not cfg.get("stores", {}).has(s.kind):
			continue
		var dist := hh.effort_map([s.kind], [s])
		var per := {}
		for h in houses:
			per[h.id] = INF if int(h.get("town", -1)) != int(s.get("town", -1)) else Households.over(dist, at[h.id])   # T2: towns are not linked
		store_eff.append(per)
		var links := []
		for k in stalls.size():
			var sv: Dictionary = services[stalls[k].service]
			var e: float = INF if int(sv.get("town", -1)) != int(s.get("town", -1)) else Households.over(dist, hh.hooks(sv.at, float(sv.get("y", 0.0))))
			if e <= float(cfg.stores[s.kind].supply_reach):
				links.append({"stall": k, "effort": e, "on": Choices.allows(town, GoodsLive.key_of(str(stalls[k].good)), Choices.name_at("store", s.at), Choices.name_at("stall", sv.at))})
		var st0 := {"service": si, "kind": s.kind, "way_from": per, "stock": {}, "passed": {}, "links": links, "carriers": 0, "gave": {}, "left": {}, "key": str(s.at)}
		for g in town.get("brought_store", {}).get(str(s.at), {}):   # K3: what a boat route landed in this store yesterday
			st0.stock[g] = int(town.brought_store[str(s.at)][g])
			st0["brought"] = int(st0.get("brought", 0)) + int(st0.stock[g])
			if out.goods.has(g):
				out.goods[g]["brought_store"] = int(out.goods[g].get("brought_store", 0)) + int(st0.stock[g])   # P1: counted as brought in
		stores.append(st0)
	# 1. sellers: each stall takes the nearest house with no function within staffing reach;
	#    a house gives one seller, to one stall
	var busy := {}
	for k in stalls.size():
		if stalls[k].staffed:
			continue                                         # needs no seller (the wood store)
		if str(stalls[k].get("own", "")) != "":               # O1: the osteria house's own family is the innkeeper
			stalls[k].seller = str(stalls[k].own)
			stalls[k].staffed = true
			busy[str(stalls[k].own)] = true
			out.jobs[str(stalls[k].own)] = str(cfg.stalls[stalls[k].kind].job)
			continue
		if stalls[k].has("twin"):                             # F2: the same stall, the same seller
			stalls[k].seller = stalls[stalls[k].twin].seller
			stalls[k].staffed = stalls[stalls[k].twin].staffed
			continue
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
			stalls[k].staffed = true
			busy[best] = true
			out.jobs[best] = str(cfg.stalls[stalls[k].kind].job)
	_press_jobs(houses, out.jobs)                            # O2
	# C1: who could carry today: town.carry = {"mules": n, "carts": n, "queue": {"house id/good": what lies at the maker's}}. Porters = families with no function that are not selling.
	var limited: bool = town.has("carry")
	var porters := 0
	for h in houses if limited else []:
		if (str(h.get("function", "home")) == "home" or not growing(str(h.function), h.get("near", {})).is_empty()) and not busy.has(h.id):      # GROW1: and who waits for his trees
			porters += int(h.get("home_floors", 1))
	var queue_in: Dictionary = town.get("carry", {}).get("queue", {})
	var hulls_left: Dictionary = (town.get("hulls", {}) as Dictionary).duplicate()   # S3
	var press_room := {}                                     # S2: "kind/town" -> families its presses can still serve today
	var press_have := {}
	var pan_work: Dictionary = {} if not town.has("pans") else SaltPans.share(houses, town.pans)[0]      # O14: house -> its families with work at the salt pans
	var herds: Dictionary = {} if not town.has("herds") else Goats.share(houses, town.herds)      # GOAT1: house -> its families that work a goat pen, and the cheese of those pens
	var rest := _resting(town, houses)                          # O8, O9: house -> families of it that rest today
	var direct_want := {}                                    # O8, O9: at the makers' doors nobody rests, but no more than is wanted goes to the stalls
	for g in town.get("rest", {}):
		direct_want[g] = int(town.rest[g][2])
	var pieces_left := {}                                    # LIM1: what lasts (furniture): how many more until the town holds enough
	# 2. the catch: each fishing family feeds itself, and carries the rest to the nearest stall in reach
	var passes := []                                         # F2: a house is worked once for its trade, and once more for a second catch (the leudo crews' tuna)
	for h0 in houses:
		passes.append({"h": h0})
		var fl := fleet_of(str(h0.get("function", "home")), int(h0.get("level", h0.get("home_floors", 1))), int(h0.get("home_floors", 1)), town.get("run", {}))
		if not (fl.get("extra", {}) as Dictionary).is_empty():   # TUNA1
			(out.get_or_add("tartanas_out", {}) as Dictionary)[h0.id] = int(fl.leudo_sail)
			for g2 in town.get("run", {}):
				out["run"] = town.run
				out.why.append({"good": str(g2), "reason": "tuna_run", "n": int(fl.extra_crew), "at": h0.at, "id": h0.id, "soft": true, "words": str(town.run_words)})
		for g2 in fl.get("extra", {}):
			var T0: Dictionary = cfg.trades[str(h0.function)]
			passes.append({"h": h0, "n": int(fl.extra_crew), "f0": int(h0.get("home_floors", 1)) - int(fl.extra_crew), "total": int(fl.extra[g2]),
				"T": {"job": T0.job, "good": str(g2), "feeds": int(fl.extra[g2]), "own": T0.own, "own_quiet": bool(T0.get("own_quiet", false)), "carry_reach": T0.carry_reach}})
		if int(gardens.get(h0.id, 0)) > 0:                       # VEG1: its first family's garden, beside its trade
			passes.append({"h": h0, "n": 1, "f0": 0, "total": int(gardens[h0.id]), "garden": true,
				"T": {"job": Gardens.words("job"), "good": Gardens.good(), "feeds": int(gardens[h0.id]), "own": Gardens.words("own"), "carry_reach": float(cfg.trades.lemon_grower.carry_reach)}})
	for hp in passes:
		var h: Dictionary = hp.h
		var garden: bool = hp.has("garden")                      # VEG1
		var fn := "" if garden else str(h.get("function", "home"))
		if not cfg.trades.has(fn) and not garden:
			continue
		var T: Dictionary = hp.T if hp.has("T") else cfg.trades[fn]
		var fishers := int(hp.get("n", h.get("home_floors", 1)))
		var fleet := {} if hp.has("T") else fleet_of(fn, int(h.get("level", fishers)), fishers)
		if not garden:
			out.jobs[h.id] = str(T.job)
		var job := str(T.job).to_lower().trim_suffix(" (placeholder)")
		var made_good := str(T.get("good", T.get("makes", "")))
		if fishers <= 0:
			out.why.append({"good": made_good, "reason": "no_workers", "n": 1, "at": h.at, "id": h.id,
				"words": "A %s's house stands empty: no family lives there yet" % job})
		if T.has("makes"):                                   # a stored good (stone)
			var each := int(T.yield)
			if T.has("pans"):                                     # O14: two families work one of the salt pans, and the season says how much they make
				var with_work := mini(fishers, int(pan_work.get(h.id, 0)))
				each = int(town.get("pan_yield", 0))
				if with_work < fishers:
					out.idle[fn] = int(out.idle.get(fn, 0)) + fishers - with_work
					out.why.append({"good": str(T.makes), "stored": true, "reason": "no_pans", "n": fishers - with_work, "at": h.at, "id": h.id,
						"words": str(SaltPans.cfg.words.full) % [fishers - with_work, "y" if fishers - with_work == 1 else "ies", str(SaltPans.cfg.words.none_near) % int(T.near_within)]})
				elif each == 0 and fishers > 0:
					out.why.append({"good": str(T.makes), "stored": true, "reason": "winter", "n": fishers, "at": h.at, "id": h.id, "soft": true, "words": str(SaltPans.cfg.words.winter)})
				fishers = with_work
			var amount := fishers * each
			var room := Limits.room(town.get("limits", {}), str(T.makes), int(all_held.get(T.makes, 0)), int(out.made.get(T.makes, 0)))
			if amount > room:                                   # P4: the town's limit on this good: no more is added to the stock
				var stopped := mini(fishers, int(ceil(float(amount - room) / maxf(1.0, float(each)))))
				out.why.append({"good": str(T.makes), "stored": true, "reason": "store_full", "n": stopped, "at": h.at, "id": h.id, "soft": true,   # the player's own choice: no alarm
					"words": "%d %s famil%s no %s to the stock: it is at its limit (%d)%s" % [stopped, job, "y adds" if stopped == 1 else "ies add", str(T.makes), int(town.limits[T.makes]), " (they still supply the town's hearths)" if T.has("feeds") else ""]})
				amount = room
			var waits := int(queue_in.get("%s/%s" % [h.id, str(T.makes)], 0))
			if live_stock and waits > 0 and waits >= Carrying.queue_most(fishers * each):   # C1; O11 step 4: his own heap is full
				out.why.append({"good": str(T.makes), "stored": true, "reason": "no_carrier", "n": fishers, "at": h.at, "id": h.id,
					"words": ("%d %s at a %s's house waiting for a carrier" if not stores.is_empty() else "%d %s at a %s's house: the town has no store house and its loose heap is full") % [waits, str(T.makes), job]})
			out.made[T.makes] = int(out.made.get(T.makes, 0)) + amount
			if fishers > 0:                                     # P3: who makes what, and where
				out.makers.append({"good": str(T.makes), "stored": true, "job": job, "id": h.id, "at": h.at, "n": fishers, "made": amount, "could": fishers * each})
		if not T.has("feeds"):
			continue
		if h.has("near") and not growing(fn, h.near).is_empty():      # GROW1: his trees bear nothing yet: he carries meanwhile
			if fishers > 0:
				out.why.append({"good": str(T.good), "reason": "growing", "n": fishers, "at": h.at, "id": h.id, "soft": true, "sunrises": int(growing(fn, h.near).left), "words": growing_words(fn, h.near)})
			continue
		if h.has("near") and no_ground(fn, h.near):             # K7: his terrace was pulled down or planted with something else
			out.goods[T.good].makers += fishers
			if fishers > 0:
				out.idle[fn] = int(out.idle.get(fn, 0)) + fishers
				out.why.append({"good": str(T.good), "reason": "no_terrace", "n": fishers, "at": h.at, "id": h.id,
					"words": "%d %s famil%s idle: %s" % [fishers, job, "y" if fishers == 1 else "ies", str(T.idle) if lack(fn, h.near).is_empty() else lack_words(fn, h.near)]})
			continue
		var herd := {}
		if T.has("herd") and town.has("herds"):                 # GOAT1: one family to a pen
			herd = herds.get(h.id, {"n": 0, "made": 0})
			if int(herd.n) < fishers:
				out.goods[T.good].makers += fishers - int(herd.n)
				out.idle[fn] = int(out.idle.get(fn, 0)) + fishers - int(herd.n)
				out.why.append({"good": str(T.good), "reason": "no_pen", "n": fishers - int(herd.n), "at": h.at, "id": h.id,
					"words": Goats.words("full") % [fishers - int(herd.n), "y" if fishers - int(herd.n) == 1 else "ies", int(T.near_within)]})
				fishers = int(herd.n)
				if fishers == 0:
					continue
		var rods := 0                                            # N1: families of this house that fish from the shore today
		if T.has("boats_per_family") and town.has("hulls"):      # S3: each fishing family needs a gozzo of the town's (town.hulls = {kind: boats left for fishing}); no key = boats are free
			var hk := str(T.get("boat", "gozzo"))
			var can_sail := mini(fishers, maxi(0, int(hulls_left.get(hk, 0)) / maxi(1, int(T.boats_per_family))))
			var took := can_sail * int(T.boats_per_family)
			if not fleet.is_empty():                              # F2: only the house's gozzos are the town's; a leudo is the house's own and its crew always sails
				took = mini(int(fleet.gozzo_crews), maxi(0, int(hulls_left.get(hk, 0))))
				can_sail = int(fleet.leudo_sail) * int(cfg.trades[fn].fleet.crew.get("tartana", 2)) + took
			rods = fishers - can_sail if has_rod(fn) else 0              # N1: who has no boat fishes from the shore
			out.goods[T.good].makers += fishers - can_sail - rods
			if can_sail < fishers and rods == 0:
				out.idle[fn] = int(out.idle.get(fn, 0)) + fishers - can_sail
				out.why.append({"good": str(T.good), "reason": "no_hull", "n": fishers - can_sail, "at": h.at, "id": h.id,
					"words": "%d fisher famil%s idle: no boat (every %s of the town is in use; order one at a boatyard)" % [fishers - can_sail, "y" if fishers - can_sail == 1 else "ies", hk]})
			if rods > 0:                                          # N1: they work, only less
				out.why.append({"good": str(T.good), "reason": "no_hull", "n": rods, "at": h.at, "id": h.id, "soft": true,
					"words": str(T.rod.words[0 if rods == 1 else 1]) % [rods, int(T.rod.feeds)]})
			hulls_left[hk] = int(hulls_left.get(hk, 0)) - took
			out["hulls_used"] = int(out.get("hulls_used", 0)) + took
			fishers = can_sail
			if fishers == 0 and rods == 0:
				continue
		var rest_n := 0 if garden or direct and Furniture.lasts(str(T.good)) == 0 else mini(int(rest.get(h.id, 0)), fishers)   # O8, O9: they rest: no press, nothing used up, made only for their own table
		if rest_n > 0 and (T.has("press") and bool(cfg.get("press_on", true)) and PressYard.count(houses, str(T.press.kind), int(h.get("town", -1))) == 0
				or T.has("uses") and Limits.usable(town.get("reserves", {}), str(T.uses.good), int(stock_left.get(T.uses.good, 0))) + int(at_door.get(h.id, {}).get(T.uses.good, 0)) < int(T.uses.each) and not at_door.get(h.id, {}).has("done")):
			rest_n = 0                                           # (no press, or nothing to work with: that is why they stand idle, not that there is enough)
		var held: Array = town.get("rest", {}).get(str(T.good), [0, 0, 0, 0])
		var rest_pots := 0
		if rest_n > 0 and T.has("also") and Limits.room(town.get("limits", {}), str(T.also.good), int(all_held.get(T.also.good, 0)), int(out.made.get(T.also.good, 0))) > 0:
			rest_pots = rest_n                                   # the potters: enough pottery, but the town still wants their roof tiles
			rest_n = 0
			out.why.append(_rests("tiles", str(T.good), rest_pots, fishers, held, h))
		elif rest_n > 0:
			out.why.append(_rests("rest" if rest_n < fishers else "all", str(T.good), rest_n, fishers, held, h))
		fishers -= rest_n
		var pieces := -1                                         # LIM1: what lasts: the last maker makes only the pieces that are missing, from so much less timber
		var piece_each := 1
		if Furniture.lasts(str(T.good)) > 0 and town.get("rest", {}).has(T.good):
			piece_each = supplies(fn, h.get("near", {})) + int(town.get("yields", {}).get(fn, 0))
			pieces = mini(fishers * piece_each, int(pieces_left.get(T.good, held[2])))
			pieces_left[T.good] = int(pieces_left.get(T.good, held[2])) - pieces
		if T.has("press") and bool(cfg.get("press_on", true)):   # S2: a trade that needs a press in its town (O2: a house whose family presses); each press serves press.each families
			var pk := "%s/%d" % [str(T.press.kind), int(h.get("town", -1))]
			if not press_room.has(pk):
				var np := PressYard.count(houses, str(T.press.kind), int(h.get("town", -1)))   # O2: the press is a house
				press_room[pk] = np * int(T.press.each)
				press_have[pk] = np
			var can_press := mini(fishers, int(press_room[pk]))
			out.goods[T.good].makers += fishers - can_press
			if can_press < fishers:
				out.idle[fn] = int(out.idle.get(fn, 0)) + fishers - can_press
				out.why.append({"good": str(T.good), "reason": "no_press", "n": fishers - can_press, "at": h.at, "id": h.id,
					"words": ("%d %s famil%s idle: the town has no %s" % [fishers - can_press, job, "y" if fishers - can_press == 1 else "ies", str(T.press.name)]) if int(press_have[pk]) == 0
						else "%d %s famil%s idle: the town's %s is full (one serves %d families)" % [fishers - can_press, job, "y" if fishers - can_press == 1 else "ies", str(T.press.name), int(T.press.each)]})
			press_room[pk] = int(press_room[pk]) - can_press
			fishers = can_press
			if fishers + rest_n == 0:
				continue
		if T.has("uses"):                                    # a workshop: only as many families work as there is material for (G4)
			var want := int(T.uses.each)
			if pieces >= 0 and pieces < fishers * piece_each:
				want = maxi(1, ceili(float(want * pieces) / float(piece_each * fishers)))
			var kept := int(town.get("reserves", {}).get(T.uses.good, 0))   # P4: the town's reserve of the input is left alone
			var door: Dictionary = at_door.get(h.id, {})
			var there := int(door.get(T.uses.good, 0))
			var can_work := mini(fishers, (there + Limits.usable(town.get("reserves", {}), str(T.uses.good), int(stock_left.get(T.uses.good, 0)))) / maxi(1, want))
			var enough := can_work >= fishers                    # FOOD1: for all of them, with what is kept back left alone
			if live_stock:                                      # (step 5: so much is brought to him: WorksLive.plan)
				var makes := [GoodsLive.key_of(str(T.good))]
				if T.has("also"):
					makes.append(str(T.also.good))
				(out.get_or_add("wants", []) as Array).append({"id": h.id, "at": h.at, "good": str(T.uses.good), "each": want, "n": fishers, "makes": makes})
				if Furniture.lasts(str(T.good)) > 0:                 # LIM1: this sum is made a day ahead: he has what he needs for a full day, and stops at the limit at his hour (WorksLive.moment)
					out.wants[-1].merge({"each": int(T.uses.each), "n": fishers + rest_n, "lasts": str(T.good), "pieces": supplies(fn, h.get("near", {})) + int(town.get("yields", {}).get(fn, 0))}, true)
			if door.has("done"):                                 # he has worked today: what lies at his door now is for tomorrow
				can_work = mini(fishers, int(door.done))
				there = can_work * want
			out.goods[T.good].makers += fishers - can_work     # idle families still count as makers in the panel
			if can_work < fishers:
				out.idle[fn] = int(out.idle.get(fn, 0)) + fishers - can_work
				var held_by_reserve := kept > 0 and not enough and int(stock_left.get(T.uses.good, 0)) / maxi(1, want) > can_work
				out.why.append({"good": str(T.good), "reason": "no_input", "n": fishers - can_work, "at": h.at, "id": h.id, "input": str(T.uses.good),
					"words": ("%d %s famil%s idle: the town keeps a reserve of %d %s" % [fishers - can_work, job, "y" if fishers - can_work == 1 else "ies", kept, str(T.uses.good)]) if held_by_reserve
						else "%d %s famil%s idle: no %s" % [fishers - can_work, job, "y" if fishers - can_work == 1 else "ies", str(T.uses.good)]})
			stock_left[T.uses.good] = int(stock_left.get(T.uses.good, 0)) - maxi(0, can_work * want - there)
			out.used[T.uses.good] = int(out.used.get(T.uses.good, 0)) + can_work * want
			if can_work > 0:                                    # P3: who uses what
				out.users.append({"good": str(T.uses.good), "stored": true, "job": job, "id": h.id, "at": h.at, "n": can_work, "used": can_work * want})
			fishers = can_work
			if fishers + rest_n == 0:
				continue
			if T.has("also"):                                   # M3: a by-product into the town's stock (the potter's roof tiles)
				var ag := str(T.also.good)
				var an := mini(fishers * int(T.also.each), Limits.room(town.get("limits", {}), ag, int(all_held.get(ag, 0)), int(out.made.get(ag, 0))))
				if an > 0:
					out.made[ag] = int(out.made.get(ag, 0)) + an
					out.makers.append({"good": ag, "stored": true, "job": job, "id": h.id, "at": h.at, "n": fishers, "made": an, "could": fishers * int(T.also.each)})
		var near_of: Dictionary = h.get("near", {})
		if bool(town.get("live", {}).has(str(T.get("good", "")))) and near_of.has("landing"):   # L3: with live fish a beached boat loses no catch: the longer carry is the cost
			near_of = near_of.duplicate()
			near_of["landing"] = true
		var each := supplies(fn, near_of) if not hp.has("T") else 0
		if not herd.is_empty():
			each = ceili(float(herd.made) / float(maxi(1, int(herd.n))))
		if each > 0:
			each += int(town.get("yields", {}).get(fn, 0))      # G8: the town's perks
		var G: Dictionary = out.goods[T.good]
		var need_of := str(cfg.goods[T.good].need)
		var perk_more := int(town.get("yields", {}).get(fn, 0))
		if each < int(T.feeds) + perk_more and not hp.has("T") and not T.has("herd") and fishers > 0:   # P1: working, but making less than it could
			var beached: bool = T.has("feeds_no_dock") and each - perk_more == int(T.feeds_no_dock)
			var poor := Fertility.harvest(str(T.get("near", "")), near_of) < 1.0      # O13
			var young: Dictionary = (near_of.get("part", {}) as Dictionary).get(str(T.get("near", "")), {})      # GROW1: vines in their second and third year
			var less := str(cfg.grow.young[0 if int(young.left) == 1 else 1]).format({"what": Terraces.crop_of(str(T.near)).what, "n": young.left}) if not young.is_empty() else "no slipway or dock, the boat is beached" if beached else str(Fertility.cfg.say.less) if poor else "far from the %s" % str(T.get("near_name", "source")).trim_prefix("a ").trim_prefix("the ")
			out.why.append({"good": str(T.good), "reason": "no_boat" if beached else "young" if not young.is_empty() else "poor_ground" if poor else "out_of_reach", "n": fishers, "at": h.at, "id": h.id, "soft": true,   # soft = working, only less
				"words": "%d %s famil%s make%s less (%d each, not %d): %s" % [fishers, job, "y" if fishers == 1 else "ies", "s" if fishers == 1 else "", each, int(T.feeds) + perk_more, less]})
		if T.has("boats_per_family") and fishers > 0:
			out.boats[h.id] = fishers * int(T.boats_per_family)
			if not fleet.is_empty():                              # F2: the house's boats by kind; idle families' gozzos stay ashore
				var kinds: Dictionary = (fleet.boats as Dictionary).duplicate()
				kinds["gozzo"] = mini(int(kinds.get("gozzo", 0)), maxi(0, fishers - int(fleet.leudo_sail) * int(cfg.trades[fn].fleet.crew.get("tartana", 2))))   # F3: the gozzos out today; the leudos lie off the shore crewed or not
				out.boats[h.id] = int(kinds.get("gozzo", 0)) + int(kinds.get("tartana", 0))
				if not out.has("boat_kinds"):
					out["boat_kinds"] = {}
				out.boat_kinds[h.id] = kinds
		if Furniture.lasts(str(T.good)) > 0:                    # O16: furniture: no share of its own, no stall: it lies at the door and is fetched there
			Furniture.made(out, h, str(T.good), job, fishers, rest_n, fishers * each if pieces < 0 else mini(fishers * each, pieces), (fishers + rest_n) * each if live_stock else -1)
			continue
		# F1 (v1.211): a trade with own_quiet feeds its own families first, on top of what it makes: `each` is
		# then what is left over for everyone else (a gozzo's 5 fish all go to the stall), and the family's own
		# share is caught and eaten besides. Without it (or with the flag --noquietown) the family's share
		# comes out of `each`, as before.
		var left_over := int(hp.total) if hp.has("total") else fishers * each   # F2: a second catch comes as a whole (5 tuna a leudo), not so much a family
		if not herd.is_empty():
			left_over = int(herd.made) + fishers * perk_more
		if rest_n + rest_pots > 0:                            # O8, O9: who rests makes one, for its own table
			rest_pots = mini(rest_pots, fishers)
			left_over = (fishers - rest_pots) * each + rest_n + rest_pots
			fishers += rest_n
		if rods > 0:                                             # N1: and those with a rod: rod.feeds each, their own meal besides
			fishers += rods
			left_over += rods * int(T.rod.feeds)
			(out.get_or_add("rods", {}) as Dictionary)[h.id] = {"n": rods, "fish": rods * int(T.rod.feeds)}
		var quiet := 1 if bool(T.get("own_quiet", false)) and not quiet_own_off and left_over > 0 else 0
		G.makers += fishers
		G.caught += left_over + fishers * quiet
		out.makers.append({"good": str(T.good), "stored": false, "job": job, "id": h.id, "at": h.at, "n": fishers, "made": left_over + fishers * quiet, "can": fishers * maxi(0, each - 1 + quiet)})   # (TRADE1: can = for the others, when nobody rests; DEMO-NUMBERS1: made = what it adds to caught, its own family's share too, so the makers add up to the day's made)
		G.own += fishers
		if quiet == 1:
			G["own_quiet"] = int(G.get("own_quiet", 0)) + fishers
		var f0 := int(hp.get("f0", 0))                          # F2: the leudo's crew are the upper families of the house
		for f in fishers:
			out.had[T.good]["%s/%d" % [h.id, f + f0]] = str(T.own)
			if not out.supplied[need_of].has("%s/%d" % [h.id, f + f0]):
				out.supplied[need_of]["%s/%d" % [h.id, f + f0]] = str(T.own)
		var spare := left_over - fishers * (1 - quiet)
		var sold_door := 0                                     # DEMO-NUMBERS1: what its door took: then it still needs its trip for its own table, as when it rests
		if direct and spare > 0 and not garden:              # A2 (VEG1: a garden sells at the stall only): the neighbours in reach of this door take theirs first
			var dmap := hh.effort_map(["door"], [{"kind": "door", "at": h.at, "y": float(h.get("y", 0.0))}])
			var dreach := float(Households.cfg.needs[need_of].reach)
			var deff := {}
			if not door_takes.has(T.good):
				door_takes[T.good] = {}
			var wants := 0
			for o in houses:
				if o.id == h.id or int(o.get("town", -1)) != int(h.get("town", -1)):
					continue
				var ofn := str(o.get("function", "home"))
				if cfg.trades.has(ofn) and cfg.trades[ofn].get("good", "") == T.good:
					continue                                    # they make it themselves
				var de := Households.over(dmap, at[o.id])
				if de > dreach:
					continue
				deff[o.id] = de
				for f in int(o.get("home_floors", 1)):
					if not door_takes[T.good].has("%s/%d" % [o.id, f]):
						wants += 1
			var put := mini(mini(spare, wants), Market.room(caps, str(T.good), int(cap_passed.get("|" + str(T.good), 0))))
			if put > 0:
				var left_to_mark := put
				for o in houses:
					if not deff.has(o.id):
						continue
					for f in int(o.get("home_floors", 1)):
						if left_to_mark > 0 and not door_takes[T.good].has("%s/%d" % [o.id, f]):
							door_takes[T.good]["%s/%d" % [o.id, f]] = true
							left_to_mark -= 1
				cap_passed["|" + str(T.good)] = int(cap_passed.get("|" + str(T.good), 0)) + put
				doors.append({"door": h.id, "at": h.at, "good": str(T.good), "stock": put, "sold": 0, "staffed": true, "eff": deff,
					"from": str(cfg.direct.get("from", "a %s's door")) % job})
				spare -= put
				sold_door = put
		if direct and direct_want.has(T.good) and spare > 0 and not garden:     # O8, O9
			var asked := mini(spare, int(direct_want[T.good]))
			direct_want[T.good] = int(direct_want[T.good]) - asked
			if asked < spare:
				G.caught -= spare - asked
				out.makers[-1].made -= spare - asked
				spare = asked
				out.why.append(_rests("door", str(T.good), fishers, fishers, held, h))
		var to := -1
		var td := float(T.carry_reach)
		for k in stalls.size():
			if stalls[k].good == T.good and efforts[k][h.id] <= td:
				td = efforts[k][h.id]
				to = k
		var store := -1                                      # a store house in reach takes it first (A2)
		var sd := float(T.carry_reach)
		for k in stores.size():
			if store_eff[k][h.id] <= sd and StoreRules.kind_takes(str(stores[k].kind), GoodsLive.key_of(str(T.good))):   # (DEMO-STORE: not a yard for what needs a roof)
				sd = store_eff[k][h.id]
				store = k
		var live := bool(town.get("live", {}).has(str(T.good)))   # L2: a live good is carried by its own loads, not out of the day's sum
		if garden and store < 0 and to < 0:                        # VEG1: nobody could fetch it: only what the family eats is picked
			G.caught -= spare
			out.makers[-1].made -= spare
			if spare > 0:
				out.why.append({"good": str(T.good), "reason": "out_of_reach", "n": 1, "at": h.at, "id": h.id, "soft": true, "words": Gardens.words("no_out")})
			if live:
				out.trips.append({"id": h.id, "good": str(T.good), "n": 0, "home": true})
		elif store >= 0:
			stores[store].stock[T.good] = int(stores[store].stock.get(T.good, 0)) + spare
			stores[store].carriers += 1
			G.carried += spare
			if spare > 0 or (live and (rest_n > 0 or garden or sold_door > 0)):              # (O8: a live food needs its trip, if only for the makers' own table)   # live goods L1: each trip, for the map's arrows
				out.trips.append({"id": h.id, "good": str(T.good), "n": spare, "store": int(stores[store].service)})
		elif to < 0 and live and GoodsLive.has(GoodsLive.key_of(str(T.good))):   # O11: nobody can fetch it by land: it lies at the maker's door (until there is enough) for a boat or the trading ship
			G.no_stall += spare
			if spare > 0:
				(out.get_or_add("heaps", []) as Array).append({"id": h.id, "good": str(T.good), "n": spare})
				out.why.append({"good": str(T.good), "reason": "out_of_reach", "n": fishers, "at": h.at, "id": h.id, "words": str(cfg.keeping.rest.words.at_door) % [fishers, job, "y has" if fishers == 1 else "ies have",
					str(cfg.goods[T.good].get("place", "%s stall" % str(T.good)))]})
		elif to < 0 and live and Keeping.rests(str(T.good)):      # O8, O9: it keeps, and nobody could fetch it: then it is not made
			G.caught -= spare
			out.makers[-1].made -= spare
			if spare > 0:
				var one := fishers == 1
				out.why.append({"good": str(T.good), "reason": "out_of_reach", "n": fishers, "at": h.at, "id": h.id, "words": str(cfg.keeping.rest.words.nowhere) % [fishers, job, "y" if one else "ies", "s" if one else "",
					str(cfg.goods[T.good].get("name", T.good)), "itself" if one else "themselves", str(cfg.goods[T.good].get("place", "%s stall" % str(T.good)))]})
		elif to < 0:
			G.no_stall += spare
			if spare > 0:
				out.why.append({"good": str(T.good), "reason": "out_of_reach", "n": fishers, "at": h.at, "id": h.id, "left": spare,
					"words": "%d %s famil%s no %s or store house in carrying reach (%s for %d families wasted)" % [fishers, job, "y has" if fishers == 1 else "ies have", str(cfg.goods[T.good].get("place", "%s stall" % str(T.good))), str(cfg.goods[T.good].get("name", T.good)), spare]})
		else:
			stalls[to].stock += spare
			stalls[to].carriers += 1
			G.carried += spare
			if spare > 0 or (live and (rest_n > 0 or garden or sold_door > 0)):
				out.trips.append({"id": h.id, "good": str(T.good), "n": spare, "stall": int(stalls[to].service)})
	# 2b. each store passes what it holds to the stalls it supplies, shared evenly (A2)
	for st in stores:
		for good in st.stock:
			var to_stalls := []
			for l in st.links:
				if l.on and stalls[l.stall].good == good:
					to_stalls.append(l)
			to_stalls.sort_custom(func(a, b): return a.effort < b.effort)
			var n := int(st.stock[good])
			var capped := 0                                     # A1: what the market's cap keeps in the store
			var shares := []                                    # what each stall is sent
			if not to_stalls.is_empty():                        # B2: each stall's own market has its own cap
				var room := {}
				var total := 0
				for l in to_stalls:
					var m := str(stalls[l.stall].market)
					if not room.has(m):
						room[m] = Market.room(caps_of.call(m), good, int(cap_passed.get(m + "|" + str(good), 0)))
						total = mini(1 << 30, total + int(room[m]))
				capped = n - mini(n, total)
				n -= capped
				shares.resize(to_stalls.size())
				shares.fill(0)
				var tight := false
				for m in room:
					tight = tight or int(room[m]) < n
				if not tight:                                     # no cap in the way: shared evenly
					for i in to_stalls.size():
						shares[i] = n / to_stalls.size() + (1 if i < n % to_stalls.size() else 0)
				else:                                             # one by one in turn, passing over a market that is full
					var todo := n
					while todo > 0:
						for i in to_stalls.size():
							var m := str(stalls[to_stalls[i].stall].market)
							if todo > 0 and int(room[m]) > 0:
								shares[i] += 1
								room[m] = int(room[m]) - 1
								todo -= 1
				for i in to_stalls.size():
					var mk := str(stalls[to_stalls[i].stall].market) + "|" + str(good)
					cap_passed[mk] = int(cap_passed.get(mk, 0)) + int(shares[i])
			if to_stalls.is_empty():
				out.goods[good].in_store = int(out.goods[good].get("in_store", 0)) + n
				if n > 0:
					out.why.append({"good": good, "reason": "out_of_reach", "n": n, "at": services[st.service].at, "id": "service %d" % int(st.service),
						"words": "A store house holds %s for %d families: no %s in its reach to pass it to" % [str(cfg.goods[good].get("name", good)), n, str(cfg.goods[good].get("place", "%s stall" % good))]})
				continue
			for i in to_stalls.size():
				var share := int(shares[i])
				stalls[to_stalls[i].stall].stock += share
				stalls[to_stalls[i].stall]["from_store"] = int(stalls[to_stalls[i].stall].get("from_store", 0)) + share
				st.gave["%s/%d" % [good, int(to_stalls[i].stall)]] = share
			st.passed[good] = n
			if capped > 0:                                      # A1: it waits in the store for a boat
				st["held"] = st.get("held", {})
				st.held[good] = capped
				st["capped"] = st.get("capped", {})
				st.capped[good] = capped
				out.goods[good].in_store = int(out.goods[good].get("in_store", 0)) + capped
				out.goods[good]["capped"] = int(out.goods[good].get("capped", 0)) + capped
	out["stores"] = stores
	# 2c. what the town's boat routes brought yesterday goes on its stall of that good (J4)
	for good in town.get("brought", {}):
		if not out.goods.has(good):
			continue
		var n := int(town.brought[good])
		var to := -1
		for k in stalls.size():
			if stalls[k].good == good and (to < 0 or (stalls[k].staffed and not stalls[to].staffed)):
				to = k
		out.goods[good]["brought"] = n
		if to < 0:
			out.goods[good].no_stall += n
		else:
			stalls[to].stock += n
			stalls[to]["brought"] = int(stalls[to].get("brought", 0)) + n
	# 2c'. issue 19: what was left on earlier days and has not spoiled goes back on its stall (Keeping)
	for good in town.get("kept_in", {}):
		if out.goods.has(good):
			_put_out(stalls, str(good), int(town.kept_in[good]), out.goods[good])
	# 2d. S4: a good that keeps (goods.kept: salted fish) is sold straight from the town's stock:
	# its stall_share of it is on its stall each day, and what is not sold stays in the stock
	for good in cfg.goods:
		if good == "about" or not bool(cfg.goods[good].get("kept", false)):
			continue
		var have := int(ceil(int(stock_left.get(good, 0)) * float(cfg.goods[good].get("stall_share", 1.0))))   # stall_share: the part of the stock put out each day (the rest waits for the trading ship). A reserve (P4) holds a good back from workshops and boats, not from the town's own stalls
		have *= int(cfg.goods[good].get("serves", 1))          # S5: serves = families one unit of the stock supplies (plain cloth)
		have += int(town.live_stock.on_stalls.get(good, 0)) if live_stock else 0   # O11 step 4: and what lies on the stalls already
		var to := -1
		for k in stalls.size():
			if stalls[k].good == good and (to < 0 or (stalls[k].staffed and not stalls[to].staffed)):
				to = k
		if to < 0 or have <= 0:
			continue
		stalls[to].stock += have
		stalls[to]["from_stock"] = int(stalls[to].get("from_stock", 0)) + have
	# 3. sales: every other family buys at a staffed stall in reach of its door, the nearest served first
	var pairs := []
	var buys := []
	# TRADE1: town.asked_only = {good: true}: what the town has the trading ship bring is dear: only the families that ask for it buy it (the rest took two thirds of it, and those who asked went without).
	# They are the upper ones of a house (Households.rung), so the first so many of its floors.
	var asked_only: Dictionary = town.get("asked_only", {}).duplicate()
	var buyers := func(h: Dictionary, good: String) -> int:
		var n := int(h.get("home_floors", 1))
		if not asked_only.has(good):
			return n
		var k := 0
		while k < n and (Households.cfg.levels[str(Households.rung(int(h.get("level", 1)), k))].needs as Array).has(str(cfg.goods[good].need)):
			k += 1
		return k
	for good in asked_only.keys():                             # once the town's own makers can make enough for all, everybody buys again
		var can := 0
		for mk in out.makers:
			can += int(mk.get("can", 0)) if str(mk.good) == good else 0
		if can > 0 and can >= houses.reduce(func(n, h): return n + int(h.get("home_floors", 1)), 0):
			asked_only.erase(good)
	if not asked_only.is_empty():
		out["asked_only"] = asked_only
	for k in stalls.size():
		if not stalls[k].staffed:
			continue
		var reach := float(Households.cfg.needs[cfg.goods[stalls[k].good].need].reach)
		for h in houses:
			var fn := str(h.get("function", "home"))
			if cfg.trades.has(fn) and cfg.trades[fn].get("good", "") == stalls[k].good:
				continue                                     # they supply themselves
			var many: int = buyers.call(h, str(stalls[k].good))
			if efforts[k][h.id] <= reach and many > 0:
				if GoodsLive.has(GoodsLive.key_of(str(stalls[k].good))):   # O11: who can buy it where, for the live count
					buys.append([float(efforts[k][h.id]), str(stalls[k].good), int(stalls[k].service), h.id, many])
				for f in many:
					pairs.append([efforts[k][h.id], k, "%s/%d" % [h.id, f]])
	var sellers: Array = stalls + doors                        # A2: a door sells like a stall, to those in reach of it
	for d in doors.size():
		for h in houses:
			var many: int = buyers.call(h, str(doors[d].good))
			if doors[d].eff.has(h.id) and many > 0:
				if GoodsLive.has(GoodsLive.key_of(str(doors[d].good))):
					buys.append([float(doors[d].eff[h.id]), str(doors[d].good), str(doors[d].door), h.id, many])
				for f in many:
					pairs.append([float(doors[d].eff[h.id]), stalls.size() + d, "%s/%d" % [h.id, f]])
	buys.sort_custom(func(a, b): return [a[0], a[3], str(a[2])] < [b[0], b[3], str(b[2])])
	for b in buys:
		((out.get_or_add("buys", {}) as Dictionary).get_or_add(b[1], []) as Array).append([b[0], b[2], b[3], b[4]])
	pairs.sort_custom(func(a, b):
		if a[0] != b[0]:
			return a[0] < b[0]
		if a[1] != b[1]:
			return a[1] < b[1]
		return a[2] < b[2])
	# first everyone who has nothing yet for that need; then (G1) what is left goes to families
	# in reach who have not had this good today, so a second food adds variety without leaving
	# anyone hungry
	for turn in 2:
		for p in pairs:
			var st: Dictionary = sellers[p[1]]
			var got: Dictionary = out.supplied[cfg.goods[st.good].need]
			if st.sold >= st.stock or out.had[st.good].has(p[2]) or (turn == 0 and got.has(p[2])):
				continue
			var mk := str(st.get("market", "")) + "|" + str(st.good)
			var mc: Dictionary = caps_of.call(str(st.get("market", "")))
			if mc.has(st.good) and int(msold.get(mk, 0)) >= int(mc[st.good]):   # A1: this market's cap for the day is reached
				continue
			msold[mk] = int(msold.get(mk, 0)) + 1
			var came := str(st.from) if st.has("door") else str(cfg.goods[st.good].from)
			out.had[st.good][p[2]] = came
			if st.has("door"):                                     # K3: fetched at the maker's own door: no carrier's load, so a live good keeps it too
				(out.get_or_add("door_had", {}).get_or_add(st.good, {}) as Dictionary)[p[2]] = came
			if not got.has(p[2]):
				got[p[2]] = came
			st.sold += 1
			out.goods[st.good].sold += 1
			if st.has("door"):
				out.goods[st.good]["door"] = int(out.goods[st.good].get("door", 0)) + 1
	for d in doors:                                            # A2: what a door did not sell is left, as on a stall
		if town.get("live", {}).has(d.good) and Keeping.rests(str(d.good)):   # O8, O9: (what keeps is made as it is asked for)
			out.goods[d.good].caught -= int(d.stock) - int(d.sold)
			d.stock = int(d.sold)
		out.goods[d.good].left += int(d.stock) - int(d.sold)
		d.erase("eff")
	out["doors"] = doors
	out["market_sold"] = msold
	var over_by := {}                                          # A1: say so on the Production screen (the player's own choice: no alarm)
	var where_by := {}
	var which := {}
	for m in [""] + caps_at.keys():
		var mc: Dictionary = caps_of.call(str(m))
		for good in mc:
			if not out.goods.has(good):
				continue
			if not over_by.has(good):
				over_by[good] = int(out.goods[good].get("capped", 0))
				which[good] = []
				where_by[good] = Vector2.ZERO
			(which[good] as Array).append(m)
			var hit := int(msold.get(str(m) + "|" + str(good), 0)) >= int(mc[good])
			for st in stalls:
				if st.good == good and st.staffed and str(st.market) == str(m):
					if m == "" or where_by[good] == Vector2.ZERO:
						where_by[good] = services[st.service].at
					if hit and not bool(cfg.goods[good].get("kept", false)):   # the cap, not a lack of buyers, left it there (a kept good just stays in the stock)
						over_by[good] += int(st.stock) - int(st.sold)
	for good in over_by:
		var over := int(over_by[good])
		if over > 0:
			out.goods[good]["capped"] = over
			var gname := str(cfg.goods[good].get("name", good))
			var words := "The markets' caps on %s: %d held for the boats" % [gname, over]
			if which[good] == [""]:
				words = ("The market does not sell %s: %d held for the boats" % [gname, over]) if int(caps[good]) == 0 else "The market sells at most %d %s a day: %d held for the boats" % [int(caps[good]), gname, over]
			out.why.append({"good": str(good), "reason": "capped", "n": over, "soft": true, "id": "market", "at": where_by[good], "words": words})
	var gardens_sold := {}                                     # VEG1: a stall with vegetables on it has something to sell; and no vegetables today is no trouble (a small garden gives a crate every second sunrise)
	for st in stalls:
		if str(st.good) == Gardens.good() and int(st.stock) > 0:
			gardens_sold[int(st.service)] = true
	for st in stalls:
		var back := mini(int(st.get("from_stock", 0)), st.stock - st.sold)   # S4: a kept good goes back into the stock unsold
		if int(st.get("from_stock", 0)) > 0:
			var per := int(cfg.goods[st.good].get("serves", 1))   # S5: whole units leave the stock: a unit begun is used up
			var units := int(ceil(float(int(st.from_stock) - back) / per))
			if not live_stock:                                    # (O11 step 4: it leaves the stock when somebody carries it to the stall)
				out.used[st.good] = int(out.used.get(st.good, 0)) + units
			out.goods[st.good]["kept_back"] = int(out.goods[st.good].get("kept_back", 0)) + int(st.from_stock) / per - units
		if not bool(cfg.goods[st.good].get("kept", false)):   # (O9: crates of salted fish that lay there already are in the live count, not left over)
			out.goods[st.good].left += st.stock - st.sold - back
		var sname := str(cfg.goods[st.good].get("place", "%s stall" % st.good))
		if not st.staffed:
			out.why.append({"good": str(st.good), "reason": "no_workers", "n": int(st.stock), "at": services[st.service].at, "id": "service %d" % int(st.service),
				"words": "The %s has no seller: no plain home within reach of it%s" % [sname, (" (%s for %d families unsold)" % [str(cfg.goods[st.good].get("name", st.good)), int(st.stock)]) if int(st.stock) > 0 else ""]})
		elif int(st.stock) == 0 and not (str(st.good) == Gardens.good() or gardens_sold.has(int(st.service))) and not (direct and int(out.goods[st.good].get("door", 0)) > 0):   # A2: not an alarm while the makers' doors are selling it
			var wait := INF                                      # GROW1: the trees for it are planted, but bear nothing yet: no alarm, only how long
			for y in out.why:
				if str(y.reason) == "growing" and str(y.good) == str(st.good):
					wait = minf(wait, float(y.sunrises))
			if wait < INF:
				out.why.append({"good": str(st.good), "reason": "nothing_to_sell", "n": 0, "soft": true, "at": services[st.service].at, "id": "service %d" % int(st.service),
					"words": str(cfg.grow.stall[0 if wait == 1.0 else 1]).format({"stall": sname, "good": str(cfg.goods[st.good].get("name", st.good)), "n": int(wait)})})
				continue
			out.why.append({"good": str(st.good), "reason": "nothing_to_sell", "n": 0, "at": services[st.service].at, "id": "service %d" % int(st.service),
				"words": "The %s has nothing to sell: nobody carries %s to it" % [sname, str(cfg.goods[st.good].get("name", st.good))]})
	# K3: what each store has left of each good: what it holds with no stall to pass it to, and
	# what the stalls it supplied did not sell of its share (a stall sells a store's goods last)
	var stall_left := []
	for st in stalls:
		stall_left.append(int(st.stock) - int(st.sold))
	for st in stores:
		for good in st.stock:
			if not st.passed.has(good):
				st.left[good] = int(st.stock[good])
			elif int(st.get("held", {}).get(good, 0)) > 0:
				st.left[good] = int(st.held[good])
		for gk in st.gave:
			var good := str(gk).get_slice("/", 0)
			var k := int(str(gk).get_slice("/", 1))
			var n := mini(int(st.gave[gk]), int(stall_left[k]))
			stall_left[k] = int(stall_left[k]) - n
			st.left[good] = int(st.left.get(good, 0)) + n
	Furniture.sum(out, town, hh, at, stores)                           # O16
	out.stalls = stalls
	if limited:
		out["carry"] = {"porters": porters, "mules": int(town.carry.get("mules", 0)), "carts": int(town.carry.get("carts", 0))}
	out.fed = out.supplied.get("food", {})
	if out.goods.has("fish"):
		var F: Dictionary = out.goods.fish
		out.caught = F.caught
		out.eaten_at_home = F.own
		out.carried = F.carried
		out.no_stall = F.no_stall
		out.sold = F.sold
		out.left = F.left
	return out


## The wall colour of a house by its function (v1.59): a shade of the function's colour, a
## little different for every house. {} if the function has no colour of its own.
## V1: `avoid` = the shade number a neighbour of the same function took (-1 = none): this
## house takes another, so neighbours differ. The answer carries "shade" (soft colours count
## from 100).
static func colour(function: String, seed: int, avoid := -1) -> Dictionary:
	ready()
	if not cfg.colours.has(function):
		return {}
	var C: Dictionary = cfg.colours[function]
	var rng := RandomNumberGenerator.new()
	rng.seed = seed * 9973 + 11
	var list: Array = C.shades
	var base_n := 0
	if C.has("soft") and rng.randf() < float(C.soft_share):
		list = C.soft
		base_n = 100
	var pick := rng.randi() % list.size()
	if base_n + pick == avoid and list.size() > 1:
		pick = (pick + 1 + rng.randi() % (list.size() - 1)) % list.size()
	var b: Array = list[pick]
	var base := Color(b[0], b[1], b[2])
	var v: Dictionary = cfg.colours.vary
	var c := Color.from_hsv(fposmod(base.h + rng.randf_range(-float(v.hue), float(v.hue)), 1.0),
		clampf(base.s * rng.randf_range(float(v.sat[0]), float(v.sat[1])), 0.0, 1.0),
		clampf(base.v * rng.randf_range(float(v.val[0]), float(v.val[1])), 0.0, 1.0))
	c = soften(c)
	return {"tint": c, "shade": base_n + pick}


## v1.282: softer trade colours (colours.soften in data/trades.json): the same hue, less strong and nearer one brightness,
## so a town reads as weathered plaster.
static func soften(c: Color) -> Color:
	var S: Dictionary = cfg.colours.get("soften", {})
	if S.is_empty():
		return c
	return Color.from_hsv(c.h, c.s * float(S.strength), lerpf(c.v, float(S.bright), float(S.bright_mix)))


## V1: the plain colour of a function (its first shade), for keys and buttons. Grey if none.
static func key_colour(function: String) -> Color:
	ready()
	if not cfg.colours.has(function):
		return Color(0.6, 0.6, 0.6)
	var b: Array = cfg.colours[function].shades[0]
	return soften(Color(b[0], b[1], b[2]))
