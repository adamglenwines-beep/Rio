extends SceneTree
## K7: the rules of the player's terraces (scripts/terraces.gd), on the real islands. godot --headless --path godot -s tests/terraces_test.gd
var fails := 0
var good := 0

func ok(what: String, yes: bool, more := "") -> void:
	if yes:
		good += 1
	else:
		fails += 1
		print("FAIL: %s %s" % [what, more])


func bare(p: Vector2) -> float:
	return PlotField.bare_height(p.x, p.y)


## A wall of about `long` metres round the height line nearest `at`.
func wall(at: Vector2, long: float, K := -1) -> Dictionary:
	var mid := Terraces.snap(at, K)
	if mid.is_empty():
		return {"ok": false, "why": "off"}
	var back := Terraces.run(mid, false, long * 0.5)
	var on := Terraces.run(mid, true, long * 0.5)
	return Terraces.Draft.new(back[-1], Callable(), mid.K).to(on[-1])


## Heights over a field of spots round a place.
func heights(at: Vector2, r := 30.0, step := 0.71) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	var n := int(2.0 * r / step)
	for iz in n:
		for ix in n:
			out.append(PlotField.height(at.x - r + ix * step, at.y - r + iz * step))
	return out


func far_apart(a: PackedFloat32Array, b: PackedFloat32Array) -> float:
	var d := 0.0
	for i in a.size():
		d = maxf(d, absf(a[i] - b[i]))
	return d


func _init() -> void:
	PlotField.land = "island"
	PlotField.hill = true
	Island.ready()
	PlotField.valley_parts(0.0, 0.0)
	Terraces.ready()
	var H := Terraces.H
	var L: Dictionary = Terraces.cfg.limits
	var AT := Vector2(84, 20)
	_line_rules(AT)
	# ---- one wall: foot, face, flat, back edge, ends
	var before := heights(AT)
	var plan := wall(AT, 34.0)
	ok("a wall of 34 m can stand at (84, 20)", plan.ok, str(plan.get("why")))
	ok("it is about 34 m", absf(plan.long - 34.0) < 1.0, "%.1f" % plan.long)
	ok("stone: one for 4 m", plan.stone == ceili(plan.long / 4.0 - 0.01), str(plan.stone))
	var w := Terraces.add(plan)
	var E: float = w.K * H
	var flat := 0
	var off := 0.0
	var low := 0.0
	var high := 0.0
	var other := 0.0
	for iz in 200:
		for ix in 200:
			var p := AT + Vector2(ix - 100, iz - 100) * 0.313
			var h := bare(p)
			var y := PlotField.height(p.x, p.y)
			var s := Terraces.spot(p)
			low = maxf(low, h - y)
			high = maxf(high, y - h)
			if s.x > 0.999 and h > E + Terraces.LEAN + 0.06 and h < E + H - 0.06:
				flat += 1
				off = maxf(off, absf(y - E - H))
			if s.x <= 0.0:
				other = maxf(other, absf(y - h))
	print("Terraces: flat ground %.0f m2 (counted %.0f), off level at most %.4f m, raised at most %.2f m, lowered at most %.3f m" % [flat * 0.313 * 0.313, Terraces.area(w), off, high, low])
	ok("the flat is level to 2 cm", flat > 500 and off < 0.02, "%.4f" % off)
	ok("nothing is dug away", low < 0.06, "%.3f" % low)
	ok("nothing is raised by more than a wall", high < H)
	ok("nothing else changes", other == 0.0)
	var acc := Terraces.lengths(w.line)
	var mid := Terraces.at_length(w.line, acc, w.len * 0.5)
	var up := Terraces.grad(0, mid).normalized()
	ok("the foot is where the hill is E high", absf(PlotField.height(mid.x, mid.y) - E) < 0.15, "%.3f" % (PlotField.height(mid.x, mid.y) - E))
	ok("in front of it is the hill", absf(PlotField.height(mid.x - up.x, mid.y - up.y) - bare(mid - up)) < 0.001)
	var end: Vector2 = Terraces.at_length(w.line, acc, 0.3)
	var q := end + Terraces.grad(0, end).normalized() * 1.5
	ok("it runs out at its end", PlotField.height(q.x, q.y) - bare(q) < 0.2)
	# ---- two rows, in either order: the same ground
	var plan2 := wall(AT, 30.0, w.K + 1)
	ok("the next one up begins where the flat ends", plan2.ok, str(plan2.get("why")))
	var w2 := Terraces.add(plan2)
	var both := heights(AT)
	Terraces.remove(w.id)
	Terraces.remove(w2.id)
	ok("pulled down: the bare hill again, to the last bit", heights(AT) == before)
	ok("and nothing is left of them", not Terraces.some and (Terraces.cells[0] as Dictionary).is_empty())
	Terraces.add(plan2)
	w = Terraces.add(plan)
	ok("the other order gives the same ground", heights(AT) == both)
	# ---- half built, saved and read again, a crop
	Terraces.set_built(w.id, 0.5)
	var half := heights(AT)
	ok("half built: something else than whole or nothing", half != both and half != before)
	Terraces.set_built(w.id, 1.0)
	ok("whole again", heights(AT) == both)
	Terraces.set_crop(w.id, "vines")
	ok("a crop tills it", absf(Terraces.spot(mid + up * 3.0).z - 1.0) < 0.01)
	var kept := str(var_to_str(Terraces.to_save()))
	Terraces.reset()
	ok("a new game has none", heights(AT) == before)
	Terraces.from_save(str_to_var(kept))
	ok("saved and read again: the same ground", heights(AT) == both and Terraces.wall(w.id).crop == "vines")
	ok("and numbers go on", Terraces._next > Terraces.walls.map(func(o): return o.id).max())
	Terraces.reset()
	_joins(AT, before)
	_knolls()
	_many()
	_soft()
	_cream()
	print("Terraces tests: %d checks, %d failed" % [good + fails, fails])
	quit(1 if fails > 0 else 0)


## Two walls that meet are one, as if drawn at once.
func _joins(AT: Vector2, before: PackedFloat32Array) -> void:
	var m := Terraces.snap(AT)
	var left := Terraces.run(m, false, 20.0)
	var right := Terraces.run(m, true, 20.0)
	var d := func(a: Vector2, b: Vector2) -> Dictionary: return Terraces.Draft.new(a, Callable(), m.K).to(b)
	Terraces.add(d.call(left[-1], right[-1]))
	var once := heights(AT)
	var len_once: float = Terraces.walls[0].len
	Terraces.reset()
	for ways in [[-3.0, 0.0, "overlapping"], [3.5, 3.5, "with a gap of 1 m"]]:
		var gap := Terraces.run(m, true, 0.1 + absf(ways[0])) if ways[0] != 0.0 else PackedVector2Array([m.at])
		var a: Dictionary = d.call(left[-1], m.at)
		var b: Dictionary = d.call((gap if ways[0] > 0.0 else Terraces.run(m, false, 3.0))[-1], right[-1])
		ok("both halves can stand (%s)" % ways[2], a.ok and b.ok)
		for order in [[a, b], [b, a]]:
			Terraces.add(order[0])
			var metres := Terraces.new_metres(order[1])
			var w := Terraces.add(order[1])
			ok("two walls %s are one" % ways[2], Terraces.walls.size() == 1 and w.id == 1)
			ok("of the same length", absf(w.len - len_once) < 0.05, "%.2f, %.2f" % [w.len, len_once])
			ok("and the same ground as drawn at once", far_apart(heights(AT), once) < 0.02, "%.3f" % far_apart(heights(AT), once))
			ok("only the new metres are paid", absf(metres - (w.len - 6.0 - (order[0].len - 6.0))) < 0.05)
			ok("drawing it again costs nothing", absf(Terraces.new_metres(order[1])) < 0.05 and Terraces.stone_for(Terraces.new_metres(order[1])) == 0)
			Terraces.remove(w.id)
			ok("gone again", heights(AT) == before)
			Terraces.reset()


## Ground of the right height that does not touch the strip behind the wall stays as it is: everything raised hangs together with the wall.
func _knolls() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var seen := 0
	var most := 0.0
	while seen < 40:
		var p := Vector2(rng.randf_range(-150, 150), rng.randf_range(-185, 185))
		if bare(p) < 3.0:
			continue
		var plan := wall(p, 24.0)
		if not plan.ok:
			continue
		seen += 1
		var w := Terraces.add(plan)
		var acc := Terraces.lengths(w.line)
		for k in w.w:
			most = maxf(most, Terraces.near_on(w.line, acc, Vector2(k % Island.n, k / Island.n) - Vector2(192, 192)).y)
		var one := {}
		var todo: Array = [w.squares[0]]
		while not todo.is_empty():
			var k: int = todo.pop_back()
			if one.has(k) or not Terraces.cells[0].has(k):
				continue
			one[k] = true
			todo.append_array([k + 1, k - 1, k + Island.n, k - Island.n])
		ok("the ground raised is one piece", one.size() == w.squares.size(), "%s: %d of %d" % [p, one.size(), w.squares.size()])
		Terraces.remove(w.id)
	ok("none of it is further than the deepest flat and 2 m from the wall", most < float(Terraces.cfg.limits.most_deep) + 2.5, "%.1f" % most)


func _line_rules(AT: Vector2) -> void:
	var s := Terraces.snap(AT)
	ok("the height line is near", s.at.distance_to(AT) < 4.0)
	var a := Terraces.run(s, true, 30.0)
	var up := Terraces.grad(0, s.at)
	var d := a[1] - a[0]
	ok("the hill is on its left", d.x * up.y - d.y * up.x < 0.0)
	ok("as long as asked", absf(Terraces.lengths(a)[-1] - 30.0) < 0.01)
	var b := Terraces.run(Terraces.snap(a[-1], s.K), false, 30.0)
	ok("back along it one comes home", b[-1].distance_to(s.at) < 0.05, str(b[-1].distance_to(s.at)))


## 400 clicks anywhere on the islands.
func _many() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var L: Dictionary = Terraces.cfg.limits
	var why := {}
	var runs := []
	var off := 0.0
	var turn := 0.0
	var t_us := 0
	var t_add := 0
	var built := 0
	var tries := 0
	var foot := INF
	var spots := PackedVector2Array()
	while tries < 400:
		var isle := tries % Island.isles.size() if tries < 80 else 0
		var S: Dictionary = Island.isles[isle]
		var p: Vector2 = S.at + Vector2(rng.randf_range(-1, 1), rng.randf_range(-1, 1)) * float(S.half)
		if bare(p) < 0.8:
			continue
		tries += 1
		var t := Time.get_ticks_usec()
		var D := Terraces.Draft.new(p)
		var plan := {}
		for way in 2:
			if D.why == "":
				var pl := D.along(way, 40.0)
				if pl.ok and (plan.is_empty() or pl.long > plan.long):
					plan = pl
				why[pl.stops if pl.ok else pl.why] = int(why.get(pl.stops if pl.ok else pl.why, 0)) + 1
			else:
				why["begin: " + D.why] = int(why.get("begin: " + D.why, 0)) + 1
		t_us += Time.get_ticks_usec() - t
		runs.append(plan.get("long", 0.0))
		if plan.is_empty():
			continue
		var line: PackedVector2Array = plan.line
		var acc := Terraces.lengths(line)
		ok("limits kept", plan.long >= float(L.least_long) - 0.01 and plan.long <= float(L.most_long) + 0.01 and plan.deep[0] >= float(L.least_deep) and plan.deep[0] <= plan.deep[1] and plan.deep[1] <= float(L.most_deep) + 0.8)
		foot = minf(foot, plan.K * Terraces.H)
		for i in line.size():
			off = maxf(off, absf(Terraces.hill(isle, line[i]) - plan.K * Terraces.H))
		for m in range(4, int(acc[-1]) - 4):
			var x := Terraces.at_length(line, acc, m)
			turn = maxf(turn, rad_to_deg(absf((x - Terraces.at_length(line, acc, m - 4.0)).angle_to(Terraces.at_length(line, acc, m + 4.0) - x))))
		if built < 60 and Terraces.new_metres(plan) > plan.long - 0.1:
			var clash := false
			for q in line:
				clash = clash or not Terraces.walls_at(q).is_empty()
			if clash:
				continue
			t = Time.get_ticks_usec()
			Terraces.add(plan)
			t_add += Time.get_ticks_usec() - t
			built += 1
			for i in 30:
				spots.append(line[rng.randi() % line.size()] + Vector2(rng.randf_range(-8, 8), rng.randf_range(-8, 8)))
	runs.sort()
	print("Terraces: 400 clicks, each way 40 m: ", why)
	print("Terraces: longest wall from a click: quarter %.0f m, half %.0f m, three quarters %.0f m; off the line at most %.4f m; turn in 4 m at most %.0f degrees; %.1f ms a click, %.1f ms a wall built (%d of them)" % [runs[100], runs[200], runs[300], off, turn, t_us / 400000.0, t_add / 1000.0 / built, built])
	ok("no line is more than 5 cm off", off < 0.05)
	ok("no turn of more than the limit (limits.turn)", turn <= float(Terraces.cfg.limits.turn) + 2.0, "%.0f" % turn)
	ok("no foot in the swash", foot >= float(L.foot))
	# the same heights when many threads ask at once
	var one := PackedFloat32Array()
	for p in spots:
		one.append(PlotField.height_afresh(p.x, p.y))
	var all := []
	all.resize(8)
	var g := WorkerThreadPool.add_group_task(func(k: int) -> void:
		var mine := PackedFloat32Array()
		for p in spots:
			mine.append(PlotField.height_afresh(p.x, p.y))
		all[k] = mine, 8)
	WorkerThreadPool.wait_for_group_task_completion(g)
	ok("threads get the same heights", all.all(func(a): return a == one))
	ok("and height() too", range(spots.size()).all(func(i): return absf(PlotField.height(spots[i].x, spots[i].y) - one[i]) < 1e-5))


## A random spot on land of one of the islands, and the height line there.
func somewhere(rng: RandomNumberGenerator, t: int) -> Dictionary:
	var S: Dictionary = Island.isles[t % Island.isles.size()]
	var p: Vector2 = S.at + Vector2(rng.randf_range(-1, 1), rng.randf_range(-1, 1)) * float(S.half)
	return {} if bare(p) < 1.3 else Terraces.snap(p)


## No pit in a flat: from one corner of the grid to the next inside one wall's band the ground never drops by more than 0.9 m more than the hill does.
func _soft() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var n := 0
	var worst := 0.0
	var where := ""
	var on := {}
	var full_ := 0
	for t in 60000:
		if n >= 500:
			break
		var c := somewhere(rng, t)
		if c.is_empty():
			continue
		var plan: Dictionary = Terraces.Draft.new(c.at, Callable(), c.K).along(rng.randi() % 2, rng.randf_range(6, 45))
		if not plan.ok:
			continue
		n += 1
		on[c.isle] = on.get(c.isle, 0) + 1
		var w := Terraces.shape(plan)
		var S: Dictionary = Island.isles[c.isle]
		var g: int = S.n
		var E: float = w.K * Terraces.H
		var acc := Terraces.lengths(w.line)
		var mid := Terraces.at_length(w.line, acc, acc[-1] * 0.5) - (S.at as Vector2) + Vector2(S.half, S.half)
		full_ += int(float(w.w.get(int(mid.y) * g + int(mid.x), 0.0)) > 0.6)
		for k in w.w:
			for o in [k + 1, k + g, k - 1, k - g]:
				if minf(S.h[k], S.h[o]) < E + Terraces.LEAN or maxf(S.h[k], S.h[o]) > E + Terraces.H:
					continue
				var d := absf(Terraces.lift(S.h[k], E, w.w[k]) - Terraces.lift(S.h[o], E, w.w.get(o, 0.0))) - absf(S.h[k] - S.h[o])
				if d > worst:
					worst = d
					where = "island %d, wall of %.0f m on line %d begun at %s" % [c.isle, plan.long, c.K, c.at]
	print("Terraces: %d walls on %d islands, the flat drops at most %.2f m within a metre (%s); %d are of full height in their middle" % [n, on.size(), worst, where, full_])
	ok("walls enough, on several islands", n >= 500 and on.size() >= 3, str(on))
	ok("no pit in a flat", worst < 0.9, "%.2f m, %s" % [worst, where])
	ok("and the walls themselves are as high as ever", full_ > n * 0.93, str(full_))


## A cream line keeps its promise: a click on it begins a wall, and it can be built. And hardly any place where one could is red.
func _cream() -> void:
	Terraces.map_ready()
	var t0 := Time.get_ticks_msec()
	var M := Terraces.may_map()
	var took := Time.get_ticks_msec() - t0
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var n := [0, 0]                                            # red, cream
	var can := [0, 0]
	for t in 60000:
		if n[1] >= 1500:
			break
		var c := somewhere(rng, t)
		if c.is_empty() or c.K * Terraces.H < float(Terraces.cfg.limits.foot):
			continue
		var q: Vector2 = c.at - M.from
		var i := (int(q.y) * int(M.w) + int(q.x)) * 2
		if M.bytes[i + 1] > 0:
			continue
		var cream := int(M.bytes[i] > 127)
		n[cream] += 1
		can[cream] += int(Terraces.heights().any(func(high) -> bool:      # (TH1: at one height or another)
			var d := Terraces.Draft.new(c.at, Callable(), c.K, {}, null, high)
			return d.why == "" and (d.along(0, 20.0).ok or d.along(1, 20.0).ok)))
	print("Terraces: the map of the height lines took %d ms; of %d spots on cream lines %d can begin a wall, of %d on red ones %d" % [took, n[1], can[1], n[0], can[0]])
	ok("a cream line keeps its promise", n[1] >= 1000 and can[1] >= n[1] * 0.97, "%d of %d" % [can[1], n[1]])
	ok("and red is red", can[0] <= n[0] * 0.08, "%d of %d" % [can[0], n[0]])      # (DEMO-TERR3: 8, was 5: the looser edge of the rock cuts the lines into more pieces, and the last half metre of each is red on purpose)
