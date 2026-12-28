extends SceneTree
## Y8: the sums of the fade from the boat to the quay (scripts/step_ashore.gd).  godot --headless --path godot -s tests/step_ashore_test.gd
var checks := 0
var failed := 0


func ok(good: bool, what: String) -> void:
	checks += 1
	if not good:
		failed += 1
		print("FAILED: ", what)


func _initialize() -> void:
	Berthing.ready()
	var F: Dictionary = Berthing.cfg.fade
	ok(StepAshore.on(), "on without a start word")
	ok(float(F.out) + float(F["in"]) >= 0.9 and float(F.out) + float(F["in"]) <= 1.1, "about a second in all at the normal speed")
	for fast in [1.0, 5.0, 10.0]:                             # 26 Dec: slower, but nobody is away for long, or walks far while he is half there
		var o := StepAshore.long("out", fast)
		var i_ := StepAshore.long("in", fast)
		ok(o * fast <= 2.5001 and i_ * fast <= 2.5001 and o >= 0.2499 and i_ >= 0.2499, "at %.0fx: %.2f s out, %.2f s in" % [fast, o, i_])
		ok(StepAshore.aboard(100.0, o, fast) == 1.0 and is_equal_approx(StepAshore.aboard(100.0, o * 0.5, fast), 0.5) and StepAshore.aboard(100.0, 0.0, fast) == 0.0, "at %.0fx: aboard until the fish is ashore, then gone" % fast)
		ok(is_equal_approx(StepAshore.ashore(0.0, i_ * 0.5, INF, fast), 0.5), "at %.0fx: half there half way" % fast)
		ok(StepAshore.sets_off(i_ * 0.5 * fast * 1.1, float(F.joins)) < 0.35 * fast, "at %.0fx: he does not walk off while less than half of him is there" % fast)
	ok(Berthing.seconds("quay") == 9.5 and Berthing.seconds("pier") == 0.0, "the berthing times are what they were")
	ok(StepAshore.aboard(100.0, float(F.out) + 0.01) == 1.0, "whole until the last half second")
	ok(StepAshore.aboard(100.0, 0.0) == 0.0, "gone at the second the fish is ashore")
	ok(is_equal_approx(StepAshore.aboard(100.0, float(F.out) * 0.5), 0.5), "half there half way")
	ok(StepAshore.aboard(0.0, 100.0) == 0.0 and StepAshore.aboard(float(F.boards), 100.0) == 1.0, "he fades in as the boat leaves")
	var s := 0.0
	var t := 0.0
	var before := 0.0
	while s < 1.0 and t < 5.0:                                # sixty pictures a second
		s = StepAshore.ashore(s, 1.0 / 60.0)
		t += 1.0 / 60.0
		ok(s > before and s - before < 0.1, "he comes bit by bit")
		before = s
	ok(absf(t - float(F["in"])) < 0.02, "whole after %.2f s" % t)
	ok(StepAshore.ashore(0.4, 0.0) == 0.4, "a pause changes nothing")
	ok(StepAshore.ashore(1.0, 0.1, 0.0) == 0.0 and StepAshore.ashore(1.0, 0.1, 5.0) == 1.0, "away at the end of his way back, whole before")
	var st := GameClock.step()
	for h in [205.97, 221.49, 227.57, 174.38, 200.0, 0.01]:    # the rules' next look after he is home
		var w := StepAshore.waits(h)
		ok(w >= 0.0 and w < st and absf(fposmod(h + w + st * 0.5, st) - st * 0.5) < 0.001, "aboard until the rules look (%.2f waits %.2f)" % [h, w])
	ok(StepAshore.waits(200.0) == 0.0, "home at the very moment of a look: no waiting")
	var L := float(F.joins)
	var last := 0.0
	for i in range(1, 400):
		var m := i * 0.01
		var g := StepAshore.sets_off(m, L)
		ok(g >= last and g <= m + 0.0001 and g - last < 0.0142, "never back, never ahead, never a leap (%.2f)" % m)
		last = g
	ok(StepAshore.sets_off(L, L) == L and StepAshore.sets_off(L + 2.0, L) == L + 2.0, "he has caught up")
	ok(StepAshore.sets_off(0.3, L) < 0.08, "he hardly moves while he is half there")
	print("%d checks, %d failed" % [checks, failed])
	quit(1 if failed > 0 else 0)
