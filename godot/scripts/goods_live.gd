class_name GoodsLive
extends RefCounted
## O11 step 3 (28 Dec 2026): the goods that are sold but not eaten (firewood, wine, oil, pottery, clothing) are carried live, crate by crate, like the foods (LiveFish): made at the maker's house, carried
## to a store house or stall, bought there. Rules only, no drawing. Numbers: data/real_carry.json live_goods. What is bought here is what the families' needs and the rent go by (field_daily._live_join).
##
## Names: a crate goes by the records' key. TRAP: "wood" is two goods. Timber is "wood" (in the town's stock, not live yet); firewood is "fuel" here and in the records, but "wood" in the day's sum
## (trades.json goods.wood). key_of and sum_name turn one into the other; no live place may ever hold "wood" while timber is not live.
##
## Buying (rule 9 of the plan): it costs no extra walk. Whoever is at a stall for food takes one crate of each of these on the same walk; who has not been out by noon buys then, unseen, and so does
## who found nothing, as soon as a crate has come. Only what really lies there can be bought. A family buys one crate of each a day, at the nearest place in its reach that has one.
## The plan (LiveFish T.plan) has: buys = {good: [[effort, house, families, [places, the nearest first]], ...]}, the nearest house first. T has: bought = {good: {family: true}} today, bought_last = the day before,
## knows = the families that were here at the last sunrise.

static func cfg() -> Dictionary:
	RealCarry.ready()
	return RealCarry.cfg.get("live_goods", {})


## The records' keys of these goods ([] = none is live: they all go by the day's sum).
static func keys() -> Array:
	return cfg().get("goods", []) if RealCarry.on and NewTime.on and LiveFish.on() else []


static func has(key: String) -> bool:
	return keys().has(key)


static func key_of(sum_good: String) -> String:
	return "fuel" if sum_good == "wood" else sum_good


static func sum_name(key: String) -> String:
	return "wood" if key == "fuel" else key


## Which goods go before others when hands are short (rule 3; carrying.json order): 1 food, 2 building materials, 3 the rest.
static func class_of(key: String) -> int:
	return 3 if (cfg().get("goods", []) as Array).has(key) else 1


# ---------------------------------------------------------------- the plan

## The landings and the buyers of the day. way(a, b) = effort between two spots; cart(a, b) = can a cart go there.
static func plan(tid: int, w: Dictionary, P: Dictionary, at_of: Dictionary, at_key: Dictionary, key_for: Callable, way: Callable, deliver: Callable) -> void:
	var fams := {}                                            # house#good -> its families that work at it
	for m in w.get("makers", []):
		if has(key_of(str(m.good))) and not bool(m.get("stored", false)):
			fams["%s#%s" % [str(m.id), key_of(str(m.good))]] = int(m.n)
	var by := {}
	var land := func(house: String, good: String) -> Dictionary:
		var k := house + "#" + good
		if not by.has(k):
			by[k] = {"house": k, "at": at_of[house], "n": 0, "own": range(int(fams.get(k, 0))).map(func(f): return "%s/%d" % [house, f]), "fams": int(fams.get(k, 1)), "to": "", "good": good, "park": "house",
				"row": 0.0, "eff": INF, "hour": LiveFish.ready_hour(house, good), "ashore": LiveFish.ready_hour(house, good), "keep": 0}
			P.landings.append(by[k])
		return by[k]
	for tr in w.get("trips", []):
		var g := key_of(str(tr.good))
		if not has(g) or not at_of.has(str(tr.id)):
			continue
		var to: String = key_for.call("store" if tr.has("store") else "stall", int(tr.get("store", tr.get("stall", -1))))
		if not at_key.has(to):
			continue
		var own_choice: String = deliver.call(str(tr.id), g)
		if own_choice != "" and P.places.has(own_choice):
			to = own_choice
		var L: Dictionary = land.call(str(tr.id), g)
		L.n = int(tr.n)
		L.to = to
		L.eff = way.call(L.at, at_key[to])
	for hp in w.get("heaps", []):                             # no stall or store house in reach: it lies at his door; a boat route or the trading ship takes it from there
		var g := key_of(str(hp.good))
		if has(g) and at_of.has(str(hp.id)):
			var L: Dictionary = land.call(str(hp.id), g)
			L.n = int(hp.n)
			L.keep = 1 << 30
	var T: Dictionary = LiveFish.towns.get(tid, {"places": {}})
	for d in w.get("doors", []):                              # A2: in the smallest towns the neighbours fetch it at the maker's own door: what they want of it stays there, on his heap
		var g := key_of(str(d.good))
		if has(g) and int(d.sold) > 0 and at_of.has(str(d.door)):
			var L: Dictionary = land.call(str(d.door), g)
			L.keep = maxi(int(L.keep), int(d.sold))
			L.n = int(L.n) + maxi(0, int(d.sold) - LiveFish.held_food(T, "land:" + str(L.house), g))
	var buys := {}
	for g0 in w.get("buys", {}):
		var g := key_of(str(g0))
		if not has(g):
			continue
		var all := {}
		for b in w.buys[g0]:                                   # [effort, stall (its service) or the maker's house, house, families]; the nearest first
			var place: String = "land:%s#%s" % [str(b[1]), g] if b[1] is String else str(key_for.call("stall", int(b[1])))
			if not all.has(b[2]):
				all[b[2]] = [float(b[0]), str(b[2]), int(b[3]), []]
			if not (all[b[2]][3] as Array).has(place):
				(all[b[2]][3] as Array).append(place)
		buys[g] = all.values()
	P["buys"] = buys


## A town whose goods went by the day's sum until now: what it had left of them lies in its first store house (else at the first stall) from now on.
static func take_over(T: Dictionary, book: Dictionary, P: Dictionary) -> void:
	if T.has("goods_live") or keys().is_empty():
		return
	T["goods_live"] = true
	var had := Keeping.carried(book)
	for g in keys():
		var n := int(had.get(sum_name(g), 0))
		var at := ""
		for li in P.get("links", []):
			if (li.goods as Array).has(g) and (at == "" or str(li.from) < at):
				at = str(li.from)
		for b in P.get("buys", {}).get(g, []):
			at = str(b[3][0]) if at == "" else at
		if n > 0 and at != "":
			LiveFish._put(T, at, [[n, int(T.day), g]])
			T.count.start = int(T.count.start) + n
			(T.get_or_add("had", {}) as Dictionary)[g] = n


# ---------------------------------------------------------------- buying

static func bought(T: Dictionary, good: String, fam: String) -> bool:
	return (T.get("bought", {}).get(good, {}) as Dictionary).has(fam)


static func _got(T: Dictionary, good: String, fam: String) -> void:
	((T.get_or_add("bought", {}) as Dictionary).get_or_add(good, {}) as Dictionary)[fam] = true
	T.count.eaten = int(T.count.eaten) + 1                      # (used up: this is the end of the crate's way)


## The maker's own families have theirs from what they make.
static func own(T: Dictionary, L: Dictionary) -> void:
	for f in L.get("own", []):
		_got(T, str(L.good), str(f))


## One family wants one crate of a good: from the nearest of these places that has one, if its market may still sell it.
static func _buy(T: Dictionary, D: LiveDay, good: String, fam: String, places: Array) -> bool:
	for p in places:
		if LiveFish.held_food(T, p, good) <= 0 or LiveFish._cap_left(T, p, good, "sold") <= 0:
			continue
		var got := LiveFish._take(T.places[p], 1, good)
		LiveFish._cap_note(T, p, good, "sold", 1)
		LiveFish._tell(T, "bought", got)
		_got(T, good, fam)
		D.look[p] = true
		if D.landing_of.has(str(p).trim_prefix("land:")):
			D.look[str(D.landing_of[str(p).trim_prefix("land:")].get("to", ""))] = true   # (nothing more may be coming there now)
		return true
	return false


## Somebody of this family is at the market for food: the rest of its shopping.
static func walk(T: Dictionary, D: LiveDay, fam: String) -> void:
	var house := fam.get_slice("/", 0)
	for g in D.buys_of.get(house, {}):
		if not bought(T, g, fam):
			_buy(T, D, g, fam, D.buys_of[house][g])


## From noon on: everybody who has none yet, the nearest first, as far as it goes.
static func rest_of(T: Dictionary, D: LiveDay, good: String) -> void:
	for b in T.plan.get("buys", {}).get(good, []):
		if not (b[3] as Array).any(func(p): return LiveFish.held_food(T, p, good) > 0):
			continue
		for f in int(b[2]):
			var fam := "%s/%d" % [str(b[1]), f]
			if not bought(T, good, fam) and not _buy(T, D, good, fam, b[3]):
				break


static func from_noon(t: float) -> bool:
	return t >= float(RealCarry.cfg.fish.others_from_hour) - 0.0001


## How many families still want this good and have this place as their nearest.
static func want_at(T: Dictionary, place: String, good: String) -> int:
	var n := 0
	for b in T.plan.get("buys", {}).get(good, []):
		if str(b[3][0]) == place:
			for f in int(b[2]):
				n += 0 if bought(T, good, "%s/%d" % [str(b[1]), f]) else 1
	return n


## Sunrise: a new day of buying.
static func new_day(T: Dictionary) -> void:
	T["bought_last"] = T.get("bought", {})
	T["bought"] = {}
	T["knows"] = {}
	for g in T.plan.get("buys", {}):
		for b in T.plan.buys[g]:
			for f in int(b[2]):
				T.knows["%s/%d" % [str(b[1]), f]] = true


## Who has each of these goods, for the families' needs (w = the day's sum, Trades.work): who bought it today or the day before; the makers' own families as the sum says; and a family that came
## since the last sunrise what the sum would give it (it brought the first).
static func join(T: Dictionary, w: Dictionary) -> void:
	var makers := {}
	for m in w.get("makers", []):
		if has(key_of(str(m.good))) and not bool(m.get("stored", false)):
			makers["%s#%s" % [str(m.id), str(m.good)]] = true
	for g in keys():
		var s := sum_name(g)
		if not w.had.has(s):
			continue
		var was: Dictionary = w.had[s]
		var now := {}
		for f in was:
			if makers.has("%s#%s" % [str(f).get_slice("/", 0), s]) or not T.get("knows", {}).has(f):
				now[f] = was[f]
		for day in ["bought_last", "bought"]:
			for f in T.get(day, {}).get(g, {}):
				if not now.has(f):
					now[f] = was.get(f, str(Trades.cfg.goods[s].from))
		w.had[s] = now
		w.supplied[str(Trades.cfg.goods[s].need)] = now.duplicate()
