extends SceneTree
## O11 step 6: what is built is supplied by the town's own carriers (scripts/build_live.gd): set aside at once, carried, built in, called off, taken down, saved in the middle; nothing lost, doubled or paid
## twice, and no site stands still for ever, not even in a town with no porter and no mule.
##   godot --headless --path . -s tests/build_live_test.gd

var checks := 0
var fails := 0


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("FAIL: ", what)


## What the rules ask of the field.
class Field:
	var services := []
	var plots := {"houses": []}
	var book := {}
	var no_lane := {}                       # the spots no lane leads to
	var called := []
	func rules_due() -> bool: return false
	func stages_on() -> bool: return true
	func heap_spot(_t: int) -> Vector2: return Vector2(40, 30)
	func house_id(h: Dictionary) -> String: return h.id
	func _cart_way(_a, _b) -> bool: return false
	func build_way(a: Vector2, b: Vector2, kind := "") -> float: return INF if kind == "up" and no_lane.has(b) else a.distance_to(b) + 5.0
	func works_call_off(id: String) -> bool:
		called.append(id)
		BuildLive.call_off(self, str(BuildingWorks.list[id].key))
		BuildingWorks.finish(id)
		return true
	func found_got(key: String) -> void: BuildLive.pour(key)


var f: Field
var T: Dictionary
var book: Dictionary
var day := 0
var hands := {"mule": 1, "cart": 0, "porter": 6}


func town(stock: Dictionary, stores := 2) -> void:
	LiveFish.reset()
	LiveDay.forget()
	BuildingWorks.reset()
	Towns.books = {0: {"id": 0, "name": "A", "at": Vector2.ZERO, "stock": stock.duplicate(), "stone_heap": {}, "purse": 100}}
	book = Towns.books[0]
	f = Field.new()
	f.services = [{"kind": "well", "at": Vector2(40, 30), "town": 0}]
	for i in stores:
		f.services.append({"kind": "store_house", "at": Vector2(10 + 70 * i, 40), "town": 0})
	f.plots.houses = range(4).map(func(i): return {"id": "h%d" % i, "m": Vector2(20 * i, 0), "kind": "house", "families": 1 + i % 2, "town": 0})
	T = LiveFish.blank(0)
	LiveFish.towns[0] = T
	day = 0
	hands = {"mule": 1, "cart": 0, "porter": 6}
	new_day()


func a_plan() -> Dictionary:
	var P := {"landings": [], "links": [], "shoppers": [], "carriers": hands.duplicate(), "places": [], "fallback": {}, "buys": {}}
	var stores := []
	for i in f.services.size():
		if f.services[i].kind == "store_house":
			stores.append(["store:%d" % i, f.services[i].at])
	var at_key := {}
	for s in stores:
		P.places.append(s[0])
		at_key[s[0]] = s[1]
	var way := func(a, b): return (a as Vector2).distance_to(b) + 5.0
	StockLive.plan(T, {}, P, book.stock, {}, at_key, stores, [], Vector2(100, 40), Vector2(40, 30), way, func(_h, _g): return "", func(n): return n)
	var twice := P.duplicate(true)
	var was := var_to_str([T.places, T.loads, T.get("sites"), T.count, T.get("plan"), BuildLive.to_save(), book])
	BuildLive.plan(f, 0, {}, twice, stores, way)
	BuildLive.plan(f, 0, {}, P, stores, way)
	if var_to_str(P) != var_to_str(twice) or was != var_to_str([T.places, T.loads, T.get("sites"), T.count, T.get("plan"), BuildLive.to_save(), book]):
		ok(false, "a plan made twice is the same plan, and making it changes nothing in the town")
	return P


func new_day() -> void:
	day += 1
	Records.today = day
	LiveFish.new_day(T, day, a_plan())


var backs := {}
func go(hour: float) -> void:
	BuildLive.before(f, 0, T, book)
	StockLive.settle(T, book)
	LiveFish.advance(T, hour)
	var said := StockLive.follow(T, book, func(h: String, n: int) -> Dictionary: return BuildLive.parts_of(T, h, n, book) if h.begins_with("site:") else {})
	for g in said:
		backs[g] = int(backs.get(g, 0)) + int(said[g].get("back", 0))
		ok(int(said[g].get("made", 0)) == 0, "nothing is called made that is only carried (%s)" % str(said))
	BuildLive.after(f, 0, T, book)


func through(days: float, step := 0.25) -> void:
	var h := float(T.hour)
	for i in int(days * 24.0 / step):
		h += step
		if h > 30.0:
			go(30.0)
			new_day()
			h -= 24.0
		go(h)
		_same()


var _was := ""
func _same() -> void:
	var lies := StockLive.in_stores(T)
	var wrong := StockLive.goods().filter(func(g): return int(lies.get(g, 0)) != int(book.stock.get(g, 0)))
	if not (wrong.is_empty() and LiveFish.balance(T).ok):
		ok(false, "the number is what lies in the store houses (%s: %s against %s), and every crate is somewhere: %s" % [wrong, lies, book.stock, LiveFish.balance(T)])


## Every piece of a good, wherever it is: in the stock, set aside, on the road, at a site.
func all_of(g: String) -> int:
	var n := int(book.stock.get(g, 0))
	for k in T.places:
		if str(k).begins_with("aside:") or str(k).begins_with("site:"):
			n += LiveFish.held_food(T, k, g)
	for ld in T.loads:
		n += LiveFish._sum(ld.items.filter(func(b): return LiveFish.food_of(b) == g)) if not StockLive.is_store(str(ld.from)) else 0
	for k in BuildLive.orders:
		n += int(BuildLive.orders[k].fresh.get(g, 0))
	return n


func up(i: int, need: Dictionary) -> void:
	for g in need:
		Stock.take(book, g, int(need[g]), "upgrade")
	BuildingWorks.start("h%d" % i, 2, 0, need, 30, f.plots.houses[i].m)


func _init() -> void:
	RealCarry.ready()
	NewTime.on = true
	RealCarry.on = true
	RealCarry.apply()
	Carrying.ready()
	Records.ready()
	Origins.ready()
	LiveFish.ready()
	BuildingWorks.ready()
	Trades.ready()
	Coin.ready()
	ok(BuildLive.on(), "switched on")
	# 1. a house made bigger: paid at once, set aside, carried, built
	town({"stone": 20, "wood": 20})
	go(8.0)
	up(1, {"stone": 6, "wood": 4})
	ok(int(book.stock.stone) == 14 and all_of("stone") == 20, "the town has paid: %s" % str(book.stock))
	ok(BuildingWorks.words("h1").contains("0 of 6 stone"), "its card says what is missing: %s" % BuildingWorks.words("h1"))
	go(8.05)
	ok(T.loads.size() >= 3 and T.loads.all(func(l): return str(l.from).begins_with("aside:") and str(l.to) == "site:20,0"), "carriers set out at once: %s" % str(T.loads.map(func(l): return [l.carrier, l.n])))
	ok(all_of("stone") == 20 and all_of("wood") == 20, "every piece is somewhere")
	through(0.4)
	ok(BuildingWorks.supplied("h1") and all_of("stone") == 20, "all of it has come: %s" % str(BuildingWorks.came("h1")))
	ok(BuildingWorks.tick(0.5).is_empty() and BuildingWorks.tick(0.6) == ["h1"], "then the builders work for a day")
	BuildingWorks.finish("h1")
	ok(all_of("stone") == 14 and all_of("wood") == 16 and BuildLive.orders.is_empty(), "built in: %d stone, %d wood left" % [all_of("stone"), all_of("wood")])
	through(1.0)
	ok(all_of("stone") == 14 and (T.sites as Dictionary).is_empty(), "nothing is left of the site")
	# 2. nobody free: no porter, no mule, no cart: the families fetch it themselves, and a new home rises too
	town({"stone": 20, "wood": 20})
	hands = {"mule": 0, "cart": 0, "porter": 0}
	new_day()
	go(8.0)
	up(1, {"stone": 6, "wood": 4})
	Stock.take(book, "stone", 1, "new_home")
	Stock.take(book, "wood", 2, "new_home")
	BuildLive.paid[0] = [{"stone": 1, "wood": 2}]
	BuildLive.housed(0, "h2", f.plots.houses[2].m, false)
	go(10.9)
	ok(T.loads.is_empty(), "for three hours they wait for somebody")
	go(11.1)
	ok(not T.loads.is_empty() and T.loads.all(func(l): return str(l.carrier).contains(":h")), "then the families go: %s" % str(T.loads.map(func(l): return [l.carrier, l.n, l.items])))
	ok(T.loads.any(func(l): return str(l.carrier) == "p1:h2") and T.loads.any(func(l): return str(l.carrier) == "p1:h1:1"), "the new family too, and both families of the house made bigger")
	var days_took := 0.0
	var home := BuildLive.home("h2")
	var home_took := 0.0
	while days_took < 5.0 and not BuildingWorks.supplied("h1"):
		through(0.125)
		days_took += 0.125
		home = BuildLive.home("h2") if not BuildLive.home("h2").is_empty() else home
		home_took += 0.125 if BuildLive.orders.has(home.key) and BuildLive.share(home.key) < 1.0 else 0.0
	print("by hand alone: the bigger house has its goods after %.2f days, the new home after %.2f" % [days_took, home_took])
	ok(BuildingWorks.supplied("h1"), "the house made bigger has all it needs: %s" % str(BuildingWorks.came("h1")))
	ok(BuildLive.supplied(home.key), "and so has the new home: %s" % str(home))
	BuildLive.used(home.key)
	ok(all_of("stone") == 19 and all_of("wood") == 18, "nothing lost: %d, %d" % [all_of("stone"), all_of("wood")])
	# 3. two at once with too little for both: the second is never begun with half of it (it cannot pay), and neither holds what the other needs
	town({"stone": 9, "wood": 9})
	go(8.0)
	up(0, {"stone": 6, "wood": 4})
	ok(not Play.can_pay_goods({"stone": 6, "wood": 4}, book.stock), "the second cannot pay: only what is free counts")
	up(2, {"stone": 3, "wood": 5})
	through(1.0)
	ok(BuildingWorks.supplied("h0") and BuildingWorks.supplied("h2"), "both have all of theirs")
	# 4. the one begun first is served first
	town({"stone": 40})
	hands = {"mule": 0, "cart": 0, "porter": 2}
	new_day()
	go(8.0)
	up(2, {"stone": 5})
	up(0, {"stone": 5})
	var first := true
	for i in 60:
		go(8.0 + i * 0.1)
		first = first and (BuildLive.waits(BuildingWorks.list.h2.key) == 0 or not T.loads.any(func(l): return str(l.to) == BuildingWorks.list.h0.key and str(l.carrier).begins_with("porter")))
	ok(first and BuildLive.share(BuildingWorks.list.h2.key) == 1.0, "no porter carries to the second while the first still waits")
	# 5. called off half way: what is in the store at once, who is on the road turns round, what lies there is carried back
	for when in [8.02, 8.2, 8.6, 9.5, 14.0]:
		town({"stone": 20, "wood": 20})
		go(8.0)
		up(3, {"stone": 9, "wood": 5})
		go(when)
		var key: String = BuildingWorks.list.h3.key
		var on_road: int = T.loads.size()
		f.works_call_off("h3")
		ok(all_of("stone") == 20 and all_of("wood") == 20, "called off at %.2f with %d on the road: every piece is somewhere (%d, %d)" % [when, on_road, all_of("stone"), all_of("wood")])
		ok(T.loads.all(func(l): return str(l.to) != key), "nobody goes on to it")
		through(1.5)
		ok(int(book.stock.stone) == 20 and int(book.stock.wood) == 20 and (T.sites as Dictionary).is_empty(), "called off at %.2f: all is back in the stock: %s" % [when, str(book.stock)])
		# and the same house may be approved again at once
		up(3, {"stone": 2})
		through(1.0)
		ok(BuildingWorks.supplied("h3"), "and again: it comes")
	ok(int(backs.get("stone", 0)) > 0, "the records call it back: %s" % str(backs))
	# 6. the house is taken down while its goods are on the road, a carrier's house too
	town({"stone": 20, "wood": 20})
	hands = {"mule": 0, "cart": 0, "porter": 0}
	new_day()
	go(8.0)
	up(1, {"stone": 6, "wood": 4})
	go(11.05)
	ok(T.loads.size() > 0, "the family is on its way")
	f.plots.houses.remove_at(1)
	LiveFish.set_plan(T, a_plan())
	go(11.06)                                                  # (at the next live moment; a plan only looks)
	ok(f.called == ["h1"] and BuildLive.orders.is_empty(), "the house is gone: its work is called off")
	through(2.0)
	ok(int(book.stock.stone) == 20 and int(book.stock.wood) == 20, "all of it is back (the masons bring it when nobody else does): %s" % str(book.stock))
	# 7. the store house in which it is set aside is taken down
	town({"stone": 30, "wood": 30})
	hands = {"mule": 0, "cart": 0, "porter": 1}
	new_day()
	go(8.0)
	up(3, {"stone": 6, "wood": 4})
	go(8.3)
	for i in [2, 1]:
		f.services.remove_at(i)
		LiveFish.place_gone(i, 1 if i == 2 else -1)
		go(8.4 + 0.1 * i)
		LiveFish.set_plan(T, a_plan())
		go(8.45 + 0.1 * i)
		ok(all_of("stone") == 30 and all_of("wood") == 30, "store house %d taken down: %d stone, %d wood" % [i, all_of("stone"), all_of("wood")])
	through(2.0)
	ok(BuildingWorks.supplied("h3") and all_of("stone") == 30 and int(book.stock.stone) == 24, "it came from the heap then")
	# 8. no lane: nothing moves until there is one
	town({"stone": 20})
	f.no_lane[f.plots.houses[2].m] = true
	go(8.0)
	up(2, {"stone": 4})
	through(1.0)
	ok(T.loads.is_empty() and BuildLive.waits(BuildingWorks.list.h2.key) == 4, "no lane leads there: it waits")
	f.no_lane.clear()
	LiveFish.set_plan(T, a_plan())
	through(1.0)
	ok(BuildingWorks.supplied("h2"), "a lane is drawn: it comes")
	# 9. a site that orders day by day, and stone keeps its quarry
	town({"stone": 30})
	book["stone_from"] = {"plain": 20, "slate": 10}
	go(8.0)
	var q := BuildLive.order(0, "site", "", Vector2(50, 80), {})
	BuildLive.ask(q, {"stone": 6}, Stock.take(book, "stone", 6, "site", true))
	f.services.append({"kind": "quay", "at": Vector2(50, 80), "town": 1, "site": {"key": q}})
	through(0.4)
	ok(LiveFish.held(T, q) == 6 and all_of("stone") == 30, "six lie at the quay")
	ok(int(BuildLive.pour(q).stone) == 6 and Origins.total(BuildLive.orders[q].poured) == 6 and all_of("stone") == 24, "built in at dawn, of the quarries they came from: %s" % str(BuildLive.orders[q].poured))
	BuildLive.ask(q, {"stone": 5}, Stock.take(book, "stone", 5, "site", true))
	go(float(T.hour) + 0.4)
	f.services.pop_back()
	BuildLive.call_off(f, q)
	through(1.0)
	ok(int(book.stock.stone) == 24 and Origins.total(Origins.heap(book)) == 24, "given up: five come back: %s, %s" % [str(book.stock), str(book.stone_from)])
	# 10. saved and loaded with loads on the road; and the same day in one go and in pieces
	var ends := []
	for way in ["one", "pieces", "saved"]:
		town({"stone": 20, "wood": 20})
		go(8.0)
		up(3, {"stone": 9, "wood": 5})
		up(1, {"stone": 3, "wood": 3})
		go(8.3)
		if way == "saved":
			var kept := var_to_str({"f": LiveFish.to_save(), "w": BuildingWorks.to_save(), "b": Towns.books})
			LiveFish.reset()
			BuildingWorks.reset()
			var d: Dictionary = str_to_var(kept)
			Towns.books = d.b
			book = Towns.books[0]
			LiveFish.from_save(d.f)
			BuildingWorks.from_save(d.w)
			T = LiveFish.towns[0]
			LiveFish.set_plan(T, a_plan())
		if way == "pieces":
			for i in 80:
				go(8.3 + 0.05 * i)
		go(13.0)
		for k in T.places.keys():
			if (T.places[k] as Array).is_empty():
				T.places.erase(k)
		ends.append(JSON.stringify([T.places, T.loads.map(func(l): return [l.from, l.to, l.carrier, l.items, snappedf(l.arrive, 0.001)]), book.stock, BuildingWorks.came("h3"), BuildingWorks.came("h1")], "", true))
	ok(ends[0] == ends[1], "in pieces it is the same day:\n%s\n%s" % [ends[0], ends[1]])
	ok(ends[0] == ends[2], "saved and loaded with loads on the road it is the same day:\n%s\n%s" % [ends[0], ends[2]])
	# 11. nobody is in two places: over a month of building, by carrier
	town({"stone": 90, "wood": 90})
	hands = {"mule": 1, "cart": 0, "porter": 2}
	new_day()
	var out := {}
	var twice := 0
	var built := 0
	for d in 30:
		for i in 4:
			if not BuildingWorks.has("h%d" % i) and int(book.stock.stone) >= 3 and int(book.stock.wood) >= 2 and (d + i) % 3 == 0:
				up(i, {"stone": 3, "wood": 2})
		for i in 96:
			var h := float(T.hour) + 0.25
			if h > 30.0:
				go(30.0)
				new_day()
				h = 6.05
			go(h)
			for ld in T.loads:
				if out.has(ld.carrier) and int(out[ld.carrier][0]) != int(ld.get("round", ld.id)) and float(out[ld.carrier][1]) > T.day * 24.0 + float(ld.left) + 0.0001:
					twice += 1
				out[ld.carrier] = [ld.get("round", ld.id), T.day * 24.0 + float(ld.arrive)]
			for id in BuildingWorks.tick(0.25 / 24.0):
				BuildingWorks.finish(id)
				built += 1
		_same()
	ok(twice == 0 and built >= 20, "%d houses built in a month, nobody in two places at once (%d)" % [built, twice])
	var under := BuildingWorks.list.size()
	ok(all_of("stone") == 90 - 3 * built, "every stone counted: %d left, %d built, %d under way" % [all_of("stone"), built, under])
	print("build_live_test: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)
