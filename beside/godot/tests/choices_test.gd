extends "res://tests/rounds_test.gd"
## O12 (28 Dec 2026): the player decides who delivers where (scripts/choices.gd, and WhoCarries for who carries). The table by itself; who goes for each setting of a pill; and whole months in the town of
## rounds_test with settings drawn by lot: nobody ever carries where he is forbidden, no crate is lost, and the day is the same however it is played.
##   godot --headless --path godot -s tests/choices_test.gd

var lots := false                      # settings drawn by lot in plan()
var wrong := []
var sent_by := {}


func plan(rng: RandomNumberGenerator) -> Dictionary:
	var P := super(rng)
	if not lots:
		return P
	for W in P.links + P.landings:
		var m := {}
		for k in Choices.KINDS:
			var x := rng.randf()
			if x < 0.25:
				m[k] = -1
			elif x < 0.5:
				m[k] = 1
		if m.is_empty() or m.values().count(-1) == 3 or str(W.get("crew", "")) == "rod":
			continue
		W["may"] = m
		W["cart"] = int(m.get("cart", 0)) >= 0
	return P


func _watch(T: Dictionary, day: int) -> void:
	super(T, day)
	for ld in T.loads:
		if str(ld.who) == "shopper" or not lots or float(ld.left) < float(T.hour) - 0.11:
			continue
		var g := LiveFish.food_of(ld.items[0])
		for W in T.plan.links + T.plan.landings:
			if (str(W.from) if W.has("from") else "land:" + str(W.house)) == str(ld.from) and str(W.to) == str(ld.to) and (not W.has("goods") or W.goods.has(g)) and not ld.has("back"):
				var k := WhoCarries.icon(str(ld.who))
				sent_by[k] = int(sent_by.get(k, 0)) + 1
				if W.has("may") and int(W.may.get(k, 0)) < 0:
					wrong.append([ld.carrier, ld.from, ld.to, W.may])


func who(T: Dictionary) -> Array:
	return T.loads.map(func(l): return str(l.carrier).get_slice(":", 0))


## One way with these settings, `n` fish waiting, so many of each carrier: who set off by 6:01.
func one(may: Dictionary, n: int, C := {}, more := {}) -> Array:
	var li := {"from": "store:0", "to": "stall:1", "goods": ["fish"], "eff": 60.0, "eff_cart": 60.0, "cart": true, "mules": 0}
	li.merge(more, true)
	if not may.is_empty():
		li["may"] = may
	var T := town({"links": [li], "carriers": {"mule": 1, "cart": 1, "porter": 3}.merged(C, true)})
	lay(T, "store:0", {"fish": n})
	LiveFish.advance(T, 6.01)
	return who(T)


func land(may: Dictionary, n: int, C := {}, more := {}) -> Array:
	var L := {"house": "f1", "at": Vector2.ZERO, "n": n, "own": [], "to": "store:0", "eff": 60.0, "eff_cart": 60.0, "hour": 8.0, "good": "fish", "cart": true, "mules": 0}
	L.merge(more, true)
	if not may.is_empty():
		L["may"] = may
	var T := town({"links": [], "landings": [L], "carriers": {"mule": 1, "cart": 1, "porter": 3}.merged(C, true)})
	LiveFish.advance(T, 8.01)
	return who(T)


func _init() -> void:
	for C in [Trades, Records, NewTime, RealCarry, LiveFish]:
		C.ready()
	RealCarry.on = true
	NewTime.on = true
	RealCarry.apply()
	Salting.rule()
	_table()
	_goes()
	# whole months with settings drawn by lot
	lots = true
	for s in 2:
		var a := month("steps", s, s == 0)
		if s == 0:
			ok(twice.is_empty(), "no carrier is in two places at once: %s" % str(twice.slice(0, 3)))
			ok(wrong.is_empty() and sent_by.size() == 3, "a month: nobody carried where he is forbidden (looks at loads: %s): %s" % [str(sent_by), str(wrong.slice(0, 3))])
			a = month("steps", s)
		ok(a == month("go", s), "seed %d: in one go: the same month" % s)
		ok(a == month("slice", s), "seed %d: a little in each picture: the same month" % s)
	print("choices_test: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)


func _table() -> void:
	var b := {}
	ok(Choices.picked(b, "to", "land:7").is_empty() and Choices.allows(b, "fish", "land:7", "store:1.0,2.0") and b.is_empty(), "nothing decided: everything may go anywhere, and asking writes nothing")
	Choices.pick(b, "to", "land:7", "", "store:1.0,2.0")
	Choices.pick(b, "to", "land:7", "", "stall:5.0,5.0")
	ok(Choices.picked(b, "to", "land:7", "tuna").size() == 2 and Choices.allows(b, "tuna", "land:7#tuna", "stall:5.0,5.0") and not Choices.allows(b, "tuna", "land:7#tuna", "store:9.0,9.0"), "two places picked for all its goods")
	Choices.pick(b, "to", "land:7", "tuna", "store:9.0,9.0")
	ok(Choices.allows(b, "tuna", "land:7#tuna", "store:9.0,9.0") and not Choices.allows(b, "fish", "land:7", "store:9.0,9.0"), "a choice for one good comes before that for all")
	ok(Choices.targets(b, "fish", "land:7", [["store:9.0,9.0"], ["stall:5.0,5.0"], ["store:1.0,2.0"]]) == [["stall:5.0,5.0"], ["store:1.0,2.0"]], "of the places in reach, the picked ones, the nearest first")
	Choices.clear(b, "to", "land:7", "tuna")
	Choices.only(b, "to", "land:7", "", "")
	ok(b.is_empty(), "back to the nearest: nothing is left in the book: %s" % str(b))
	Choices.pick(b, "from", "stall:5.0,5.0", "fish", "land:7")
	ok(Choices.targets(b, "fish", "land:7", ["store:1.0,2.0", "stall:5.0,5.0"]) == ["stall:5.0,5.0", "store:1.0,2.0"] and Choices.steers(b, "land:7"), "who asks for this maker by name comes before the nearest")
	ok(Choices.sources(b, "fish", "stall:5.0,5.0", ["store:1.0,2.0", "land:7"]) == ["land:7"], "supplied by the one picked, and nobody else")
	ok(Choices.allows(b, "wine", "store:1.0,2.0", "stall:5.0,5.0"), "and other goods as ever")
	Choices.pick(b, "to", "land:7", "", "store:1.0,2.0")
	ok(not Choices.allows(b, "fish", "land:7", "stall:5.0,5.0") and not Choices.allows(b, "fish", "store:1.0,2.0", "stall:5.0,5.0"), "both ends must agree")
	Choices.set_stop(b, "store:1.0,2.0", "stall:8.0,8.0", true)
	ok(not Choices.allows(b, "oil", "store:1.0,2.0", "stall:8.0,8.0") and Choices.allows(b, "oil", "store:3.0,3.0", "stall:8.0,8.0"), "a stall switched off at one store house")
	Choices.set_may(b, "fish", "store:1.0,2.0>stall:5.0,5.0#cart", "mule", 1)
	Choices.set_may(b, "stone", "store:1.0,2.0>quay:3.0,3.0#r4", "porter", -1)
	ok(Choices.may(b, "fish", "store:1.0,2.0>stall:5.0,5.0") == {"mule": 1} and Choices.may(b, "stone", "store:1.0,2.0>quay:3.0,3.0#r9") == {"porter": -1}, "one pill for the way, by cart or on foot, whichever boat")
	b = str_to_var(var_to_str(b))
	Choices.gone(b, "stall:5.0,5.0")
	ok(Choices.may(b, "fish", "store:1.0,2.0>stall:5.0,5.0").is_empty() and not Choices.of(b).has("from") and Choices.picked(b, "to", "land:7").size() == 1, "saved and loaded; a stall taken away takes along what names it, and nothing else")
	Choices.gone(b, "store:1.0,2.0")
	ok(b.is_empty(), "and with the last building nothing is left: %s" % str(b))
	# the clicks
	var all := {"porter": true, "mule": true, "cart": true}
	ok(Choices.next({}, "mule", all) == [1, false] and Choices.next({"mule": 1}, "mule", all) == [-1, false] and Choices.next({"mule": -1}, "mule", all) == [0, false], "allow, prefer, forbid, allow")
	ok(Choices.next({"mule": 1, "porter": -1, "cart": -1}, "mule", all) == [0, true], "the last one shakes and goes on to allow")
	ok(Choices.next({"porter": 1, "cart": -1}, "porter", {"porter": true, "mule": false, "cart": true}) == [0, true], "mules count only in a town that has some")
	ok(Choices.next({"porter": 1, "mule": -1}, "porter", {"porter": true, "mule": true, "cart": false}) == [0, true], "a cart that would have to climb steps does not count")


func _goes() -> void:
	ok(one({}, 4) == ["porter", "porter"] and one({}, 60).has("mule") and one({}, 60).has("cart"), "nothing set: whoever is fullest: %s, %s" % [str(one({}, 4)), str(one({}, 60))])
	for n in [2, 4, 9, 30]:
		var a := one({"porter": -1}, n)
		ok(not a.is_empty() and not a.has("porter"), "porters forbidden, %d fish: %s" % [n, str(a)])
		a = one({"mule": -1}, n)
		ok(not a.is_empty() and not a.has("mule"), "mules forbidden, %d fish: %s" % [n, str(a)])
		a = one({"porter": -1, "mule": -1}, n)
		ok(a == ["cart"], "only carts, %d fish: %s" % [n, str(a)])
	ok(one({"mule": 1}, 4) == ["mule"], "a mule preferred comes for 4 fish too: %s" % str(one({"mule": 1}, 4)))
	ok(one({"mule": 1}, 30)[0] == "mule" and one({"mule": 1}, 30).size() > 1, "when it is out the others step in: %s" % str(one({"mule": 1}, 30)))
	ok(one({"mule": 1}, 4, {"mule": 0}) == ["porter", "porter"], "a town without a mule: as ever: %s" % str(one({"mule": 1}, 4, {"mule": 0})))
	var two := one({"mule": 1, "cart": 1}, 40)
	ok(two.slice(0, 2).has("mule") and two.slice(0, 2).has("cart"), "two preferred share: %s" % str(two))
	ok(one({"mule": -1}, 9, {}, {"mules": 1, "cart": false}).all(func(w): return w == "porter"), "a mule given to the store house stays away from a way that forbids mules: %s" % str(one({"mule": -1}, 9, {}, {"mules": 1, "cart": false})))
	ok(one({"cart": 1}, 9, {}, {"mules": 1})[0] == "cart", "and a cart preferred goes before it")
	ok(one({"porter": 1}, 9, {}, {"beasts": true})[0] == "porter" and one({"mule": -1, "cart": -1}, 9, {}, {"beasts": true})[0] == "porter", "the road to another town: people go when he wants them, or when mules and carts are forbidden")
	# from a boat
	ok(land({}, 3)[0] == "p1" and not land({}, 3).has("mule"), "a boat, nothing set: its family: %s" % str(land({}, 3)))
	ok(land({"mule": 1}, 3)[0] == "mule", "a mule preferred comes to the boat: %s" % str(land({"mule": 1}, 3)))
	ok(land({"cart": 1}, 3)[0] == "cart", "so does a cart")
	ok(land({"porter": -1}, 3) == ["mule"] or land({"porter": -1}, 3) == ["cart"], "porters forbidden: the family stays at home: %s" % str(land({"porter": -1}, 3)))
	ok(not land({"mule": -1}, 9, {}, {"mules": 1}).has("m1") and land({"mule": -1}, 9, {}, {"mules": 1})[0] == "p1", "mules forbidden: not the house's own either")
	# nobody left who may go: it is said
	var T := town({"links": [{"from": "store:0", "to": "stall:1", "goods": ["fish"], "eff": 60.0, "cart": false, "mules": 0, "may": {"porter": -1}}], "carriers": {"mule": 0, "cart": 0, "porter": 3}})
	lay(T, "store:0", {"fish": 5})
	LiveFish.advance(T, 9.0)
	var w := CarryNow.waiting(T)
	ok(T.loads.is_empty() and w.size() == 1 and str(w[0].why) == "barred" and str(RealCarry.cfg.waits.words.barred) != "", "his last mule is gone, porters are forbidden: nothing goes, and it says why: %s" % str(w))
	# a round with several goods obeys the choice of each: lemons may not go by mule, so they are not taken along
	T = town()
	(T.plan.links[1] as Dictionary)["may"] = {"mule": -1}
	LiveFish.set_plan(T, T.plan)
	lay(T, "store:0", {"fish": 4, "lemons": 4, "salted_fish": 4})
	LiveFish.advance(T, 6.01)
	ok(T.loads.size() == 2 and not T.loads.any(func(l): return LiveFish.food_of(l.items[0]) == "lemons"), "one mule, fish and salted fish, no lemons: %s" % words(T))
	# a store house that may not supply: StockLive.supply
	var P := {"places": [], "links": [], "heap_at": Vector2.ZERO, "book": {}}
	Choices.pick(P.book, "from", "in:4,4", "clay", "store:9.0,0.0")
	StockLive.supply({"places": {}}, P, [["store:0", Vector2(1, 0)], ["store:5", Vector2(9, 0)]], "in:4,4", Vector2(4, 4), "clay", 3, "workshops", func(a, c): return a.distance_to(c))
	ok(P.links.size() == 1 and str(P.links[0].from) == "store:5", "a potter supplied by the store house picked for it, empty or not")
	Choices.only(P.book, "from", "in:4,4", "clay", "store:7.0,7.0")
	P.links = []
	StockLive.supply({"places": {}}, P, [["store:0", Vector2(1, 0)]], "in:4,4", Vector2(4, 4), "clay", 3, "workshops", func(a, c): return a.distance_to(c))
	ok(P.links.is_empty() and P.no_supplier == {"in:4,4": ["clay"]}, "none it may come from: noted, so that a card can say so")
