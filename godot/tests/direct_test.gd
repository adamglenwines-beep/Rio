extends SceneTree
## Tests for A2 (Trades.work with town.direct): selling from the maker's door, lowest town level only.
##   godot --headless --path godot -s tests/direct_test.gd

const T := preload("res://scripts/trades.gd")
const H := preload("res://scripts/households.gd")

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


func house(id: String, x: float, function := "home", floors := 1) -> Dictionary:
	return {"id": id, "at": Vector2(x, 4.0), "y": 0.0, "home_floors": floors, "function": function, "near": {"lemons": 5.0}}


func svc(kind: String, x: float) -> Dictionary:
	return {"kind": kind, "at": Vector2(x, -3.0), "y": 0.0}


func bought(w: Dictionary, good: String, maker: String) -> int:
	var n := 0
	for k in w.had[good]:
		n += 0 if str(k).begins_with(maker + "/") else 1
	return n


func _init() -> void:
	load("res://scripts/trades.gd").quiet_own_off = true   # F1 (v1.211): these checks hold the numbers of the rule before it (a fishing family's own food comes out of its catch); the new rule has tests/quiet_own_test.gd
	T.ready()
	H.ready()
	Market.ready()
	var hh = H.new()
	var feeds := int(T.cfg.trades.fishing.feeds)
	var reach := float(H.cfg.needs.food.reach)
	ok(bool(T.cfg.direct.on) and int(T.cfg.direct.level) == 1, "door selling is on, for town level 1")

	# 1. a new town: one fishing house, three neighbours, no stall. Lowest level: the neighbours are fed
	var town := {"lanes": [lane(0, 900)], "houses": [house("fish", 10, "fishing"), house("a", 20), house("b", 30), house("c", 40)], "services": [], "direct": true}
	var w: Dictionary = T.work(town, hh)
	var want := mini(3, feeds - 1)
	ok(bought(w, "fish", "fish") == want and w.fed.has("a/0"), "lowest level, no stall: %d neighbours get fish from the fishing house (%d)" % [want, bought(w, "fish", "fish")])
	ok(str(w.fed.get("a/0", "")).contains("door"), "the house card says where it came from: '%s'" % str(w.fed.get("a/0", "")))
	ok(int(w.goods.fish.sold) == want and int(w.goods.fish.get("door", 0)) == want, "they count as sold, from the door")
	ok(w.doors.size() == 1 and str(w.doors[0].door) == "fish" and int(w.doors[0].sold) == want, "the day lists the door: %s" % [w.doors])
	ok(w.jobs.get("a", "") == "" , "nobody has to be a seller")
	ok(int(w.goods.fish.no_stall) == feeds - 1 - want, "only what no neighbour wanted has nowhere to go (%d)" % int(w.goods.fish.no_stall))

	# 2. the same town one level up: the stall is needed again
	town.direct = false
	w = T.work(town, hh)
	ok(bought(w, "fish", "fish") == 0 and not w.fed.has("a/0"), "one level up, no stall: the neighbours get nothing")
	ok(int(w.goods.fish.no_stall) == feeds - 1 and w.doors.is_empty(), "the spare catch has nowhere to go, as before")
	town.services = [svc("fish_stall", 25)]
	w = T.work(town, hh)
	ok(bought(w, "fish", "fish") >= 1 and str(w.fed.get("b/0", w.fed.get("c/0", ""))) == str(T.cfg.goods.fish.from), "with a stall (and a seller) it sells at market as before")

	# 3. reach is measured from the maker's house
	town = {"lanes": [lane(0, 2000)], "houses": [house("fish", 10, "fishing"), house("near", 10.0 + reach * 0.5), house("far", 10.0 + reach + 60.0)], "services": [], "direct": true}
	w = T.work(town, hh)
	ok(w.fed.has("near/0") and not w.fed.has("far/0"), "a house within the food reach of the fishing house is fed; one beyond it is not")

	# 4. nearest first, and a family that makes the good does not buy it
	var hs := [house("fish", 100, "fishing"), house("f2", 104, "fishing")]
	for i in 2 * feeds + 2:
		hs.append(house("h%02d" % i, 110 + i * 6))
	town = {"lanes": [lane(0, 900)], "houses": hs, "services": [], "direct": true}
	w = T.work(town, hh)
	var two := bought(w, "fish", "fish") - (1 if w.had.fish.has("f2/0") else 0)
	ok(two == 2 * (feeds - 1), "two fishing houses feed %d neighbours between them (%d)" % [2 * (feeds - 1), two])
	ok(w.fed.has("h00/0") and not w.fed.has("h%02d/0" % (2 * feeds + 1)), "the nearest are served first; the last house goes without")
	ok(str(w.fed["fish/0"]) == str(T.cfg.trades.fishing.own), "a fishing family eats its own catch")

	# 5. what the neighbours do not take still goes to the stall or the store house
	town = {"lanes": [lane(0, 900)], "houses": [house("fish", 10, "fishing"), house("a", 20)], "services": [svc("store_house", 14)], "direct": true}
	w = T.work(town, hh)
	ok(w.fed.has("a/0") and int(w.stores[0].stock.get("fish", 0)) == feeds - 2, "one neighbour is fed at the door; the other %d go to the store house (%s)" % [feeds - 2, w.stores[0].stock])

	# 6. the market's cap counts door sales too
	town = {"lanes": [lane(0, 900)], "houses": [house("fish", 10, "fishing"), house("a", 20), house("b", 30), house("c", 40)], "services": [], "direct": true, "caps": {"fish": 1}}
	w = T.work(town, hh)
	ok(bought(w, "fish", "fish") == 1, "a cap of 1 on fish: one neighbour is fed from the door (%d)" % bought(w, "fish", "fish"))
	town.caps = {"fish": 0}
	w = T.work(town, hh)
	ok(bought(w, "fish", "fish") == 0, "a cap of 0: none")

	# 7. firewood and lemons the same way
	town = {"lanes": [lane(0, 900)], "houses": [house("wood", 10, "woodcutter"), house("lem", 16, "lemon_grower"), house("a", 22)], "services": [], "direct": true}
	town.houses[0]["near"] = {"woods": 5.0, "lemons": 5.0}
	w = T.work(town, hh)
	ok(w.had.wood.has("a/0") and w.had.lemons.has("a/0"), "a neighbour gets firewood and lemons from the makers' doors")
	ok(w.had.wood.has("lem/0") and w.had.lemons.has("wood/0"), "and the makers get each other's")

	# 8. switched off in the data: a stall is always needed
	T.cfg.direct.on = false
	town = {"lanes": [lane(0, 900)], "houses": [house("fish", 10, "fishing"), house("a", 20)], "services": [], "direct": true}
	w = T.work(town, hh)
	ok(not w.fed.has("a/0"), "switched off: no door selling even at the lowest level")
	T.cfg.direct.on = true
	print("Direct selling tests: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)
