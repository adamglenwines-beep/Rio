class_name BuildLive
extends RefCounted
## O11 step 6 (28 Dec 2026): building is supplied by the town's own carriers: homes going up, houses made bigger, quays, piers, breakwalls and terraces begun before all their stone is there, new towns by land.
## Rules only, no drawing. Numbers: data/real_carry.json live_build.
##
## An ORDER is what one building site wants: {"town", "kind": up (a house made bigger) / home / site (quay, pier, breakwall, terrace) / found (a new town), "id": the house or "", "at", "no": begun as the how
## many-th, "need": {good: n}, "fresh": what was ordered since the last live hour, "came": {good: n}, "parts": {origin: pieces} of its stone ...}. Its key, "site:<x,z>", is also the place where its crates lie.
##   1. Ordered: the town pays at once, the number of the stock falls, so nothing else can spend it (rule 7). At the next live hour the crates are set aside: from "store:<n>" (or the heap) to
##      "aside:<x,z of the store>#<site>". They have not moved a metre, but they are this site's and no longer the stock's.
##   2. Whoever carries takes them to the site, as class 2 (building materials), the site begun first first (WhoCarries, LiveFish._store_legs). When nobody has come for 3 hours (works_live fetch_after_h) those who need it
##      fetch it by hand: the families of the house, or two masons where there is no house (rule 5). So nothing stops for ever.
##   3. A house: its crates lie at the site until it is finished (used). A quay, pier, breakwall, terrace or new town: what came is built in (pour).
##   4. Called off or taken down: what is still in the store is the stock's again at once, who is on the road turns round, what lies at the site is carried back (rule 8).
## The look-ahead of the arrows plays on copies of T and never comes here.

static var orders := {}
static var paid := {}                  # town -> [{good: n}]: homes paid for whose family has no house yet (field_daily.arrive, plot_field.refresh)
static var next := 1


static func cfg() -> Dictionary:
	RealCarry.ready()
	return RealCarry.cfg.get("live_build", {})


static func on() -> bool:
	return bool(cfg().get("on", false)) and not StockLive.goods().is_empty()


static func reset() -> void:
	orders = {}
	paid = {}
	next = 1


static func to_save() -> Dictionary:
	return {"orders": orders.duplicate(true), "paid": paid.duplicate(true), "next": next}


static func from_save(d) -> void:
	reset()
	if d is Dictionary:
		orders = d.get("orders", {})
		paid = d.get("paid", {})
		next = int(d.get("next", 1))


## Plots that moved a little keep their orders (Play.follow_plots).
static func rekey(moved: Dictionary) -> void:
	for k in orders:
		if moved.has(orders[k].id):
			orders[k].id = str(moved[orders[k].id])


# ---------------------------------------------------------------- orders

static func _name(at: Vector2) -> String:
	return "%d,%d" % [roundi(at.x), roundi(at.y)]


## A building site begins. need: {good: n}, paid for already. Returns its key.
static func order(town: int, kind: String, id: String, at: Vector2, need: Dictionary, more := {}) -> String:
	var key := "site:" + _name(at)
	var sites: Dictionary = LiveFish.towns.get(town, {}).get("sites", {})
	while orders.has(key) or sites.has(key):                  # (two at one house, or one was called off here and its crates still lie there)
		key += "+"
	orders[key] = {"key": key, "town": town, "kind": kind, "id": id, "at": at, "no": next, "need": {}, "fresh": {}, "came": {}, "parts": {}}
	orders[key].merge(more)
	next += 1
	ask(key, need)
	return key


## More is ordered for a site. parts: of which quarries the stone is.
static func ask(key: String, need: Dictionary, parts := {}) -> void:
	var o: Dictionary = orders[key]
	for g in need:
		if int(need[g]) > 0 and StockLive.has(str(g)):          # (what is not carried live is simply there)
			o.need[str(g)] = int(o.need.get(str(g), 0)) + int(need[g])
			o.fresh[str(g)] = int(o.fresh.get(str(g), 0)) + int(need[g])
	for p in parts:
		o.parts[p] = int(o.parts.get(p, 0)) + int(parts[p])


## Has everything that was ordered for this site come? (An order that is no more has all it needs.)
static func supplied(key: String) -> bool:
	return not orders.has(key) or share(key) >= 1.0


## How much of it has come, 0 to 1.
static func share(key: String) -> float:
	var o: Dictionary = orders.get(key, {})
	var all := 0
	var came := 0
	for g in o.get("need", {}):
		all += int(o.need[g])
		came += mini(int(o.need[g]), int(o.came.get(g, 0)))
	return 1.0 if all <= 0 else float(came) / float(all)


## The order of the home that is going up on this plot, the one with stages to be seen first; {} = none.
static func home(id: String) -> Dictionary:
	for k in orders:
		if orders[k].kind == "home" and orders[k].id == id and not bool(orders[k].get("stands", false)):
			return orders[k]
	return {}


## A family has moved in that was paid for: its house wants stone and wood. stands: the house was there already (the family takes one of its floors), nothing is seen to go up.
static func housed(town: int, id: String, at: Vector2, stands: bool) -> void:
	var due: Array = paid.get(town, [])
	if due.is_empty():
		return
	var need: Dictionary = due.pop_front()
	if not need.is_empty():
		order(town, "home", id, at, need, {"stands": stands, "t": 0.0, "day": Records.today})


## The site is finished: what lies there is built in.
static func used(key: String) -> void:
	if orders.has(key):
		pour(key)
		var T: Dictionary = LiveFish.towns.get(int(orders[key].town), {})
		T.get("sites", {}).erase(key)
		T.get("places", {}).erase(key)
		orders.erase(key)


## What lies at the site is built in now: {good: n}. (Its stone leaves o.parts in "poured".)
## HARB1: only = no more than this of each good ({good: n}; empty = all).
static func pour(key: String, only := {}) -> Dictionary:
	var out := {}
	var o: Dictionary = orders.get(key, {})
	var T: Dictionary = LiveFish.towns.get(int(o.get("town", -1)), {})
	for b in T.get("places", {}).get(key, []):
		out[LiveFish.food_of(b)] = int(out.get(LiveFish.food_of(b), 0)) + int(b[0])
	for g in (out.keys() if not only.is_empty() else []):
		out[g] = mini(int(out[g]), int(only.get(g, 0)))
		if int(out[g]) <= 0:
			out.erase(g)
	for g in out:
		LiveFish._take(T.places[key], int(out[g]), g)
		T.count.eaten = int(T.count.eaten) + int(out[g])
	o["came"] = {}
	o["poured"] = Origins.take(o.get("parts", {}), int(out.get("stone", 0)))
	for g in out:                                             # (what has been built in is wanted no more)
		o.need[g] = int(o.need.get(g, 0)) - int(out[g])
	return out


## HARB1: what lies at a site now: {good: n}.
static func lies(key: String) -> Dictionary:
	var out := {}
	for b in (LiveFish.towns.get(int(orders.get(key, {}).get("town", -1)), {}) as Dictionary).get("places", {}).get(key, []):
		out[LiveFish.food_of(b)] = int(out.get(LiveFish.food_of(b), 0)) + int(b[0])
	return out


## HARB1: a boat puts goods down at a site: they are this site's from the first moment, and lie there already.
static func brought(f, tid: int, T: Dictionary, key: String, good: String, n: int, parts := {}) -> void:
	var o: Dictionary = orders[key]
	o.need[good] = int(o.need.get(good, 0)) + n
	Origins.pour(parts, o.parts)
	(T.get_or_add("sites", {}) as Dictionary)[key] = {"at": o.at}
	LiveFish._put(T, key, [[n, int(T.day), good]])
	T.count.start = int(T.count.start) + n
	_patch(f, tid, T, key)


# ---------------------------------------------------------------- the store houses

## A town's store houses, or its heap: [[key, spot], ...].
static func stores_of(f, tid: int) -> Array:
	var out := []
	for i in f.services.size():
		var s: Dictionary = f.services[i]
		if int(s.get("town", 0)) == tid and Trades.cfg.get("stores", {}).has(str(s.kind)) and not s.has("site"):
			var known := {}
			for so in (f.trade_by if "trade_by" in f else {}).get(tid, {}).get("stores", []):    # (how far each house is from it, as the day's sum knows)
				if str(so.key) == str(s.at):
					known = so.get("way_from", {})
			out.append(["store:%d" % i, s.at, known])
	return out if not out.is_empty() else [[StockLive.HEAP, f.heap_spot(tid)]]


## The same, the shortest way to this spot first (`id`: the house it is at, "" = none).
static func _by_way(f, stores: Array, at: Vector2, id := "") -> Array:
	return StockLive.by_way(stores, at, f.build_way, id)


static func _aside(store: Vector2, key: String) -> String:
	return "aside:%s#%s" % [_name(store), key.substr(5)]


## The places where crates of this site are set aside.
static func _asides(T: Dictionary, key: String) -> Array:
	var end := "#" + key.substr(5)
	return T.places.keys().filter(func(k): return str(k).begins_with("aside:") and str(k).ends_with(end) and not (T.places[k] as Array).is_empty())


## How many crates of this site are set aside and not yet on the road.
static func waits(key: String) -> int:
	var o: Dictionary = orders.get(key, {})
	var T: Dictionary = LiveFish.towns.get(int(o.get("town", -1)), {})
	var n := 0
	for g in o.get("fresh", {}):
		n += int(o.fresh[g])
	if not T.is_empty():
		for k in _asides(T, key):
			n += LiveFish.held(T, k)
	return n


## The sites of a town for which nobody has come for a long time (late_h).
static func late(tid: int) -> Array:
	var T: Dictionary = LiveFish.towns.get(tid, {})
	if T.is_empty():
		return []
	return orders.keys().filter(func(key): return int(orders[key].town) == tid and _asides(T, key).any(func(k): return (T.places[k] as Array).any(func(b):
		return float(T.hour) - LiveFish.since(T, k, LiveFish.food_of(b)) >= float(cfg().late_h))))


# ---------------------------------------------------------------- the live hours

static func _any_fresh() -> bool:
	for key in orders:
		if not orders[key].fresh.is_empty():
			return true
	return false


## The live hours of a town are about to move on (field_daily._live_hours): what was ordered since is set aside.
static func before(f, tid: int, T: Dictionary, book: Dictionary) -> void:
	if not T.get("changed", false) and not T.has("sites_look") and not _any_fresh():   # (nearly always; asked at every step)
		return
	if not on() or not StockLive._ready_for(T):
		return
	if bool(T.get("changed", false)) or T.has("sites_look"):    # (a new plan: something may have been taken down)
		T["sites_look"] = true
		if gone(f, tid):
			_rehome(f, tid, T)
			for key in (T.get("sites", {}) as Dictionary).keys():
				if not orders.has(key) and LiveFish.held(T, key) == 0 and not T.loads.any(func(ld): return str(ld.to) == key):   # called off, and all of it is back
					T.sites.erase(key)
					T.places.erase(key)
			T.erase("sites_look")
	for key in orders:
		var o: Dictionary = orders[key]
		if int(o.town) == tid and not (o.fresh as Dictionary).is_empty():
			_set_aside(f, tid, T, book, key)


## The crates of an order: out of the stock's, the nearest store house first. They are what lies there and is not the stock's any more (the number fell when it was paid for); what the carriers' count has
## already let go for it (StockLive.settle), or what only came into the stock by its number since, is counted in anew.
static func _set_aside(f, tid: int, T: Dictionary, book: Dictionary, key: String) -> void:
	var o: Dictionary = orders[key]
	var stores := _by_way(f, stores_of(f, tid), o.at, str(o.id))
	var there := StockLive.in_stores(T)
	for g in o.fresh:
		var n := int(o.fresh[g])
		var may := clampi(int(there.get(g, 0)) - Stock.lying(book, g), 0, n)
		for s in stores:
			var got := LiveFish._take(T.places.get(s[0], []), mini(may, LiveFish.held_food(T, s[0], g)), g)
			if not got.is_empty():
				may -= LiveFish._sum(got)
				n -= LiveFish._sum(got)
				LiveFish._put(T, _aside(s[1], key), got)
		if n > 0:
			LiveFish._put(T, _aside(stores[0][1], key), [[n, int(T.day), g]])
			T.count.start = int(T.count.start) + n
	o.fresh = {}
	(T.get_or_add("sites", {}) as Dictionary)[key] = {"at": o.at}
	StockLive.moved(T)
	_patch(f, tid, T, key)


## A store house is gone: what was set aside in it now lies in the nearest other (or on the heap).
static func _rehome(f, tid: int, T: Dictionary) -> void:
	var stores := []
	for k in T.places.keys():
		if not str(k).begins_with("aside:"):
			continue
		if stores.is_empty():
			stores = stores_of(f, tid)
		var from: String = str(k).substr(6).get_slice("#", 0)
		if (T.places[k] as Array).is_empty():
			T.places.erase(k)
		elif not stores.any(func(s): return _name(s[1]) == from):
			var key: String = "site:" + str(k).get_slice("#", 1)
			if orders.has(key):
				var items: Array = T.places[k]
				T.places.erase(k)
				LiveFish._put(T, _aside(_by_way(f, stores, orders[key].at, str(orders[key].id))[0][1], key), items)
				_patch(f, tid, T, key)


## The live hours have moved on: what has come to each site.
static func after(f, tid: int, T: Dictionary, _book: Dictionary) -> void:
	if orders.is_empty():
		return
	var D := LiveDay.kept(T)
	var all := D == null or D.sites_all
	if not all and D.sites.is_empty() and orders.values().all(func(o): return o.kind == "up"):
		return
	if not on():
		return
	for key in orders.keys():
		var o: Dictionary = orders[key]
		if int(o.town) != tid or o.kind == "up" and not all and not D.sites.has(key):   # (a house made bigger changes only when something comes; the others look at the day too)
			continue
		if o.kind == "found":                                   # a new town: laid down at its well as it comes
			if LiveFish.held(T, key) > 0:
				f.found_got(key)
			continue
		if o.kind == "site":                                    # a quay and the like: built in at dawn (field_daily.harbour_sites_day)
			continue
		var was := share(key)
		o.came = {}
		for b in T.places.get(key, []):
			o.came[LiveFish.food_of(b)] = int(o.came.get(LiveFish.food_of(b), 0)) + int(b[0])
		if o.kind == "up":
			if was < 1.0 and share(key) >= 1.0:
				BuildingWorks.version += 1
		elif share(key) >= 1.0 and (bool(o.stands) or not f.stages_on() or int(o.day) < Records.today - 1):   # (a home whose going up is not seen; one that is, is finished by field_drawing._build_sites)
			used(key)
	if D != null:
		D.sites_all = false
		D.sites.clear()


# ---------------------------------------------------------------- the plan

## The plan of a town's day is made (field_daily.live_plan): the ways to every site and back from those called off. It writes into P only: v1.487 makes a plan several times before one is kept (ways_missing).
static func plan(f, tid: int, _w: Dictionary, P: Dictionary, _stores: Array, _way: Callable) -> void:
	var T: Dictionary = LiveFish.towns.get(tid, {})
	if not on() or T.is_empty():
		return
	for key in (T.get("sites", {}) as Dictionary).keys():
		_lay(f, tid, T, P, key)


## The house or the thing an order was for is no longer there. False: it cannot be told now.
static func gone(f, tid: int) -> bool:
	if f.rules_due() or not SaveGame.pending.is_empty():       # (the houses are being worked out just now)
		return false
	var ids := {}
	var keys := {}
	for h in f.plots.houses:
		if str(h.get("kind", "")) != "annex":
			ids[f.house_id(h)] = true
	for s in f.services + Terraces.walls:
		if s.has("site"):
			keys[str((s.site as Dictionary).get("key", ""))] = true
	for id in BuildingWorks.list.keys():
		if int(BuildingWorks.list[id].get("town", 0)) == tid and not ids.has(str(id)):
			f.works_call_off(str(id))
	for key in orders.keys():
		var o: Dictionary = orders[key]
		if int(o.town) == tid and not (ids.has(o.id) if o.id != "" else keys.has(key)):
			call_off(f, key)
	return true


## The ways of one site in the plan P. Returns the links that are new in it.
static func _lay(f, tid: int, T: Dictionary, P: Dictionary, key: String) -> Array:
	var out := []
	var S: Dictionary = T.sites[key]
	var o: Dictionary = orders.get(key, {})
	var back := o.is_empty()
	if back and LiveFish.held(T, key) == 0 and not T.loads.any(func(ld): return str(ld.to) == key):   # called off, and all of it is back
		return out
	var add := func(from: String, to: String, a: Vector2, b: Vector2, store: String) -> void:
		var spots: Dictionary = P.get_or_add("spots", {})
		spots[from if not back else key] = a
		for k in [from, to]:
			if not (P.places as Array).has(k):
				P.places.append(k)
		var goods := {}
		for c in T.places.get(from, []):
			goods[LiveFish.food_of(c)] = true
		for g in goods:
			if P.links.any(func(li): return str(li.from) == from and str(li.to) == to and str(li.goods[0]) == g):
				continue
			var li := {"from": from, "to": to, "eff": f.build_way(a, b, str(o.get("kind", ""))), "cart": f._cart_way(a, b), "goods": [g], "cls": 2, "of": store if not back else "",
				"turn": orders.values().filter(func(x): return int(x.town) == tid and int(x.no) < int(o.no)).size() if not back else 0, "own": _own(f, o, key), "wait": from,
				"mules": int(Carrying.locks(Towns.book(tid)).get(Carrying.key_service(a), 0)) if store.begins_with("store:") and not back else 0}
			if f.has_method("lay_who"):                              # O12
				f.lay_who(tid, P, li, a, b)
			P.links.append(li)
			out.append(li)
	(P.get_or_add("spots", {}) as Dictionary)[key] = S.at
	if not (P.places as Array).has(key):
		P.places.append(key)
	var stores := stores_of(f, tid)
	if back:
		var s: Array = _by_way(f, stores, S.at)[0]
		add.call(key, str(s[0]), S.at, s[1], str(s[0]))
	else:
		for k in _asides(T, key):
			for s in stores:
				if _aside(s[1], key) == k:
					add.call(k, key, s[1], S.at, str(s[0]))
					break
	return out


## Those who need it: an adult of every family of the house; where there is no house two masons.
static func _own(f, o: Dictionary, key: String) -> Array:
	if str(o.get("id", "")) == "":
		return range(int(cfg().masons)).map(func(i): return "mason:%s:%d" % [key.substr(5), i])
	var fams := 1
	for h in f.plots.houses:
		if str(h.get("kind", "")) != "annex" and f.house_id(h) == str(o.id):
			fams = maxi(1, int(h.get("families", 1)))
	return range(fams).map(func(n): return "p1:%s%s" % [o.id, "" if n == 0 else ":%d" % n])


## The ways of one site join the plan that is in force: no new plan is made for it.
static func _patch(f, tid: int, T: Dictionary, key: String) -> void:
	var D := LiveDay.kept(T)
	for li in _lay(f, tid, T, T.plan, key):
		if D != null and not bool(T.get("changed", false)):     # (with a new plan everything is made afresh in a moment)
			D.add_link(li)


# ---------------------------------------------------------------- called off

## The site is given up. What still lies in the store is the town's again at once: returned as {good: n} and put into the stock here. The rest comes back by carrier.
static func call_off(f, key: String) -> Dictionary:
	var at_once := {}
	if not orders.has(key):
		return at_once
	var o: Dictionary = orders[key]
	var tid := int(o.town)
	var T: Dictionary = LiveFish.towns.get(tid, {})
	for g in o.fresh:
		at_once[g] = int(o.fresh[g])
	orders.erase(key)
	if not T.is_empty():
		var stores := _by_way(f, stores_of(f, tid), o.at, str(o.id))
		for k in _asides(T, key):
			var into: Array = stores[0]
			for s in stores:
				if _aside(s[1], key) == k:
					into = s
			for b in T.places[k]:
				at_once[LiveFish.food_of(b)] = int(at_once.get(LiveFish.food_of(b), 0)) + int(b[0])
			var items: Array = T.places[k]
			T.places.erase(k)
			LiveFish._put(T, str(into[0]), items)
		_turn_round(T, key, str(stores[0][0]))
		if (T.get("sites", {}) as Dictionary).has(key):
			T.sites[key]["parts"] = o.parts                        # (of which quarry the stone is that is carried back)
	var b := Towns.book(tid)
	for g in at_once:
		if int(at_once[g]) > 0:
			Stock.put(b, g, int(at_once[g]), "back", Origins.take(o.parts, int(at_once[g])) if g == "stone" and not (o.parts as Dictionary).is_empty() else (str(b.get("stone_origin", "plain")) if g == "stone" else null))
			Records.note(int(b.id), g, "back", int(at_once[g]))
	if not T.is_empty() and (T.get("sites", {}) as Dictionary).has(key):
		_patch(f, tid, T, key)
	return at_once


## Who is on the road to it turns round where he is, for this store house.
static func _turn_round(T: Dictionary, key: String, store: String) -> void:
	var now := float(T.hour)
	var D := LiveDay.kept(T)
	if D != null:
		D.road()
	for ld in T.loads:
		if str(ld.to) != key:
			continue
		if ld.has("round"):                                      # O6: he goes on to his other stops, and these come home with him
			Rounds.rides_home(T, ld, store)
			ld.from = key
			if D != null:
				D.sent(float(ld.arrive))
			continue
		var gone_ := clampf(now - float(ld.left), 0.0, float(ld.arrive) - float(ld.left))
		var whole := float(ld.arrive) - float(ld.left)
		ld.from = key
		ld.to = store
		ld.left = now - (whole - gone_)                          # (as if he had set out from the site: the picture finds him where he is)
		ld.arrive = now + maxf(gone_, 0.001)
		WhoCarries.goes(T, str(ld.carrier), float(ld.arrive))
		if D != null:
			D.sent(float(ld.arrive))
			D._at(float(ld.arrive), str(ld.carrier))


## Stone that was carried back to a store house: of which quarry it is (StockLive.follow asks). house: "site:<x,z>".
static func parts_of(T: Dictionary, key: String, n: int, book: Dictionary) -> Dictionary:
	var parts: Dictionary = Origins.take(T.get("sites", {}).get(key, {}).get("parts", {}), n)
	var left := n
	for p in parts:
		left -= int(parts[p])
	if left > 0:
		var plain := str(book.get("stone_origin", "plain"))
		parts[plain] = int(parts.get(plain, 0)) + left
	return parts


## One moment of the live rules (LiveFish._moment). Rules only: the look-ahead of the arrows plays on copies of T, so nothing but T may be read or changed here. Building has no hour of its own.
static func moment(_T: Dictionary, _t: float, _D: LiveDay) -> void:
	pass
