extends SceneTree
## PL1 (28 Dec 2026): the rules behind the helps of the Build tool: what a level costs, what is picked, whose turn it is on a round.
##   godot --headless --path . -s tests/place_rules_test.gd
var n := 0
var bad := 0

func ok(c: bool, what: String) -> void:
	n += 1
	if not c:
		bad += 1
		print("FAIL: ", what)


func _init() -> void:
	_all.call_deferred()


func _all() -> void:
	var R := load("res://scripts/place_rules.gd")
	Coin.ready()
	Households.ready()
	Towns.ready()
	PlotField.land = "island"
	R.ready()
	ok(R.most("dockhouse") == 5 and R.most("store_house") == 2 and R.most("boatyard") == 2 and R.most("lighthouse") == 2, "five, two, two and two levels")
	ok(R.most("chapel") == 1 and R.most("fountain") == 1 and R.most("quay") == 1, "the others have none to choose")
	ok(R.most("shrine") == 3 and R.looks("shrine").size() == 3 and R.looks("dockhouse").is_empty(), "SHR1: a shrine has three looks, not levels")
	ok(R.price("shrine", 3) == R.price("shrine", 1) and R.steps("shrine", 3).is_empty(), "at one price")
	ok(R.look_of({"kind": "shrine"}).node == "ShrineStone" and R.look_of({"kind": "shrine", "look": 3}).node == "ShrineGate" and R.look_of({"kind": "shrine", "look": 9}).node == "ShrineGate" and R.look_of({"kind": "chapel"}).is_empty(), "one without a look is the first; an unknown one is still drawn")
	for l in R.looks("shrine"):
		ok(Kit.mesh(str(l.kit), str(l.node)) != null and ResourceLoader.exists(str(l.pic)), "and there is a model and a picture of: " + str(l.name))
	ok((PlotField.harbour_cfg().dockhouse.size as Array).size() == R.most("dockhouse") and (R.cfg.size.dockhouse.high as Array).size() == R.most("dockhouse"), "each level of the dockhouse has a size and a height")
	for k in ["store_house", "lighthouse", "boatyard"]:
		ok((R.cfg.size[k].high as Array).size() == R.most(k), "and each of the " + k)
	ok(R.steps("dockhouse", 1).is_empty() and R.steps("dockhouse", 3) == {"coin": 220, "stone": 16}, "the steps up to 3 (%s)" % R.steps("dockhouse", 3))
	ok(R.price("dockhouse", 1) == {"coin": Coin.cost("dockhouse"), "stone": Coin.cost_stone("dockhouse")}, "level 1 costs what it did")
	ok(R.price("store_house", 2) == {"coin": 100, "stone": 8, "wood": 8}, "a level 2 store house: %s" % R.price("store_house", 2))
	ok(R.price("store_house", 1, 6) == {"coin": 60, "stone": 6}, "with a footing in the water")
	ok(R.steps("lighthouse", 2).is_empty() and R.price("lighthouse", 2) == R.price("lighthouse", 1) and R.price("lighthouse", 1) == {"coin": 60, "stone": 8}, "the tall lighthouse costs what the low one does (LH1)")
	ok(R.picked("dockhouse") == 1 and R.pick("dockhouse", 4) and R.picked("dockhouse") == 4 and not R.pick("dockhouse", 4), "a level is picked and remembered")
	ok(not R.pick("dockhouse", 6) and not R.pick("dockhouse", 0) and not R.pick("chapel", 2) and R.picked("dockhouse") == 4 and R.picked("store_house") == 1, "one that is not there cannot be picked, and each kind has its own")
	R.reset()
	ok(R.picked("dockhouse") == 1, "a new game begins at 1")
	var book := {"purse": 200, "stock": {"stone": 9, "wood": 0}}
	ok(R.lacks("dockhouse", 1, book).is_empty() and R.lacks("dockhouse", 2, book) == ["stone"] and R.lacks("dockhouse", 3, book) == ["coin", "stone"], "what a town has too little of")
	ok(R.lacks("store_house", 2, book) == ["wood"], "timber counts too")
	var S := [{"kind": "shrine", "at": Vector2(0, 0), "town": 0}, {"kind": "shrine", "at": Vector2(30, 0), "town": 0}, {"kind": "shrine", "at": Vector2(10, 0), "town": 0}, {"kind": "shrine", "at": Vector2(5, 0), "town": 1}, {"kind": "chapel", "at": Vector2(1, 0), "town": 0}]
	var L: Array = R.others(S, [], "shrine", 0)
	ok(L.size() == 3, "only this kind and only this town")
	ok(R.nearest(L, Vector2(28, 0), 2).map(func(o): return o.at.x) == [30.0, 10.0], "the nearest two")
	ok(R.tour(L, Vector2(12, 0)).map(func(o): return o.at.x) == [10.0, 0.0, 30.0], "a round: the nearest first, then the nearest from there")
	ok(R.others([], [{"use": "olive_press", "town": 0, "m": Vector2(3, 3), "kind": "house"}, {"use": "home", "town": 0, "m": Vector2.ZERO, "kind": "house"}], "olive_press", 0).size() == 1, "an olive press is a house")
	print("%d checks, %d failed" % [n, bad])
	quit(1 if bad > 0 else 0)
