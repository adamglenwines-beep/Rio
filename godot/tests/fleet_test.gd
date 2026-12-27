extends SceneTree
## F2 (v1.212): a fishing house's boats change with its families, tartanas bring tuna, and a fishing house
## stops at level 4. Run from the repo root:
##   godot --headless --path godot -s tests/fleet_test.gd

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
	return {"id": id, "at": Vector2(x, 4.0), "y": 0.0, "home_floors": floors, "function": function}


func svc(kind: String, x: float) -> Dictionary:
	return {"kind": kind, "at": Vector2(x, -3.0), "y": 0.0}


func town_of(n: int, homes: int) -> Dictionary:
	var t := {"lanes": [lane(0, 900)], "houses": [house("fish", 10, "fishing", n)], "services": [svc("fish_stall", 30)]}
	for i in homes:
		t.houses.append(house("h%d" % i, 30 + i * 2))
	return t


func _initialize() -> void:
	T.ready()
	H.ready()
	T.fleet_off = false
	T.quiet_own_off = false
	var F: Dictionary = T.cfg.trades.fishing.fleet
	var hh = H.new()
	ok(int(F.level_most) == 4 and T.level_most("fishing") == 4 and T.level_most("shellfish") == 0 and T.level_most("home") == 0, "a fishing house stops at level 4; other houses have no limit of their own")
	ok(int(F.catch.gozzo.fish) == 5 and int(F.catch.tartana.fish) == 10 and int(F.catch.tartana.tuna) == 5, "trades.json: a gozzo catches 5 fish, a tartana 10 fish and 5 tuna")
	ok(int(F.crew.gozzo) == 1 and int(F.crew.tartana) == 2, "one family to a gozzo, two to a tartana")
	ok(T.cfg.goods.has("tuna") and str(T.cfg.goods.tuna.need) == "food" and (T.cfg.stalls.fish_stall.also as Array).has("tuna"), "tuna is a food, sold at the fish stall")

	# 1. the boats and the catch at each level
	var want := {1: [1, 0, 5, 0], 2: [2, 0, 10, 0], 3: [1, 1, 15, 5], 4: [0, 2, 20, 10]}
	for n in want:
		var fl := T.fleet_of("fishing", n)
		ok(int(fl.boats.get("gozzo", 0)) == want[n][0] and int(fl.boats.get("tartana", 0)) == want[n][1], "level %d: %d gozzo(s) and %d tartana(s)" % [n, want[n][0], want[n][1]])
		var crews := int(fl.boats.get("gozzo", 0)) * int(F.crew.gozzo) + int(fl.boats.get("tartana", 0)) * int(F.crew.tartana)
		ok(crews == n, "level %d: the boats are crewed by exactly its %d families" % [n, n])
		var by_table := int(fl.boats.get("gozzo", 0)) * int(F.catch.gozzo.fish) + int(fl.boats.get("tartana", 0)) * int(F.catch.tartana.fish)
		var w: Dictionary = T.work(town_of(n, 40), hh)
		var fish_left := int(w.goods.fish.caught) - int(w.goods.fish.own)
		var tuna_left := int(w.goods.tuna.caught) - int(w.goods.tuna.own)
		ok(fish_left == want[n][2] and by_table == want[n][2], "level %d gives %d fish (the day's work: %d; by the boats' table: %d)" % [n, want[n][2], fish_left, by_table])
		ok(tuna_left == want[n][3], "level %d gives %d tuna (%d)" % [n, want[n][3], tuna_left])
		ok(int(w.boats.fish) == want[n][0] + want[n][1] and int(w.boat_kinds.fish.get("tartana", 0)) == want[n][1], "level %d: %d boats lie off the shore, %d of them tartanas" % [n, want[n][0] + want[n][1], want[n][1]])
		ok(int(w.goods.fish.sold) == want[n][2] and int(w.goods.tuna.sold) == want[n][3], "level %d: all of it is sold at the one fish stall (fish %d, tuna %d)" % [n, int(w.goods.fish.sold), int(w.goods.tuna.sold)])
		if want[n][3] > 0:
			var crew_fed := 0
			for f in n:
				if w.had.tuna.has("fish/%d" % f):
					crew_fed += 1
			ok(crew_fed == n and int(w.goods.tuna.own_quiet) == n, "level %d: all %d families of the house eat of its own tuna; none buys it back" % [n, n])
			var bought_back := 0
			for f in n:
				if str(w.had.tuna.get("fish/%d" % f, "")) == str(T.cfg.goods.tuna.from):
					bought_back += 1
			ok(bought_back == 0, "level %d: no family of the fishing house has tuna from the stall" % n)
			var wb: Dictionary = T.work(town_of(n, 12), hh)       # a small town: everyone has fish, and the tuna is a second kind of food
			var both := 0
			for i in 12:
				if wb.had.tuna.has("h%d/0" % i) and wb.had.fish.has("h%d/0" % i):
					both += 1
			ok(both == want[n][3], "level %d, 12 other families: all have fish and %d of them tuna as well (%d)" % [n, want[n][3], both])
			ok(w.stalls.size() == 2 and str(w.stalls[1].good) == "tuna" and str(w.stalls[1].seller) == str(w.stalls[0].seller) and str(w.stalls[0].seller) != "", "the fish stall counts tuna apart, with the same seller")
		else:
			ok(w.stalls.size() == 1, "level %d: no tuna, so the stall counts fish alone" % n)

	# 2. the town's gozzos: only the house's gozzos are taken from the town's boats
	for n in want:
		var t := town_of(n, 10)
		t["hulls"] = {"gozzo": 5}
		var w2: Dictionary = T.work(t, hh)
		ok(int(w2.get("hulls_used", 0)) == want[n][0], "level %d takes %d of the town's gozzos (%d)" % [n, want[n][0], int(w2.get("hulls_used", 0))])
	var t3 := town_of(3, 10)
	t3["hulls"] = {"gozzo": 0}
	var w3: Dictionary = T.work(t3, hh)
	ok(int(w3.goods.fish.caught) - int(w3.goods.fish.own) == 11 and int(w3.goods.tuna.caught) - int(w3.goods.tuna.own) == 5 and int(w3.idle.get("fishing", 0)) == 0 and int(w3.rods.fish.n) == 1, "level 3 with no gozzo in the town: that family fishes from the shore (N1), the tartana still sails (11 fish, 5 tuna)")

	# 3. the level cap
	ok(H.trade_capped("fishing", 4) and not H.trade_capped("fishing", 3) and not H.trade_capped("home", 4) and not H.trade_capped("shellfish", 5), "a fishing house at level 4 is held; one at 3 is not; other houses are not")
	ok(T.fleet_words("fishing", 3) == "Its boats: 1 gozzo and 1 tartana. Each tartana also brings 5 tuna a day.", "the card's line at level 3: '%s'" % T.fleet_words("fishing", 3))
	ok(T.fleet_words("fishing", 2) == "Its boats: 2 gozzos." and T.fleet_words("home", 2) == "", "at level 2: '%s'" % T.fleet_words("fishing", 2))

	# 4. the off switch
	T.fleet_off = true
	var w4: Dictionary = T.work(town_of(4, 40), hh)
	ok(T.fleet_of("fishing", 4).is_empty() and T.level_most("fishing") == 0 and int(w4.boats.fish) == 4 and int(w4.goods.tuna.caught) == 0 and w4.stalls.size() == 1 and not w4.has("boat_kinds"), "with --nofleet: four gozzos, no tuna, no level limit, as before")
	T.fleet_off = false

	print("Fleet tests: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)
