extends SceneTree
## Tests for the round net thrown from a gozzo (H2: scripts/net_throw.gd, scripts/net_show.gd, kit/props/gozzo/net.res). Run from the repo root:
##   godot --headless --path godot -s tests/net_test.gd

var fails := 0
var checks := 0
var T := {}


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("FAIL: ", what)


func _init() -> void:
	StoneRun.set_on("gozzo", true)
	StoneRun.set_on("net", true)
	NetShow.ready()
	T = NetShow.parts.times
	_moments()
	_hands()
	_hold()
	_oars()
	_lamp()
	_minute()
	_faster()
	_neighbours()
	_boat()
	print("Net tests: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)


func _img(t: Texture2D) -> Image:
	return t.get_image()


## Where a point is at this second of the movement, worked out as the shader does.
func _place(im: Image, points: int, p: int, t: float) -> Vector3:
	var m := NetShow.moment(t)
	var out := Vector3.ZERO
	for k in 4:
		var i := int((m[0] as Vector4)[k]) * points + p
		var c := im.get_pixel(i % 2048, i / 2048)
		out += Vector3(c.r, c.g, c.b) * (m[1] as Vector4)[k]
	return out


## O3: some corners of him (0) or of his clothes (1) at this second: he is bent by bones (net_bones.res).
func _him(s: int, t: float, only := PackedInt32Array()) -> PackedVector3Array:
	return RopeMan.corners(NetShow.him, s, RopeMan.row_at(NetShow.him.times, t), only)


## The farthest any corner of him and his clothes is at one second from where it is at another.
func _apart(a: float, b: float) -> float:
	var most := 0.0
	for s in 2:
		var x := _him(s, a)
		var y := _him(s, b)
		for i in range(0, x.size(), 7):
			most = maxf(most, x[i].distance_to(y[i]))
	return most


func _moments() -> void:
	var P := NetShow.parts
	var at: PackedFloat32Array = P.at
	for i in at.size() - 1:
		ok(at[i] < at[i + 1] + 0.0001, "the moments are in order (%d)" % i)
	for k in 700:
		var t := k * 0.06
		var m := NetShow.moment(t)
		var w: Vector4 = m[1]
		ok(absf(w.x + w.y + w.z + w.w - 1.0) < 0.0001, "the four moments count for one whole at %.2f s" % t)
		ok(absf(at[int(m[0].x)] * w.x + at[int(m[0].y)] * w.y + at[int(m[0].z)] * w.z + at[int(m[0].w)] * w.w - minf(t, at[at.size() - 1])) < 0.001, "and stand for the right time at %.2f s" % t)
	# the joins: a throw ends as it began; he sits as the rowing man sits
	var nt := _img(P.net_places)
	var most := maxf(_apart(float(T.up), float(T.lay) - 0.0001), _apart(float(T.lay), float(T.lay) - 0.0001))
	var mostn := 0.0
	for p in range(0, int(P.net_points) - int(P.NL) - 28, 3):
		mostn = maxf(mostn, _place(nt, P.net_points, p, float(T.up)).distance_to(_place(nt, P.net_points, p, float(T.lay) - 0.0001)))
		mostn = maxf(mostn, _place(nt, P.net_points, p, 0.0).distance_to(_place(nt, P.net_points, p, float(T.end) - 0.0001)))
	ok(most < 0.004, "he ends a throw as he began it (%.1f mm)" % (most * 1000.0))
	ok(mostn < 0.02, "and so does the net (%.1f mm)" % (mostn * 1000.0))
	print("joins: he %.1f mm, the net %.1f mm at most" % [most * 1000.0, mostn * 1000.0])


## A night boat has a lamp on a post on its foredeck (trades.json night_boats): the net flies past it.
func _lamp() -> void:
	Rowing.ready()
	Trades.ready()
	var N: Dictionary = Trades.cfg.night_boats
	var foot := Vector3(Rowing.cfg.look.lamp_at[0], Rowing.cfg.look.lamp_at[1], Rowing.cfg.look.lamp_at[2])
	var glass := foot + Vector3(N.glass_at[0], N.glass_at[1], N.glass_at[2])
	var nt := _img(NetShow.parts.net_places)
	var near := INF
	var when := 0.0
	var t := float(T.release) - 1.0
	while t < float(T.land) + 0.3:
		for p in range(0, int(NetShow.parts.net_points), 5):
			var q := _place(nt, NetShow.parts.net_points, p, t)
			var d := minf(q.distance_to(Geometry3D.get_closest_point_to_segment(q, foot, foot + Vector3(0, 1.25, 0))) - 0.05, q.distance_to(glass) - 0.2)
			if d < near:
				near = d
				when = t
		t += 0.04
	print("a night boat's lamp: the net passes it at %.2f m (at %.2f s)" % [near, when])
	ok(near > 0.05, "the net does not touch the lamp of a night boat (%.2f m)" % near)


## His sitting shape at the first moment and at the last against the rowing man's.
func _hands() -> void:
	var H := GozzoNew._him
	for s in 2:
		var some := PackedInt32Array(range(0, ((H.mesh as ArrayMesh).surface_get_arrays(s)[Mesh.ARRAY_VERTEX] as PackedVector3Array).size(), 7))
		var sit := RopeMan.corners(H, s, float(H.clips.laid[0]), some)
		for t in [0.0, float(T.end)]:
			var now := _him(s, t, some)
			var most := 0.0
			for i in sit.size():
				most = maxf(most, sit[i].distance_to(now[i]))
			print("at %.0f s, %s: %.1f mm from the rowing man" % [t, "his clothes" if s else "he", most * 1000.0])
			ok(most < (0.03 if s else 0.015), "at %.0f s he sits as the rowing man does (%.1f mm)" % [t, most * 1000.0])


## His hands on the net and the line, from when he takes it up until he has laid it down. A hand = the points of his skin round an oar's handle at the moment he
## has them out. (How near each closed hand is, to the millimetre and 48 times a second: tools/kit/props/gozzo_new/net/check.py.)
func _hold() -> void:
	var P := NetShow.parts
	var nt := _img(P.net_places)
	var O: Array = P.oars
	var hands := [PackedInt32Array(), PackedInt32Array()]
	var him := _him(0, float(T.out))
	for i in him.size():
		for s in 2:
			var h: Vector3 = O[O.size() - 1][s][0]
			var d := (O[O.size() - 1][s][1] as Vector3).normalized()
			if him[i].distance_to(Geometry3D.get_closest_point_to_segment(him[i], h, h + d * 0.22)) < 0.06:
				hands[s].append(i)
	ok(hands[0].size() > 60 and hands[1].size() > 60, "both his hands are found (%d and %d points)" % [hands[0].size(), hands[1].size()])
	var n := int(P.NR) * int(P.NS)
	var most := 0.0
	var when := 0.0
	var t := float(T.up)
	while t < float(T.lay):
		var line := []                                          # the hand line, and near him the net itself
		for p in int(P.NL):
			line.append(_place(nt, P.net_points, n + p, t))
		var near := INF
		var cords := []
		if t < float(T.release) or t > float(T.lift):
			for p in range(0, n, 2):
				cords.append(_place(nt, P.net_points, p, t))
		for s in 2:
			for q in _him(0, t, hands[s]):
				for k in line.size() - 1:
					near = minf(near, q.distance_to(Geometry3D.get_closest_point_to_segment(q, line[k], line[k + 1])))
				for c in cords:
					near = minf(near, q.distance_to(c))
		if near > most:
			most = near
			when = t
		t += 0.31
	print("his hands: never further than %.1f cm from the net or its line (at %.1f s)" % [most * 100.0, when])
	ok(most < 0.03, "his hands hold the net or the line the whole time (%.3f m at %.1f s)" % [most, when])


## H2: he lays the oars in and puts them out: they end as the laid-in oars lie and begin as he holds them when rowing, turn slowly, keep above the rail.
func _oars() -> void:
	var O: Array = NetShow.parts.oars
	ok(absf((O.size() - 1) / 24.0 - float(T.out) + float(T.end)) < 0.001 and absf(float(T.out) - float(T.end) - float(NetThrow.cfg.trip.oars_seconds)) < 0.001, "the oars take as long as the movement was made for (gozzo.json oars.seconds)")
	var fast := 0.0
	var low := INF
	for s in 2:
		for i in O.size():
			var d: Vector3 = O[i][s][1]
			ok(absf(d.length() - 1.0) < 0.001 and absf(d.dot(O[i][s][2])) < 0.001, "an oar stays an oar")
			if i > 0:
				fast = maxf(fast, rad_to_deg(d.angle_to(O[i - 1][s][1])) * 24.0)
			for k in 77:                                          # where it passes over the rail
				var p: Vector3 = O[i][s][0] + d * (k * 0.05)
				var beam := 1.08 * sqrt(maxf(1.0 - pow(absf(p.z) / 3.05, 2.4), 0.0))
				if absf(absf(p.x) - beam) < 0.03 and absf(p.z) < 2.6:
					low = minf(low, p.y - 0.535 - 0.02 * p.z * p.z)
	print("oars: turn at most %.0f degrees a second; %.3f m over the rail at least" % [fast, low])
	ok(fast < 130.0, "the oars swing no faster than a man swings them (%.0f degrees a second)" % fast)
	ok(low > 0.0, "and pass over the rail, not through it (%.3f)" % low)
	var most := _apart(float(T.end), float(T.end) - 0.0001)
	ok(most < 0.004, "from the net to the oars: no jump (%.1f mm)" % (most * 1000.0))


## One boat's time at its fishing place. Gives back how many throws, how fast it ran at most, whether the net was in when it had to go.
func _fish(place: int, seconds: float, speed_at := -1.0, speed := 1.0) -> Dictionary:
	NetThrow.all.clear()
	var n := NetThrow.new(place, T)
	var left := seconds
	var out := 0.0                                            # the oars: 0 = laid in, as they are when he comes to his place (NetThrow.comes)
	var oars := float(NetThrow.cfg.trip.oars_seconds)
	var over := 0.0
	var fast := 0.0
	var was := -1.0
	var dt := 1.0 / 60.0
	var time := 0.0
	var jump := false
	while time < 400.0:
		time += dt
		var k := speed if speed_at >= 0.0 and time > speed_at else 1.0
		left -= dt * k
		n.go(left > 0.0, maxf(left, 0.0) / k, out <= 0.0, dt)
		out = clampf(out + (-dt if n.lay else dt) / oars, 0.0, 1.0)
		if n.t >= 0.0 and was >= 0.0 and n.t > was:
			fast = maxf(fast, (n.t - was) / dt) if n.t < float(T.sunk) or was > float(T.haul) else fast
			if n.t - was > 0.2:
				jump = jump or absf(was - float(T.up)) > 0.3 or absf(n.t - float(T.lay)) > 0.3
		if left <= 0.0:
			if not n.busy():
				break
			over += dt
		was = n.t
	return {"throws": n.thrown, "fast": fast, "over": over, "jump": jump, "busy": n.busy()}


func _minute() -> void:
	var W: Dictionary = NetThrow.cfg.throwing
	for place in 40:
		var r := _fish(place, 60.0)
		ok(r.throws == 2, "a minute of fishing gives two throws (boat %d: %d)" % [place, r.throws])
		ok(r.over <= 0.05 and not r.busy, "and the net is in when the boat leaves (boat %d: %.1f s late)" % [place, r.over])
		ok(r.fast <= float(W.fastest) + 0.02, "never faster than %.2f (boat %d: %.2f)" % [float(W.fastest), place, r.fast])
		ok(not r.jump, "nothing is skipped (boat %d)" % place)
	for place in 12:
		var long := _fish(place, 300.0)
		ok(int(long.throws) >= 4 and long.over <= 0.05, "five minutes: %d throws, %.1f s late" % [long.throws, long.over])


func _faster() -> void:
	for place in 30:
		for speed in [5.0, 12.5]:                               # the whole day at a faster game speed: less time at the fishing place
			var r := _fish(place, 60.0 / speed)
			ok(r.throws == 0 and not r.busy and r.over <= 0.05, "at %.1f times the speed he does not begin what he cannot end" % speed)
		var worst := 0.0
		for at in range(2, 60, 3):                              # the speed changed in the middle of it
			var r := _fish(place, 60.0, float(at), 12.5)
			worst = maxf(worst, r.over)
			ok(not r.busy and not r.jump, "a day made faster at %d s: he ends it (boat %d)" % [at, place])
			ok(r.fast <= float(NetThrow.cfg.throwing.flat_out) + 0.02, "and no faster than the day runs, about (%.2f)" % r.fast)
		ok(worst < 4.0, "the boat waits for the net no longer than %.1f s" % worst)
	# the pause: nothing moves
	var n := NetThrow.new(3, T)
	n.t = 11.5
	n.go(true, 40.0, true, 0.0)
	ok(n.t == 11.5, "the net hangs in the air while the game is paused")


func _neighbours() -> void:
	NetThrow.all.clear()
	var boats := []
	for i in 9:
		var n := NetThrow.new(100 + i, T)
		n.at = Vector2((i % 3) * 20.0, (i / 3) * 20.0)
		boats.append({"n": n, "out": 1.0, "was": -1.0})
	var when := []
	for k in 60 * 100:
		for b in boats:
			var n: NetThrow = b.n
			n.go(k < 60 * 95, 95.0 - k / 60.0, b.out <= 0.0, 1.0 / 60.0)
			b.out = clampf(b.out + (-1.0 if n.lay else 1.0) / 60.0 / float(NetThrow.cfg.trip.oars_seconds), 0.0, 1.0)
			if b.was < float(T.release) and n.t >= float(T.release) and b.was >= 0.0:
				when.append(k / 60.0)
			b.was = n.t
	when.sort()
	var near := INF
	for i in when.size() - 1:
		near = minf(near, when[i + 1] - when[i])
	print("nine boats together: %d throws, the nearest two %.1f s apart" % [when.size(), near])
	ok(when.size() >= 12, "nine boats throw %d times" % when.size())
	ok(near > 1.0, "no two of them at the same moment (%.2f s)" % near)
	ok(NetThrow.new(1, T).first != NetThrow.new(2, T).first, "neighbours do not begin together")
	ok(NetThrow.new(5, T).pace == NetThrow.new(5, T).pace, "the same boat goes at the same pace each time")


## The boat itself: it lies still while he throws, does not leave before the net is in, and never jumps.
func _boat() -> void:
	var boat := GozzoNew.make("Afloat", {})
	var g := GozzoNew.board(boat, 12)
	ok(g.net != null, "a fishing boat has its net")
	var S := {"out_from": 0.0, "out_to": 0.1, "back_from": 0.4, "back_to": 0.55, "drift": 1.5, "drift_turn": 0.25}
	var home := Vector2(0, 0)
	var spot := Vector2(30, 46)
	var day := 210.0
	var secs := 0.0
	var dt := 1.0 / 60.0
	var was := Transform3D()
	var step := 0.0
	var turn := 0.0
	var wet_moves := 0.0
	var rowed := 0
	var threw := 0
	var hidden := 0
	var throws := 0
	var fast := false
	while secs < day * 0.8:
		fast = fast or g.net.throw.t > float(T.land) + 1.0
		var k := 5.0 if fast else 1.0                            # the net lies in the water when the day is made faster
		secs += dt * k
		var ph := secs / day
		var w := BoatRoutes.at(ph, home, 0.3, spot, S, secs)
		if w.state == "moored" and g.behind():
			w.state = "back"
		var t := Transform3D(Basis(Vector3.UP, w.yaw), Vector3(w.at.x, 0, w.at.y))
		t.origin += t.basis.z * g.sail(w.state, w.at, w.yaw, home, dt, g.time_left(ph, S.back_from, dt, ph))
		if w.state != "moored":
			t = g.net.place(t, w.state, dt)
		boat.transform = t
		if secs > dt * 3.0 and w.state != "moored":
			var d := Vector2(t.origin.x - was.origin.x, t.origin.z - was.origin.z).length()
			step = maxf(step, d / dt)
			turn = maxf(turn, 1.0 / k * rad_to_deg(absf(wrapf(atan2(t.basis.z.x, t.basis.z.z) - atan2(was.basis.z.x, was.basis.z.z), -PI, PI))) / dt)
			if g.net.throw.wet():
				wet_moves = maxf(wet_moves, d / dt)
		was = t
		throws = maxi(throws, g.net.throw.thrown)
		if g.net.throw.busy():
			threw += 1
			hidden += 1 if g.man.visible or not g.net.man.visible or not g.laid.visible else 0
		elif w.state == "back" and g.rowing.rows:
			rowed += 1
			hidden += 1 if g.net.man.visible or not g.man.visible else 0
	print("a trip: %d throws; the boat moves at most %.1f m/s and turns %.0f degrees a second, %.2f m/s with the net in the water" % [throws, step, turn, wet_moves])
	ok(threw > 100 and rowed > 10, "he threw (%d frames) and rowed home (%d)" % [threw, rowed])
	ok(hidden == 0, "there is always one of him, and the oars are in the boat while he throws (%d frames wrong)" % hidden)
	ok(wet_moves < 0.2, "the boat lies still with the net in the water (%.2f m/s)" % wet_moves)
	ok(turn < 60.0, "it never swings round (%.0f degrees a second)" % turn)
	# a rock where the net would fall: the boat turns; rocks all round: he does not throw
	var here := Transform3D(Basis.IDENTITY, Vector3(5, 0, 5))
	for all_round in [false, true]:
		NetShow.open = func(p: Vector2, _wide: float) -> bool: return not all_round and p.x + _wide < 6.0
		g.net.throw.t = -1.0
		g.net._fishing = false
		g.net._drawn = Vector3.INF
		g.net.throw.at = Vector2(5, 5)
		g.net.place(here, "fishing", 0.1)
		ok(g.net.may != all_round and (all_round or absf(g.net._aim) > 0.5), "he looks for room for his net (%s)" % str(all_round))
	NetShow.open = Callable()
	boat.free()
	StoneRun.set_on("net", false)
	var old := GozzoNew.make("Afloat", {})
	ok(GozzoNew.board(old, 12).net == null and old.get_node_or_null("Net") == null, "--nonet: the boat as in H1")
	old.free()
	StoneRun.set_on("net", true)
