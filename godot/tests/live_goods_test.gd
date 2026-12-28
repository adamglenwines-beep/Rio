extends "res://tests/who_carries_test.gd"
## O11 step 3 (28 Dec 2026): firewood, wine, oil, pottery and clothing are carried live (scripts/goods_live.gd). The count of every good over 30 days, no carrier in two places at once, the same day
## in one go, in pieces, a little in each picture and looked ahead.
##   godot --headless --path godot -s tests/live_goods_test.gd

var seen := {}                         # carrier -> [when he left, when he is back] of the last job
var twice := []


func _watch(T: Dictionary, day: int) -> void:
	for ld in T.loads:
		if str(ld.who) == "shopper":
			continue
		var k := str(ld.carrier)
		var from := day * 24.0 + float(ld.left)
		var was: Array = seen.get(k, [-1, -1.0, -1.0])
		if was[0] != ld.id and not (ld.has("round") and is_equal_approx(from, was[1])):   # (O6: the stops of one round are one job)
			if from < was[2] - 0.01:
				twice.append([k, was, from])
			seen[k] = [ld.id, from, day * 24.0 + float(T.busy.get(k, 0.0))]


## Thirty days in the town of who_carries_test. how: "steps" = a little at a time, "go" = three times a day, "slice" = each moment stops as often as it can. Returns the state at the end, in words.
func month(how: String, seed_: int, count := false) -> String:
	LiveFish.reset()
	seen = {}
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var T := LiveFish.blank(0)
	LiveFish.towns[0] = T
	T["salt_book"] = {"salt": 4000, "room": 6000}
	var all := {}                                              # good -> {reason: crates}, day after day (LiveFish.close_day)
	for d in 30:
		var P := plan(rng)
		if d in [11, 12, 13]:                                    # a lane is taken away: no way from one store house for three days
			for li in P.links:
				li.eff = INF if li.from == "store:0" else li.eff
		if d == 17:                                              # a potter's house is pulled down, whoever carries for it is on the road
			P.landings = P.landings.filter(func(L): return not str(L.house).begins_with("g2"))
		LiveFish.new_day(T, 1 + d, P)
		var h := 6.0
		while h < 30.0:
			h += 0.1 if how != "go" else 8.0
			var guard := 0
			while true:
				LiveFish.slice_until = 1 if how == "slice" else 0
				LiveFish.advance(T, minf(h, 30.0))
				guard += 1
				if not T.has("half") and float(T.hour) >= minf(h, 30.0) - 0.0001 or guard > 5000:
					break
			LiveFish.slice_until = 0
			if count:
				_watch(T, 1 + d)
				if d == 20 and h > 9.0 and h < 9.11:                 # a save with loads under way
					T = str_to_var(var_to_str(T))
					LiveFish.towns[0] = T
					LiveDay.forget()
		if d == 7:                                               # a store house is taken down with crates in it (and stands again the next day)
			LiveFish.place_gone(5, 0)
			for k in T.busy.keys():
				if str(k).begins_with("mule:store"):
					T.busy.erase(k)
			seen = {}
		if d == 23:
			LiveFish.ship_food(T, "wine", 5)
		if count:
			var c := LiveFish.close_day(T)
			for g in c.goods:
				var G: Dictionary = c.goods[g]
				var left := int(G.get("kept_in", 0)) + int(G.get("made", 0)) + int(G.get("route_in", 0))
				for r in ["eaten", "bought", "salting", "route_out", "spoiled", "kept_out"]:
					left -= int(G.get(r, 0))
				for k in T.works.used:                                # O11 step 5: clay, fibre and stone used up at the potter's, the tailor's and the kiln
					left -= int(T.works.used[k].get(g, 0))
				if g != "salted_fish":
					ok(left == 0, "day %d, %s: every crate is accounted for: %s" % [d, g, str(G)])
				for r in G:
					var A: Dictionary = all.get_or_add(g, {})
					A[r] = int(A.get(r, 0)) + int(G[r])
		ok(LiveFish.balance(T).ok, "%s, day %d: every crate is somewhere: %s" % [how, d, str(LiveFish.balance(T))])
	if count:
		for g in ["fuel", "pottery", "wine"]:
			print("  %s in 30 days: %s" % [g, str(all.get(g, {}))])
			ok(int(all[g].get("bought", 0)) > 300, "%s is bought by most of the thirty families every day: %d" % [g, int(all[g].get("bought", 0))])
		for k in T.places:
			for b in T.places[k]:
				ok(LiveFish.food_of(b) != "wood", "no live place holds wood: that is timber")
	return str([T.places, T.larder, T.count, T.bought, T.busy, T.waiting])


func _init() -> void:
	for C in [Trades, Records, NewTime, RealCarry, LiveFish]:
		C.ready()
	RealCarry.on = true
	NewTime.on = true
	RealCarry.apply()
	ok(GoodsLive.keys().size() == 8 and GoodsLive.has("fuel") and GoodsLive.has("fibre") and not GoodsLive.has("wood"), "six goods are live (O16: furniture too), firewood by its own name; and two that are sold from the stock (step 4: plain cloth, luxuries)")
	for s in 3:
		var a := month("steps", s, s == 0)
		if s == 0:
			ok(twice.is_empty(), "no carrier is in two places at once: %s" % str(twice.slice(0, 3)))
			a = month("steps", s)
		ok(a == month("go", s), "seed %d: in one go: the same month" % s)
		ok(a == month("slice", s), "seed %d: a little in each picture: the same month" % s)
	_rules()
	print("live_goods_test: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)


## The rules one by one, in small towns.
func _rules() -> void:
	var town := func(L: Dictionary, more := {}) -> Dictionary:
		LiveFish.reset()
		var T := LiveFish.blank(1)
		LiveFish.new_day(T, 1, {"landings": [{"house": "p#pottery", "at": Vector2.ZERO, "n": 9, "own": [], "to": "store:1", "eff": 60.0, "hour": 7.0, "good": "pottery", "keep": 0}.merged(L, true)], "links": [], "shoppers": [],
			"carriers": {"mule": 0, "cart": 0, "porter": 0}, "places": ["store:1", "stall:2"], "fallback": {}}.merged(more, true))
		return T
	var out := func(T: Dictionary) -> Array: return T.loads.map(func(l): return str(l.carrier))
	# 1. every family of a house carries
	var T: Dictionary = town.call({"n": 12, "fams": 3})
	LiveFish.advance(T, 7.01)
	ok(out.call(T).size() == 6 and LiveFish.held(T, "land:p#pottery") == 0, "three families work there: three adults and three children set out: %s" % str(out.call(T)))
	# 2. the town helps: a full mule load at once, less only after two hours
	T = town.call({"n": 30, "fams": 1}, {"carriers": {"mule": 1, "cart": 0, "porter": 2}})
	LiveFish.advance(T, 7.01)
	ok(out.call(T).has("mule:town:0") and not out.call(T).any(func(c): return c.begins_with("porter")), "a full mule load: the town's mule comes at once, its porters do not: %s" % str(out.call(T)))
	T = town.call({"n": 30, "fams": 1, "eff": 700.0}, {"carriers": {"mule": 0, "cart": 0, "porter": 2}})
	LiveFish.advance(T, 9.1)
	ok(out.call(T).has("porter:0"), "after two hours the porters come too: %s" % str(out.call(T)))
	# 4. no idle mules
	var link := {"links": [{"from": "store:1", "to": "stall:2", "goods": ["pottery"], "eff": 400.0, "mules": 0, "cart": false}], "carriers": {"mule": 1, "cart": 0, "porter": 1}}
	T = town.call({"n": 0, "hour": 23.0}, link)
	LiveFish._put(T, "store:1", [[8, 1, "pottery"]])
	T.count.start = 8
	LiveFish.advance(T, 6.01)
	ok(out.call(T) == ["porter:0", "mule:town:0"], "the porter takes 3, the mule the other 5: no lighter one is free: %s" % str(out.call(T)))
	# 3. food first
	link.links.append({"from": "store:1", "to": "stall:3", "goods": ["lemons"], "eff": 100.0, "mules": 0, "cart": false})
	link["carriers"] = {"mule": 0, "cart": 0, "porter": 1}
	T = town.call({"n": 0, "hour": 23.0}, link)
	LiveFish._put(T, "store:1", [[3, 1, "pottery"], [3, 1, "lemons"]])
	LiveFish.advance(T, 6.01)
	ok(str(T.loads[0].items) == str([[3, 1, "lemons"]]), "one porter: food goes first: %s" % str(T.loads.map(func(l): return l.items)))
	# step 9: a town without any carrier: the family that keeps the stall fetches for it, and for no other; the wood store, which nobody keeps, is filled by the woodcutters. Firewood goes before pots
	var none := {"links": [{"from": "store:1", "to": "stall:2", "goods": ["pottery"], "eff": 60.0, "mules": 0}, {"from": "store:1", "to": "stall:3", "goods": ["fuel"], "eff": 60.0, "mules": 0}, {"from": "store:1", "to": "stall:4", "goods": ["oil"], "eff": 60.0, "mules": 0}], "landings": [], "places": ["store:1", "stall:2", "stall:3", "stall:4"]}
	var W := {"makers": [{"id": "w", "good": "wood", "n": 2}, {"id": "w", "good": "wood", "n": 2, "stored": true}, {"id": "p", "good": "pottery", "n": 1}]}
	GoodsLive.keepers(W, none, [["stall:2", {"good": "pottery", "seller": "k"}], ["stall:3", {"good": "wood", "seller": ""}], ["stall:4", {"good": "oil", "seller": ""}]])
	ok(str(none.links[0].get("keep")) == str(["s1:k"]) and str(none.links[1].get("keep")) == str(["p1:w", "p1:w:1"]) and not none.links[2].has("keep"), "who fetches for each stall: %s" % str(none.links))
	T = town.call({"n": 0, "to": ""}, none)
	LiveFish._put(T, "store:1", [[20, 1, "pottery"], [20, 1, "fuel"], [20, 1, "oil"]])
	LiveFish.advance(T, 17.9)
	ok(LiveFish.held(T, "stall:2") >= 9 and LiveFish.held(T, "stall:3") == 20 and LiveFish.held(T, "stall:4") == 0, "no porter and no mule: pots and firewood reach their stalls all the same (%d, %d), oil that nobody keeps does not" % [LiveFish.held(T, "stall:2"), LiveFish.held(T, "stall:3")])
	ok(GoodsLive.class_of("fuel") == 2 and GoodsLive.class_of("wine") == 3, "firewood in the turn of the building materials")
	# 9. buying: on the walk for food; from noon without one; at the maker's own door
	var buys := {"pottery": [[1.0, "a", 1, ["stall:2"]], [2.0, "b", 1, ["stall:2"]], [3.0, "c", 1, ["land:p#pottery", "stall:2"]]]}
	T = town.call({"n": 2, "keep": 1, "hour": 7.0, "to": ""}, {"buys": buys, "shoppers": [{"fam": "b/0", "stall": "stall:3", "eff": 30.0, "options": [{"stall": "stall:3", "good": "lemons", "eff": 30.0}]}]})
	T.larder["b/0"] = []
	LiveFish._put(T, "stall:2", [[1, 1, "pottery"]])
	LiveFish._put(T, "stall:3", [[1, 1, "lemons"]])
	LiveFish.advance(T, 11.0)
	ok(GoodsLive.bought(T, "pottery", "b/0") and not GoodsLive.bought(T, "pottery", "a/0"), "who is at the market for lemons takes a pot along")
	LiveFish.advance(T, 13.0)
	ok(GoodsLive.bought(T, "pottery", "c/0") and not GoodsLive.bought(T, "pottery", "a/0") and LiveFish.held(T, "land:p#pottery") == 1, "at noon a neighbour takes one at the potter's door; the stall is empty")
	LiveFish._put(T, "stall:2", [[1, 1, "pottery"]])
	LiveFish.advance(T, 13.0)
	T["next"] = 13.1
	LiveFish.advance(T, 13.2)
	ok(GoodsLive.bought(T, "pottery", "a/0"), "and when a pot has come, the one who had none has it")
	# the shortest trip: a stall on the way to the store house that needs some gets it first (today's want of three families and a day's sale more); a stall elsewhere that is short of it comes before that second day
	var sells := func(more: Dictionary) -> Dictionary: return {"near": [[20.0, "stall:2", INF]]}.merged(more)
	var three := {"pottery": [[1.0, "a", 3, ["stall:2"]]]}
	var T5: Dictionary = town.call(sells.call({"n": 12, "fams": 6}), {"buys": three, "sellers": {"pottery": ["stall:2"]}})
	LiveFish.advance(T5, 7.01)
	var sent := func(T3: Dictionary, to: String) -> int: return T3.loads.reduce(func(a, l): return a + (int(l.n) if str(l.to) == to else 0), 0)
	ok(sent.call(T5, "stall:2") == 6 and sent.call(T5, "store:1") == 6, "twelve pots: six for the stall on the way, the rest to the store house: %d, %d" % [sent.call(T5, "stall:2"), sent.call(T5, "store:1")])
	three["pottery"].append([1.0, "b", 4, ["stall:3"]])
	T5 = town.call(sells.call({"n": 12, "fams": 6}), {"buys": three, "sellers": {"pottery": ["stall:2", "stall:3"]}})
	LiveFish.advance(T5, 7.01)
	ok(sent.call(T5, "stall:2") == 3 and sent.call(T5, "store:1") == 9, "another stall has none for today: only today's three: %d, %d" % [sent.call(T5, "stall:2"), sent.call(T5, "store:1")])
	T5 = town.call({"n": 12, "fams": 6}, {"buys": three, "sellers": {"pottery": ["stall:2", "stall:3"]}})
	LiveFish.advance(T5, 7.01)
	ok(sent.call(T5, "store:1") == 12, "no stall is nearer: all of it to the store house")
	# the last store house or stall of its kind is deleted: what lay there goes where there is room, and only what fits nowhere is lost
	LiveFish.reset()
	var T6 := LiveFish.blank(1)
	LiveFish.towns[1] = T6
	LiveFish._put(T6, "stall:2", [[7, 1, "fuel"], [2, 1, "lemons"]])
	T6.count.start = 9
	var went := LiveFish.place_gone(2, -1, {"*": "store:5"})
	ok(went == [{"fuel": 7, "lemons": 2}, {}] and LiveFish.held_food(T6, "store:4", "fuel") == 7 and LiveFish.held_food(T6, "store:4", "lemons") == 2 and int(T6.count.spoiled) == 0 and LiveFish.balance(T6).ok, "nothing of the last wood stall is lost: %s" % str(went))
	went = LiveFish.place_gone(4, -1, {"lemons": "stall:1"})
	ok(went == [{"lemons": 2}, {"fuel": 7}] and LiveFish.held_food(T6, "stall:1", "lemons") == 2 and int(T6.count.spoiled) == 7 and LiveFish.balance(T6).ok, "and of the last store house only what no stall sells: %s" % str(went))
	# O11 step 7: a maker who has enough at his door makes nothing: what lies there is in the plan all the same, so that a boat can fetch it
	var T2 := LiveFish.blank(1)
	LiveFish.towns[1] = T2
	LiveFish._put(T2, "land:q#pottery", [[6, 1, "pottery"]])
	var P2 := {"landings": [], "links": [], "places": ["land:q#pottery"]}
	GoodsLive.plan(1, {"makers": [{"id": "q", "good": "pottery", "n": 1, "made": 0}]}, P2, {"q": Vector2(5, 5)}, {}, func(_a, _b): return "", func(_a, _b): return 1.0, func(_a, _b): return "")
	ok(P2.landings.size() == 1 and str(P2.landings[0].house) == "q#pottery" and int(P2.landings[0].n) == 0 and str(P2.landings[0].to) == "" and int(P2.landings[0].keep) >= 1 << 30, "six pots at the door of a maker who makes none today: %s" % str(P2.landings))
	# the needs: who bought it, the makers' own, and a family that came today
	var w := {"makers": [{"id": "p", "good": "pottery", "n": 1}], "had": {"pottery": {"p/0": "own", "a/0": "x", "d/0": "x", "new/0": "x"}}, "supplied": {"pottery": {}}}
	T["knows"] = {"a/0": true, "b/0": true, "c/0": true, "d/0": true}
	GoodsLive.join(T, w)
	var has: Array = w.supplied.pottery.keys()
	has.sort()
	ok(str(has) == str(["a/0", "b/0", "c/0", "new/0", "p/0"]), "the need goes by what was really bought: %s" % str(has))
