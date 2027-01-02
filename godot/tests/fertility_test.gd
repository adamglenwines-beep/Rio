extends SceneTree
## O13: what grows where (scripts/fertility.gd): Adam's table, room for a town's crops at every spring, planting and the harvest.
##   godot --headless --path godot -s tests/fertility_test.gd
const F := preload("res://scripts/fertility.gd")
const T := preload("res://scripts/trades.gd")
var bad := 0
var said := 0


func ok(what: String, yes: bool, more := "") -> void:
	said += 1
	if not yes:
		bad += 1
	print("%s: %s%s" % ["ok" if yes else "FAIL", what, "" if more == "" else " (" + more + ")"])


## A wall of about `long` metres round a spot.
func plan_at(at: Vector2, long: float) -> Dictionary:
	var mid := Terraces.snap(at)
	if mid.is_empty():
		return {"ok": false}
	var back := Terraces.run(mid, false, long * 0.5)
	var on := Terraces.run(mid, true, long * 0.5)
	return Terraces.Draft.new(back[-1], Callable(), mid.K).to(on[-1])


func _init() -> void:
	Terraces.ready()
	T.ready()
	F.ready()
	Households.ready()
	PlotField.land = "island"
	Island.ready()
	Terraces.map_ready()
	# the table: island -> [olives, vines, lemons, salt]
	var table := {"capraia": [0, 1, 1, 0], "gorgona": [1, 2, 0, 0], "palmaria": [1, 0, 2, 2], "giannutri": [2, 1, 0, 2]}
	for isle in table:
		var i := Island.index_of(isle)
		ok("the table: %s" % isle, F.kinds().map(func(k) -> int: return F.on_isle(i, k)) == table[isle], str(F.kinds().map(func(k) -> int: return F.on_isle(i, k))))
	# the land itself
	var t0 := Time.get_ticks_usec()
	var P := F.make_picture()
	print("the picture: %d x %d spots, %.0f ms" % [P.w, P.h, (Time.get_ticks_usec() - t0) / 1000.0])
	# (v1.602: measured on flats of up to 14 m, as before TERR1. Flats of up to 21 m only add gentler ground: at Giannutri's third spring 37 m where there was none, good for olives and not for vines)
	var most_deep: float = Terraces.cfg.limits.most_deep
	Terraces.cfg.limits.most_deep = 14.0
	for i in Island.isles.size():
		var s: Dictionary = Island.isles[i]
		var springs: Array = Island.springs(i) if i > 0 else (Households.cfg.springs.island as Array).map(func(q) -> Vector2: return Vector2(q[0], q[1]))
		var land := 0
		var n := {}
		for z in range(0, int(s.n), 2):
			for x in range(0, int(s.n), 2):
				if s.h[z * int(s.n) + x] > 0.6:
					land += 1
					for k in F.kinds():
						var l := F.level_of(F.value_on(i, k, Vector2(x, z) - Vector2(s.half, s.half)))
						n[k] = n.get(k, [0, 0, 0])
						n[k][l] += 1
		for j in 4:
			var k: String = F.kinds()[j]
			var share: Array = n[k].map(func(c) -> int: return roundi(100.0 * c / land))
			var is_: int = table[str(s.name)][j]
			if k == "salt":
				ok("%s: salt %s" % [s.name, "somewhere" if is_ == 2 else "nowhere"], (int(n[k][2]) * 4 >= 600) == (is_ == 2) and n[k][1] == 0, "%d m2" % (int(n[k][2]) * 4))
			elif is_ == 2:
				ok("%s: %s everywhere, half of it high up" % [s.name, k], n[k][0] == 0 and share[2] >= 60 and share[1] >= 5, "%s %%" % str(share))
			elif is_ == 1:
				ok("%s: %s in some areas" % [s.name, k], share[2] >= 6 and share[1] >= 5 and share[0] >= 40, "none, half, full: %s %%" % str(share))
			else:
				ok("%s: no %s" % [s.name, k], share[0] == 100)
			if k == "salt" or is_ == 0:
				continue
			var walls := []                                    # metres of height line on green ground, within 60 m of each spring
			var any := []                                       # ... and on any ground: where no terrace can stand, none has to be
			for sp in springs:
				walls.append(0.0)
				any.append(0.0)
			for piece in Terraces.may_lines(i, false):
				for q in piece[0].size():
					if piece[1][q]:
						for a in springs.size():
							if (springs[a] as Vector2).distance_to(piece[0][q]) < 60.0:
								any[a] += 0.5
								walls[a] += 0.5 if F.level(k, piece[0][q]) == F.FULL else 0.0
			ok("%s: room for %s near each spring" % [s.name, k], range(springs.size()).all(func(a) -> bool: return walls[a] >= minf(24.0, any[a] * 0.8) or any[a] < 24.0), "metres of wall on green: %s, of any: %s" % [walls, any])
	Terraces.cfg.limits.most_deep = most_deep
	# planting
	var green := plan_at(Vector2(72, 14), 24.0)
	var w := Terraces.add(green, {"crop": "lemons"})
	var W := F.of_wall(w, "lemons")
	ok("a wall on green ground: all of it", W.level == F.FULL and W.sown == Terraces.area(w) and Terraces.workable(w), str(W))
	ok("no olives on it", F.of_wall(w, "olives").level == F.NONE)
	var f := Terraces.fields(w)
	ok("its fields give a full harvest", not f.is_empty() and f.all(func(r) -> bool: return r.soil == 1.0))
	var home: Vector2 = (f[0].at as Vector2) + Vector2(12, 0)
	var near := PlotField.near_dists(home)
	ok("a house beside it", T.supplies("lemon_grower", near) == int(T.cfg.trades.lemon_grower.feeds), str(near))
	# half
	var half := {}
	for a in 72:
		for r in range(18, 38, 2):
			var at := Vector2(72, 14) + Vector2.from_angle(a * TAU / 72.0) * r
			if half.is_empty() and F.level("lemons", at) == F.HALF:
				var p := plan_at(at, 14.0)
				if p.ok and Terraces.joins(p).is_empty():
					var S := Terraces.shape(p)
					var o := F.of_wall(S, "lemons")
					if o.level == F.HALF and o.sown >= 60 and o.sown > Terraces.area(S) - 5.0:
						half = p
	ok("a wall on yellow ground can be found", not half.is_empty())
	Terraces.reset()
	w = Terraces.add(half, {"crop": "lemons"})
	f = Terraces.fields(w)
	near = PlotField.near_dists((f[0].at as Vector2) + Vector2(5, 0)) if not f.is_empty() else {}
	ok("its families get half", F.harvest("lemons", near) == 0.5 and T.supplies("lemon_grower", near) == roundi(float(T.cfg.trades.lemon_grower.feeds) / 2.0), str(near))      # (DEMO-TERR3: 5 now, so 2.5, rounded as the rule does)
	ok("and who asks how the day goes sees it", hash(near) != hash(near.merged({"soil": {"lemons": 1.0}}, true)))
	var both := Terraces.add(green, {"crop": "lemons"})
	near = PlotField.near_dists((f[0].at as Vector2) + Vector2(5, 0))
	ok("with a green one in reach he works there", F.harvest("lemons", near) == 1.0 and near.lemons > 0.0, str(near))
	Terraces.remove(both.id)
	# partly red: nothing grows on the red part
	var part := 0
	Terraces.reset()
	for a in 36:
		var p := plan_at(Vector2(72, 14) + Vector2.from_angle(a * TAU / 36.0) * 34.0, 40.0)
		if not p.ok:
			continue
		var o := Terraces.add(p, {"crop": "lemons"})
		var S := F.of_wall(o, "lemons")
		if S.level > F.NONE and S.sown < Terraces.area(o) * 0.8:
			part += 1
			ok("no tree on red ground, and it does not count", Terraces.rows(o).all(func(t) -> bool: return F.level("lemons", t.at) > F.NONE) and Terraces.free_area(o) == S.sown, "%d of %d m2, %d trees" % [S.sown, Terraces.area(o), Terraces.rows(o).size()])
		Terraces.reset()
	ok("walls half on red ground were looked at", part > 0, str(part))
	print("Fertility: %d checks, %d failed: %s" % [said, bad, "PASS" if bad == 0 else "FAIL"])
	quit(1 if bad > 0 else 0)
