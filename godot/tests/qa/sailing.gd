extends RefCounted
const QA := preload("res://tests/qa/qa.gd")
## T2: the tartana and the leudo under sail (scripts/sailing.gd, sailing_boat.gd).
## Films, in a small new town with a dock: each boat leaves its berth, turns through the wind on open water and comes home, moved as the game
## moves its boats; one picture a frame, so --fixed-fps says how many a second:
##   pl.sh ... godot --path godot --rendering-method forward_plus ... --fixed-fps 12 -- --play --nomovers --qa=res://tests/qa/sailing.gd --out=/tmp/x
##   [--plan=tartana:leave:close:1,leudo:turn:150m:4] what to film: boat, part (leave, turn, arrive), view (close, deck, rope, 150m), a picture every
##   so many frames; also as plan.txt in the folder of the pictures. [--hour=13]
##   Pictures: <kind>-<part>-<view>-<number>.jpg
## --late=9.1,12.6,17.6,21.5 with --qasave=late and --more: the late save runs to those hours; every tartana and leudo then at sea is taken from close by and
##   from 150 m (at most --most=3 of them each time):  <hour>-<n>-<kind>-close.jpg, -150m.jpg
## --list: a whole day of a late save, no pictures: every tartana and leudo at every moment, and what is wrong; what it costs:
##   godot --headless --fixed-fps 10 --path godot -- --play --plotdraw --askplots --qasave=late --qa=res://tests/qa/sailing.gd --list [--qaspeed=fast]
##   --more: the save's sea routes sail with a leudo and a tartana instead, a trading ship calls and a founding boat is at sea
##   --saveat=0.42 (part of the day): the first moment after it with a sail half up is saved as "sailmid" and every boat's numbers written down;
##   then the same with --qasave=sailmid --at: the numbers after loading
##   [--every=5] (a line for each boat every so many seconds of the day)

const PLAN := "tartana:leave:close:1,tartana:turn:close:1,tartana:arrive:close:1,leudo:leave:close:2,leudo:turn:close:2,leudo:arrive:close:2,tartana:leave:150m:4,tartana:turn:150m:4,leudo:turn:150m:4,leudo:arrive:150m:4,tartana:turn:deck:4,leudo:turn:deck:4"
const PACE := 3.2                       # metres a second on the film's course
var m
var f
var sea := Vector2.ZERO


func run(main) -> void:
	m = main
	f = m.field
	Play.ready()
	Play.cfg["autosave"] = false
	if QA.has("at"):
		await _at_load()
	elif QA.has("list"):
		await _list()
	elif QA.arg("late") != "":
		await _late(QA.arg("out", "/tmp/sailing"))
	else:
		QA.prep(m, float(QA.arg("hour", "13")))
		await _films(QA.arg("out", "/tmp/sailing"))
	print("QA sailing: done")
	m.get_tree().quit()


# ---- films

func _films(out: String) -> void:
	var B = load("res://tests/qa/big_boats.gd").new()          # (the same small town, its dock and its berths)
	B.m = m
	B.f = f
	B._harbour()
	sea = B._sea
	for i in 6:
		await m.get_tree().process_frame
	Growth.speed = "slow"
	DirAccess.make_dir_recursive_absolute(out)
	var plan: String = QA.arg("plan")
	if plan == "" and FileAccess.file_exists(out + "/plan.txt"):
		plan = FileAccess.get_file_as_string(out + "/plan.txt").strip_edges()
	var nodes := {}
	for e in (plan if plan != "" else PLAN).split(","):
		var kind := e.get_slice(":", 0)
		var part := e.get_slice(":", 1)
		var v := e.get_slice(":", 2)
		var each := maxi(1, int(e.get_slice(":", 3)))
		var sp: Dictionary = B._spots.get("qa:" + kind, {})
		if sp.is_empty():
			print("QA sailing: no berth for the ", kind)
			continue
		var hm = f.moorings()
		var c: PackedVector2Array = hm._leg(sp, _round()[0])      # out of its berth as a route boat goes, round on open water, and home
		for q in _round().slice(1):
			c.append(q)
		var back: PackedVector2Array = hm._leg(sp, _round()[-1])
		back.reverse()
		for q in back:
			if c[-1].distance_to(q) > 0.5:
				c.append(q)
		var metres := BoatRoutes.length(c)
		var whole := metres / PACE
		var lane := SailPace.ends(c, "lane", "lane")            # (SAIL1)
		var marks := SailPace.marks(whole, metres, 0.12, kind, lane)
		var corner := _when(c, _round()[1], metres, whole, kind, lane)
		var day := float(Coin.cfg.rent.every_seconds)
		if not nodes.has(kind):
			print("QA sailing: %s, berth %s, way %.0f m in %.0f s; the yard may go up at %.1f s, in the wind at %.1f s, its sail in by %.1f s" % [kind, sp.how, metres, whole, -marks.x, corner, marks.y])
			nodes[kind] = PropKit.add(f, kind, Vector3(sp.at.x, 0, sp.at.y), rad_to_deg(float(sp.yaw)), "Afloat")
			hm.tie(nodes[kind], sp)
			f.float_boat.call(nodes[kind])
		for k in nodes:
			nodes[k].visible = k == kind
			if k != kind:
				f.move_boat.call(nodes[k], Transform3D(Basis.IDENTITY, Vector3(3000, 0, 3000)))   # (its hole in the sea goes with it)
		var node: Node3D = nodes[kind]
		var span: Array = {"leave": [-marks.x - 1.0, -marks.x + 12.0], "turn": [corner - 3.0, corner + 6.0], "arrive": [marks.y - 11.0, marks.y + 1.0]}[part]
		var lead := 4.0                                         # (seconds without pictures, so that what goes on from frame to frame is under way)
		var t: float = span[0] - lead
		var n := 0
		var frame := 0
		var fixed := INF
		var t0 := Time.get_ticks_msec()
		if node.has_meta("sailing"):
			(node.get_meta("sailing") as SailingBoat).rule.away()
		m.get_viewport().disable_3d = true
		while t < float(span[1]):
			var dt: float = m.get_process_delta_time()
			t += dt
			var u := clampf(t / whole, 0.0, 1.0)
			var doing := "out" if t > 0.0 and t < whole else ""
			var w := SeaLanes.along(c, SailPace.gone(u, 0.12, whole, metres, kind, lane))
			var head: Vector2 = hm.heading(c, w.at, w.heading, "out" if doing != "" else "moored", sp, sp)
			var at: Vector2 = w.at if doing != "" else sp.at
			node.get_node("MooringLine").visible = doing == ""
			var tf := Transform3D(Basis(Vector3.UP, atan2(head.x, head.y)), Vector3(at.x, 0, at.y))
			f.move_boat.call(node, tf)
			f._sea_clock(dt)
			f._sea_real = dt
			f._sea_game = dt
			SailingBoat.all = true
			if f._sails(node, tf, doing == ""):
				f._under_sail(node, "qa:" + kind, tf, doing, t / day, 0.0, whole / day, c, 0.12, lane)
			SailingBoat.all = false
			if is_inf(fixed):
				fixed = rad_to_deg(tf.basis.get_euler().y)
			_look(v, kind, part, tf, fixed)
			var shoot := t >= float(span[0]) and frame % each == 0
			if shoot and DisplayServer.get_name() == "headless":       # (without a window: only the numbers, to see beforehand that it goes well)
				if frame % 10 == 0:
					print("QA sailing: %s %s %.1f s at (%.0f, %.0f): %s" % [kind, part, t, at.x, at.y, str(node.get_meta("sailing").rule.says())])
				shoot = false
			if t >= float(span[0]):
				frame += 1
			m.get_viewport().disable_3d = not shoot
			if shoot:
				await RenderingServer.frame_post_draw
				m.get_viewport().get_texture().get_image().save_jpg("%s/%s-%s-%s-%03d.jpg" % [out, kind, part, v, n], 0.9)
				n += 1
			await m.get_tree().process_frame
		print("QA sailing: %s %s %s: %d pictures, %.1f s each; %s" % [kind, part, v, n, (Time.get_ticks_msec() - t0) / 1000.0 / maxi(1, n), str(node.get_meta("sailing").rule.says())])


## A zigzag against the wind on open water: it sails close to the wind on the one side, turns through it at the second point and goes on with the
## wind on the other side.
func _round() -> Array:
	var w := Wind.way()
	return [sea + w * 32.0, sea + w.orthogonal() * 36.0, sea - w * 32.0]


func _when(c: PackedVector2Array, p: Vector2, metres: float, whole: float, kind: String, ends: Vector2) -> float:
	var run := 0.0
	for i in c.size() - 1:
		if c[i].distance_to(p) < 0.6:
			break
		run += c[i].distance_to(c[i + 1])
	var i := 0
	while i < 1000 and SailPace.gone(i / 1000.0, 0.12, whole, metres, kind, ends) * metres < run:
		i += 1
	return whole * i / 1000.0


func _look(v: String, kind: String, part: String, t: Transform3D, fixed: float) -> void:
	var long := 13.0 if kind == "tartana" else 19.0
	var yaw := rad_to_deg(t.basis.get_euler().y)
	var turn := 60.0
	var pitch := -14.0
	var dist := long * 1.75
	var up := long * 0.32
	match v:
		"deck":                                                    # the two men
			turn = 152.0 if part != "turn" else 200.0
			pitch = -26.0
			dist = 10.0
			up = 2.2 if kind == "leudo" else 1.4
		"rope":
			turn = 60.0
			pitch = -14.0
			dist = 8.0
			up = 2.6 if kind == "leudo" else 1.9
		"150m":
			yaw = fixed
			turn = 120.0
			pitch = -40.0
			dist = 150.0
	QA.look(m, Vector3(t.origin.x, up, t.origin.z), yaw + turn, pitch, dist, 45.0)


func _late(out: String) -> void:
	DirAccess.make_dir_recursive_absolute(out)
	QA.prep(m, f.live_hour())
	m.get_viewport().disable_3d = true
	Growth.speed = "slow"
	for i in 5:
		await m.get_tree().process_frame
	if QA.has("more"):
		_more()
	for h in QA.arg("late").split(","):
		var last: float = f.live_hour()
		for i in 60000:
			await m.get_tree().process_frame
			SailingBoat.all = true
			var now: float = f.live_hour()
			if now >= float(h) and (last < float(h) or last > now):
				break
			last = now
		var speed := Growth.speed
		Growth.speed = "paused"
		m._set_time(fposmod(f.live_hour(), 24.0))
		var n := 0
		for e in _boats():
			var s: SailingBoat = e[1].get_meta("sailing") if e[1].has_meta("sailing") else null
			if s == null or not s.rule.aboard or n >= int(QA.arg("most", "3")):
				continue
			var t: Transform3D = e[1].transform
			var yaw := rad_to_deg(t.basis.get_euler().y)
			print("QA sailing: late %s, %d %s %s at (%.0f, %.0f): %s, men %d" % [h, n, e[0], s.rule.kind, t.origin.x, t.origin.z, s.rule.says(), s.men()])
			for v in [["close", yaw + 60.0, -16.0, 30.0], ["150m", 20.0, -42.0, 150.0]]:
				m.get_viewport().disable_3d = false
				QA.look(m, Vector3(t.origin.x, 3.0, t.origin.z), v[1], v[2], v[3], 45.0)
				await QA.snap(m, "%s/%s-%d-%s-%s.jpg" % [out, h.replace(".", "_"), n, s.rule.kind, v[0]])
			n += 1
		m.get_viewport().disable_3d = true
		Growth.speed = speed


# ---- a whole day in numbers

var _bad := {}
var _n_bad := 0

func _fault(who: String, what: String, hour: String) -> void:
	_n_bad += 1
	var k := "%s: %s" % [who, what.get_slice(" (", 0)]
	if not _bad.has(k):
		_bad[k] = [hour, what, 0]
	_bad[k][2] += 1


## Paused: does anything of the sails or the men still move?
func _pause() -> void:
	var sp := Growth.speed
	Growth.speed = "paused"
	for i in 3:
		await m.get_tree().process_frame
	var a := _all()
	for i in 40:
		await m.get_tree().process_frame
	print("QA sailing: paused with a sail half up: ", "nothing moves" if _all() == a else "SOMETHING MOVES\n%s\n%s" % [a, _all()])
	Growth.speed = sp


func _all() -> String:
	var t := PackedStringArray()
	for e in _boats():
		if e[1].has_meta("sailing"):
			var s: SailingBoat = e[1].get_meta("sailing")
			t.append("%s (%.1f, %.1f) %s, men %d, %s" % [e[0], e[1].position.x, e[1].position.z, s.rule.says(), s.men(), [s.play.doing, s.play.pulled(), s._run] if s.play != null else []])
	return "\n".join(t)


func _at_load() -> void:
	SailingBoat.all = true
	for i in 4:
		await m.get_tree().process_frame
	print("QA sailing: %.2f h, loaded:\n%s" % [f.live_hour(), _all()])


func _more() -> void:
	var k := 0
	for r in Routes.list:
		if not Routes.is_land(r):
			r.boat = "leudo" if k % 2 == 0 else "tartana"
			k += 1
	for tid in Towns.ids():
		TradePost.of(Towns.book(tid)).days = int(TradePost.cfg.ship.every_days) - 1
	var es: Array = f.route_ends()
	if not es.is_empty():
		var c: PackedVector2Array = es[0].course
		Voyages.list.append({"id": 9001, "from": 0, "boat": "leudo", "cargo": {"stone": 10}, "settlers": 2, "secs": SeaSpeed.seconds("leudo", BoatRoutes.length(c)), "gone": 0.0, "a": c[0], "b": c[-1], "path": c, "site": Vector2(9999, 9999)})
	print("QA sailing: %d sea routes given big boats, a founding boat, %d trade posts" % [k, f.services.filter(func(q): return str(q.kind) == "trade_post" and not q.has("site")).size()])


## Every tartana and leudo that is drawn: [its name, the node].
func _boats() -> Array:
	var out := []
	for e in [[f._route_boats, "route"], [f._outpost_boats, "outpost"], [f._voyage_boats, "voyage"], [f._trade_ships, "ship"]]:
		for k in e[0]:
			if is_instance_valid(e[0][k]):
				out.append(["%s:%s" % [e[1], str(k)], e[0][k]])
	for p in [f.boats_node, f.moored_node]:
		if p != null:
			for c in p.get_children():
				if not c.is_queued_for_deletion():
					out.append([str(c.get_meta("place", c.name)), c])
	return out.filter(func(e): return BigBoats.is_new(e[1]))


func _list() -> void:
	SailingBoat.all = true
	Growth.speed = QA.arg("qaspeed", "slow")
	for i in 5:
		await m.get_tree().process_frame
	m.get_viewport().disable_3d = true
	if QA.has("more"):
		_more()
	var fast := float(Play.cfg.arrivals.speeds.get(Growth.speed, 1.0))
	var day := float(Coin.cfg.rent.every_seconds)
	print("QA sailing: the wind blows to (%.2f, %.2f); %d tartane and leudi; %s" % [Wind.way().x, Wind.way().y, _boats().size(), Growth.speed])
	var was := {}
	var said := {}
	var kinds := {}
	var out_ := {}
	var frames := 0
	var from: int = Records.today
	var t0 := Coin.clock
	var every := float(QA.arg("every", "0"))
	var next := 0.0
	var paused := false
	while frames < 60000 and not (Records.today > from and Coin.clock >= t0):
		await m.get_tree().process_frame
		frames += 1
		var dt: float = m.get_process_delta_time()
		var hour := "%.2f h" % f.live_hour()
		var line := every > 0.0 and Coin.clock >= next
		if line:
			next = Coin.clock + every
		if not line and next > Coin.clock + every:
			next = 0.0
		var spots: Dictionary = f.moorings().spots
		var half := _boats().any(func(e): return e[1].has_meta("sailing") and e[1].get_meta("sailing").rule.open > 0.3 and e[1].get_meta("sailing").rule.open < 0.7)
		if half and not paused:
			paused = true
			await _pause()
		if half and QA.arg("saveat") != "" and Coin.clock > float(QA.arg("saveat")) * day:
			f.save_game("sailmid")
			print("QA sailing: %s, saved:\n%s" % [hour, _all()])
			return
		for e in _boats():
			var who: String = e[0]
			var b: Node3D = e[1]
			var at := Vector2(b.position.x, b.position.z)
			var men := b.find_children("*", "MeshInstance3D", false, false).filter(func(q): return (str(q.name).begins_with("Helmsman") or str(q.name).begins_with("RopeMan")) and q.visible)
			var o: Dictionary = was.get(who, {})
			var still: float = float(o.get("still", 0.0)) + dt if not o.is_empty() and (o.at as Vector2).distance_to(at) < 0.0005 else 0.0
			var berth := false
			for k in spots:
				if (spots[k].at as Vector2).distance_to(at) < 0.3:
					berth = true
			kinds[who] = str(b.get_meta("big_boat"))
			if not b.has_meta("sailing"):                           # never under way: it must lie rolled up and empty
				if str(b.get_meta("sail_state")) != "berth":
					_fault(who, "has its sail set, and nobody works on it", hour)
				was[who] = {"at": at, "still": still}
				continue
			var s: SailingBoat = b.get_meta("sailing")
			var r := s.rule
			var now := r.says()
			var how := "%s%s" % ["" if r.aboard else "tied up, ", "rolled up" if r.open <= 0.0 else ("sail %d%% set" % roundi(r.open * 100.0) if r.open < 1.0 else "under sail to %s" % ("port" if r.side > 0.0 else "starboard"))]
			if str(said.get(who, "")) != how and not (r.open > 0.0 and r.open < 1.0 and "% set" in str(said.get(who, ""))):
				said[who] = how
				print("QA sailing %s, %s %s: %s%s" % [hour, kinds[who], who, how, ", he %ss" % r.task if r.aboard else ""])
			if line and r.aboard:
				print("QA sailing %s, %s %s at (%.0f, %.0f): yard %.2f open %.2f jib %.2f side %+.2f sheet %.2f full %.2f flutter %.2f lean %+.1f tiller %+.1f; %.0f off the wind; %s" % [hour, kinds[who], who, at.x, at.y, r.yard, r.open, r.jib, r.side, r.sheet, r.full, r.flutter, r.lean, r.tiller, r.off, r.task])
			if r.aboard and r.open > 0.95:
				out_[who] = true
			# faults
			if berth and still > 0.6:
				if r.open > 0.0 or r.yard > 0.0 or r.jib > 0.0:
					_fault(who, "lies at its berth with its sail set (open %.2f, yard %.2f)" % [r.open, r.yard], hour)
				if absf(r.lean) > 0.05:
					_fault(who, "leans at its berth (%.1f degrees)" % r.lean, hour)
				if not men.is_empty() and float(o.get("sat", 0.0)) > 0.8:   # (in the first moment of a trip it has not moved a millimetre yet)
					_fault(who, "has somebody aboard at its berth", hour)
			var sat: float = float(o.get("sat", 0.0)) + dt if berth and still > 0.6 and not men.is_empty() else 0.0
			var empty: float = float(o.get("empty", 0.0)) + dt if still < 0.05 and not o.is_empty() and men.size() != 2 else 0.0
			if empty > 0.4:
				_fault(who, "is under way with %d men" % men.size(), hour)
			if men.size() > 2:
				_fault(who, "has somebody aboard twice (%d)" % men.size(), hour)
			if o.has("now") and o.id == b.get_instance_id() and dt > 0.0:
				for q in [["yard", 0.58], ["open", 0.58], ["jib", 0.58], ["side", 1.4], ["sheet", 0.4], ["full", 1.35], ["flutter", 1.35], ["lean", 4.4], ["tiller", 24.5]]:
					var d := absf(float(now[q[0]]) - float(o.now[q[0]])) / dt
					if d > float(q[1]):
						_fault(who, "%s jumps (%.2f a second; from %.2f to %.2f)" % [q[0], d, o.now[q[0]], now[q[0]]], hour)
			var back: float = float(o.get("back", 0.0)) + dt if r.push < -0.05 and r.full > 0.1 else 0.0
			if back > 0.5:
				_fault(who, "its sail is filled backwards (%.2f full, for %.1f s)" % [r.full, back], hour)
			was[who] = {"at": at, "still": still, "now": now, "back": back, "sat": sat, "empty": empty, "id": b.get_instance_id()}
	for k in _bad:
		print("QA sailing FAULT: %s; %d looks, first at %s: %s" % [k, _bad[k][2], _bad[k][0], _bad[k][1]])
	print("QA sailing: %d faults in %d looks at %d boats; %d of them had their sail right up" % [_n_bad, frames, kinds.size(), out_.size()])
	# what it costs the processor
	for e in _boats():
		if e[1].has_meta("sailing"):
			var s: SailingBoat = e[1].get_meta("sailing")
			var cam := [m.get_viewport().get_camera_3d().global_position, m.get_viewport().get_camera_3d().get_frustum()]
			for way in ["under way", "tied up", "out of the picture"]:
				SailingBoat.all = way != "out of the picture"
				var W := {"tied": way == "tied up"}
				for i in 200:
					s.go(Transform3D(Basis.IDENTITY, Vector3(i * 0.1 if way == "under way" else 0.0, 0, 0)), W, 0.02, 0.02, 1.0, cam[0], cam[1])
				var t1 := Time.get_ticks_usec()
				for i in 2000:
					s.go(Transform3D(Basis(Vector3.UP, i * 0.001 if way == "under way" else 0.0), Vector3(20.0 + i * 0.1 if way == "under way" else 0.0, 0, 0 if way != "out of the picture" else 90000)), W, 0.02, 0.02, 1.0, Vector3.ZERO, cam[1])
				print("QA sailing: one boat %s: %.1f millionths of a second a frame" % [way, (Time.get_ticks_usec() - t1) / 2000.0])
			break
