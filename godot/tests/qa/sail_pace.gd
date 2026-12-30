extends RefCounted
const QA := preload("res://tests/qa/qa.gd")
## SAIL1: do the boats with a sail creep until it is up (scripts/sail_pace.gd), in a real town? Every boat that is moved as the game moves it is looked at each picture.
##   godot --headless --fixed-fps 10 --path godot -- --play --plotdraw --askplots --qasave=faith --qa=res://tests/qa/sail_pace.gd [--list] [--from=0.05] [--to=0.99] [--qaspeed=fast] [--more]
##     a day in numbers: each leg of each boat (how fast until the sail opens, at the most, and once it is in), and what is wrong. --more: other kinds of boat on the routes,
##     a trading ship that calls, a founding boat and one that explores. --oldsailpace: as it was before
##   without --headless, --follow=<name of a boat, as the list gives it> [--at=<part of the day>] [--secs=60] [--each=5] [--light=11: the hour of the light] [--still: the camera does not turn with it] [--look=x,z: nor go with it] --out=DIR: pictures from beside it every so many seconds of the day

var m
var f
var _boats := {}                        # name -> what is known of it
var _legs := []
var _bad := {}


func run(main) -> void:
	m = main
	f = m.field
	Play.ready()
	Play.cfg["autosave"] = false
	SailingBoat.all = true
	Growth.speed = QA.arg("qaspeed", "slow")
	for i in 5:
		await m.get_tree().process_frame
	if QA.has("more"):
		_more()
	if QA.arg("follow") != "":
		await _film(QA.arg("follow"), QA.arg("out", "/tmp/sailpace"))
	else:
		await _list()
	m.get_tree().quit()


func _more() -> void:
	var k := 0
	for r in Routes.list:
		if not Routes.is_land(r):
			r.boat = ["leudo", "tartana", "gozzo"][k % 3]
			k += 1
	for tid in Towns.ids():
		TradePost.of(Towns.book(tid)).days = int(TradePost.cfg.ship.every_days) - 1
	var es: Array = f.route_ends()
	if not es.is_empty():
		var c: PackedVector2Array = es[0].course
		c = FishTrips.cut(c, 0.6)                                  # (not as far as the other boat's berth)
		var long := BoatRoutes.length(c)
		Voyages.list.append({"id": 9001, "from": 0, "boat": "leudo", "cargo": {"stone": 10}, "settlers": 2, "secs": SeaSpeed.seconds("leudo", long), "gone": 0.0, "a": c[0], "b": c[-1], "path": c, "site": Vector2(9999, 9999)})
		Chart.trips.append({"id": 9002, "from": 0, "isle": "", "boat": "gozzo", "secs": SeaSpeed.seconds("gozzo", long), "gone": 0.0, "a": c[0], "b": c[-1], "path": c, "home": 9002})
	print("Sail pace: %d routes over sea, %d boats sent off, %d trade posts" % [k, Voyages.list.size() + Chart.trips.size(), f.services.filter(func(q): return str(q.kind) == "trade_post" and not q.has("site")).size()])


func _all() -> Array:
	var out := []
	for e in [[f._route_boats, "route"], [f._outpost_boats, "outpost"], [f._voyage_boats, "voyage"], [f._trade_ships, "ship"]]:
		for k in e[0]:
			if is_instance_valid(e[0][k]) and not e[0][k].is_queued_for_deletion():
				out.append(["%s:%s" % [e[1], str(k)], e[0][k]])
	for c in f.boats_node.get_children():
		if not c.is_queued_for_deletion() and c.has_meta(&"big_boat"):
			out.append([str(c.get_meta("place", c.name)), c])
	return out


func _fault(who: String, what: String) -> void:
	var k := "%s: %s" % [who, what.get_slice(" (", 0)]
	if not _bad.has(k):
		_bad[k] = ["%.2f h" % f.live_hour(), what, 0]
	_bad[k][2] += 1


func _list() -> void:
	m.get_viewport().disable_3d = true
	var day := float(Coin.cfg.rent.every_seconds)
	var from := float(QA.arg("from", "0")) * day
	var to := float(QA.arg("to", "0.995")) * day
	if from > 0.0 and Coin.clock < from:
		Coin.clock = from
	var today: int = Records.today
	var last := Coin.clock
	var looks := 0
	while Records.today == today and Coin.clock < to and looks < 80000:
		await m.get_tree().process_frame
		var dt := Coin.clock - last
		last = Coin.clock
		if dt <= 0.0 or dt > 5.0:
			continue
		looks += 1
		if looks % 300 == 0:
			print("Sail pace: %.2f h, %d s" % [f.live_hour(), Time.get_ticks_msec() / 1000])
		for e in _all():
			_look(e[0], e[1], dt)
	for who in _boats:
		_ends(who)
	for L in _legs:
		print("Sail pace: %-34s %-8s %5.2f h to %5.2f h, %4d m in %4d s: before the sail opens %.2f, at the most %.2f, once it is in %.2f m/s; sail %s" % L)
	for k in _bad:
		print("Sail pace FAULT: %s; %d looks, first at %s: %s" % [k, _bad[k][2], _bad[k][0], _bad[k][1]])
	print("Sail pace: %d kinds of faults in %d looks at %d boats, %d trips" % [_bad.size(), looks, _boats.size(), _legs.size()])


func _look(who: String, b: Node3D, dt: float) -> void:
	var at := Vector2(b.position.x, b.position.z)
	var o: Dictionary = _boats.get(who, {})
	if o.is_empty():
		_boats[who] = {"at": at, "id": b.get_instance_id(), "leg": {}, "still": 0.0, "v": 0.0}
		return
	var v := (o.at as Vector2).distance_to(at) / dt
	if v > 12.0:
		_fault(who, "jumps (%.1f m)" % (o.at as Vector2).distance_to(at))
		v = 0.0
	var s: SailingBoat = b.get_meta(&"sailing") if b.has_meta(&"sailing") else null
	var open := s.rule.open if s != null else (1.0 if str(b.get_meta("sails_set", "")) == "Sailing" else 0.0)
	if v > 0.03:
		o.still = 0.0
		if o.leg.is_empty():
			o.leg = {"from": f.live_hour(), "m": 0.0, "s": 0.0, "early": 0.0, "top": 0.0, "late": 0.0, "open": 0.0, "kind": str(b.get_meta("big_boat", "gozzo"))}
		var L: Dictionary = o.leg
		L.m += v * dt
		L.s += dt
		L.top = maxf(L.top, v)
		if open < 0.02 and L.open < 0.5:
			L.early = maxf(L.early, v)
		if open < 0.02 and L.open > 0.5:
			L.late = maxf(L.late, v)
		L.open = maxf(L.open, open)
		L["to"] = f.live_hour()
	else:
		o.still += dt
		if o.still > 3.0:
			if open > 0.02 and o.still > 12.0 and f.moorings().spots.values().any(func(q): return (q.at as Vector2).distance_to(at) < 0.3):
				_fault(who, "lies at its berth with its sail set (%.2f)" % open)
			_ends(who)
	o.at = at
	o.v = v


func _ends(who: String) -> void:
	var L: Dictionary = _boats[who].leg
	_boats[who].leg = {}
	if L.is_empty() or L.m < 8.0:
		return
	_legs.append([who, L.kind, L.from, L.to, int(L.m), int(L.s), L.early, L.top, L.late, "%d%%" % roundi(L.open * 100.0)])
	if SailPace.on() and L.open > 0.9 and L.early > 0.0 and L.early > L.top * 0.7:
		_fault(who, "goes fast before its sail is up (%.2f of %.2f)" % [L.early, L.top])


func _film(who: String, out: String) -> void:
	DirAccess.make_dir_recursive_absolute(out)
	var day := float(Coin.cfg.rent.every_seconds)
	QA.prep(m, float(QA.arg("light", str(f.live_hour()))))
	Growth.speed = "slow"
	Coin.clock = float(QA.arg("at", "0.1")) * day
	for i in 60:                                              # (what goes on from picture to picture is under way)
		await m.get_tree().process_frame
	var from := Coin.clock
	var next := from
	var n := 0
	var first := Vector3.INF
	var yaw := float(QA.arg("yaw", "60"))
	while Coin.clock < from + float(QA.arg("secs", "60")) and Coin.clock >= from:
		await m.get_tree().process_frame
		if Coin.clock < next:
			continue
		next += float(QA.arg("each", "5"))
		for e in _all():
			if e[0] != who:
				continue
			var b: Node3D = e[1]
			var s: SailingBoat = b.get_meta(&"sailing") if b.has_meta(&"sailing") else null
			if first == Vector3.INF:
				first = b.position
			var fixed := QA.arg("look").split_floats(",", false)
			QA.look(m, Vector3(fixed[0], 2.5, fixed[1]) if fixed.size() == 2 else Vector3(b.position.x, 2.5, b.position.z), rad_to_deg(b.transform.basis.get_euler().y) + yaw if not QA.has("still") else yaw, float(QA.arg("pitch", "-16")), float(QA.arg("dist", "26")), 45.0)
			print("Sail pace film %02d: %.1f s, %s at (%.1f, %.1f), %.1f m from where it began; sail %.2f" % [n, Coin.clock - from, who, b.position.x, b.position.z, b.position.distance_to(first), s.rule.open if s != null else -1.0])
			Growth.speed = "paused"
			await QA.snap(m, "%s/%02d.jpg" % [out, n])
			Growth.speed = "slow"
			n += 1
	print("Sail pace film: %d pictures" % n)
