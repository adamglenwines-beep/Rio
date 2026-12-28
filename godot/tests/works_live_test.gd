extends SceneTree
## O11 step 5: makers and works are supplied by carriers (scripts/works_live.gd): potters, clothing workshops, bakers, kilns, mills, salting houses, boatyards work from what lies at their own door and from nothing
## else; no crate is lost, doubled or paid for twice; nothing stops for ever, not even in a town with no porter and no mule.
##   godot --headless --path . -s tests/works_live_test.gd

var checks := 0
var fails := 0


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("FAIL: ", what)


const AT := {"pot": Vector2(0, 0), "cloth": Vector2(30, 0), "bake": Vector2(60, 0), "home": Vector2(90, 0)}
const SHOPS := {"pot": ["potter", 2], "cloth": ["clothing_workshop", 1], "bake": ["baker", 1]}
const PLACES := [{"kind": "lime_kiln", "at": Vector2(100, 20)}, {"kind": "mill", "at": Vector2(110, 40)}, {"kind": "salting_house", "at": Vector2(20, 50)}, {"kind": "boatyard", "at": Vector2(120, 60)}]
const STORES := [["store:0", Vector2(10, 40)], ["store:5", Vector2(80, 40)]]
var T := {}
var book := {}
var told := {}                                             # good -> {reason: n}
var used := {}                                             # good -> n used up at a door
var twice := []                                            # somebody who set out while he was still out
var until := {}
var seen := {}


func eff(a: Vector2, b: Vector2) -> float:
	return a.distance_to(b) + 5.0


## The town's plan as the field makes it, with the day's sum as Trades counts it: each workshop works with what it has at its door and what there is in the stock.
func plan(o := {}) -> Dictionary:
	var porters: int = o.get("porters", 6)
	var stores: Array = o.get("stores", STORES)
	var shops: Dictionary = o.get("shops", SHOPS)
	var places: Array = o.get("places", PLACES)
	var P := {"landings": [], "links": [], "shoppers": [], "carriers": {"mule": o.get("mules", 1), "cart": 0, "porter": porters}, "places": ["stall:8"], "fallback": {}, "buys": {}}
	var at_key := {"stall:8": Vector2(40, 60)}
	for s in stores:
		P.places.append(s[0])
		at_key[s[0]] = s[1]
	var w := {"makers": [], "wants": [], "users": []}
	var doors := WorksLive.doors(T, true)
	var left: Dictionary = book.stock.duplicate()
	for id in shops:
		var R: Dictionary = Trades.cfg.trades[shops[id][0]]
		var n: int = shops[id][1]
		var g := str(R.uses.good)
		var each := int(R.uses.each)
		var there := int(doors.get(id, {}).get(g, 0))
		var can := mini(n, (there + int(left.get(g, 0))) / each)
		left[g] = int(left.get(g, 0)) - maxi(0, can * each - there)
		var makes := [str(R.good)] + ([str(R.also.good)] if R.has("also") else [])
		w.wants.append({"id": id, "at": AT[id], "good": g, "each": each, "n": n, "makes": makes})
		if can > 0:
			w.users.append({"id": id, "good": g, "used": can * each})
			P.landings.append({"house": id + "#" + str(R.good), "at": AT[id], "n": can * (int(R.feeds) - 1), "own": range(can).map(func(f): return "%s/%d" % [id, f]), "fams": n, "to": "stall:8", "good": str(R.good), "park": "house", "row": 0.0,
				"eff": 60.0, "hour": LiveFish.ready_hour(id, str(R.good)), "ashore": LiveFish.ready_hour(id, str(R.good)), "keep": 0})
			if R.has("also"):
				w.makers.append({"good": str(R.also.good), "stored": true, "id": id, "n": can, "made": can * int(R.also.each), "could": can * int(R.also.each)})
	StockLive.plan(T, w, P, book.stock, AT.duplicate(), at_key, stores, [], Vector2(100, 40), Vector2(40, 30), eff, func(_h, _g): return "", func(n): return Carrying.queue_most(n))
	var homes := AT.keys().map(func(k): return [k, AT[k], "plot " + k])
	WorksLive.lay(T, w, P, stores, eff, places, homes, {"plot home": true}, book, o.get("keep", {}))
	if places.any(func(p): return p.kind == "salting_house"):
		P["salting"] = {"houses": [{"key": "salt:3", "at": "a", "ways": {"stall:8": 40.0}, "store": str(stores[0][0]) if not stores.is_empty() else "", "eff": 30.0, "salt": WorksLive.key_of(Vector2(20, 50))}], "sellers": {}}
		P.places.append("salt:3")
	return P


func fresh(stock: Dictionary) -> void:
	LiveFish.reset()
	T = LiveFish.blank(0)
	LiveFish.towns[0] = T
	book = {"id": 0, "stock": stock, "stone_heap": {}, "limits": {}, "reserves": {}, "purse": 500}
	told = {}
	used = {}
	twice = []
	until = {}
	seen = {}


func go(hour: float) -> void:
	WorksLive.before(null, 0, T, book)
	StockLive.settle(T, book)
	Salting.tell(T, book)
	LiveFish.advance(T, hour)
	var said := StockLive.follow(T, book, func(house, n): return {"of " + house: n})
	for g in said:
		for r in said[g]:
			(told.get_or_add(g, {}) as Dictionary)[r] = int(told[g].get(r, 0)) + int(said[g][r])
	Salting.take(T, 0, book)
	for ld in T.loads:                                        # nobody carries two loads at once
		if str(ld.who) != "shopper" and not seen.has(ld.get("round", ld.id)):   # (O6: the stops of one round are one job)
			seen[ld.get("round", ld.id)] = true
			var out := float(T.day) * 24.0 + float(ld.left)
			if out < float(until.get(str(ld.carrier), -INF)) - 0.001:
				twice.append([ld.carrier, ld.from, ld.to])
			until[str(ld.carrier)] = maxf(float(until.get(str(ld.carrier), -INF)), float(T.day) * 24.0 + float(T.busy.get(str(ld.carrier), 0.0)))


func day(o := {}, step := 0.5) -> void:
	LiveFish.new_day(T, int(T.day) + 1, plan(o))
	var h := 6.0
	while h < 30.0:
		h = minf(30.0, h + step)
		go(h)
	for k in T.get("works", {}).get("used", {}):
		for g in T.works.used[k]:
			used[g] = int(used.get(g, 0)) + int(T.works.used[k][g])


## Crates of a good outside the stock that steps 4 and 5 have put somewhere: at doors, on the road.
func somewhere(good: String) -> int:
	var n := 0
	for k in T.places:
		if not StockLive.is_store(str(k)):
			n += LiveFish.held_food(T, str(k), good)
	for ld in T.loads:
		for b in ld.items:
			n += int(b[0]) if LiveFish.food_of(b) == good else 0
	return n


func same(when: String) -> void:
	StockLive.settle(T, book)
	var lies := StockLive.in_stores(T)
	var wrong := StockLive.goods().filter(func(g): return int(lies.get(g, 0)) != int(book.stock.get(g, 0)))
	ok(wrong.is_empty() and LiveFish.balance(T).ok, "%s: the number is what lies in the store houses (%s), and every crate is somewhere: %s" % [when, wrong, str(LiveFish.balance(T))])


func key(kind: String) -> String:
	for p in PLACES:
		if p.kind == kind:
			return WorksLive.key_of(p.at)
	return ""


func _init() -> void:
	for C in [Trades, Records, NewTime, RealCarry, LiveFish, Carrying, Origins, Lime, Works, Limits, Boatyard]:
		C.ready()
	NewTime.on = true
	RealCarry.on = true
	RealCarry.apply()
	Limits.on = true
	ok(WorksLive.on(), "makers and works are supplied by carriers")
	var clay := int(Trades.cfg.trades.potter.uses.each)

	# 1. thirty days with everything: each good adds up, to the last crate
	var start := {"stone": 40, "wood": 60, "clay": 60, "fibre": 30, "flour": 6, "grain": 70, "salt": 60}
	fresh(start.duplicate())
	var came := start.duplicate()
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var launched := 0
	for d in 30:
		if d in [2, 3, 9]:
			ok(Boatyard.order(book, "gozzo", 1) == "", "a boat is ordered on day %d" % d)
		var o := {}
		if d >= 12 and d < 16:                                   # one store house is taken away for four days, with goods on the road to and from it
			o["stores"] = [STORES[0]]
		if d >= 20:                                              # the clothing workshop is pulled down with fibre at its door
			o["shops"] = {"pot": SHOPS.pot, "bake": SHOPS.bake}
		if d == 12:
			LiveFish.place_gone(5)
		day(o)
		launched += Boatyard.day(book, 1, func(x): return WorksLive.yard_has(T, x)).size()
		same("day %d" % d)
		if d == 25:                                               # a save in the middle
			T = str_to_var(var_to_str(T))
			LiveFish.towns[0] = T
			LiveDay.forget()
		if d % 5 == 4:                                          # a ship brings some, a builder takes some, at once
			for g in ["clay", "stone"]:
				var n := rng.randi_range(1, 6)
				if rng.randf() < 0.5:
					Stock.put(book, g, n, "test")
					came[g] += n
				else:
					n = mini(n, int(book.stock[g]))
					Stock.take(book, g, n, "test")
					came[g] -= n
	for g in ["stone", "clay", "fibre", "grain"]:
		ok(int(came[g]) == int(book.stock.get(g, 0)) + somewhere(g) + int(used.get(g, 0)), "%s: %d came = %d in stock + %d at doors and on the road + %d used" % [g, came[g], int(book.stock.get(g, 0)), somewhere(g), int(used.get(g, 0))])
	ok(int(used.clay) >= 29 * 2 * clay, "two potters worked every day of the thirty (but for the first morning, when the first clay is on its way): %d clay" % int(used.clay))
	ok(int(used.fibre) >= 19 * int(Trades.cfg.trades.clothing_workshop.uses.each), "the clothing workshop on each of its twenty: %d fibre" % int(used.fibre))
	ok(int(used.flour) >= 29 * int(Trades.cfg.trades.baker.uses.each), "the baker too (flour from the mill): %d" % int(used.flour))
	var burnt := int(used.stone) / int(Lime.cfg.kiln.stone)
	ok(burnt * int(Lime.cfg.kiln.lime) == int(book.stock.get("lime", 0)) + somewhere("lime"), "every burnt stone is lime somewhere: %d burnt, %d + %d lime" % [burnt, int(book.stock.get("lime", 0)), somewhere("lime")])
	ok(int(book.stock.lime) + somewhere("lime") <= int(Lime.cfg.keep_most) and int(book.stock.lime) + somewhere("lime") > int(Lime.cfg.keep_most) - 3, "the kiln stops at the most the town keeps: %d lime" % (int(book.stock.lime) + somewhere("lime")))
	ok(int(told.lime.get("kiln_made", 0)) == int(book.stock.lime) and int(told.lime.get("made", 0)) == 0, "the records have it as burnt in the kilns: %s" % str(told.lime))
	ok(int(told.flour.get("mill_made", 0)) > 20 and int(told.clay.get("workshops", 0)) >= int(used.clay) and int(told.grain.get("mill", 0)) >= int(used.grain), "and what each took from the stock by its own name: %s" % str(told))
	ok(launched == 3 and int(told.wood.get("boat_built", 0)) == 3 * int(Boatyard.cfg.build.gozzo.wood), "three boats were built, with their timber and no more: %d, %s" % [launched, str(told.wood)])
	ok(60 == int(book.stock.wood) + somewhere("wood") + int(used.wood) + 3 * int(Boatyard.cfg.build.gozzo.wood), "timber adds up: %d left" % int(book.stock.wood))
	ok(twice.is_empty(), "nobody carried two things at once: %s" % str(twice.slice(0, 3)))

	# 2. the door: two days' needs, the first load one day's; what is made hangs on what lies there
	fresh({"clay": 50})
	day({"places": [], "shops": {"pot": SHOPS.pot}})
	ok(int(T.works.done[WorksLive.key_of(AT.pot)]) in [0, 1, 2] and LiveFish.held(T, WorksLive.key_of(AT.pot)) <= 2 * clay, "the first load is one day's: %d" % LiveFish.held(T, WorksLive.key_of(AT.pot)))
	day({"places": [], "shops": {"pot": SHOPS.pot}})
	day({"places": [], "shops": {"pot": SHOPS.pot}})
	ok(LiveFish.held(T, WorksLive.key_of(AT.pot)) == 2 * 2 * clay, "then two days' needs lie there every evening: %d" % LiveFish.held(T, WorksLive.key_of(AT.pot)))
	fresh({"clay": clay})
	LiveFish.new_day(T, 1, plan({"places": [], "shops": {"pot": SHOPS.pot}}))
	T.places[WorksLive.key_of(AT.pot)] = []
	T.plan.works[0].n = 2                                     # the sum hoped for two families; only one finds clay at the door
	for L in T.plan.landings:
		if L.good == "pottery":
			L.n = 2 * (int(Trades.cfg.trades.potter.feeds) - 1)
			L.own = ["pot/0", "pot/1"]
	T.changed = true
	go(30.0)
	var pots := LiveFish.held_food(T, "stall:8", "pottery") + LiveFish.held(T, "land:pot#pottery")
	var worked := int(T.works.done[WorksLive.key_of(AT.pot)])
	ok(worked <= 1 and pots == worked * (int(Trades.cfg.trades.potter.feeds) - 1), "only so much is made as there was clay for: %d worked, %d pots" % [worked, pots])
	# nothing in the store house in the morning; it comes at noon: it is brought all the same
	fresh({})
	LiveFish.new_day(T, 1, plan({"places": [], "shops": {"pot": SHOPS.pot}}))
	go(12.0)
	Stock.put(book, "clay", 9, "test")
	go(30.0)
	ok(LiveFish.held(T, WorksLive.key_of(AT.pot)) == 2 * clay, "clay that comes at noon is brought to the potter the same day: %d" % LiveFish.held(T, WorksLive.key_of(AT.pot)))
	# what the player keeps back stays
	fresh({"clay": 10})
	for d in 3:
		day({"places": [], "shops": {"pot": SHOPS.pot}, "keep": {"clay": 9}})
	ok(int(book.stock.clay) == 9, "what the town keeps back stays in the store house: %d" % int(book.stock.clay))
	# the sum (Trades) counts what is at the door, and once he has worked, what he used
	ok(WorksLive.doors(T, false).pot.has("done") and not WorksLive.doors(T, true).pot.has("done"), "by day the sum is told that he has worked, by night it reckons with tomorrow")

	# 3. a town with no porter, no mule, no store house: nothing stops for ever (rule 5)
	for stores in [STORES, []]:
		fresh({"stone": 6, "wood": 6, "clay": 6, "fibre": 6, "flour": 6, "grain": 6, "salt": 6})
		Boatyard.order(book, "gozzo", 1)
		var boats := 0
		for d in 6:
			day({"porters": 0, "mules": 0, "stores": stores})
			boats += Boatyard.day(book, 1, func(x): return WorksLive.yard_has(T, x)).size()
			same("nobody to carry, day %d" % d)
		var say := "nobody to carry, %s: " % ("two store houses" if not stores.is_empty() else "only the heap")
		ok(int(used.get("clay", 0)) == 6 and int(used.get("fibre", 0)) >= 4 and int(used.get("flour", 0)) >= 4, say + "potters, tailor and baker fetch their own: %s" % str(used))
		ok(int(used.get("stone", 0)) >= 3 and int(used.get("grain", 0)) >= 4 and int(book.stock.get("lime", 0)) > 0, say + "the neighbours keep the kiln and the mill going, and bring in the lime: %s, %s" % [str(used), str(book.stock)])
		ok(LiveFish.held(T, key("salting_house")) >= 5, say + "the salting house has its salt: %d" % LiveFish.held(T, key("salting_house")))
		ok(boats == 1, say + "the boatwright fetches his timber and builds the boat")
		ok(twice.is_empty(), say + "nobody is in two places: %s" % str(twice.slice(0, 3)))
	fresh({"clay": 20})
	LiveFish.new_day(T, 1, plan({"porters": 0, "mules": 0, "places": [], "shops": {"pot": SHOPS.pot}}))
	go(8.9)
	ok(T.loads.is_empty() and int(book.stock.clay) == 20, "before three hours have gone by the potter does not leave his wheel")
	go(9.1)
	ok(T.loads.size() == 1 and str(T.loads[0].carrier).begins_with("p1:pot#pottery"), "then he goes himself: %s" % str(T.loads))
	fresh({"clay": 20})
	LiveFish.new_day(T, 1, plan({"places": [], "shops": {"pot": SHOPS.pot}}))
	go(6.2)
	ok(T.loads.size() == 1 and (str(T.loads[0].carrier).begins_with("porter") or str(T.loads[0].who) == "mule"), "with porters in town one of them is on his way at dawn: %s" % str(T.loads))

	# 4. boats: an order is taken only for timber that no other order waits for; a boat whose timber has not come lets the next go first
	fresh({"wood": 5})
	LiveFish.new_day(T, 1, plan({"places": PLACES}))
	ok(Boatyard.order(book, "gozzo", 1) == "" and Boatyard.order(book, "gozzo", 1) == "" and Boatyard.order(book, "gozzo", 1) != "", "five timber: two boats of two, not three")
	ok(int(book.stock.wood) == 5, "the timber lies in the store house until somebody comes for it")
	book.boat_orders[0].wood = 50
	LiveFish.set_plan(T, plan({"places": PLACES}))
	go(30.0)
	Boatyard.day(book, 1, func(x): return WorksLive.yard_has(T, x))
	ok(int(book.boat_orders[0].left) == 2 and int(book.boat_orders[1].left) == 1, "the second is begun while the first waits: %s" % str(book.boat_orders))

	# a plan may be made several times before one is kept (v1.487): it leaves the town as it was, and comes out the same
	fresh({"wood": 9, "clay": 9, "stone": 5})
	Boatyard.order(book, "gozzo", 1)
	var was := var_to_str(T)
	var p1 := var_to_str(plan())
	var b1 := var_to_str(book)
	ok(var_to_str(plan()) == p1 and var_to_str(T) == was and var_to_str(book) == b1, "planning twice does no harm")

	# 5. salt: a salting house without salt of its own takes no fish
	fresh({"salt": 3})
	for d in 3:
		var P := plan({"shops": {}, "places": [PLACES[2]]})
		LiveFish.new_day(T, d + 1, P)
		if d == 1:
			LiveFish._put(T, "stall:8", [[9, 1, "fish"]])
			T.count.start = int(T.count.start) + 9
			T.changed = true
		go(30.0)
		same("salt, day %d" % d)
	ok(int(told.salted_fish.get("made", 0)) + int(book.stock.get("salted_fish", 0)) >= 6 and int(told.salt.get("salting", 0)) == 3, "three salt, six fish: %s %s" % [str(told), str(book.stock)])

	# 6. the same day in one go, in pieces, and played ahead on a copy
	var ends := []
	for step in [24.0, 0.25, 3.1]:
		fresh({"stone": 9, "wood": 9, "clay": 9, "fibre": 9, "flour": 9, "grain": 9, "salt": 9})
		for d in 3:
			day({"porters": 2}, step)
		ends.append(var_to_str([book.stock, T.places, used, T.count]))
	ok(ends[0] == ends[1] and ends[1] == ends[2], "three days in one go and in pieces end the same")
	print("works_live_test: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)
