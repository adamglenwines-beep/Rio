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
		ok("three to choose from: " + size, Fills.cfg.fills.values().filter(func(F): return F.size == size and str(F.get("where", "inland")) != "shore").size() == 3)
		ok("by the sea two to choose from: " + size, Fills.cfg.fills.values().filter(func(F): return F.size == size and str(F.get("where", "inland")) in ["shore", "both"]).size() == 2)
	for k in ["hint", "none", "steep", "sea", "can", "own", "built", "gone", "way", "coin", "stone", "bin"]:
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
	shore()
	one_level()
	print("gaps_test: %d checks, %d failed" % [checks, failed])
	quit(1 if failed > 0 else 0)


## Adam, 28 Dec 2026: "Nothing should appear there, it's too close to the ocean." No gap near the water, on the real island.
func shore() -> void:
	PlotField.land = "island"
	PlotField.hill = true
	ok("the island is there", Island.ready())
	var S: Dictionary = Fills.cfg.sea
	var near := 0
	var far := 0
	var wrong := 0
	var shy := 0
	for ix in range(-150, 150, 3):
		for iz in range(-150, 150, 3):
			var p := Vector2(ix, iz)
			var h := PlotField.height_raw(p.x, p.y)
			var d := Island.coast(p.x, p.y)
			if h <= 0.0 or d > 30.0:
				continue
			var wet := false                                         # is there water within the distance? (looked for more finely than the rule does)
			for k in 48:
				for r in range(1, 25):
					var q := p + Vector2.from_angle(TAU * k / 48.0) * float(S.off) * r / 24.0
					if d < 12.0 and PlotField.height_raw(q.x, q.y) <= 0.0:
						wet = true
			var says := Ground.by_the_sea(p, S, Callable(), float(S.wall))
			near += 1 if wet else 0
			far += 0 if wet else 1
			if not says and (wet or h < float(S.high) and d < float(S.shore)):
				wrong += 1
			if says and d > float(S.off) + float(S.wall) + 2.0 and h > float(S.high) + 0.5:
				shy += 1
	ok("spots near the water and further off were looked at", near > 100 and far > 100, "%d, %d" % [near, far])
	ok("nothing within %.0f m of the water, nor where the waves wet it" % float(S.off), wrong == 0, "%d of %d" % [wrong, near])
	ok("ground further off is not refused", shy == 0, "%d of %d" % [shy, far])
	# at a quay the water begins at its edge
	var shore_ := Vector2.INF
	for ix in range(0, 1500):
		var p := Vector2(ix * 0.1, 20.0)
		if PlotField.height_raw(p.x, p.y) > float(S.high) and PlotField.height_raw(p.x + float(S.off) - 1.0, p.y) < 0.0:
			shore_ = p
	ok("a spot for a quay was found", shore_.is_finite())
	if shore_.is_finite():
		ok("behind a deep quay the shore under it does not count", Ground.by_the_sea(shore_, S) and not Ground.by_the_sea(shore_, S, func(q: Vector2) -> bool: return q.distance_to(shore_) < 30.0))
	# a pocket between two houses that runs down to the water: only what lies away from it is left, and what stands across the water shuts nothing in
	var g := Ground.new(null, Fills.cfg)
	var n := 40
	var map := PackedByteArray()
	map.resize(n * n)
	for iz in n:
		for ix in n:
			if ix < 15 or ix > 24 or iz < 3:
				map[iz * n + ix] = 2                                  # a house on each side, one behind
			elif iz > 20:
				map[iz * n + ix] = Ground.SEA
			if iz > 34:
				map[iz * n + ix] = 2                                  # a boathouse across the water
	g._w = {"mid": Vector2.ZERO, "n": n, "from": Vector2(-10, -10), "map": map, "solid": []}
	for part in 16:
		g._shut_in(part)
	ok("in the water: nothing", g._find(Vector2(0, 4)).has("sea"))
	ok("no look goes across the water", int(g._w.hits[19 * n + 20]) < int(g._w.hits[10 * n + 20]) and int(g._w.hits[19 * n + 20]) <= 5, "%d, %d" % [g._w.hits[19 * n + 20], g._w.hits[10 * n + 20]])
	# the shore: a gap of its own up to the water, and nothing of it belongs to the gap inland
	for iz in range(12, 21):
		for ix in range(15, 25):
			map[iz * n + ix] = Ground.SHORE
	g._w = {"mid": Vector2.ZERO, "n": n, "from": Vector2(-10, -10), "map": map, "solid": []}
	for part in 16:
		g._shut_in(part)
	for e in [["the shore", Vector2(0, -2), true, -4.0, 0.5], ["inland", Vector2(0, -6), false, -8.5, -4.0]]:
		g._w.erase("half")
		ok(e[0] + ": it is a gap", g._find(e[1]).has("wait") and g._w.has("half"))
		if g._w.has("half"):
			var B := Quay.box_of(g._w.half[1])
			ok(e[0] + ": which kind", g._w.half[3] == e[2])
			ok(e[0] + ": from where to where", B.position.y >= e[3] - 0.01 and B.end.y <= e[4] + 0.01, str(B))
	# the water's edge itself is never shore
	var E: Dictionary = Fills.cfg.water
	var wet_ones := 0
	for ix in range(-150, 150, 3):
		for iz in range(-150, 150, 3):
			var p := Vector2(ix, iz)
			if PlotField.height_raw(p.x, p.y) < float(E.high) and Island.coast(p.x, p.y) < float(E.shore) and not Ground.by_the_sea(p, E, Callable(), float(E.wall)):
				wet_ones += 1
	ok("no spot in the water or lower than it may be is ground to fill", wet_ones == 0, str(wet_ones))
	PlotField.land = "flat"
	PlotField.hill = false


## FLAT1: the flat cobbles: one floor on flat and sloping ground, none where it is too steep; the other fillings are laid out as before.
func one_level() -> void:
	ok("flat cobbles: nothing stands on them, the price of the court", Fills.cfg.fills.flat.things.is_empty() and Fills.price("flat", 40.0) == Fills.price("court", 40.0))
	var most := float(Fills.cfg.ground.one_level)
	PlotField.land = "island"
	PlotField.hill = true
	var ground := Ground.new(null, Fills.cfg)
	ground._w = {"solid": []}
	var seen := {"flat": 0, "sloping": 0, "steep": 0}
	for ix in range(-140, 140, 9):
		for iz in range(-140, 140, 9):
			var w := 7.0 if (ix + iz) % 2 == 0 else 2.6               # (a larger gap, and a small pocket)
			var size := w * w * 6.0 / 7.0
			var P := PackedVector2Array([Vector2(ix, iz), Vector2(ix + w, iz), Vector2(ix + w, iz + w * 6.0 / 7.0), Vector2(ix, iz + w * 6.0 / 7.0)])
			if Array(P).any(func(p): return PlotField.height(p.x, p.y) < 1.0):
				continue
			var old := {"at": P[0], "area": size, "poly": P, "why": "", "todo": 4}
			ground.plan(old)
			var before := str(old)
			var g := Ground.anew(old, true)
			ground.plan(g)
			ok("the other fillings' floors are not touched", str(old) == before)
			var kind := "flat" if g.fall < 0.45 else ("sloping" if g.fall <= most else "steep")
			seen[kind] += 1
			if kind == "steep":
				ok("too steep for one level, and it says why", g.floors.is_empty() and Tool.too_steep(g).contains("%.1f m" % most))
				continue
			ok("one floor, no steps: " + kind, g.floors.size() == 1 and g.steps.is_empty() and Tool.too_steep(g) == "")
			if g.floors.size() != 1:
				continue
			ok("the whole gap: " + kind, absf(Suits.size_of(g.floors[0].poly) - size) < 0.5)
			if str(old.why) == "":
				ok("the outline round the other fillings' floors", absf(Suits.size_of(Ground.whole(old.floors)) - size) < 1.5, str(Suits.size_of(Ground.whole(old.floors))))
			Levelling.stands = Fills.pads({"floors": g.floors})
			Levelling.pads_new()
			for u: Vector2 in [Vector2(1.5, 1.5), Vector2(3.5, 3), Vector2(5.5, 4.5)]:
				ok("what stands on it stands on the cobbles", absf(Levelling.apply(ix + u.x * w / 7.0, iz + u.y * w / 7.0, PlotField.height_raw(ix + u.x * w / 7.0, iz + u.y * w / 7.0)) - float(g.floors[0].y)) < 0.02)
			Levelling.stands = []
			Levelling.pads_new()
			Fills.reset()
			Fills.add({"fill": "flat", "at": P[0], "area": size, "coin": 30, "stone": 7, "parts": {}, "town": 0, "seed": 1, "floors": g.floors, "steps": [], "open": g.open, "rows": [], "things": []})
			var was: Dictionary = Fills.made[0]
			Fills.from_save(JSON.parse_string(JSON.stringify(Fills.to_save())))
			ok("saved and loaded", Fills.made.size() == 1 and Fills.made[0].fill == "flat" and Fills.made[0].floors[0].poly.size() == was.floors[0].poly.size() and is_equal_approx(Fills.made[0].floors[0].y, was.floors[0].y))
			Fills.reset()
	print("  one level, spots tried: ", seen)
	for k in seen:
		ok("there is %s ground to try it on" % k, seen[k] > 0)
