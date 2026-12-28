extends SceneTree
## N14, N15: the filled gaps: what suits where, where things may stand, the prices, the list and what is saved of it, the level ground under them. No town is played.
##   godot --headless --path godot -s tests/gaps_test.gd
const Fills := preload("res://scripts/gap_fills.gd")
const Tool := preload("res://scripts/gap_tool.gd")
const Ground := preload("res://scripts/gap_ground.gd")
var checks := 0
var failed := 0


func ok(what: String, good: bool, more := "") -> void:
	checks += 1
	if not good:
		failed += 1
		print("  FAILED: %s %s" % [what, more])


func _init() -> void:
	Fills.ready()
	Suits.ready()
	for size in ["small", "large"]:
		ok("three to choose from: " + size, Fills.cfg.fills.values().filter(func(F): return F.size == size).size() == 3)
	for k in ["hint", "none", "steep", "can", "own", "built", "gone", "way", "coin", "stone", "bin"]:
		ok("a word for " + k, Fills.words(k).length() > 2)
	# every thing it asks for is in the game, every tag is known
	for fill in Fills.cfg.fills:
		var F: Dictionary = Fills.cfg.fills[fill]
		for tag in F.speaks:
			ok("%s: the tag %s is known" % [fill, tag], tag == "base" or Suits.cfg.tags.has(tag))
		for W in F.things:
			if str(W.p).begins_with("tree:"):
				continue
			for v in (W.v if W.get("v") is Array else [W.get("v", "")]):
				ok("%s: %s %s is a thing of the game" % [fill, W.p, v], PropKit.size(str(W.p), str(v)).length() > 0.05)
	# what suits comes first
	var small := ["pots", "gear", "lemon"]
	var speaks := func(k): return Fills.cfg.fills[k].speaks
	ok("by the harbour the fishing gear", Suits.sorted(small, speaks, {"sea": 1.0})[0] == "gear")
	ok("by a piazza the pots and the bench", Suits.sorted(small, speaks, {"social": 1.0})[0] == "pots")
	ok("among gardens the lemon tree", Suits.sorted(small, speaks, {"green": 1.0})[0] == "lemon")
	# where things stand: on the ground, off what stays free, the same again with the same seed
	var floors := [{"poly": PackedVector2Array([Vector2(0, 0), Vector2(5, 0), Vector2(5, 3), Vector2(0, 3)]), "y": 2.0}]
	var walls := [[Vector2(0, 0), Vector2(5, 0), Vector2(0, 1), 0]]
	var keep := [Suits.box(Vector2(2.5, 0.6), Vector2(0, 1), Vector2(1.2, 1.2))]
	for fill in small:
		for seed_ in 12:
			var A := Suits.stand(floors, walls, keep, Fills.cfg.fills[fill].things, {"sea": 0.8}, seed_)
			var B := Suits.stand(floors, walls, keep, Fills.cfg.fills[fill].things, {"sea": 0.8}, seed_)
			ok("%s: the same seed, the same things" % fill, str(A) == str(B))
			var shapes := A.map(func(t): return Tool._round(t, 0.0))
			for i in A.size():
				ok("%s: %s stands on its ground" % [fill, A[i].p], Array(shapes[i]).all(func(p): return Geometry2D.is_point_in_polygon(p, floors[0].poly)) and is_equal_approx(float(A[i].y), 2.0))
				ok("%s: %s keeps the way free" % [fill, A[i].p], not Suits.meet(shapes[i], keep[0]))
				for j in i:
					ok("%s: %s and %s do not touch" % [fill, A[i].p, A[j].p], not Suits.meet(shapes[i], shapes[j]))
	# the price
	ok("a larger one costs more", Fills.price("court", 60.0)[0] > Fills.price("court", 20.0)[0] and Fills.price("court", 60.0)[1] > Fills.price("court", 20.0)[1])
	# the list, saved and loaded, and the level ground
	var m := {"fill": "court", "at": Vector2(2.5, 1.5), "area": 15.2, "coin": 12, "stone": 3, "parts": {"0": 3}, "town": 0, "seed": 77, "floors": floors, "steps": [[Vector2(1, 1), Vector2(0, 1), 2, 0.5, 2.0]],
		"open": [[true, Vector2(2.5, 3), Vector2(0, 1), 0]], "rows": [[Vector2(0, 0), Vector2(1, 0), 2.0, "chard"]], "things": [{"p": "pot_a", "v": "", "at": Vector2(1, 1), "y": 2.0, "yaw": 90.0, "s": 1.0}]}
	Fills.reset()
	Fills.add(m)
	ok("the one that lies here", not Fills.at(Vector2(1, 1)).is_empty() and Fills.at(Vector2(9, 9)).is_empty())
	ok("a building over it, and one beside it", Ground.over(m.floors, Suits.box(Vector2(4, 2), Vector2.DOWN, Vector2.ONE)) and not Ground.over(m.floors, Suits.box(Vector2(8, 2), Vector2.DOWN, Vector2.ONE)))
	Levelling.stands = Fills.pads(m)
	Levelling.pads_new()
	ok("its ground is level", is_equal_approx(Levelling.apply(2.0, 1.0, 1.3), 2.0) and is_equal_approx(Levelling.apply(8.0, 1.0, 1.3), 1.3))
	Levelling.stands = []
	Levelling.pads_new()
	var saved: Array = JSON.parse_string(JSON.stringify(Fills.to_save()))
	Fills.from_save(saved)
	var w: Dictionary = Fills.made[0]
	ok("it is saved whole", w.floors[0].poly == m.floors[0].poly and w.steps == m.steps and w.open == m.open and w.rows == m.rows and w.things == m.things and int(w.coin) == 12 and int(w.seed) == 77, str(w))
	Fills.from_save([{"fill": "not one of ours"}])
	ok("what is not known is left out", Fills.made.is_empty())
	Fills.reset()
	print("gaps_test: %d checks, %d failed" % [checks, failed])
	quit(1 if failed > 0 else 0)
