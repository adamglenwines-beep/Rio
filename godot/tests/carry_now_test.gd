extends SceneTree
## O11 step 8: what the screens say about carrying (scripts/carry_now.gd): it is what lies there and who is on the road, it says why something waits, and asking changes nothing.
##   godot --headless --path . -s tests/carry_now_test.gd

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


func up(i: int, need: Dictionary) -> void:
	for g in need:
		Stock.take(book, g, int(need[g]), "upgrade")
	BuildingWorks.start("h%d" % i, 2, 0, need, 30, f.plots.houses[i].m)


## Every crate of a card's four numbers against the town's own count.
func on_card(at: Vector2, i := -1, hid := "") -> Dictionary:
	CarryNow.forget()
	var was := var_to_str([T, book, BuildLive.to_save()])
	var c := CarryNow.card(0, at, i, hid)
	ok(was == var_to_str([T, book, BuildLive.to_save()]), "asking for a card changes nothing")
	return c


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
	# 1. names
	ok(CarryNow.kind_of("porter:3") == "porter" and CarryNow.kind_of("mule:0") == "mule" and CarryNow.kind_of("m1:h4") == "mule" and CarryNow.kind_of("cart:0") == "cart" and CarryNow.kind_of("p1:h4") == "own" and CarryNow.kind_of("mason:20,0:1") == "own", "who a carrier is, by his name")
	ok(CarryNow.by_spot("store:12", Vector2(120.52, 33)) == "store:120.5,33.0" and CarryNow.by_spot("land:h1#clay", Vector2(1, 1)) == "land:h1#clay", "a store house goes by where it stands")
	# 2. a house made bigger: what is on its way to it, who is out
	town({"stone": 20, "wood": 20})
	go(8.0)
	ok(CarryNow.carriers(T).porter == [0, 6] and CarryNow.carriers(T).mule == [0, 1], "all are free: %s" % str(CarryNow.carriers(T)))
	ok(int(on_card(Vector2(10, 40), 1).here.get("stone", 0)) == LiveFish.held_food(T, "store:1", "stone") and int(on_card(Vector2(10, 40), 1).here.get("stone", 0)) + int(on_card(Vector2(80, 40), 2).here.get("stone", 0)) == 20, "the store houses' cards hold the town's stone")
	up(1, {"stone": 6, "wood": 4})
	ok(CarryNow.given_up("site:20,0") == {"stone": 6, "wood": 4}, "given up at once, all of it would come back: %s" % str(CarryNow.given_up("site:20,0")))
	go(8.05)
	var c := on_card(f.plots.houses[1].m, -1, "h1")
	var out: int = T.loads.filter(func(l): return CarryNow.kind_of(str(l.carrier)) == "porter").size()
	ok(int(c.coming.get("stone", 0)) + int(c.aside.get("stone", 0)) == 6 and int(c.coming.get("stone", 0)) > 0, "the site's card: what is coming and what is put by is all of it: %s %s" % [c.coming, c.aside])
	ok(CarryNow.carriers(T).porter == [out, 6] and out > 0, "who is out is no longer free: %s" % str(CarryNow.carriers(T)))
	ok(CarryNow.given_up("site:20,0") == {"stone": 6, "wood": 4}, "on the road it is still all of it: %s" % str(CarryNow.given_up("site:20,0")))
	for i in 40:
		go(8.05 + i * 0.05)
	c = on_card(f.plots.houses[1].m, -1, "h1")
	ok(int(c.here.get("stone", 0)) == LiveFish.held_food(T, "site:20,0", "stone") and int(c.here.get("stone", 0)) > 0, "then it lies there: %s" % str(c.here))
	# 3. nobody to carry: it says so, and how much
	town({"stone": 40, "wood": 0}, 1)
	hands = {"mule": 0, "cart": 0, "porter": 1}
	new_day()
	go(8.0)
	up(2, {"stone": 30})
	go(8.02)
	var W := CarryNow.waiting(T)
	var lie := 0
	for k in BuildLive._asides(T, "site:40,0"):
		lie += LiveFish.held(T, k)
	ok(W.size() == 1 and int(W[0].n) == lie and lie > 0 and str(W[0].why) == "busy", "what is put by and nobody fetches waits: %d of %s" % [lie, W])
	CarryNow.forget()
	ok(int(CarryNow.want(0, "stone").n) == lie, "the top bar's number is the same")
	# 4. night, and the day's note
	T.hour = 8.02
	go(20.5)
	CarryNow.evening(T)
	var D := CarryNow.last_day(T)
	var n := 0
	for k in D.good.get("stone", {}):
		n += int(D.good.stone[k])
	ok(n > 0 and n + int(D.late.get("stone", 0)) >= 30, "the day's note: %d carried, %s waited" % [n, D.late])
	var R := CarryNow.record(T, 0)
	ok(int(R.porters) == 1 and int(R.busy_porters) == 1 and int(R.waiting) == int(D.late.get("stone", 0)), "for the records: %s" % str(R))
	ok(str(var_to_str(T)).length() > 0 and CarryNow.waiting(T).all(func(w): return w.why == "night"), "in the dark it waits for morning: %s" % str(CarryNow.waiting(T)))
	for i in 3:
		new_day()
		go(20.5)
		CarryNow.evening(T)
	ok((T.carried as Dictionary).size() <= 2, "two days are kept: %s" % str(T.carried.keys()))
	# 5. too few carriers for days running (what the scripted player builds a stable for)
	RealCarry.cfg.waits.short.crates = 1
	T.short_days = 0
	T.carried = {}
	ok(CarryNow.short_words(T) == "", "nothing known of any day: nothing said")
	for i in 2:
		T.day = int(T.day) + 1
		T.hour = 20.0
		T.places["store:1"] = [[24, int(T.day), "stone"]]
		CarryNow.evening(T)
		ok(CarryNow.short_of(T).is_empty() == (i == 0), "day %d: %s, %s" % [i + 1, str(CarryNow.last_day(T).get("late")), CarryNow.short_words(T)])
	# who keeps a stall fetches for it
	T.plan.links.append({"from": "store:1", "to": "stall:7", "goods": ["fish"], "keep": ["s1:h9"]})
	ok(CarryNow.keepers(T, ["stall:7"]) == ["s1:h9"] and CarryNow.fetches(T, "h9") == {"stall:7": "fish"} and CarryNow.fetches(T, "h8").is_empty(), "the stall's card and the family's card know of each other")
	# 6. the map's words are all there
	for w in ["none", "busy", "load", "own", "night", "no_way", "full"]:
		ok(str(RealCarry.cfg.waits.words[w]).contains("%d"), "words for " + w)
	print("carry_now_test: %d checks, %d failed" % [checks, fails])
	quit(1 if fails else 0)
