extends SceneTree
## A3: a plain game played through by sums, to check coin stays tight (data/coin.json).
## Run from the repo root:   godot --headless --path godot -s tests/coin_tuning_test.gd
##
## The player here is plain and greedy: buys the next building on the list the moment it can
## be paid for (well, fish stall, wood store, shrine, store house, chapel), has one quarry
## family from the second rent day, and families arrive at the game's own pace. Each rent day
## prints one line. Also checks the other A3 rules: food is fish only, the chapel serves
## established families, things that need stone.

const C := preload("res://scripts/coin.gd")
const H := preload("res://scripts/households.gd")
const T := preload("res://scripts/trades.gd")
const P := preload("res://scripts/play.gd")
var fails := 0
var checks := 0


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("FAIL: ", what)


func lane(x0: float, x1: float) -> Dictionary:
	var pts := []
	var ys := []
	for i in int(absf(x1 - x0)) + 1:
		pts.append(Vector2(x0 + i, 0.0))
		ys.append(0.0)
	return {"pts": pts, "ys": ys}


## The families of the plain game: `n` of them, with what `own` (kinds placed) gives them.
func fams(n: int, own: Array, levels: Array) -> Array:
	var out := []
	for i in n:
		var have := {"water": own.has("fountain"), "food": own.has("fish_stall"), "fuel": own.has("wood_store"),
			"faith": own.has("shrine") or own.has("chapel"), "chapel": own.has("chapel"), "market": own.has("fish_stall"), "church": own.has("church") or own.has("church_rustic"),
			"food2": own.has("fish_stall") and own.has("shellfish_stall")}
		var L: Dictionary = H.cfg.levels[str(levels[i])]
		var needs := {}
		var met := 0
		for need in L.needs:
			needs[need] = {"met": bool(have.get(need, false))}
			met += 1 if bool(have.get(need, false)) else 0
		var wealth := float(met) / float(L.needs.size())
		if wealth >= float(H.cfg.move_up_at) and H.cfg.levels.has(str(int(levels[i]) + 1)):
			levels[i] = int(levels[i]) + 1                     # moves up for the next day
		out.append({"house": "h%d" % i, "floor": 0, "band": H.band_of(wealth), "needs": needs, "wealth": wealth})
	return out


func _init() -> void:
	C.ready()
	H.ready()
	T.ready()
	P.ready()
	var hh = H.new()

	# (a) food is fish only: with the trades' supply a market stall in reach feeds nobody
	var town := {"lanes": [lane(0, 200)], "houses": [{"id": "a", "at": Vector2(20, 4), "y": 0.0, "home_floors": 1, "function": "home"}],
		"services": [{"kind": "market_stall", "at": Vector2(22, -3), "y": 0.0}]}
	var w: Dictionary = T.work(town, hh)
	town["supply"] = {"food": w.fed}
	var ev: Array = hh.evaluate(town)
	ok(not bool(ev[0].needs.food.met), "in the game a market stall in reach is not food")

	# (b) the chapel can be placed and serves established families' faith
	ok(H.cfg.services.has("chapel") and (P.cfg.services as Array).has("chapel"), "the chapel is a placeable thing in the game")
	ok((H.cfg.needs.chapel.from as Array).has("chapel") and (H.cfg.needs.faith.from as Array).has("chapel"), "a chapel meets faith at both levels")
	ok(H.place_check("chapel", Vector2(5, 5), [], []).ok, "a chapel needs no spring")
	# things that need stone
	C.reset()
	T.reset()
	T.stock = {}                                              # (START1: a new game now has 8 stone; here there is none)
	C.purse = 1000
	ok(C.cost_stone("chapel") > 0 and C.cannot_afford("chapel") != "", "a chapel cannot be bought without stone")
	T.stock["stone"] = C.cost_stone("chapel")
	ok(C.cannot_afford("chapel") == "" and C.pay("chapel") and int(T.stock.stone) == 0, "with the stone it can, and the stone is used up")
	ok(C.upkeep(["fountain", "chapel"]) == int(C.cfg.upkeep.fountain) + int(C.cfg.upkeep.chapel), "upkeep adds up over the placed things")
	C.reset()
	C.purse = 1
	C.kept = ["chapel"]
	C.rent_day([])
	ok(C.purse == 0, "upkeep never takes the purse below nothing")

	# (c) the plain game
	C.reset()
	T.reset()
	ok(C.cannot_afford("fountain") == "", "the first well can be paid for from the starting purse")
	var order := ["fountain", "fish_stall", "wood_store", "shrine", "shellfish_stall", "store_house", "chapel"]   # G7: a second food before the chapel
	var own := []
	var n := 0
	var levels := []
	var top := 0
	var at_goal := {}
	var day_goal3 := -1
	var first_day := 0
	var per_day := float(C.cfg.rent.every_seconds) / float(P.cfg.arrivals.seconds)   # families a rent day at the plain pace
	var due := 0.0
	var day := 0
	var after := int(C.cfg.tuning.days_after)                # F2: the game goes on past the third goal, with nothing left to buy
	var purse_goal3 := 0
	var most_day := 0
	while day < 60 and (day_goal3 < 0 or day < day_goal3 + after):
		day += 1
		# buy what can be bought
		while own.size() < order.size() and C.cannot_afford(order[own.size()]) == "":
			C.pay(order[own.size()])
			own.append(order[own.size()])
		if day == 1:
			first_day = own.size()
		# families arrive at the game's pace for how well those here are served
		var f := fams(n, own, levels)
		var wealth := 0.0
		for fam in f:
			wealth += fam.wealth
		wealth = wealth / n if n > 0 else 0.0
		var rate := 1.0 if n < int(P.cfg.arrivals.first_families) else lerpf(float(P.cfg.arrivals.rate_no_needs), float(P.cfg.arrivals.rate_all_needs), wealth)
		due += per_day * rate
		while due >= 1.0 and n < 30:
			due -= 1.0
			n += 1
			levels.append(1)
		f = fams(n, own, levels)
		var before := C.goal
		C.check_goals(f)
		for g in range(before, C.goal):
			at_goal[g] = C.purse
			if g == 2:
				day_goal3 = day
				purse_goal3 = C.purse
		# the day ends: rent in, upkeep out, stone cut
		C.kept = own
		var was := C.purse
		C.rent_day(f)
		if day_goal3 > 0 and day > day_goal3:
			most_day = maxi(most_day, C.purse - was)
		if day >= 2:
			T.day({"made": {"stone": int(T.cfg.trades.quarry.yield)}, "stores": [1] if own.has("store_house") else []})
		if day_goal3 < 0 or day == day_goal3:
			top = maxi(top, C.purse)
		print("  day %2d: %2d families, rent %2d, upkeep %2d, purse %3d, stone %d, owns %d of %d, goal %d" % [day, n, C.last_rent, C.last_upkeep, C.purse, int(T.stock.get("stone", 0)), own.size(), order.size(), C.goal + 1])
	print("Coin at the goals: ", at_goal, "; third goal on rent day ", day_goal3, "; most coin held ", top)
	ok(day_goal3 > 0, "the plain game reaches the third goal")
	ok(first_day < 3, "the starting purse does not buy well, fish stall and wood store at once (%d bought on the first day)" % first_day)
	ok(own.size() >= 4, "the four basic buildings could be bought by then (%d of %d on the list)" % [own.size(), order.size()])
	var dearest := 0
	for k in order:
		dearest = maxi(dearest, C.cost(k))
	ok(int(at_goal.get(2, 9999)) <= dearest, "coin is not piling up at the third goal: %d in the purse, the dearest building costs %d" % [int(at_goal.get(2, 9999)), dearest])
	ok(top <= dearest + int(C.cfg.goals[1].reward), "at no point before it was there more than one dear building's worth and a reward (%d)" % top)
	# F2: past the third goal coin must stay tight: saving for the dearest building takes days
	var slow_days := int(C.cfg.tuning.dear_building_days)
	print("After the third goal: %d coin then, %d coin %d rent days later; the best day brought %d" % [purse_goal3, C.purse, after, most_day])
	ok(most_day * slow_days <= dearest, "past the third goal the best day brings %d coin: the dearest building (%d) takes at least %d rent days to save for" % [most_day, dearest, slow_days])
	ok(C.purse - purse_goal3 <= dearest * after / slow_days, "coin is not piling up after the third goal (%d more in %d days)" % [C.purse - purse_goal3, after])
	ok(C.upkeep_town(0) == 0 and C.upkeep_town(40) > C.upkeep_town(20) * 2 - 1, "a bigger town costs more to run, and a crowded one more again")
	ok(is_equal_approx(C.hour(0.0), float(C.cfg.day.dawn_hour)) and is_equal_approx(C.hour(float(C.cfg.day.night_from)), float(C.cfg.day.dusk_hour)), "the day runs from dawn to dusk")
	ok(C.hour(0.5 * (1.0 + float(C.cfg.day.night_from))) < float(C.cfg.day.dawn_hour) or C.hour(0.5 * (1.0 + float(C.cfg.day.night_from))) > float(C.cfg.day.dusk_hour), "and then a short night")
	ok(absf(C.hour(0.9999) - float(C.cfg.day.dawn_hour)) < 0.1, "which ends at dawn, so the sun does not jump at rent day")
	ok(float(C.cfg.rent.every_seconds) >= 180.0 and float(C.cfg.rent.every_seconds) <= 240.0, "a day lasts three to four minutes (%d s)" % int(C.cfg.rent.every_seconds))
	print("Coin tuning tests: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)
