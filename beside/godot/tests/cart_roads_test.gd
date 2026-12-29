extends SceneTree
## Tests for the carts plan D1 (v1.194): where a cart road may run. The numbers to match are those of
## tools/island/cart_road_map.py, which made Adam's maps.
##   godot --headless --path godot -s tests/cart_roads_test.gd

var fails := 0
var checks := 0


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("FAIL: ", what)
	elif OS.get_cmdline_user_args().has("--say"):
		print("ok: ", what)


func _init() -> void:
	Island.ready("capraia")
	CartRoads.ready()
	var want := {"capraia": [10.0, 14.0, 76.0], "giannutri": [34.0, 14.0, 53.0], "palmaria": [29.0, 19.0, 53.0]}
	var joined := {"capraia": 152.0, "giannutri": 78.0, "palmaria": INF}
	for name in want:
		var i := Island.index_of(name)
		ok(i >= 0, "%s is in the sea" % name)
		if i < 0:
			continue
		var t0 := Time.get_ticks_msec()
		var sh: Array = CartRoads.shares(i)
		var ms := Time.get_ticks_msec() - t0
		var near := true
		for k in 3:
			near = near and absf(float(sh[k]) - float(want[name][k])) <= 4.0
		ok(near, "%s: green / amber / red %.1f / %.1f / %.1f per cent of the land (the map script: %d / %d / %d); worked out in %d ms" % [name, sh[0], sh[1], sh[2], int(want[name][0]), int(want[name][1]), int(want[name][2]), ms])
		var S: Dictionary = Island.isles[i].cfg.sites
		var keys: Array = S.keys()
		var at: Vector2 = Island.isles[i].get("at", Vector2.ZERO)
		var a := Vector2(S[keys[0]].at[0], S[keys[0]].at[1]) + at
		var b := Vector2(S[keys[1]].at[0], S[keys[1]].at[1]) + at
		t0 = Time.get_ticks_msec()
		var rs: Dictionary = CartRoads.route(i, a, b, true)
		var rt: Dictionary = CartRoads.route(i, a, b)
		ms = Time.get_ticks_msec() - t0
		if is_inf(float(joined[name])):
			ok((rs.pts as Array).is_empty() and (rt.pts as Array).is_empty(), "%s: no cart road joins %s and %s, by the script's rule or the tool's" % [name, keys[0], keys[1]])
			continue
		ok(absf(float(rs.length) - float(joined[name])) <= float(joined[name]) * 0.08, "%s: by the script's rule a cart road joins %s and %s in %.0f m, top %.1f m (the script: about %d m)" % [name, keys[0], keys[1], float(rs.length), float(rs.top), int(joined[name])])
		ok(not (rt.pts as Array).is_empty() and float(rt.length) <= float(joined[name]) * 1.2, "%s: by the tool's own rule it is %.0f m, top %.1f m (%d ms for both)" % [name, float(rt.length), float(rt.top), ms])
		var whole: Dictionary = CartRoads.check_line(rt.pts)
		ok(bool(whole.ok), "%s: every stretch of that road passes the tool's check (steepest climb %.3f, steepest hillside %.3f)" % [name, float(whole.climb), float(whole.slope)])
		var few: Array = CartRoads.thin(rt.pts)
		ok(bool(CartRoads.check_line(few).ok) and few.size() < (rt.pts as Array).size() / 3, "%s: it can be drawn with %d clicks instead of %d" % [name, few.size(), (rt.pts as Array).size()])
		if name == "capraia":
			ok(float(rs.top) <= 7.0, "capraia: the road keeps to the shore (never above %.1f m)" % float(rs.top))
			# straight up the hill behind Porto Vecchio
			var up := a
			var best := 0.0
			for k in 16:
				var q := a + Vector2.from_angle(TAU * k / 16.0) * 40.0
				var g := CartRoads.ground(q)
				if not is_inf(g.x) and g.x > best:
					best = g.x
					up = q
			var c: Dictionary = CartRoads.check(rt.pts[0], up)
			ok(not bool(c.ok) and not (c.bad as Array).is_empty() and CartRoads.words(c) != "", "capraia: a road straight up the hill behind Porto Vecchio (40 m along, to %.0f m up) is refused: %s" % [best, CartRoads.words(c)])
	# the classes
	var i0 := Island.index_of("capraia")
	var M: Dictionary = CartRoads.map(i0)
	var seen := [0, 0, 0, 0]
	var agree := true
	for k in range(0, int(M.n) * int(M.n), 37):
		var kind := int(M.cls[k])
		seen[kind] += 1
		var p := CartRoads.spot(i0, k / int(M.n), k % int(M.n))
		agree = agree and CartRoads.klass(p) == kind
		if kind == 3:
			agree = agree and float(M.slope[k]) > float(CartRoads.cfg.cross)
		if kind == 1:
			agree = agree and float(M.slope[k]) <= float(CartRoads.cfg.grade)
	ok(agree and seen[1] > 0 and seen[2] > 0 and seen[3] > 0 and seen[0] > 0, "a spot's class is read back the same, and green, amber and red keep to their limits")
	ok(CartRoads.klass(Vector2(5000, 5000)) == 0 and not bool(CartRoads.check(Vector2(5000, 5000), Vector2(5010, 5000)).ok), "the open sea is no place for a cart road")
	_as_shown()
	print("Cart road tests: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)


## N20: the ground is read as it is shown now. A slope that is refused; a terrace on it, and the same line may be drawn; the wall gone, and all is as before.
func _as_shown() -> void:
	PlotField.land = "island"
	PlotField.hill = true
	PlotField.valley_parts(0.0, 0.0)
	Terraces.ready()
	var M: Dictionary = CartRoads.map(0)
	var was := [M.hs.duplicate(), M.slope.duplicate(), M.cls.duplicate(), M.shares.duplicate()]
	var mid := Terraces.snap(Vector2(84, 20))
	var plan: Dictionary = Terraces.Draft.new(Terraces.run(mid, false, 17.0)[-1], Callable(), mid.K).to(Terraces.run(mid, true, 17.0)[-1])
	var line := PackedVector2Array()                           # along the middle of the flat it would make, for 24 m
	var up := func(p: Vector2, to_: float) -> Vector2:
		for k in 400:
			if Terraces.hill(0, p) >= to_:
				break
			p += Terraces.grad(0, p).normalized() * 0.05
		return p
	var acc := Terraces.lengths(plan.line)
	for s in range(6, 31, 4):
		line.append(up.call(Terraces.at_length(plan.line, acc, s), mid.K * Terraces.H + Terraces.H * 0.55))
	var before := CartRoads.check_line(Array(line))
	ok(not bool(before.ok) and str(before.why) == "hillside", "a slope is refused before there is a terrace: %s (steepest %.2f)" % [CartRoads.words(before), before.slope])
	var w := Terraces.add(plan)
	var t := Time.get_ticks_usec()
	CartRoads.map(0)
	print("  worked out again round the new wall in %.1f ms" % ((Time.get_ticks_usec() - t) / 1000.0))
	var after := CartRoads.check_line(Array(line))
	ok(bool(after.ok), "with a terrace on it the same line may be drawn: %s (steepest %.2f, climb %.2f)" % [CartRoads.words(after), after.slope, after.climb])
	ok(CartRoads.klass(line[3]) == 1, "the flat is shaded green")
	ok(absf(CartRoads.ground(line[3]).x - (w.K + 1) * Terraces.H) < 0.02, "and as high as it is shown: %.2f" % CartRoads.ground(line[3]).x)
	var foot := Terraces.at_length(w.line, acc, 17.0)
	var g := Terraces.grad(0, foot).normalized()
	ok(CartRoads.klass(foot) == 3 and str(CartRoads.check(foot + g * 3.0, foot - g * 1.0).why) == "wall", "nobody drives over its wall: %s" % CartRoads.words(CartRoads.check(foot + g * 3.0, foot - g * 1.0)))
	var off := 0                                               # nothing further off has changed
	M = CartRoads.map(0)
	var n: int = M.n
	var near: Rect2i = (w.box as Rect2i).grow(5)
	for k in n * n:
		if not near.has_point(Vector2i(k % n, k / n)) and (M.cls[k] != was[2][k] or M.slope[k] != was[1][k]):
			off += 1
	ok(off == 0, "further off nothing has changed: %d" % off)
	_a_little_at_a_time(w)
	Terraces.set_built(w.id, 0.4)
	ok(not bool(CartRoads.check_line(Array(line)).ok), "half of it built: the line is refused where nothing stands yet")
	Terraces.remove(w.id)
	M = CartRoads.map(0)
	ok(_far(M.hs, was[0]) < 0.001 and M.cls == was[2] and str(M.shares) == str(was[3]), "the wall gone: all is as it was (%.5f)" % _far(M.hs, was[0]))
	# a levelled piazza on a hillside, and a quay over the water
	var on_ := line[3]
	Levelling.pads = [{"at": on_, "r": 9.0, "y": Terraces.hill(0, on_)}]
	Levelling.pads_new()
	ok(CartRoads.klass(on_) == 1 and CartRoads.klass(on_ + g * 12.5) == int(was[2][_cell_no(on_ + g * 12.5)]), "a levelled piazza is flat ground for a cart road")
	var wet := Vector2.INF
	for k in range(0, n * n, 7):
		var p := CartRoads.spot(0, k / n, k % n)
		if CartRoads.klass(p) == 0 and Terraces.hill(0, p) < -0.5 and Terraces.hill(0, p) > -1.5:
			wet = p
			break
	Levelling.pads = [{"at": wet, "r": 5.0, "y": 1.1}]
	Levelling.pads_new()
	ok(CartRoads.klass(wet) == 1 and CartRoads.klass(on_) == int(was[2][_cell_no(on_)]), "so is a quay's paving; where the piazza was, the hill is a hill again")
	Levelling.pads = []
	Levelling.pads_new()
	M = CartRoads.map(0)
	ok(M.cls == was[2] and str(M.shares) == str(was[3]), "both gone: as it was")


func _cell_no(p: Vector2) -> int:
	var f := CartRoads._cell(0, p)
	return roundi(f.y) * int(Island.isles[0].n) + roundi(f.x)


func _far(a: PackedFloat32Array, b: PackedFloat32Array) -> float:
	var d := 0.0
	for k in a.size():
		d = maxf(d, absf(a[k] - b[k]))
	return d


## Tool stops (29 Dec 2026): the bare hill worked out beside the game, what is built worked in a square at a time, and the shading a few rows at a time, give what doing it all at once gives.
func _a_little_at_a_time(w: Dictionary) -> void:
	CartRoads.reset()
	CartShade.reset()
	var whole: Dictionary = CartRoads.map(0)
	CartRoads.reset()
	CartRoads.ahead()
	while not CartRoads.there(0):
		OS.delay_msec(5)
	ok(CartRoads.map(0).cls == whole.cls and _far(CartRoads.map(0).hs, whole.hs) < 0.0001, "asked before all of it is worked in: the same answer")
	CartRoads.reset()
	CartRoads.ahead()
	while not CartRoads.there(0):
		OS.delay_msec(5)
	var hill := CartRoads.hill(0).duplicate()
	var turns := 1
	while CartRoads.catch_up(0, 1):
		turns += 1
	var M: Dictionary = CartRoads.map(0)
	ok(turns > 1 and M.cls == whole.cls and _far(M.hs, whole.hs) < 0.0001 and _far(M.slope, whole.slope) < 0.0001 and str(M.shares) == str(whole.shares), "worked in in %d parts: the same map" % turns)
	while CartShade.ahead():
		OS.delay_msec(5)
	var size := int(CartRoads.cfg.shade.piece)
	var n: int = M.n
	var other := 0
	var at := Vector2i((w.box as Rect2i).get_center() / size)
	for z in ceili(float(n) / size):
		for x in ceili(float(n) / size):
			var J := {}
			CartShade.rows(0, n, hill, Vector2i(x, z), size, [], false, J, 0)
			if Vector2i(x, z) != at and (x + z) % 3 == 0 and not (w.box as Rect2i).grow(8).intersects(Rect2i(Vector2i(x, z) * size, Vector2i(size, size))):
				other += int(J.verts != CartShade._bare[[0, x, z]].verts or J.colours != CartShade._bare[[0, x, z]].colours)
	ok(other == 0, "the squares of the bare hill made beside the game are those made here")
	var A := {}
	var B := {}
	var near := [(w.box as Rect2i).grow(1)]
	CartShade.rows(0, n, M.cls, at, size, near, false, A, 0)
	turns = 1
	while not CartShade.rows(0, n, M.cls, at, size, near, false, B, 1):
		turns += 1
	ok(turns > 3 and A.verts == B.verts and A.colours == B.colours and A.count == B.count, "a piece by the terrace, a row at a time (%d): the same squares" % turns)
