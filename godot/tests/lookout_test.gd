extends SceneTree
## EXPLORE1: what is seen from a boat, when an island is charted, and a boat's trip round one.
##   godot --headless --path godot --script res://tests/lookout_test.gd [-- --land=vernazza|manarola|riomaggiore]

var checks := 0
var failed := 0


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		failed += 1
		print("FAILED: ", what)


## The sea bed, by name: SeaLanes keeps it to the end (A4).
func _ground(x: float, z: float) -> float:
	return Island.parts(x, z).x


func begin() -> void:
	Chart.reset(Lands.home)
	UnknownSea.reset()
	UnknownSea.open_charted()


func _initialize() -> void:
	PlotField.land = "island"
	Island.ready()
	Chart.ready()
	Chart.on = true
	StoneRun.ready()
	SeaSpeed.ready()
	begin()
	var r := Rect2()
	for s in Island.isles:
		var sq := Rect2((s.at as Vector2) - Vector2.ONE * float(s.half), Vector2.ONE * float(s.half) * 2.0)
		r = sq if r.size == Vector2.ZERO else r.merge(sq)
	SeaLanes.setup(_ground, r)
	var S: Dictionary = UnknownSea.cfg.sight
	# on the open sea: a round of so many metres, and no more
	var sea := Vector2(875, -70)
	UnknownSea.look_from(sea)
	ok(UnknownSea.left_at(sea) == 0 and UnknownSea.seen_at(sea + Vector2(110, 0)) and UnknownSea.seen_at(sea + Vector2(-78, 78)), "she sees about 120 m of open sea")
	ok(not UnknownSea.seen_at(sea + Vector2(132, 0)) and UnknownSea.left_at(sea + Vector2(0, 155)) == 255, "and no more")
	ok(not UnknownSea.look_from(sea), "once from each spot")
	for i in range(1, Island.isles.size()):
		begin()
		var s: Dictionary = Island.isles[i]
		var nm := str(s.name)
		ok(Lookout.coast(i).size() > 40 and Lookout.share(i) == 0.0, "%s: its coast, %d squares, all covered" % [nm, Lookout.coast(i).size()])
		var way := Lookout.round_from(i, Vector2.ZERO, SeaLanes.path)
		ok(way.size() > 6 and SeaLanes.crosses_land(way) == null, "%s: a way round it, over water (%d m)" % [nm, int(SeaLanes.length(way))])
		# the first look: the near side is open, the far side is not
		var first := way[0]
		UnknownSea.look_from(first)
		var to := (first - (s.at as Vector2)).normalized()
		var near: Vector2 = s.at + to * (UnknownSea.reach(i, to) - 6.0)
		var far: Vector2 = s.at - to * (UnknownSea.reach(i, -to) - 6.0)
		ok(UnknownSea.glimpsed.has(nm) and UnknownSea.shows(nm) and not Chart.known(nm), "%s: sighted, and not charted" % nm)
		ok(UnknownSea.seen_at(near) and UnknownSea.open_at(nm, near) and not UnknownSea.hides(near) and UnknownSea.sailed(near), "%s: the side before her can be used" % nm)
		ok(UnknownSea.left_at(far) == 255 and not UnknownSea.open_at(nm, far) and UnknownSea.hides(far) and not UnknownSea.sailed(far), "%s: the far side stays covered" % nm)
		ok(UnknownSea.ground(far.x, far.y) < 0.0 and UnknownSea.ground(near.x, near.y) > -1.0, "%s: the camera knows the near side only" % nm)
		ok(UnknownSea.called(nm).begins_with("the "), "%s: no name yet" % nm)
		ok(Lookout.share(i) > 0.02 and Lookout.share(i) < 0.5, "%s: %d%% of its coast after one look" % [nm, int(100 * Lookout.share(i))])
		# nothing behind higher ground: what one look opens, a straight line from her eye reaches
		var wrong := 0
		var opened := 0
		for k: int in Lookout.from(first):
			var p := UnknownSea._middle(k)
			var d := first.distance_to(p)
			var h := maxf(0.0, Island.parts(p.x, p.y).x)
			opened += 1
			for j in range(1, int(d / 4.0)):
				var q := first.lerp(p, j * 4.0 / d)
				if q.distance_to(p) > 20.0 and Island.parts(q.x, q.y).x > lerpf(float(S.eye), h, j * 4.0 / d) + 5.0:
					wrong += 1
					break
		ok(opened > 300 and wrong <= opened / 50, "%s: %d of %d squares lie behind higher ground" % [nm, wrong, opened])
		# once round it: piece by piece, and charted before the planned way ends
		var was := 0.0
		var steps := 0
		var at_ := -1.0
		var d := 0.0
		while d < SeaLanes.length(way) and at_ < 0.0:
			UnknownSea.look_from(SeaLanes.along(way, d / SeaLanes.length(way)).at)
			steps += int(Lookout.share(i) > was + 0.001)
			was = Lookout.share(i)
			if Chart.known(nm):
				at_ = d / SeaLanes.length(way)
			d += 16.0
		ok(steps > 5, "%s: it opens in %d steps" % [nm, steps])
		ok(at_ > 0.3 and was >= float(S.charted) - 0.001, "%s: charted after %d%% of the way round (%d%% of its coast)" % [nm, int(at_ * 100), int(was * 100)])
		ok(Chart.found == [nm] and Chart.go(0.0) and Chart.news().charted == [nm] and Chart.found.is_empty(), "%s: told once" % nm)
		ok(UnknownSea.open_charted() == [nm] and UnknownSea.seen_at(far) and UnknownSea.open_at(nm, far), "%s: then all of it opens" % nm)
	# a course of his own: round the land he knows, straight through what he does not
	begin()
	var s1: Dictionary = Island.isles[1]
	var out1: Vector2 = (s1.at as Vector2).normalized()
	var a1 := out1 * (UnknownSea.reach(0, out1) + 60.0)
	var b1: Vector2 = s1.at + out1 * (UnknownSea.reach(1, out1) + 90.0)
	SeaLanes.path(a1, b1)
	var boxes := [Rect2((s1.at as Vector2) - Vector2.ONE * (float(s1.half) + 20.0), Vector2.ONE * (float(s1.half) * 2.0 + 40.0))]
	var hidden := func(p: Vector2) -> bool: return not UnknownSea.seen_at(p)
	var blind := SeaLanes.blind(boxes, hidden)
	ok(SeaLanes.path_on(blind, a1, b1) == PackedVector2Array([a1, b1]), "straight on through an island nobody has seen")
	ok(SeaLanes.nearest_on(blind, s1.at, 30.0) == s1.at, "a point on it is a point on the water")
	ok(SeaLanes.nearest_on(blind, Vector2.ZERO, 30.0) == Vector2.INF, "but none on land he knows")
	var stop := SeaLanes.first_stop(PackedVector2Array([a1, b1]))
	ok(stop < a1.distance_to(b1) and Island.coast((a1 + out1 * (stop - 30.0)).x, (a1 + out1 * (stop - 30.0)).y) < -15.0, "she finds land after %.0f m, and stops before it" % stop)
	ok(SeaLanes.path(a1, b1).size() > 2, "the real sea is as it was")
	UnknownSea.look_from(a1 + out1 * (stop - 30.0))
	blind = SeaLanes.blind(boxes, hidden)
	var round1 := SeaLanes.path_on(blind, a1, b1)
	ok(round1.size() > 2 and UnknownSea.seen_at(round1[1]), "the side she has seen is land from now on: %s" % round1)
	var behind: PackedVector2Array = PackedVector2Array([Vector2(500, 600), Vector2(900, 620)])
	ok(SeaLanes.first_stop(behind) == INF, "open water: nothing stops her")
	# the trip: out, a wait, round, home another way
	begin()
	var t := Chart.send(0, "giannutri", "gozzo", 100.0, Vector2(300, 0), Vector2(900, 0), PackedVector2Array([Vector2(300, 0), Vector2(900, 0), Vector2(900, 300)]))
	var turn := float(SeaSpeed.cfg.explore.turn)
	ok(is_equal_approx(Chart.whole(t), 200.0 + turn) and Chart.way_home(t) == t.path, "without a way home of its own it comes back the way it went, as before")
	t["back"] = PackedVector2Array([Vector2(300, 0), Vector2(300, 300), Vector2(900, 300)])
	t["secs_back"] = 150.0
	t["wait"] = 30.0
	ok(is_equal_approx(Chart.whole(t), 100.0 + 30.0 + turn + 150.0) and is_equal_approx(Chart.turns(t), 130.0 + turn), "with one it takes its time")
	var last: Vector2 = Chart.at(t).at
	var jump := 0.0
	var swing := 0.0
	var head: Vector2 = Chart.at(t).heading
	for k in int(Chart.whole(t)) * 4:
		var w := Chart.at(t, (k + 1) * 0.25)
		jump = maxf(jump, last.distance_to(w.at))
		swing = maxf(swing, absf(head.angle_to(w.heading)))
		last = w.at
		head = w.heading
	ok(jump < 6.0, "it never jumps (%.1f m in a quarter of a second)" % jump)
	ok(swing < 0.75, "nor spins (%.2f)" % swing)
	ok((Chart.at(t, 115.0).at as Vector2).distance_to(Vector2(900, 300)) < 0.1 and not Chart.at(t, 115.0).back and Chart.at(t, 150.0).back, "it lies at the far end while it waits")
	ok(last.distance_to(Vector2(300, 0)) < 0.5, "and is home at its hour")
	# followed in great steps it sees as much as in small ones
	UnknownSea.reset()
	t.gone = 0.0
	UnknownSea.follow(t)
	t.gone = 99.0
	UnknownSea.follow(t)
	ok(UnknownSea.seen_at(Vector2(700, 0)) and UnknownSea.seen_at(Vector2(880, 0)) and UnknownSea.seen_at(Vector2(900, 250)), "nothing is left out when the hours go by fast")
	# what may be drawn of its course: as far as he knows the water
	UnknownSea.reset()
	t["round"] = true
	t.isle = "gorgona"
	t.gone = 50.0
	ok(UnknownSea.told_way(t, Chart.course(t))[-1].distance_to(Chart.at(t).at) < 0.5, "on its way out: as far as it has come")
	t.gone = Chart.turns(t) + 20.0
	var told := UnknownSea.told_way(t, Chart.course(t))
	ok(SeaLanes.length(told) < 10.0, "on its way home through unknown water: nothing ahead of it")
	UnknownSea.along(Chart.way_home(t))
	told = UnknownSea.told_way(t, Chart.course(t))
	ok(told[0].distance_to(Vector2(300, 0)) < 9.0 and told[-1].distance_to(Chart.at(t).at) < 0.5, "through water he has seen: all of it")
	print("lookout test: %d checks, %d failed" % [checks, failed])
	quit(1 if failed > 0 else 0)
