extends SceneTree
## GOAT1 (30 Dec 2026): goats and cheese, the rules: how many goats and how much cheese, who works a pen, cheese as a food that keeps, as the delicacy and at the trading ship; and a whole day
## of a herd on a steep pen: nobody in a wall or outside. godot --headless --path godot -s tests/goats_test.gd

const T := preload("res://scripts/trades.gd")
const H := preload("res://scripts/households.gd")
var n := 0
var bad := 0


func ok(yes: bool, what: String) -> void:
	n += 1
	if not yes:
		bad += 1
	print("%s: %s" % ["ok" if yes else "FAILED", what])


func lane(x0: float, x1: float) -> Dictionary:
	var pts := []
	var ys := []
	for i in int(absf(x1 - x0)) + 1:
		pts.append(Vector2(x0 + i, 0.0))
		ys.append(0.0)
	return {"pts": pts, "ys": ys}


func house(id: String, x: float, function := "home", floors := 1) -> Dictionary:
	return {"id": id, "at": Vector2(x, 4.0), "y": 0.0, "home_floors": floors, "function": function, "near": {"goats": 10.0, "herd": 3}}


func town(herds: Array, makers: Array, homes := 6) -> Dictionary:
	var hs := makers
	for i in homes:
		hs.append(house("h%d" % i, 20.0 + i * 8))
	return {"lanes": [lane(0, 200)], "houses": hs, "services": [{"kind": "bread_stall", "at": Vector2(60, -3), "y": 0.0}], "stock": {}, "herds": herds}


func _initialize() -> void:
	T.ready()
	H.ready()
	Coin.ready()
	Goats.ready()
	var hh = H.new()
	ok([Goats.count(60), Goats.count(200), Goats.count(480), Goats.count(2000)] == [3, 5, 12, 12], "goats: one for 40 m2, three to twelve: %s" % str([Goats.count(60), Goats.count(200), Goats.count(480), Goats.count(2000)]))
	ok([3, 4, 8, 12].map(func(q): return Goats.crates(q)) == [1, 1, 2, 3], "a crate for every four goats")
	var w: Dictionary = T.work(town([[Vector2(10, 30), 9.0, 3]], [house("c", 10, "cheesemaker")]), hh)
	print("  ", w.goods.cheese, " ", w.why.map(func(y): return y.words))
	ok(int(w.goods.cheese.carried) == 3, "twelve goats, one family: three crates (%d)" % int(w.goods.cheese.carried))
	ok(int(w.goods.cheese.get("sold", w.goods.cheese.get("homes", 1))) > 0, "it is sold at the bread stall")
	w = T.work(town([[Vector2(10, 30), 9.0, 1]], [house("c", 10, "cheesemaker")]), hh)
	ok(int(w.goods.cheese.carried) == 1, "three goats: their one crate is carried (%d)" % int(w.goods.cheese.carried))
	w = T.work(town([[Vector2(10, 30), 9.0, 3]], [house("c", 10, "cheesemaker", 3)]), hh)
	ok(int(w.goods.cheese.carried) == 3 and w.why.any(func(y): return y.reason == "no_pen" and int(y.n) == 2), "three families at one pen: one works, two have no pen")
	w = T.work(town([[Vector2(10, 30), 9.0, 3], [Vector2(30, 30), 9.0, 1]], [house("c", 10, "cheesemaker", 2)]), hh)
	ok(int(w.goods.cheese.carried) == 4, "two pens, two families: 3 and 1 (%d)" % int(w.goods.cheese.caught))
	w = T.work(town([[Vector2(10, 300), 9.0, 3]], [house("c", 10, "cheesemaker")]), hh)
	ok(int(w.goods.cheese.caught) == 0, "a pen 290 m off is nobody's")
	ok(int(T.cfg.goods.cheese.keeps_days) == -1 and str(T.cfg.goods.cheese.need) == "food", "cheese is a food and keeps for ever")
	ok((H.cfg.needs.delicacy.goods as Array).has("cheese"), "it does as the delicacy of level 4")
	var TP: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/trade_post.json"))
	ok(int(TP.goods.cheese.sell) == 1, "the trading ship pays 1 coin")
	herd(0.0)
	herd(0.45)
	herd(0.95)
	print("goats: %d checks, %d failed" % [n, bad])
	quit(1 if bad > 0 else 0)


## Twelve goats on a hillside this steep, for a whole day at each speed, looked at ten times a second.
func herd(steep: float) -> void:
	var up := Vector2(0.6, 0.8)
	var land := func(p: Vector2) -> float: return 20.0 + p.dot(up) * steep + sin(p.x * 0.7) * 0.15
	var poly := PackedVector2Array([Vector2(0, 0), Vector2(20, 1), Vector2(22, 24), Vector2(-1, 22)])
	var at := Vector2(10, 20)
	var fl := PackedVector2Array([Vector2(6.9, 16.6), Vector2(13.1, 16.6), Vector2(13.1, 21.8), Vector2(6.9, 21.8)])
	var shed := PackedVector2Array([Vector2(12.6, 18.5), Vector2(7.4, 18.5), Vector2(7.4, 21.5), Vector2(12.6, 21.5)])
	var y: float = land.call(Vector2(10, 17.5))
	var H1 := GoatHerd.new({"poly": poly, "floor": {"poly": fl, "y": y}, "shed": shed, "solid": [PackedVector2Array([Vector2(7, 16.7), Vector2(8.4, 16.7), Vector2(8.4, 17.3), Vector2(7, 17.3)])],
		"rocks": [{"at": Vector2(5, 9), "r": 0.8, "top": (land.call(Vector2(5, 9)) as float) + 0.8}, {"at": Vector2(15, 8), "r": 0.8, "top": (land.call(Vector2(15, 8)) as float) + 0.7}], "gate": [Vector2(10, 0.5), Vector2(0, -1)]}, 12, 5, land)
	H1.settle(8.0)
	var wrong := 0
	var first := ""
	var jump := 0.0
	var does := {}
	var shed_n := 0
	var lain := 0
	var rock := 0
	var hour := 8.0
	var young: Array = H1.goats.slice(12)
	ok(young.size() == 2 and young.all(func(g): return float(g.size) < 0.65 and g.coat == H1.goats[int(g.mother)].coat), "slope %.2f: two young ones, smaller, in the coats of their grown ones" % steep)
	var close := 0
	var seen := 0
	var still := H1.goats.duplicate(true)
	H1.step(0.0, 9.0)
	ok(str(still) == str(H1.goats), "in a pause nobody moves")
	var t0 := Time.get_ticks_usec()
	for i in 24000:                                                  # 40 minutes: a day of 24 hours
		var was := H1.goats.map(func(g): return Vector3(g.at.x, g.y, g.at.y))
		H1.step(0.1, hour, 1.0)
		hour = fposmod(hour + 0.001, 24.0)
		for k in 12:
			var g: Dictionary = H1.goats[k]
			var d: float = (was[k] as Vector3).distance_to(Vector3(g.at.x, g.y, g.at.y))
			if d > jump:
				jump = d
			does[g.does] = int(does.get(g.does, 0)) + 1
			rock += int(g.has("on"))
			lain += int(g.does == "lie" and hour > 12.5 and hour < 14.0)
			shed_n += int(g.does == "night" and hour > 21.0)
		for g in young:
			var was_at: Vector3 = was[12 + young.find(g)]
			jump = maxf(jump, was_at.distance_to(Vector3(g.at.x, g.y, g.at.y)))
			if hour > 7.5 and hour < 17.0:
				seen += 1
				close += int((g.at as Vector2).distance_to(H1.goats[int(g.mother)].at) < 5.0)
		if i % 5 == 0:
			var F := H1.faults()
			wrong += F.size()
			if first == "" and not F.is_empty():
				first = "%s at %.2f h: %s" % [str(F[0]), hour, str(H1.goats[F[0][0]])]
	var us := (Time.get_ticks_usec() - t0) / 24000.0
	print("  slope %.2f: hop %s, %s, %.0f microseconds a step with the looking" % [steep, str(H1.hop), str(does), us])
	ok(wrong == 0, "slope %.2f: nobody in a wall or outside (%d) %s" % [steep, wrong, first])
	ok(jump < 0.45, "slope %.2f: nobody jumps from place to place (%.2f m in a tenth of a second)" % [steep, jump])
	ok(shed_n > 12 * 2900, "slope %.2f: in the shed at night (%d%%)" % [steep, shed_n * 100 / (12 * 3000)])
	ok(lain > 12 * 1500 * 0.4, "slope %.2f: many lie down at noon (%d%%)" % [steep, lain * 100 / (12 * 1500)])
	ok(close > seen * 0.8, "slope %.2f: a young one is near its grown one (%d%% of the day)" % [steep, close * 100 / maxi(1, seen)])
	if steep == 0.0:
		var pen := {"poly": poly, "floor": {"poly": fl, "y": y}, "shed": shed, "gate": [Vector2(10, 0.5), Vector2(0, -1)]}
		ok([1, 3, 6].map(func(k): return GoatHerd.new(pen, k, 5, land).goats.size() - k) == [0, 1, 2], "none beside a single goat, one in a small pen, two from six on")
	ok(rock > 200, "slope %.2f: they climb on the rocks" % steep)
