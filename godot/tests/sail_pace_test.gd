extends SceneTree
## SAIL1: a boat with a sail creeps until its sail is up, and again once it is in (scripts/sail_pace.gd). Run from the repo root:
##   godot --headless --path godot -s tests/sail_pace_test.gd [-- --say]
## Above all: it is there at the same second as ever, it never goes backwards, and sail and speed go together.

var checks := 0
var failed := 0


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		failed += 1
		print("FAILED: ", what)


func _init() -> void:
	SeaSpeed.ready()
	ComesIn.ready()
	RopeToss.ready()
	Coin.ready()
	ok(SailPace.on(), "it is on")
	for kind in ["gozzo", "tartana", "leudo"]:
		for m in [160.0, 250.0, 387.0, 746.0, 1400.0]:
			_leg(kind, m, SeaSpeed.seconds(kind, m), Vector2(12.0, 12.0), true)
			_leg(kind, m, SeaSpeed.seconds(kind, m), Vector2(0.0, 0.0), true)
			_leg(kind, m, SeaSpeed.seconds(kind, m), Vector2(12.0, SailPace.REST), true)
			_leg(kind, m, SeaSpeed.seconds(kind, m), Vector2(SailPace.REST, 12.0), true)
	_leg("leudo", 260.0, 180.0, Vector2(SailPace.PASSES, 0.0), true, 0.0)      # the trading ship
	_leg("leudo", 260.0, 180.0, Vector2(0.0, SailPace.PASSES), true, 0.0)
	_leg("tartana", 133.0, 90.0, Vector2(12.0, SailPace.REST), false)          # a fishing tartana
	for m in [6.0, 20.0, 40.0, 60.0, 90.0]:                                    # too short a way for a sail: never worse than before
		_leg("gozzo", m, SeaSpeed.seconds("gozzo", m), Vector2(8.0, 8.0), false)
	_ends()
	_moment()
	print("Sail pace tests: %d checks, %d failed" % [checks, failed])
	quit(1 if failed > 0 else 0)


func _leg(kind: String, m: float, secs: float, e: Vector2, must: bool, gather := -1.0) -> void:
	var g := SeaSpeed.gather(secs) if gather < 0.0 else gather
	var what := "%s, %d m in %d s, ends %s" % [kind, int(m), int(secs), e]
	var P := SailPace.plan(secs, m, g, kind, e)
	ok(not must or not P.is_empty(), "there is time for the sail: " + what)
	var mark := SailPace.marks(secs, m, g, kind, e)
	var last := 0.0
	var v_was := -1.0
	var top := 0.0
	var on_ := true
	var jerk := 0.0
	var n := int(secs * 10.0)
	var early := 0.0                                           # the fastest while no sail is up yet
	var late := 0.0                                            # and once it is in
	var usual := m / (secs * (1.0 - g))
	for i in range(1, n + 1):
		var t := secs * i / n
		var u := SailPace.gone(float(i) / n, g, secs, m, kind, e)
		var v := (u - last) * m / (secs / n)
		on_ = on_ and u >= last - 0.0000001
		last = u
		top = maxf(top, v)
		if v_was >= 0.0:
			jerk = maxf(jerk, absf(v - v_was) / (secs / n))
		v_was = v
		var open := float(Sailing.stand({"since": mark.x + t, "until": mark.y - t}).open)
		if open <= 0.0 and t < secs * 0.5:
			early = maxf(early, v)
		elif open <= 0.0:
			late = maxf(late, v)
	ok(on_ and SailPace.gone(0.0, g, secs, m, kind, e) == 0.0 and SailPace.gone(1.0, g, secs, m, kind, e) == 1.0 and last == 1.0, "it goes on and on and is there at its second: " + what)
	if P.is_empty():
		return
	ok(absf(P.s[-1] - m) < 0.01, "the way is as long as it is: " + what)
	ok(top <= maxf(usual * float(SailPace.cfg().faster), SeaSpeed.pace(kind)) * 1.01, "not much faster than before (%.2f for %.2f): %s" % [top, usual, what])
	ok(jerk < 1.0, "no jerk (%.2f m/s each second): %s" % [jerk, what])
	if e.x >= 0.0:
		ok(early > 0.0 and early <= float(P.slow) * 1.05 and float(P.slow) < top * 0.64, "it creeps until the sail opens (%.2f of %.2f): %s" % [early, top, what])
		ok(absf(SailPace.gone(-mark.x / secs, g, secs, m, kind, e) * m - e.x - float(Sailing.cfg().clear)) < 0.2, "the sail goes up as far off its berth as before: " + what)
	if e.y >= 0.0:
		ok(not must or late > 0.0 and late < top * 0.75, "and once it is in it has lost way (%.2f of %.2f): %s" % [late, top, what])
		ok(absf((1.0 - SailPace.gone(mark.y / secs, g, secs, m, kind, e)) * m - e.y - float(Sailing.cfg().clear)) < 0.2, "it is in as far off its berth as before: " + what)
		ok((1.0 - SailPace.gone(1.0 - 1.0 / secs, g, secs, m, kind, e)) * m < 0.3, "a soft touch: " + what)
	if OS.get_cmdline_user_args().has("--say"):
		print("%s: creeps at %.2f, sails at %.2f (was %.2f), sail up from %.0f s, in at %.0f s" % [what, P.slow, P.fast, usual, P.up, P["in"]])


func _ends() -> void:
	var c := PackedVector2Array([Vector2(0, 0), Vector2(5, 0), Vector2(100, 0), Vector2(100, 7)])
	ok(SailPace.ends(c, "lane", "lane") == Vector2(5, 7) and SailPace.ends(c, 0.0, SailPace.REST) == Vector2(0, -1), "the lanes of a course")
	ok(SailPace.ends(PackedVector2Array([Vector2.ZERO, Vector2(9, 0)]), "lane", "lane") == Vector2.ZERO, "a straight course has none")
	var w := {"long": 30.0, "len": 34.0}
	var last := -1.0
	var even := true
	for i in 901:
		var u := SailPace.behind(w, i / 900.0, 0.07, 170.0, 387.0, "gozzo", Vector2(12, 12))
		even = even and u >= last
		last = u
	ok(even and last == 1.0, "on a wide bend into its place it goes on and on, too")


## The moment that is handed to the older curve, for a fishing tartana.
func _moment() -> void:
	var e := Vector2(12.0, SailPace.REST)
	var worst := 0.0
	for i in range(1, 100):
		var ph := 0.2 + 0.2 * i / 100.0
		var u := SailPace.gone(i / 100.0, 0.04, 100.0, 180.0, "tartana", e)
		worst = maxf(worst, absf(FishTrips.gone((SailPace.when({}, ph, 0.2, 0.4, 500.0, 0.04, 180.0, "tartana", e) - 0.2) / 0.2, 0.04) - u))
	ok(worst < 0.0005, "the same place by the older curve (%.5f)" % worst)
	ok(SailPace.when({}, 0.1, 0.2, 0.4, 500.0, 0.04, 180.0, "tartana", e) == 0.1 and SailPace.when({}, 0.5, 0.2, 0.4, 500.0, 0.04, 180.0, "tartana", e) == 0.5, "before and after its leg nothing changes")
