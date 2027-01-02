class_name BoatsLive
extends RefCounted
## O11 step 7 (28 Dec 2026): boats and roads. What a boat takes lies on the quay first, brought there by carriers; what it lands lies on the quay until it is fetched. Numbers: data/real_carry.json live_boats.
## Routes both ways, the trading ship, the outposts' boats, founding boats, and routes by land. Coin has no crates: it goes from purse to purse as before.
##
## The piles, places of LiveFish like all others, named by their spot (never by a number of a building). A town has one quay (field.haul_spot; without a dock: its well, as before):
##   "quay:<x>,<y>"            landed here: to be fetched. "...#to<x>,<y>": for the store house at that spot, which the route names
##   "quay:<x>,<y>#r<route>"   what this route's boat will take. By land: the far end of the road, in the plan of the town that sends
##   "quay:<x>,<y>#ship"       what the trading ship may buy
##   "quay:<x>,<y>#v<voyage>"  the load of a founding boat; with the spot of a store house: what is put aside there for it
##
## Who does what: plan() lays the ways; moment() (T only: the look-ahead plays on copies) says how much may still be brought, and lets boats and the ship take what lies there at their hour;
## after() tells the routes, the book and the records what the moment did; today() is called at sunrise when it is known who sails.

const Q := "quay:"


static func cfg() -> Dictionary:
	RealCarry.ready()
	return RealCarry.cfg.get("live_boats", {})


## Does this town load and land by carriers? (Else, and in the old rules' tests: at once, by the day's sum.)
static func on(tid: int) -> bool:
	return bool(cfg().get("on", false)) and not StockLive.goods().is_empty() and (LiveFish.towns.get(tid, {}) as Dictionary).get("plan", {}).has("quay_at")


static func key_at(at: Vector2, whose := "") -> String:
	return "%s%d,%d%s" % [Q, roundi(at.x), roundi(at.y), "" if whose == "" else "#" + whose]


## The places where a route's load gathers (step 8: its line on the card).
static func places_of_route(T: Dictionary, id: int) -> Array:
	return T.get("plan", {}).get("spots", {}).keys().filter(func(k): return str(k).begins_with(Q) and str(k).ends_with("#r%d" % id))


## What lies here has been landed, and somebody is to fetch it.
static func is_landed(key: String) -> bool:
	return key.begins_with(Q) and (not key.contains("#") or key.get_slice("#", 1).begins_with("to"))


## How much of a good lies on the quay: [{"at", "n"}], landed and for a boat together (a founding boat's load also where it was put aside).
static func on_quay(T: Dictionary, good: String) -> Array:
	var n := {}
	for k in T.places:
		if str(k).begins_with(Q) and LiveFish.held_food(T, k, good) > 0:
			n[_spot(k)] = int(n.get(_spot(k), 0)) + LiveFish.held_food(T, k, good)
	return n.keys().map(func(at): return {"at": at, "n": n[at]})


## The name of a route's good among the crates (firewood is no good of the routes; timber is "wood" there and here).
static func _stock_good(g: String) -> bool:
	return StockLive.has(g)


# ---------------------------------------------------------------- the plan

## The plan of a town's day is made (field_daily.live_plan): the piles, and the ways to and from them. stores: [[key, spot], ...]; way(a, b) = effort.
static func plan(f, tid: int, w: Dictionary, P: Dictionary, stores: Array, way: Callable, breathe := Callable()) -> void:
	if not bool(cfg().get("on", false)) or StockLive.goods().is_empty():
		return
	var T := _sketch(LiveFish.towns.get(tid, {"places": {}, "loads": []}))   # (a plan may be made several times before one is kept, and none may be kept: so it changes nothing)
	var q: Vector2 = f.haul_spot(tid)
	P["quay_at"] = q
	P["boats_sig"] = sig(tid)
	P["boats"] = []
	var docks: Dictionary = f.docks_by_town()
	if docks.has(tid) and Haul.on and Haul.crane(int(docks[tid])) > 0:   # the dockhouse's own men: so much a day, more in calm water (as its crane did)
		var most := int(floor(float(Haul.crane(int(docks[tid]))) * Calm.speed(f.town_calm(tid))))
		P["dock"] = {"most": most, "men": Haul.dock_men(Haul.crane(int(docks[tid])))}
	P["tidy"] = _ours(tid, q)
	tidy(T, P.tidy, {})
	var idx := []                                              # (the day's sum counts the town's own services, the plan all of them)
	for i in f.services.size():
		if int(f.services[i].get("town", 0)) == tid:
			idx.append(i)
	var stalls := []                                           # [[key, good, spot, the family that keeps it]]
	for st in w.get("stalls", []):
		if bool(st.get("staffed", false)) and int(st.service) < idx.size() and (P.places as Array).has("stall:%d" % int(idx[int(st.service)])):
			stalls.append(["stall:%d" % int(idx[int(st.service)]), GoodsLive.key_of(str(st.good)), f.services[int(idx[int(st.service)])].at, str(st.get("seller", ""))])
	await _ways_from(f, tid, T, P, stores, stalls, q, way, breathe)
	if breathe.is_valid() and await breathe.call():
		return
	await _ways_to(f, tid, T, w, P, stores, stalls, q, way, breathe)


## The town as its quay will be when this plan is kept: enough of it to plan by, and nothing in it is the town's own.
static func _sketch(T: Dictionary) -> Dictionary:
	var C := T.duplicate()
	C["places"] = {}
	for k in T.places:
		C.places[k] = (T.places[k] as Array).duplicate(true) if str(k).begins_with(Q) else T.places[k]
	C["loads"] = T.loads.map(func(ld): return ld.duplicate() if str(ld.to).begins_with(Q) else ld)
	C["moved"] = {}
	C["came_by"] = {}
	return C


## The plan is the town's now (LiveFish.set_plan): its piles become those of this plan.
static func kept(T: Dictionary) -> void:
	T.erase("plan_due")
	if T.plan.has("tidy"):
		tidy(T, T.plan.tidy, T.plan)


static func _place(P: Dictionary, key: String, spot: Vector2) -> void:
	(P.get_or_add("spots", {}) as Dictionary)[key] = spot
	if not (P.places as Array).has(key):
		P.places.append(key)


static func _link(f, P: Dictionary, from: String, a: Vector2, to: String, b: Vector2, good: String, way: Callable, more := {}) -> void:
	var li := {"from": from, "to": to, "eff": way.call(a, b), "goods": [good]}
	if P.has("dock") and not more.has("beasts") and (a == P.quay_at or b == P.quay_at):
		li["dock"] = true
	cart_ways(f, P, li, a, b, not more.has("beasts"))
	li.merge(more, true)
	P.links.append(li)


## Whether carts can go this way (li.eff is known), and how far it is for them: the town's own ("cart", "eff_cart"), and the hand carts of the dockhouse's men (HC1: "hand_cart"). Asked again when the way gets
## another end (PlotField._lay_stores).
static func cart_ways(f, P: Dictionary, li: Dictionary, a: Vector2, b: Vector2, on_foot := true) -> void:
	li["cart"] = f.town_has_carts(int(P.get("tid", 0))) and f._cart_way(a, b)
	li.erase("hand_cart")
	li.erase("eff_cart")
	if li.has("dock") and int(P.dock.men) > 0 and bool(RealCarry.cfg.handcart.on) and not is_inf(float(li.eff)) and f._cart_way(a, b):
		li["hand_cart"] = f._cart_eff(a, b)
	if (bool(li.cart) or li.has("hand_cart")) and on_foot:
		li["eff_cart"] = li.hand_cart if li.has("hand_cart") else f._cart_eff(a, b)   # (N5b: a cart's own way)


## HC1: the lanes have changed. Who is out with a hand cart where a cart can no longer go (stairs were built, a lane was taken away) leaves it standing and goes on by hand with all he has: nobody takes a cart up or
## down steps, and nothing is lost. Next time he sets off as the new plan says.
static func hand_carts(f, T: Dictionary) -> void:
	for ld in T.loads + T.get("returns", []):
		if str(ld.who) != "handcart":
			continue
		var stops: Array = ld.path.map(func(p): return str(p[0])) if ld.has("path") else [str(ld.from), str(ld.to)]
		for i in range(1, stops.size()):
			var a = f.live_spot(stops[i - 1], T)
			var b = f.live_spot(stops[i], T)
			if a != null and b != null and not (a as Vector2).is_equal_approx(b) and not f._cart_way(a, b):
				ld["who"] = "person"
				break


## What may be landed here: by the routes that come here, the trading ship and the outposts, and whatever lies there already.
static func _lands(f, tid: int, T: Dictionary) -> Dictionary:
	var out := {"": {}}                                        # the store house it is meant for ("" = none) -> {good: true}
	for r in Routes.list:
		if int(r.to) == tid and not Routes.is_coin(str(r.good)):
			(out.get_or_add(_named(f, tid, str(r.get("to_store", ""))), {}) as Dictionary)[str(r.good)] = true
		elif int(r.from) == tid and not Routes.is_coin(str(r.good)):   # (called off: it goes back)
			out[""][str(r.good)] = true
	for g in (Towns.book(tid).get("post", {}) as Dictionary).get("import", {}):
		out[""][str(g)] = true
	for s in f.services:
		if s.has("outpost") and int(s.outpost.home) == tid:
			Outposts.ready()
			out[""][str(Outposts.cfg.kinds[s.outpost.kind].good)] = true
	for k in T.places:
		if is_landed(str(k)):
			for b in T.places[k]:
				(out.get_or_add(str(k).get_slice("#", 1).trim_prefix("to") if str(k).contains("#") else "", {}) as Dictionary)[LiveFish.food_of(b)] = true
	for ld in T.loads:                                         # (and who is on his way back to it)
		if is_landed(str(ld.to)):
			for b in ld.items:
				(out.get_or_add(str(ld.to).get_slice("#", 1).trim_prefix("to") if str(ld.to).contains("#") else "", {}) as Dictionary)[LiveFish.food_of(b)] = true
	return out


## The spot of a named store house as the piles write it ("" = it names none, or it stands no more).
static func _named(f, tid: int, store: String) -> String:
	if store != "":
		for s in f.services:
			if str(s.at) == store and int(s.get("town", 0)) == tid:
				return key_at(s.at).trim_prefix(Q)
	return ""


## From the quay: stone and the like to the store house nearest to it, food and the other day's goods to the stalls that sell them.
static func _ways_from(f, tid: int, T: Dictionary, P: Dictionary, stores: Array, stalls: Array, q: Vector2, way: Callable, breathe := Callable()) -> void:
	P["tid"] = tid
	P["quays"] = []
	var by_quay := StockLive.by_way(stores, q, way)
	var L := _lands(f, tid, T)
	var ship_brings: Dictionary = (Towns.book(tid).get("post", {}) as Dictionary).get("import", {})
	for t in L:
		var key := key_at(q, "" if t == "" else "to" + str(t))
		_place(P, key, q)
		P.quays.append(key)
		var named := by_quay.filter(func(s): return t != "" and key_at(s[1]).trim_prefix(Q) == str(t))
		for g in L[t]:
			if breathe.is_valid() and await breathe.call():
				return
			var to: Array = named
			if to.is_empty() and t == "" and not _stock_good(g) and ship_brings.has(g):   # TRADE1: what the trading ship sells goes the way of what is made here: to a store house, and from there to the stalls
				if Furniture.lasts(g) > 0:
					_fetch_here(f, tid, P, key, q, g, way)
				if _by_store(f, P, key, q, GoodsLive.key_of(g), stores, stalls, way):
					continue
			if to.is_empty() and not _stock_good(g):
				to = stalls.filter(func(s): return s[1] == GoodsLive.key_of(g)).map(func(s): return [s[0], s[2], s[3]])
			if to.is_empty() and not (NewTime.foods().has(g) and not _stock_good(g)):   # (food that no stall sells stays on the quay: the families fetch it there)
				to = by_quay.slice(0, 1)
			if to.is_empty() and _stock_good(g):
				to = [[StockLive.HEAP, P.heap_at]]
			for s in to:
				_link(f, P, key, q, str(s[0]), s[1], GoodsLive.key_of(g) if not _stock_good(g) else g, way, {"why": "bought"} if named.is_empty() or not str(s[0]).begins_with("store:") else {"why": "bought", "named": true})   # (SH1: the player has said which store)
				if (s as Array).size() > 2 and str(s[2]) != "":
					P.links[-1]["late"] = str(s[2])                     # (nobody comes for it: the family that is to sell it does)
		# food that nobody fetches: the families do their shopping here
		var foods: Array = L[t].keys().filter(func(g): return NewTime.foods().has(g))
		if not foods.is_empty():
			var home := {}
			for h in f.plots.houses:
				if str(h.get("kind", "")) != "annex" and int(h.get("town", 0)) == tid:
					home[f.house_id(h)] = h
			var known := {}
			for S in P.shoppers:
				if breathe.is_valid() and await breathe.call():
					return
				known[str(S.fam)] = true
				if home.has(str(S.fam).get_slice("/", 0)):
					_shop_here(f, S, key, home[str(S.fam).get_slice("/", 0)].m, q, float(way.call(home[str(S.fam).get_slice("/", 0)].m, q)), foods)
			if LiveFish.held(T, key) > 0:                          # (a town without a stall: from the day the first food lies on its quay)
				for hid in home:
					for i in int(home[hid].get("families", 1)):
						var fam := "%s/%d" % [hid, i]
						if not known.has(fam):
							var e := float(way.call(home[hid].m, q))
							if not is_inf(e):
								var S := {"fam": fam, "stall": key, "eff": e, "first": true, "options": []}
								_shop_here(f, S, key, home[hid].m, q, e, foods)
								P.shoppers.append(S)


## TRADE1: from the quay to the nearest store house that serves a stall for this good (of what has no stall, furniture: any store house, the families fetch it there: Furniture), and first to a stall in need that is
## nearer than it, as with a maker's goods (GoodsLive near_first). A stall further off gets it straight from the quay only while the store has no room ("spill"). false = no store house does.
static func _by_store(f, P: Dictionary, key: String, q: Vector2, good: String, stores: Array, stalls: Array, way: Callable) -> bool:
	var mine: Array = stalls.filter(func(s): return s[1] == good)
	var feeds := {}                                            # store house -> it sends to one of them
	for li in P.links:
		if (li.goods as Array).has(good) and mine.any(func(s): return s[0] == str(li.to)):
			feeds[str(li.from)] = true
	var serve := StockLive.by_way(stores.filter(func(s): return (feeds.has(str(s[0])) or mine.is_empty()) and (StoreRules.outside(good) or not (P.get("yards", {}) as Dictionary).has(str(s[0])))), q, way)   # (DEMO-STORE: not a yard for what needs a roof)
	if serve.is_empty() or Furniture.lasts(GoodsLive.sum_name(good)) <= 0 and mine.is_empty():
		return false
	var e := float(way.call(q, serve[0][1]))
	if is_inf(e):
		return false
	_link(f, P, key, q, str(serve[0][0]), serve[0][1], good, way, {"why": "bought", "serve": serve.map(func(s): return str(s[0]))})
	for s in mine:
		var fams := 0
		for b in (P.get("buys", {}) as Dictionary).get(good, []):
			fams += int(b[2]) if str(b[3][0]) == str(s[0]) else 0
		if NewTime.foods().has(good):
			fams = (P.shoppers as Array).filter(func(S): return str(S.stall) == str(s[0]) or (S.get("options", []) as Array).any(func(o): return str(o.stall) == str(s[0]))).size()
		var more := {"why": "bought", "fill": fams}               # (as much as a day of its families)
		if float(way.call(q, s[2])) >= e:
			more["spill"] = str(serve[0][0])
		_link(f, P, key, q, str(s[0]), s[2], good, way, more)
		if str(s[3]) != "":
			P.links[-1]["late"] = str(s[3])
	return true


## TRADE1: furniture has no stall: the families walk to a store house for it, and when there is none in any store in their reach, to the quay itself, while pieces lie there (a store takes only a few).
static func _fetch_here(f, tid: int, P: Dictionary, key: String, q: Vector2, good: String, way: Callable) -> void:
	var reach := float(Households.cfg.needs[str(Trades.cfg.goods[good].need)].reach)
	var by := {}
	var home := {}
	for h in f.plots.houses:
		if str(h.get("kind", "")) != "annex" and int(h.get("town", 0)) == tid:
			home[f.house_id(h)] = h
	for e in (P.get("fetch", {}) as Dictionary).get(good, []):
		var id := str(e[0]).get_slice("/", 0)
		if not by.has(id):
			by[id] = [float(way.call(home[id].m, q)) if home.has(id) else INF, key]
			if by[id][0] <= reach:
				by[id].append(_home(f, home[id].m, q, by[id][0]))   # (DEMO-EFFORT3: and the walk home)
		if by[id][0] <= reach:
			(e[1] as Array).append(by[id])


## TRADE1: so much of what he asked the trading ship for is not needed this time: {good: units} (TradePost.basket less). Of the goods the families buy: what lies unsold in the town; once the town has makers of its own the
## ship brings only what they fall short by until its next call, so that the bought never takes the work from them. The others (grain, salt, stone) come as asked, as they always did.
static func not_needed(tid: int, work: Dictionary) -> Dictionary:
	var out := {}
	var T: Dictionary = LiveFish.towns.get(tid, {})
	var book := Towns.book(tid)
	if T.is_empty() or not on(tid):
		return out
	var there := LiveFish.there(T)
	for g in TradePost.of(book).import:
		if _stock_good(g):
			continue
		var makes := 0.0
		for m in work.get("makers", []):
			if str(m.good) == str(g) and not bool(m.get("stored", false)):
				makes += float(m.get("can", 0))
		var lies := int(there.get(GoodsLive.key_of(g), 0))
		var n := lies
		if makes > 0.0:
			var asked := int(TradePost.of(book).import[g])
			var short := maxi(0, ceili((_want(T, work, g) - makes) * float(TradePost.cfg.ship.every_days)) - lies)
			if Keeping.rests(g):
				short = mini(short, maxi(0, Keeping.enough(book, g) - lies))
			n = maxi(n, asked - short)
		out[g] = n
	return out


## How many of a good the families would take in a day: who can buy it (the day's sum), who shops for food, whose furniture is due.
static func _want(T: Dictionary, work: Dictionary, good: String) -> float:
	var P: Dictionary = T.get("plan", {})
	if Furniture.lasts(good) > 0:
		var fams := {}
		for e in (P.get("fetch", {}) as Dictionary).get(good, []):
			fams[str(e[0])] = true
		return float(Furniture.a_day(good, fams.size()))
	if NewTime.foods().has(good):
		return float((P.get("shoppers", []) as Array).size())
	var by := {}
	for b in (work.get("buys", {}) as Dictionary).get(good, []):
		by[b[2]] = int(b[3])
	return float(by.values().reduce(func(a, x): return a + x, 0))


## DEMO-EFFORT3: the effort of the walk home from the quay at `q` to the door at `door`; `eff` is the walk there. (A test's stand-in for the field does not know: the same.)
static func _home(f, door: Vector2, q: Vector2, eff: float) -> float:
	return f._home_eff(door, q, eff) if f.has_method("_home_eff") else eff


## (DEMO-EFFORT3: from the door at `door` to the quay at `q` is `eff`; the climb home has its own effort.)
static func _shop_here(f, S: Dictionary, key: String, door: Vector2, q: Vector2, eff: float, foods: Array) -> void:
	if is_inf(eff):
		return
	if not S.has("options"):
		S["options"] = [{"stall": str(S.stall), "eff": float(S.eff), "eff_walk": float(S.get("eff_walk", S.eff)), "eff_home": float(S.get("eff_home", S.eff)), "good": ""}]
	var home := _home(f, door, q, eff)
	for g in foods:
		S.options.append({"stall": key, "eff": eff, "eff_home": home, "good": g})


## To the quay: for each route, for the trading ship, for a founding boat.
static func _ways_to(f, tid: int, T: Dictionary, w: Dictionary, P: Dictionary, stores: Array, stalls: Array, q: Vector2, way: Callable, breathe := Callable()) -> void:
	var from_all: Array = stores if not stores.is_empty() else [[StockLive.HEAP, P.heap_at]]
	var left := {}                                             # what the day's sum leaves over of the day's goods: so much may be sent off
	for g in w.get("goods", {}):
		var G: Dictionary = w.goods[g]
		left[g] = int(G.get("left", 0)) + int(G.get("no_stall", 0)) + int(G.get("in_store", 0))
	P["left_over"] = left
	var docks: Dictionary = f.docks_by_town()
	for r in Routes.from_town(tid):
		if breathe.is_valid() and await breathe.call():
			return
		var g := str(r.good)
		if Routes.is_coin(g):
			continue
		var land := Routes.is_land(r)
		var key := key_at(q, "r%d" % int(r.id))
		var at := q
		var over := {}
		if land:
			at = f.route_end(int(r.to), str(r.get("to_store", "")))
			key = key_at(at, "r%d" % int(r.id))
			var W: Dictionary = f.land_way_between(tid, int(r.to), str(r.get("from_store", "")), str(r.get("to_store", ""))) if Haul.roads_on else {}
			var e := float(W.get("effort", r.get("effort", INF)))
			over = {"eff": e, "cart": f.town_has_carts(tid) and not is_inf(float(W.get("cart", INF))) and (W.get("legs", []) as Array).size() != 2, "beasts": true}
		_place(P, key, at)
		var from := from_all
		if str(r.get("from_store", "")) != "":
			from = stores.filter(func(s): return str(s[1]) == str(r.from_store))
		_ways_of(f, T, P, key, at, g, from, stalls if str(r.get("from_store", "")) == "" else [], way, "route_out", over)
		P.boats.append(_boat(f, T, r, key, docks))
		if str(r.get("from_store", "")) != "":                   # (the player's choice where it loads: only what that store house has)
			P.boats[-1]["store"] = str(from[0][0]) if not from.is_empty() else "none"
	if f.has_trade_post(tid):
		TradePost.ready()
		var post := TradePost.of(Towns.book(tid))
		var key := key_at(q, "ship")
		_place(P, key, q)
		P["ship"] = {"key": key, "day": int(T.get("day", 0)) + (int(TradePost.cfg.ship.every_days) if post.has("called") else maxi(0, int(TradePost.cfg.ship.every_days) - 1 - int(post.days))), "hour": Coin.hour(float(TradePost.cfg.ship.sail.in_to)), "goods": []}
		if not bool(T.get("boats_told", true)):                  # (at sunrise the plan is for the day that begins; "called" is over by then)
			P.ship.day = int(P.ship.day) + 1
		while RoughSea.closed(f, RoughSea.day() + int(P.ship.day) - int(T.get("day", 0)) - RoughSea.turning, Vector2.INF, tid):   # ROUGH1
			P.ship.day = int(P.ship.day) + 1
		for g in TradePost.cfg.goods:
			if post.export.has(g):
				_ways_of(f, T, P, key, q, str(g), from_all, stalls, way, "ship_out", {})
				P.ship.goods.append({"good": str(g), "keep": TradePost.keeps(str(g))})
				if str(StockLive.cfg().get("sold", {}).get(g, "")) == "share" and stalls.any(func(s): return s[1] == str(g)):   # salted fish: so much of it is for the town's own stalls (trades.json stall_share)
					P.ship.goods[-1]["stalls"] = float((Trades.cfg.goods[g] as Dictionary).get("stall_share", 1.0))
	for v in Voyages.list:
		if int(v.from) == tid and v.has("loading"):
			var key := key_at(q, "v%d" % int(v.id))
			_place(P, key, q)
			for k in _asides(T, int(v.id), key):
				_place(P, k, _spot(k))
				for g in v.loading:
					_link(f, P, k, _spot(k), key, q, str(g), way, {"cls": 2, "why": "founding_out"})


static func _spot(key: String) -> Vector2:
	var p := key.trim_prefix(Q).get_slice("#", 0).split(",")
	return Vector2(float(p[0]), float(p[1]))


static func _asides(T: Dictionary, id: int, dest: String) -> Array:
	return T.places.keys().filter(func(k): return str(k).begins_with(Q) and str(k).ends_with("#v%d" % id) and str(k) != dest)


## The ways that bring one good to a pile: from the store houses, from the door of a maker whom no stall or store house is near, and what the stalls have left over.
static func _ways_of(f, T: Dictionary, P: Dictionary, key: String, at: Vector2, good: String, from: Array, stalls: Array, way: Callable, why: String, over: Dictionary) -> void:
	var name := good if _stock_good(good) else GoodsLive.key_of(good)
	var more := {"fill": 0, "why": why, "cls": 3}
	more.merge(over, true)
	for s in from:
		if s[0] != StockLive.HEAP or _stock_good(good):
			_link(f, P, str(s[0]), s[1], key, at, name, way, more)
	if _stock_good(good):
		return
	for L in P.landings:
		if str(L.get("good", "fish")) == name and str(L.to) == "" and LiveFish.held(T, "land:" + str(L.house)) + int(L.n) > 0:
			_link(f, P, "land:" + str(L.house), L.at, key, at, name, way, more)
			P.links[-1]["leave"] = 0 if int(L.get("keep", 0)) >= 1 << 30 else int(L.get("keep", 0))
	for s in stalls:
		if s[1] == name:
			_link(f, P, str(s[0]), s[2], key, at, name, way, more)


## One route as the live hours know it: {"id", "good", "key", "land", "day" and "hour" of its next sailing, "every", "take": the most it takes, "sails": it is known that it sails then, "keep"}.
static func _boat(f, T: Dictionary, r: Dictionary, key: String, docks: Dictionary) -> Dictionary:
	var g := str(r.good)
	var land := Routes.is_land(r)
	var take := 1 << 20 if land else RealCarry.hold_for(int(Routes.cfg.boats[r.boat].hold), g)
	if not land and Haul.on:                                  # no dock at one end: only so much a day can be carried through the water
		for tid in [int(r.from), int(r.to)]:
			if not docks.has(tid) and not (tid == int(r.to) and Play.families(tid) == 0):
				take = mini(take, int(floor(float(Haul.cfg.beach_most) * Calm.speed(f.town_calm(tid)))))
	var day := int(T.get("day", 0))
	var in_days := 0
	if not bool(r.get("loading", false)):
		in_days = maxi(1, Routes.every(r) - int(r.days)) if not land else 1
	if not bool(T.get("boats_told", true)):                   # at sunrise, before it is known who sails: the plan is for the day that begins
		day += 1
		in_days = maxi(0, Routes.every(r) - int(r.days) - 1)
	var from := float(Coin.hour(float(SeaSpeed.cfg.route.leave))) if not SeaSpeed.cfg.is_empty() else 8.0
	if r.has("go"):
		from = Coin.hour(clampf(float(r.go.out_from) + float(r.go.get("late", 0.0)), 0.0, 1.0))
	var stopped := bool(r.get("no_dock", false)) or bool(r.get("no_depth", false)) or (Routes.paused(r) and not bool(r.get("loading", false)))   # (UI1: one that is loading today still sails)
	return {"id": int(r.id), "good": g if _stock_good(g) else GoodsLive.key_of(g), "sum": g, "key": key, "land": land, "day": day + in_days, "hour": from, "every": Routes.every(r), "take": 0 if stopped else take,
		"sails": bool(r.get("loading", false)), "keep": int(Routes.cfg.keep.get(g, 0))}


## What would change the piles and ways of a town: when it is another, the plan is made again.
static func sig(tid: int) -> int:
	var h := 17                                                # (asked at every step of the rules: numbers, no lists)
	for r in Routes.list:
		if int(r.from) == tid or int(r.to) == tid:
			h = _mix(h, int(r.id) * 64 + Routes.every(r) * 8 + (1 if Routes.is_land(r) else 0) + (2 if bool(r.get("no_dock", false)) else 0) + (4 if bool(r.get("no_depth", false)) else 0) + (1 << 30 if Routes.paused(r) else 0))
			h = _mix(_mix(h, str(r.good).hash()), str(r.boat).hash())
	var post: Dictionary = Towns.book(tid).get("post", {})
	for w in ["export", "import"]:
		for g in post.get(w, {}):
			h = _mix(h, str(g).hash())
		h = _mix(h, 1)
	for v in Voyages.list:
		if int(v.from) == tid and v.has("loading"):
			h = _mix(h, int(v.id))
	return h


static func _mix(h: int, n: int) -> int:
	return (h * 1000003 + n) & 0xffffffffffff


## Whose piles this town has today: {"quay", "ours": {the name after "#": it lies on our own quay}, "export"}.
static func _ours(tid: int, q: Vector2) -> Dictionary:
	var ours := {"ship": true}
	for r in Routes.from_town(tid):
		ours["r%d" % int(r.id)] = not Routes.is_land(r)
	for v in Voyages.list:
		if int(v.from) == tid and v.has("loading"):
			ours["v%d" % int(v.id)] = true
	return {"quay": q, "ours": ours, "export": (Towns.book(tid).get("post", {}).get("export", {}) as Dictionary).duplicate()}


## The piles are those of today: what nobody will take any more (a route given up, a good the ship is not sold any longer, a founding boat that is gone), and what lies on a quay that is no more, becomes
## landed goods of the quay there is now, and is fetched from there. Who is on his way to such a pile brings it to the new one.
static func tidy(T: Dictionary, O: Dictionary, P := {}) -> void:
	var q: Vector2 = O.quay
	var ours: Dictionary = O.ours
	var here := key_at(q)
	var to_of := func(key: String) -> String:                   # where a pile belongs now
		var whose := key.get_slice("#", 1) if key.contains("#") else ""
		if whose.begins_with("v") and ours.has(whose):
			return key if key != T.get("quay_was", "") + "#" + whose else key_at(q, whose)
		if ours.has(whose):
			return key_at(q, whose) if ours[whose] else key          # (a road's far end is at the other town)
		return key_at(q, whose) if whose.begins_with("to") else here
	for ld in T.loads:
		if str(ld.to).begins_with(Q):
			ld.to = to_of.call(str(ld.to))
			if P.has("places"):                                   # (a plan that is kept; not a sketch)
				_place(P, str(ld.to), q if not str(ld.to).contains("#r") else _spot(str(ld.to)))
		if str(ld.from).begins_with(Q) and P.has("places"):      # (he walks from where he took it)
			(P.get_or_add("spots", {}) as Dictionary)[str(ld.from)] = _spot(str(ld.from))
	for k in T.places.keys():
		var key := str(k)
		if not key.begins_with(Q):
			continue
		var to: String = to_of.call(key)
		if to != key:
			_over(T, key, to, func(_g): return true)
			T.places.erase(k)
		elif key.ends_with("#ship"):
			_over(T, key, here, func(g): return not (O.export as Dictionary).has(GoodsLive.sum_name(g) if not _stock_good(g) else g))
	T["quay_was"] = here


static func _over(T: Dictionary, from: String, to: String, which: Callable) -> void:
	for b in (T.places[from] as Array).duplicate(true):
		var g := LiveFish.food_of(b)
		if which.call(g):
			LiveFish._put(T, to, LiveFish._take(T.places[from], int(b[0]), g))
			if is_landed(to) and not is_landed(from):
				_came(T, g, "back", int(b[0]))


# ---------------------------------------------------------------- the hours

## The hours of the day at which something of this happens (LiveDay.build).
static func hours(T: Dictionary) -> Array:
	var P: Dictionary = T.get("plan", {})
	if not P.has("quay_at"):
		return []
	var out := [float(cfg().stock_from_hour), float(cfg().left_from_hour)]
	for b in P.get("boats", []):
		if int(b.day) == int(T.day) and bool(b.sails) and not bool(b.land):
			out.append(float(b.hour))
	if P.has("ship") and int(P.ship.day) == int(T.day):
		out.append(float(P.ship.hour))
	for k in P.get("quays", []):
		for b in T.places.get(k, []):
			out.append(fetch_hour(T, k, LiveFish.food_of(b)))
	return out


## From when on (today's hours) what lies here is fetched by those who need it: so long after somebody last came for it. The night does not count (as WorksLive.fetch_hour).
static func fetch_hour(T: Dictionary, key: String, good: String) -> float:
	return maxf(LiveFish.since(T, key, good), float(Coin.cfg.day.dawn_hour)) + float(cfg().fetch_after_h)


## What the moment asks again and again about one good of one pile, looked up once after each new plan. Never saved.
class Pile:
	extends RefCounted
	var b := {}                            # the route in the plan (P.boats); {} = the trading ship's
	var id := ""
	var key := ""
	var good := ""                         # as the crates are called
	var sum := ""                          # as the plan calls it
	var kg := ""                           # key + "|" + good
	var kept := false                      # one of the stock's goods
	var land := false
	var take := 0
	var keep := 0
	var stalls := -1.0                     # the part of it that is for the town's own stalls (salted fish)
	var want := -1                         # how much may lie there now
	var rots := false                      # seafood: only the evening before it sails, and only what is fresh enough
	var fresh := -1                        # = landed on this day or later


class Piles:
	extends RefCounted
	var all: Array[Pile] = []              # the routes in their order, then the ship's goods
	var ways := []                         # [LiveDay.Way, Pile]
	var stores := PackedStringArray()
	var stalls := PackedStringArray()
	var places := -1                       # how many places the town had when these were listed
	var due := {}                          # "quay|good" -> the hour since which somebody may fetch it, looked at already


static func _piles(T: Dictionary, D: LiveDay) -> Piles:
	var out := Piles.new()
	var P: Dictionary = T.plan
	var by := {}
	for b: Dictionary in P.boats:
		var p := Pile.new()
		p.b = b
		p.id = str(b.id)
		p.key = b.key
		p.good = str(b.good)
		p.kept = _stock_good(p.good)
		p.land = bool(b.land)
		p.take = int(b.take)
		p.keep = int(b.keep)
		out.all.append(p)
	for g: Dictionary in P.get("ship", {}).get("goods", []):
		var p := Pile.new()
		p.key = P.ship.key
		p.sum = g.good
		p.kept = _stock_good(p.sum)
		p.good = p.sum if p.kept else GoodsLive.key_of(p.sum)
		p.keep = int(g.keep)
		p.stalls = float(g.get("stalls", -1.0))
		out.all.append(p)
	for p in out.all:
		p.rots = rots(p.good)
		p.kg = p.key + "|" + p.good
		by[p.kg] = p
	for e: LiveDay.Way in D.links:
		if by.has(e.to_key):
			out.ways.append([e, by[e.to_key]])
	return out


## One moment of the live rules (LiveFish._moment). Rules only: nothing but T is read or changed here.
static func moment(T: Dictionary, t: float, D: LiveDay) -> void:
	var P: Dictionary = T.plan
	if not P.has("quay_at"):
		return
	T["boats_done"] = true                                     # (after() has something to look at)
	if D.piles == null:
		D.piles = _piles(T, D)
	var A: Piles = D.piles
	if A.places != T.places.size():
		A.places = T.places.size()
		A.stores.clear()
		A.stalls.clear()
		for k: String in T.places:
			if StockLive.is_store(k):
				A.stores.append(k)
			elif k.begins_with("stall:"):
				A.stalls.append(k)
	var day := int(T.day)
	var ship: Dictionary = P.get("ship", {})
	# 1. who casts off takes what lies on the quay
	for p in A.all:
		if p.id == "" or p.land or not bool(p.b.sails) or int(p.b.day) != day or t < float(p.b.hour) - 0.0001:
			continue
		var got := LiveFish._take(T.places.get(p.key, []), p.take, p.good)
		var n := LiveFish._sum(got)
		(T.get_or_add("cast_off", {}) as Dictionary)[p.id] = {"n": n, "behind": LiveFish.held(T, p.key) + maxi(0, int(T.get("boat_wish", {}).get(p.id, 0)) - n - LiveFish.held(T, p.key))}
		_gone(T, p.good, got)
		p.b.sails = false
		p.b.day = int(p.b.day) + int(p.b.every)
		(T.get_or_add("boat_wish", {}) as Dictionary).erase(p.id)
		D.look_everywhere()
	if not ship.is_empty() and int(ship.day) == day and t >= float(ship.hour) - 0.0001:
		var room := int(TradePost.cfg.ship.hold)
		var sold := {}
		for p in A.all:
			if p.id != "":
				continue
			var got := LiveFish._take(T.places.get(p.key, []), room, p.good)
			if not got.is_empty():
				sold[p.sum] = LiveFish._sum(got)
				room -= int(sold[p.sum])
				_gone(T, p.good, got)
		T["ship_took"] = sold
		ship.day = int(ship.day) + int(TradePost.cfg.ship.every_days)
		D.look_everywhere()
	# 2. how much more is to be brought
	if t >= float(cfg().left_from_hour) - 0.0001 and int(T.get("left_day", -1)) != day:
		T["left_day"] = day
		_shares(T, P)
	if not A.all.is_empty():
		_wants(T, t, D, A, day)
	# 3. food that nobody has fetched for so long: the families may do their shopping on the quay
	var opened: Dictionary = T.get_or_add("quay_open", {})
	for k: String in P.get("quays", []):
		for g: String in D.have(k):
			if g == "":
				continue
			var kg := k + "|" + g
			var h := fetch_hour(T, k, g)
			if h > t + 0.0001:
				continue
			if A.due.get(kg, -INF) != h:                          # (looked at once when its hour has come; from then on whoever is back from a way looks at it: LiveDay.clock)
				A.due[kg] = h
				D.look[k] = true
			if not opened.has(kg):
				opened[kg] = true
				T["shop"] = true
	for k in opened.keys():
		if D.have(str(k).get_slice("|", 0)).get(str(k).get_slice("|", 1), 0) <= 0:
			opened.erase(k)


## How much of each good may lie at the pile of each boat and of the ship now; where it is more than before, the places it comes from are looked at.
static func _wants(T: Dictionary, t: float, D: LiveDay, A: Piles, day: int) -> void:
	var from_noon := t >= float(cfg().stock_from_hour) - 0.0001
	var ship: Dictionary = T.plan.get("ship", {})
	var room := int(TradePost.cfg.ship.hold) if not ship.is_empty() else 0
	var lying := {}                                            # good -> crates of it in the store houses, counted once
	var spoken := {}                                           # good -> what others of these boats still have to come
	var left_for: Dictionary = T.get("left_for", {})
	var wish: Dictionary = T.get("boat_wish", {})
	var more := false
	for p in A.all:
		var last: int = int(p.b.day if p.id != "" else ship.day) - day   # days until it sails
		var open := last <= 0 or (last == 1 and from_noon)
		if p.land:
			open = LiveFish.day_time(t) and fposmod(t, 24.0) < float(cfg().road_until_hour)
		var want := 0
		var fresh := -1
		if p.rots:                                              # (it is no use to bring it earlier: it would rot on the quay)
			fresh = fresh_from(day + last)
			if last <= 0 or last == 1 and int(T.get("left_day", -1)) == day:
				want = int(left_for.get(p.kg, 0))
		elif not p.kept:
			want = int(left_for.get(p.kg, 0))
			if p.id != "":
				want = mini(p.take, want)
		elif open:
			var there: int = D.have(p.key).get("" if p.id != "" else p.good, 0) + D.on_road(p.kg)
			if not lying.has(p.good):
				var n := 0
				for k in A.stores:
					n += D.have(k).get(p.good, 0)
				lying[p.good] = n
			var free := maxi(0, lying[p.good] - p.keep - spoken.get(p.good, 0))
			if p.id == "":
				if p.stalls >= 0.0 and free > 0:
					var n := 0
					var serves := StockLive.serves(p.good)
					var begun: Dictionary = T.get("open", {})
					for k in A.stalls:
						n += D.have(k).get(p.good, 0) * serves
						if not begun.is_empty():
							n += int(begun.get(k + "|" + p.good, 0))
					var out := int(ceil(float(n) / float(serves)))
					free = maxi(0, free - maxi(0, int(ceil(float(free + there + out) * p.stalls)) - out))
				want = mini(room, there + free)
			else:
				want = mini(p.take, there + free)
				if p.land and free > 0 and _loads_to(T, p.key) >= int(cfg().road_loads):
					want = mini(want, there)
			spoken[p.good] = spoken.get(p.good, 0) + maxi(0, want - there)
		if p.id == "":
			if room > 0:
				room = maxi(0, room - maxi(D.have(p.key).get(p.good, 0) + D.on_road(p.kg), want))
		elif last <= 0 or not p.land:
			wish[p.id] = maxi(want, 0)
		if want != p.want or fresh != p.fresh:
			p.want = want
			p.fresh = fresh
			more = true
	if not wish.is_empty():
		T["boat_wish"] = wish
	if more:
		for w in A.ways:
			var e: LiveDay.Way = w[0]
			var want: int = w[1].want
			if want > e.fill:
				D.look[e.from] = true
				D.sated.erase(e.to_key)
			e.fill = want
			e.fresh = w[1].fresh


## Does this good (as the crates are called) spoil? All seafood does (RealCarry fish.foods).
static func rots(good: String) -> bool:
	return (RealCarry.cfg.fish.foods as Array).has(good)


## Seafood landed on this day or later is still good in the morning of day `sails`.
static func fresh_from(sails: int) -> int:
	return maxi(0, sails - int(RealCarry.cfg.fish.spoil_days))


## So much of a good has left the town for good.
static func _gone(T: Dictionary, good: String, items: Array) -> void:
	T.count.shipped = int(T.count.shipped) + LiveFish._sum(items)
	if not _stock_good(good):                                 # (the stock's goods were written down when they left their store house)
		LiveFish._tell(T, "route_out", items)


static func _loads_to(T: Dictionary, key: String) -> int:
	return T.loads.filter(func(ld): return str(ld.to) == key).size()


## The day's goods, in the afternoon: each boat gets its part of what the day's sum leaves over, as far as it is really there; the routes in the order they were made, then the ship.
## Second round on O11 (28 Dec 2026): of seafood it is what would rot that counts, not the day's sum (which may say that all of it is sold, while half of it rots on the stall): what was landed today less as much
## as the families bought on the best of the last days (T.sells). A boat gets its part only on the evening before it sails.
static func _shares(T: Dictionary, P: Dictionary) -> void:
	var out := {}
	var left: Dictionary = (P.get("left_over", {}) as Dictionary).duplicate()
	var there := {}
	var piles: Array = P.boats.map(func(b): return [b.key, b.good, b.sum, int(b.take) if int(b.take) < 1 << 20 else int(Haul.cfg.land_free_most), int(b.day), str(b.get("store", ""))])
	for g in P.get("ship", {}).get("goods", []):
		if not _stock_good(g.good):
			piles.append([P.ship.key, GoodsLive.key_of(g.good), g.good, int(TradePost.cfg.waiting_most), int(P.ship.day), ""])
	for p in piles:
		if _stock_good(p[1]):
			continue
		if rots(p[1]):
			var from := fresh_from(int(p[4]))
			if int(p[4]) > int(T.day) + 1:
				continue
			if not there.has(p[1]):
				there[p[1]] = _to_spare(T, p[1], from, int(left.get(p[2], 0)))
			var lie := LiveFish.held_food(T, p[0], p[1])
			var k := clampi(int(there[p[1]]), 0, maxi(0, int(p[3]) - LiveFish.held_fresh(T, p[0], p[1], from)))
			if p[5] != "":
				k = mini(k, _fresh_at(T, p[1], from, p[5]))
			there[p[1]] = int(there[p[1]]) - k
			out[p[0] + "|" + p[1]] = lie + k
			continue
		if not there.has(p[1]):
			there[p[1]] = 0
			for k in T.places:
				if str(k).begins_with("store:") or str(k).begins_with("stall:") or (str(k).begins_with("land:") and GoodsLive.has(p[1])):
					there[p[1]] += LiveFish.held_food(T, str(k), p[1])
		var lies := LiveFish.held_food(T, p[0], p[1])
		var n := clampi(mini(int(left.get(p[2], 0)), int(there[p[1]])), 0, maxi(0, int(p[3]) - lies))
		left[p[2]] = int(left.get(p[2], 0)) - n
		there[p[1]] = int(there[p[1]]) - n
		out[p[0] + "|" + p[1]] = lies + n
	T["left_for"] = out


## So much of a seafood the families will not buy before it spoils. Before a whole day has been counted: what the day's sum says (`left`).
static func _to_spare(T: Dictionary, good: String, from: int, left: int) -> int:
	var n := _fresh_at(T, good, from)
	var sells: Array = (T.get("sells", {}) as Dictionary).get(good, [])
	return maxi(0, n - int(sells.max())) if not sells.is_empty() else mini(left, n)


## The fresh crates of a seafood in the store houses, on the stalls and where it was landed, and on their way there. only = in this store house.
static func _fresh_at(T: Dictionary, good: String, from: int, only := "") -> int:
	var mine := func(k: String) -> bool:
		return k == only if only != "" else k.begins_with("store:") or k.begins_with("stall:") or k.begins_with("land:")
	var n := 0
	for k: String in T.places:
		if mine.call(k):
			n += LiveFish.held_fresh(T, k, good, from)
	for ld in T.loads:
		if str(ld.who) != "shopper" and mine.call(str(ld.to)):
			for b in ld.items:
				n += int(b[0]) if LiveFish.food_of(b) == good and int(b[1]) >= from else 0
	return n


# ---------------------------------------------------------------- what the moment did, told to the game

## Goods have been laid on this town's quay: by a boat, or back from a pile that nobody takes. why = the records' word for it. parts = of which quarries stone is.
static func land(f, tid: int, good: String, n: int, why: String, parts := {}, store := "") -> void:
	if n <= 0:
		return
	var T: Dictionary = LiveFish.towns[tid]
	var name := good if _stock_good(good) else GoodsLive.key_of(good)
	var to := _named(f, tid, store)
	var key := key_at(T.plan.quay_at, "" if to == "" else "to" + to)
	var into := _yard(f, tid, T, name, n, why, parts) if to == "" else 0      # HARB1: what a work at the harbour still needs is put down in its yard
	n -= into
	if n <= 0:
		return
	LiveFish._put(T, key, [[n, int(T.day), name]])
	T.count.start = int(T.count.start) + n
	_came(T, name, why, n)
	if good == "stone":
		Origins.pour(parts, T.get_or_add("quay_stone", {}))
	if not _stock_good(good):
		LiveFish._tell_n(T, "ship_in" if why == "ship_in" else "route_in", name, n)
		var b := Towns.book(tid)
		if why != "ship_in":                                     # (TRADE1: a ship does not come every day: the day's sum must not count on as much again tomorrow)
			(b.get_or_add("landed", {}) as Dictionary)[good] = int(b.get("landed", {}).get(good, 0)) + n
	if not (T.plan.links as Array).any(func(li): return str(li.from) == key and (li.goods as Array).has(name)):
		_plan_anew(f, tid, T)                                    # (nobody expected this here: the ways from the quay for it)
	else:
		var D := LiveDay.kept(T)
		if D != null:
			D._at(fetch_hour(T, key, name), "")
	T["next"] = minf(float(T.get("next", INF)), float(T.hour))   # (it is looked at now)


## HARB1: stone and wood that a boat brings to a town with a quay, pier or breakwall being built near its landing place go straight into the roped yard beside it, as much as that work takes in the next sunrises.
## The rest lies on the quay and goes to the store house, as ever. Returns how much. (It is the town's, and in the work, at once: it never was in the stock.)
static func _yard(f, tid: int, T: Dictionary, name: String, n: int, why: String, parts: Dictionary) -> int:
	if not name in HarbourSite.GOODS or not BuildLive.on():
		return 0
	var got := 0
	for s in f.services:
		if got >= n or int(s.get("town", 0)) != tid or not s.has("site") or not HarbourSite.waits(s) or not HarbourSite.paced(s.site) or (s.site.get("yard", []) as Array).is_empty():
			continue
		if WorksYard.middle(s.site.yard).distance_to(T.plan.quay_at) > float(WorksYard.cfg().boats):
			continue
		var more := mini(n - got, int(HarbourSite.asks(s).get(name, 0)))
		if more > 0:
			f.yard_got(s, name, more, why, Origins.take(parts, more) if name == "stone" else {})
			got += more
	return got


static func _came(T: Dictionary, good: String, why: String, n: int) -> void:
	if _stock_good(good):
		((T.get_or_add("came_by", {}) as Dictionary).get_or_add(good, []) as Array).append([why, n])


## Crates from the quay have come to a store house (StockLive.arrived): why they are the town's, for the records.
static func fetched(T: Dictionary, items: Array) -> void:
	for b in items:
		var g := LiveFish.food_of(b)
		var n := int(b[0])
		if not _stock_good(g):
			continue
		var by: Array = T.get("came_by", {}).get(g, [])
		var into: Dictionary = (T.get_or_add("stock_in", {}) as Dictionary).get_or_add(g, {})
		while n > 0:
			var why := "back"
			var m := n
			if not by.is_empty():
				why = str(by[0][0])
				m = mini(n, int(by[0][1]))
				by[0][1] = int(by[0][1]) - m
				if int(by[0][1]) <= 0:
					by.pop_front()
			into[why] = int(into.get(why, 0)) + m
			n -= m


## The live hours of a town are about to move on: has a route, an export or a founding boat come or gone since the plan was made?
## (In a window field._live_plans_ahead has asked the same just before, and has made the plan with its ways found a few in each picture: v1.487.)
static func before(f, tid: int, T: Dictionary, _book: Dictionary) -> void:
	if stale(tid, T):
		LiveFish.set_plan(T, f.live_plan(tid))


## Does this town need another plan because of its boats?
static func stale(tid: int, T: Dictionary) -> bool:
	if not T.get("plan", {}).has("quay_at") or bool(T.get("half", false)):
		return false
	if T.has("plan_due"):
		return true
	var seen := [int(T.get("plan_no", 0)), Routes.list, Towns.book(tid).get("post", {}), Voyages.list].hash()   # (quick to ask: as long as nothing at all has changed there, nor has this)
	if seen == int(T.get("boats_seen", 0)):
		return false
	if int(T.plan.boats_sig) != sig(tid):
		return true
	T["boats_seen"] = seen
	return false


## In the middle of a step, or at a click: the town needs another plan. In a window it is made before the rules' next step, once for all that came together, and its ways are found over several pictures.
static func _plan_anew(f, tid: int, T: Dictionary) -> void:
	if f.plans_ahead():
		T["plan_due"] = true
	else:
		LiveFish.set_plan(T, f.live_plan(tid))


static func after(f, tid: int, T: Dictionary, book: Dictionary) -> void:
	if not T.has("boats_done") or not T.get("plan", {}).has("quay_at"):   # (no moment since the last time: nothing has moved)
		return
	T.erase("boats_done")
	for id in T.get("cast_off", {}):
		for r in Routes.list:
			if str(int(r.id)) == str(id):
				var C: Dictionary = T.cast_off[id]
				r.erase("loading")
				r["aboard"] = int(C.n)
				r.last = int(C.n)
				r["empty"] = int(C.n) == 0
				r["short"] = int(C.behind)
				r.erase("stone_from")
				if str(r.good) == "stone":
					r["stone_from"] = {}
					Origins.move(T.get_or_add("stone_went", {}), r.stone_from, int(C.n))
	T.erase("cast_off")
	for b in T.plan.boats:
		for r in Routes.list:
			if int(r.id) == int(b.id):
				if not bool(b.land):
					r.waiting = LiveFish.held(T, b.key)
				elif LiveFish.held(T, b.key) > 0:                    # by land: they are there, and unload where they are
					var got := LiveFish._take(T.places[b.key], 1 << 30, b.good)
					_gone(T, b.good, got)
					var parts := {}
					if str(r.good) == "stone":
						Origins.move(T.get_or_add("stone_went", {}), parts, LiveFish._sum(got))
					r["came"] = int(r.get("came", 0)) + LiveFish._sum(got)
					_there(f, r, LiveFish._sum(got), parts)
	if T.has("ship_took"):
		var post := TradePost.of(book)
		var said := TradePost.words(TradePost.visit(book, T.ship_took, func(g: String, n: int): land(f, tid, g, n, "ship_in", {"plain": n} if g == "stone" else {}), not_needed(tid, f.trade_by.get(tid, {}))))
		post["called"] = true
		T.erase("ship_took")
		f.note = ("%s: " % str(book.name) if Towns.ids().size() > 1 and str(book.name) != "" else "") + said
		if f.game_ui:
			f.game_ui.toast(f.note)
	if T.plan.has("ship"):
		var waits: Dictionary = TradePost.of(book).waiting
		waits.clear()
		for g in T.plan.ship.goods:
			var n := LiveFish.held_food(T, T.plan.ship.key, g.good if _stock_good(g.good) else GoodsLive.key_of(g.good))
			if n > 0:
				waits[g.good] = n
	for v in Voyages.list:
		if int(v.from) == tid and v.has("loading"):              # (UI6: each boat of a fleet by itself; the fleet sails when none of them loads any more)
			var key := key_at(T.plan.quay_at, "v%d" % int(v.id))
			if _asides(T, int(v.id), key).all(func(k): return LiveFish.held(T, k) == 0) and _loads_to(T, key) == 0:
				T.count.shipped = int(T.count.shipped) + LiveFish.held(T, key)
				for k in _asides(T, int(v.id), "") + [key]:
					T.places.erase(k)
				v.erase("loading")
				f.founding_sails(v)


## A route's load is in the other town.
static func _there(f, r: Dictionary, n: int, parts := {}) -> void:
	var to := int(r.to)
	if on(to) and not f.town_sites().has(to) and (n > 0 or not Routes.is_land(r)):
		Routes.brought(r, n)                                    # IDLE1
	if n <= 0:
		return
	if on(to) and not f.town_sites().has(to):
		land(f, to, str(r.good), n, "route_in", parts, str(r.get("to_store", "")))
		return
	r["aboard"] = n
	r["stone_from"] = parts
	f._route_landed_at_once(r)


## The boat of this route is at the other town (field_harbour._route_ashore). True: its load lies on the quay there.
static func ashore(f, r: Dictionary) -> bool:
	if Routes.is_coin(str(r.good)) or not on(int(r.to)) or f.town_sites().has(int(r.to)):
		return false
	var n := int(r.get("aboard", 0))
	r.erase("aboard")
	_there(f, r, n, r.get("stone_from", {}))
	return true


## The hours from the boat's arrival until its load lies on the quay: calm water behind a breakwall is quicker, as for the fishing boats: the water where it is tied up
## (BW1; until then that at the town's first dock).
static func unload_h(f, r: Dictionary) -> float:
	var sp: Dictionary = f.moorings().spot("visit:%d" % int(r.id)) if f.land == "island" else {}
	return Calm.unload_h(f.calm_at(sp.at) if not sp.is_empty() else f.town_calm(int(r.to))) if on(int(r.to)) and not Routes.is_coin(str(r.good)) else 0.0


## A route is given up: what its boat has aboard is back on the quay of the town that sent it. (What waits there for it: tidy.)
static func turn_back(f, r: Dictionary) -> void:
	var tid := int(r.from)
	if on(tid) and not Routes.is_coin(str(r.good)) and int(r.get("aboard", 0)) > 0:
		var n := int(r.aboard)
		r.erase("aboard")
		land(f, tid, str(r.good), n, "back", r.get("stone_from", {}))


## Sunrise: the plan that is made now is for a day of which nobody knows yet who sails.
static func dawn(T: Dictionary) -> void:
	T["boats_told"] = false


## Sunrise, after Routes.day and field.plan_routes: now it is known who sails today, and when.
static func today(f) -> void:
	var docks: Dictionary = f.docks_by_town()
	for tid in LiveFish.towns:
		var T: Dictionary = LiveFish.towns[tid]
		T["boats_told"] = true
		if not on(int(tid)):
			continue
		var all := []
		for r in Routes.from_town(int(tid)):
			for b in T.plan.boats:
				if int(b.id) == int(r.id):
					all.append(_boat(f, T, r, b.key, docks))
		T.plan["boats"] = all
		T.plan["boats_sig"] = sig(int(tid))
		if not all.is_empty():
			T["changed"] = true


## A founding boat is ordered: its stone and timber are put aside where they lie (its price is paid: Voyages.sail), are brought to the quay, and then it sails.
## UI6: or several that sail together: the day is planned anew once for all of them.
static func order(f, tid: int, what) -> void:
	var any := false
	for v in what if what is Array else [what]:
		any = _put_by(f, LiveFish.towns[tid], v) or any
	if any:
		_plan_anew(f, tid, LiveFish.towns[tid])


static func _put_by(f, T: Dictionary, v: Dictionary) -> bool:
	var want := {}
	for g in ["stone", "wood"]:
		if int(v.cargo.get(g, 0)) > 0:
			want[g] = int(v.cargo[g])
	if want.is_empty():
		return false
	v["loading"] = want
	for g in want:
		var n := int(want[g])
		var keys: Array = T.places.keys().filter(func(k): return StockLive.is_store(str(k)))
		keys.sort_custom(func(a, b): return [-LiveFish.held_food(T, a, g), str(a)] < [-LiveFish.held_food(T, b, g), str(b)])
		for k in keys:
			var got := LiveFish._take(T.places[k], n, g)
			var at = f.live_spot(str(k), T)
			if not got.is_empty():
				n -= LiveFish._sum(got)
				LiveFish._put(T, key_at(at if at != null else T.plan.heap_at, "v%d" % int(v.id)), got)
		if n > 0:                                                # (some of it is on the road between two store houses: settle() takes it from there)
			LiveFish._put(T, key_at(T.plan.heap_at, "v%d" % int(v.id)), [[n, int(T.day), g]])
			T.count.start = int(T.count.start) + n
	return true


## UI6: a founding boat that was still loading is called off (it is out of Voyages.list already): with nobody left to take them its piles become landed goods of the quay (tidy), and are carried back.
static func given_up(f, tid: int, stone: Dictionary) -> void:
	var T: Dictionary = LiveFish.towns[tid]
	Origins.pour(stone, T.get_or_add("quay_stone", {}))
	_plan_anew(f, tid, T)
