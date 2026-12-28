extends RefCounted
## Y8 (26 Dec 2026): how the crew of a fishing boat goes from the boat to the quay: they fade out aboard and fade in ashore (scripts/step_ashore.gd). In a saved town; a quay is laid first, by the game's own rules.
##   godot --headless --fixed-fps 24 --path godot -- --play --plotdraw --askplots --qasave=late --qa=res://tests/qa/step_ashore.gd [--lay=quay|tartana] [--qaspeed=slow|fast|fastest] [--notoss] [--sharpstep] [--pause]
##     counts: every fishing boat at a quay or pier, frame by frame round the second it is home and round the second it leaves: who is drawn aboard and ashore and how much of them, and where.
##     Faults: somebody drawn nearly whole twice; nobody for longer than half a second round the second the fish is ashore although somebody carries it; a jump from nothing to whole; walking off while half there.
##   ... --reel=name:which:from:to:yaw:pitch:dist,.. --out=DIR   (in a window, --fixed-fps 24) every frame from .. to seconds round the second the fish is ashore. which: a part of the boat's key, or
##     "toss", "plain" (a gozzo at a quay whose rope is not tossed), "tartana", "pier"; yaw counts from the way its bow points. A which that ends in "!" is looked at as it leaves in the morning, "?" as the first
##     carrier comes back to the quay.
const QA := preload("res://tests/qa/qa.gd")
var m
var f: PlotField
var day := 1.0
var n := 0
var lines := []


func run(m_) -> void:
	m = m_
	f = m.field
	for i in 10:
		await m.get_tree().process_frame
	m.get_viewport().disable_3d = true
	SailingBoat.all = true
	Growth.speed = "slow"
	day = FishingDay.day_s()
	if QA.arg("lay", "quay") == "tartana":
		await _lay_for_tartana()
	else:
		var D = load("res://tests/qa/toss_day.gd").new()
		D.m = m
		D.f = f
		await D._lay()
	for b: Node3D in _boats():
		var sp: Dictionary = f.moorings().spot(BoatWays.key_of(b))
		var T: Dictionary = b.get_meta("trip", {})
		print("Step ashore: %s %s at a %s (%s), toss %s, home %.2f, steps out at %s, its middle %s, yaw %.0f" % [BoatWays.key_of(b), _what(b), Berthing.kind(sp), str(sp.get("id", {}).get("host", "")), b.has_meta("toss"), T.get("home", -1.0),
			sp.get("land"), b.get_meta("home"), rad_to_deg(float(sp.get("yaw", 0.0)))])
	if QA.arg("reel") != "":
		await _reels()
	else:
		await _count()
	m.get_tree().quit()


func _what(b: Node3D) -> String:
	return str(b.get_meta("big_boat", "gozzo"))


func _boats() -> Array:
	return f.boats_node.get_children().filter(func(b): return not b.is_queued_for_deletion() and b.has_meta("home") and bool(b.get_meta("sails", false)))


func _kind(b: Node3D) -> String:
	return Berthing.kind(f.moorings().spot(BoatWays.key_of(b)))


## Everybody drawn aboard this boat: [name, how much of him, where].
func aboard(b: Node3D) -> Array:
	var out := []
	for c in b.find_children("*", "MeshInstance3D", true, false):
		if str(c.name) in ["Man", "Child", "TossMan", "NetMan", "Helmsman", "RopeMan", "Child0", "Child1"] and c.is_visible_in_tree():
			var s = c.get_instance_shader_parameter("seen")
			out.append([str(c.name), 1.0 if s == null else float(s), (c.global_position + c.global_basis * c.mesh.get_aabb().get_center()).snapped(Vector3.ONE * 0.01)])
	return out


## Everybody of this boat's house who is drawn on foot as one of its crew.
func ashore(b: Node3D) -> Array:
	var out := []
	for g in f.movers.guests:
		if g.has("crew") and str(g.crew).get_slice("/", 0) == str(b.get_meta("house", "")).get_slice("#", 0):
			out.append([str(g.kind) + (" with %d" % g.n if g.n > 0 else ""), float(g.get("seen", 1.0)), Vector3(g.w.at.x, g.w.y, g.w.at.y), float(g.w.walked), bool(g.w.back)])
	return out


func _bad(what: String) -> void:
	n += 1
	if lines.size() < 30:
		lines.append(what)


func _count() -> void:
	var order := []
	for b: Node3D in _boats():
		if _kind(b) in ["quay", "pier"] and not (b.get_meta("trip", {}) as Dictionary).is_empty():
			order.append([float(b.get_meta("trip").home), BoatWays.key_of(b)])
	order.sort()
	var speed := QA.arg("qaspeed", "slow")
	var fast := float(Play.cfg.arrivals.speeds[speed])
	for o in order:
		for part in ["home", "leaves"]:
			await _one(str(o[1]), part, speed, fast)
	for l in lines:
		print("Step ashore FAULT: ", l)
	print("Step ashore: %d faults at %s speed%s" % [n, speed, ", the old way" if QA.has("sharpstep") else ""])


func _find(key: String) -> Node3D:
	for b: Node3D in _boats():
		if BoatWays.key_of(b) == key:
			return b
	return null


func _one(key: String, part: String, speed: String, fast: float) -> void:
	var b := _find(key)
	var at := float(b.get_meta("trip").home if part == "home" else b.get_meta("trip").leave)
	Growth.speed = "slow"
	Coin.clock = at - 16.0
	await m.get_tree().process_frame
	while Coin.clock < at - 1.5 * fast:
		await m.get_tree().process_frame
	Growth.speed = speed
	print("Step ashore: ---- %s %s at a %s, %s at %.2f" % [key, _what(b), _kind(b), part, at])
	var before := {}
	var alone := 0.0
	var met := false
	var paused := 0
	while Coin.clock < at + 1.5 * fast:
		await m.get_tree().process_frame
		b = _find(key)
		var A := aboard(b)
		var W := ashore(b)
		var left := (Coin.clock - at) / fast
		if absf(left) < 0.5 or not (A.is_empty() and W.is_empty()) and absf(left) < 0.6:
			print("Step ashore: %+.3f s: aboard %s, ashore %s" % [left, str(A.map(func(q): return "%s %.2f %s" % [q[0], q[1], q[2]])), str(W.map(func(q): return "%s %.2f %s after %.2f m" % [q[0], q[1], q[2], q[3]]))])
		if QA.has("pause") and paused == 0 and left > -0.13:
			paused = 1
			Growth.speed = "paused"
			var was := _much(A)                                 # (how much of them is there; the boat itself may still rock)
			for i in 12:
				await m.get_tree().process_frame
				if _much(aboard(_find(key))) != was:
					_bad("%s: something of them changes in a pause: %s -> %s" % [key, was, _much(aboard(_find(key)))])
			Growth.speed = speed
		var now := {}
		var whole := 0
		var most := 0.0
		for q in A:
			now["aboard " + q[0]] = q[1]
			if not str(q[0]).begins_with("Child"):
				whole += int(q[1] > 0.5)
				most = maxf(most, q[1])
		for q in W:
			var name_ := "ashore " + str(q[0]).get_slice(" ", 0)
			now[name_] = q[1]
			if not str(q[0]).begins_with("child"):
				whole += int(q[1] > 0.5 and q[3] < 3.0 and not q[4])
				most = maxf(most, q[1])
				met = met or left > 0.0
			if q[1] < 0.5 and not q[4] and q[3] > 0.35 * fast:
				_bad("%s: %s is %.2f there and has walked %.2f m" % [key, q[0], q[1], q[3]])
		if _what(b) == "gozzo" and whole > 1:
			_bad("%s, %s %+.3f s: the man is drawn twice" % [key, part, left])
		if most < 0.25 and part == "home":
			alone += get_delta()
		if not before.is_empty():
			for k in now:
				if absf(float(now[k]) - float(before[k] if before.has(k) else 0.0)) > 0.45 and absf(left) < 0.6 and not (k.begins_with("aboard") and _swaps(now, before)):
					_bad("%s, %s %+.3f s: %s goes from %.2f to %.2f" % [key, part, left, k, before.get(k, 0.0), now[k]])
			for k in before:
				if not now.has(k) and float(before[k]) > 0.45 and absf(left) < 0.6 and not (k.begins_with("aboard") and _swaps(now, before)):
					_bad("%s, %s %+.3f s: %s goes from %.2f to nothing" % [key, part, left, k, before[k]])
		before = now if not now.is_empty() else {"": 0.0}
	print("Step ashore: %s, %s: hardly anybody to be seen for %.2f s (somebody of the crew carries it: %s)" % [key, part, alone, met])


## (the man aboard is drawn by one of several nodes in turn: one that goes as another comes is no jump)
func _swaps(now: Dictionary, before: Dictionary) -> bool:
	var a := now.keys().filter(func(k): return k.begins_with("aboard") and not k.contains("Child")).size()
	return a > 0 and a == before.keys().filter(func(k): return k.begins_with("aboard") and not k.contains("Child")).size()


func _much(A: Array) -> String:
	return str(A.map(func(q): return "%s %.3f" % [q[0], q[1]]))


func get_delta() -> float:
	return m.get_process_delta_time()


func _which(name_: String) -> Node3D:
	for b: Node3D in _boats():
		var k := _kind(b)
		if name_ == "toss" and k == "quay" and b.has_meta("toss") or name_ == "plain" and k == "quay" and b.has_meta("crew") and not b.has_meta("toss") or name_ == "tartana" and k == "quay" and _what(b) == "tartana" \
			or name_ == "pier" and k == "pier" and b.has_meta("crew") or BoatWays.key_of(b).contains(name_):
			return b
	return null


func _reels() -> void:
	QA.prep(m, float(QA.arg("hour", "11")))
	m.get_viewport().disable_3d = true
	DirAccess.make_dir_recursive_absolute(QA.arg("out"))
	for r in QA.arg("reel").split(","):
		var p := r.split(":")
		var which := p[1].trim_suffix("!").trim_suffix("?")
		var b := _which(which)
		if b == null:
			print("Step ashore: no boat for ", r)
			continue
		var key := BoatWays.key_of(b)
		var T: Dictionary = b.get_meta("trip")
		var at := float(T.leave if p[1].ends_with("!") else T.home)
		var sp: Dictionary = f.moorings().spot(key)
		var mid := ((b.get_meta("home") as Vector2) + (sp.land as Vector2)) * 0.5
		Growth.speed = "slow"
		Coin.clock = at - 16.0
		if p[1].ends_with("?"):                                   # as the first carrier is back at the quay: the second is looked for
			Coin.clock = at - 0.5
			while Coin.clock < at + 200.0:
				await m.get_tree().process_frame
				var back := false
				for tid in LiveFish.towns:
					for q in LiveFish.towns[tid].get("returns", []):
						if str(q.to) == "land:" + str(b.get_meta("house", "")).get_slice("#", 0):
							at = FishingDay.seconds(float(q.arrive))
							back = true
				if back:
					break
			mid = sp.land
		Growth.speed = QA.arg("qaspeed", "slow")
		var fast := float(Play.cfg.arrivals.speeds[Growth.speed])
		QA.look(m, Vector3(mid.x, 1.3, mid.y), rad_to_deg(float(sp.yaw)) + float(p[4]), float(p[5]), float(p[6]))
		while Coin.clock < at + float(p[2]) * fast - 0.02:
			await m.get_tree().process_frame
		if QA.has("ground"):
			m.get_viewport().disable_3d = false
		var i := 0
		m.get_viewport().disable_3d = false
		while Coin.clock < at + float(p[3]) * fast:
			await m.get_tree().process_frame
			await RenderingServer.frame_post_draw
			m.get_viewport().get_texture().get_image().save_jpg("%s/%s_%03d.jpg" % [QA.arg("out"), p[0], i], 0.93)
			b = _find(key)
			print("Step ashore: picture %s %d at %+.3f s: aboard %s, ashore %s" % [p[0], i, Coin.clock - at, str(aboard(b)), str(ashore(b))])
			i += 1
		m.get_viewport().disable_3d = true


## A quay in the first town where one of its tartane gets a berth.
func _lay_for_tartana() -> void:
	for tid in Towns.ids():
		Towns.book(tid).purse = 99999
		for g in ["stone", "wood", "lime"]:
			Towns.book(tid).stock[g] = 999
	Routes.list.clear()
	var M = f.moorings()
	M._solids = M._solid_things()
	var W: Dictionary = M.world()
	var tart := {}
	for x in M.boats():
		if str(x.kind) == "tartana" and (x.key as String).begins_with("fish"):
			tart = x
	print("Step ashore: a tartana: ", tart)
	var best := {}
	var many := 0
	var tried := 0
	for h in f.plots.houses:
		if (h.m as Vector2).distance_to(tart.from) > 90.0 or best.size() > 0 and many > 3:
			continue
		var at = f.shore_point(h.m)
		if at == null:
			continue
		var up := Vector2(PlotField.height(at.x + 4, at.y) - PlotField.height(at.x - 4, at.y), PlotField.height(at.x, at.y + 4) - PlotField.height(at.x, at.y - 4)).normalized()
		for long in [30.0, 22.0]:
			for out in [4.0, 8.0, 12.0, 16.0]:
				for along in [0.0, 15.0, -15.0, 30.0, -30.0]:
					var mid: Vector2 = at - up * out + up.orthogonal() * along
					var P: Dictionary = f.quays().look([mid - up.orthogonal() * long * 0.5, mid + up.orthogonal() * long * 0.5])
					tried += 1
					if P.get("why", "?") != "" or float(P.len) < long * 0.8 or f.quays().check(P, true) != "":
						continue
					var room := 0
					for H in f.quays().hosts({"kind": "quay", "at": mid, "pts": P.pts, "turns": P.turns, "poly": P.poly, "town": 0}):
						for k in 11:
							for sd in H.sides:
								if not HarbourMaster._deck_place(tart, H, float(sd), float(H.line.get("keep", 1.8)) + k * 3.0, W, []).is_empty():
									room += 1
					if room > many:
						many = room
						best = P
	print("Step ashore: %d quays tried, the best has room for a tartana in %d places" % [tried, many])
	if best.is_empty():
		return
	print("Step ashore: a quay of %.0f m at %s: '%s'" % [best.len, str(best.pts), f.quays().build(best)])
	for tid in Towns.ids():
		Towns.book(tid)["berths_for"] = ""
	M._sig = ""
	M._next = []
	f._boats_sig = ""
	f.refresh()
	for i in 60:
		await m.get_tree().process_frame
	LiveFish.towns.clear()
	f._live_sig = ""
	for i in 60:
		await m.get_tree().process_frame
