extends SceneTree
## T5: the rules of the tossed rope (scripts/rope_toss.gd).  godot --headless --path godot -s tests/toss_test.gd
var checks := 0
var failed := 0


func ok(good: bool, what: String) -> void:
	checks += 1
	if not good:
		failed += 1
		print("FAILED: ", what)


func _initialize() -> void:
	RopeToss.ready()
	for share in [0.0, 0.05, 0.078, 0.3, 0.5]:
		for i in 21:
			ok(absf(FishTrips.gone(RopeToss.ungone(i / 20.0, share), share) - i / 20.0) < 0.0001, "ungone is gone the other way round, %s %s" % [share, i])
	var day := 240.0
	for trip in [[73.6, 51.5, 0.078], [110.0, 75.0, 0.06], [45.0, 38.0, 0.12]]:
		var m: float = trip[0]
		var S := {"back_from": 0.5, "back_to": 0.5 + float(trip[1]) / day, "gather": trip[2]}
		var v := RopeToss.pace(m, trip[1], trip[2])
		ok(v > 1.0 and v <= float(RopeToss.cfg.most), "a common trip has time for it: %.2f m/s" % v)
		var was := m
		var fast := 0.0
		var jerk := 0.0
		var before := -1.0
		var n := int(float(trip[1]) * 20.0)
		for i in range(1, n):
			var left := float(trip[1]) - i / 20.0
			var ph := RopeToss.slowed(float(S.back_to) - left / day, S, day, m)
			var r := m * FishTrips.gone(1.0 - (ph - 0.5) / (float(S.back_to) - 0.5), trip[2])
			ok(r <= was + 0.0005, "it never goes back (%.2f to %.2f, %.1f s left)" % [was, r, left])
			var sp := (was - r) * 20.0
			fast = maxf(fast, sp)
			if before >= 0.0:
				jerk = maxf(jerk, absf(sp - before))
			before = sp
			was = r
			if left < float(RopeToss.cfg.clip.end) - float(RopeToss.cfg.clip.fast) - 0.05:
				ok(r < 0.005 and ph < float(S.back_to), "it lies still while he makes fast, and is not home yet (%.3f)" % r)
		ok(fast < v * 1.02, "never faster than its pace")
		ok(jerk < 0.12, "no jolt: %.3f m/s in a twentieth of a second" % jerk)
		ok(RopeToss.slowed(float(S.back_to), S, day, m) == float(S.back_to), "home at the same second")
		ok(RopeToss.slowed(0.4, S, day, m) == 0.4, "nothing changes before it sets out for home")
	ok(RopeToss.pace(30.0, 12.0, 0.1) == 0.0, "no toss on too short a way home")
	ok(RopeToss.pace(400.0, 60.0, 0.1) == 0.0, "nor when it would have to race")
	ok(RopeToss.in_reach(Vector2(0, 5)) and RopeToss.in_reach(Vector2(-3, 5)) and not RopeToss.in_reach(Vector2(5, 4)) and not RopeToss.in_reach(Vector2(0, 9)) and not RopeToss.in_reach(Vector2(0, -3)), "what he can reach")
	var a := Vector3(0, 1.4, 0)
	var b := Vector3(1, 1.7, 4)
	ok(RopeToss.flight(a, b, 0.0) == a and RopeToss.flight(a, b, 1.0).is_equal_approx(b) and RopeToss.flight(a, b, 0.5).y > 1.9, "the loop flies in an arc from his hand to the stone")
	_the_rope()
	print("%d checks, %d failed" % [checks, failed])
	quit(1 if failed else 0)


## The rope through the whole movement, for bollards from right to left: it holds together, it is in his hands when they are shut on it, it never jumps, it never goes through
## the paving, and it ends in the shape in which the boat lies tied.
func _the_rope() -> void:
	TossShow.ready()
	var K: Dictionary = TossShow.parts.marks
	var C: Dictionary = RopeToss.cfg.clip
	ok(absf(float(C.end) - float(K.end)) < 0.001 and absf(float(C.go) - float(K.go)) < 0.001 and absf(float(C.lands) - float(K.lands)) < 0.001, "data/toss.json and the movement have the same seconds")
	var worst := {}
	for x: float in [-3.0, -1.4, 0.0, 0.3, 0.6, 1.6, 3.0]:
		var s := TossShow.new()
		s.rests = RopeToss.rests_at(x)
		s.stone = Vector3(x, 1.2 + s.rests, 0.95)
		s.side = 1.0 if x > float(RopeToss.cfg.reach.other_side) else -1.0
		var was: Array = []
		var was_ring := Vector3.INF
		var c := float(K.take)
		while c <= float(K.end) + 0.001:
			var inv := Transform3D(Basis.IDENTITY, Vector3(0, 0, -4.45 - RopeToss.way_left(c))).affine_inverse()
			var S := s.strands(c, inv, true)
			var line: PackedVector3Array = S[-2][0]
			var g: PackedFloat32Array = S[-2][1]
			var loop: PackedVector3Array = S[-3][0]
			ok(line.size() == g.size() and line[-1].distance_to(loop[0]) < 0.001, "the rope ends in the loop, %.2f s" % c)
			ok(line[0].distance_to(S[0][0][0]) < 0.001, "and begins at the coil, %.2f s" % c)
			var bad := false
			for q in line:
				bad = bad or not q.is_finite()
				var w := inv.affine_inverse() * q
				if w.z > 0.0 and c > float(K.lands):
					ok(w.y > 1.2, "the rope lies on the paving, not in it: %.2f at %.2f s, stone %.1f" % [w.y, c, x])
			ok(not bad, "real numbers, %.2f s" % c)
			var H := TossShow.hands(c, inv * s.stone)
			if c > float(K.grip) + 0.35 and c < float(K.fast) - 0.1:
				for h in 2:
					if float(H[h][2]) > 0.99:
						var d := INF
						for i in line.size() - 1:
							d = minf(d, Geometry3D.get_closest_point_to_segment(H[h][0], line[i], line[i + 1]).distance_to(H[h][0]))
						worst["hand off the rope"] = maxf(worst.get("hand off the rope", 0.0), d)
						ok(d < 0.03, "his shut hand is on the rope: %.3f m off at %.2f s, stone %.1f" % [d, c, x])
			var even := _even(line)
			if not was.is_empty():
				for i in even.size():
					var step: float = (even[i] as Vector3).distance_to(was[i])
					if step > float(worst.get("rope step", 0.0)):
						worst["rope step"] = step
						worst["at"] = "%.2f s, stone %.1f, %d tenths along" % [c, x, i]
					ok(step < 0.25, "the rope does not jump: %.2f m in a sixtieth of a second at %.2f s, stone %.1f, %d tenths along" % [step, c, x, i])
				ok(loop[7].distance_to(was_ring) < 0.2, "nor does the loop: %.2f m at %.2f s, stone %.1f" % [loop[7].distance_to(was_ring), c, x])
			was = even
			was_ring = loop[7]
			c += 1.0 / 60.0
		var end := s.strands(float(K.end), Transform3D(Basis.IDENTITY, Vector3(0, 0, 4.45)), true)
		ok(_even(end[-2][0])[5].distance_to(was[5]) < 0.02, "it ends as the boat lies tied")
		for q in end[-3][0]:
			var w: Vector3 = q - Vector3(0, 0, 4.45) - s.stone
			ok(Vector2(w.x, w.z).length() > 0.155 and Vector2(w.x, w.z).length() < 0.2 and absf(w.y) < 0.05, "the loop lies round the stone (%s)" % w)
	print("Toss: ", worst)


func _even(l: PackedVector3Array) -> Array:
	var all := 0.0
	for i in l.size() - 1:
		all += l[i].distance_to(l[i + 1])
	var out := []
	var i := 0
	var at := 0.0
	for k in 11:
		var want := all * k / 10.0
		while i < l.size() - 2 and at + l[i].distance_to(l[i + 1]) < want:
			at += l[i].distance_to(l[i + 1])
			i += 1
		out.append(l[i].lerp(l[i + 1], clampf((want - at) / maxf(0.00001, l[i].distance_to(l[i + 1])), 0.0, 1.0)))
	return out
