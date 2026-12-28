extends SceneTree
## Plan H1: the rules of drawn piers (scripts/piers.gd). godot --headless --path . -s tests/piers_test.gd
var n := 0
var bad := 0

func ok(c: bool, what: String) -> void:
	n += 1
	if not c:
		bad += 1
		print("FAIL: ", what)

func _five_deep(_x: float, _z: float) -> float:
	return -5.0

func _init() -> void:
	Piers.ready()
	# length snaps to whole pieces
	ok(Piers.units(7.2) == 1 and Piers.units(3.0) == 1, "the shortest pier is one length and the head")
	ok(Piers.units(16.8) == 5 and is_equal_approx(Piers.length(5), 16.8), "16.8 m is five lengths, the fixed dock's size")
	ok(Piers.units(17.9) == 5 and Piers.units(18.1) == 6, "a drawn length goes to the nearest whole piece")
	ok(Piers.units(999.0) == int(Piers.cfg.most_units), "never longer than the longest")
	for k in range(1, 12):
		var m := 0
		for c in Piers.chain(k):
			m += int(c)
		ok(m == k, "the pieces of %d lengths add up" % k)
	ok(Piers.chain(5) == [1, 2, 2] and Piers.chain(4) == [2, 2], "4.8 m pieces, and one 2.4 m piece at the start when odd")
	# cost by length
	var c5 := Piers.cost(5, true)
	var c10 := Piers.cost(10, true)
	var b5 := Piers.cost(5, false)
	ok(int(c5.wood) == 14 and int(c5.stone) == 9, "a 16.8 m pier from the shore: 14 wood, 9 stone (got %s)" % str(c5))
	ok(int(c10.wood) > int(c5.wood) and int(c10.stone) > int(c5.stone), "a longer pier costs more")
	ok(int(c10.wood) - int(c5.wood) == 5 * int(Piers.cfg.cost.wood_each), "wood goes up by the same for every length")
	ok(int(b5.stone) == int(c5.stone) - int(Piers.cfg.cost.stone_shore), "a branch pays no stone landing")
	ok(Piers.price(c5) == "14 wood + 9 stone", "the price in words: " + Piers.price(c5))
	var back := Piers.back(c5, 0.5)
	ok(int(back.wood) == 7 and int(back.stone) == 4, "half comes back, rounded down")
	# joining a dock: at (0,0) running +x, walkway 12 m, head to 16.8
	var L := {"at": Vector2.ZERO, "dir": Vector2(1, 0), "walk": 12.0, "len": 16.8}
	var on := Piers.join(L, Vector2(15, 0), Vector2(40, 2))
	ok(str(on.how) == "on" and (on.at as Vector2).is_equal_approx(Vector2(16.8, 0)) and (on.dir as Vector2).is_equal_approx(Vector2(1, 0)), "from the head, drawn outwards: straight on from its end")
	var t := Piers.join(L, Vector2(6.1, 0.4), Vector2(7, 30))
	ok(str(t.how) == "side" and (t.dir as Vector2).is_equal_approx(Vector2(0, 1)) and (t.at as Vector2).is_equal_approx(Vector2(6.0, 1.2)), "from the side: a right angle, from the middle of a 2.4 m bay, at the deck's edge (got %s)" % str(t))
	var t2 := Piers.join(L, Vector2(6.1, 0.4), Vector2(7, -30))
	ok((t2.dir as Vector2).is_equal_approx(Vector2(0, -1)) and (t2.at as Vector2).is_equal_approx(Vector2(6.0, -1.2)), "the other side")
	var hd := Piers.join(L, Vector2(15, 0), Vector2(15, 30))
	ok(str(hd.how) == "side" and (hd.at as Vector2).is_equal_approx(Vector2(14.4, 2.4)), "from the head, drawn sideways: an L from the head's side")
	var skew := Piers.join(L, Vector2(3, 0), Vector2(20, 9))
	ok(absf((skew.dir as Vector2).dot(Vector2(1, 0))) < 0.001, "never at a slant: straight on or a right angle only")
	# on the deck or not
	ok(Piers.dist(L, Vector2(5, 1.0)) == 0.0 and Piers.dist(L, Vector2(5, 3.2)) > 1.9, "the walkway is 2.4 m wide")
	ok(Piers.dist(L, Vector2(14, 2.3)) == 0.0, "the head is 4.8 m wide")
	# shapes: trimmed at the start so it does not touch what it leaves from
	var sh := Piers.shapes(L, 0.0, 0.5)
	ok(sh.size() == 2 and is_equal_approx((sh[0][0] as Vector2).x, 0.5), "its own outline starts half a metre out")
	# harbours: joined things are one
	var A := {"at": Vector2.ZERO, "dir": Vector2(1, 0), "walk": 12.0, "len": 16.8}
	var B := {"at": Vector2(6.0, 1.2), "dir": Vector2(0, 1), "walk": 4.8, "len": 9.6}
	var C := {"at": Vector2(8.4, 10.8), "dir": Vector2(1, 0), "walk": 2.4, "len": 7.2}
	var D := {"at": Vector2(200, 0), "dir": Vector2(1, 0), "walk": 2.4, "len": 7.2}
	var g := Piers.groups([A, B, C, D])
	ok(g[0] == g[1] and g[1] == g[2] and g[3] != g[0], "a dock, a branch and a branch of the branch are one harbour; a far pier is another (got %s)" % str(g))
	# boats steer round a pier
	SeaLanes.ready()
	SeaLanes.setup(_five_deep, Rect2(-100, -100, 200, 200))     # (a named function: SeaLanes keeps it to the end, and a nameless one crashes Godot as it closes; A4)
	var straight := SeaLanes.length(SeaLanes.path(Vector2(-50, 0), Vector2(50, 0)))
	SeaLanes.set_blocks(Piers.shapes({"at": Vector2(0, -40), "dir": Vector2(0, 1), "walk": 72.0, "len": 76.8}, float(Piers.cfg.course_keep)))
	var round := SeaLanes.path(Vector2(-50, 0), Vector2(50, 0))
	ok(SeaLanes.length(round) > straight + 20.0, "a boat goes round a pier across its course (%.0f m, was %.0f)" % [SeaLanes.length(round), straight])
	var through := false
	for i in round.size() - 1:
		for k in 21:
			var q := round[i].lerp(round[i + 1], k / 20.0)
			if absf(q.x) < 1.2 and q.y > -40.0 and q.y < 32.0:
				through = true
	ok(not through, "and its course does not cross the deck")
	ok(SeaLanes.reaches(Vector2(-50, 0), Vector2(50, 0)), "there is still a way")
	var pen := []                                               # a pen: four piers closing a square
	for e in [[Vector2(-20, -20), Vector2(1, 0)], [Vector2(20, -20), Vector2(0, 1)], [Vector2(20, 20), Vector2(-1, 0)], [Vector2(-20, 20), Vector2(0, -1)]]:
		pen.append_array(Piers.shapes({"at": e[0], "dir": e[1], "walk": 36.0, "len": 40.8}, float(Piers.cfg.course_keep)))
	SeaLanes.set_blocks(pen)
	ok(not SeaLanes.reaches(Vector2(0, 0), Vector2(80, 80)), "a boat shut in by piers has no way out")
	SeaLanes.set_blocks([])
	ok(is_equal_approx(SeaLanes.length(SeaLanes.path(Vector2(-50, 0), Vector2(50, 0))), straight), "with the piers gone the straight course is back")
	print("%d checks, %d failed" % [n, bad])
	quit(1 if bad > 0 else 0)
