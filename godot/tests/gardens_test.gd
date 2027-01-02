extends SceneTree
## VEG1 (30 Dec 2026): the gardens people eat from: how much one gives, who tends it, and what the day's sum makes of it (scripts/gardens.gd, Trades.work, OwnFood). Run from the repo root:
##   godot --headless --path godot -s tests/gardens_test.gd

const T := preload("res://scripts/trades.gd")
const Fills := preload("res://scripts/gap_fills.gd")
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


func house(id: String, x: float, function := "home", floors := 1, tid := 0) -> Dictionary:
	return {"id": id, "at": Vector2(x, 4.0), "y": 0.0, "home_floors": floors, "function": function, "town": tid}


## A garden of so many m2, 10 m deep, with a row in it.
func garden(x: float, m2: float, fill := "vegetables", y := 0.0) -> Dictionary:
	var w := m2 / 10.0
	var a := Vector2(x, 10.0)
	return {"fill": fill, "at": a + Vector2(w, 10.0) * 0.5, "area": m2, "floors": [{"poly": PackedVector2Array([a, a + Vector2(w, 0), a + Vector2(w, 10), a + Vector2(0, 10)]), "y": y}], "steps": [], "open": [], "things": [],
		"rows": [[a + Vector2(0.5, 5), a + Vector2(w - 0.5, 5), y, "basil"]], "coin": 0, "stone": 0, "parts": {}, "town": 0, "seed": 5}


func over(area: float, from: int, days: int) -> int:
	var n := 0
	for d in range(from, from + days):
		n += Gardens.crates(area, d, 1234)
	return n


func _init() -> void:
	T.ready()
	Households.ready()
	Gardens.ready()
	Fills.ready()
	var per := int(RealCarry.cfg.seasons.per_season) if not RealCarry.cfg.is_empty() else 0
	if per == 0:
		RealCarry.ready()
		per = int(RealCarry.cfg.seasons.per_season)
	var big := float(Gardens.cfg.each_m2)

	# 1. how much: one crate for so many m2, at most two, half in winter, and small gardens now and then
	ok(is_equal_approx(Gardens.rate(big), 1.0) and is_equal_approx(Gardens.rate(big * 9.0), float(Gardens.cfg.most)), "a crate for each_m2, never more than most")
	ok(over(big * 9.0, 1, per) == roundi(per * float(Gardens.cfg.most)), "the biggest gives its most every sunrise")
	ok(absi(over(big * 0.5, 1, per * 3) - int(per * 1.5)) <= 1, "half the ground: a crate every second sunrise")
	ok(absi(over(big, per * 3 + 1, per) - roundi(per * float(Gardens.cfg.seasons[3]))) <= 1, "in winter half of it: %d in %d days" % [over(big, per * 3 + 1, per), per])

	# 2. who tends it: the nearest home, one garden to a home; a cottage its own; nobody where nobody lives
	Fills.reset()
	Fills.add(garden(10, big))
	Fills.add(garden(20, big))
	Fills.add(garden(12, big, "pots"))
	Fills.add(garden(300, big))
	var H := [house("near", 14), house("next", 34), house("empty", 11, "home", 0), house("other town", 12, "home", 1, 7)]
	Gardens.know(H, [])
	ok(Gardens.list.size() == 3, "pots are no garden")
	ok(Gardens.list[0].home == "near" and Gardens.list[1].home == "next", "each its nearest home, one garden to a home: %s" % str(Gardens.list.map(func(g): return g.home)))
	ok(Gardens.list[2].home == "", "nobody within reach: nobody tends it")
	var day := Gardens.for_town(0, 1, H, [])
	ok(day.gardens.size() == 2 and Gardens.for_town(7, 1, H, []) == {}, "a town without a garden is asked nothing")
	var C := garden(100, big * 2.0, "own:cistern")
	C["of"] = Vector2(100, 5)
	Fills.add(C)
	var S := [{"kind": "cistern", "at": Vector2(100, 5), "own_plot": {"home": "cot"}}]
	Gardens.know(H + [house("cot", 400)], S)
	ok(Gardens.of_home("cot").get("cottage", false), "the cottage tends its own")
	Gardens.know(H, S)
	ok(Gardens.of_home("cot").is_empty() and Gardens.list[3].home == "", "and with the cottage empty nobody does")
	Fills.reset()

	# 3. the day's sum: the family eats first, the rest is sold at the lemon stall, and nothing changes for the house's own trade
	var hh := Households.new()
	var town := {"lanes": [lane(0, 900)], "houses": [house("g", 10), house("seller", 60), house("b", 70)], "services": [{"kind": "lemon_stall", "at": Vector2(50, -3), "y": 0.0, "town": 0}], "gardens": {"g": 2}, "live": {"vegetables": true}}
	var w: Dictionary = T.work(town, hh)
	ok(w.had.vegetables.has("g/0") and int(w.goods.vegetables.caught) == 2 and int(w.goods.vegetables.sold) == 1, "two crates: one eaten, one sold: %s" % str(w.goods.vegetables))
	ok(not w.jobs.has("g"), "its trade stays its own (none)")
	ok(not w.why.any(func(y): return str(y.good) == "vegetables"), "no trouble told: %s" % str(w.why.map(func(y): return y.words)))
	town.gardens = {"g": 1}
	w = T.work(town, hh)
	ok(w.trips.any(func(t): return t.good == "vegetables" and int(t.n) == 0) and int(w.goods.vegetables.sold) == 0, "one crate: for the family alone, and still a harvest of its own")
	town.services = []
	town.gardens = {"g": 2}
	w = T.work(town, hh)
	ok(w.trips.any(func(t): return t.has("home")) and int(w.goods.vegetables.caught) == 1 and w.fed.has("g/0"), "no stall in reach: it picks what it eats")
	town["direct"] = true
	w = T.work(town, hh)
	ok(int(w.goods.vegetables.caught) == 1 and (w.get("doors", []) as Array).is_empty(), "nor is any laid out at its door to rot")
	town.erase("direct")
	town.erase("gardens")
	town.services = [{"kind": "lemon_stall", "at": Vector2(50, -3), "y": 0.0, "town": 0}]
	w = T.work(town, hh)
	ok(w.stalls.size() == 1, "without gardens the lemon stall is as it was")

	# 4. a family with a full larder sends its crate on; where nobody fetches it, it is not picked
	LiveFish.ready()
	var Q := LiveFish.blank(0)
	Q.larder["g/0"] = [[LiveFish.larder_size(), 1]]
	var L := {"house": "g#vegetables", "good": "vegetables", "n": 1, "own": ["g/0"], "to": "stall:0", "garden": true}
	OwnFood.share(Q, L)
	ok(int(L.n) == 2 and L.own.is_empty(), "full larder: on with the rest")
	L = {"house": "g#vegetables", "good": "vegetables", "n": 0, "own": ["g/0"], "to": "", "garden": true}
	OwnFood.share(Q, L)
	ok(int(L.n) == 0 and L.own.is_empty(), "full larder and nobody to fetch it: not picked")

	# 5. DEMO-VEG: a tended plot stands for one kind of food for the houses nearest to it, as many as its size allows, one plot to a house
	var HP: Dictionary = Gardens.cfg.help
	var each := float(HP.each_m2)
	ok(Gardens.houses_of(each * 0.3) == 1 and Gardens.houses_of(each) == 1 and Gardens.houses_of(each + 1.0) == 2 and Gardens.houses_of(each * 20.0) == int(HP.most), "one house a plot at least, one more for each each_m2, at most most")
	Fills.reset()
	Fills.add(garden(10, each * 2.0))                          # its middle at (14, 15): two houses
	var reach := float(HP.reach_m)
	var HH := [house("a", 14), house("b", 20), house("c", 24), house("far", 14 + reach + 5.0), house("none", 15, "home", 0), house("town 7", 16, "home", 1, 7)]
	var up := house("up", 15)
	up.y = reach / float(HP.climb)                             # (that high above the plot: the climb alone is the whole reach)
	HH.append(up)
	Gardens.know(HH, [])
	ok(Gardens.list[0].helps == ["a", "b"], "the two nearest: %s" % str(Gardens.list[0].helps))
	ok(not Gardens.helps_house("c") and not Gardens.helps_house("far") and not Gardens.helps_house("none") and not Gardens.helps_house("town 7") and not Gardens.helps_house("up"),
		"not past its size, nor too far, nor empty, nor of another town, nor up a climb")
	ok(Gardens.helps("a/0") and Gardens.helps("a/1") and not Gardens.helps("c/0"), "every family of a helped house")
	Fills.add(garden(12, each))                                # a second, small plot beside it: "a" is not helped twice, so it helps the next
	Gardens.know(HH, [])
	var all_helps: Array = Gardens.list[0].helps + Gardens.list[1].helps
	ok(all_helps.count("a") == 1 and all_helps.size() == 3 and all_helps.has("c"), "one plot to a house: %s" % str(all_helps))
	Fills.reset()
	var C2 := garden(100, each * 3.0, "own:cistern")
	C2["of"] = Vector2(100, 5)
	Fills.add(C2)
	Gardens.know([house("n1", 104)], [{"kind": "cistern", "at": Vector2(100, 5), "own_plot": {"home": "gone"}}])
	ok(Gardens.list[0].home == "" and (Gardens.list[0].helps as Array).is_empty() and not Gardens.helps_house("n1"), "a plot nobody tends helps nobody")
	Fills.reset()
	Fills.add(garden(10, each))
	Gardens.know(HH, [])
	# the kinds it had: vegetables once, only beside what it ate, and never in place of its other foods
	ok(Gardens.kinds_over("a/0", ["fish", "fish"], 2).size() == 2 and Gardens.kinds_over("b/0", ["fish", "fish"], 2).size() == 1, "a helped family of two kinds needs one only: %s" % str(Gardens.kinds_over("a/0", ["fish", "fish"], 2)))
	ok(Gardens.kinds_over("a/0", ["fish", "fish", "fish"], 3).size() == 2 and Gardens.kinds_over("a/0", ["fish", "bread", "fish"], 3).size() == 3, "three kinds: it still needs two of its own")
	ok(Gardens.kinds_over("a/0", ["vegetables", "fish"], 2).size() == 2 and Gardens.kinds_over("a/0", ["vegetables", "fish"], 3).size() == 2, "vegetables it ate count once")
	ok(Gardens.kinds_over("a/0", [], 2).is_empty(), "a family that ate nothing has nothing")
	Gardens.cfg.help.on = false
	Gardens.know(HH + [house("new", 300)], [])
	ok(Gardens.helped.is_empty() and Gardens.houses_of(each) == 0, "switched off: no plot helps")
	Gardens.cfg.help.on = true
	Fills.reset()
	Gardens.know([], [])
	ok(Gardens.helped.is_empty(), "no plots: nobody helped")
	print("gardens_test: %d checks, %d failed" % [checks, fails])
	quit(1 if fails else 0)
