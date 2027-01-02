extends SceneTree
## FPS2: somebody on his way, worked out once (scripts/walker.gd), stands and moves exactly as Movers.where and Movers.carries have it. godot --headless --path godot -s tests/walker_test.gd
var bad := 0
var n := 0


func ok(c: bool, what: String) -> void:
	n += 1
	if not c:
		bad += 1
		print("  FAIL: ", what)


## Where and how he was drawn before there were Walkers (movers_view.gd, v1.546).
func _was(t: Dictionary, w: Dictionary, folk: bool) -> Transform3D:
	var d: Vector2 = w.dir
	var by := float(t.aside)
	if t.has("room"):
		var room: PackedFloat32Array = t.room[1 if bool(w.back) else 0]
		by = minf(by, lerpf(room[int(w.i) - 1], room[int(w.i)], float(w.u)))
	var at: Vector2 = (w.at as Vector2) + Vector2(-d.y, d.x) * by
	var b := Basis(Vector3.UP, atan2(d.x, d.y))
	b = b.scaled(Vector3.ONE * float(t.tall)) if folk else b * Basis(Vector3.RIGHT, -atan(clampf(float(w.slope), -0.5, 0.5)))
	return Transform3D(b, Vector3(at.x, float(w.y), at.y))


## DEMO-EFFORT1 (2 Jan 2027): a carrier walks the level at the rules' pace and is slow only where the way climbs, and is there on time.
func _paced() -> void:
	RealCarry.ready()
	RealCarry.on = true
	RealCarry.apply()
	var sp := float(NewTime.cfg.speed.person)
	var cum := PackedFloat32Array([0.0, 40.0, 50.0, 60.0])     # 40 m level, 10 m of steps 5 m up, 10 m level
	var W := {"cum": cum, "len": 60.0, "ys": PackedFloat32Array([0.0, 0.0, 5.0, 5.0])}
	var secs := 60.0 / sp + 5.0 * 8.0 / sp                      # as the rules reckon it: metres and 8 for each metre up
	var at_level := LiveView.paced(W, (40.0 / sp) / secs, secs, "person") * 60.0
	ok(absf(at_level - 40.0) < 0.05, "the level part at the rules' pace: at 40 m when 40 m of time has gone (%.2f)" % at_level)
	ok(absf(LiveView.paced(W, 0.999999, secs, "person") - 1.0) < 0.001, "there on time")
	var on_steps := LiveView.paced(W, (40.0 / sp + 0.5 * (10.0 / sp + 40.0 / sp)) / secs, secs, "person") * 60.0
	ok(absf(on_steps - 45.0) < 0.05, "half way up the steps at half of their time (%.2f)" % on_steps)
	ok(absf(LiveView.paced({"cum": cum, "len": 60.0, "ys": PackedFloat32Array([0.0, 0.0, 0.0, 0.0])}, 0.3, 60.0 / sp, "person") - 0.3) < 0.0001, "a level way: an even pace, as before")
	ok(absf(LiveView.paced(W, 0.3, 30.0 / sp, "person") - 0.3) < 0.0001, "a trip quicker than its metres (a shopper's): an even pace, as before")


## DEMO-EFFORT2 (2 Jan 2027, Adam: "Going downhill costs nothing"): a metre up costs effort.climb, a metre down nothing but its metres; the way back has its own
## effort and so its own time; drawn, the walker goes down at his level pace.
func _downhill() -> void:
	Households.ready()
	var climb := float(Households.cfg.effort.climb)
	ok(float(Households.cfg.effort.get("down", -1.0)) == 0.0, "households.json effort.down is 0")
	var p := PackedVector2Array([Vector2(0, 0), Vector2(40, 0), Vector2(50, 0), Vector2(60, 0)])      # 40 m level, 10 m of steps 5 m up, 10 m level
	var ys := PackedFloat32Array([0.0, 0.0, 5.0, 5.0])
	var rp := p.duplicate()
	rp.reverse()
	var rys := ys.duplicate()
	rys.reverse()
	var up := Track.effort_of(p, ys)
	var down := Track.effort_of(rp, rys)
	ok(absf(up - (60.0 + 5.0 * climb)) < 0.01, "up the steps: 60 m + 5 m x climb (%.1f)" % up)
	ok(absf(down - 60.0) < 0.01, "down the same steps: only its 60 m (%.1f)" % down)
	var wavy := Track.effort_of(p, PackedFloat32Array([0.0, 3.0, 1.0, 4.0]))
	ok(absf(wavy - (60.0 + 6.0 * climb)) < 0.01, "up 3, down 2, up 3: only the 6 m up count (%.1f)" % wavy)
	ok(LiveFish.back_eff({}, "land:a", "stall:1", up, "person") == up, "without the field the way back is the way out, as before")
	LiveFish.back_way = _back_of
	ok(absf(LiveFish.back_eff({}, "land:a", "stall:1", up, "person") - down) < 0.01, "the rules' way back: its own effort (%.1f)" % LiveFish.back_eff({}, "land:a", "stall:1", up, "person"))
	ok(LiveFish.back_eff({}, "land:b", "stall:1", up, "person") == up, "a way back that is not known yet: the way out's, as before")
	LiveFish.back_way = Callable()
	RealCarry.ready()
	RealCarry.on = true
	RealCarry.apply()
	var sp := float(NewTime.cfg.speed.person)
	var cum := PackedFloat32Array([0.0, 10.0, 20.0, 60.0])
	var W := {"cum": cum, "len": 60.0, "ys": rys}
	var half := LiveView.paced(W, 0.5, down / sp, "person")
	ok(absf(half - 0.5) < 0.001, "walking down, timed as the rules now time it: his level pace all the way (at %.3f of the way at half time)" % half)
	var back_s := NewTime.trip_hours(down, "person", 10.0)
	var out_s := NewTime.trip_hours(up, "person", 10.0)
	ok(back_s < out_s * 0.7, "the walk back down takes less time than the climb up (%.4f h against %.4f h)" % [back_s, out_s])


func _back_of(_T: Dictionary, from: String, _to: String, _eff: float, _who: String) -> float:
	if from != "land:a":
		return NAN
	var p := PackedVector2Array([Vector2(60, 0), Vector2(50, 0), Vector2(40, 0), Vector2(0, 0)])
	return Track.effort_of(p, PackedFloat32Array([5.0, 5.0, 0.0, 0.0]))


func _initialize() -> void:
	_paced()
	_downhill()
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var most := 0.0
	var turned := 0.0
	var steps := 0.0
	var other := 0
	var loads := 0
	for k in 60:
		var p := PackedVector2Array([Vector2(rng.randf() * 50.0, rng.randf() * 50.0)])
		var cum := PackedFloat32Array([0.0])
		var ys := PackedFloat32Array([rng.randf() * 5.0])
		for i in rng.randi_range(2, 40):
			p.append(p[-1] + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.3, 4.0))
			cum.append(cum[-1] + p[-1].distance_to(p[-2]))
			ys.append(ys[-1] + rng.randf_range(-0.6, 0.6))
		var kind: String = ["people", "mule", "cart"][k % 3]
		var t := {"kind": kind, "path": p, "cum": cum, "len": cum[-1], "speed": rng.randf_range(0.8, 1.6), "start": rng.randf() * 100.0, "stay": rng.randf_range(0.0, 40.0), "aside": rng.randf_range(0.0, 0.8),
			"tall": rng.randf_range(0.9, 1.1), "step": rng.randf(), "ys": ys, "good": "wood", "n": rng.randi_range(1, 4), "beat": rng.randf()}
		if k % 4 != 0:
			var a := PackedFloat32Array()
			var b := PackedFloat32Array()
			for i in p.size():
				a.append(rng.randf() * 0.9)
				b.append(rng.randf() * 0.9)
			t["room"] = [a, b]
		if k % 5 == 0:
			var far := PackedFloat32Array([0.0])
			var hs := PackedFloat32Array([1.0])
			while far[-1] < cum[-1]:
				far.append(far[-1] + 0.35)
				hs.append(hs[-1] + rng.randf_range(0.0, 0.2))
			t["treads"] = [far, hs]
		if k % 6 == 0:
			t["why"] = "gather"
		elif k % 9 == 0:
			t["why"] = "water"
		if k % 2 == 1:                                           # DEMO-EFFORT3: half of them slow up the climb, each way its own time
			t.merge(Movers.efforts(cum, ys))
			t["go"] = (t.out_e as PackedFloat32Array)[-1] / float(t.speed)
			t["home"] = (t.home_e as PackedFloat32Array)[-1] / float(t.speed)
		t["end"] = float(t.start) + Movers.go_of(t) + Movers.home_of(t) + float(t.stay)
		var w := Walker.new()
		w.folk = kind == "people"
		w.tall = float(t.tall) if w.folk else 1.0
		w.takes(t)
		w.aside = t.aside
		w.step = t.step
		w.start = t.start
		w.end = t.end
		w.stay = t.stay
		w.walks = Movers.go_of(t)
		w.walks_home = Movers.home_of(t)
		w.out_e = t.get("out_e", Movers.EVEN)
		w.home_e = t.get("home_e", Movers.EVEN)
		w.why = {"gather": 1, "water": 2}.get(t.get("why"), 0)
		w.beat = t.beat
		w.n = t.n
		w.stride = 1.3
		for i in 200:
			var now: float = lerpf(t.start, t.end, i / 199.0) if k % 2 == 0 else rng.randf_range(t.start, t.end)      # (one after the other, and jumping about)
			var was := Movers.where(t, now)
			if not was.seen:
				continue
			w.at_time(now)
			var T := _was(t, was, w.folk)
			most = maxf(most, T.origin.distance_to(w.where.origin))
			for c in 3:
				turned = maxf(turned, T.basis[c].distance_to(w.where.basis[c]))
			steps = maxf(steps, absf(float(was.walked) - w.walked))
			other += int(bool(was.still) != w.still or bool(was.back) != w.back)
			if w.folk:
				var c := Movers.carries(t, was, now)
				var g := [] if w.holds(now) == 0 else ["water_empty" if w.why == 2 and w.out_yet(now) else ("water" if w.why == 2 else "wood"), w.holds(now)]
				loads += int(str(c) != str(g))
	ok(most < 0.001, "he is where he was before (at most %.5f m off)" % most)
	ok(turned < 0.001, "and faces the same way, as tall and as steep (%.5f)" % turned)
	ok(steps < 0.001, "and has walked as far, so that his legs are in the same step (%.5f m)" % steps)
	ok(other == 0, "he waits and turns back at the same moments (%d not)" % other)
	ok(loads == 0, "and carries the same (%d not)" % loads)
	# how seldom he may be asked
	ok(Walker.rests(20.0, 0.04, 0.0012) == 1 and Walker.rests(150.0, 0.04, 0.0012) == 3 and Walker.rests(1000.0, 0.3, 0.0012) == 3 and Walker.rests(150.0, 0.04, 0.0) == 1,
		"near by he takes a step in every picture, far off in every third at most, and with far_step 0 always")
	var bent := Walker.new()                                   # ten metres straight on, a sharp corner, ten metres
	var pts := PackedVector2Array()
	var cs := PackedFloat32Array()
	for i in 41:
		pts.append(Vector2(minf(i * 0.5, 10.0), maxf(0.0, i * 0.5 - 10.0)))
		cs.append(i * 0.5)
	bent.takes({"path": pts, "cum": cs, "len": 20.0})
	bent.aside = 0.5
	bent.goes_to(4.0, false, false)
	var straight := bent.bend()
	bent.goes_to(9.7, false, false)
	ok(is_equal_approx(straight, 1.0) and bent.bend() > 1.5, "at a sharp corner he moves more than he walks, and is asked oftener (%.2f, %.2f)" % [straight, bent.bend()])
	print("walker_test: %d checks, %d failed" % [n, bad])
	quit(1 if bad else 0)
