class_name StockLive
extends RefCounted
## O11 step 4 (28 Dec 2026): a town's stock has places. Every piece of stone, timber, clay, fibre, tiles, lime, flour, salt, salted fish, luxuries and grain lies as a crate in a store house ("store:<number>")
## or, in a town without one, on the loose heap ("heap"), among the live crates of LiveFish (T.places). What the makers of these goods make lies at their door until somebody carries it there. Rules only, no drawing.
## Numbers: data/real_carry.json live_stock.
##
## Always true at every live hour: Towns.book().stock[good] = the crates of it in the store houses and on the heap. Nobody else need know:
##   settle()  before the hours: who took from the stock (a building, a boat, a workshop: still at once, wherever he stands) or put into it did so by the number (Stock); the crates follow it.
##   follow()  after the hours: what carriers brought to a store house or took away to a stall changes the number (Stock).
## So a crate at its maker's or on the road is not in the stock yet: outside() counts those, for the limits.
## The rules of carrying themselves are LiveFish's: a maker's landing "land:<house>#<good>", links from store houses to the stalls that sell from the stock (plain cloth, luxuries, salted fish), and one from the
## heap to a store house built later.
## The look-ahead (arrows) plays on copies of T and never comes here, so it can change no stock.

const HEAP := "heap"
const OWN := ["in", "site", "quay", "aside"]                         # steps 5, 6, 7: "in:<spot>" what a works has at its door, "site:<spot>" at a building site, "quay:<spot>" what a boat takes or has landed


static func cfg() -> Dictionary:
	RealCarry.ready()
	return RealCarry.cfg.get("live_stock", {})


## The goods of the stock that lie somewhere ([] = none: the stock is only a number, as before O11).
static func goods() -> Array:
	if not RealCarry.on or not NewTime.on or not LiveFish.on():
		return []
	return cfg().get("goods", [])


static func has(good: String) -> bool:
	return goods().has(good)


## Where a place of its own stands (OWN: "in", "site", "quay", "aside"): as today's plan has it, else by its name, which holds the spot. The one place to ask for that: a figure on the road,
## an arrow, a number. (A plan names only what it needs now: who walks back from a site that is finished, or from what was set aside and is all gone, still comes from somewhere.)
static func own_spot(key: String, T: Dictionary):
	var at = T.get("plan", {}).get("spots", {}).get(key)
	if at != null:
		return at
	var xz := key.get_slice(":", 1).get_slice("#", 0).trim_suffix("+").split(",")
	return Vector2(float(xz[0]), float(xz[1])) if xz.size() == 2 and xz[0].is_valid_float() and xz[1].is_valid_float() else null


## Is this one of the places where the stock lies?
static func is_store(key: String) -> bool:
	return key == HEAP or key.begins_with("store:") and not key.ends_with(":gone")


## How many families one crate of a good serves (plain cloth, luxuries); all others: one.
static func serves(good: String) -> int:
	Trades.ready()
	var G: Variant = Trades.cfg.goods.get(good, {})
	return maxi(1, int(G.get("serves", 1))) if G is Dictionary else 1


## Where goods come to when nobody says where: the plan's own answer (the store house nearest to the harbour), else the heap.
static func first(T: Dictionary) -> String:
	return str(T.get("plan", {}).get("stock_at", HEAP))


## The same for one good: what needs a roof lies on the heap while the town has only store yards (DEMO-STORE), until a store house can take it.
static func first_for(T: Dictionary, good: String) -> String:
	var k := first(T)
	return HEAP if k != HEAP and not StoreRules.outside(good) and (T.get("plan", {}).get("yards", {}) as Dictionary).has(k) else k


## good -> how many crates of it are the stock's: in the store houses, on the heap, and on their way from one of these to another.
static func in_stores(T: Dictionary) -> Dictionary:
	var n := {}
	for list in _stock_lists(T):
		for b in list:
			var g := LiveFish.food_of(b)
			n[g] = int(n.get(g, 0)) + int(b[0])
	return n


static func _stock_lists(T: Dictionary) -> Array:
	var out := []
	for k in T.places:
		if is_store(str(k)):
			out.append(T.places[k])
	for ld in T.loads:
		if is_store(str(ld.from)) and is_store(str(ld.to)):
			out.append(ld.items)
	return out


## good -> how many crates of it are the town's but not in its stock yet: at the makers' doors and on the way to a store house.
static func outside(T: Dictionary) -> Dictionary:
	var n := {}
	var all := goods()
	for k in T.get("places", {}):
		if str(k).begins_with("land:") or str(k).begins_with("quay:"):   # (step 7: and all that lies on the quay, landed or for a boat)
			for b in T.places[k]:
				if all.has(LiveFish.food_of(b)):
					n[LiveFish.food_of(b)] = int(n.get(LiveFish.food_of(b), 0)) + int(b[0])
	for ld in T.get("loads", []):
		if is_store(str(ld.to)) and not is_store(str(ld.from)) or str(ld.to).begins_with("quay:"):
			for b in ld.items:
				if all.has(LiveFish.food_of(b)):
					n[LiveFish.food_of(b)] = int(n.get(LiveFish.food_of(b), 0)) + int(b[0])
	return n


## What lies at the makers' doors, as the day's sum names it: {"house id/good": crates}.
static func queue(T: Dictionary) -> Dictionary:
	var out := {}
	for k in T.get("places", {}):
		var key := str(k)
		if key.begins_with("land:") and has(key.get_slice("#", 1)) and LiveFish.held(T, key) > 0:
			out["%s/%s" % [key.substr(5).get_slice("#", 0), key.get_slice("#", 1)]] = LiveFish.held(T, key)
	return out


## What of these goods lies on the stalls, in portions (families it serves): it has left the stock and is not sold yet.
static func on_stalls(T: Dictionary) -> Dictionary:
	var out := {}
	for g in goods():
		var n := 0
		for k in T.get("places", {}):
			if str(k).begins_with("stall:"):
				n += LiveFish.held_food(T, str(k), g) * serves(g) + int(T.get("open", {}).get("%s|%s" % [k, g], 0))
		if n > 0:
			out[g] = n
	return out


# ---------------------------------------------------------------- the number and the crates

static func _ready_for(T: Dictionary) -> bool:
	return T.get("plan", {}).has("stock_at") and not goods().is_empty()


## Before the hours move on: the crates follow the number.
static func settle(T: Dictionary, book: Dictionary) -> void:
	var D := LiveDay.of(T, bool(T.get("changed", false)))
	if bool(T.get("changed", false)):                            # (a new day or a new plan: just made afresh, so LiveFish._advance_events need not do it once more)
		D.made_now = true
		D.stock_is = null
	if D.stock_is != null and D.stock_is == (book.stock as Dictionary).hash():   # (nobody has touched the stock since the last time, and no place has changed: hundreds of times a day)
		D.stock_moved = false
		return
	if not _ready_for(T):
		return
	D.stock_is = (book.stock as Dictionary).hash()
	var there := in_stores(T)
	var other := false
	for g in goods():
		var d := Stock.lying(book, g) - int(there.get(g, 0))
		if d > 0:
			LiveFish._put(T, first_for(T, g), [[d, int(T.day), g]])
			T.count.start = int(T.count.start) + d
			other = true
		elif d < 0:
			T.count.shipped = int(T.count.shipped) + _out(T, g, -d)
			other = true
	var swept := _sweep(T)
	other = swept or other
	D.stock_moved = swept                                        # (what was swept in is new to the number: follow())
	if other:
		LiveDay.touched(T)                                       # (more or less of it lies somewhere: who waited for that may go now)


## `n` crates leave the store houses, the fullest first (steps 5 to 7 of O11: whoever takes them comes for them to a certain one).
static func _out(T: Dictionary, good: String, n: int) -> int:
	var went := 0
	while went < n:
		var best := []
		var most := 0
		for list in _stock_lists(T):
			var h := 0
			for b in list:
				h += int(b[0]) if LiveFish.food_of(b) == good else 0
			if h > most:
				most = h
				best = list
		if most == 0:
			break
		went += LiveFish._sum(LiveFish._take(best, n - went, good))
	return went


## Crates whose place is gone: the maker's house or the stall was taken away. They are the town's: from now on they lie in the stock.
static func _sweep(T: Dictionary) -> bool:
	var some := false
	var D: LiveDay = null
	for k in T.places.keys():
		var key := str(k)
		if key.begins_with("land:"):
			if not key.contains("#") or not has(key.get_slice("#", 1)) or (T.places[k] as Array).is_empty():
				continue
			D = LiveDay.of(T) if D == null else D
			if D.landing_of.has(key.substr(5)):
				continue
		elif not key.ends_with(":gone") and (not key.get_slice(":", 0) in OWN or (T.plan.places as Array).has(key)):
			continue
		for g in goods():
			var got := LiveFish._take(T.places[k], 1 << 30, g)
			if not got.is_empty():
				LiveFish._put(T, first_for(T, g), got)
				some = true
	return some


## After the hours: the number follows the crates. origin(house, n) -> {origin: pieces} for stone from that maker (Origins); returns why the number changed, {good: {reason: n}}, for the records: made = it has come from its maker into a store house, bought = it has left for the stall that sells it, or what the link says it is taken for (its why: supply()). (So the records add up against the stock. The live day's own lines, LiveFish.close_day, leave these goods out.)
static func follow(T: Dictionary, book: Dictionary, origin := Callable()) -> Dictionary:
	if not LiveDay.of(T).stock_moved or not _ready_for(T):       # (no crate has come to a store house or left one)
		return {}
	var there := in_stores(T)
	var said := {}
	var told: Dictionary = T.get("told", {})
	var outs: Dictionary = T.get("stock_out", {})
	var ins: Dictionary = T.get("stock_in", {})
	for g in goods():
		told.erase(g)
		var d := int(there.get(g, 0)) - Stock.lying(book, g)
		var out: Dictionary = outs.get(g, {})
		if d != 0 or not out.is_empty() or ins.has(g):
			said[g] = out.duplicate()
			var came := d
			for y in out:
				came += int(out[y])
			var by: Dictionary = T.get("stock_in", {}).get(g, {})      # step 5: lime, flour: what the kilns and mills made has lines of its own (step 7: and what came from a quay)
			for y in by:
				said[g][y] = int(said[g].get(y, 0)) + int(by[y])
				came -= int(by[y])
			said[g]["made"] = came - (int(T.get("salt_done", {}).get("fish", 0)) if g == Salting._good() else 0)   # (what the salting houses brought is told by Salting.take)
		if d > 0:
			Stock.put(book, g, d, "carried", _parts(T, book, d, origin) if g == "stone" else null)
		elif d < 0:
			var parts := Stock.take(book, g, -d, "to_stalls", g == "stone")
			if g == "stone":                                       # (step 7: a boat's stone keeps its origin: BoatsLive takes its part of this)
				Origins.pour(parts, T.get_or_add("stone_went", {}))
	T.erase("stone_in")
	T.erase("stock_out")
	T.erase("stock_in")
	if not said.is_empty() and LiveDay.of(T).stock_is != null:
		LiveDay.of(T).stock_is = (book.stock as Dictionary).hash()
	return said


## Of which quarry the stone is that has come in.
static func _parts(T: Dictionary, book: Dictionary, n: int, origin: Callable) -> Dictionary:
	var out := {}
	var left := n
	for house in T.get("stone_in", {}):
		var from_it := mini(left, int(T.stone_in[house]))
		if from_it > 0 and str(house) == "quay":                # (step 7: off a boat: each stone is of the quarry it was sent from)
			var got := Origins.take(T.get_or_add("quay_stone", {}), from_it)
			for o in got:
				out[o] = int(out.get(o, 0)) + int(got[o])
				left -= int(got[o])
		elif from_it > 0 and origin.is_valid():
			left -= from_it
			var parts: Dictionary = origin.call(str(house), from_it)
			for o in parts:
				out[o] = int(out.get(o, 0)) + int(parts[o])
	if left > 0:
		var o := str(book.get("stone_origin", "plain"))
		out[o] = int(out.get(o, 0)) + left
	return out


## A crate has come to a store house or left one: the number is looked at after these hours.
static func moved(T: Dictionary) -> void:
	var D := LiveDay.kept(T)
	if D != null:
		D.stock_moved = true


## A load leaves a store house for a place that is no store house (LiveFish._store_legs): what the records call it. e: LiveDay.links.
static func sent(T: Dictionary, e: LiveDay.Way, items: Array) -> void:
	if is_store(e.from) and not is_store(e.to):
		moved(T)
		for b in items:
			if has(LiveFish.food_of(b)):
				var O: Dictionary = (T.get_or_add("stock_out", {}) as Dictionary).get_or_add(LiveFish.food_of(b), {})
				O[e.why] = int(O.get(e.why, 0)) + int(b[0])


## A load has come to a store house or the heap (LiveFish._arrive): of which quarry its stone is.
static func arrived(T: Dictionary, ld: Dictionary) -> void:
	if is_store(str(ld.to)) and str(ld.from).begins_with("quay:"):
		BoatsLive.fetched(T, ld.items)
		for b in ld.items:
			if LiveFish.food_of(b) == "stone":
				var S: Dictionary = T.get_or_add("stone_in", {})
				S["quay"] = int(S.get("quay", 0)) + int(b[0])
	if is_store(str(ld.to)) and str(ld.from).begins_with("land:"):
		var why := str(LiveDay.of(T).landing_of.get(str(ld.from).substr(5), {}).get("made_why", ""))
		if why != "":
			for b in ld.items:
				var I: Dictionary = (T.get_or_add("stock_in", {}) as Dictionary).get_or_add(LiveFish.food_of(b), {})
				I[why] = int(I.get(why, 0)) + int(b[0])
			return
		for b in ld.items:
			if LiveFish.food_of(b) == "stone":
				var S: Dictionary = T.get_or_add("stone_in", {})
				var house := str(ld.from).substr(5).get_slice("#", 0)
				S[house] = int(S.get(house, 0)) + int(b[0])
	elif is_store(str(ld.to)) and str(ld.from).begins_with("site:"):   # step 6: carried back from a building site that was called off
		for b in ld.items:
			var g := LiveFish.food_of(b)
			var B: Dictionary = (T.get_or_add("stock_in", {}) as Dictionary).get_or_add(g, {})
			B["back"] = int(B.get("back", 0)) + int(b[0])
			if g == "stone":
				var S: Dictionary = T.get_or_add("stone_in", {})
				S[str(ld.from)] = int(S.get(str(ld.from), 0)) + int(b[0])


## How much of a day's work there is room for at the maker's door: he stops when his own heap is full (carrying.json, as in the day's sum before).
static func made(T: Dictionary, L: Dictionary) -> int:
	return mini(int(L.n), maxi(0, int(L.get("door_most", 1 << 30)) - LiveFish.held(T, "land:" + str(L.house))))


## How many more crates of a good this place takes (the loose heap is small: trades.json stores.loose_stone), those on their way counted.
static func room_at(T: Dictionary, place: String, good: String) -> int:
	if place != HEAP:
		return StoreRules.room_at(T, place, good)
	if not has(good):
		return 1 << 30
	return maxi(0, int(Trades.cfg.stores.loose_stone) - LiveFish.held_food(T, HEAP, good) - _coming(T, HEAP, good))


static func _coming(T: Dictionary, to: String, good: String) -> int:
	var n := 0
	for ld in T.loads:
		if str(ld.to) == to:
			for b in ld.items:
				if LiveFish.food_of(b) == good:
					n += int(b[0])
	return n


## How many crates of a good that is sold from the stock may still be sent to this stall: it is filled up to `fill`, the rest waits in the store house. fill < 0 = no such bound.
static func wanted(T: Dictionary, stall: String, good: String, fill: int) -> int:
	return 1 << 30 if fill < 0 else maxi(0, fill - LiveFish.held_food(T, stall, good) - _coming(T, stall, good))


## How many crates of a good may leave the store houses when so many are to stay there.
static func spare(T: Dictionary, good: String, keep_back: int) -> int:
	if keep_back <= 0:
		return 1 << 30
	var n := 0
	for k in T.places:
		if is_store(str(k)):
			n += LiveFish.held_food(T, str(k), good)
	return maxi(0, n - keep_back)


## A crate of these goods was bought at a stall: its store houses may send another.
static func sold(D: LiveDay, stall: String, good: String) -> void:
	if has(good):
		for e: LiveDay.Way in D._links_to.get(stall, []):
			if e.fill >= 0:
				D.look[e.from] = true


# ---------------------------------------------------------------- the plan

## The day's landings and links of these goods. stores: [[key, spot], ...] of the town; quay: where boats land; heap: where a town without a store house has its heap; stall_keys: [[key, good], ...] of the staffed
## stalls; way(a, b) = effort; deliver(house, good) = the player's own choice of store house, "" = none; door(n) = how many crates a maker who makes n a day lets lie.
static func plan(T: Dictionary, w: Dictionary, P: Dictionary, stock: Dictionary, at_of: Dictionary, at_key: Dictionary, stores: Array, stall_keys: Array, quay: Vector2, heap: Vector2, way: Callable, deliver: Callable, door: Callable, breathe := Callable()) -> void:
	if goods().is_empty():
		return
	P["heap_at"] = heap
	at_key[HEAP] = heap
	if not (P.places as Array).has(HEAP):
		P.places.append(HEAP)
	var by_quay := by_way(stores, quay, way)
	var roofed := by_quay.filter(func(o): return not (P.get("yards", {}) as Dictionary).has(str(o[0])))   # (DEMO-STORE: a store with a roof first, for what must not lie outside)
	P["stock_at"] = str(roofed[0][0]) if not roofed.is_empty() else str(by_quay[0][0]) if not by_quay.is_empty() else HEAP
	# 1. the makers
	var by := {}
	var fit := func(good: String) -> Array: return stores if StoreRules.outside(good) else stores.filter(func(o): return not (P.get("yards", {}) as Dictionary).has(str(o[0])))
	var land := func(house: String, good: String) -> Dictionary:
		var k := house + "#" + good
		if not by.has(k):
			var to := HEAP
			var eff := INF
			var own: String = deliver.call(house, good)
			if own.begins_with("store:") and at_key.has(own):
				to = own
				eff = way.call(at_of[house], at_key[own])
			elif fit.call(good).is_empty():                     # (DEMO-STORE: no store yet, or only yards for what needs a roof: the heap)
				eff = way.call(at_of[house], heap)
			else:
				var s: Array = by_way(fit.call(good), at_of[house], way, house)[0]
				to = str(s[0])
				eff = way.call(at_of[house], s[1])
			by[k] = {"house": k, "at": at_of[house], "n": 0, "own": [], "fams": 1, "to": to, "good": good, "park": "house", "row": 0.0, "eff": eff, "hour": LiveFish.ready_hour(house, good),
				"ashore": LiveFish.ready_hour(house, good), "keep": 0, "stock": true}
			P.landings.append(by[k])
		return by[k]
	for m in w.get("makers", []):
		if bool(m.get("stored", false)) and has(str(m.good)) and at_of.has(str(m.id)):
			var L: Dictionary = land.call(str(m.id), str(m.good))
			L.n = int(L.n) + int(m.made)
			L.fams = maxi(int(L.fams), int(m.n))
			L["door_most"] = int(L.get("door_most", 0)) + int(door.call(int(m.get("could", m.made))))
			if breathe.is_valid() and await breathe.call():
				return
	for k in T.get("places", {}):                              # what lies at a maker's who makes nothing today is fetched all the same
		var key := str(k)
		if key.begins_with("land:") and has(key.get_slice("#", 1)) and not (T.places[k] as Array).is_empty() and at_of.has(key.substr(5).get_slice("#", 0)):
			land.call(key.substr(5).get_slice("#", 0), key.get_slice("#", 1))
	# 2. what is sold from the stock goes to its stalls: up to `fill` crates lie there
	var from: Array = by_quay if not by_quay.is_empty() else [[HEAP, heap]]
	for g in cfg().get("sold", {}):
		var stalls := stall_keys.filter(func(s): return str(s[1]) == g and at_key.has(s[0])).map(func(s): return str(s[0]))
		for sk in stalls:
			if breathe.is_valid() and await breathe.call():
				return
			if not P.links.any(func(li): return str(li.to) == sk and (li.goods as Array).has(g)):   # (no store house within its reach of this stall: the nearest one serves it, as the day's sum did)
				var near := by_way(from, at_key[sk], way).filter(func(o): return StoreRules.outside(g) or not (P.get("yards", {}) as Dictionary).has(str(o[0])))   # (DEMO-STORE: a yard never holds it)
				if P.has("book"):                                      # O12: not one he has switched off
					near = near.filter(func(o): return Choices.allows(P.book, g, Choices.name_at("store", o[1]) if is_store(str(o[0])) and str(o[0]) != HEAP else str(o[0]), Choices.name_at("stall", at_key[sk])))
				if near.is_empty():
					continue
				var s: Array = near[0]
				P.links.append({"from": str(s[0]), "to": sk, "eff": way.call(s[1], at_key[sk]), "cart": false, "goods": [g]})
			var n := 0
			for b in P.get("buys", {}).get(g, []):
				n += int(b[2]) if (b[3] as Array).has(sk) else 0
			var fill := int(ceil(float(n) * float(cfg().days_out) / float(serves(g))))
			if str(cfg().sold[g]) == "share":                     # salted fish: a part of what the town has is on its stalls, the rest waits for the trading ship (trades.json stall_share)
				fill = int(ceil(float(int(stock.get(g, 0)) + int(on_stalls(T).get(g, 0))) * float((Trades.cfg.goods[g] as Dictionary).get("stall_share", 1.0)) / float(stalls.size())))
			for li in P.links:
				if str(li.to) == sk and (li.goods as Array).has(g):
					li["fill"] = fill
	# 3. a town that has built its first store house: the heap is brought there
	if not stores.is_empty():
		for g in goods():
			if LiveFish.held_food(T, HEAP, g) > 0:
				P.links.append({"from": HEAP, "to": P.stock_at, "eff": way.call(heap, at_key[P.stock_at]), "cart": false, "goods": [g]})


## For steps 5 to 7: a place of its own (key: "in:", "site:" or "quay:" and its spot) wants to have `n` crates of a good lying there: whoever carries brings them from the store houses, the nearest that has any first.
## why = what the records call it ("workshops", "homes"...); cls = when its turn comes (0 = as the good's own class: GoodsLive.class_of). Who uses them up there takes them with LiveFish._take(T.places[key], n, good)
## and marks LiveDay.touched(T, <the store houses>), so that more is sent; the stock has nothing to do with it any more. When the place is no longer in a later plan, what lies there goes back to the stock (_sweep).
## Step 5: own = the names of those who need it there ("p1:<house>" ...): when nobody has come for real_carry.json works_live fetch_after_h hours they fetch it themselves, so nothing stops for want of a porter.
## keep_back = so many of the good stay in the store houses (what the player keeps back).
static func supply(T: Dictionary, P: Dictionary, stores: Array, key: String, spot: Vector2, good: String, n: int, why: String, way: Callable, cls := 0, own := [], keep_back := 0) -> void:
	(P.get_or_add("spots", {}) as Dictionary)[key] = spot
	if not (P.places as Array).has(key):
		P.places.append(key)
	var src := stores if StoreRules.outside(good) else stores.filter(func(o): return not (P.get("yards", {}) as Dictionary).has(str(o[0])))   # (DEMO-STORE: a yard never holds it; with only yards it lies on the heap)
	var from := by_way(src if not src.is_empty() else [[HEAP, P.heap_at]], spot, way)
	if P.has("book"):                                            # O12: only from where the player lets it come
		from = from.filter(func(s): return Choices.allows(P.book, good, Choices.name_at("store", s[1]) if str(s[0]) != HEAP else HEAP, key))
		if from.is_empty():
			((P.get_or_add("no_supplier", {}) as Dictionary).get_or_add(key, []) as Array).append(good)
	var some := from.filter(func(s): return LiveFish.held_food(T, str(s[0]), good) > 0)
	for s in (some if not some.is_empty() else from):
		var li := {"from": str(s[0]), "to": key, "eff": way.call(s[1], spot), "cart": false, "goods": [good], "fill": n, "why": why}
		if cls > 0:
			li["cls"] = cls
		if not own.is_empty():
			li["own"] = own
		if keep_back > 0:
			li["keep_back"] = keep_back
		P.links.append(li)


## These places, the shortest way first: by the real way of who carries (Adam: always the shortest suitable trip), never in a straight line. places: [[key, spot, {house: effort} (may be left out)], ...];
## way(a, b) = effort; house: whose door `at` is: how far each house is from every store house and stall the day's sum knows already (Trades: way_from), so that only the first `tries` ways are looked for.
static func by_way(places: Array, at: Vector2, way: Callable, house := "", tries := 2) -> Array:
	if places.size() < 2:
		return places
	var known := func(p: Array) -> float: return float(p[2].get(house, INF)) if house != "" and p.size() > 2 and p[2] is Dictionary else INF
	var out := places.map(func(p): return [known.call(p), (p[1] as Vector2).distance_squared_to(at), str(p[0]), p])
	out.sort()
	var n := mini(tries, out.size()) if not is_inf(float(out[0][0])) else out.size()   # (nothing is known of a spot that is no door: then all of them, a town has few)
	for i in out.size():
		out[i] = [float(way.call(at, out[i][3][1])) if i < n else INF, i, out[i][3]]
	out.sort()
	return out.map(func(p): return p[2])
