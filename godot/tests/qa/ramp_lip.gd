extends RefCounted
## K5 (26 Dec 2026): the upper end of boat ramps that join nothing, on sand and on a hillside, and one joined to a quay.
##   godot --headless --path godot -- --play --plotdraw --askplots --qasave=late --qa=res://tests/qa/ramp_lip.gd --scan      where ramps can stand and how each ends ("Lip place ..." lines)
##   ... (PC renderer) --qa=res://tests/qa/ramp_lip.gd --out=DIR --at="name,x,z/name,x,z" --view="picture,name,yaw,pitch,dist,out,up/..." [--quay: one more at a new quay, named quay] [--hour=11]
## yaw 0 = seen from the sea, 180 = from the land; out = the camera looks so far down the ramp (less than nothing: behind its top); up = so high over the sea.
## --time: how long laying takes ("Lip time ..." line), no pictures.
const QA := preload("res://tests/qa/qa.gd")
var m
var f: PlotField


func run(m_) -> void:
	BoatRamp.done_at_once()                                    # N11: a ramp takes a day to build: not here
	m = m_
	f = m.field
	for i in 10:
		await m.get_tree().process_frame
	m.get_viewport().disable_3d = true
	Growth.speed = "slow"
	for tid in Towns.ids():
		Towns.book(tid).purse = 99999
		for g in ["stone", "wood", "lime"]:
			Towns.book(tid).stock[g] = 999
	var at := {}
	if QA.has("scan"):
		_scan()
		m.get_tree().quit()
		return
	for q in QA.arg("at", "").split("/", false):
		var w := q.split(",")
		for i in 40:
			var sp = f.shore_point(Vector2(float(w[1]), float(w[2])) + Vector2.from_angle(i * 2.4) * sqrt(i) * 0.5)
			if sp != null and f.place_service("slipway", sp, true) == "":
				at[w[0]] = f.services[f.services.size() - 1]
				break
	if QA.has("quay"):
		var T = load("res://tests/qa/toss_day.gd").new()
		T.m = m
		T.f = f
		await T._lay()
		for s in f.services.filter(func(q): return str(q.kind) == "quay"):
			var pts: Array = Array(s.poly)
			for i in pts.size() * 9:
				if at.has("quay"):
					break
				f.place_kind = "slipway"
				if f.place_service("slipway", (pts[i / 9] as Vector2).lerp(pts[(i / 9 + 1) % pts.size()], (i % 9 + 1) / 10.0), true) == "":
					at["quay"] = f.services[f.services.size() - 1]
	f._boats_sig = ""
	f.refresh(false)
	for i in 30:
		await m.get_tree().process_frame
	for k in at:
		_say(k, at[k])
	if QA.has("time"):
		var ms := []
		for k in 9:
			for s in f.ramps_laid.values():
				s[1].free()
			f.ramps_laid.clear()
			f.services_changed()
			var t := Time.get_ticks_usec()
			f.refresh()
			ms.append((Time.get_ticks_usec() - t) / 1000.0)
			await m.get_tree().process_frame
		ms.sort()
		print("Lip time: %d ramps laid anew with everything beside them: %.1f ms (least %.1f)" % [at.size(), ms[4], ms[0]])
		m.get_tree().quit()
		return
	QA.prep(m, float(QA.arg("hour", "11")))
	Coin.clock = float(Coin.cfg.rent.every_seconds) * 0.75
	for i in 20:
		await m.get_tree().process_frame
	f.boats_node.visible = false
	var n := 0
	for one in QA.arg("view", "").split("/", false):
		var v := one.split(",")
		if v.size() < 7 or not at.has(v[1]):
			continue
		var s: Dictionary = at[v[1]]
		var d: Vector2 = (s.dir as Vector2).normalized()
		var p: Vector2 = s.at + d * float(v[5])
		QA.look(m, Vector3(p.x, float(v[6]), p.y), rad_to_deg(atan2(d.x, d.y)) + float(v[2]), -absf(float(v[3])), float(v[4]))
		m.get_viewport().disable_3d = false
		await QA.snap(m, "%s/%02d_%s_%s.jpg" % [QA.arg("out", "/tmp"), n, v[0], v[1]], 5)
		m.get_viewport().disable_3d = true
		n += 1
	m.get_tree().quit()


func _say(k: String, s: Dictionary) -> void:
	var r: Dictionary = f._ramp_run(s)
	var L: PackedVector2Array = r.line
	var e := L[-1]
	var t := (L[-1] - L[-2]).normalized()
	var o := t.orthogonal() * RampJoin.half_of(r)
	var H := func(p: Vector2) -> float: return DrawnGround.at(p).x
	print("Lip place %s at %.1f,%.1f: %s, %d steps, %.1f m long, end %.2f; ground at its end %.2f %.2f %.2f, a metre on %.2f %.2f %.2f, halfway beside it %.2f %.2f" % [k, s.at.x, s.at.y, r.kind, r.steps, r.long, r.ys[-1],
		H.call(e - o), H.call(e), H.call(e + o), H.call(e + t - o), H.call(e + t), H.call(e + t + o), H.call((L[0] + e) * 0.5 - o * 1.1), H.call((L[0] + e) * 0.5 + o * 1.1)])


func _scan() -> void:
	var got := []
	for s in f.services:
		if got.size() > 60:
			break
		for ring: float in [0.0, 25.0, 45.0, 70.0]:
			for a in 8:
				var sp = f.shore_point((s.at as Vector2) + Vector2.from_angle(a * TAU / 8) * ring)
				if sp == null or got.any(func(q): return (q as Vector2).distance_to(sp) < 11.0):
					continue
				got.append(sp)
				if f.place_service("slipway", sp, true) == "":
					var n: Dictionary = f.services[f.services.size() - 1]
					_say(str(got.size()), n)
	print("Lip scan: %d spots asked" % got.size())
