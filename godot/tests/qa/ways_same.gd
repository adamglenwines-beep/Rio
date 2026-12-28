extends "res://tests/qa/own_stairs.gd"
##   godot --headless --path godot -- --play --plotdraw --askplots --qasave=late --qa=res://tests/qa/ways_same.gd   (needs the library: native/ways/build.sh)
## cpp trial: is everything C++ answers the same as the scripts' answer, to the last bit? And how long do both take?
var wrong_n := 0
var n_all := 0
var kinds := {}
func same(what: String, a, b) -> void:
	n_all += 1
	var k := "%s %s" % [what.get_slice(" ", 0) + " " + what.get_slice(" ", 1).left(3), "no" if a is bool and not a else "none" if (a is Array or a is PackedVector2Array) and a.is_empty() else "round water" if what.begins_with("ways on") and a.any(func(h): return h.size() > 2) else "yes"]
	kinds[k] = int(kinds.get(k, 0)) + 1
	if var_to_bytes(a) != var_to_bytes(b):
		wrong_n += 1
		if wrong_n < 12:
			print("Cpp: NOT THE SAME: %s\n   scripts %s\n   c++     %s" % [what, str(a).left(600), str(b).left(600)])
func mid(what: String, n: int, go: Callable) -> void:
	var t := []
	for i in n:
		var t0 := Time.get_ticks_usec()
		go.call()
		t.append((Time.get_ticks_usec() - t0) / 1000.0)
	t.sort()
	print("Cpp: time: %s: %.2f ms (%.2f to %.2f)" % [what, t[n / 2], t[0], t[-1]])
## two maps of the same lanes: one made by the scripts, one by C++
func pair(W: Dictionary) -> Array:
	WaysNative.switch(false)
	var a := Households.new()
	a.set_lanes(W.lanes, W.piazzas, 1)
	WaysNative.switch(true)
	var b := Households.new()
	b.set_lanes(W.lanes, W.piazzas, 2)
	return [a, b]
func grounds(h: Households) -> Array:
	return h._grounds.map(func(G): return [G.y, G.outline, G.convex, G.raws, G.grown, G.mids, G.rads, G.corners, G.before, G.after, G.first, G.gates, G.spots, G.spot_first])
func compare(name: String, W: Dictionary, asked: Dictionary, seed_: int) -> void:
	var was := wrong_n
	var P := pair(W)
	var a: Households = P[0]
	var b: Households = P[1]
	if b._there == null:
		print("Cpp: NO C++ here")
		wrong_n += 1
		return
	same("points", a._p, b._p)
	same("heights", a._y, b._y)
	same("networks", a._net, b._net)
	same("places", a._pz, b._pz)
	same("joins", a._nb, b.links())
	same("open grounds", grounds(a), grounds(b))
	var F: FootWays = f.feet()
	var w = WaysNative.world
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var doors: Array = asked.asked_h.keys()
	for i in 400:
		var o: Vector2 = a._p[rng.randi() % a._p.size()] + Vector2.from_angle(rng.randf() * TAU) * rng.randf() * 34.0
		doors.append([o, a.y_of(o)])
		same("height", PlotField.height_afresh(o.x, o.y), w.height(o))
		var q: Vector2 = o + Vector2.from_angle(rng.randf() * TAU) * rng.randf() * 40.0
		same("dry %s %s" % [o, q], F.dry(o, q), w.dry(o, q))
		same("clear", F.clear(o, q), w.clear(o, q))
		same("beside", F.beside(o), w.beside(o))
		same("deck", F.deck_at(o), w.deck_at(o))
		same("steepest", F.steepest(PackedVector2Array([o, q])), w.steepest(PackedVector2Array([o, q])))
		if i % 8 == 0:
			var yq := maxf(0.0, PlotField.valley_height(q.x, q.y))
			F._rounds = {}
			same("round %s %s" % [o, q], F.round(o, a.y_of(o), q, yq), w.round(o, a.y_of(o), q, yq))
	WaysNative.switch(true)
	for k in doors:
		same("ways on %s" % str(k), a._hooks_work(k[0], k[1]), b._hooks_work(k[0], k[1]))
	for g in [-1.0, 0.0, 0.12, 0.2, 0.35]:
		for i in 60:
			var d: Array = doors[rng.randi() % doors.size()]
			var h: Array = a._hooks_work(d[0], d[1])
			same("search", a.spread(h, g), b.spread(h, g))
	# whole ways, as people are sent: Movers.route on both
	var n := 0
	for i in 1500:
		var x: Array = doors[rng.randi() % doors.size()]
		var z: Array = doors[rng.randi() % doors.size()]
		var r := Movers.route(a, x[0], z[0], [-1.0, 0.2][i % 5 / 4])
		same("way", r, Movers.route(b, x[0], z[0], [-1.0, 0.2][i % 5 / 4]))
		n += r.size()
	print("Cpp: %s: %d points, %d doors: %d answers compared so far, %d not the same (points of ways: %d)" % [name, a._p.size(), doors.size(), n_all, wrong_n - was, n])
func run(m_) -> void:
	m = m_
	f = m.field
	await frames(100)
	m.get_viewport().disable_3d = true
	f.finish_steps()
	await frames(100)
	print("Cpp: library ", WaysNative.ready(), ", may ", WaysNative.may())
	# the engine's own small functions, written out in C++
	var w = ClassDB.instantiate("RioWorld")
	var rng := RandomNumberGenerator.new()
	var pt := func(s: float) -> Vector2: return Vector2(rng.randf_range(-s, s), rng.randf_range(-s, s)) if rng.randf() < 0.8 else Vector2(rng.randi_range(-3, 3), rng.randi_range(-3, 3))
	for i in 150000:
		var a: Vector2 = pt.call(9.0)
		var b: Vector2 = pt.call(9.0)
		var c: Vector2 = pt.call(9.0)
		var d: Vector2 = pt.call(9.0) if i % 7 else b
		same("crossing", Geometry2D.segment_intersects_segment(a, b, c, d), w.crosses(a, b, c, d))
		if i % 3 == 0:
			var poly := PackedVector2Array([a, b, c, d, pt.call(9.0)])
			var q: Vector2 = pt.call(9.0) if i % 2 else a.lerp(b, rng.randf())
			same("in a shape", Geometry2D.is_point_in_polygon(q, poly), w.in_poly(q, poly))
	print("Cpp: the engine's own: %d compared, %d not the same" % [n_all, wrong_n])
	f.walk_map()
	await compare("the town", f.walk_facts(), f.households._kept, 1)
	for t in Towns.books:
		Towns.book(int(t)).stock["stone"] = 600
	f.stairs().pick(false)
	f.stairs().patience_ms = 1000.0
	var no := 2
	for k in ["pad", "terrace", "lane"]:
		for e in places(k, 2, 25.0):
			f.stairs().build(e[2])
			f.finish_steps()
			f.walk_map()
			compare("with stairs at a " + k, f.walk_facts(), f.households._kept, no)
			no += 1
	# times
	var W: Dictionary = f.walk_facts()
	var kept: Dictionary = f.households._kept
	for yes in [false, true, false, true]:
		WaysNative.switch(yes)
		var s := "C++    " if yes else "scripts"
		var hh := Households.new()
		mid(s + " the map", 9, func():
			WaysNative.switch(yes)
			hh.set_lanes(W.lanes, W.piazzas, 1))
		var ask := {"asked_h": kept.asked_h.duplicate(), "asked_m": kept.asked_m.duplicate(), "asked_t": kept.asked_t.duplicate()}
		mid(s + " asked ahead (%d doors, %d maps, %d trees)" % [ask.asked_h.size(), ask.asked_m.size(), ask.asked_t.size()], 9, func():
			hh._kept.hooks = {}
			hh._ask_ahead(ask))
	print("Cpp: kinds of answers: ", kinds)
	print("Cpp: ALL: %d answers compared, %d not the same" % [n_all, wrong_n])
	print("DONE")
	m.get_tree().quit()
