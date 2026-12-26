extends SceneTree
## K7, step 3 (26 Dec 2026): what grows on the player's terraces, and which growers find it (scripts/terraces.gd, trades.gd, uses.gd, gather.gd).
##   godot --headless --path godot -s tests/terrace_crops_test.gd
var fails := 0
var good := 0

func ok(what: String, yes: bool, more := "") -> void:
	if yes:
		good += 1
	else:
		fails += 1
		print("FAIL: %s %s" % [what, more])


func plan_at(at: Vector2, long: float, K := -1, stop := Callable()) -> Dictionary:
	var mid := Terraces.snap(at, K)
	if mid.is_empty():
		return {"ok": false}
	return Terraces.Draft.new(Terraces.run(mid, false, long * 0.5)[-1], stop, mid.K).to(Terraces.run(mid, true, long * 0.5)[-1])


func _init() -> void:
	PlotField.land = "island"
	PlotField.hill = true
	Island.ready()
	PlotField.valley_parts(0.0, 0.0)
	Terraces.ready()
	Trades.ready()
	Uses.ready()
	_rows()
	_growers()
	_kept()
	Terraces.reset()
	print("Terrace crops: %d checks passed, %d failed" % [good, fails])
	quit(0 if fails == 0 else 1)


## Trees on many walls all over the island: on the flat, clear of its edge and of the rise behind, and of each other.
func _rows() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var walls := 0
	var trees := 0
	var none := 0
	var worst := {"edge": INF, "back": INF, "under": INF, "apart": INF, "ms": 0.0}
	for t in 3000:
		if walls >= 60:
			break
		var plan := plan_at(Vector2(rng.randf_range(-120, 120), rng.randf_range(-170, 170)), rng.randf_range(6, 34))
		if not plan.ok or not Terraces.joins(plan).is_empty():
			continue
		var kind: String = ["lemons", "olives"][walls % 2]
		var C := Terraces.crop_of(kind)
		walls += 1
		var w := Terraces.add(plan, {"crop": kind})
		var t0 := Time.get_ticks_usec()
		var R := Terraces.rows(w)
		Terraces.fields(w)
		worst.ms = maxf(worst.ms, (Time.get_ticks_usec() - t0) / 1000.0)
		trees += R.size()
		none += int(R.is_empty())
		if R.is_empty():
			print("  no tree: ", kind, " ", plan.long, " ", plan.deep, " ", w.line[w.line.size() / 2], " area ", Terraces.area(w), " full ", w.w.values().max())
		for i in R.size():
			var at: Vector2 = R[i].at
			for j in i:
				worst.apart = minf(worst.apart, at.distance_to(R[j].at) / float(C.along))
			var g := maxf(Terraces.grad(w.isle, at).length(), 0.05)
			worst.edge = minf(worst.edge, (Terraces.hill(w.isle, at) - w.K * Terraces.H - Terraces.LEAN) / g)
			worst.back = minf(worst.back, ((w.K + 1) * Terraces.H - Terraces.hill(w.isle, at)) / g)
			worst.under = minf(worst.under, PlotField.height(at.x, at.y) - (w.K + 1) * Terraces.H)
	print("  %d walls, %d trees, %d walls with none; least %s" % [walls, trees, none, str(worst)])
	ok("walls enough to say something", walls >= 40, str(walls))
	ok("hardly any wall stays without a tree", none <= walls / 12, str(none))
	ok("trees keep from the edge", worst.edge > 0.35, str(worst.edge))
	ok("and from the rise behind", worst.back > 0.6, str(worst.back))
	ok("they stand on the flat", worst.under > -0.45, str(worst.under))
	ok("and apart from each other", worst.apart > 0.7, str(worst.apart))
	Terraces.reset()


func _growers() -> void:
	# the island as it will be without its own crops
	for s in Island.isles:
		s.cfg.resources = (s.cfg.resources as Array).filter(func(r): return not Terraces.is_crop(str(r.kind)))
	var AT := Vector2(84, 20)
	var home := AT + Vector2(10, 0)
	var near := func() -> Dictionary: return PlotField.near_dists(home)
	for u in ["lemon_grower", "winemaker", "olive_grower"]:
		var why := Trades.can(u, INF, near.call())
		ok("no %s without his terrace, and it says how to get one" % u, why.contains("Terraces tool") and not why.contains("%"), why)
	var w := Terraces.add(plan_at(AT, 30.0), {"crop": "lemons"})
	ok("30 m of wall is enough for a grower", Terraces.workable(w), "%.0f m2" % Terraces.area(w))
	ok("a lemon grower can live beside it", Trades.can("lemon_grower", INF, near.call()) == "", Trades.can("lemon_grower", INF, near.call()))
	ok("a winemaker cannot", Trades.can("winemaker", INF, near.call()) != "")
	ok("it lies as near as it looks", absf(float(near.call().lemons) - _to_flat(w, home)) < 2.5, "%.1f, %.1f" % [near.call().lemons, _to_flat(w, home)])
	var far := Trades.can("lemon_grower", INF, PlotField.near_dists(AT + Vector2(0, -110)))
	ok("too far off: he is told how far", far.contains(" m away") and far.contains("Terraces tool") and not far.contains("%"), far)
	for q in [home, home + Vector2(3, 30), home + Vector2(-60, -20)]:
		var sp = Gather.spot(q, "lemons", Terraces.grounds())
		ok("he picks on the flat of the terrace", sp != null and Terraces.wall_at(sp).get("id", 0) == w.id, str(sp))
		ok("beside a tree, not in it", sp != null and Terraces.rows(w).map(func(t): return (t.at as Vector2).distance_to(sp)).min() > 0.6)
	Terraces.set_built(w.id, 0.5)
	ok("half built nobody works there", Trades.can("lemon_grower", INF, near.call()) != "")
	Terraces.set_built(w.id, 1.0)
	ok("finished they do", Trades.can("lemon_grower", INF, near.call()) == "")
	# his choice stays when the crop goes
	var h := {"m": home, "kind": "main", "floors": 2, "w": 6.0, "near": near.call(), "shore": 30.0}
	ok("the house takes the trade", Uses.choose([h], h, "lemon_grower") == "")
	Uses.assign([h])
	ok("and has it", h.use == "lemon_grower")
	Terraces.set_crop(w.id, "vines")
	h.near = near.call()
	Uses.assign([h])
	ok("replanted with vines: he stays a lemon grower", h.use == "lemon_grower")
	ok("with nowhere to work", Trades.no_ground("lemon_grower", h.near))
	ok("and a winemaker could come", Trades.can("winemaker", INF, h.near) == "")
	Terraces.remove(w.id)
	h.near = near.call()
	ok("pulled down: no vines either", Trades.can("winemaker", INF, h.near) != "")
	ok("a woodcutter is never idle for want of a terrace", not Trades.no_ground("woodcutter", {}))
	Uses.choices = []
	var small := Terraces.add(plan_at(AT, 7.0), {"crop": "olives"})
	ok("a terrace of %d m2 is too small" % Terraces.area(small), Terraces.area(small) >= 40.0 or (Terraces.fields(small).is_empty() and Trades.can("olive_grower", INF, near.call()) != ""))
	Terraces.reset()


func _to_flat(w: Dictionary, p: Vector2) -> float:
	var s: Dictionary = Island.isles[w.isle]
	var d := INF
	for q in w.w:
		if s.h[q] > w.K * Terraces.H and s.h[q] < (w.K + 1) * Terraces.H and w.w[q] > 0.6:
			d = minf(d, (Vector2(q % int(s.n), q / int(s.n)) + (s.at as Vector2) - Vector2(s.half, s.half)).distance_to(p))
	return d


## Made longer, joined, saved and loaded: what grows there.
func _kept() -> void:
	var AT := Vector2(84, 20)
	var mid := Terraces.snap(AT)
	var line := func(a: float, b: float) -> Dictionary:
		return Terraces.Draft.new(Terraces.run(mid, a > 0.0, absf(a))[-1], Callable(), mid.K).to(Terraces.run(mid, b > 0.0, absf(b))[-1])
	var w := Terraces.add(line.call(-12.0, 4.0), {"crop": "lemons"})
	var was := Terraces.rows(w).map(func(t): return t.at)
	var one := Terraces.add(line.call(4.0, 18.0), {"crop": "olives"})
	ok("a wall drawn on from the end of another is one with it", Terraces.walls.size() == 1 and one.id == w.id)
	ok("and its lemons go on", one.crop == "lemons")
	var now := Terraces.rows(one).map(func(t): return t.at)
	var stay := was.filter(func(p): return now.any(func(q): return (q as Vector2).distance_to(p) < 0.8)).size()
	ok("the trees that were there stay (%d of %d), more come (%d)" % [stay, was.size(), now.size()], stay >= was.size() - 1 and now.size() > was.size())
	Terraces.put_back(one, [w])
	ok("taken back: as it was", Terraces.rows(Terraces.walls[0]).map(func(t): return t.at) == was)
	var saved := Terraces.to_save()
	Terraces.from_save(bytes_to_var(var_to_bytes(saved)))
	ok("saved and loaded: the same trees", Terraces.walls.size() == 1 and Terraces.rows(Terraces.walls[0]).map(func(t): return t.at) == was)
	Terraces.set_crop(w.id, "")
	var bare := Terraces.add(line.call(4.0, 18.0), {"crop": "olives"})
	ok("a bare wall drawn on with olives gets olives", bare.crop == "olives")
