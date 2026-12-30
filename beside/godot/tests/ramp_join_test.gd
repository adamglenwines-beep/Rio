extends SceneTree
## W2: the stone way from a boat ramp to what is behind it: when one is built, its heights and its steps.
## Run:  godot --headless --path godot -s tests/ramp_join_test.gd

var fails := 0
var checks := 0


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("FAIL: ", what)


func _init() -> void:
	var C := RampJoin.cfg()
	var deck := 1.15
	var none := func(_p: Vector2) -> bool: return false
	var beach := func(p: Vector2) -> float: return p.y * 0.1          # the sea is at y < 0; the land rises inland
	var to := func(x: float, d: float, y: float, turn := 0.0) -> Array: return [{"kind": "piazza", "at": Vector2(x, d), "in": Vector2(0, 1).rotated(turn), "y": y}]
	var go := func(t: Array, ground := beach, blocked := none) -> Dictionary: return RampJoin.find(Vector2.ZERO, Vector2(0, -1), deck, t, ground, blocked)
	var near: Dictionary = go.call(to.call(0.0, 5.0, 2.2))
	ok(not near.is_empty(), "a piazza 5 m behind the ramp is joined")
	ok((go.call(to.call(0.0, float(C.within) + 0.5, 2.2)) as Dictionary).is_empty(), "one further off than `within` is not")
	ok((go.call([]) as Dictionary).is_empty(), "nothing behind: it stands on its own")
	ok((go.call(to.call(0.0, 5.0, 2.2, 1.6)) as Dictionary).is_empty(), "an edge lying sideways on is not joined")
	ok((go.call(to.call(0.0, 3.0, 6.0)) as Dictionary).is_empty(), "nor one too high up to climb to in that space")
	ok((go.call(to.call(0.0, 5.0, 2.2), beach, func(p: Vector2) -> bool: return p.y > 2.0 and p.y < 3.0) as Dictionary).is_empty(), "nor with a house in between")
	ok((go.call(to.call(0.0, 5.0, 2.2), func(p: Vector2) -> float: return 3.0 if p.y > 2.0 and p.y < 3.5 else 0.0) as Dictionary).is_empty(), "nor through a mound")
	for case in [[0.0, 5.0, 2.2, 0.0], [1.5, 6.0, 2.23, 0.4], [-2.0, 5.5, 1.2, -0.3], [0.0, 6.5, 3.6, 0.0], [0.5, 4.0, 0.6, 0.0]]:
		var r: Dictionary = go.call(to.call(case[0], case[1], case[2], case[3]))
		var name := "way to %s" % str(case)
		ok(not r.is_empty(), name + " is found")
		if r.is_empty():
			continue
		var line: PackedVector2Array = r.line
		var ys: PackedFloat32Array = r.ys
		ok(line.size() == ys.size() and line[-1].distance_to(Vector2(case[0], case[1])) < 0.01 and absf(ys[-1] - float(case[2])) < 0.01 and absf(ys[0] - deck) < 0.01, name + ": from the ramp's height to the piazza's")
		var steep := 0.0
		var climb := absf(float(r.y2) - float(r.y0))
		var s := 0.0
		for i in range(1, line.size()):
			var d := line[i].distance_to(line[i - 1])
			s += d
			if s <= float(r.steps_from) or s - d >= float(r.steps_to):
				steep = maxf(steep, absf(ys[i] - ys[i - 1]) / d)
		ok(steep <= float(C.slope) + 0.02, name + ": the cobbles are no steeper than they may be (%.2f)" % steep)
		ok(int(r.steps) == 0 or climb / int(r.steps) <= float(C.rise_most) + 0.001, name + ": no step is too high")
	var bump := func(p: Vector2) -> float: return 0.0 if p.y < 1.0 else minf(1.9, (p.y - 1.0) * 0.6 + 1.1)
	var early: Dictionary = go.call(to.call(0.0, 6.0, 2.6), bump)
	ok(not early.is_empty() and float(early.steps_to) < float(early.long) - 0.3, "where the land rises early the steps come early")
	ok(RampJoin.beside(near, Vector2(1.0, 2.0))[1] > 0.9 and RampJoin.beside(near, Vector2(1.0, 2.0))[1] < 1.1, "how far beside the way a spot is")
	ok(RampJoin.shape(near, 2.5).size() == near.line.size() * 2, "its paving as one shape")
	# D3: what cannot be climbed is given up at once, but nothing that can be
	var climbs := float(C.rise_most) / float(C.tread_least)
	for d: float in [2.5, 4.0, 5.5, 7.0]:
		var high := 0.0
		for k in 200:
			if not (go.call(to.call(0.0, d, deck + 0.03 * k), func(_p: Vector2) -> float: return -3.0) as Dictionary).is_empty():
				high = 0.03 * k
		var most := (d - 0.4) * climbs
		ok(high > most - 0.35 and high < most + 0.1, "%.1f m on it climbs as high as the steepest steps go (%.2f m of %.2f)" % [d, high, most])
	# D3: a quay cut into a rising shore: the land stands half a metre over its paving right behind it, so its steps begin on the paving
	var shore := func(p: Vector2) -> float: return deck - 0.05 if p.y < 0.0 else deck + 0.45 + p.y * 0.3
	var up := to.call(0.0, 5.0, deck + 1.9) as Array
	ok(RampJoin.find(Vector2(0, 0), Vector2(0, -1), deck, up, shore, none, 1.1).is_empty(), "behind a quay cut into the shore no way begins at its edge")
	var on: Dictionary = RampJoin.find(Vector2(0, -1.7), Vector2(0, -1), deck, up, shore, none, 1.1, 1.7)
	ok(not on.is_empty() and float(on.steps_from) < 2.3, "but one does whose steps begin on the paving")
	if not on.is_empty():
		var flight := RampJoin.shape(on, 1.1, float(on.steps_from), 2.3)
		ok(flight.size() >= 4 and Array(flight).all(func(q): return q.y > -1.4 and q.y < 0.7), "the part of its steps that stands there, as a shape")
	var far_on := to.call(0.0, float(C.within) - 0.5, 2.2) as Array
	ok(RampJoin.find(Vector2(0, -1.7), Vector2(0, -1), deck, far_on, beach, none, 1.1).is_empty() and not RampJoin.find(Vector2(0, -1.7), Vector2(0, -1), deck, far_on, beach, none, 1.1, 1.7).is_empty(), "how far it may reach is counted from the paving's edge")
	print("Ramp join tests: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)
