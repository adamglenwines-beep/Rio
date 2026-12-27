extends SceneTree
## K7, step 4 (26 Dec 2026): the islands start without terraces and without what grew on them (data/ground.json -> start_terraces).
##   godot --headless --path godot -s tests/bare_map_test.gd
var fails := 0
var good := 0

func ok(what: String, yes: bool, more := "") -> void:
	if yes:
		good += 1
	else:
		fails += 1
		print("FAIL: %s %s" % [what, more])


func _init() -> void:
	PlotField.land = "island"
	PlotField.hill = true
	Island.ready()
	PlotField.valley_parts(0.0, 0.0)
	Terraces.ready()
	Trades.ready()
	var S: Dictionary = Island._ground().start_terraces
	ok("the switch is off", not Island.old_terraces())
	ok("all four islands are read", Island.isles.size() == 4)
	for s in Island.isles:
		var file := FileAccess.get_file_as_bytes("res://data/islands/" + _file(s))
		var raw := file.slice(0, s.n * s.n * 4).to_float32_array()
		ok("%s: the hill is the file's own, before terraces" % s.name, raw == s.h)
		ok("%s: terraced nowhere" % s.name, (s.tw as PackedFloat32Array).size() == s.n * s.n and not Array(s.tw).any(func(t) -> bool: return t != 0.0))
		for kind in S.with:
			ok("%s: no %s" % [s.name, kind], Island.resources(kind, Island.index_of(s.name)).is_empty())
	ok("the woods, the stone and the clay are still there", not Island.resources("woods").is_empty() and not Island.resources("stone").is_empty() and not Island.resources("clay").is_empty())
	ok("what a terrace can be planted with is what the map no longer has", S.with == Terraces.cfg.crops.order.filter(func(k) -> bool: return k != ""))
	# the ground stands as high as the bare hill, and nobody finds anything to grow
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	var worst := 0.0
	for t in 3000:
		var p := Vector2(rng.randf_range(-190, 190), rng.randf_range(-190, 190))
		worst = maxf(worst, absf(PlotField.height(p.x, p.y) - PlotField.bare_height(p.x, p.y)))
	ok("3000 spots of Capraia stand on the bare hill", worst < 1e-3, "(%.3f m off)" % worst)
	for trade in ["lemon_grower", "winemaker", "olive_grower"]:
		var why := Trades.can(trade, INF, PlotField.near_dists(Vector2(92, -18)))
		ok("no %s on the bare map, and the words lead to the Terraces tool" % trade, why.contains("Terraces tool") and why.contains("70 m"), why)
	# beside the cove where a game begins there is room for walls: within a grower's 70 m of the shore lane
	var spots := 0
	for x in range(-60, 14, 6):
		for z in range(-60, 60, 6):
			var at := Terraces.snap(Vector2(92 + x, -18 + z))
			if at.is_empty():
				continue
			var d := Terraces.Draft.new(at.at, Callable(), at.K)
			if d.why == "" and (d.along(0, 16.0).ok or d.along(1, 16.0).ok):
				spots += 1
	ok("walls can stand on the hill above the first lane", spots >= 40, "(%d spots)" % spots)
	_small()
	print("Bare map: %d checks, %d failed" % [good + fails, fails])
	quit(0 if fails == 0 else 1)


## A planted terrace nobody can work (a new player's first wall is short): the refusal says what is wrong with it, not that nothing grows anywhere.
func _small() -> void:
	var at := Terraces.snap(Vector2(72, 0))
	var plan := {}
	for x in range(-60, 14, 3):                                # a short wall with little flat ground behind it
		for z in range(-60, 60, 6):
			at = Terraces.snap(Vector2(92 + x, -18 + z))
			if at.is_empty() or not plan.is_empty():
				continue
			var P := Terraces.Draft.new(at.at, Callable(), at.K).along(0, 7.0)
			if P.ok:
				var w := Terraces.add(P, {"crop": "lemons"})
				if Terraces.lack(w) == "small" and Terraces.sown_area(w) == Terraces.area(w):      # (O13: not one on red ground)
					plan = P
				else:
					Terraces.remove(w.id)
	ok("a wall of 7 m can be too small for a family", Terraces.walls.size() == 1)
	if Terraces.walls.is_empty():
		return
	var w: Dictionary = Terraces.walls[0]
	var home: Vector2 = w.line[0] + Vector2(20, 0)
	var said := Trades.can("lemon_grower", INF, PlotField.near_dists(home))
	ok("the refusal says it is too small, with the numbers", said.contains("too small") and said.contains("%d m²" % roundi(Terraces.area(w))) and said.contains("40 m²"), said)
	ok("vines still grow nowhere", Trades.can("winemaker", INF, PlotField.near_dists(home)).contains("nowhere"))
	var far := Trades.can("lemon_grower", INF, PlotField.near_dists(w.line[0] + Vector2(120, 0)))
	ok("a house too far from it hears how far it is", far.contains("m away") and not far.contains("nowhere"), far)
	Terraces.remove(w.id)
	ok("pulled down: they grow nowhere again", Trades.can("lemon_grower", INF, PlotField.near_dists(home)).contains("nowhere"))
	# one that was big enough, and the town built over it
	for x in range(-60, 14, 3):
		var s2 := Terraces.snap(Vector2(92 + x, -18))
		if s2.is_empty() or not Terraces.walls.is_empty():
			continue
		var P := Terraces.Draft.new(s2.at, Callable(), s2.K).along(0, 28.0)
		if P.ok:
			w = Terraces.add(P, {"crop": "lemons"})
			if not Terraces.workable(w):
				Terraces.remove(w.id)
	home = w.line[0] + Vector2(10, 0)
	ok("a long one feeds a family", Trades.can("lemon_grower", INF, PlotField.near_dists(home)) == "")
	Terraces.measure(w, func(_p) -> String: return "house")
	said = Trades.can("lemon_grower", INF, PlotField.near_dists(home))
	ok("built over: the refusal says so", said.contains("the town stands on") and said.contains(" 0 m² are still free"), said)
	Terraces.measure(w, func(_p) -> String: return "")
	ok("the town gone: a family can work there again", Trades.can("lemon_grower", INF, PlotField.near_dists(home)) == "")


func _file(s: Dictionary) -> String:
	var f := str(s.cfg.file)
	var gentler := f.get_basename() + "_sea1.bin"
	return gentler if Island.sea_shelf() and FileAccess.file_exists("res://data/islands/" + gentler) else f
