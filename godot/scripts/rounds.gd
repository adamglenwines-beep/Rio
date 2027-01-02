class_name Rounds
extends RefCounted
## O6 (28 Dec 2026): mules and carts (and people, where it costs them next to nothing) carry several goods to several places on one round: 4 fish to one stall, 4 lemons to the next, 4 salted fish to a third,
## and home. The other way too: on the way to a store house one of the town's carriers empties several makers' doors or boats near each other. Rules only, no drawing. Numbers: data/real_carry.json rounds.
##
## How it is decided. Whose turn it is stays as it was: the place in most need leads the round (LiveFish._store_legs, _boat_leg). WhoCarries.choose counts what else he could take along (`more`), so a mule goes
## full with three goods where before nobody could have filled it. Then the load is shared out: first what each place lacks at this moment, the leading one first, then whatever still fits.
## Everybody takes the shortest suitable trip: a place joins a round only if that costs a good deal less than a trip of its own (detour), the stops are in the order that makes the whole round shortest,
## and every piece of the way is the shortest between its two ends. Rounds of the same length: the place in most need first.
##
## In T.loads a round is one load for each stop, all with the same carrier: so every count of crates (what is coming to a place, what is on the road, the stock) is right without knowing of rounds. Besides
## the fields every load has: "round" (its number), "leg" (the how many-th stop, from 1), "set" (the hour he set off) and "path" [[place, hours after that], ...]: where he begins, and each stop.
## A stop that is taken away meanwhile: those crates ride on with him and come back to where they were loaded ("back").


static func cfg() -> Dictionary:
	RealCarry.ready()
	return RealCarry.cfg.get("rounds", {})


static func on() -> bool:
	return RealCarry.on and bool(cfg().get("on", false))


## How much of a trip of its own a place may cost as one more stop of a round, by who goes.
static func share(kind: String) -> float:
	return float((cfg().detour as Dictionary).get(kind, 0.0))


static func space(good: String) -> int:
	return maxi(1, int(LiveFish.cfg.space.get(good, LiveFish.cfg.space.get("default", 1))))


# ---------------------------------------------------------------- the plan: how far it is between two stops

## Which places lie near each other or one on the way to the other, seen from where the goods set out: [[a, b], ...]. at: place -> spot; from: spot of the start; tos: the places. Of each place only the nearest few.
static func pairs(from: Vector2, tos: Array, at: Dictionary) -> Array:
	var C := cfg()
	var near := float(C.near_m)
	var by := int(C.on_way_m)
	var each := int(C.near_each)
	var out := {}
	for a in tos:
		var A: Vector2 = at[a]
		var da := from.distance_to(A)
		var found := []
		for b in tos:
			if b == a:
				continue
			var d := A.distance_to(at[b])
			if d <= near or d + (at[b] as Vector2).distance_to(from) - da <= by:   # (b lies on the way to a)
				found.append([d, b])
		found.sort()
		for f in found.slice(0, each):
			out[[a, f[1]] if str(a) < str(f[1]) else [f[1], a]] = true
	return out.keys()


## Written into the plan: P.hops = {"a>b": [effort on foot, a cart's effort or INF, the same from b to a: on foot, a cart's]}, a before b by name. spot(place) = Vector2 or null;
## way(a, b), cart(a, b) = effort (INF = steps). DEMO-EFFORT2: back(a, b, cart) = the effort from b to a by that same way (going down costs only its metres), NAN = not known:
## then, and without it, the same as from a to b.
static func plan(P: Dictionary, kept: Dictionary, spot: Callable, way: Callable, cart: Callable, breathe := Callable(), back := Callable()) -> void:
	if not on():
		return
	var groups := {}                                           # where the round begins (or, for makers, ends) -> [its spot, {the places}]
	var at := {}
	var add := func(k: String, home: String, place: String, where: Variant) -> void:
		var h: Variant = spot.call(home)
		if h == null or where == null:
			return
		at[place] = where
		((groups.get_or_add(k, [h, {}]) as Array)[1] as Dictionary)[place] = true
	for li in P.get("links", []):
		if not is_inf(float(li.eff)):
			add.call("from " + base_of(li), base_of(li), str(li.to), spot.call(str(li.to)))
	for L in P.get("landings", []):
		if gathers(L) and not is_inf(float(L.eff)):
			add.call("to " + str(L.to), str(L.to), "land:" + str(L.house), L.at)
	var sig := hash([groups, at, cfg()])
	if kept.get("sig", 0) != sig:                              # (the same places as yesterday: the same pairs)
		var all := {}
		for k in groups:
			if breathe.is_valid() and await breathe.call():
				return
			if (groups[k][1] as Dictionary).size() > 1:
				for p in pairs(groups[k][0], (groups[k][1] as Dictionary).keys(), at):
					all[p] = true
		kept["pairs"] = all.keys()
		kept["sig"] = sig
	var hops := {}
	var now: Array = kept.pairs                                # (this very list: another plan may be made while this one waits)
	for p in now:
		if breathe.is_valid() and await breathe.call():
			return
		var a: Vector2 = at[p[0]]
		var b: Vector2 = at[p[1]]
		if a.distance_squared_to(b) < 0.25:
			hops["%s>%s" % p] = [0.0, 0.0, 0.0, 0.0]
			continue
		var h := [float(way.call(a, b)), float(cart.call(a, b))]
		for i in 2:
			var e: float = back.call(a, b, i == 1) if back.is_valid() and not is_inf(h[i]) else NAN
			h.append(h[i] if is_nan(e) or is_inf(h[i]) else e)
		hops["%s>%s" % p] = h
	P["hops"] = hops


## The place from which somebody sets out on this way: goods set aside for a building site lie in a store house too (`of`).
static func base_of(li: Dictionary) -> String:
	return str(li.of) if str(li.get("of", "")) != "" else str(li.from)


## May what lies at this maker's (or at this boat) be fetched together with a neighbour's?
static func gathers(L: Dictionary) -> bool:
	return str(L.get("to", "")) != "" and str(L.to) != StockLive.HEAP and not bool(L.get("there", false)) and str(L.get("crew", "")) != "rod" and str(L.get("park", "")) != "shore"


# ---------------------------------------------------------------- who could be taken along

## The other ways that may join this one on a round: [[the way, {pool: true} of those who carry for both and for whom it is near enough], ...]. Worked out once a plan, when first asked for.
static func near_ways(D: LiveDay, e: LiveDay.Way) -> Array:
	if e.near == null:
		e.near = []
		if e.goods.size() == 1:
			for o: LiveDay.Way in D.by_base.get(e.base, []):
				if o != e and o.goods.size() == 1 and o.eff < INF:
					var pools := _both(D, e.to, o.to, e.eff, o.eff, e.eff_cart, o.eff_cart, e.groups, o.groups, false)
					if not pools.is_empty():
						e.near.append([o, pools])
	return e.near


static func near_lands(D: LiveDay, e: LiveDay.Land) -> Array:
	if e.mates == null:
		e.mates = []
		if not e.no_way and gathers(e.L):
			for o: LiveDay.Land in D.lands_to.get(e.to, []):
				if o != e and not o.no_way and gathers(o.L):
					var pools := _both(D, e.key, o.key, float(e.L.eff), float(o.L.eff), float(e.L.get("eff_cart", e.L.eff)), float(o.L.get("eff_cart", o.L.eff)), e.groups, o.groups, true)
					if not pools.is_empty():
						e.mates.append([o, pools])
	return e.mates


static func _both(D: LiveDay, a: String, b: String, ea: float, eb: float, ca: float, cb: float, mine: Array, theirs: Array, help: bool) -> Dictionary:
	var hop: Array = [0.0, 0.0] if a == b else D.hop(a, b)
	var pools := {}
	if hop.is_empty():
		return pools
	for g: WhoCarries.Crew in mine:
		if g.help and not help:                                  # (who fetches for himself fetches only that)
			continue
		var cart := WhoCarries.rolls(g.kind)
		var h: float = hop[1] if cart else hop[0]
		if h + (cb if cart else eb) - (ca if cart else ea) > share(g.kind) * 2.0 * (cb if cart else eb) + 0.01:
			continue
		for o: WhoCarries.Crew in theirs:
			if o.pool == g.pool and o.room > 0 and (help or not o.help):
				pools[g.pool] = true
	return pools


## Is anybody free who has room for more than n? (Else nothing can be taken along, and nobody need look.)
static func roomy(groups: Array, n: int, busy: Dictionary, t: float) -> bool:
	for g: WhoCarries.Crew in groups:
		if g.room > n and g.pool.first(busy, t) >= 0:
			return true
	return false


## What could go along with way e now: [[way, pools, crates of it, how many crates of e's good they take the room of], ...]. n: what is wanted of e's own. Most in need first.
static func beside(T: Dictionary, D: LiveDay, e: LiveDay.Way, n: int) -> Array:
	var out := []
	var used := {e.moved_key: n}                               # (two stalls of one good: the same crates are not counted twice)
	var kept := {e.good: n} if e.keep_back > 0 else {}         # good -> what this round takes of it above what the player keeps back ...
	var sold := {}                                             # ... and market|good -> what it brings there: two stops together stay within both, as one trip does
	var mine := space(e.good)
	for m in near_ways(D, e):
		var o: LiveDay.Way = m[0]
		if o.fill >= 0 and D.sated.has(o.to_key) or not T.places.has(o.from):
			continue
		if not o.cap.is_empty() and not e.cap.is_empty() and str(o.cap.market) == str(e.cap.market) and o.good == e.good:
			continue
		var k := LiveFish.wanted(T, o, D)
		if o.keep_back > 0:
			k = mini(k, StockLive.spare(T, o.good, o.keep_back) - int(kept.get(o.good, 0)))
		var market := "%s|%s" % [o.cap.market, o.good] if not o.cap.is_empty() else ""
		if market != "":
			k = mini(k, LiveFish._cap_free(T, o.cap, "sent") - int(sold.get(market, 0)))
		if k <= 0:
			continue
		if o.keep_back > 0:
			kept[o.good] = int(kept.get(o.good, 0)) + k
		if market != "":
			sold[market] = int(sold.get(market, 0)) + k
		var add := mini(k, D.have(o.from).get(o.good, 0) - o.leave - int(used.get(o.moved_key, 0)))
		used[o.moved_key] = int(used.get(o.moved_key, 0)) + maxi(0, add)
		out.append([o, m[1], k, maxi(0, add) * space(o.good) / mine])
	return out


static func beside_land(T: Dictionary, D: LiveDay, e: LiveDay.Land) -> Array:
	var out := []
	var mine := space(e.good)
	for m in near_lands(D, e):
		var o: LiveDay.Land = m[0]
		var k: int = D.have(o.key)[""] - o.keep if T.places.has(o.key) else 0
		for s in o.near:                                       # (O11: what a stall nearer to him still lacks is not taken past it)
			if k > 0 and not (s[3] as Array).is_empty():
				k -= LiveFish.near_want(T, o, s[1], D)
		if k > 0 and o.limited:                                  # SH1: no more than the store house takes
			k = mini(k, StoreRules.room(T, D, o.to, o.good, StoreRules.door_full(T, D, o)))
		if k > 0:
			out.append([o, m[1], k, k * space(o.good) / mine])
	return out


# ---------------------------------------------------------------- the load

## The stops of a round and what is loaded for each: [[way (or landing), crates], ...] in the order he goes; a single one = an ordinary trip. e leads; most: how many of its own he may take; more: beside();
## need(way) = how many crates that place lacks now (landings: none asks, what lies there is fetched).
static func share_out(D: LiveDay, e: Variant, more: Array, c: WhoCarries.Crew, most: int, lying: int, need: Callable) -> Array:
	var room := LiveFish.load_of(c.kind, "")                     # in spaces
	var land: bool = e is LiveDay.Land
	if land and e.limited:                                      # SH1: all of it together must find room there
		room = mini(room, StoreRules.room_left(D.T, D, e.to))
	var got := [[e, 0, most, need.call(e) if not land else most]]   # [way, crates, at most, lacks]
	var left := [room]                                         # (a list: what a lambda writes into a number of its own is lost)
	var pool := {}                                             # place|good -> crates of it left there
	pool[e.moved_key] = lying
	var use := func(q: Array, n: int) -> void:
		var k := mini(mini(n, int(q[2]) - int(q[1])), mini(int(left[0]) / space(q[0].good), int(pool.get(q[0].moved_key, 0))))
		if k > 0:
			q[1] = int(q[1]) + k
			left[0] -= k * space(q[0].good)
			pool[q[0].moved_key] = int(pool[q[0].moved_key]) - k
	use.call(got[0], int(got[0][3]) if int(got[0][3]) > 0 else most)
	if left[0] > 0:
		var rest := []
		for m in more:
			if (m[1] as Dictionary).has(c.pool):
				var o: Variant = m[0]
				if not pool.has(o.moved_key):
					pool[o.moved_key] = int(m[2]) if land else int(D.have(o.from).get(o.good, 0)) - o.leave
				rest.append([o, 0, int(m[2]), need.call(o) if not land else int(m[2])])
		if land:
			rest.sort_custom(func(a, b): return [a[0].cls, -a[2], a[0].key] < [b[0].cls, -b[2], b[0].key])
		else:                                                    # first what goes to the very same place, then food before the rest, then whoever lacks most
			rest.sort_custom(func(a, b): return [a[0].to != e.to, int(a[3]) <= 0, a[0].cls, -a[3], a[0].no] < [b[0].to != e.to, int(b[3]) <= 0, b[0].cls, -b[3], b[0].no])
		for turn in 2:                                           # first what each lacks; then the leading place gets the rest it can have, then the others
			if turn == 1:
				use.call(got[0], most)
			for q in rest:
				if left[0] <= 0:
					break
				if turn == 0 and int(q[3]) <= 0 or left[0] < space(q[0].good) or int(pool[q[0].moved_key]) <= 0 or int(q[1]) >= int(q[2]):
					continue
				if not got.has(q):
					if not _joins(D, got, q, c.kind, land):
						continue
					got.append(q)
				use.call(q, int(q[3]) - int(q[1]) if turn == 0 else int(q[2]))
	got = got.filter(func(q): return int(q[1]) > 0)
	return got if got.size() < 2 else _in_order(D, got, c.kind, land)


static func _place(q: Array, land: bool) -> String:
	return q[0].key if land else q[0].to


## Can this one be one more stop: not too many of them, and the round grows by less than its share of a trip of its own?
static func _joins(D: LiveDay, got: Array, q: Array, kind: String, land: bool) -> bool:
	var places := {}
	for g in got:
		places[_place(g, land)] = true
	if places.has(_place(q, land)):
		return true
	if places.size() >= int(cfg().stops):
		return false
	var was := _length(D, _in_order(D, got, kind, land), kind, land)
	var now := _length(D, _in_order(D, got + [q], kind, land), kind, land)
	return now - was <= share(kind) * 2.0 * _eff(q[0], kind, land) + 0.01


static func _eff(e: Variant, kind: String, land: bool) -> float:
	if land:
		return float(e.L.eff if not WhoCarries.rolls(kind) else e.L.get("eff_cart", e.L.eff))
	return e.eff if not WhoCarries.rolls(kind) else e.eff_cart


static func _hop(D: LiveDay, a: String, b: String, kind: String) -> float:
	if a == b:
		return 0.0
	var h := D.hop(a, b)
	var i := (1 if WhoCarries.rolls(kind) else 0) + (2 if a > b and h.size() >= 4 else 0)   # DEMO-EFFORT2: each way round its own
	return INF if h.is_empty() else float(h[i])


## The whole round, there and home.
static func _length(D: LiveDay, got: Array, kind: String, land: bool) -> float:
	var s := _eff(got[0][0], kind, land) + _eff(got[-1][0], kind, land)
	for i in range(1, got.size()):
		s += _hop(D, _place(got[i - 1], land), _place(got[i], land), kind)
	return s


## In the order that makes the round shortest; as good as equal: the first of the list (the place in most need) as early as possible, then the second. What goes to one place stays together.
static func _in_order(D: LiveDay, got: Array, kind: String, land: bool) -> Array:
	var places := []
	for q in got:
		if not places.has(_place(q, land)):
			places.append(_place(q, land))
	if places.size() == 1:
		return got
	var best := []
	var bl := INF
	for o in ([[0, 1], [1, 0]] if places.size() == 2 else [[0, 1, 2], [0, 2, 1], [1, 0, 2], [2, 0, 1], [1, 2, 0], [2, 1, 0]]):
		var list := []
		for i in o:
			list.append_array(got.filter(func(q): return _place(q, land) == places[i]))
		var s := _length(D, list, kind, land)
		if s < bl - 1.0:
			bl = s
			best = list
	return best if not best.is_empty() else got


# ---------------------------------------------------------------- on the road

## He sets off. got: share_out, for each: [way, crates, ...]; items: the crates themselves, in the same order.
static func send(T: Dictionary, D: LiveDay, got: Array, items: Array, kind: String, who: String, t: float, at: Variant = null) -> void:
	var land: bool = got[0][0] is LiveDay.Land
	var start: String = got[0][0].key if land else got[0][0].base
	var id := int(T.get("next_id", 0)) + 1
	var path := [[start, 0.0]]
	var arrive := []
	var h := t
	for i in got.size():
		var here := _place(got[i], land)
		var e := 0.0
		if land:
			e = 0.0 if i == 0 else _hop(D, _place(got[i - 1], land), here, kind)
		else:
			e = _eff(got[0][0], kind, land) if i == 0 else _hop(D, _place(got[i - 1], land), here, kind)
		h += LiveFish._hours(e, kind, h) if e > 0.0 else 0.0
		arrive.append(h)
		if path[-1][0] != here:
			path.append([here, h - t])
	if land:
		h += LiveFish._hours(_eff(got[-1][0], kind, land), kind, h)
		path.append([str(got[0][0].to), h - t])
	var last: Variant = got[0 if land else -1][0]                # DEMO-EFFORT2: home by the way he came, walked the other way round: its own effort
	var home_e := LiveFish.back_eff(T, str(last.key) if land else str(last.base), str(last.to), _eff(last, kind, land), kind)
	var until := h + LiveFish._hours(home_e, kind, h)
	var n := 0
	for q in got:
		n += int(q[1])
	WhoCarries.goes(T, who, until, WhoCarries.counts(kind, n, got[0][0].good))
	for i in got.size():
		var e: Variant = got[i][0]
		var more := {"round": id, "leg": i + 1, "legs": got.size(), "set": t, "path": path.duplicate(true)}
		if land:
			more["at"] = e.L.at
			more["fetched"] = arrive[i] - t                          # hours after he set off: until then it still lies at that door
		LiveFish.set_off(T, items[i], e.key if land else e.from, e.to, _eff(e, kind, land), kind, who, t, h if land else arrive[i], until, more, i == 0)


## What is seen of a round at this hour: one carrier on the leg he is on, as a load of its own: {"id", "who", "carrier", "items" (what he has with him now), "n", "from", "to", "left", "arrive", "then": [the
## places after that]}. all: the loads of the round that are still on the road.
static func seen(all: Array, hour: float) -> Dictionary:
	var path: Array = all[0].path
	var items := []
	for o in all:
		if (o.path as Array).size() > path.size():               # (some of it rides home: his way is longer by that)
			path = o.path
		if not o.has("fetched") or float(o.set) + float(o.fetched) <= hour + 0.0001:
			for b in o.items:
				items.append(b)
	var t := float(all[0].set)
	var i := 1
	while i < path.size() - 1 and hour >= t + float(path[i][1]):
		i += 1
	return {"id": "r%d.%d" % [int(all[0].round), i], "who": all[0].who, "carrier": all[0].carrier, "items": items, "n": LiveFish._sum(items), "from": str(path[i - 1][0]), "to": str(path[i][0]),
		"left": t + float(path[i - 1][1]), "arrive": t + float(path[i][1]), "then": path.slice(i + 1).map(func(p): return str(p[0]))}


## Does this load turn round, because the place it was meant for is gone? Its crates come home with whoever carries them.
static func turns_back(T: Dictionary, ld: Dictionary) -> bool:
	if not ld.has("round") or ld.has("back"):
		return false
	var from := str(ld.from)
	if not (T.plan.get("places", []) as Array).has(from) and not from.begins_with("land:"):
		return false
	rides_home(T, ld, from)
	LiveDay.of(T).sated.clear()
	if StockLive.is_store(from):                               # (it is the stock's again from this moment, as whatever goes from one store house to another)
		StockLive.moved(T)
		for b in ld.items:
			var g := LiveFish.food_of(b)
			if StockLive.has(g):
				var I: Dictionary = (T.get_or_add("stock_in", {}) as Dictionary).get_or_add(g, {})
				I["back"] = int(I.get("back", 0)) + int(b[0])
	return true


## These crates stay with him until he is home again, and are put down there (to).
static func rides_home(T: Dictionary, ld: Dictionary, to: String) -> void:
	var home := maxf(float(ld.arrive), float(T.busy.get(str(ld.carrier), 0.0)))
	ld["back"] = true
	(ld.path as Array).append([str(ld.path[0][0]), home - float(ld.set)])
	ld.to = to
	ld.arrive = home


## His walk home empty-handed begins when his last stop is done and nothing rides back with him: then {"from", "to"} of it, else {}.
static func home_from(T: Dictionary, ld: Dictionary) -> Dictionary:
	if int(ld.leg) < int(ld.legs):
		return {}
	for o in T.loads:
		if int(o.get("round", -1)) == int(ld.round) and o.has("back") and not is_same(o, ld):
			return {}
	return {"from": str(ld.to), "to": str(ld.path[0][0])}


## A place has another name now (LiveFish.place_gone).
static func renumber(T: Dictionary, no: Callable) -> void:
	for ld in T.loads:
		for p in ld.get("path", []):
			p[0] = no.call(str(p[0]))
	var P: Dictionary = T.get("plan", {})
	var hops := {}
	for k in P.get("hops", {}):
		var a: String = no.call(str(k).get_slice(">", 0))
		var b: String = no.call(str(k).get_slice(">", 1))
		if not a.ends_with(":gone") and not b.ends_with(":gone") and a != "" and b != "":
			var h: Array = P.hops[k]
			hops[("%s>%s" % [a, b]) if a < b else ("%s>%s" % [b, a])] = h if a < b or h.size() < 4 else [h[2], h[3], h[0], h[1]]   # (DEMO-EFFORT2: the other way round now)
	if P.has("hops"):
		P["hops"] = hops
