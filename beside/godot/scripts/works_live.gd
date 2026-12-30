class_name WorksLive
extends RefCounted
## O11 step 5 (28 Dec 2026): makers and works are supplied by carriers: potters (clay), clothing workshops (fibre), bakers (flour), lime kilns (stone, timber), mills (grain), salting houses (salt), boatyards (timber).
## What each of them needs lies at its own door ("in:<its spot>") and it works from that alone. Porters, mules and carts bring it from the store house like any other good (StockLive.supply); when nobody has come
## for fetch_after_h hours, who needs it fetches it himself (a potter his clay; for a kiln, a mill or a salting house the nearest house's family; for a boatyard the boatwright). Numbers: data/real_carry.json works_live.
##
## The crate leaves the stock when the carrier leaves the store house (the records name it then: used by workshops, by kilns ...), and is gone when it is used up here: at the hour the maker's goods are ready.
## What the kilns and mills make lies at their door ("land:works:<spot>#lime") until somebody carries it to a store house, like stone at a quarryman's.
##
## The plan has: works = [{"key" ("in:<spot>"), "spot", "kind" (shop / a works' own name / salting_house / boatyard), "takes": {good: how much one working takes}, "n": how many families may work (else 1), "hour",
##   "id" (the house of a workshop), "lands": [the landings of what is made here]}].
## The town has: T.works = {"day", "done": {key: how many worked today}, "used": {key: {good: n}}, "note": {kind: {n, made, used, idle, why}}}; plan.works_most = {good: the kilns, mills and furniture makers stop when the town holds so many}.

const DOOR := "in:"


static func cfg() -> Dictionary:
	RealCarry.ready()
	return RealCarry.cfg.get("works_live", {})


## Are they supplied by carriers? (Not with a switch of the Test tools off: then all is taken from the stock at the end of the day, as before.)
static func on() -> bool:
	return not StockLive.goods().is_empty() and not cfg().is_empty()


static func key_of(spot: Vector2) -> String:
	return "%s%.1f,%.1f" % [DOOR, spot.x, spot.y]


## How much of a good lies at this door; with `road` also what is on its way there.
static func at_door(T: Dictionary, key: String, good: String, road := false) -> int:
	return LiveFish.held_food(T, key, good) + (StockLive._coming(T, key, good) if road else 0)


## The kilns and works of the day's own sum: {kind: {"takes", "makes", "most", "in" (records: what it takes), "out" (what it made)}}.
static func rules() -> Dictionary:
	var out := {}
	Lime.ready()
	Works.ready()
	if Lime.on:
		out["lime_kiln"] = {"takes": {"stone": int(Lime.cfg.kiln.stone), "wood": int(Lime.cfg.kiln.wood)}, "makes": {"lime": int(Lime.cfg.kiln.lime)}, "most": int(Lime.cfg.keep_most), "in": "kiln", "out": "kiln_made"}
	if Works.on:
		for k in Works.cfg.works:
			var W: Dictionary = Works.cfg.works[k]
			if not W.has("takes_live"):
				out[k] = {"takes": W.takes, "makes": W.makes, "most": int(W.keep_most), "in": str(W.used_reason), "out": str(W.made_reason)}
	return out


# ---------------------------------------------------------------- the plan

## The plan of a town's day is made (field_daily.live_plan): what is wanted where. stores: [[key, spot], ...]; way(a, b) = effort.
static func plan(f, tid: int, w: Dictionary, P: Dictionary, stores: Array, way: Callable, breathe := Callable()) -> void:
	if not on():
		return
	var L := Limits.of(Towns.book(tid))
	var places := []
	for s in f.services:
		if int(s.get("town", 0)) == tid and not s.has("site"):
			places.append({"kind": str(s.kind), "at": s.at})
	var homes := []
	for h in f.plots.houses:
		if str(h.get("kind", "")) != "annex" and int(h.get("town", 0)) == tid and int(h.get("families", 1)) > 0:
			homes.append([f.house_id(h), h.m, Play.plot_id(h)])
	var wrights: Dictionary = f.boatwrights(tid) if places.any(func(p): return p.kind == "boatyard") else {}
	await lay(LiveFish.towns.get(tid, {}), w, P, stores, way, places, homes, wrights, Towns.book(tid), L.reserves, breathe)


## The same without the field (tests). places: [{"kind", "at"}] the finished buildings; homes: [[house, spot, plot], ...]; wrights: {plot: true}.
static func lay(T: Dictionary, w: Dictionary, P: Dictionary, stores: Array, way: Callable, places: Array, homes: Array, wrights: Dictionary, book: Dictionary, reserves: Dictionary, breathe := Callable()) -> void:
	P["works"] = []
	var first := (P.links as Array).size()
	var most := {}
	# 1. the workshops: a house each, where so many families would work if they had the material (trades.gd: wants)
	for W in w.get("wants", []):
		var outs: Array = W.makes
		var U := {"key": key_of(W.at), "spot": W.at, "kind": "shop", "id": str(W.id), "takes": {str(W.good): int(W.each)}, "n": 0, "lands": [], "hour": INF}
		for g in outs:
			U.hour = minf(float(U.hour), LiveFish.ready_hour(str(W.id), str(g)))
		for x in w.get("users", []):
			if str(x.id) == str(W.id) and str(x.good) == str(W.good):
				U.n = int(x.used) / maxi(1, int(W.each))
		var fams := maxi(1, int(W.n))
		var who := "p1:%s#%s" % [str(W.id), str(outs[0])]
		for e in P.landings:
			if str(e.house).get_slice("#", 0) == str(W.id) and outs.has(str(e.get("good", "fish"))):
				U.lands.append(str(e.house))
				U.hour = minf(float(U.hour), LiveFish.lands(e))
				fams = maxi(fams, int(e.get("fams", 1)))
		if W.has("lasts"):                                       # LIM1: all his families may work; how many pieces they make is decided at their hour, by what lies in the town then
			U["lasts"] = str(W.lasts)
			U["each"] = int(W.pieces)
			U.n = int(W.n)
			most[U.lasts] = Keeping.enough(book, U.lasts)
		P.works.append(U)
		_bring(T, P, stores, U, {str(W.good): int(W.n) * int(W.each)}, "workshops", way, _carriers(who, fams), reserves)
		if breathe.is_valid() and await breathe.call():
			return
	# 2. the kilns and mills
	var R := rules()
	for p in places:
		if breathe.is_valid() and await breathe.call():
			return
		var kind: String = p.kind
		if not R.has(kind):
			continue
		var r: Dictionary = R[kind]
		var good := str((r.makes as Dictionary).keys()[0])
		var at: Vector2 = p.at
		var house := "works:%.1f,%.1f#%s" % [at.x, at.y, good]
		var hour := LiveFish.ready_hour(house, good)
		var near := _nearest(homes, at, way)
		var own := _carriers(near, 1)
		var U := {"key": key_of(at), "spot": at, "kind": kind, "takes": r.takes, "makes": int(r.makes[good]), "good": good, "n": 1, "lands": [house], "hour": hour}
		P.works.append(U)
		most[good] = int(r.most) if not Limits.on else int(Limits.of(book).limits.get(good, r.most))
		_bring(T, P, stores, U, r.takes, str(r["in"]), way, own, reserves)
		var goals: Array = StockLive.by_way(stores, at, way) if not stores.is_empty() else [[StockLive.HEAP, P.heap_at]]
		if P.has("book") and not stores.is_empty() and Choices.steers(P.book, "land:" + house.get_slice("#", 0)):   # O12: where the player lets it go
			var let := Choices.targets(P.book, good, "land:" + house, goals.map(func(s): return [Choices.name_at("store", s[1]), s])).map(func(o): return o[1])
			goals = goals if let.is_empty() else let
		var to := str(goals[0][0])
		var eff: float = way.call(at, goals[0][1])
		P.landings.append({"house": house, "at": at, "n": U.makes, "own": [], "fams": 1, "to": to, "good": good, "park": "house", "row": 0.0, "eff": eff, "hour": hour, "ashore": hour, "keep": 0, "stock": true,
			"crew": "works", "fetch": own, "made_why": str(r.out)})
		if cfg().get("class", {}).has(good):                     # (flour goes in the food's turn here too)
			P.landings[-1]["cls"] = int(cfg()["class"][good])
	P["works_most"] = most
	# 3. the salting houses: salt for a full night
	if Works.on and RealCarry.on:
		var S: Dictionary = Works.cfg.works.salting_house
		for p in places:
			if p.kind == "salting_house":
				var U := {"key": key_of(p.at), "spot": p.at, "kind": p.kind, "takes": {}, "n": 1, "lands": [], "hour": INF}
				P.works.append(U)
				_bring(T, P, stores, U, {"salt": ceili(float(S.takes_live.most) / float(S.takes_live.each_salt))}, str(S.used_reason), way, _carriers(_nearest(homes, p.at, way), 1), reserves, 1.0)
	# 4. the boatyards: all the timber of the boats that are on order there and not begun
	var yards := places.filter(func(p): return p.kind == "boatyard")
	_share_out(book, yards)
	for p in yards:
		var U := {"key": key_of(p.at), "spot": p.at, "kind": p.kind, "takes": {}, "n": 1, "lands": [], "hour": INF}
		P.works.append(U)
		var n := 0
		for o in book.get("boat_orders", []):
			if str(o.get("yard", "")) == U.key:
				n += int(o.get("wood", 0))
		var by := homes.filter(func(h): return wrights.has(h[2]))
		_bring(T, P, stores, U, {"wood": n}, "boat_built", way, _carriers(_nearest(by if not by.is_empty() else homes, p.at, way), 1), {}, 1.0)
	for i in range(first, (P.links as Array).size()):
		var c: int = cfg().get("class", {}).get(str(P.links[i].goods[0]), 0)
		if c > 0:
			P.links[i]["cls"] = c


## One of them has its things brought: day = {good: what it uses a day}. At its door lie `days` days' needs, only one day's as long as nothing is there (so the first crates go round).
static func _bring(T: Dictionary, P: Dictionary, stores: Array, U: Dictionary, day: Dictionary, why: String, way: Callable, own: Array, reserves: Dictionary, days := 0.0) -> void:
	(P.get_or_add("spots", {}) as Dictionary)[U.key] = U.spot
	if not (P.places as Array).has(U.key):
		P.places.append(U.key)
	for g in day:
		if int(day[g]) <= 0:
			continue
		var d := days if days > 0.0 else (float(cfg().days) if at_door(T, U.key, g, true) > 0 else 1.0)
		StockLive.supply(T, P, stores, U.key, U.spot, g, ceili(float(day[g]) * d), why, way, 0, own, int(reserves.get(g, 0)))


## The names of the grown-ups of a house (as WhoCarries.of_landing has them), so that nobody is in two places at once.
static func _carriers(first: String, fams: int) -> Array:
	return [] if first == "" else range(fams).map(func(i): return first if i == 0 else "%s:%d" % [first, i])


static func _nearest(homes: Array, at: Vector2, way: Callable) -> String:
	if homes.is_empty():
		return ""
	var by := homes.map(func(h): return [(h[1] as Vector2).distance_squared_to(at), str(h[0]), h])
	by.sort()
	return "p1:" + str(StockLive.by_way(by.slice(0, 3).map(func(b): return b[2]), at, way)[0][0])   # (the nearest three in a straight line: the one with the shortest way)


## (The only thing that planning writes down anywhere. A plan may be made several times before one is kept: the second time nothing changes.)
## Which yard builds which boat: the one it was given to, else (the yard is gone, or it is new) the one with the fewest.
static func _share_out(book: Dictionary, yards: Array) -> void:
	var n := {}
	for p in yards:
		n[key_of(p.at)] = 0
	for o in book.get("boat_orders", []):
		if n.has(str(o.get("yard", ""))):
			n[o.yard] += 1
	for o in book.get("boat_orders", []):
		if n.is_empty() or n.has(str(o.get("yard", ""))):
			continue
		var best := ""
		for k in n:
			if best == "" or n[k] < n[best]:
				best = k
		o["yard"] = best
		n[best] += 1


# ---------------------------------------------------------------- the day

## What the works and workshops have done today.
static func today(T: Dictionary) -> Dictionary:
	if int(T.get("works", {}).get("day", -1)) != int(T.day):
		T["works"] = {"day": int(T.day), "done": {}, "used": {}, "note": {}, "new": false}
	return T.works


## One moment of the live rules (LiveFish._moment), before anything lands: whose hour has come uses up what lies at his door, and only so much is made. Rules only: the look-ahead of the arrows plays on copies of T,
## so nothing but T may be read or changed here.
static func moment(T: Dictionary, t: float, D: LiveDay) -> void:
	if t < D.works_next:
		return
	D.works_next = INF
	var landing := {}
	for U in T.plan.get("works", []):
		if bool(U.get("cut", false)) or is_inf(float(U.hour)):
			continue
		if t < float(U.hour):
			D.works_next = minf(D.works_next, float(U.hour))
			continue
		U["cut"] = true
		var W := today(T)
		var can := int(U.n)
		if W.done.has(U.key):                                    # (it has worked already: the plan is a new one)
			can = int(W.done[U.key])
			if U.has("lasts"):
				_sure(T, U)
				continue
		else:
			var why := ""
			if U.has("makes"):
				var g := str(U.good)
				if int(StockLive.in_stores(T).get(g, 0)) + int(StockLive.outside(T).get(g, 0)) + int(U.makes) > int(T.plan.works_most[g]):
					why = "full:" + g
					can = 0
			for g in U.takes:
				var n := LiveFish.held_food(T, U.key, g) / maxi(1, int(U.takes[g]))
				if n < can:
					can = n
					why = "none:" + g
			if U.has("lasts"):                                     # LIM1: only until the town holds enough; the last one makes what is missing, from so much less timber
				var room := maxi(0, int(T.plan.works_most[U.lasts]) - int(LiveFish.there(T).get(U.lasts, 0)))
				for L in T.plan.landings:                              # (what others made this very moment does not lie there yet)
					if L.has("sure") and not bool(L.get("landed", false)) and str(L.get("good", "")) == str(U.lasts):
						room -= int(L.n)
				var pieces := mini(can * int(U.each), maxi(0, room))
				can = ceili(float(pieces) / float(U.each))
				(W.get_or_add("pieces", {}) as Dictionary)[U.key] = pieces
				W.done[U.key] = can
				W.used[U.key] = {}
				for g in U.takes:
					W.used[U.key][g] = ceili(float(int(U.takes[g]) * pieces) / float(U.each))
					if pieces > 0:
						use_up(T, D, U.key, g, int(W.used[U.key][g]))
				_sure(T, U)
				continue
			W.done[U.key] = can
			W.used[U.key] = {}
			for g in U.takes:
				if can > 0:
					use_up(T, D, U.key, g, can * int(U.takes[g]))
				W.used[U.key][g] = can * int(U.takes[g])
			if U.has("makes"):
				_note(W, U, can, why)
		if can < int(U.n):
			if landing.is_empty():
				for L in T.plan.landings:
					landing[str(L.house)] = L
			for k in U.lands:
				var L: Dictionary = landing.get(k, {})
				if L.is_empty() or bool(L.get("landed", false)):
					continue
				L.n = int(L.n) * can / maxi(1, int(U.n))
				if L.has("own"):                                       # (who rests makes one for his own table and needs nothing: he keeps it)
					L.own = (L.own as Array).slice(0, maxi(0, (L.own as Array).size() - (int(U.n) - can)))


## LIM1: so many pieces come out of this house today.
static func _sure(T: Dictionary, U: Dictionary) -> void:
	for L in T.plan.landings:
		if (U.lands as Array).has(str(L.house)) and not bool(L.get("landed", false)):
			L.n = int(T.works.get("pieces", {}).get(U.key, 0))
			L["sure"] = true


static func _note(W: Dictionary, U: Dictionary, can: int, why: String) -> void:
	var N: Dictionary = W.note.get_or_add(U.kind, {"n": 0, "made": {}, "used": {}, "idle": 0, "why": ""})
	N.n = int(N.n) + 1
	W.new = true
	if can == 0:
		N.idle = int(N.idle) + 1
		N.why = why
		return
	N.made[U.good] = int(N.made.get(U.good, 0)) + int(U.makes)
	for g in U.takes:
		N.used[g] = int(N.used.get(g, 0)) + int(U.takes[g])


## `n` crates that lie at a door are used up: that is the end of their way. More may be sent now.
static func use_up(T: Dictionary, D: LiveDay, key: String, good: String, n: int) -> int:
	var got := LiveFish._sum(LiveFish._take(T.places.get(key, []), n, good))
	T.count.eaten = int(T.count.eaten) + got
	if got > 0:
		LiveFish._moved(T, key, good)
		if D != null:
			D.wants(key, good)
	return got


## From when on (today's hours) who needs this good at this door may fetch it himself: so long after somebody last set out with some, or some was used up. The night does not count.
static func fetch_hour(T: Dictionary, key: String, good: String) -> float:
	return snappedf(maxf(LiveFish.since(T, key, good), float(Coin.cfg.day.dawn_hour)) + float(cfg().fetch_after_h), 0.01)   # (a round hour: two that are a hair apart would be one moment for LiveDay.next, and the second be missed)


# ---------------------------------------------------------------- what others ask

## For the day's sum: what each workshop has at its door or on its way there: {house: {good: n, "done": how many families worked, if it has worked today}}. night: tomorrow's sum is being made: nobody has worked yet.
static func doors(T: Dictionary, night: bool) -> Dictionary:
	var out := {}
	var W: Dictionary = T.get("works", {})
	var today_is := int(W.get("day", -1)) == int(T.day) and not night
	for U in T.get("plan", {}).get("works", []):
		if U.kind == "shop":
			var o := {}
			for g in U.takes:
				o[g] = at_door(T, U.key, g, true)
			if today_is and W.done.has(U.key):
				o["done"] = int(W.done[U.key])
			out[U.id] = o
	return out


## Timber at the boatyards and on its way there, and what is still to be brought to them. An order may only be given for timber that no other order needs.
static func yard_owed(book: Dictionary) -> int:
	var T: Dictionary = LiveFish.towns.get(int(book.get("id", -1)), {})
	var n := 0
	for o in book.get("boat_orders", []):
		n += int(o.get("wood", 0))
	for U in T.get("plan", {}).get("works", []):
		if U.kind == "boatyard":
			n -= at_door(T, U.key, "wood", true)
	return maxi(0, n)


## A day's work begins on a boat: is all its timber at the yard? Then it is used now.
static func yard_has(T: Dictionary, o: Dictionary) -> bool:
	var n := int(o.get("wood", 0))
	if n <= 0:
		return true
	var key := str(o.get("yard", ""))
	if LiveFish.held_food(T, key, "wood") < n:
		return false
	use_up(T, null, key, "wood", n)
	for li in T.plan.get("links", []):                         # (the plan still says that so much is wanted there)
		if str(li.to) == key:
			li.fill = maxi(0, int(li.fill) - n)
	T.changed = true
	o.erase("wood")
	return true


## The words for a kiln's or a mill's card: what it made last (book.kiln_last, book.works_last). why: _note's.
static func words(why: String, takes: Dictionary) -> String:
	if why == "":
		return ""
	var g := why.get_slice(":", 1)
	return (str(cfg().words[why.get_slice(":", 0)]) % g.replace("_", " ")) + (" (it takes %d a day)" % int(takes[g]) if takes.has(g) else "")


## The live hours of a town have moved on (field_daily._live_hours): its kilns and mills have worked: the town's book is told, for their cards and the smoke.
static func after(f, tid: int, T: Dictionary, book: Dictionary) -> void:
	if not bool(T.get("works", {}).get("new", false)):
		return
	T.works.new = false
	var R := rules()
	for kind in T.works.note:
		if not R.has(kind):
			continue
		var N: Dictionary = T.works.note[kind]
		var why := words(str(N.why), R[kind].takes)
		if kind == "lime_kiln":
			book["kiln_last"] = {"made": int(N.made.get("lime", 0)), "stone": int(N.used.get("stone", 0)), "wood": int(N.used.get("wood", 0)), "idle": int(N.idle), "why": why, "day": int(T.day)}
			f.kiln_smoke_update(tid)
		else:
			(book.get_or_add("works_last", {}) as Dictionary)[kind] = {"n": int(N.n), "made": N.made.duplicate(), "used": N.used.duplicate(), "idle": int(N.idle), "why": why, "day": int(T.day)}


## The live hours are about to move on: the limits the player has set count at once.
static func before(_f, _tid: int, T: Dictionary, book: Dictionary) -> void:
	var most: Dictionary = T.get("plan", {}).get("works_most", {})
	if most.is_empty() or not Limits.on:
		return
	for g in most:
		var l := Limits.limit(book, g)
		if Furniture.lasts(g) > 0:                                # LIM1
			most[g] = Keeping.enough(book, g)
		elif l >= 0:
			most[g] = l
