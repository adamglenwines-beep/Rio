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


static var _all := []                                        # (put together once: it is asked for with every crate)

## The records' keys of these goods ([] = none is live: they all go by the day's sum).
static func keys() -> Array:
	if not (RealCarry.on and NewTime.on and LiveFish.on()):
		return []
	if StockLive.goods().is_empty():
		return cfg().get("goods", [])
	if _all.is_empty():
		_all = (cfg().get("goods", []) as Array) + (cfg().get("from_stock", []) as Array)
	return _all


static func has(key: String) -> bool:
	return keys().has(key)


static func key_of(sum_good: String) -> String:
	return "fuel" if sum_good == "wood" else sum_good


static func sum_name(key: String) -> String:
	return "wood" if key == "fuel" else key


## Which goods go before others when hands are short (rule 3; carrying.json order): 1 food, 2 building materials, 3 the rest.
static func class_of(key: String) -> int:
	var own: Dictionary = cfg().get("class", {})
	if own.has(key):                                           # step 9: firewood goes with the building materials: a cold house is worse than a late one
		return int(own[key])
	Carrying.ready()
	if (Carrying.cfg.get("order", {}).get("materials", []) as Array).has(key):   # step 4: stone, timber, clay, tiles, lime
		return 2
	return 1 if NewTime.foods().has(key) else 3


# ---------------------------------------------------------------- the plan

## The landings and the buyers of the day. way(a, b) = effort between two spots; cart(a, b) = can a cart go there.
static func plan(tid: int, w: Dictionary, P: Dictionary, at_of: Dictionary, at_key: Dictionary, key_for: Callable, way: Callable, deliver: Callable, breathe := Callable()) -> void:   # (breathe: DAYEND1, field_daily._plan_breathe)
	var fams := {}                                            # house#good -> its families that work at it
	for m in w.get("makers", []):
		if has(key_of(str(m.good))) and not bool(m.get("stored", false)):
			fams["%s#%s" % [str(m.id), key_of(str(m.good))]] = int(m.n)
	var by := {}
	var land := func(house: String, good: String) -> Dictionary:
		var k := house + "#" + good
		if not by.has(k):
			by[k] = {"house": k, "at": at_of[house], "n": 0, "own": [] if Furniture.lasts(good) > 0 else range(int(fams.get(k, 0))).map(func(f): return "%s/%d" % [house, f]), "fams": int(fams.get(k, 1)), "to": "", "good": good, "park": "house",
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
		if breathe.is_valid() and await breathe.call():
			return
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
	for k in T.places:                                        # O11 step 7: it lies at the door of a maker who makes nothing today, as he has enough there: a boat still fetches it
		var hk := str(k).trim_prefix("land:")
		if str(k).begins_with("land:") and has(hk.get_slice("#", 1)) and not by.has(hk) and at_of.has(hk.get_slice("#", 0)) and LiveFish.held_food(T, str(k), hk.get_slice("#", 1)) > 0:
			(land.call(hk.get_slice("#", 0), hk.get_slice("#", 1)) as Dictionary).keep = 1 << 30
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
		if (w.get("asked_only", {}) as Dictionary).has(str(g0)):   # TRADE1: only so many families of each house, its upper ones, buy this (Trades.work)
			var few := {}
			for h in all:
				few[h] = int(all[h][2])
			(P.get_or_add("few", {}) as Dictionary)[g] = few
	P["buys"] = buys
	Furniture.plan(T, w, P, key_for)                                    # O16: furniture is fetched at its maker's door


## O11 step 9: who fetches for each stall besides the town's carriers (a link's keep): an adult of the family that keeps it; where nobody keeps it (the wood store) one of each family that makes what it
## sells. Without this a town whose last plain families had become makers and sellers had food and firewood in its store houses, and nobody took it to the stalls. stalls: w.stalls with their places [[key, stall], ...].
static func keepers(w: Dictionary, P: Dictionary, stalls: Array) -> void:
	if not bool(cfg().get("keepers", false)):
		return
	var by := {}                                               # stall|good -> the names of those who fetch for it
	for s in stalls:
		var good := key_of(str(s[1].good))
		var ids := []
		if str(s[1].get("seller", "")) != "":
			ids.append("s1:" + str(s[1].seller))
		else:
			for m in w.get("makers", []):
				if key_of(str(m.good)) == good and not bool(m.get("stored", false)):
					for f in int(m.n):
						ids.append("p1:%s%s" % [str(m.id), "" if f == 0 else ":%d" % f])
		by["%s|%s" % [str(s[0]), good]] = ids
	for li in P.links:
		var k := "%s|%s" % [str(li.to), str((li.goods as Array)[0])]
		if not (by.get(k, []) as Array).is_empty() and StockLive.is_store(str(li.from)):
			li["keep"] = by[k]


## A town whose goods went by the day's sum until now: what it had left of them lies in its first store house (else at the first stall) from now on.
static func take_over(T: Dictionary, book: Dictionary, P: Dictionary) -> void:
	if T.has("goods_live") or keys().is_empty():
		return
	T["goods_live"] = true
	var had := Keeping.carried(book)
	for g in cfg().goods:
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


## The maker's own families have theirs from what they make.
static func own(T: Dictionary, L: Dictionary) -> void:
	for f in L.get("own", []):
		_got(T, str(L.good), str(f))
		T.count.eaten = int(T.count.eaten) + 1                  # (used up: this is the end of the crate's way)


## Can a family have some of this good here: a crate, or what is left in an open one (step 4: a crate of plain cloth serves many families: T.open)?
static func _some(T: Dictionary, D: LiveDay, place: String, good: String) -> bool:
	return D.have(place).get(good, 0) > 0 or int(T.get("open", {}).get(place + "|" + good, 0)) > 0


## One family wants one crate of a good: from the nearest of these places that has one, if its market may still sell it.
static func _buy(T: Dictionary, D: LiveDay, good: String, fam: String, places: Array) -> bool:
	for p in places:
		if not _some(T, D, p, good) or LiveFish._cap_left(T, p, good, "sold") <= 0:
			continue
		var each: int = D.sold.get(good, 1)
		var begun: String = str(p) + "|" + good
		if int(T.get("open", {}).get(begun, 0)) > 0:               # step 4: out of the crate that is open
			T.open[begun] = int(T.open[begun]) - 1
			LiveFish._cap_note(T, p, good, "sold", 1)
			_got(T, good, fam)
			return true
		var got := LiveFish._take(T.places[p], 1, good)
		D.taken(p, got)
		if each > 1:
			(T.get_or_add("open", {}) as Dictionary)[begun] = each - 1
		T.count.eaten = int(T.count.eaten) + 1                  # (used up: this is the end of the crate's way)
		StockLive.sold(D, str(p), good)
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
	var buys := D.buys_of(house)
	var few: Dictionary = T.plan.get("few", {})
	for g in buys:
		if not few.is_empty() and few.has(g) and int(fam.get_slice("/", 1)) >= int(few[g].get(house, 0)):   # TRADE1
			continue
		if not bought(T, g, fam):
			_buy(T, D, g, fam, buys[g])


## From noon on: everybody who has none yet, the nearest first, as far as it goes.
static func rest_of(T: Dictionary, D: LiveDay, good: String) -> void:
	for b in T.plan.get("buys", {}).get(good, []):
		var some := false
		for p in b[3]:
			some = some or _some(T, D, p, good)
		if not some:
			continue
		for f in int(b[2]):
			var fam := "%s/%d" % [str(b[1]), f]
			if not bought(T, good, fam) and not _buy(T, D, good, fam, b[3]):
				break


static func from_noon(t: float) -> bool:
	return t >= float(RealCarry.cfg.fish.others_from_hour) - 0.0001


## How many crates of this good are still wanted by the families that have this place as their nearest.
static func want_at(T: Dictionary, place: String, good: String) -> int:
	var have: Dictionary = T.get("bought", {}).get(good, {})
	var n := 0
	for f in LiveDay.of(T).wanters(place, good):
		if not have.has(f):
			n += 1
	return ceili(float(n) / float(LiveDay.of(T).sold.get(good, 1)))


## Sunrise: a new day of buying.
static func new_day(T: Dictionary) -> void:
	T["bought_last"] = T.get("bought", {})
	T["bought"] = {}
	T["knows"] = {}
	Furniture.new_day(T)                                       # O16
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
		if not w.had.has(s) or Furniture.lasts(s) > 0:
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
	Furniture.join(T, w)                                       # O16
