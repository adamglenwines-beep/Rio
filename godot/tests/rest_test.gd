extends SceneTree
## O8, O9 (28 Dec 2026): what keeps, what spoils, and makers that rest while their town holds enough.
##   godot --headless --path godot -s tests/rest_test.gd

var checks := 0
var fails := 0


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


func house(id: String, x: float, function := "home", floors := 1) -> Dictionary:
	return {"id": id, "at": Vector2(x, 4.0), "y": 0.0, "home_floors": floors, "function": function, "near": {"lemons": 5.0}}


func svc(kind: String, x: float) -> Dictionary:
	return {"kind": kind, "at": Vector2(x, -3.0), "y": 0.0}


func why(w: Dictionary, id: String) -> Dictionary:
	for y in w.why:
		if str(y.id) == id and str(y.reason) == "enough":
			return y
	return {}


func day(bought: int, sent := 0) -> Dictionary:
	return {"day": 1, "goods": {"lemons": {"by": {"bought": bought, "route_out": sent}}}}


func _init() -> void:
	Trades.ready()
	Households.ready()
	Market.ready()
	Records.ready()
	Records.on = true
	NewTime.ready()
	RealCarry.ready()
	_enough()
	_makers()
	_live()
	print("Rest tests: %d checks, %d failed" % [checks, fails])
	quit(1 if fails else 0)


## What is enough, and how much is asked of the makers.
func _enough() -> void:
	var R: Dictionary = Trades.cfg.keeping.rest
	var b := {"id": 7, "carry": {}}
	Records.days = {}
	ok(Keeping.resting(b).is_empty(), "nothing known of the town yet: nobody rests")
	Records.days = {7: [day(3), day(10, 5), day(4)]}
	Records.days[8] = [day(0)]
	ok(not Keeping.resting({"id": 8}).has("lemons"), "a new good nobody has bought yet: nobody rests")
	ok(Keeping.enough(b, "lemons") == 15 * int(R.days), "enough = %d days of the most it used in a day" % int(R.days))
	ok(int(Keeping.resting(b).lemons[2]) > 15, "an empty town asks for more than a day's use")
	b.carry = {"lemons": [[45, 1]]}
	ok(Keeping.resting(b).lemons == [45, 45, 15, 15], "a full one for just that: %s" % [Keeping.resting(b).lemons])
	b.carry = {"lemons": [[500, 1]]}
	ok(int(Keeping.resting(b).lemons[2]) == 0, "far too many: nothing")
	b["limits"] = {"lemons": 100}
	ok(Keeping.enough(b, "lemons") == 100, "the player's own limit comes first")
	b.limits.lemons = 0
	ok(int(Keeping.resting(b).lemons[2]) == 0, "a limit of 0: none")
	b.limits.erase("lemons")
	ok(Limits.limit_words(b, "lemons") == "auto 45", "the Production screen says so: %s" % Limits.limit_words(b, "lemons"))
	ok(Limits.change_limit(b, "lemons", 1) == 50 and Limits.change_limit(b, "lemons", -1) == 40, "+ and - start from there")
	b.limits.lemons = 10
	ok(Limits.change_limit(b, "lemons", -1) == -1, "and below the least it goes by itself again")


func _makers() -> void:
	var hh := Households.new()
	var L: Dictionary = Trades.cfg.trades.lemon_grower
	var each := int(L.feeds) - 1
	var town := {"lanes": [lane(0, 900)], "houses": [house("g1", 10, "lemon_grower", 3), house("g2", 20, "lemon_grower", 3), house("a", 30), house("b", 38), house("c", 46)],
		"services": [svc("lemon_stall", 34), svc("lemon_stall", 44)], "kept_in": {"lemons": 40}}
	var full: Dictionary = Trades.work(town, hh)
	ok(int(full.goods.lemons.caught) == 6 * int(L.feeds), "no word of resting: all six families pick")
	town["rest"] = {"lemons": [40, 40, each * 2, 15]}
	var w: Dictionary = Trades.work(town, hh)
	ok(int(w.goods.lemons.caught) == 2 * int(L.feeds) + 4 and int(w.goods.lemons.own) == 6, "two work, four pick for their own table only: %d" % int(w.goods.lemons.caught))
	ok(int(why(w, "g1").n) == 2 and int(why(w, "g2").n) == 2 and bool(why(w, "g1").soft), "they are spread over the houses, and it is no alarm")
	ok(str(why(w, "g1").words) == "2 of 3 rest: the town holds 40 lemons, enough", "the card: %s" % str(why(w, "g1").words))
	ok(w.had.lemons.has("g1/2") and w.had.lemons.has("a/0"), "nobody goes without: growers and buyers have theirs")
	town.rest = {"lemons": [40, 30, 0, 15]}
	w = Trades.work(town, hh)
	ok(str(why(w, "g2").words).begins_with("Resting") and int(w.goods.lemons.caught) == 6, "nothing wanted: all rest")
	ok(int(w.goods.lemons.kept_in) == 40 and w.stalls.all(func(s): return int(s.stock) == 20), "what is kept lies on both stalls: %s" % [w.stalls.map(func(s): return int(s.stock))])
	var G: Dictionary = w.goods.lemons
	ok(int(G.caught) + int(G.kept_in) == int(G.own) + int(G.sold) + int(G.left) + int(G.no_stall), "every lemon is somewhere: %s" % G)
	town["live"] = {"lemons": false}
	w = Trades.work(town, hh)
	ok(w.trips.any(func(t): return str(t.id) == "g1" and int(t.n) == 0), "carried live: its own table is still served")
	town.services = []
	town.rest = {"lemons": [0, 40, 100, 15]}
	w = Trades.work(town, hh)
	ok(int(w.goods.lemons.no_stall) == int(town.kept_in.lemons) and int(w.goods.lemons.caught) == 6, "nobody to fetch them: they are not picked, and none is lost")
	# at the makers' doors nobody rests, but no more is made than is asked for
	town.services = [svc("lemon_stall", 34)]
	town["kept_in"] = {}
	town["direct"] = true
	town.rest = {"lemons": [40, 40, 0, 15]}
	w = Trades.work(town, hh)
	ok(int(w.goods.lemons.get("door", 0)) > 0 and int(w.goods.lemons.caught) == 6 + int(w.goods.lemons.door), "at the door: made as it is asked for (%d)" % int(w.goods.lemons.caught))
	# a workshop that rests uses nothing up
	var bakers := {"lanes": [lane(0, 900)], "houses": [house("k", 10, "baker", 2), house("a", 20), house("b", 28)], "services": [svc("bread_stall", 24)], "stock": {"flour": 9},
		"rest": {"bread": [30, 30, 7, 15]}}
	w = Trades.work(bakers, hh)
	ok(int(w.used.flour) == 1 and int(w.goods.bread.caught) == 8 + 1, "one baker works, one rests: 1 flour, %d breads" % int(w.goods.bread.caught))
	bakers.rest.bread[2] = 0
	w = Trades.work(bakers, hh)
	ok(int(w.used.get("flour", 0)) == 0 and int(w.goods.bread.caught) == 2 and w.had.bread.has("k/1"), "both rest: no flour, bread for themselves")
	bakers.stock = {}
	w = Trades.work(bakers, hh)
	ok(why(w, "k").is_empty() and w.why.any(func(y): return str(y.reason) == "no_input" and int(y.n) == 2) and int(w.goods.bread.caught) == 0, "no flour: that is why they stand idle")
	bakers.stock = {"flour": 9}
	bakers.rest.bread = [3, 30, 7, 2]
	w = Trades.work(bakers, hh)
	ok(str(why(w, "k").words) == "1 of 2 rest: the town uses only 2 focaccia a day", "little kept, little used: %s" % str(why(w, "k").words))
	# the potters go on with their roof tiles
	var pots := {"lanes": [lane(0, 900)], "houses": [house("p", 10, "potter", 2), house("a", 20), house("b", 28)], "services": [svc("pottery_stall", 24)], "stock": {"clay": 9},
		"rest": {"pottery": [30, 30, 0, 15]}}
	w = Trades.work(pots, hh)
	ok(int(w.made.get("tiles", 0)) == 4 and int(w.used.clay) == 2 and int(w.goods.pottery.caught) == 2, "enough pottery: the potters still make roof tiles")
	pots["limits"] = {"tiles": 0}
	w = Trades.work(pots, hh)
	ok(int(w.used.get("clay", 0)) == 0 and str(why(w, "p").words).begins_with("Resting"), "enough of both: they rest")
	pots["rest"] = {}


## The live count: seafood goes at one moment, what keeps stays and lies in heaps.
func _live() -> void:
	RealCarry.on = true
	RealCarry.apply()
	NewTime.on = true
	var T := LiveFish.blank(4)
	for g in ["fish", "anchovies", "tuna", "shellfish", "lemons", "bread", "salted_fish"]:
		LiveFish._put(T, "store:0", [[2, 4, g]] if g != "fish" else [[2, 4]])
	LiveFish.new_day(T, 5, {})
	var hour := float(RealCarry.cfg.fish.spoil_hour)
	LiveFish.advance(T, hour - 0.1)
	ok(LiveFish.held(T, "store:0") == 14, "yesterday's seafood is still there before %d:00" % int(hour))
	LiveFish._put(T, "store:0", [[3, 5, "tuna"]])
	LiveFish.advance(T, hour + 0.1)
	ok(LiveFish.held(T, "store:0") == 9 and LiveFish.held_food(T, "store:0", "tuna") == 3, "at %d:00 all four kinds are gone, but for what was landed today" % int(hour))
	T = LiveFish.blank(1)
	T.count.caught = 0
	for d in range(1, 60):
		LiveFish.new_day(T, d, {})
		LiveFish._put(T, "stall:0", [[3, d, "lemons"], [2, d, "bread"], [1, d]])
		LiveFish._put(T, "stall:0", [[1, d, "lemons"], [1, d]])
		T.count.caught += 8
	ok(LiveFish.held_food(T, "stall:0", "lemons") == 59 * 4 and LiveFish.held_food(T, "stall:0", "bread") == 59 * 2, "after 59 days no lemon and no bread has spoiled")
	ok((T.places["stall:0"] as Array).size() <= 5, "and they are one heap of each, not one for each day: %d" % (T.places["stall:0"] as Array).size())
	ok(LiveFish.balance(T).ok, "the count adds up")
	ok(LiveFish.food_of(LiveFish._take(T.places["stall:0"], 1)[0]) == "fish", "what spoils is taken first")
	var b := {"carry": {"lemons": [[1, 1]], "wine": [[5, 1]], "flour": [[5, 1]]}}
	Keeping.live(b, LiveFish.there(T))
	ok(int(b.carry.lemons[0][0]) == 59 * 4 and not b.carry.has("wine") and int(b.carry.flour[0][0]) == 5, "the town's book takes what it holds of the live goods from the live count (O11 step 3: wine too), and leaves the others alone")
