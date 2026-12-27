extends SceneTree
## O5 (28 Dec 2026): what became of every crate of the foods carried live, day by day, and how the records take it: for each food and each day
## kept from before + made + brought = eaten at home + bought + salted + sent away + spoiled + what is still there, to the last crate.
##   godot --headless --path godot -s tests/spoiled_test.gd

var checks := 0
var fails := 0


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("FAIL: ", what)


## Two makers of fish (one gives salt fish works a share), one of lemons, a boat's load of anchovies and salted fish out of the stock; far more than eight families eat.
func plan(more := 0) -> Dictionary:
	var shoppers := []
	for i in 8:
		shoppers.append({"fam": "h%d/0" % i, "stall": "stall:1", "eff": 60.0 + 10.0 * i, "options": [{"stall": "stall:1", "eff": 60.0 + 10.0 * i, "good": "fish"}, {"stall": "stall:2", "eff": 90.0, "good": "lemons"}]})
	return {
		"landings": [
			{"house": "f1", "at": Vector2(0, 0), "n": 9 + more, "own": ["f1/0"], "to": "store:0", "eff": 120.0, "hour": 9.0, "salted": 6},
			{"house": "f2", "at": Vector2(5, 0), "n": 7, "own": ["f2/0", "f2/1"], "to": "stall:1", "eff": 160.0, "hour": 10.0},
			{"house": "g1#lemons", "good": "lemons", "at": Vector2(9, 0), "n": 6, "own": ["g1/0"], "to": "stall:2", "eff": 80.0, "hour": 9.5},
			{"house": "boat:0>store:0#anchovies", "good": "anchovies", "at": Vector2(20, 0), "n": 5, "own": [], "to": "store:0", "eff": 100.0, "hour": 11.0, "crew": "porters"},
			{"house": "stock:0#salted_fish", "good": "salted_fish", "at": Vector2(30, 0), "n": 2, "own": [], "to": "store:0", "eff": 0.0, "hour": 8.0, "there": true}],
		"links": [{"from": "store:0", "to": "stall:1", "eff": 200.0, "cart": false, "goods": ["fish"]}],
		"shoppers": shoppers,
		"carriers": {"mule": 1, "cart": 0, "porter": 4},
		"places": ["store:0", "stall:1", "stall:2"],
	}


func _init() -> void:
	Trades.ready()
	Records.ready()
	NewTime.ready()
	RealCarry.ready()
	GameUI.ready()
	Records.on = true
	for how in ["real carrying", "new time", "old time"]:
		RealCarry.on = how == "real carrying"
		NewTime.on = how != "old time"
		if RealCarry.on:
			RealCarry.apply()
		_play(how)
	_middle()
	_by_the_sum()
	print("Spoiled food tests: %d checks, %d failed" % [checks, fails])
	quit(1 if fails else 0)


func _play(how: String) -> void:
	Records.reset()
	LiveFish.reset()
	var T := LiveFish.blank(0)
	LiveFish.towns[0] = T
	var made := {}
	var spoiled := 0
	var sent := 0
	var worst := ""
	for d in range(1, 31):
		Records.today = d
		LiveFish.new_day(T, d, plan(d % 4))
		for k in 48:
			LiveFish.advance(T, (6.0 if RealCarry.on else 0.0) + 0.5 * float(k + 1))
			if d == 11 and k == 20:                                 # a save in the middle of the day
				var kept := LiveFish.to_save()
				LiveFish.from_save(str_to_var(var_to_str(kept)))
				T = LiveFish.towns[0]
			if d == 17 and k == 24:                                 # the lemon stall is taken away: what lay in it is lost
				LiveFish.place_gone(2)
		if d % 5 == 0:
			sent += LiveFish.ship_food(T, "fish", 3)
		LiveFish.new_day(T, d + 1, {})                              # (the end of the day: what is too old spoils)
		T.day = d
		Records.close(0, d, {}, 0, {"goods": {"fish": {"caught": 99, "sold": 90, "left": 9}, "shellfish": {"caught": 8, "own": 2, "no_stall": 6}}})
		var e: Dictionary = Records.days[0][-1]
		e.goods.fish["wanted"] = 12
		e.goods.fish["got"] = 10
		Records.live_day(e, LiveFish.close_day(T))
		var odd := Records.fault(e)
		if odd != "":
			worst = odd
		for g in e.live:
			var by: Dictionary = e.goods[g].by
			made[g] = int(made.get(g, 0)) + int(by.get("made", 0))
			spoiled += int(by.get("spoiled", 0))
			if d > 1 and Records.days[0][-2].goods.has(g):
				ok(int(by.get("kept_in", 0)) == int((Records.days[0][-2].goods[g].by as Dictionary).get("kept_out", 0)), "%s, day %d: what was left of %s is what the next day starts with" % [how, d, g])
	ok(worst == "", "%s: every food adds up on every day%s" % [how, ": " + worst if worst != "" else ""])
	var e2: Dictionary = Records.days[0][-1]
	ok(int(e2.goods.fish.by.made) == 25 + 2, "%s: fish made = 11 and 7 to carry, 3 for their own families, 6 to salt: %d" % [how, int(e2.goods.fish.by.made)])
	ok(int(e2.goods.fish.by.eaten) == 3 and int(e2.goods.fish.by.salting) == 6, "%s: eaten at home 3, salted 6" % how)
	ok(int(e2.goods.anchovies.by.get("route_in", 0)) == 5 and not (e2.goods.anchovies.by as Dictionary).has("made"), "%s: what the boat brought was brought, not made" % how)
	ok(int(e2.goods.fish.by.get("spoiled", 0)) > 0, "%s: fish spoiled: %s" % [how, str(e2.goods.fish.by)])
	ok(spoiled > 0 and spoiled == _spoiled(T), "%s: the records' %d spoiled crates are the live count's %d" % [how, spoiled, _spoiled(T)])
	ok(LiveFish.balance(T).ok, "%s: the live count itself still adds up" % how)
	ok(int(e2.goods.shellfish.by.get("spoiled", 0)) == 6 and not e2.live.has("shellfish"), "%s: a food nobody carries keeps the sum's numbers" % how)
	ok(not e2.goods.has("salted_fish"), "%s: salted fish is in the stock and has its notes there" % how)
	ok(int(e2.goods.fish.wanted) == 12 and int(e2.goods.fish.got) == 10 and int(e2.goods.anchovies.wanted) == 12, "%s: how many families wanted food stays" % how)
	ok(int(Records.series([0], "food", "spoiled", 1).values[0]) == int(Records.series([0], "food", "lost", 1).values[0]), "%s: all food: the spoiled of every food together" % how)


## All that spoiled by the live count, food by food, without salted fish (the records take that from the stock).
func _spoiled(T: Dictionary) -> int:
	var n := 0
	for g in T.spoiled_food:
		n += int(T.spoiled_food[g])
	ok(n == int(T.count.spoiled), "food by food it is as much as in all")
	return n - int(T.spoiled_food.get("salted_fish", 0))


## A town saved before O5: the count begins in the middle of a day. That day keeps the sum's numbers and shows what spoiled.
func _middle() -> void:
	Records.reset()
	var T := LiveFish.blank(3)
	T.erase("had")
	T.places = {"stall:1": [[4, 1], [2, 3]]}
	LiveFish.new_day(T, 4, {})
	Records.today = 4
	Records.close(0, 4, {}, 0, {"goods": {"fish": {"caught": 12, "own": 2, "sold": 10}}})
	var e: Dictionary = Records.days[0][-1]
	Records.live_day(e, LiveFish.close_day(T))
	ok(int(e.goods.fish.by.spoiled) == 4 and int(e.goods.fish.by.bought) == 10 and Records.fault(e) == "", "a town saved before: its first night shows what spoiled: %s %s" % [str(e.goods.fish.by), Records.fault(e)])
	LiveFish.new_day(T, 5, {})
	Records.close(0, 5, {}, 0, {"goods": {"fish": {"caught": 12, "own": 2, "sold": 10}}})
	Records.live_day(Records.days[0][-1], LiveFish.close_day(T))
	ok(int(Records.days[0][-1].goods.fish.made) == 0 and int(Records.days[0][-1].goods.fish.by.kept_in) == 2, "and from the next day on all of it is the live count's")


## What a house sells at its own door, and what nobody can carry away, is in the records too.
func _by_the_sum() -> void:
	Records.reset()
	var T := LiveFish.blank(1)
	LiveFish.new_day(T, 1, plan())
	LiveFish.advance(T, 30.0)
	LiveFish.new_day(T, 2, {})
	var had: int = int(T.told.fish.made)
	Records.today = 1
	Records.close(0, 1, {}, 0, {"goods": {"fish": {"caught": 50}}})
	var e: Dictionary = Records.days[0][-1]
	Records.live_day(e, LiveFish.close_day(T), {"doors": [{"door": "f1", "good": "fish", "stock": 4, "sold": 3}],
		"trips": [{"id": "f1", "good": "fish", "n": 9}, {"id": "new", "good": "fish", "n": 5}],
		"makers": [{"id": "f1", "good": "fish", "n": 1, "made": 13}, {"id": "far", "good": "fish", "n": 2, "made": 10}, {"id": "new", "good": "fish", "n": 1, "made": 5}],
		"why": [{"id": "far", "good": "fish", "reason": "out_of_reach", "n": 2, "left": 10}]})
	var by: Dictionary = e.goods.fish.by
	ok(int(by.made) == had + 4 + 12 and int(by.spoiled) == 1 + 10 and int(by.eaten) == 3 + 2, "sold at the door and left at the house: %s" % str(by))
	ok(Records.fault(e) == "", "and it still adds up: " + Records.fault(e))
