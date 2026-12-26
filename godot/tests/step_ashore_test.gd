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
	ok(float(F.out) + float(F["in"]) <= 0.5001, "half a second in all")
	ok(Berthing.seconds("quay") == 9.5 and Berthing.seconds("pier") == 0.0, "the berthing times are what they were")
	ok(StepAshore.aboard(100.0, float(F.out) + 0.01) == 1.0, "whole until the last quarter of a second")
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
