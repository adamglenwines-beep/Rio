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
	print("%d checks, %d failed" % [checks, failed])
	quit(1 if failed else 0)
