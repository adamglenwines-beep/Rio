extends RefCounted
## DAY1: follow one person through a whole day of a saved town, as the game does, and check it against the rules:
##   what the line says, picture by picture, against the loads, the ways back and the trips themselves (read here a second time, straight from them);
##   the rows at the end against every load and trip that person had;
##   the camera: never in a house, a building or the ground (by the houses' own outlines and heights), never a jump; how long it takes.
## -- --play --qasave=late --qa=res://tests/qa/one_day.gd --who=p2|p1|c2|porter|dock|s1|rod|boat|water|sell|gather [--nth=0] [--days=1] [--speed=slow] [--from=9]
const QA := preload("res://tests/qa/qa.gd")
var f
var V: OneDayView
var bad := 0
var said := {}
var late := 0
var why := {}


func _fail(what: String) -> void:
	bad += 1
	if int(said.get(what.left(40), 0)) < 3:
		print("DAY1 FAIL ", what)
	said[what.left(40)] = int(said.get(what.left(40), 0)) + 1


## Somebody of this sort who is on the lanes at this moment, as a click would give them.
func _find(sort: String, nth: int) -> Dictionary:
	var hour: float = f.live_hour()
	var all := []
	for tid in LiveFish.towns:
		var T: Dictionary = LiveFish.towns[tid]
		for e in [[false, T.get("loads", [])], [true, T.get("returns", [])]]:
			for ld in e[1]:
				var id := str(ld.carrier)
				if str(ld.who) in ["mule", "cart"] or float(ld.left) > hour or float(ld.arrive) <= hour or not id.begins_with((sort if sort != "boat" else "p1") + ":") and not (sort == "rod" and Angling.is_rod(id)):
					continue
				var P: Dictionary = V.person({"tid": tid, "carrier": id, "ld": ld, "back": e[0]})
				if (sort == "boat") == (P.crew == "crew"):
					all.append(P)
	if sort == "rod":
		for q in f.angling().walking(hour):
			all.append(V.person({"tid": LiveFish.towns.find_key(q[0]), "carrier": q[1].carrier, "ld": q[1], "back": false}))
	if sort in ["water", "sell", "gather"]:
		for t in f.movers.trips:
			if t.kind == "people" and OneDay.why_of(t) == sort and Coin.clock >= float(t.start) + 1.0 and Coin.clock < float(t.end) - 5.0:
				all.append(OneDay.by_walk(f, t))
	return all[nth] if all.size() > nth else {}


## The same again, straight from the rules: what somebody of this name is doing: "" = not under way.
func _truth(P: Dictionary) -> Array:
	var hour: float = f.live_hour()
	if P.by == "walk":
		var t: Dictionary = P.trip
		if Coin.clock < float(t.start) or Coin.clock > float(t.end):
			return ["in"]
		var go := float(t.len) / float(t.speed)
		return ["out" if Coin.clock <= float(t.start) + go else "back" if Coin.clock > float(t.end) - go else "at"]
	var T: Dictionary = LiveFish.towns[P.tid]
	for ld in T.loads:
		if str(ld.carrier) == P.id and float(ld.left) <= hour:
			return ["load", str(ld.from), str(ld.to), int(ld.n)]
	for r in T.get("returns", []):
		if str(r.carrier) == P.id and float(r.left) <= hour and float(r.arrive) > hour:
			return ["empty", str(r.from), str(r.to)]
	return ["in"]


func run(m) -> void:
	var tree: SceneTree = m.get_tree()
	f = m.field
	V = f.one_day
	Play.ready(); Play.cfg["autosave"] = false
	if not QA.has("draw"):
		m.get_viewport().disable_3d = true
	MoversView.on = true
	Growth.speed = "paused"
	for i in 90: await tree.process_frame
	while not f._steps.is_empty(): await tree.process_frame
	f.tool = "select"
	var sort := QA.arg("who", "p2")
	Growth.speed = "fast"
	var from := float(QA.arg("from", "0"))
	while f.live_hour() < from: await tree.process_frame
	Growth.speed = QA.arg("speed", "slow")
	var P := {}
	for i in 40000:
		P = _find(sort, int(QA.arg("nth", "0")))
		if not P.is_empty(): break
		await tree.process_frame
	if P.is_empty():
		print("DAY1 nobody of the sort ", sort)
		tree.quit(1); return
	print("DAY1 %s: %s, of %s" % [sort, OneDay.who(f, P), str(P.get("id", P.get("home", "")))])
	V.follow(P)
	if QA.has("ways"):                                         # how much of the ways of this moment lies within the outline of a house (the ends apart)
		for t in f.movers.trips:
			if t.kind != "people": continue
			var inn := 0.0
			var names := {}
			for i in range(6, int(float(t.len) * 2.0) - 6):
				var p: Vector2 = _on(t, i * 0.5)
				for h in f.plots.houses:
					if (h.c as Vector2).distance_squared_to(p) < 400.0 and Plots._inside(h.poly, p): inn += 0.5; names[f.house_id(h)] = str(h.get("kind", "")); break
			if inn > 0.0: print("DAY1 WAY %s %s len %.0f in houses %.1f m: %s" % [OneDay.why_of(t), str(t.path[0]), t.len, inn, str(names)])
	var was := {"line": "", "eye": m.cam.global_position, "aim": m.cam.cur_target, "yaw": 0.0, "pitch": 0.0, "v": Vector3.ZERO}
	var day0 := Records.today
	var days := int(QA.arg("days", "1"))
	var worst := {"move": 0.0, "turn": 0.0, "tilt": 0.0, "jerk": 0.0, "us": 0, "us_all": 0, "n": 0, "in": 0, "blind": 0, "up": 0, "over": 0}
	var legs := {}
	var dt: float = 1.0 / float(Engine.max_fps if Engine.max_fps > 0 else 30)
	var rows_were := []
	var n := 0
	while true:
		await tree.process_frame
		n += 1
		if not V.on():
			print("DAY1 let go at %.2f, day %d" % [f.live_hour(), Records.today - day0]); break
		dt = m.get_process_delta_time()
		var hour: float = f.live_hour()
		# the line against the rules
		var t := _truth(P)
		var S := V.state
		if true:
			var does := str(S.does)
			var ok := true
			match t[0]:
				"in": ok = S.over
				"load": ok = not S.over and str(S.leg.to) == t[2] and str(S.leg.from) == t[1] and (int(t[3]) == 0) == (does in ["shop_out", "shop_out_good", "shop_none", "shop_home", "empty", "empty_home"]) or P.crew == "others" and S.over or S.leg.has("then")
				"empty": ok = does in ["empty", "empty_home"] and str(S.leg.to) == t[2] or S.over and P.crew != ""
				"out": ok = does.ends_with("_out")
				"at": ok = does.ends_with("_at")
				"back": ok = does.ends_with("_back")
			if P.get("id", "").ends_with("#rod") and t[0] == "in": ok = does.begins_with("rod") or does == "home"
			late = 0 if ok else late + 1
			if late > 5:                                   # (it looks five times a second)
				_fail("at %.2f the rules say %s, the line says %s (%s)" % [hour, str(t), V.said, does])
		if V.said != was.line:
			print("DAY1 LINE d%d %02d:%02d  %s" % [Records.today - day0, int(fposmod(hour, 24.0)), int(fmod(hour, 1.0) * 60.0), V.said])
			was.line = V.said
		if V.rows != rows_were:
			rows_were = V.rows.duplicate()
		if P.by == "name":
			for ld in LiveFish.towns[P.tid].loads:
				if str(ld.carrier) == P.id: legs[ld.id] = [ld, Records.today]
		if QA.arg("frames_at") != "" and absf(hour - float(QA.arg("frames_at"))) < 0.012:
			print("DAY1 F %.4f eye %s at %s aim %s yaw %.1f pitch %.1f arm %.2f | shown %.1f %.1f %.2f glide %s" % [hour, m.cam.global_position, V._at, V._aim, rad_to_deg(V._yaw), rad_to_deg(V._pitch), V._arm, rad_to_deg(m.cam.cur_yaw), rad_to_deg(m.cam.cur_pitch), m.cam.cur_dist, str(V._glide.get("t", "-"))])
		# the camera
		var eye: Vector3 = m.cam.global_position
		var e2 := Vector2(eye.x, eye.z)
		for h in f.plots.houses:
			if (h.c as Vector2).distance_squared_to(e2) < 400.0 and eye.y < float(h.get("floor_y", 0.0)) + float(h.get("floors", 2)) * 3.0 + 0.6 and Plots._inside(h.poly, e2):
				worst["in"] += 1; _fail("camera in a house at %.2f: %s, eye %s, them %s, arm %.1f pitch %.0f" % [hour, str(h.get("kind", "")), str(eye), str(V._at), m.cam.cur_dist, rad_to_deg(m.cam.cur_pitch)])
		for s in f.services:
			if (s.at as Vector2).distance_squared_to(e2) < 400.0 and not s.has("site") and not Towns.has_piazza(str(s.kind)) and not str(s.kind) in ["quay", "pier", "breakwall", "slipway"] and not s.has("pools") and Plots._inside(f.service_solid(s), e2) and V._roofs()._at(e2.x, e2.y).y > eye.y:
				worst["in"] += 1; _fail("camera in a building at %.2f: %s" % [hour, s.kind])
		if eye.y < m.cam.clear_h(eye.x, eye.z) + 0.1:
			_fail("camera in the ground at %.2f" % hour)
		if V._glide.is_empty() and n > 3:
			if not V._roofs().sees(eye, V._at + Vector3(0, 1.2, 0)) and not V.state.get("over", true):
				worst.blind += 1
				var q := "covered" if V._roofs().covered(V._at) else "open"
				why[q] = int(why.get(q, 0)) + 1
				if QA.has("hidden") and worst.blind % 60 == 1: print("DAY1 HID ", q, " s %.1f them %s eye %s yaw %.0f pitch %.0f arm %.1f lift %.2f goal %s" % [V._s, V._at, eye, rad_to_deg(V._yaw), rad_to_deg(V._pitch), V._arm, V._lift, str(V._goal_at(V._s))])
			var v: Vector3 = (eye - was.eye) / maxf(dt, 0.001)
			var fast := maxf(1.0, GameClock.times())
			var mv: float = (eye - was.eye).length()
			worst.jerk = maxf(worst.jerk, (v - was.v).length() / fast)
			if (v - was.v).length() / fast > 6.0: _fail("jump at %.2f: %.2f m in a picture, %.1f m/s other than before" % [hour, mv, (v - was.v).length()] + " s %.1f of %.1f yaw %.0f want %.0f pitch %.0f arm %.1f put %.1f goal %s" % [V._s, V._way.get("to", 0.0), rad_to_deg(V._yaw), rad_to_deg(V._want_yaw), rad_to_deg(V._pitch), V._arm, m.cam.cur_dist, str(V._goal_at(V._s) if not V._way.is_empty() else []) + " lift %.2f" % V._lift])
			worst.move = maxf(worst.move, v.length() / fast)
			worst.turn = maxf(worst.turn, absf(wrapf(m.cam.cur_yaw - was.yaw, -PI, PI)) / dt / fast)
			worst.tilt = maxf(worst.tilt, absf(m.cam.cur_pitch - was.pitch) / dt / fast)
			was.v = v
		else:
			was.v = (eye - was.eye) / maxf(dt, 0.001)
		if not V.state.get("over", true):
			worst.over += 1
			if m.cam.cur_pitch < deg_to_rad(-64.0): worst.up += 1
		was.eye = eye; was.yaw = m.cam.cur_yaw; was.pitch = m.cam.cur_pitch
		worst.us = maxi(worst.us, V.us); worst.us_all += V.us; worst.n += 1
		if Records.today - day0 >= days or n > int(QA.arg("frames", "60000")): break
		if QA.arg("until") != "" and hour >= float(QA.arg("until")): break
	print("DAY1 the day so far:", OneDay.log_.keys(), " ", OneDay.log_.get(P.tid, {}).get("day"), " ", LiveFish.towns.get(P.tid, {}).get("day"), " ", (OneDay.log_.get(P.tid, {}).get("of", {}) as Dictionary).size())
	for r in rows_were: print("DAY1 ROW %02d:%02d  %s" % [int(fposmod(r[0], 24.0)), int(fmod(r[0], 1.0) * 60.0), r[1]])
	for id in legs: print("DAY1 RULES %.2f %s > %s %s" % [float(legs[id][0].left), legs[id][0].from, legs[id][0].to, str(legs[id][0].items)])
	print("DAY1 camera: at most %.2f m/s, change %.2f m/s in a picture, turns %.0f deg/s, tilts %.0f deg/s, hidden %d of %d pictures, from right above %d of %d under way; %.3f ms a picture, at most %.2f ms" % [worst.move, worst.jerk, rad_to_deg(worst.turn), rad_to_deg(worst.tilt), worst.blind, worst.n, worst.up, worst.over, worst.us_all / 1000.0 / maxi(1, worst.n), worst.us / 1000.0])
	print("DAY1 hidden: ", why)
	print("DAY1 ", sort, ": ", "PASS" if bad == 0 else "FAIL (%d)" % bad)
	tree.quit(0 if bad == 0 else 1)


static func _on(t: Dictionary, s: float) -> Vector2:
	var i := clampi((t.cum as PackedFloat32Array).bsearch(s), 1, t.cum.size() - 1)
	return (t.path[i - 1] as Vector2).lerp(t.path[i], clampf((s - t.cum[i - 1]) / maxf(0.001, t.cum[i] - t.cum[i - 1]), 0.0, 1.0))
