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
	Fertility.everywhere = true                                # (O13: what grows where has a test of its own)
	_rows()
	_short()
	_over()
	_ways()
	_growers()
	_kept()
	_soil()
	Terraces.reset()
	print("Terrace crops: %d checks, %d failed" % [good, fails])
	quit(0 if fails == 0 else 1)


## NUM1: a wall whose ground is wrong for what is planted there: that is what is said (never "make it longer"), with a crop that does grow there.
func _soil() -> void:
	Fertility.everywhere = false
	Terraces.reset()
	var rng := RandomNumberGenerator.new()
	rng.seed = 8
	var kinds := Fertility.kinds().filter(func(k): return Terraces.is_crop(str(k)))
	var n := 0
	var some := 0
	var bad := PackedStringArray()
	for t in 4000:
		if n >= 25:
			break
		var plan := plan_at(Vector2(rng.randf_range(-120, 120), rng.randf_range(-170, 170)), rng.randf_range(12, 34))
		if not plan.ok or not Terraces.joins(plan).is_empty():
			continue
		var w := Terraces.add(plan, {"crop": str(kinds[t % kinds.size()])})
		w["built"] = 1.0
		if Terraces.area(w) < 30.0 or Terraces.sown_area(w) >= 1.0 or Terraces.workable(w):
			if Terraces.lack(w) == "soil" and Terraces.sown_area(w) >= 1.0:
				bad.append("said of good ground: %s" % w.crop)
			Terraces.reset()
			continue
		n += 1
		var L: Dictionary = Terraces.lacks(w.line[0]).get(str(w.crop), {})
		var best := Terraces.best_crop(w)
		some += 1 if best != "" else 0
		if Terraces.lack(w) != "soil" or str(L.get("why", "")) != "soil":
			bad.append("%s: %s" % [w.crop, Terraces.lack(w)])
		if best != "" and (best == str(w.crop) or float(Fertility.of_wall(w, best).sown) < float(Terraces.cfg.crops.least_area)):
			bad.append("%s instead of %s?" % [best, w.crop])
		if best != "" and not str(L.get("best", "")).to_lower().contains(str(Terraces.crop_of(best).what)):
			bad.append("does not name %s: %s" % [best, L])
		var say := Trades.lack_words(str(Terraces.crop_of(str(w.crop)).trade), {"lacks": {str(w.crop): L}})
		if say.contains("longer") or say.contains("{") or say == "":
			bad.append(say)
		if n == 1:
			print("Wrong ground: ", say)
		Terraces.reset()
	print("Wrong ground: %d walls, on %d of them another crop grows" % [n, some])
	ok("a crop that does not grow in the ground is said to be the reason", n >= 10 and some > 0 and bad.is_empty(), str(bad.slice(0, 4)))
	Fertility.everywhere = true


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
	ok("no wall stays without a tree", none == 0, str(none))
	ok("trees keep from the edge", worst.edge > 0.35, str(worst.edge))
	ok("and from the rise behind", worst.back > 0.6, str(worst.back))
	ok("they stand on the flat", worst.under > -0.45, str(worst.under))
	ok("and apart from each other", worst.apart > 0.7, str(worst.apart))
	Terraces.reset()


## Every short wall that fits the hill, on all the islands: none is planted and stays empty, and what is promised is there: a tree, two from 8 m on.
func _short() -> void:
	for kind in ["lemons", "olives"]:
		var n := 0
		var none := 0
		var one := 0
		var away := 0.0
		for long: float in [6.0, 8.0, 10.0, 13.0]:
			for i in Island.isles.size():
				var s: Dictionary = Island.isles[i]
				for x in range(int(s.at.x - s.half), int(s.at.x + s.half), 11):
					for y in range(int(s.at.y - s.half), int(s.at.y + s.half), 11):
						if PlotField.bare_height(x, y) < 1.5:
							continue
						var d := Terraces.Draft.new(Vector2(x, y), Callable())
						if d.why != "":
							continue
						var P := d.along(0, long)
						if not P.ok:
							continue
						var w := Terraces.add(P, {"crop": kind})
						var R := Terraces.rows(w)
						n += 1
						none += int(R.is_empty())
						one += int(R.size() == 1 and P.long >= 8.0)
						if R.size() == 1:
							away = maxf(away, absf(float(R[0].s) - float(w.len) * 0.5))
						if Terraces.workable(w) and (Terraces.fields(w).is_empty() or Terraces.fields(w).all(func(q): return q.spots.is_empty())):
							ok("a family that can work there has a spot to pick at", false, "%s %s %.0f" % [kind, str(Vector2(x, y)), P.long])
						Terraces.remove(w.id)
		print("  short walls with %s: %d, none empty %s, one tree on 8 m or more %d, a lone tree at most %.1f m from the middle" % [kind, n, none == 0, one, away])
		ok("walls enough", n > 150, str(n))
		ok("no short terrace with %s is without a tree" % kind, none == 0, str(none))
		ok("hardly a lone tree on 8 m or more", one <= n / 12, "%d of %d" % [one, n])
	Terraces.reset()


## What the town builds on a terrace is taken from it: the ground, the trees that stood there, and at last the work.
func _over() -> void:
	for kind in ["lemons", "vines"]:
		var w := Terraces.add(plan_at(Vector2(84, 20), 30.0), {"crop": kind})
		var all := Terraces.area(w)
		var a: Vector2 = w.line[0]
		var b: Vector2 = w.line[w.line.size() - 1]
		var along := (b - a).normalized()
		var till := func(share: float) -> Callable:                # a house over the first part of it
			return func(p: Vector2) -> String: return "house" if share > 0.0 and (p - a).dot(along) < share * a.distance_to(b) else ""
		Terraces.measure(w, till.call(0.0))
		var spots := Terraces.fields(w).size()
		ok("nothing built: all of it is free (%s)" % kind, Terraces.free_area(w) == all and Terraces.workable(w) and w.over.is_empty())
		ok("a house over a third of it: noticed", Terraces.measure(w, till.call(0.4)))
		ok("not noticed twice", not Terraces.measure(w, till.call(0.4)))
		ok("the ground is less", Terraces.free_area(w) < all * 0.8 and Terraces.free_area(w) > 40.0, "%.0f of %.0f" % [Terraces.free_area(w), all])
		ok("a family still works on the rest", Terraces.workable(w) and Terraces.fields(w).size() < spots)
		ok("and nowhere in the house", Terraces.fields(w).all(func(q): return (q.at - a).dot(along) > 0.35 * a.distance_to(b) and q.spots.all(func(z): return (z - a).dot(along) > 0.4 * a.distance_to(b))))
		if kind == "lemons":
			ok("he picks beside a tree that stands", Terraces.fields(w).all(func(q): return q.spots.all(func(z): return Terraces.rows(w).any(func(t): return Terraces.stands(t) and t.at.distance_to(z) < 1.3))))
		Terraces.measure(w, till.call(0.95))
		ok("houses over all of it: nobody works there", not Terraces.workable(w) and Terraces.fields(w).is_empty() and not PlotField.near_dists(Vector2(84, 20)).get(kind, INF) < 1.0)
		Terraces.measure(w, till.call(0.0))
		ok("the houses gone: as it was", Terraces.workable(w) and Terraces.fields(w).size() == spots)
		Terraces.remove(w.id)
	Terraces.reset()


## Walls of 20, 30 and 50 m, and two one above the other: from twenty doors round each to a tree on it, nobody goes up a wall. (Straight over the hill, no lanes.)
func _ways() -> void:
	for d in [Households, Towns, Levelling, LaneStone, Routes, Boatyard, FootWays, HarbourMaster, Piers]:
		d.ready()
	var f := PlotField.new()
	f.plots.clear()
	f.walk_map()
	var ft := f.feet()
	var at := Vector2(84, 20)
	for piece in [[20.0], [30.0], [50.0], [30.0, 30.0]]:
		Terraces.reset()
		var K: int = Terraces.snap(at).K
		for i in piece.size():
			Terraces.add(plan_at(at, piece[i], K + i), {"crop": "lemons"})
		var n := 0
		var led := 0
		var most := 0.0
		var ms := 0.0
		for w in Terraces.walls:
			var spots := []
			for q in Terraces.fields(w):
				spots.append_array(q.spots)
			var doors := 0
			for i in 80:
				if doors == 20:
					break
				var low := -Terraces.grad(0, at).normalized()        # (from below and from beside it)
				var door: Vector2 = at + low.rotated(((i * 7) % 20 - 9.5) / 9.5 * 1.7) * (10.0 + 2.7 * (i % 9))
				if PlotField.height(door.x, door.y) < 0.6 or not Terraces.wall_at(door).is_empty():
					continue
				doors += 1
				var t0 := Time.get_ticks_usec()
				var straight := PackedVector2Array([door, spots[i % spots.size()]])
				var way := ft.round_terraces(straight)
				ms = maxf(ms, (Time.get_ticks_usec() - t0) / 1000.0)
				n += 1
				led += int(way != straight)
				var up := 0.0
				for k in way.size() - 1:
					up = maxf(up, ft.rise_of(way[k], way[k + 1]))
				most = maxf(most, up)
				if up > 0.9:
					print("  up a wall: from %s to %s: %.1f m in a metre, way %s" % [door.round(), way[-1].round(), up, Array(way).map(func(q): return q.round())])
				ok("he starts and ends where he should", way[0] == door and way[-1] == straight[1])
		print("  walls %s (%s m): %d ways, %d led round, at most %.2f m up in a metre, the longest search %.0f ms" % [piece, Terraces.walls.map(func(w): return roundi(w.len)), n, led, most, ms])
		ok("enough ways", n >= 20 and led >= 10, "%d %d" % [n, led])
		ok("nobody climbs a wall", most <= 0.9, "%.2f" % most)
	Terraces.reset()
	f.free()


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
