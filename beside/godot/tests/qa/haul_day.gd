extends RefCounted
## P2 (26 Dec 2026): a whole day of a saved town, for every gozzo that lives on a beach or a boat ramp. Read from what is really drawn, in small steps:
##   godot --headless --fixed-fps 10 --path godot -- --play --plotdraw --askplots --qasave=late --qa=res://tests/qa/haul_day.gd [--qaramp] [--redraw] [--beside=x,z]
## Faults: the boat moves on land and the man or the child is not drawn at it; one of the two drawn twice (in the boat, at the boat, ashore) or, from the second they
## get into the boat until the walkers set off, not at all; the boat or one of the two jumps; the hull over a rock or nearer than a hand to another boat.
## --beside: the second beach boat gets the allowed beach place nearest to that spot (61.6,-118 = the rock south of the chapel). --redraw: all boats are drawn again in the middle of a heave (as when somebody builds a house then). --qaspeed=fast: at a faster game speed.
const QA := preload("res://tests/qa/qa.gd")
var m
var f: PlotField
var was := {}
var by := {}
var n := 0
var lines := []


func run(m_) -> void:
	m = m_
	f = m.field
	for i in 10:
		await m.get_tree().process_frame
	m.get_viewport().disable_3d = true
	Growth.speed = QA.arg("qaspeed", "slow")
	if QA.has("qaramp"):
		await _ramp()
	if QA.arg("beside", "") != "":
		await _beside()
	var day := float(Coin.cfg.rent.every_seconds)
	Coin.clock = day * 0.85
	for b: Node3D in f.boats_node.get_children():
		if b.has_meta("ramp") or b.has_meta("haul"):
			var D := f.fishing_day()._of(b)
			print("Haul day: %s, %d m: %s late %s sooner %s" % [b.get_meta("place", "ramp"), BoatRoutes.length(D.get("way", PackedVector2Array())), str(D.keys().filter(func(q): return D[q] is float).map(func(q): return "%s %.2f" % [q, D[q]])), str(f.fishing_day().waits(b)).left(80), str(f.fishing_day().sooner(b)).left(80)])
	var last := Coin.clock
	var start := Records.today
	var redrawn := false
	var frames := 0
	while frames < 60000 and (Records.today <= start or Records.today == start + 1 and Coin.clock < day * 0.9):
		await m.get_tree().process_frame
		frames += 1
		var now := Coin.clock
		var dt := now - last
		last = now
		if dt <= 0.0 or dt > 60.0:
			continue
		for b: Node3D in f.boats_node.get_children():
			if not b.is_queued_for_deletion() and b.has_meta("haul"):
				_look(b, now, dt)
				var H: BeachHaulShow = b.get_meta("haul")
				if QA.has("redraw") and not redrawn and H._d > 2.0 and H._d < 3.0 and now > day * 0.2:
					redrawn = true
					print("Haul day: all boats drawn again at %.1f" % now)
					f._boats_sig = ""
					f.refresh(false)
					break
	for k in by:
		var e: Dictionary = by[k]
		print("Haul day: %s: %s" % [k, ", ".join(e.keys().map(func(q): return "%s %s" % [q, str(snappedf(e[q], 0.01)) if e[q] is float else str(e[q])]))])
	for l in lines.slice(0, int(QA.arg("faults", "40"))):
		print("Haul day FAULT: ", l)
	print("Haul day: %d faults in %d looks" % [n, frames])
	m.get_tree().quit()


func _bad(now: float, k: String, what: String) -> void:
	n += 1
	lines.append("%.1f s: %s %s" % [now, k, what])


func _look(b: Node3D, now: float, dt: float) -> void:
	var H: BeachHaulShow = b.get_meta("haul")
	var k := str(b.get_meta("place", b.name))
	var e: Dictionary = by.get_or_add(k, {"heaves": H.P.heaves, "touch": H.P.touch, "side": H.side, "drawn at it s": 0.0, "moves on land s": 0.0, "rock cm": 9999.0, "boat cm": 9999.0, "swiftest boat m/s": 0.0, "step at the change m": 0.0})
	var at := Vector2(b.position.x, b.position.z)
	var bow := Vector2(sin(b.rotation.y), cos(b.rotation.y))
	var d := (at - H.at).dot(H.dir)
	var sails := bool(b.get_meta("sails", false))
	var crew: GozzoNew = b.get_meta("crew") if b.has_meta("crew") else null
	var land := d < float(H.P.touch) - 0.01 and at.distance_to(H.at + H.dir * d) < 0.3
	var W: Dictionary = was.get(k, {})
	var ashore := {}
	var listed := {}
	# (ashore: the two of them on foot in the town)
	if crew != null:
		for g in f.movers.guests:
			if g.has("crew") and g.crew == str(b.get_meta("house", "")) and g.kind in ["people", "child"]:
				listed["boy" if g.kind == "child" else "man"] = (g.w.at as Vector2)
	for who in listed:                                        # (MoversView draws the list of the frame before: who has only just come on to it is not to be seen yet)
		if (W.get("listed", {}) as Dictionary).has(who) or W.is_empty():
			ashore[who] = listed[who]
	var drawn := {}
	for who in ["man", "boy"]:
		var at_it: bool = H._who.has(who) and (H._who[who] as Node3D).visible and not H.walking.has(who)
		if H.walking.has(who):                                  # (drawn by the boat's own figure, already on his way)
			if (H._who[who] as Node3D).visible:
				var p3: Vector3 = (H._who[who] as Node3D).position
				ashore[who] = Vector2(p3.x, p3.z)
			else:
				_bad(now, k, "%s walks and is not drawn" % who)
		var in_it := crew != null and (crew.manned() if who == "man" else crew.child.visible)
		var many := int(at_it) + int(in_it) + int(ashore.has(who))
		drawn[who] = "at" if at_it else ("in" if in_it else ("ashore" if ashore.has(who) else ""))
		if many > 1:
			_bad(now, k, "%s is drawn %d times (at the boat %s, in it %s, ashore %s), the boat %.2f m out" % [who, many, at_it, in_it, ashore.has(who), d])
		if many == 0 and (d > 0.01 or at.distance_to(H.at) > 0.02):
			_bad(now, k, "%s is nowhere, the boat %.2f m out" % [who, d])
		if W.has(who) and str(W[who]) == "ashore" and drawn[who] == "at" or W.has(who) and str(W[who]) == "at" and drawn[who] == "ashore":
			var p: Vector2 = ashore.get(who, W.get("shore_" + who, at))
			var q: Vector2 = W.get("stood_" + who, _stands(H, who))   # (where he stood at the boat, one look before)
			e["step at the change m"] = maxf(e["step at the change m"], p.distance_to(q))
			e["change %s %s" % [W[who], who]] = "%.1f s, %s to %s (boat's own %s to %s)" % [now, q.snapped(Vector2.ONE * 0.1), p.snapped(Vector2.ONE * 0.1), _own(H, q), _own(H, p)]
		if drawn[who] == "at":
			drawn["stood_" + who] = _stands(H, who)
		if W.has(who) and str(W[who]) == "at" and drawn[who] == "" :
			e["%s gone at" % who] = now
		if drawn[who] == "ashore" and W.get(who, "x") == "" and now - float(e.get("%s gone at" % who, -99.0)) < 3.0:
			_bad(now, k, "%s was not drawn for %.2f s before he set off" % [who, now - float(e["%s gone at" % who])])
		if drawn[who] == "ashore" and W.get(who, "") == "" :
			e["%s walks at" % who] = now
			e["%s walks from" % who] = _own(H, ashore[who])
		if W.has(who) and drawn[who] == "at" and W[who] == "":
			e["%s comes at" % who] = now
		if ashore.has(who):
			var o := _own_v(H, ashore[who])
			if absf(o.x) < 0.9 - 0.3 * maxf(0.0, absf(o.y) - 1.5) and absf(o.y) < 3.4 and d < 0.05:
				_bad(now, k, "%s walks through his own boat at %s" % [who, o.snapped(Vector2.ONE * 0.1)])
	# try 3: the two at the boat or on their way down to it: never in one another, never out of nothing, never a jump, never through their own boat
	var here := {}
	for who in ["man", "boy"]:
		if drawn[who] == "at":
			here[who] = _seen(H, who)
			var g = (H._who[who] as Node3D).get_instance_shader_parameter("goes")
			var o := _own_v(H, here[who])
			if g is Vector2 and g.x > 0.0 and who == "boy":        # PAIR1: he is drawn walking (his place alone does not show that)
				var St: Dictionary = H.parts.boy.clips.stroll
				var r = H._who.boy.get_instance_shader_parameter("rows2")
				if not r is Vector4 or r.x < int(St.row) or r.w >= int(St.row) + int(St.count):
					_bad(now, k, "boy is on his way in a pose that is no walk: %s, the walk is %d to %d" % [str(r), St.row, int(St.row) + int(St.count) - 1])
			if g is Vector2 and g.x > 0.5 and absf(o.x) < 0.8 - 0.3 * maxf(0.0, absf(o.y) - 1.5) and absf(o.y) < 3.3 and d < 0.05:
				_bad(now, k, "%s goes through his own boat at %s" % [who, o.snapped(Vector2.ONE * 0.1)])
			if W.has("here_" + who):
				var step: float = (here[who] as Vector2).distance_to(W["here_" + who])
				e["longest step m"] = maxf(float(e.get("longest step m", 0.0)), step)
				if step > 0.35 + 3.0 * dt:
					_bad(now, k, "%s jumps %.2f m in %.2f s, to %s" % [who, step, dt, o.snapped(Vector2.ONE * 0.1)])
			elif not W.is_empty() and str(W.get(who, "")) == "":
				var home := INF
				for h in f.plots.houses:
					if str(h.get("kind", "")) != "annex" and f.house_id(h) == str(b.get_meta("house", "")).get_slice("#", 0):
						home = minf(home, (h.m as Vector2).distance_to(here[who]))
				e["%s sets out" % who] = "%.1f s, %.1f m from the middle of his house, %.1f m from the boat" % [now, home, (here[who] as Vector2).distance_to(H.at)]
				if home > 6.0:
					_bad(now, k, "%s comes out of nothing at %s, %.1f m from his house" % [who, o.snapped(Vector2.ONE * 0.1), home])
	if here.size() == 2:
		var gap: float = (here.man as Vector2).distance_to(here.boy)
		var when := "nearest two, morning m" if now < float(Coin.cfg.rent.every_seconds) * 0.3 else "nearest two, later m"
		if gap < float(e.get(when, 99.0)):
			e[when] = gap
			e[when.replace(" m", " when")] = "%.1f s, boat %.1f m out, man %s, child %s" % [now, d, _own(H, here.man), _own(H, here.boy)]
		if gap < 0.35 and dt < 0.5:
			_bad(now, k, "man and child in one another at the boat, %.2f m apart, boat %.2f m out" % [gap, d])
	if ashore.size() == 2 and (ashore.man as Vector2).distance_to(H.at) < 7.0 and d < 0.05:
		var apart: float = (ashore.man as Vector2).distance_to(ashore.boy)
		e["nearest two m"] = minf(float(e.get("nearest two m", 99.0)), apart)
		if apart < 0.35:
			_bad(now, k, "man and child in one another, %.2f m apart, man %s, child %s" % [apart, _own(H, ashore.man), _own(H, ashore.boy)])
	if land and W.has("at"):
		var moved: float = at.distance_to(W.at)
		if drawn.man == "at" and drawn.boy == "at":
			e["drawn at it s"] += dt
		if moved > 0.002:
			e["moves on land s"] += dt
			if (drawn.man != "at" or drawn.boy != "at") and d < float(H.P.touch) - 0.9:
				_bad(now, k, "moves on land, %.2f m out, man %s, child %s" % [d, drawn.man, drawn.boy])
	if W.has("at") and at.distance_to(H.at) < 25.0:
		var v: float = at.distance_to(W.at) / dt
		e["swiftest boat m/s"] = maxf(e["swiftest boat m/s"], v)
		if v > 4.5 and dt > 0.02:
			_bad(now, k, "jumps %.2f m in %.2f s, %.2f m out" % [at.distance_to(W.at), dt, d])
		if absf(b.position.y - float(W.y)) > 0.35 * maxf(1.0, dt / 0.1):
			_bad(now, k, "jumps %.2f m up or down" % (b.position.y - float(W.y)))
		if absf(angle_difference(b.rotation.y, float(W.yaw))) > 0.35 and dt < 0.3:
			_bad(now, k, "spins %d degrees in %.2f s, %.1f m out, %s" % [rad_to_deg(angle_difference(float(W.yaw), b.rotation.y)), dt, d, str((b.get_meta("trip", {}) as Dictionary).keys().filter(func(q): return not b.get_meta("trip")[q] is PackedVector2Array).map(func(q): return [q, b.get_meta("trip")[q]]))])
		var turned: float = absf(angle_difference(b.rotation.y, float(W.yaw))) / dt
		e["quickest turn deg/s"] = maxf(e.get("quickest turn deg/s", 0.0), rad_to_deg(turned))
	if sails and at.distance_to(H.at) < 40.0:
		for r in SeaRocks.seen():
			if (r.p as Vector2).distance_to(at) < 12.0 and float(r.top) > -0.3:
				var gap := _hull(at, bow, r.p) - float(r.s) * 0.5
				if gap * 100.0 < float(e["rock cm"]):
					e["rock cm"] = gap * 100.0
					e["rock when"] = "%.1f s, %.1f m out, rock %s wide %.1f top %.1f" % [now, d, _own(H, r.p), r.s, r.top]
				if gap < 0.0:
					_bad(now, k, "over a rock by %.2f m, %.1f m out" % [-gap, d])
		for c: Node3D in f.boats_node.get_children() + (f.moored_node.get_children() if f.moored_node else []):
			if c != b and not c.is_queued_for_deletion() and c.position.distance_to(b.position) < 14.0:
				var cb := Vector2(sin(c.rotation.y), cos(c.rotation.y))
				var gap2 := 99.0
				for u in [-3.2, -1.6, 0.0, 1.6, 3.2]:
					gap2 = minf(gap2, _hull(at, bow, Vector2(c.position.x, c.position.z) + cb * u) - (0.9 if absf(u) < 2.0 else 0.2))
				if gap2 * 100.0 < float(e["boat cm"]):
					e["boat cm"] = gap2 * 100.0
					e["boat when"] = "%.1f s, %.1f m out, %s" % [now, d, str(c.get_meta("place", c.name))]
				if gap2 < 0.1:
					_bad(now, k, "%.2f m from %s, %.1f m out" % [gap2, str(c.get_meta("place", c.name)), d])
	was[k] = {}
	for who in here:
		was[k]["here_" + who] = here[who]
	was[k].merge({"at": at, "y": b.position.y, "yaw": b.rotation.y, "listed": listed, "man": drawn.man, "boy": drawn.boy, "stood_man": drawn.get("stood_man", at), "stood_boy": drawn.get("stood_boy", at), "shore_man": ashore.get("man", at), "shore_boy": ashore.get("boy", at)})


## How far a point is outside the boat's hull (below 0: inside it): 6.6 m long, half its width 1.06 in the middle, to a point at both ends.
static func _hull(at: Vector2, bow: Vector2, p: Vector2) -> float:
	var o := p - at
	var y := clampf(o.dot(bow), -3.3, 3.3)
	var half := 1.06 * sqrt(maxf(0.0, 1.0 - pow(absf(y) / 3.4, 2.4)))
	var x := o.dot(bow.orthogonal())
	return Vector2(maxf(absf(x) - half, 0.0) if absf(o.dot(bow)) > 3.3 else absf(x) - half, absf(o.dot(bow)) - 3.3).length() if absf(o.dot(bow)) > 3.3 else absf(x) - half


## Where one of the two at the boat stands: the middle of where the movement has him.
func _stands(H: BeachHaulShow, who: String) -> Vector2:
	var mi: Node3D = H._who[who]
	if who == "man":                                               # (O3: he is bent by bones, and has rows of his own)
		var row: float = mi.get_instance_shader_parameter("row")
		for k: String in BeachHaulShow.him.clips:
			var B: Array = BeachHaulShow.him.clips[k]
			if row >= B[0] and row < B[0] + B[1]:
				var M: Dictionary = BeachHaulShow.parts.man.clips[k]
				var on: PackedVector2Array = M.where
				var q := on[clampi(int(BeachHaulShow.him.times[int(row)] / float(M.seconds) * (on.size() - 1)), 0, on.size() - 1)]
				var at := mi.transform * Vector3(q.x, 0, q.y)
				return Vector2(at.x, at.z)
		return Vector2(mi.position.x, mi.position.z)
	var rows: Vector4 = mi.get_instance_shader_parameter("rows")
	for c in BeachHaulShow.parts[who].clips.values():
		var i := int(rows.y) - int(c.row)
		if i >= 0 and i < int(c.count):
			var w: PackedVector2Array = c.where
			var p := w[clampi(int(float(i) / maxi(1, int(c.count) - 1) * (w.size() - 1)), 0, w.size() - 1)]
			var v := mi.transform * Vector3(p.x, 0, p.y)
			return Vector2(v.x, v.z)
	return Vector2(mi.position.x, mi.position.z)


## Where one of the two is: once he walks (haul_man.gdshader, goes), also half way over from how he stood, his feet are at the node's own place.
func _seen(H: BeachHaulShow, who: String) -> Vector2:
	var mi: Node3D = H._who[who]
	var g = mi.get_instance_shader_parameter("goes")
	if not g is Vector2 or g.x <= 0.0:
		return _stands(H, who)
	return Vector2(mi.position.x, mi.position.z)


static func _own_v(H: BeachHaulShow, p: Vector2) -> Vector2:
	var o := p - H.at
	return Vector2(o.dot(Vector2(cos(H.yaw), -sin(H.yaw))), o.dot(-H.dir))


static func _own(H: BeachHaulShow, p: Vector2) -> String:
	return str(_own_v(H, p).snapped(Vector2.ONE * 0.1))


func _ramp() -> void:
	for tid in Towns.ids():
		Towns.book(tid).purse = 99999
		for g in ["stone", "wood", "lime"]:
			Towns.book(tid).stock[g] = 999
	for h in f.plots.houses.filter(func(q): return q.kind != "annex" and f.trade.get("boats", {}).has(f.house_id(q))):
		var sp = f.shore_point(h.m)
		BoatRamp.done_at_once()                                    # N11: a ramp takes a day to build: not here
		var why: String = f.place_service("slipway", sp, true) if sp != null else "no shore"
		print("Haul day: a ramp for the house at %s: %s" % [h.m, "yes" if why == "" else why])
		if why == "":
			break
	f._boats_sig = ""
	f.refresh(false)
	for i in 40:
		await m.get_tree().process_frame
	LiveFish.towns.clear()
	f._live_sig = ""


func _beside() -> void:
	var c := QA.arg("beside", "").split(",")
	var want := Vector2(float(c[0]), float(c[1]))
	var M = f.moorings()
	var sp: Dictionary = M.spots["fish:91.7,-44.6:0"]
	var others: Array = M.spots.values().filter(func(o): return o.key != sp.key)
	var best := {}
	for tid in Towns.ids():
		for b in M.beach(tid):
			if best.is_empty() or (b.at as Vector2).distance_to(want) < (best.at as Vector2).distance_to(want):
				var q := HarbourMaster._on_beach({"ln": 6.6, "bm": 2.12}, b, M.world(), others)
				if not q.is_empty():
					best = q
	sp.merge(best, true)
	for b in M.boats():                                        # (where its crew steps out, as Mooring has it)
		if str(b.key) == "fish:91.7,-44.6:0":
			sp["land"] = f.feet().step_out(sp, b)
	M.version += 1
	print("Haul day: the boat lies at %s now" % sp.at)
	f._boats_sig = ""
	f._draw_boats()
	for i in 10:
		await m.get_tree().process_frame
