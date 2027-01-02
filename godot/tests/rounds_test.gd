extends "res://tests/live_goods_test.gd"
## O6 (28 Dec 2026): one trip to several places (scripts/rounds.gd). The rules one by one, then days and whole months in the town of who_carries_test with its places near each other: no crate lost or
## doubled, nobody in two places at once, the same day however it is played; stops, stalls and store houses taken away and games saved in the middle of rounds.
##   godot --headless --path godot -s tests/rounds_test.gd

var trips := 0
var most_stops := 0


## The same town, with ways from stop to stop.
func plan(rng: RandomNumberGenerator) -> Dictionary:
	var P := super(rng)
	var hops := {}
	var all: Array = P.places.duplicate()
	for L in P.landings:
		all.append("land:" + str(L.house))
	for a in all:
		for b in all:
			if str(a) < str(b) and rng.randf() < 0.6:
				var e := rng.randf_range(0, 60)
				hops["%s>%s" % [a, b]] = [e, e if rng.randf() < 0.5 else INF]
	P["hops"] = hops
	return P


func _watch(T: Dictionary, day: int) -> void:
	super(T, day)
	for ld in T.loads:
		if ld.has("round"):
			trips = maxi(trips, int(ld.round))
			most_stops = maxi(most_stops, (ld.path as Array).size() - 1)


## A small town: a store house and three stalls in a row, 10 m from one to the next.
func town(more := {}) -> Dictionary:
	LiveFish.reset()
	var T := LiveFish.blank(1)
	LiveFish.towns[0] = T
	var links := []
	for i in 3:
		links.append({"from": "store:0", "to": "stall:%d" % (i + 1), "goods": [["fish", "lemons", "salted_fish"][i]], "eff": 60.0 + 10.0 * i, "eff_cart": 60.0 + 10.0 * i, "cart": true, "mules": 0})
	var P := {"landings": [], "links": links, "shoppers": [], "carriers": {"mule": 1, "cart": 0, "porter": 0}, "places": ["store:0", "stall:1", "stall:2", "stall:3"], "fallback": {},
		"hops": {"stall:1>stall:2": [10.0, 10.0], "stall:2>stall:3": [10.0, 10.0], "stall:1>stall:3": [20.0, 20.0]}}
	P.merge(more, true)
	LiveFish.new_day(T, 1, P)
	return T


func lay(T: Dictionary, place: String, what: Dictionary) -> void:
	for g in what:
		LiveFish._put(T, place, [[int(what[g]), 1, g]] if g != "fish" else [[int(what[g]), 1]])
		T.count.start = int(T.count.start) + int(what[g])


func words(T: Dictionary) -> String:
	return ", ".join(T.loads.map(func(l): return "%s %s %d %s" % [l.carrier, l.to, l.n, LiveFish.food_of(l.items[0])]))


func _init() -> void:
	for C in [Trades, Records, NewTime, RealCarry, LiveFish]:
		C.ready()
	RealCarry.on = true
	NewTime.on = true
	RealCarry.apply()
	Salting.rule()
	# 1. his own example: 4 fish, 4 lemons, 4 salted fish
	var T := town()
	lay(T, "store:0", {"fish": 4, "lemons": 4, "salted_fish": 4})
	LiveFish.advance(T, 6.01)
	ok(words(T) == "mule:town:0 stall:1 4 fish, mule:town:0 stall:2 4 lemons, mule:town:0 stall:3 4 salted_fish", "one mule, three stalls: %s" % words(T))
	var L: Array = T.loads.map(func(l): return [float(l.arrive), l.path.map(func(p): return p[0])])
	ok(L[0][0] < L[1][0] and L[1][0] < L[2][0] and L[0][1] == ["store:0", "stall:1", "stall:2", "stall:3"], "one after the other: %s" % str(L))
	var walk := LiveFish._hours(150.0, "mule", 6.0)               # 60 + 10 + 10 out, 80 home... of the farthest: 80
	ok(float(T.busy["mule:town:0"]) - 6.0 < LiveFish._hours(170.0, "mule", 6.0) and float(T.busy["mule:town:0"]) - 6.0 > walk, "he is home after the whole round and no later")
	LiveFish.advance(T, L[2][0] + 0.001)
	ok(LiveFish.held_food(T, "stall:1", "fish") == 4 and LiveFish.held_food(T, "stall:2", "lemons") == 4 and LiveFish.held_food(T, "stall:3", "salted_fish") == 4, "all three have come")
	ok(T.get("returns", []).size() == 1 and str(T.returns[0].from) == "stall:3" and str(T.returns[0].to) == "store:0", "one walk home, from the last stop: %s" % str(T.get("returns")))
	ok(LiveFish.balance(T).ok, "every crate is somewhere")
	# 2. what each place lacks goes first: families wait for fish and lemons, the lemons are many
	T = town({"shoppers": range(8).map(func(i): return {"fam": "h%d/0" % i, "stall": "stall:%d" % (1 + i % 2), "eff": 5.0, "first": false, "options": [{"stall": "stall:%d" % (1 + i % 2), "good": ["fish", "lemons"][i % 2], "eff": 5.0}]})})
	for i in 8:
		T.larder["h%d/0" % i] = []
	LiveDay.forget()
	lay(T, "store:0", {"fish": 20, "lemons": 20})
	LiveFish.advance(T, 6.01)
	ok(T.loads.size() == 2 and T.loads.all(func(l): return int(l.n) >= 4), "both stalls get what their families wait for on the one round, not twelve of one: %s" % words(T))
	# 3. too far off: no detour of more than half a trip of its own
	T = town({"hops": {"stall:1>stall:2": [140.0, 140.0]}})
	lay(T, "store:0", {"fish": 4, "lemons": 4})
	LiveFish.advance(T, 6.01)
	ok(T.loads.size() == 1, "no round to a stall that lies the other way: %s" % words(T))
	# 4. people: only where it costs next to nothing
	T = town({"carriers": {"mule": 0, "cart": 0, "porter": 1}})
	lay(T, "store:0", {"fish": 1, "lemons": 2})
	LiveFish.advance(T, 6.01)
	ok(words(T) == "porter:0 stall:1 1 fish", "ten metres more are too many for him: %s" % words(T))
	T = town({"carriers": {"mule": 0, "cart": 0, "porter": 1}, "hops": {"stall:1>stall:2": [10.0, 10.0]}, "links": [{"from": "store:0", "to": "stall:2", "goods": ["lemons"], "eff": 70.0}, {"from": "store:0", "to": "stall:1", "goods": ["fish"], "eff": 60.0},
		{"from": "store:0", "to": "stall:1", "goods": ["tuna"], "eff": 60.0}]})
	lay(T, "store:0", {"fish": 1, "tuna": 1, "lemons": 1})
	LiveFish.advance(T, 6.01)
	ok(T.loads.size() == 3 and T.loads.all(func(l): return l.carrier == "porter:0"), "but what lies on his way he takes: %s" % words(T))
	# 5. room is counted in spaces: stone takes two; goods set aside in the store house for a building site go along with the store's own
	T = town({"places": ["store:0", "stall:1", "site:9", "aside:9"], "hops": {"site:9>stall:1": [5.0, 5.0]}, "links": [{"from": "aside:9", "of": "store:0", "to": "site:9", "goods": ["stone"], "eff": 60.0}, {"from": "aside:9", "of": "store:0", "to": "site:9", "goods": ["wood"], "eff": 60.0},
		{"from": "store:0", "to": "stall:1", "goods": ["fish"], "eff": 60.0}]})
	lay(T, "aside:9", {"stone": 4, "wood": 2})
	lay(T, "store:0", {"fish": 9})
	LiveFish.advance(T, 6.01)
	var space := 0
	for l in T.loads:
		space += int(l.n) * Rounds.space(LiveFish.food_of(l.items[0]))
	ok(space == 12 and T.loads.size() >= 2, "twelve spaces, stone two each: %s" % words(T))
	# 6. several makers' doors on one way: the town's mule comes for a full load that no one of them has
	var maker := func(i: int, n: int) -> Dictionary: return {"house": "p%d#pottery" % i, "at": Vector2(i * 10, 0), "n": n, "own": [], "fams": 1, "to": "store:0", "eff": 60.0 + 10.0 * i, "eff_cart": INF, "hour": 7.0, "good": "pottery", "keep": 0}
	T = town({"landings": [maker.call(0, 9), maker.call(1, 9), maker.call(2, 9)], "links": [], "hops": {"land:p0#pottery>land:p1#pottery": [10.0, INF], "land:p1#pottery>land:p2#pottery": [10.0, INF]}})
	LiveFish.advance(T, 7.01)
	var by: Array = T.loads.filter(func(l): return l.carrier == "mule:town:0")
	ok(by.size() >= 2 and by.all(func(l): return is_equal_approx(l.arrive, by[0].arrive)) and LiveFish._sum(by.map(func(l): return [l.n])) == 12, "twelve pots of two potters come in one go: %s" % words(T))
	ok(float(by[-1].fetched) > 0.0 and by[-1].path.size() == by.size() + 1, "the second door is reached later: %s" % str(by[-1].path))
	LiveFish.advance(T, float(by[0].arrive) + 0.001)
	ok(T.get("returns", []).filter(func(r): return r.carrier == "mule:town:0").size() == 1 and LiveFish.balance(T).ok, "and one walk back")
	# 7. a stall is taken away while he is on his way there: its goods come home with him, the others reach theirs
	for gone in [1, 2, 3]:
		T = town()
		lay(T, "store:0", {"fish": 4, "lemons": 4, "salted_fish": 4})
		LiveFish.advance(T, 6.01)
		var home := float(T.busy["mule:town:0"])
		LiveFish.place_gone(gone)
		T.plan["links"] = []
		LiveFish.set_plan(T, T.plan)
		LiveFish.advance(T, home - 0.001)
		ok(LiveFish.held(T, "store:0") == 0 and T.loads.size() == 1 and T.loads[0].has("back") and T.get("returns", []).is_empty(), "stall %d gone: four crates ride home, nobody walks home beside them: %s %s" % [gone, words(T), str(T.get("returns"))])
		LiveFish.advance(T, home + 0.001)
		ok(LiveFish.held(T, "store:0") == 4 and LiveFish.held(T, "stall:1") == 4 and LiveFish.held(T, "stall:2") == 4 and T.loads.is_empty() and LiveFish.balance(T).ok, "stall %d gone: the others got theirs, its four crates are back: %s" % [gone, str(T.places)])
	# 8. saved in the middle of a round
	T = town()
	lay(T, "store:0", {"fish": 4, "lemons": 4, "salted_fish": 4})
	LiveFish.advance(T, 6.01)
	LiveFish.advance(T, (float(T.loads[0].arrive) + float(T.loads[1].arrive)) * 0.5)
	T = str_to_var(var_to_str(T))
	LiveFish.towns[0] = T
	LiveDay.forget()
	LiveFish.advance(T, 12.0)
	ok(T.loads.is_empty() and LiveFish.held(T, "stall:3") == 4 and LiveFish.held(T, "stall:1") == 4 and LiveFish.balance(T).ok, "saved and loaded between two stops: all comes")
	# 9. which places are looked at: near each other, or on the way
	var at := {"a": Vector2(100, 0), "b": Vector2(130, 0), "c": Vector2(300, 0), "d": Vector2(100, 200)}
	ok(str(Rounds.pairs(Vector2.ZERO, ["a", "b", "c", "d"], at)) == str([["a", "b"], ["b", "c"], ["a", "c"]]) or Rounds.pairs(Vector2.ZERO, ["a", "b", "c", "d"], at).size() == 3, "near or on the way: %s" % str(Rounds.pairs(Vector2.ZERO, ["a", "b", "c", "d"], at)))
	# 10. switched off: one place a trip
	RealCarry.cfg.rounds["on"] = false
	T = town()
	lay(T, "store:0", {"fish": 4, "lemons": 4, "salted_fish": 4})
	LiveFish.advance(T, 6.01)
	ok(T.loads.all(func(l): return not l.has("round")), "switched off: no rounds")
	RealCarry.cfg.rounds["on"] = true
	# 11. (the fresh reviewer) two workshops on one round leave what the player keeps back, two stalls together stay within their market's cap, as with two trips
	T = town({"places": ["store:0", "in:1", "in:2"], "spots": {"in:1": Vector2.ZERO, "in:2": Vector2.ZERO}, "hops": {"in:1>in:2": [5.0, 5.0]},
		"links": [1, 2].map(func(i): return {"from": "store:0", "to": "in:%d" % i, "goods": ["clay"], "eff": 60.0, "fill": 6, "keep_back": 4, "why": "workshops"})})
	lay(T, "store:0", {"clay": 12})
	LiveFish.advance(T, 6.5)
	ok(LiveFish.held_food(T, "store:0", "clay") == 4 and T.loads.size() == 2, "kept back: 4 of 12 clay stay: %d there, %s" % [LiveFish.held_food(T, "store:0", "clay"), words(T)])
	T = town({"links": [["stall:1", "fish"], ["stall:2", "lemons"], ["stall:3", "lemons"]].map(func(q): return {"from": "store:0", "to": q[0], "goods": [q[1]], "eff": 60.0, "mules": 0}),
		"caps": {"stall:2|lemons": {"market": "a", "good": "lemons", "most": 3}, "stall:3|lemons": {"market": "a", "good": "lemons", "most": 3}}})
	lay(T, "store:0", {"fish": 4, "lemons": 9})
	LiveFish.advance(T, 6.5)
	ok(LiveFish.held_food(T, "store:0", "lemons") >= 6, "a cap of 3 lemons for two stalls of one market: %s" % words(T))
	# 12. and a place that is taken away moves every number of the plan, those of the stalls on the way too
	T = town({"landings": [{"house": "p0", "at": Vector2.ZERO, "n": 4, "own": [], "to": "store:0", "eff": 60.0, "hour": 23.0, "near": [[10.0, "stall:1", INF, {}], [20.0, "stall:3", INF, {}]]}], "sellers": {"fish": ["stall:1", "stall:3"]},
		"caps": {"stall:3|fish": {"market": "", "good": "fish", "most": 9}}, "salting": {"houses": [], "sellers": {}, "may": {"stall:1": {"mule": -1}, "stall:3": {"cart": 1}}}})
	LiveFish.place_gone(1)
	ok(T.plan.landings[0].near.map(func(q): return q[1]) == ["stall:2"] and T.plan.sellers.fish == ["stall:2"] and T.plan.caps.keys() == ["stall:2|fish"] and T.plan.salting.may == {"stall:2": {"cart": 1}}, "stall 1 gone, stall 3 is stall 2 everywhere: %s" % str(T.plan.landings[0].near))
	# 13. whole days and months
	for s in 4:
		var a := days("", s)
		ok(a == days("all", s), "seed %d: looked at everywhere at every moment: the same" % s)
		ok(a == days("lost", s), "seed %d: with nothing kept from one moment to the next: the same" % s)
	for s in 2:
		var a := month("steps", s, s == 0)
		if s == 0:
			ok(twice.is_empty(), "no carrier is in two places at once: %s" % str(twice.slice(0, 3)))
			ok(trips > 0 and most_stops == 3, "rounds of up to three stops were made")
			a = month("steps", s)
		ok(a == month("go", s), "seed %d: in one go: the same month" % s)
		ok(a == month("slice", s), "seed %d: a little in each picture: the same month" % s)
	# 14. DEMO-EFFORT2 (2 Jan 2027): a hop has its own effort each way round (going down costs nothing), and keeps it when the places are named anew
	var D := LiveDay.new()
	D.hops = {"stall:1>stall:2": [30.0, 35.0, 10.0, 12.0], "stall:1>stall:3": [20.0, 20.0]}
	ok(Rounds._hop(D, "stall:1", "stall:2", "person") == 30.0 and Rounds._hop(D, "stall:2", "stall:1", "person") == 10.0, "on foot: each way round its own effort")
	ok(Rounds._hop(D, "stall:2", "stall:1", "cart") == 12.0, "a cart the other way round: its own")
	ok(Rounds._hop(D, "stall:3", "stall:1", "person") == 20.0, "a hop with one effort only (as before): the same both ways")
	var TR := {"loads": [], "plan": {"hops": {"stall:1>stall:2": [30.0, 35.0, 10.0, 12.0]}}}
	Rounds.renumber(TR, func(k: String) -> String: return "stall:9" if k == "stall:1" else k)
	ok(TR.plan.hops.get("stall:2>stall:9", []) == [10.0, 12.0, 30.0, 35.0], "named anew the other way round: the two ways change places (%s)" % str(TR.plan.hops))
	print("rounds_test: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)
