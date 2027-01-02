extends SceneTree
## DEMO-STORE (3 Jan 2027, Adam): store houses in four sizes. Small and Medium = a store yard with no building: its space follows its area, and it takes only goods that may lie outside
## ("not Cheese or fish, but stone and wood ok"). Normal = the store house placed alone, as before. Large = a store house on a plot: its building for any good, its yard for outside goods only.
## Goods are real crates: none is lost or doubled. Numbers: data/store_house.json (outside, yard).
var n := 0
var bad := 0


func ok(yes: bool, what: String) -> void:
	n += 1
	if not yes:
		bad += 1
		print("FAIL ", what)


func yard_sv(area: float) -> Dictionary:
	return {"kind": "store_yard", "at": Vector2.ZERO, "level": 1, "own_plot": {"area": area}}


func large_sv(area: float) -> Dictionary:
	return {"kind": "store_house", "at": Vector2.ZERO, "level": 1, "own_plot": {"area": area}}


## store:0 = the store given (nearest, 60 m), store:1 = a Normal store house (100 m); one maker of each good in `make` {good: crates a day}.
func town(first: Dictionary, make := {}, second := true) -> Dictionary:
	LiveFish.reset()
	var T := LiveFish.blank(1)
	LiveFish.towns[0] = T
	var lands := []
	for g in make:
		lands.append({"house": "h%s#%s" % [g, g], "at": Vector2.ZERO, "n": int(make[g]), "own": [], "fams": 1, "to": "store:0", "good": g, "park": "house", "row": 0.0, "eff": 60.0, "hour": 7.0, "ashore": 7.0, "keep": 0,
			"others": [["store:1", 100.0]] if second else [], "far": [], "door_most": int(make[g]) * 3})
	var S := {"store:0": StoreRules.in_plan({}, "", str(first.kind), 1, first)}
	if second:
		S["store:1"] = StoreRules.in_plan({}, "", "store_house", 1)
	var P := {"landings": lands, "links": [], "shoppers": [], "carriers": {"mule": 0, "cart": 0, "porter": 0}, "places": S.keys() + ["stall:2"], "fallback": {}, "stores": S}
	LiveFish.new_day(T, 1, P)
	return T


func lay(T: Dictionary, place: String, what: Dictionary) -> void:
	for g in what:
		LiveFish._put(T, place, [[int(what[g]), 1, g]])
		T.count.start = int(T.count.start) + int(what[g])


func has(T: Dictionary, place: String, g: String) -> int:
	return LiveFish.held_food(T, place, g)


func again(T: Dictionary) -> void:
	for L in T.plan.landings:
		L.erase("landed")
	LiveFish.new_day(T, int(T.day) + 1, T.plan)


func _init() -> void:
	for C in [Trades, Records, NewTime, RealCarry, LiveFish, StoreRules, Carrying]:
		C.ready()
	RealCarry.on = true
	NewTime.on = true
	RealCarry.apply()
	Salting.rule()
	goods()
	sizes()
	plans()
	yard_only()
	yard_and_house()
	large()
	long()
	print("store_yard_test: %d checks, %d failed" % [n, bad])
	quit(1 if bad else 0)


## Adam's rule, as decided: these six may lie outside, nothing else.
func goods() -> void:
	var out := ["stone", "wood", "tiles", "clay", "fuel", "pottery"]
	for g in StoreRules.cfg.range.goods:
		ok(StoreRules.outside(g) == out.has(g), "%s: %s" % [g, "outside" if out.has(g) else "needs a roof"])
	for g in ["cheese", "fish", "salted_fish", "lime", "fibre", "flour", "grain", "salt", "bread", "lemons", "vegetables", "wine", "oil"]:
		ok(not StoreRules.kind_takes("store_yard", g) and StoreRules.kind_takes("store_house", g) and StoreRules.kind_takes("dockhouse", g), "%s never in a yard, always in a store house" % g)
	ok(StoreRules.kind_takes("store_yard", "stone") and StoreRules.kind_takes("store_yard", "wood"), "stone and timber in a yard")
	ok(Trades.cfg.stores.has("store_yard") and StoreRules.is_kind("store_yard"), "a yard is a store")


func sizes() -> void:
	ok(StoreRules.yard_space("store_yard", 10.0) == 6, "the smallest yard: 6 spaces (%d)" % StoreRules.yard_space("store_yard", 10.0))
	ok(StoreRules.yard_space("store_yard", 80.0) == 24 and StoreRules.size_of("store_yard", 80.0) == "small", "80 m2: 24 spaces, Small")
	ok(StoreRules.yard_space("store_yard", 200.0) == 60 and StoreRules.size_of("store_yard", 200.0) == "medium", "200 m2: 60 spaces, Medium")
	ok(StoreRules.yard_space("store_yard", 900.0) == 100, "never more than 100")
	ok(StoreRules.yard_space("store_house", 0.0) == 0 and StoreRules.size_of("store_house", 0.0) == "normal", "Normal: no yard")
	ok(StoreRules.yard_space("store_house", 60.0) == 0 and StoreRules.yard_space("store_house", 160.0) == 30 and StoreRules.yard_space("store_house", 900.0) == 100, "Large: 0.3 a m2 over 60 m2, at most 100")
	ok(StoreRules.size_of("store_house", 160.0) == "large", "a store house on a plot is Large")
	ok(StoreRules.space_of(yard_sv(200.0)) == 60 and StoreRules.inside_of(yard_sv(200.0)) == 0, "a yard: all its space outside")
	ok(StoreRules.space_of(large_sv(160.0)) == 130 and StoreRules.inside_of(large_sv(160.0)) == 100 and StoreRules.yard_of(large_sv(160.0)) == 30, "Large: 100 under its roof and 30 outside")
	var alone := {"kind": "store_house", "at": Vector2.ZERO, "level": 2}
	ok(StoreRules.space_of(alone) == 200 and StoreRules.yard_of(alone) == 0, "Normal, level 2: 200 as before")
	ok(StoreRules.space_of({"kind": "dockhouse", "at": Vector2.ZERO, "level": 1}) == 100, "a dockhouse as before")


func plans() -> void:
	var Y := StoreRules.in_plan({}, "", "store_yard", 1, yard_sv(80.0))
	ok(int(Y.most) == 24 and int(Y.inside) == 0, "a yard's plan: 24 spaces, none under a roof")
	ok(StoreRules.barred(Y, "fish") and StoreRules.barred(Y, "cheese") and not StoreRules.barred(Y, "stone"), "it bars fish and cheese, not stone")
	ok(StoreRules.fits(Y, {}, "y", "fish", 0, 0) == 0 and StoreRules.fits(Y, {}, "y", "wood", 0, 0) > 0, "fish fits nowhere there, timber does")
	var L := StoreRules.in_plan({}, "", "store_house", 1, large_sv(160.0))
	ok(int(L.most) == 130 and int(L.inside) == 100, "Large's plan: 130 spaces, 100 under its roof")
	ok(StoreRules.fits(L, {}, "l", "oil", 0, 100, Vector2i.ZERO, true, 100) == 0, "the roof full of oil: no more oil, though the yard is free")
	ok(StoreRules.fits(L, {}, "l", "wood", 0, 100, Vector2i.ZERO, true, 100) > 0, "but timber goes into the yard")
	ok(not StoreRules.in_plan({}, "", "store_house", 1).has("inside"), "Normal: as before")
	# the store chosen: never a yard for what needs a roof while another store may take it
	var P := {"stores": {"store:0": Y, "store:1": StoreRules.in_plan({}, "", "store_house", 1)}}
	var full := {"store:0": {"": 24}, "store:1": {"": 100}}
	ok(StoreRules.choose({}, P, full, [["store:0", 60.0], ["store:1", 100.0]], "fish")[0] == "store:1", "both full: fish is meant for the store house, not the yard")
	ok(StoreRules.choose({}, P, {}, [["store:0", 60.0], ["store:1", 100.0]], "stone")[0] == "store:0", "stone goes to the nearer yard")


## Only a yard: the fish waits at the maker's door and never goes in; the stone does.
func yard_only() -> void:
	var T := town(yard_sv(80.0), {"fish": 4, "stone": 3}, false)
	LiveFish.advance(T, 12.0)
	ok(has(T, "store:0", "fish") == 0, "no fish in the yard")
	ok(has(T, "store:0", "stone") == 3, "the stone is in the yard (%d)" % has(T, "store:0", "stone"))
	ok(LiveFish.balance(T).ok, "nothing lost or doubled: %s" % LiveFish.balance(T))


## A yard nearer than a store house: stone to the yard, fish and cheese past it to the store house.
func yard_and_house() -> void:
	var T := town(yard_sv(80.0), {"fish": 4, "cheese": 2, "stone": 3})
	for L in T.plan.landings:
		if not StoreRules.outside(str(L.good)):
			L.to = "store:1"                                    # (as the plan sends it: StoreRules.choose)
			L.others = []
	LiveFish.advance(T, 12.0)
	ok(has(T, "store:0", "fish") + has(T, "store:0", "cheese") == 0, "no fish or cheese in the yard")
	ok(has(T, "store:1", "fish") + has(T, "store:1", "cheese") > 0, "they went to the store house")
	ok(has(T, "store:0", "stone") == 3, "stone in the yard")
	ok(LiveFish.balance(T).ok, "nothing lost or doubled: %s" % LiveFish.balance(T))


## Large: oil fills only its roof; timber still finds the yard.
func large() -> void:
	var T := town(large_sv(160.0), {"oil": 6, "wood": 6}, false)
	lay(T, "store:0", {"wine": 100})
	LiveFish.advance(T, 12.0)
	ok(has(T, "store:0", "oil") == 0, "the roof is full: no oil (%d)" % has(T, "store:0", "oil"))
	ok(has(T, "store:0", "wood") > 0, "timber in the yard (%d)" % has(T, "store:0", "wood"))
	ok(LiveDay.of(T).used("store:0") <= 130, "never more than its space")
	ok(LiveFish.balance(T).ok, "nothing lost or doubled: %s" % LiveFish.balance(T))


## A month with a yard and a store house: the yard never holds what needs a roof, nothing is lost.
func long() -> void:
	seed(11)
	var make := {"clay": 4, "wood": 9, "stone": 5, "fish": 3, "fibre": 4}
	var T := town(yard_sv(120.0), make)
	T.plan.carriers = {"mule": 1, "cart": 0, "porter": 2}
	for L in T.plan.landings:
		L.stock = true
		if not StoreRules.outside(str(L.good)):
			L.to = "store:1"
			L.others = []
	var wrong := 0
	for d in 20:
		for h in 48:
			LiveFish.advance(T, h * 0.5)
			for g in make:
				if not StoreRules.outside(g):
					wrong += has(T, "store:0", g)
			ok(LiveDay.of(T).used("store:0") <= 36, "day %d: the yard holds %d" % [d, LiveDay.of(T).used("store:0")]) if LiveDay.of(T).used("store:0") > 36 else null
			if h % 16 == 0:
				for k in ["store:0", "store:1"]:
					var g: String = make.keys()[randi() % make.size()]
					T.count.shipped = int(T.count.shipped) + LiveFish._sum(LiveFish._take(T.places.get(k, []), randi_range(0, 6), g))
					LiveDay.touched(T, k)
		again(T)
	ok(wrong == 0, "the yard never held fish or fibre (%d)" % wrong)
	ok(has(T, "store:0", "stone") + has(T, "store:0", "wood") + has(T, "store:0", "clay") > 0, "and it was used")
	ok(LiveFish.balance(T).ok, "nothing lost or doubled: %s" % LiveFish.balance(T))
