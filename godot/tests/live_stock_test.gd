extends SceneTree
## O11 step 4: the stock has places (scripts/stock_live.gd): the number and the crates are always the same, makers' goods are carried in, takers may take at any time, stalls that sell from the stock are filled, a store
## house or a maker's house that goes loses nothing, a town without a store house keeps its small heap.
##   godot --headless --path . -s tests/live_stock_test.gd

var checks := 0
var fails := 0


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("FAIL: ", what)


const AT := {"q1": Vector2(0, 0), "w1": Vector2(30, 0), "c1": Vector2(60, 0), "f1": Vector2(90, 0)}
const STORES := [["store:0", Vector2(10, 40)], ["store:5", Vector2(80, 40)]]


## The town's plan as the field makes it: made = {house: [good, families, made]}.
func plan(T: Dictionary, stock: Dictionary, made: Dictionary, stores: Array, porters := 6) -> Dictionary:
	var P := {"landings": [], "links": [], "shoppers": [], "carriers": {"mule": 1, "cart": 0, "porter": porters}, "places": ["stall:8", "stall:9"], "fallback": {},
		"buys": {"fibre": range(30).map(func(i): return [float(i), "h%d" % i, 1, ["stall:9"]])}}
	var at_key := {"stall:8": Vector2(40, 60), "stall:9": Vector2(50, 60)}
	for s in stores:
		P.places.append(s[0])
		at_key[s[0]] = s[1]
	var w := {"makers": made.keys().filter(func(h): return AT.has(h)).map(func(h): return {"good": made[h][0], "stored": true, "id": h, "n": made[h][1], "made": made[h][2], "could": made[h][2]})}
	StockLive.plan(T, w, P, stock, AT.duplicate(), at_key, stores, [["stall:8", "salted_fish"], ["stall:9", "fibre"]], Vector2(100, 40), Vector2(40, 30), func(a, b): return (a as Vector2).distance_to(b) + 5.0,
		func(_h, _g): return "", func(n): return Carrying.queue_most(n))
	return P


func same(T: Dictionary, book: Dictionary, when: String) -> void:
	var lies := StockLive.in_stores(T)
	var wrong := StockLive.goods().filter(func(g): return int(lies.get(g, 0)) != int(book.stock.get(g, 0)))
	ok(wrong.is_empty() and LiveFish.balance(T).ok, "%s: the number is what lies in the store houses (%s), and every crate is somewhere" % [when, wrong])


func go(T: Dictionary, book: Dictionary, hour: float) -> Dictionary:
	StockLive.settle(T, book)
	LiveFish.advance(T, hour)
	return StockLive.follow(T, book, func(house, n): return {"of " + house: n})


func _init() -> void:
	for C in [Trades, Records, NewTime, RealCarry, LiveFish, Carrying, Origins]:
		C.ready()
	NewTime.on = true
	RealCarry.on = true
	RealCarry.apply()
	ok(StockLive.goods().size() == 11 and StockLive.has("wood") and not StockLive.has("fuel"), "eleven goods of the stock lie somewhere; timber is wood, firewood is not one of them")
	ok(GoodsLive.class_of("stone") == 2 and GoodsLive.class_of("salt") == 3 and GoodsLive.class_of("salted_fish") == 1, "food first, then building materials, then the rest")
	# 1. thirty days: four makers, somebody who takes and brings at odd hours, a store house and a maker's house that go
	LiveFish.reset()
	var T := LiveFish.blank(0)
	LiveFish.towns[0] = T
	var book := {"id": 0, "stock": {"stone": 40, "wood": 12, "fibre": 3, "salted_fish": 20}, "stone_heap": {}}
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var made := {"q1": ["stone", 2, 8], "w1": ["wood", 3, 9], "c1": ["clay", 2, 6], "f1": ["fibre", 2, 4]}
	var sum := {}                                             # good -> everything that came, less everything that went
	for g in book.stock:
		sum[g] = int(book.stock[g])
	var stores: Array = STORES
	var bought := 0
	for d in 30:
		if d == 20:
			made.erase("c1")                                      # the clay digger's house is pulled down with clay at its door
		LiveFish.new_day(T, 1 + d, plan(T, book.stock, made, stores))
		if d == 20:
			T.plan.landings = T.plan.landings.filter(func(L): return not str(L.house).begins_with("c1"))
			T.changed = true
		var h := 6.0
		while h < 30.0:
			h = minf(30.0, h + 0.5)
			var said := go(T, book, h)
			for g in said:
				sum[g] = int(sum.get(g, 0)) + int(said[g].get("made", 0)) - int(said[g].get("bought", 0))
				bought += int(said[g].get("bought", 0)) if g == "fibre" else 0
			same(T, book, "day %d, %.1f h" % [d, h])
			if rng.randf() < 0.1:                                   # a builder, a boat: at once, by the number
				var g: String = ["stone", "wood", "clay", "tiles"][rng.randi() % 4]
				if rng.randf() < 0.5:
					var n := mini(int(book.stock.get(g, 0)), rng.randi_range(1, 12))
					Stock.take(book, g, n, "test")
					sum[g] = int(sum.get(g, 0)) - n
				else:
					Stock.put(book, g, 5, "test")
					sum[g] = int(sum.get(g, 0)) + 5
		if d == 10:                                               # the store house by the harbour is taken away; five days later there is one again
			LiveFish.place_gone(5)
			stores = [STORES[0]]
		if d == 15:
			stores = STORES
		if d == 25:                                               # a save with loads on the road
			T = str_to_var(var_to_str(T))
			LiveFish.towns[0] = T
			LiveDay.forget()
	StockLive.settle(T, book)
	var out := StockLive.outside(T)
	var lies := StockLive.on_stalls(T)
	for g in ["stone", "wood", "clay", "fibre"]:
		ok(int(sum[g]) == int(book.stock.get(g, 0)) , "%s: the reasons for the records add up to the stock: %d = %d" % [g, sum[g], int(book.stock.get(g, 0))])
		if g != "clay":
			ok(int(out.get(g, 0)) <= 24, "%s does not pile up at the makers': %d" % [g, int(out.get(g, 0))])
	ok(bought >= 40 and bought <= 51, "thirty families, a crate of plain cloth serves twenty: %d crates in 30 days" % bought)
	ok(int(lies.get("fibre", 0)) > 0 and LiveFish.held_food(T, "stall:9", "fibre") <= 3, "the cloth stall is filled up to two days' cloth: %d lie there" % LiveFish.held_food(T, "stall:9", "fibre"))
	ok(LiveFish.held_food(T, "stall:8", "salted_fish") == 10 and int(book.stock.salted_fish) == 10, "half of the salted fish is on its stall, half waits in the store house: %d, %d" % [LiveFish.held_food(T, "stall:8", "salted_fish"), int(book.stock.salted_fish)])
	ok(int(Origins.heap(book).get("of q1", 0)) > 0, "the stone that came in is of its own quarry: %s" % str(Origins.heap(book)))
	# 2. no store house: a heap of six; the rest waits at the maker's, who stops when his door is full; then a store house is built and the heap goes there
	LiveFish.reset()
	T = LiveFish.blank(0)
	LiveFish.towns[0] = T
	book = {"id": 0, "stock": {}, "stone_heap": {}}
	for d in 6:
		LiveFish.new_day(T, 1 + d, plan(T, book.stock, {"q1": ["stone", 2, 4]}, []))
		go(T, book, 30.0)
		same(T, book, "no store house, day %d" % d)
	ok(int(book.stock.stone) == 6 and LiveFish.held(T, "heap") == 6, "the loose heap holds six: %s" % str(book.stock))
	ok(LiveFish.held(T, "land:q1#stone") == Carrying.queue_most(4), "and his own door is full: %d" % LiveFish.held(T, "land:q1#stone"))
	ok(StockLive.queue(T) == {"q1/stone": Carrying.queue_most(4)}, "which the day's sum is told: %s" % str(StockLive.queue(T)))
	Stock.take(book, "stone", 4, "test")
	go(T, book, 30.0)
	LiveFish.new_day(T, 7, plan(T, book.stock, {"q1": ["stone", 2, 4]}, []))
	go(T, book, 12.0)
	ok(int(book.stock.stone) == 6, "somebody took four, four more are brought: %s" % str(book.stock))
	for d in 3:
		LiveFish.new_day(T, 8 + d, plan(T, book.stock, {"q1": ["stone", 2, 4]}, [STORES[0]]))
		go(T, book, 30.0)
		same(T, book, "a first store house")
	ok(LiveFish.held(T, "heap") == 0 and int(book.stock.stone) > 14, "with a store house the heap and all that waited is carried there: %s" % str(book.stock))
	# 3. nobody to carry: the makers' own families do it, in the end
	LiveFish.reset()
	T = LiveFish.blank(0)
	LiveFish.towns[0] = T
	book = {"id": 0, "stock": {}, "stone_heap": {}}
	for d in 3:
		var P := plan(T, book.stock, {"q1": ["stone", 1, 3], "w1": ["wood", 1, 3]}, STORES, 0)
		P.carriers.mule = 0
		LiveFish.new_day(T, 1 + d, P)
		go(T, book, 30.0)
	ok(int(book.stock.get("stone", 0)) == 9 and int(book.stock.get("wood", 0)) == 9, "without porter or mule each maker carries his own: %s" % str(book.stock))
	# 4. for steps 5 to 7: a place of its own is supplied from the stock, uses it up, and what is left when it goes comes back
	LiveFish.reset()
	T = LiveFish.blank(0)
	LiveFish.towns[0] = T
	book = {"id": 0, "stock": {"clay": 30, "stone": 9}, "stone_heap": {}}
	var told := {}
	for d in 4:
		var P := plan(T, book.stock, {}, STORES)
		if d < 3:
			StockLive.supply(T, P, STORES, "in:7,7", Vector2(7, 7), "clay", 4, "workshops", func(a, b): return (a as Vector2).distance_to(b) + 5.0)
		LiveFish.new_day(T, 1 + d, P)
		for h in [12.0, 30.0]:
			var said := go(T, book, h)
			for g in said:
				for r in said[g]:
					told[r] = int(told.get(r, 0)) + int(said[g][r])
		same(T, book, "a workshop with a place of its own, day %d" % d)
		if d < 3:
			ok(LiveFish.held(T, "in:7,7") == 4, "four crates of clay lie at its door in the evening: %d" % LiveFish.held(T, "in:7,7"))
		if d < 2:
			T.count.eaten = int(T.count.eaten) + LiveFish._sum(LiveFish._take(T.places["in:7,7"], 3, "clay"))
	StockLive.settle(T, book)
	StockLive.follow(T, book)
	ok(LiveFish.held(T, "in:7,7") == 0 and int(book.stock.clay) == 24, "six used, and when the workshop is gone its last crates are the town's again: %s" % str(book.stock))
	ok(int(told.get("workshops", 0)) == 10, "the records say what they were taken for: %s" % str(told))
	# 5. the nearest store house is the one with the shortest way, not the one that is nearest in a straight line: a cliff lies between q1 and store:0
	var round := func(a: Vector2, b: Vector2) -> float: return a.distance_to(b) + (200.0 if b == STORES[0][1] or a == STORES[0][1] else 0.0)
	var asked := []
	var P5 := {"landings": [], "links": [], "places": ["store:0", "store:5"], "buys": {}}
	StockLive.plan(LiveFish.blank(0), {"makers": [{"good": "stone", "stored": true, "id": "q1", "n": 1, "made": 3, "could": 3}]}, P5, {}, AT.duplicate(), {"store:0": STORES[0][1], "store:5": STORES[1][1]}, STORES, [], Vector2(100, 40), Vector2(40, 30), round,
		func(_h, _g): return "", func(n): return n)
	ok(str(P5.landings[0].to) == "store:5" and is_equal_approx(float(P5.landings[0].eff), AT.q1.distance_to(STORES[1][1])), "the quarryman goes round no cliff: %s" % str(P5.landings[0]))
	var four := [["s1", Vector2(1, 0), {"h": 90.0}], ["s2", Vector2(2, 0), {"h": 80.0}], ["s3", Vector2(3, 0), {"h": 12.0}], ["s4", Vector2(4, 0), {"h": 11.0}]]
	var by := StockLive.by_way(four, Vector2.ZERO, func(_a: Vector2, b: Vector2) -> float:
		asked.append(b.x)
		return 10.0 + absf(b.x - 3.0), "h")
	ok(str(by[0][0]) == "s3" and asked == [4.0, 3.0], "of four only the two that are known to be nearest are looked at, and the shorter way of these is taken: %s, %s" % [str(by[0][0]), str(asked)])
	print("live_stock_test: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)
