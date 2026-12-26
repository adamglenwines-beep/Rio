extends SceneTree
## Tests for the gozzo pulled up the beach in heaves (P2: scripts/beach_haul.gd, data/beach_haul.json). Run from the repo root:
##   godot --headless --path godot -s tests/beach_haul_test.gd

var fails := 0
var checks := 0


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("FAIL: ", what)


func _init() -> void:
	BeachHaul.ready()
	# two real beaches of the late save (1 m steps from 6 m inland), and a boat ramp
	var steep := [1.73, 1.64, 1.54, 1.42, 1.29, 1.12, 0.91, 0.69, 0.46, 0.14, -0.25, -0.46, -0.67, -0.87, -1.07, -1.27, -1.46, -1.64, -1.79, -1.91, -2.01, -2.13]
	var gentle := [1.62, 1.5, 1.39, 1.29, 1.19, 1.08, 0.95, 0.82, 0.68, 0.54, 0.39, 0.08, -0.15, -0.28, -0.4, -0.51, -0.62, -0.72, -0.81, -0.89, -0.92, -0.89]
	_one("steep", _row(func(q): return _of(steep, q)), false)
	_one("gentle", _row(func(q): return _of(gentle, q)), false)
	for k in [0.42, 0.3, 0.24, 0.2, 0.17, 0.14, 0.12, 0.1, 0.085, 0.075, 0.068]:           # Y2: steep or gentle, twenty seconds
		var G := _row(func(q): return -0.1 - k * q + 0.42)
		var P := BeachHaul.plan(G)
		var old := BeachHaul.plan(G, 0.0, 0.0)
		print("  a slope of %.2f: %d heaves (%d before, %.1f s), each %.2f s, breathers %s, it slides %.1f m farther" % [k, P.heaves, old.heaves, BeachHaul.seconds(old), P.one, Array(P.rests).map(func(r): return snappedf(r, 0.01)), P.slid])
		ok(absf(BeachHaul.seconds(P) - 20.0) < 0.001, "a slope of %.2f: twenty seconds" % k)
		ok(float(P.one) > 1.45 * 0.889 and float(P.one) < 1.45 * 1.081, "a slope of %.2f: nobody pulls quicker or slower than the movement can bear" % k)
		ok(absf(BeachHaul.afloat(P) - BeachHaul.afloat(old)) < 0.001, "a slope of %.2f: its place on the water stays" % k)
		ok(absf(BeachHaul.seconds(P, true) - BeachHaul.seconds(old, true)) < 0.001 or float(P.slid) > 0.0, "a slope of %.2f: the morning is as before" % k)
	_one("ramp", _row(func(q): return minf(1.2, 1.2 - (q + 3.0) * 0.3)), true)
	print("%d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)


func _of(a: Array, d: float) -> float:
	var u := clampf(d + 6.0, 0.0, a.size() - 1.001)
	return lerpf(a[int(u)], a[int(u) + 1], u - floorf(u))


func _row(f: Callable) -> Dictionary:
	return BeachHaul.ground(Vector2.ZERO, Vector2(1, 0), func(p: Vector2) -> float: return f.call(p.x))


func _one(name: String, G: Dictionary, ramp: bool) -> void:
	var P := BeachHaul.plan(G, 3.0 if ramp else 0.0)
	print("  %s: %d heaves from %.1f m out, child astern from heave %d, %.1f s home, %.1f s in the morning; water at the man's feet %.2f m" % [name, P.heaves, P.touch, P.astern,
		BeachHaul.seconds(P), BeachHaul.seconds(P, true), -BeachHaul.high(G, float(P.touch) - 4.0)])
	ok(int(P.heaves) >= 4 and int(P.heaves) <= 10, name + ": a sensible number of heaves")
	ok(-BeachHaul.high(G, float(P.touch) - 2.4) <= 0.4, name + ": they climb out into water no deeper than their knees")
	ok(absf(BeachHaul.seconds(P) - Berthing.seconds("ramp" if ramp else "beach")) < 0.001, "%s: Y2: as long as every one (%.2f s)" % [name, BeachHaul.seconds(P)])
	for morning in [false, true]:
		var was := BeachHaul.at(P, 0.0, morning)
		ok(absf(float(was.d) - (0.0 if morning else float(P.touch))) < 0.001, name + ": begins in the right place")
		var stood := 0
		var t := 0.0
		var back := false
		var jump := 0.0
		var rolled := 0.0
		while t < BeachHaul.seconds(P, morning) + 0.5:
			var a := BeachHaul.at(P, t, morning)
			jump = maxf(jump, absf(float(a.d) - float(was.d)))
			back = back or (float(a.d) - float(was.d)) * (1.0 if morning else -1.0) < -0.0001
			stood += int(was.moves and not a.moves)
			ok(a.moves or absf(float(a.d) - float(was.d)) < 0.02 or was.moves, name + ": it moves only while they heave")
			var r0 := BeachHaul.rollers(G, was.d)
			var r1 := BeachHaul.rollers(G, a.d)
			for i in r0.size():
				rolled = maxf(rolled, absf(float(r1[i].at) - float(r0[i].at)) - absf(float(a.d) - float(was.d)) * 0.5)
			was = a
			t += 1.0 / 60.0
		ok(absf(float(was.d) - (float(P.touch) if morning else 0.0)) < 0.001, name + ": ends in the right place")
		if ramp and not morning:
			_winds(P)
		ok(stood == (1 if ramp and not morning else int(P.heaves)), "%s: it stops after every heave, at the winch only at the end (%d)" % [name, stood])
		ok(not back, name + ": never slips back")
		ok(jump < 0.07, "%s: no jump (%.3f m in a sixtieth)" % [name, jump])
		ok(rolled < 0.0001, name + ": a log goes no more than half as far as the boat")
	_whole(name, P, ramp)
	var p := BeachHaul.pose(G, 0.0)
	ok(float(p.dry) == 1.0 and float(p.pitch) > 0.05, name + ": at rest it is dry, its bow up")
	ok(absf(float(BeachHaul.pose(G, 16.0).y)) < 0.001, name + ": far out it floats")
	ok(float(BeachHaul.pose(G, P.touch).y) < 0.2, name + ": it has just touched when they get out")
	var last := BeachHaul.pose(G, P.touch)
	var d := float(P.touch)
	while d > 0.0:                                              # up the whole way: never in the ground, never a jerk
		d -= 0.02
		var q := BeachHaul.pose(G, d)
		ok(absf(float(q.y) - float(last.y)) < 0.02 and absf(float(q.pitch) - float(last.pitch)) < 0.02, "%s: no jerk at %.2f" % [name, d])
		for k in [-2.0, -1.0, 0.0, 1.0, 2.0]:
			ok(float(q.y) - tan(float(q.pitch)) * k - 0.42 > BeachHaul.high(G, d + k) - 0.03, "%s: its keel is not in the ground at %.2f" % [name, d])
		last = q


## Y13: at the winch the boat comes up without a stop, evenly; the child steps along, his hands never farther from where his movement has them than they can reach.
func _winds(P: Dictionary) -> void:
	var T: Dictionary = BeachHaul.cfg.times
	var from := float(T.over) + float(P.there)
	var all := BeachHaul.seconds(P) - BeachHaul._besides(P)
	var e := float(BeachHaul.cfg.winch.eases)
	var least := INF
	var most := 0.0
	var far := 0.0
	var quick := 0.0
	var last := {}
	for k in int(all * 60.0):
		var t := k / 60.0
		var a := BeachHaul.at(P, from + t)
		ok(str(a.part) == "heave", "at the winch the whole time (%.2f)" % t)
		if not last.is_empty():
			var v := (float(last.d) - float(a.d)) * 60.0
			if t > e + 0.02 and t < all - e - 0.02:
				least = minf(least, v)
				most = maxf(most, v)
			far = maxf(far, absf(float(P.touch) - int(a.heave) * float(BeachHaul.cfg.heave.metres) - float(a.went) - float(a.d)))
			var goes := (int(a.heave) - int(last.heave)) * BeachHaul._one(P) + float(a.t) - float(last.t)
			ok(goes >= 0.0, "he never steps back (%.2f)" % t)
			quick = maxf(quick, goes * 60.0 / BeachHaul._one(P) * float(BeachHaul.cfg.heave.beach))
		last = a
	print("  winch: %.1f s without a stop, %.3f to %.3f m a second; the child's hands reach %.0f cm at most; his movement at most %.2f times as quick as made" % [all, least, most, far * 100.0, quick])
	ok(most - least < 0.001, "the boat goes at one speed")
	ok(far < 0.155, "his hands reach the rail (%.3f m)" % far)
	ok(quick < 2.3, "no hasty steps (%.2f)" % quick)


## The whole time on land with the last and first metres on the water, and which piece of the movement shows each of the two.
func _whole(name: String, P: Dictionary, ramp: bool) -> void:
	var X := BeachHaul.afloat(P)
	for morning in [false, true]:
		var whole := BeachHaul.whole(P) if morning else BeachHaul.whole_home(P)
		for have: float in [whole, whole * 0.7]:
			var g := 4.0
			var t := 0.0 if morning else -g
			var end := have + (g if morning else 0.0)
			var was := BeachHaul.whole_at(P, t, have, g, morning)
			ok(absf(float(was.d) - (0.0 if morning else X)) < 0.01, "%s: it begins where its course has it (%.2f)" % [name, float(was.d)])
			var last := [{}, {}]
			var jump := 0.0
			var gaps := 0
			var sat := [0, 0]
			while t < end:
				t = minf(t + 1.0 / 60.0, end)
				var a := BeachHaul.whole_at(P, t, have, g, morning)
				jump = maxf(jump, absf(float(a.d) - float(was.d)))
				was = a
				if t < 0.0 or t > have:
					continue
				for w in 2:
					var c := BeachHaul.piece(P, a, w == 1, 1, -3.4 if w == 1 else -3.0, morning)
					var l: Dictionary = last[w]
					if c.is_empty():
						sat[w] += 1
						gaps += int(not l.is_empty())                   # he does not sit down again half way
					elif not l.is_empty() and c.clip == l.clip and c.d == l.d:
						gaps += int(float(c.t) < float(l.t) - (0.01 if str(a.part) == "heave" and not a.moves else 0.0001) or float(c.t) > float(l.t) + 0.06)
					last[w] = c
			ok(absf(float(was.d) - (X if morning else 0.0)) < 0.01, "%s: it ends where its course goes on (%.2f)" % [name, float(was.d)])
			ok(jump < 0.09, "%s: no jump (%.3f m in a sixtieth)" % [name, jump])
			ok(gaps == 0, "%s: their movement runs on without a break (%d)" % [name, gaps])
			ok(morning and sat == [0, 0] or not morning and sat[0] > 0, name + ": in the morning they are there from the first moment; coming home they sit until they get up")
			var z: Dictionary = last[0]
			ok(str(z.clip) == ("out" if morning else "endR"), name + ": it ends with the right piece")
	var n := int(P.heaves)
	var went := n - int(P.astern) >= int(BeachHaul.cfg.child.least) and not ramp
	var c1 := BeachHaul.piece(P, {"part": "end", "t": 0.1, "heave": n, "tau": 0.0}, true, -1, -3.4)
	ok(str(c1.clip) == ("leavesL" if went else "endL"), name + ": the child ends where he pushed")
