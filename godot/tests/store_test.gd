extends SceneTree
## SH1: what a store house takes in: space, ranges, goods not allowed, full loads, given workers, and that nothing is ever lost.
var n := 0
var bad := 0


func ok(yes: bool, what: String) -> void:
	n += 1
	if not yes:
		bad += 1
		print("FAIL ", what)


## Two store houses, a stall, and one maker of each good named in `make` {good: crates a day}; 60 m from the first store, 100 from the second.
func town(make := {}, more := {}) -> Dictionary:
	LiveFish.reset()
	var T := LiveFish.blank(1)
	LiveFish.towns[0] = T
	var lands := []
	for g in make:
		lands.append({"house": "h%s#%s" % [g, g], "at": Vector2.ZERO, "n": int(make[g]), "own": [], "fams": 1, "to": "store:0", "good": g, "park": "house", "row": 0.0, "eff": 60.0, "hour": 7.0, "ashore": 7.0, "keep": 0,
			"others": [["store:1", 100.0]], "far": []})
	var P := {"landings": lands, "links": [], "shoppers": [], "carriers": {"mule": 0, "cart": 0, "porter": 0}, "places": ["store:0", "store:1", "stall:2"], "fallback": {},
		"stores": {"store:0": StoreRules.in_plan({}, "", "store_house", 1), "store:1": StoreRules.in_plan({}, "", "store_house", 1)}}
	P.merge(more, true)
	LiveFish.new_day(T, 1, P)
	return T


func lay(T: Dictionary, place: String, what: Dictionary) -> void:
	for g in what:
		LiveFish._put(T, place, [[int(what[g]), 1, g]])
		T.count.start = int(T.count.start) + int(what[g])


func has(T: Dictionary, place: String, g: String) -> int:
	return LiveFish.held_food(T, place, g)


func sent(T: Dictionary, to: String) -> int:
	var k := 0
	for ld in T.loads:
		k += int(ld.n) if str(ld.to) == to else 0
	return k


## A new day with the same plan.
func again(T: Dictionary) -> void:
	var P: Dictionary = T.plan
	for L in P.landings:
		L.erase("landed")
	LiveFish.new_day(T, int(T.day) + 1, P)


func _init() -> void:
	for C in [Trades, Records, NewTime, RealCarry, LiveFish, StoreRules, Carrying]:
		C.ready()
	RealCarry.on = true
	NewTime.on = true
	RealCarry.apply()
	Salting.rule()
	settings()
	_space()
	ranges()
	never()
	loads()
	given()
	long()
	nobody_shut_out()
	print("store_test: %d checks, %d failed" % [n, bad])
	quit(1 if bad else 0)


func settings() -> void:
	var B := {}
	ok(StoreRules.space("store_house", 1) == 100 and StoreRules.space("store_house", 2) == 200, "100 and 200 spaces")
	ok(StoreRules.takes("stone") == 2 and StoreRules.takes("wood") == 1, "stone takes 2")
	for g in StoreRules.cfg.range.goods:
		var R := StoreRules.usual(g, 100)
		ok(int(R[0]) > 0 and int(R[0]) < int(R[1]) and int(R[1]) * StoreRules.takes(g) <= 60, "%s: a usual range that never fills the store alone: %s" % [g, R])
		ok(StoreRules.usual(g, 200) == [int(R[0]) * 2, int(R[1]) * 2], "level 2: twice as much")
	ok(StoreRules.set_range(B, "s", "fish", 0, 20, 100) == [20, 40], "fetch below 20")
	ok(StoreRules.set_range(B, "s", "fish", 0, 45, 100) == [45, 45], "the high number gives way")
	ok(StoreRules.set_range(B, "s", "fish", 1, 10, 100) == [10, 10], "the low number gives way")
	ok(StoreRules.set_range(B, "s", "stone", 1, 90, 100) == [24, 50], "no more stone than fits: 50")
	StoreRules.clear_range(B, "s", "fish")
	StoreRules.clear_range(B, "s", "stone")
	StoreRules.allow(B, "s", "wine", false)
	ok(not StoreRules.allowed(B, "s", "wine") and StoreRules.allowed(B, "s", "oil"), "wine is not allowed")
	StoreRules.allow(B, "s", "wine", true)
	ok(B.stores.is_empty(), "nothing set leaves nothing behind")


func _space() -> void:
	# over-full: nothing is thrown away and nothing comes in; it goes to the next store
	var T := town({"clay": 3})
	lay(T, "store:0", {"wood": 300})
	LiveFish.advance(T, 12.0)
	ok(has(T, "store:0", "wood") == 300, "what is there stays")
	ok(sent(T, "store:0") == 0 and has(T, "store:0", "clay") == 0 and has(T, "store:1", "clay") + sent(T, "store:1") == 3, "the clay went to the other store")
	# over-full and no other takes it (an older game's store): it waits until the maker has no room left, then comes in up to its first number
	T = town({"clay": 3})
	T.plan.landings[0].others = []
	lay(T, "store:0", {"wood": 300})
	LiveFish.advance(T, 12.0)
	ok(has(T, "store:0", "clay") == 0 and has(T, "land:hclay#clay", "clay") == 3, "an over-full store takes nothing while the maker has room")
	T = town({"clay": 3})
	T.plan.landings[0].others = []
	T.plan.landings[0].door_most = 3
	lay(T, "store:0", {"wood": 300})
	LiveFish.advance(T, 12.0)
	ok(has(T, "store:0", "clay") == 3, "and then it takes it, so that no works stands still for good")
	lay(T, "store:0", {"clay": 2})
	ok(StoreRules.room_at(T, "store:0", "clay") == 0 and StoreRules.room_at(T, "store:0", "wood") == 0, "up to its first number, and no more of what fills it")
	# timber never takes the place of the first crates of what the works use, though they are brought to another store today
	T = town({"wood": 60})
	T.plan.landings[0].others = []
	T.plan.stores["store:0"]["first"] = {"flour": true, "stone": true}
	lay(T, "store:0", {"tiles": 80})
	for d in 3:
		LiveFish.advance(T, 10.0 + d * 3.0)
	ok(LiveDay.of(T).used("store:0") == 91, "timber leaves 3 spaces for flour and 6 for stone (%d)" % LiveDay.of(T).used("store:0"))
	ok(StoreRules.room_at(T, "store:0", "flour") >= 3 and StoreRules.room_at(T, "store:0", "stone") >= 3 and StoreRules.room_at(T, "store:0", "wood") == 0, "and they find it")
	# both full: it waits at the maker's, and goes as soon as there is room
	T = town({"clay": 4})
	lay(T, "store:0", {"wood": 100})
	lay(T, "store:1", {"wood": 100})
	LiveFish.advance(T, 9.0)
	ok(has(T, "land:hclay#clay", "clay") == 4 and CarryNow.waiting(T).map(func(w): return w.why) == ["full"], "both full: it waits at the maker's, and says so: %s" % [CarryNow.waiting(T)])
	LiveDay.of(T).taken("store:1", LiveFish._take(T.places["store:1"], 3, "wood"))
	T.count.shipped = int(T.count.shipped) + 3
	T["next"] = 9.0
	LiveFish.advance(T, 12.0)
	ok(has(T, "store:1", "clay") == 3 and has(T, "land:hclay#clay", "clay") == 1, "and goes as soon as there is room, no more than that (%d)" % has(T, "store:1", "clay"))
	# stone counts twice
	T = town({"stone": 4})
	lay(T, "store:0", {"wood": 96})
	LiveFish.advance(T, 18.0)
	ok(has(T, "store:0", "stone") == 2 and has(T, "store:1", "stone") == 2, "4 spaces: 2 stone, the rest next door (%d, %d)" % [has(T, "store:0", "stone"), has(T, "store:1", "stone")])


func ranges() -> void:
	var T := town({"clay": 6}, {"stores": {"store:0": {"most": 100, "range": {"clay": [4, 10]}, "never": {}}}})
	T.plan.landings[0].others = []
	T.changed = true
	lay(T, "store:0", {"clay": 3})
	LiveFish.advance(T, 12.0)
	ok(has(T, "store:0", "clay") == 7, "below the low number: it is fetched, a grown-up and a child full, the last two wait (%d)" % has(T, "store:0", "clay"))
	again(T)
	LiveFish.advance(T, 12.0)
	ok(has(T, "store:0", "clay") == 10, "up to the high number, never more (%d)" % has(T, "store:0", "clay"))
	ok(StoreRules.room(T, LiveDay.of(T), "store:0", "clay") <= 1, "then it is enough")
	T.rest = {"store:0|clay": true}
	LiveFish._take(T.places["store:0"], 4, "clay")
	LiveDay.touched(T, "store:0")
	ok(StoreRules.room(T, LiveDay.of(T), "store:0", "clay") == 0, "between the two nobody sets out")
	ok(StoreRules.room(T, LiveDay.of(T), "store:0", "clay", true) > 0, "but for a maker who would have to stop there is room")
	LiveFish._take(T.places["store:0"], 3, "clay")
	LiveDay.touched(T, "store:0")
	ok(StoreRules.room(T, LiveDay.of(T), "store:0", "clay") > 0, "below the low number again: fetched again")


func never() -> void:
	var T := town({"clay": 3}, {"stores": {"store:0": {"most": 100, "range": {}, "never": {"clay": true}}, "store:1": {"most": 100, "range": {}, "never": {}}}})
	lay(T, "store:0", {"clay": 5})
	LiveFish.advance(T, 12.0)
	ok(has(T, "store:0", "clay") == 5 and has(T, "store:1", "clay") == 3, "not allowed: not brought, what is there stays")


func loads() -> void:
	# 2 crates and the store has some: they wait for a third, and no child carries one alone
	var T := town({"oil": 2})
	lay(T, "store:0", {"oil": 1})
	LiveFish.advance(T, 17.9)
	ok(has(T, "store:0", "oil") == 1 and has(T, "land:hoil#oil", "oil") == 2, "two crates wait for a full load, at last call too")
	again(T)
	LiveFish.advance(T, 12.0)
	ok(has(T, "store:0", "oil") == 1 + 4, "the next day 4 are there: three and one go (%d)" % has(T, "store:0", "oil"))
	# the store has none: they go
	T = town({"oil": 2})
	LiveFish.advance(T, 12.0)
	ok(has(T, "store:0", "oil") == 2, "the store has none: two go")
	# spoils this night
	T = town({})
	T.plan.landings = [{"house": "b", "at": Vector2.ZERO, "n": 0, "own": [], "fams": 1, "to": "store:0", "good": "fish", "park": "anchor", "row": 0.0, "eff": 60.0, "hour": 9.0, "ashore": 9.0, "others": [], "far": []}]
	LiveFish._put(T, "store:0", [[5, 1]])
	LiveFish._put(T, "land:b", [[1, 1]])
	LiveFish.new_day(T, 2, T.plan)
	LiveFish.advance(T, 12.0)
	ok(has(T, "store:0", "fish") == 6, "a fish that would spoil this night goes by itself (%d)" % has(T, "store:0", "fish"))
	# a maker who would have to stop
	T = town({"oil": 2})
	T.plan.landings[0].door_most = 3
	lay(T, "store:0", {"oil": 1})
	LiveFish.advance(T, 12.0)
	ok(has(T, "store:0", "oil") == 3, "no room for tomorrow's: they go")
	# never for stalls
	T = town({}, {"carriers": {"mule": 0, "cart": 0, "porter": 1}, "links": [{"from": "store:0", "to": "stall:2", "goods": ["oil"], "eff": 30.0, "cart": false, "mules": 0}]})
	lay(T, "store:0", {"oil": 1})
	lay(T, "stall:2", {"oil": 3})
	LiveFish.advance(T, 12.0)
	ok(has(T, "stall:2", "oil") == 4, "one crate goes to a stall")


func given() -> void:
	var T := town({}, {"links": [{"from": "store:0", "to": "stall:2", "goods": ["oil"], "eff": 30.0, "cart": true, "mules": 0, "given": {"porter": 1, "cart": 1}}, {"from": "store:1", "to": "stall:2", "goods": ["oil"], "eff": 30.0, "cart": true, "mules": 0}]})
	lay(T, "store:0", {"oil": 3})
	lay(T, "store:1", {"oil": 3})
	LiveFish.advance(T, 7.0)
	ok(has(T, "store:0", "oil") == 0 and has(T, "store:1", "oil") == 3, "who is given to the first store works only for it")
	ok(T.busy.keys().all(func(k): return str(k).contains(":store:0:")), "by his own name: %s" % [T.busy.keys()])
	LiveFish.place_gone(0, 1, {})
	ok(not T.busy.keys().any(func(k): return str(k).contains(":store:0:")), "and goes with it")
	var B := {}
	for k in ["porter", "cart"]:
		ok(Carrying.lock(B, k, "s:1,1", 1, 2) == 1 and Carrying.lock(B, k, "s:2,2", 1, 2) == 1 and Carrying.lock(B, k, "s:2,2", 1, 2) == 1, "%s: no more than there are" % k)


## One store house, eight makers, nobody takes anything away: the space is shared: every good reaches its low number, and the makers with most to bring do not fill it alone.
func nobody_shut_out() -> void:
	var T := town({"wood": 40, "stone": 20, "tiles": 6, "clay": 6, "fibre": 6, "flour": 3, "oil": 3})
	for L in T.plan.landings:
		L.others = []
		StoreRules.comes(T.plan, "store:0", L.good)
	T.changed = true
	for d in 12:
		LiveFish.advance(T, 23.9)
		again(T)
	for L in T.plan.landings:
		ok(has(T, "store:0", L.good) >= int(StoreRules.usual(L.good, 100)[0]), "%s has its place: %d" % [L.good, has(T, "store:0", L.good)])
	ok(LiveDay.of(T).used("store:0") in range(95, 101), "and the store is full: %d" % LiveDay.of(T).used("store:0"))


## Thirty days, everything made and carried: no crate is lost, no store above its space or a high number.
func long() -> void:
	seed(7)
	var make := {"clay": 4, "wood": 9, "stone": 5, "oil": 2, "fibre": 6}
	var T := town(make, {"carriers": {"mule": 1, "cart": 0, "porter": 2}})
	for L in T.plan.landings:
		L.door_most = int(L.n) * 3
		L.stock = true
	var most := {}
	for d in 30:
		for h in 48:
			LiveFish.advance(T, h * 0.5)
			for k in ["store:0", "store:1"]:
				var used := LiveDay.of(T).used(k)
				ok(used <= 100, "day %d: %s holds %d" % [d, k, used]) if used > 100 else null
				for g in make:
					most[g] = maxi(int(most.get(g, 0)), has(T, k, g))
			if h % 16 == 0:                                      # somebody builds
				for k in ["store:0", "store:1"]:
					var g: String = make.keys()[randi() % make.size()]
					T.count.shipped = int(T.count.shipped) + LiveFish._sum(LiveFish._take(T.places.get(k, []), randi_range(0, 8), g))
					LiveDay.touched(T, k)
		again(T)
	for g in make:
		ok(int(most[g]) <= int(StoreRules.usual(g, 100)[1]) and int(most[g]) > int(StoreRules.usual(g, 100)[0]), "%s: never above its high number, and it was filled (%d)" % [g, most[g]])
	ok(LiveFish.balance(T).ok, "nothing is lost: %s" % LiveFish.balance(T))
