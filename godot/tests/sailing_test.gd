extends SceneTree
## Tests for how the tartane and leudi sail (T2: scripts/sailing.gd, wind.gd, sailing_boat.gd, data/big_boats.json "sailing"). From the repo root:
##   godot --headless --path godot -s tests/sailing_test.gd
## Above all: tied up means rolled up, the sail never fills backwards, nothing jumps, and nothing goes faster on a faster game.

var fails := 0
var checks := 0
const DT := 1.0 / 30.0


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		if fails < 25:
			print("FAIL: ", what)


func _init() -> void:
	PropKit.ready()
	Trades.ready()
	_wind()
	_hours()
	_round()
	for kind in BigBoats.KINDS:
		for fast in [1.0, 4.0, 10.0]:
			_trip(kind, fast)
	_seen_late()
	_pause()
	_drawn()
	print("Sailing tests: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)


func _wind() -> void:
	var w := Wind.way()
	ok(absf(w.length() - 1.0) < 0.001, "the wind has a direction")
	var sea := Sea.new()
	sea.setup(ShaderMaterial.new(), 0.0)
	var big: Array = sea.waves[0]
	for q in sea.waves:
		if q[2] > big[2]:
			big = q
	ok(w.dot(big[0]) > 0.999, "it blows the way the big waves run (%s, waves %s)" % [w, big[0]])
	ok(BigBoats.wind(sea).is_equal_approx(w), "one wind for everybody")
	sea.free()
	for i in 200:
		var g := Wind.gust(Vector2(i * 13.0, i * -7.0), i * 1.7)
		ok(g > 0.7 and g < 1.3, "a gust stays a gust")


func _hours() -> void:
	var C := Sailing.cfg()
	var m := Sailing.leg(0.0, 46.0, 400.0, 0.0, 15.0, 10.0)
	var at := smoothstep(0.0, 1.0, -m.x / 46.0) * 400.0
	ok(absf(at - 15.0 - float(C.clear)) < 0.3, "the yard may go up when the boat is clear of its lane (%.1f m)" % at)
	at = (1.0 - smoothstep(0.0, 1.0, m.y / 46.0)) * 400.0
	ok(absf(at - 10.0 - float(C.clear)) < 0.3, "and all is in as far before the next one (%.1f m)" % at)
	m = Sailing.leg(5.0, 50.0, 60.0, 0.1, -1.0, -1.0)
	ok(is_inf(m.x) and is_inf(m.y), "no berth at either end: the sail stays up")
	var s := Sailing.stand({"tied": true})
	ok(s.yard == 0.0 and s.open == 0.0 and s.jib == 0.0, "tied up means rolled up")
	s = Sailing.stand({"tied": false})
	ok(s.yard == 1.0 and s.open == 1.0 and s.jib == 1.0 and s.task == "rest", "at sea it is set")
	ok(Sailing.stand({"since": -2.0, "until": 40.0}).open == 0.0 and Sailing.stand({"since": 40.0, "until": 0.0}).yard == 0.0, "rolled up until it is clear, and once it is in")
	ok(Sailing.stand({"since": 3.0, "until": 50.0}).task == "haul" and Sailing.stand({"since": 50.0, "until": 7.0}).task == "gather", "he hauls as it goes up and gathers as it comes down")
	var up := 0.0
	for i in 200:                                             # up and never down again while it goes up
		var y := float(Sailing.stand({"since": i * 0.1, "until": 100.0}).yard)
		ok(y >= up, "the yard only goes up")
		up = y
	ok(up == 1.0 and float(Sailing.stand({"since": 6.5, "until": 100.0}).yard) < 1.0 and float(Sailing.stand({"since": 9.0, "until": 100.0}).open) < 1.0, "about ten seconds")
	ok(float(Sailing.stand({"since": 1.0, "until": 1.0}).open) < 0.6 and float(Sailing.stand({"since": -3.0, "until": -3.0}).open) == 0.0, "no time to sail: it is not set")
	var short := 0.0
	for i in 40:
		short = maxf(short, float(Sailing.stand({"since": i * 0.5, "until": 20.0 - i * 0.5}).open))
	ok(short == 1.0, "a trip of twenty seconds has time for the sail")


## Round the whole compass, slowly and fast: where the wind is, there is the lee.
func _round() -> void:
	var wind := Wind.way()
	for turn: float in [6.0, -6.0, 25.0, -25.0]:
		var s := Sailing.new("tartana", 0.3)
		var yaw := atan2(wind.x, wind.y) + 1.2
		var wrong := 0.0
		var longest := 0.0
		var went := 0.0
		var over := 0
		var last := 1.0
		s.go(Vector2.ZERO, yaw, {}, 0.0, 0.0)
		for i in int(900.0 / absf(turn) / DT):
			yaw += deg_to_rad(turn) * DT
			went += 2.0 * DT
			s.go(Vector2(went, 0.0), yaw, {}, DT, DT, 1.0, i * DT)
			wrong = wrong + DT if s.push < -0.05 and s.full > 0.08 else 0.0
			longest = maxf(longest, wrong)
			if s.off < 12.0 and absf(turn) < 10.0:
				ok(s.full < 0.25 and s.flutter > 0.3, "straight into the wind it hangs slack and shakes (%.2f, %.2f)" % [s.full, s.flutter])
			if signf(s.side) != last and absf(s.side) > 0.5:
				over += 1
				last = signf(s.side)
			ok(absf(s.tiller) <= 25.0 and absf(s.lean) <= 9.0, "tiller and lean stay within bounds")
		ok(longest < 0.35, "turning %.0f degrees a second it never fills backwards (longest %.2f s)" % [turn, longest])
		ok(over >= 4, "it goes over to the other side each time (%d)" % over)
	for deg in range(0, 360, 5):                               # steady on every course
		var s := Sailing.new("leudo", 0.6)
		var yaw := deg_to_rad(deg)
		var bow := Vector2(sin(yaw), cos(yaw))
		for i in 300:
			s.go(bow * i * DT * 3.0, yaw, {}, DT, DT, 1.0, i * DT)
		var across := wind.dot(Vector2(cos(yaw), -sin(yaw)))
		ok(absf(across) < 0.12 or signf(s.side) == signf(across), "course %d: the sail lies away from the wind" % deg)
		ok(s.push > 0.0 or s.full < 0.02, "course %d: it fills from the right side" % deg)
		ok(s.off < 60.0 or s.full > 0.6, "course %d, %.0f degrees off the wind: it is full (%.2f)" % [deg, s.off, s.full])
		ok(absf(across) < 0.12 or s.lean * across >= 0.0, "course %d: the boat leans away from the wind" % deg)
		ok(s.off > 70.0 or s.sheet < 0.3, "course %d: near the wind the sheet is in" % deg)


## A whole trip, berth to berth, at a game speed: what is said each frame, and how fast it changes in real seconds.
func _trip(kind: String, fast: float) -> void:
	var Bench := load("res://tests/qa/sailing_bench.gd")
	var p: PackedVector2Array = Bench.course()
	var whole := BoatRoutes.length(p) / 3.2
	var marks := Sailing.leg(0.0, whole, BoatRoutes.length(p), 0.3, 12.0, 12.0)
	var s := Sailing.new(kind, 0.2)
	var t := -1.0
	var was := {}
	var top := {}
	var tasks := {}
	var set_ := 0.0
	while t < whole + 4.0 * fast:
		var q: Dictionary = Bench.place(p, clampf(t, 0.0, whole), whole)
		var W := {"tied": t <= 0.0 or t >= whole, "since": marks.x + t, "until": marks.y - t, "sits": true}
		s.go(q.at, q.yaw, W, DT * fast, DT, fast, t / fast)
		if t > 0.0 and t < whole:
			ok(s.aboard, "somebody is aboard under way")
			tasks[s.task] = true
		elif t <= 0.0 or t > whole + 1.0 * fast:
			ok(not s.aboard and s.open == 0.0 and s.lean == 0.0, "%s, %.0f times: tied up it is rolled up, upright and empty (%.1f s: %s)" % [kind, fast, t, s.says()])
		if fast == 1.0 and (t < -marks.x or t > marks.y):
			ok(s.open == 0.0 and absf(s.lean) < 0.3, "between the berths and other boats the sail is in and the boat upright")
		set_ = maxf(set_, s.open)
		var now := s.says()
		for k in was:
			top[k] = maxf(float(top.get(k, 0.0)), absf(float(now[k]) - float(was[k])) / DT)
		was = now
		t += DT * fast
	ok(set_ > (0.99 if fast < 5.0 else 0.4), "%s, %.0f times: the sail is set on the way (%.2f)" % [kind, fast, set_])
	for e in [["yard", 0.58], ["open", 0.58], ["jib", 0.65], ["side", 1.4], ["sheet", 0.4], ["full", 1.3], ["flutter", 1.3], ["lean", 4.1], ["tiller", 24.1]]:
		ok(float(top[e[0]]) <= float(e[1]), "%s, %.0f times: `%s` changes by %.2f a second at most (%.2f allowed)" % [kind, fast, e[0], top[e[0]], e[1]])
	if fast == 1.0:
		ok(tasks.has("haul") and tasks.has("gather") and tasks.has("rest"), "the second man hauls, rests and gathers")
	ok(s.settled, "%s, %.0f times: tied up again, there is nothing more to do" % [kind, fast])


## Turning the camera away and back, or loading a game at sea: at once as the one that was watched all along.
func _seen_late() -> void:
	var Bench := load("res://tests/qa/sailing_bench.gd")
	var p: PackedVector2Array = Bench.course()
	var whole := BoatRoutes.length(p) / 3.2
	var marks := Sailing.leg(0.0, whole, BoatRoutes.length(p), 0.3, 12.0, 12.0)
	var s := Sailing.new("tartana", 0.2)
	var worst := 0.0
	var i := 0
	while i * DT < whole:
		var t := i * DT
		var q: Dictionary = Bench.place(p, t, whole)
		var W := {"tied": false, "since": marks.x + t, "until": marks.y - t}
		s.go(q.at, q.yaw, W, DT, DT, 1.0, t)
		if i % 30 == 0:
			var o := Sailing.new("tartana", 0.2)
			o.go(q.at, q.yaw, W, DT, DT, 1.0, t)
			ok(absf(o.yard - s.yard) < 0.03 and absf(o.open - s.open) < 0.03 and absf(o.jib - s.jib) < 0.08, "at %.0f s: seen for the first time the sail is as far up as it was" % t)
			worst = maxf(worst, absf(o.full - s.full))
		i += 1
	print("Sailing tests: first seen at a bad moment, the sail's fullness differs by %.2f at most (out of sight)" % worst)


func _pause() -> void:
	var s := Sailing.new("leudo", 0.4)
	var yaw := 0.7
	for i in 40:
		s.go(Vector2(i * 0.1, 0), yaw + i * 0.01, {}, DT, DT, 1.0, i * DT)
	var was := str(s.says())
	for i in 40:
		s.go(Vector2(4.0, 0), yaw + 0.4, {}, 0.0, 0.0, 1.0, 40 * DT)
	ok(str(s.says()) == was, "on pause nothing moves")


## The drawn boat: two men aboard, once, at their places; ashore when it is tied up; the old boats are left alone.
func _drawn() -> void:
	var holder := Node3D.new()
	SailingBoat.all = true
	SailingBoat.of(PropKit.add(holder, "tartana", Vector3.ZERO, 0.0, "Afloat"), "first")
	for i in 400:                                             # the men's file is read beside the game: wait for it
		if SailingBoat._read():
			break
		OS.delay_msec(10)
	for id in BigBoats.KINDS:
		var b := PropKit.add(holder, id, Vector3.ZERO, 0.0, "Afloat")
		var s := SailingBoat.of(b, "test")
		ok(SailingBoat.of(b, "test") == s, "%s: one crew for one boat" % id)
		var parts := b.find_children("*", "MeshInstance3D", true, false).size()
		s.go(Transform3D.IDENTITY, {"tied": true}, DT, DT, 1.0, Vector3.ZERO, [])
		ok(s.men() == 0 and b.find_children("*", "MeshInstance3D", true, false).size() == parts, "%s: nobody aboard at its berth, and nothing made for them" % id)
		ok(str(b.get_meta("sail_state")) == "berth", "%s: rolled up" % id)
		var lean := 0.0
		for i in 200:
			SailingBoat.clock += DT
			lean = s.go(Transform3D(Basis(Vector3.UP, 1.9), Vector3(i * 0.1, 0, 0)), {"tied": false}, DT, DT, 1.0, Vector3.ZERO, [])
		ok(s.men() == 2 and b.find_children("*", "MeshInstance3D", true, false).size() == parts + 2, "%s: two men at sea, one draw each" % id)
		ok(str(b.get_meta("sail_state")) == "sea", "%s: set" % id)
		ok(absf(lean) > deg_to_rad(1.5) and absf(lean) < deg_to_rad(9.0), "%s: it leans a few degrees (%.1f)" % [id, rad_to_deg(lean)])
		var up := (Basis(Vector3.BACK, lean) * Vector3.RIGHT).y      # its port rail
		ok(up * s.rule.side < 0.0, "%s: the rail on the sail's side goes down" % id)
		var R: Dictionary = BigBoats.cfg[id].rig
		var seat: Vector3 = s.helmsman.position
		ok(absf(seat.z - float(R.tiller.pivot[2])) < 1.6 and s.hand.position.distance_to(BigBoats.rig_of(b).position + Vector3(R.rope_man.stands[0], R.rope_man.stands[1], R.rope_man.stands[2])) < 1.0, "%s: one at the tiller, one at the halyard" % id)
		s.go(Transform3D.IDENTITY, {"tied": true}, DT, 9.0, 1.0, Vector3.ZERO, [])
		ok(s.men() == 0, "%s: ashore once it is tied up" % id)
		var away := [Plane(Vector3.RIGHT, -100.0)]
		SailingBoat.all = false
		s.go(Transform3D.IDENTITY, {"tied": false}, DT, DT, 1.0, Vector3.ZERO, away)
		ok(not s.rule.seen, "%s: out of the picture it is let be" % id)
		ok(s.rests(Vector3.ZERO, false, away), "%s: and nothing is worked out for it" % id)
		ok(not s.rests(Vector3.ZERO, false, []), "%s: back in the picture it is" % id)
		# far from the eye one frame in three is worked out, and no time gets lost; close by every one
		for e: float in [400.0, 10.0]:
			var one := SailingBoat.of(PropKit.add(holder, id, Vector3.ZERO, 0.0, "Afloat"), "far")
			var worked := 0
			var last := ""
			for i in 91:
				one.go(Transform3D(Basis(Vector3.UP, 1.9), Vector3(i * 0.1, 0, 0)), {"tied": false, "since": i * DT, "until": INF}, DT, DT, 1.0, Vector3(0, e, 0), [])
				if str(one.rule.says()) != last:
					last = str(one.rule.says())
					worked += 1
			ok(worked <= 32 if e > 100.0 else worked > 60, "%s: seen from %d m it is worked out %d times in 91 frames" % [id, e, worked])
			ok(absf(one.rule.yard - Sailing.stand({"since": 90 * DT}).yard) < 0.06, "%s: and its yard is where it should be (%.2f)" % [id, one.rule.yard])
			for i in 400:
				one.go(Transform3D(Basis(Vector3.UP, 1.9), Vector3(9, 0, 0)), {"tied": true}, DT, DT, 1.0, Vector3(0, e, 0), [])
			ok(one.rests(Vector3(9, 0, 0), true, []) and one.rule.lean == 0.0 and one.rule.open == 0.0, "%s: tied up with all put away it asks for nothing" % id)
			ok(not one.rests(Vector3(9, 0, 0), false, []), "%s: until it leaves" % id)
		SailingBoat.all = true
	ok(SailingBoat.of(PropKit.add(holder, "gozzo", Vector3.ZERO, 0.0), "test") == null, "other boats are left as they are")
	var g := PropKit.add(holder, "gozzo_vela", Vector3.ZERO, 0.0, "Afloat")   # SAIL1: the sailing gozzo sets its sail, too, and nobody is aboard
	var gs := SailingBoat.of(g, "test")
	for i in 60:
		gs.go(Transform3D(Basis.IDENTITY, Vector3(0, 0, i * DT)), {"tied": false, "since": i * DT - 5.0, "until": INF}, DT, DT, 1.0, Vector3.ZERO, [])
	var rig: MeshInstance3D = g.get_node("Boat/Rig")
	ok(rig.get_instance_shader_parameter(&"sail").x == 0.0 and rig.get_instance_shader_parameter(&"trim").x == 1.0, "the sailing gozzo: its sail is rolled up along its yard until it is clear")
	for i in 400:
		gs.go(Transform3D(Basis.IDENTITY, Vector3(0, 0, 2.0 + i * DT)), {"tied": false, "since": i * DT, "until": INF}, DT, DT, 1.0, Vector3.ZERO, [])
	ok(rig.get_instance_shader_parameter(&"sail").x > 0.99 and gs.men() == 0 and str(g.get_meta("sail_state")) == "sea", "then it is set")
	for i in 900:
		gs.go(Transform3D(Basis.IDENTITY, Vector3(0, 0, 15.0)), {"tied": true}, DT, DT, 1.0, Vector3.ZERO, [])
	ok(gs.rule.settled and rig.get_instance_shader_parameter(&"sail").x == 0.0 and absf(rig.get_instance_shader_parameter(&"trim").y - float(SailGozzo.numbers().states.berth.sheet)) < 0.001, "and rolled up as any other at its berth")
	StoneRun.set_on("big_boats", false)
	ok(SailingBoat.of(PropKit.add(holder, "leudo", Vector3.ZERO, 0.0, "Sailing"), "test") == null, "and so are the old big boats")
	StoneRun.set_on("big_boats", true)
	holder.free()
