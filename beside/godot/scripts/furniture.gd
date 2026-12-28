class_name Furniture
extends RefCounted
## O16 (28 Dec 2026): goods that last: a family needs a new one only every so many sunrises (trades.json goods.<good>.lasts; furniture: 4, about once a month). The furniture maker makes them at home from timber that is carried to
## his door (WorksLive), they lie at his door ("land:<house>#furniture"), and a grown-up of each family that asks for one walks there, takes one and carries it home. No stall. What nobody here asks for goes by boat or
## with the trading ship. Rules only, no drawing. Who asks for one: families whose level names the need (households.json, from level 3 up).
##
## The day's sum (Trades.work) has: fetch = {good: [[effort, the maker's house ("@3" = store house 3 of the town: what a boat brought), a house, [its floors that ask for one]], ...]}, the nearest first.
## The plan of the live day has: fetch = {good: [[family, [[effort, place], ...]], ...]}.
## The town has: T.pieces = {good: {family: the day it fetched its last one}}, T.fetched_at = the last hour at which it was looked who goes.

const NEVER := -100000                                      # (a family that never had one)


static func _good(good: String) -> Dictionary:
	Trades.ready()
	var G = Trades.cfg.goods.get(good, {})
	return G if G is Dictionary else {}


## For how many sunrises one piece lasts (0 = this good is no such thing).
static func lasts(good: String) -> int:
	return int(_good(good).get("lasts", 0))


static func goods() -> Array:
	Trades.ready()
	return Trades.cfg.goods.keys().filter(func(g): return lasts(str(g)) > 0)


## So many pieces a day are wanted by `families` families that ask for one (the one number for the Production screen and the top bar).
static func a_day(good: String, families: int) -> int:
	return ceili(float(families) / float(lasts(good))) if lasts(good) > 0 else families


# ---------------------------------------------------------------- the day's sum

## One house of makers in the day's sum: `n` families work, `rest` rest. What they make lies at their own door.
static func made(out: Dictionary, h: Dictionary, good: String, job: String, n: int, rest: int, each: int) -> void:
	var G: Dictionary = out.goods[good]
	G.makers += n + rest
	G.caught += n * each
	out.makers.append({"good": good, "stored": false, "job": job, "id": h.id, "at": h.at, "n": n + rest, "made": n * each})
	(out.get_or_add("heaps", []) as Array).append({"id": h.id, "good": good, "n": n * each})


## Who fetches where, and (for a day without live carriers) who has one: the nearest families first, as far as the pieces go.
static func sum(out: Dictionary, town: Dictionary, hh: Households, at: Dictionary, stores: Array) -> void:
	for good in goods():
		var need := str(_good(good).need)
		var asks := {}                                          # house -> its floors that ask for one
		for h in town.get("houses", []):
			for f in int(h.get("home_floors", 1)):
				if (Households.cfg.levels[str(Households.rung(int(h.get("level", 1)), f))].needs as Array).has(need):
					(asks.get_or_add(h.id, []) as Array).append(f)
		var ways := []
		for m in town.get("houses", []) if not asks.is_empty() else []:
			if int(m.get("home_floors", 1)) <= 0 or str(Trades.cfg.trades.get(str(m.get("function", "home")), {}).get("good", "")) != good:
				continue
			var dist := hh.effort_map(["door"], [{"kind": "door", "at": m.at, "y": float(m.get("y", 0.0))}])
			for h in town.houses:
				if not asks.has(h.id) or int(h.get("town", -1)) != int(m.get("town", -1)):
					continue
				var e: float = 0.0 if h.id == m.id else Households.over(dist, at[h.id])
				if e <= float(Households.cfg.needs[need].reach):
					ways.append([e, m.id, h.id, asks[h.id]])
		for st in stores if not asks.is_empty() else []:        # what a boat brought lies in a store house: there too
			for h in town.houses:
				if asks.has(h.id) and float(st.way_from[h.id]) <= float(Households.cfg.needs[need].reach):
					ways.append([float(st.way_from[h.id]), "@%d" % int(st.service), h.id, asks[h.id]])
		ways.sort_custom(func(a, b): return [a[0], str(a[2]), str(a[1])] < [b[0], str(b[2]), str(b[1])])
		(out.get_or_add("fetch", {}) as Dictionary)[good] = ways
		var G: Dictionary = out.goods[good]
		var have := int(town.get("kept_in", {}).get(good, 0))
		if have > 0:
			G["kept_in"] = have
		have += int(G.caught)
		var all := 0
		for w in ways:
			for f in w[3]:
				var fam := "%s/%d" % [str(w[2]), int(f)]
				if not out.had[good].has(fam) and all < have * lasts(good):
					all += 1
					out.had[good][fam] = str(_good(good).from)
		G.sold = mini(have, a_day(good, all))
		G.left = have - int(G.sold)
		out.supplied[need] = (out.had[good] as Dictionary).duplicate()


# ---------------------------------------------------------------- the live day

## The plan of the day (GoodsLive.plan): who fetches where; and so much stays at each maker's door for the families when a boat comes.
## key_for(kind, index) = a store house's name in the plan.
static func plan(T: Dictionary, w: Dictionary, P: Dictionary, key_for: Callable) -> void:
	P["fetch"] = {}
	for good in w.get("fetch", {}):
		if not GoodsLive.has(good):
			continue
		var by := {}
		for b in w.fetch[good]:
			var from := str(b[1])
			var place: String = "land:%s#%s" % [from, good] if not from.begins_with("@") else str(key_for.call("store", int(from.substr(1))))
			for f in b[3]:
				var fam := "%s/%d" % [str(b[2]), int(f)]
				(by.get_or_add(fam, []) as Array).append([float(b[0]), place])
		P.fetch[good] = by.keys().map(func(fam): return [fam, by[fam]])
		var stays := {}                                         # place -> pieces that stay there for the families that are due
		var left := {}                                          # place -> pieces there now or made there today that nobody is counted for yet
		for k in T.get("places", {}):
			if str(k).begins_with("land:"):
				left[k] = LiveFish.held_food(T, str(k), good)
		for q in w.get("heaps", []):
			if str(q.good) == good:
				var k := "land:%s#%s" % [str(q.id), good]
				left[k] = int(left.get(k, 0)) + int(q.n)
		for e in P.fetch[good]:
			if due(T, good, str(e[0]), 1):
				var doors: Array = e[1].filter(func(o): return str(o[1]).begins_with("land:"))
				var full: Array = doors.filter(func(o): return int(left.get(o[1], 0)) > 0)   # (the nearest door where one is left for it, as it will walk; a boat must not empty the second maker's while the first has none)
				if not doors.is_empty():
					var k: String = (full if not full.is_empty() else doors)[0][1]
					stays[k] = int(stays.get(k, 0)) + 1
					left[k] = int(left.get(k, 0)) - 1
		for L in P.landings:
			if str(L.get("good", "")) == good:
				L.keep = int(stays.get("land:" + str(L.house), 0))


## So many families of this town are due a piece by tomorrow and can fetch one (from the plan of the day before; -1 = there is none yet).
static func orders(tid: int, good: String) -> int:
	var T: Dictionary = LiveFish.towns.get(tid, {})
	if not T.get("plan", {}).has("fetch"):
		return -1
	return (T.plan.fetch.get(good, []) as Array).filter(func(e): return due(T, good, str(e[0]), 1)).size()


## Is the town so short of what the makers of this good use that they make none to keep or to sell? How much of it there is, or -1 = no.
static func low(book: Dictionary, good: String) -> int:
	for id in Trades.cfg.trades:
		var t = Trades.cfg.trades[id]
		if t is Dictionary and str(t.get("good", "")) == good and t.get("uses", {}).has("stock_from"):
			var n := int(book.get("stock", {}).get(t.uses.good, 0))
			return n if n < int(t.uses.stock_from) else -1
	return -1


## Does this family need a new piece today (or within `ahead` days)?
static func due(T: Dictionary, good: String, fam: String, ahead := 0) -> bool:
	return int(T.get("day", 0)) + ahead - int(T.get("pieces", {}).get(good, {}).get(fam, NEVER)) >= lasts(good)


## Has it one that is not worn out? (On the day it is due the old one still serves: it goes for the new one that day.)
static func has_one(T: Dictionary, good: String, fam: String) -> bool:
	return int(T.get("day", 0)) - int(T.get("pieces", {}).get(good, {}).get(fam, NEVER)) <= lasts(good)


## The hours at which it is looked who goes for one: from noon on, every so many hours, until dusk.
static func hours(P: Dictionary) -> Array:
	var out := []
	if (P.get("fetch", {}) as Dictionary).values().any(func(l): return not (l as Array).is_empty()):
		var t := float(RealCarry.cfg.fish.others_from_hour) + 0.1
		while t < float(Coin.cfg.day.dusk_hour) - 0.5:
			out.append(t)
			t = snappedf(t + float(GoodsLive.cfg().piece_step_h), 0.01)
	return out


## One moment of the live rules (LiveFish._moment). Everything it reads is in T: the look-ahead plays on copies.
static func moment(T: Dictionary, t: float, D: LiveDay) -> void:
	var now := -INF
	for h in D.piece_hours:
		if h <= t + 0.0001:
			now = h
	if now <= float(T.get("fetched_at", -INF)):
		return
	T["fetched_at"] = now
	var out := {}
	var spoken := {}                                          # place -> pieces somebody is on his way to
	for ld in T.loads:
		if str(ld.who) == "shopper":
			out[str(ld.fam)] = true
			if ld.has("piece") and str(ld.leg) == "out":
				spoken[ld.to] = int(spoken.get(ld.to, 0)) + 1
	for good in T.plan.get("fetch", {}):
		for e in T.plan.fetch[good]:
			var fam: String = e[0]
			if out.has(fam) or not due(T, good, fam):
				continue
			var fed: bool = T.shopped.has(fam) or LiveFish._larder_n(T, fam) >= LiveFish.larder_size()   # (first the food: it is the same grown-up)
			if not fed and now < float(GoodsLive.cfg().piece_anyway_h) - 0.0001:   # (28 Dec 2026: but who has found none by the afternoon goes all the same; else a family that no food reaches never had any furniture)
				continue
			for w in e[1]:
				if int(D.have(w[1]).get(good, 0)) <= int(spoken.get(w[1], 0)):
					continue
				spoken[w[1]] = int(spoken.get(w[1], 0)) + 1
				out[fam] = true
				var there := t + LiveFish._hours(float(w[0]), "person", t)
				T.loads.append({"id": LiveFish._id(T), "who": "shopper", "carrier": "p2:" + fam, "n": 0, "items": [], "from": "home:" + fam, "to": w[1], "left": t, "arrive": there, "eff": float(w[0]), "fam": fam,
					"leg": "out", "good": good, "piece": true})
				D.sent(there)
				if not fed:
					(T.get_or_add("at_maker", {}) as Dictionary)[fam] = true   # (it buys no food until he is home again: LiveDay._look_at)
					D.family_changed(fam)
				break


## Somebody who went for a piece is at the maker's door, or home with it. Returns whether he goes on (LiveFish._arrive).
static func arrived(T: Dictionary, ld: Dictionary) -> bool:
	if str(ld.leg) == "home":
		T.count.eaten = int(T.count.eaten) + LiveFish._sum(ld.items)   # (this is the end of its way)
		if (T.get("at_maker", {}) as Dictionary).erase(str(ld.fam)):
			LiveDay.of(T).family_changed(str(ld.fam))
			T["shop"] = true                                      # (there may be food by now)
		return false
	var good := str(ld.good)
	var got := LiveFish._take(T.places.get(str(ld.to), []), 1, good)
	LiveDay.of(T).taken(str(ld.to), got)
	ld.items = got
	ld.n = LiveFish._sum(got)
	LiveFish._tell(T, "bought", got)
	if int(ld.n) > 0:
		((T.get_or_add("pieces", {}) as Dictionary).get_or_add(good, {}) as Dictionary)[str(ld.fam)] = int(T.day)
	ld.leg = "home"
	ld.left = float(ld.arrive)
	ld.arrive = float(ld.arrive) + LiveFish._hours(float(ld.eff), "person", float(ld.arrive))
	ld.from = ld.to
	ld.to = "home:" + str(ld.fam)
	return true


## Sunrise: what is worn out is forgotten.
static func new_day(T: Dictionary) -> void:
	T.erase("fetched_at")
	if T.has("at_maker"):                                     # (only those who are still on the way)
		T["at_maker"] = {}
		for ld in T.loads:
			if ld.has("piece"):
				T.at_maker[str(ld.fam)] = true
	for good in T.get("pieces", {}):
		for fam in (T.pieces[good] as Dictionary).keys():
			if not has_one(T, good, fam):
				T.pieces[good].erase(fam)


## Who has one, for the families' needs and the rent (field_daily._live_join): what was really fetched counts, not the day's sum.
static func join(T: Dictionary, w: Dictionary) -> void:
	for good in w.get("fetch", {}):
		var now := {}
		for fam in T.get("pieces", {}).get(good, {}):
			if has_one(T, good, fam):
				now[fam] = str(_good(good).from)
		w.had[good] = now
		w.supplied[str(_good(good).need)] = now.duplicate()
