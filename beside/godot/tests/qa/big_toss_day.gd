extends RefCounted
## 26 Dec 2026: the rope toss of the tartane and leudi in a saved town. The late save has no quay, so this lays one by the game's own rules where a leudo can lie, takes the town's piers away, and gives the
## routes and fishing houses big boats. Then:
##   godot --headless --fixed-fps 30 --path godot -- --play --plotdraw --askplots --qasave=late --qa=res://tests/qa/big_toss_day.gd [--notoss] [--qaspeed=fast] [--pause] [--redraw] [--boats=tartana] [--fishing: by the fishing tartane] [--noroutes: and no outposts: so that they get the quay] [--from=S --till=S]
##     every arrival of a day looked at from what is drawn: one man for each man, one bow rope, home at its second, goods as without it (the last line: what the towns own; the same with --notoss)
##   ... --looks=name:view:second,.. --boat=leudo|tartana --out=DIR   pictures, the seconds of the movement rising (view: near, wide, usual; 12 = lies tied)
const QA := preload("res://tests/qa/qa.gd")
const VIEWS := {"near": [62.0, 20.0, 9.0], "wide": [58.0, 24.0, 26.0], "usual": [60.0, 40.0, 70.0]}
var m
var f: PlotField
var day := 1.0
var n := 0
var lines := []
var by := {}
var was := {}
var looks_at := Vector3.INF


func run(m_) -> void:
	m = m_
	f = m.field
	Play.ready()
	Play.cfg["autosave"] = false
	for i in 10:
		await m.get_tree().process_frame
	m.get_viewport().disable_3d = true
	SailingBoat.all = true
	HoistShow.all = true
	Growth.speed = "slow"
	day = float(Coin.cfg.rent.every_seconds)
	await _lay()
	for r in Routes.list:
		print("Big toss day: route %s, %s: %s" % [r.id, r.boat, str(_berths("route:%d" % int(r.id)).map(func(q): return "%s %s" % [q.get("how", "-"), (q.get("id", {}) as Dictionary).get("host", "")]))])
	var with := 0
	for e in _boats():
		print("Big toss day: %s is a %s; berths %s" % [e[0], e[1].get_meta(&"big_boat"), str(_berths(e[0]).map(func(q): return "%s %s %s" % [q.get("how", "-"), (q.get("id", {}) as Dictionary).get("host", ""), q.get("at", "")]))])
		pass
	if QA.has("tell"):
		m.get_tree().quit()
		return
	for e in _all():
		for sp in _berths(e[0]):
			if _can(sp):                                       # (looked at from near by, or only the clock is tried)
				looks_at = Vector3(sp.at.x, 1.0, sp.at.y)
	for e in _all():
		with += _berths(e[0]).filter(_can).size()
	if looks_at != Vector3.INF:
		QA.look(m, looks_at, 30.0, -35.0, 50.0)
	print("Big toss day: %d berths of big boats at a quay with a bollard in reach" % with)
	if QA.arg("looks") != "":
		await _pictures()
		m.get_tree().quit()
		return
	Growth.speed = QA.arg("qaspeed", "slow")
	Coin.clock = float(QA.arg("from", str(day * 0.02)))
	var frames := 0
	var did := {}
	while Coin.clock < float(QA.arg("till", str(day * 0.985))) and frames < 60000:
		await m.get_tree().process_frame
		frames += 1
		if frames % 3000 == 0:
			print("Big toss day: %.0f s of the day" % Coin.clock)
		if looks_at != Vector3.INF and frames % 60 == 0:
			QA.look(m, looks_at, 30.0, -35.0, 50.0)
		for e in _boats():
			_look(e[0], e[1])
			var t: BigToss = _toss(e[1])
			if t != null and t._does == 1 and t.c > 5.6 and not did.has(e[0]):
				did[e[0]] = true
				if QA.has("pause"):
					var c := t.c
					Growth.speed = "paused"
					for k in 30:
						await m.get_tree().process_frame
						_look(e[0], e[1])
					if absf(t.c - c) > 0.05 or not t.man.visible:
						_bad(e[0], "he does not stand still in a pause: %.2f, %.2f" % [c, t.c])
					Growth.speed = QA.arg("qaspeed", "slow")
				if QA.has("redraw"):
					f._boats_sig = ""
					f.refresh(false)
	if not QA.has("till"):                                     # (goods and catches are booked as the day ends)
		var late := frames
		while Coin.clock > 5.0 and frames < late + 1200:
			await m.get_tree().process_frame
			frames += 1
		print("Big toss day: the day ended after %d frames more, clock %.1f, %s" % [frames - late, Coin.clock, Growth.speed])
		for i in 90:
			await m.get_tree().process_frame
	for k in by:
		print("Big toss day: %s: %s" % [k, str(by[k])])
	for l in lines.slice(0, 40):
		print("Big toss day FAULT: ", l)
	print("Big toss day: %d frames, %d faults" % [frames, n])
	var owns := []
	for tid in Towns.ids():
		owns.append([tid, Towns.book(tid).stock])
	print("Big toss day: town 0 owns: ", str(Towns.book(0).stock).left(300))
	print("Big toss day: what the towns own: %s; carried %s" % [str(owns).md5_text(), str(Routes.list.map(func(r): return [r.id, r.last, r.waiting]))])
	m.get_tree().quit()


func _toss(b: Node3D) -> BigToss:
	return b.get_meta(&"big_toss") if b.has_meta(&"big_toss") else null


func _boats() -> Array:
	var out := []
	for k in f._route_boats:
		if is_instance_valid(f._route_boats[k]) and BigBoats.is_new(f._route_boats[k]) and not SailGozzo.has(BigBoats.kind_of(f._route_boats[k])):
			out.append(["route:%d" % int(k), f._route_boats[k]])
	for b in f.boats_node.get_children():
		if not b.is_queued_for_deletion() and BigBoats.is_new(b) and bool(b.get_meta("sails", false)) and str(b.get_meta(&"big_boat")) == "tartana":
			out.append([BoatWays.key_of(b), b])
	return out


## The same, and the boats of the routes that are not drawn yet: [name, kind].
func _all() -> Array:
	var out := []
	for r in Routes.list:
		if not Routes.is_land(r):
			out.append(["route:%d" % int(r.id), str(r.boat)])
	for e in _boats():
		if not str(e[0]).begins_with("route:"):
			out.append([e[0], str(e[1].get_meta(&"big_boat"))])
	return out


func _berths(k: String) -> Array:
	return [f.moorings().spot(k)] if not k.begins_with("route:") else [f.moorings().spot(k), f.moorings().spot("visit:" + k.trim_prefix("route:"))]


func _can(sp: Dictionary) -> bool:
	return sp.get("how", "") == "deck" and str(sp.id.host).begins_with("quay")


func _bad(k: String, what: String) -> void:
	n += 1
	lines.append("%.2f s of the day, %s: %s" % [Coin.clock, k, what])


func _look(k: String, b: Node3D) -> void:
	var t := _toss(b)
	var e: Dictionary = by.get_or_add(k, {"tosses": 0, "arrivals at a quay": 0, "metres to go as he lets go": []})
	var W: Dictionary = was.get(k, {})
	var line: Node3D = b.get_node_or_null("MooringLine")
	var tied := line != null and line.visible
	var works: bool = t != null and t.man != null and t.man.visible
	var bow := int(t != null and t.rope != null and t.rope.visible) + int(t != null and is_instance_valid(t.lies) and t.lies.is_visible_in_tree())
	var at := Vector2(b.position.x, b.position.z)
	var near := INF
	for sp in _berths(k):
		if _can(sp):
			near = minf(near, at.distance_to(sp.at))
	if tied and not W.get("tied", true) and near < 0.6:
		e["arrivals at a quay"] += 1
	if works and not W.get("works", false):
		e.tosses += 1
	if t != null and works and t.c >= 4.52 and float(W.get("c", 9.0)) < 4.52:
		e["metres to go as he lets go"].append(snappedf(near, 0.01))
		if near > 1.5:
			_bad(k, "he tosses %.2f m from the berth" % near)
	if bow > 1:
		_bad(k, "two bow ropes")
	if t != null and tied and near < 0.3 and bow == 0 and (not works or t.c > 3.0) and t.c < 90.0:
		_bad(k, "tied up without a bow rope (second %.2f, works %s, does %d, rope %s, rest %s in %s)" % [t.c, works, t._does, t.rope != null and t.rope.visible, is_instance_valid(t.lies) and t.lies.visible, t.lies.get_parent() == line if is_instance_valid(t.lies) else "-"])
	if works:
		var much: float = t.man.get_instance_shader_parameter(&"seen")
		var h: HoistShow = b.get_meta(&"hoist") if b.has_meta(&"hoist") else null
		var s: SailingBoat = b.get_meta(&"sailing") if b.has_meta(&"sailing") else null
		var men := h.men() + (s.men() if s != null else 0) if h != null else s.men()
		if men != (3 if t.kind == "leudo" else 2):
			_bad(k, "%d men aboard while he tosses (second %.2f)" % [men, t.c])
		for him in ([h.mate, h.sitter] if t.kind == "leudo" else [h.hand if h != null else null, s.hand if s != null else null]):
			if him != null and him.visible and t.c > 3.0 and t.c < 8.2:
				var v = him.get_instance_shader_parameter(&"seen")
				if v == null or float(v) > 0.0:
					_bad(k, "he is at his post and at the bow (second %.2f): %s" % [t.c, v])
		if s != null and s.rule.task in ["haul", "gather"] and t.kind == "tartana":
			_bad(k, "he has the sail to bring in (second %.2f)" % t.c)
		if h != null and h._live and t.kind == "leudo" and h._step.size() > 2 and h._step[2] == "lift" and much > 0.0:
			_bad(k, "the hoist needs him")
	if t != null and W.get("works", false) and not works and t.c < 8.4:
		_bad(k, "he is gone at second %.2f" % t.c)
	was[k] = {"tied": tied, "works": works, "c": t.c if t != null else 9.0}


## A quay where big boats can lie, in the town with the most routes, by the game's own rules.
func _lay() -> void:
	for tid in Towns.ids():
		Towns.book(tid).purse = 99999
		for g in ["stone", "wood", "lime"]:
			Towns.book(tid).stock[g] = 999
	var k := 0
	for r in Routes.list:
		if not Routes.is_land(r):
			r.boat = QA.arg("boats", "leudo" if k % 2 == 0 else "tartana")
			k += 1
	if QA.has("noroutes"):
		Routes.list.clear()
		for x in f.services.filter(func(q): return q.has("outpost")):
			f.services.erase(x)
	var M = f.moorings()
	M._solids = M._solid_things()
	var W: Dictionary = M.world()
	var best := {}
	var many := 0.0
	var town := 0
	var whys := {}
	var fishers: Array = M.boats().filter(func(q): return str(q.key).begins_with("fish") and q.kind == "tartana") if QA.has("fishing") else []
	var from := []
	for o in f.services.filter(func(q): return str(q.kind) in ["dock", "pier"] and not q.has("site")):
		from.append([o.at, int(o.get("town", 0))])
	for h in f.plots.houses.filter(func(q): return q.kind != "annex" and f.trade.get("boats", {}).has(f.house_id(q))):
		from.append([h.m, Play.plot_town(h)])
	if QA.has("fishing"):                                      # by the houses that own a fishing tartana
		var own := _boats().filter(func(e): return str(e[0]).begins_with("fish:"))
		from = []
		for e in own:
			var c := str(e[0]).split(":")[1].split(",")
			from.append([Vector2(float(c[0]), float(c[1])), 0])
	for o in from:
		var at = f.shore_point(o[0])
		if at == null:
			continue
		var up := Vector2(PlotField.height(at.x + 4, at.y) - PlotField.height(at.x - 4, at.y), PlotField.height(at.x, at.y + 4) - PlotField.height(at.x, at.y - 4)).normalized()
		for long in [44.0, 30.0]:
			for out in [4.0, 7.0, 10.0, 13.0, 17.0]:
				for along in [0.0, 14.0, -14.0, 28.0, -28.0, 42.0, -42.0, 60.0, -60.0, 80.0, -80.0]:
					var mid: Vector2 = at - up * out + up.orthogonal() * along
					var P: Dictionary = f.quays().look([mid - up.orthogonal() * long * 0.5, mid + up.orthogonal() * long * 0.5])
					var why: String = P.get("why", "?")
					if why == "":
						why = f.quays().check(P, true)
					if why == "" and float(P.len) < 24.0:
						why = "short"
					whys[why] = int(whys.get(why, 0)) + 1
					if why != "":
						continue
					var room := 0.0
					for H in f.quays().hosts({"kind": "quay", "at": mid, "pts": P.pts, "turns": P.turns, "poly": P.poly, "town": 1}):
						for e in [["leudo", 3.0], ["tartana", 1.0]]:
							var b := Mooring._boat("qa", e[0], 1, mid, mid)
							for i in 14:
								for sd in H.sides:
									if not HarbourMaster._deck_place(b, H, float(sd), 6.6 + i * 2.5, W, []).is_empty():
										room += e[1] if not QA.has("fishing") else 0.01
						for b in fishers:
							if not HarbourMaster._on_deck(b, H, W, []).is_empty():
								room += 1.0
					if room > many:
						many = room
						best = P
						town = o[1]
	print("Big toss day: tried: ", whys)
	if best.is_empty():
		print("Big toss day: no room for a quay")
		return
	print("Big toss day: a quay of %.0f m at %s: '%s', room %.0f, town %d" % [best.len, str(best.pts), f.quays().build(best), many, town])
	for x in f.services.filter(func(q): return str(q.kind) in ["dock", "pier", "dockhouse"] and int(q.get("town", 0)) == town):
		f.services.erase(x)
	for s in f.services:
		if str(s.kind) == "quay":
			s.erase("site")
	for tid in Towns.ids():
		Towns.book(tid)["berths_for"] = ""
		Towns.book(tid)["berths"] = {}
	for b in M.boats():
		if HarbourMaster.is_big(b) and str(b.key).begins_with("fish"):
			print("Big toss day: %s: town %s, reach %.0f; the quays: %s" % [b.key, b.town, b.reach, f.services.filter(func(q): return str(q.kind) == "quay").map(func(q): return [q.get("town"), (q.at as Vector2).distance_to(b.from)])])
	M._sig = ""
	M._next = []
	f._boats_sig = ""
	f.refresh()
	for i in 90:
		await m.get_tree().process_frame
	print("Big toss day: at the quay lie ", M.spots.keys().filter(func(q): return str((M.spots[q].get("id", {}) as Dictionary).get("host", "")).begins_with("quay")))


## ---- pictures
func _pictures() -> void:
	QA.prep(m, float(QA.arg("hour", "11")))
	m.get_viewport().disable_3d = true
	SailingBoat.all = true
	var pick := []
	for e in _all():
		if e[1] == QA.arg("boat", "leudo"):
			for sp in _berths(e[0]):
				if _can(sp) and not pick.has(e[0]):
					pick = [e[0], sp]
	if pick.is_empty():
		print("Big toss day: no such boat at the quay")
		return
	var S: Dictionary = Trades.cfg.boats.sail
	var node := func() -> Node3D:
		for e in _boats():
			if e[0] == pick[0]:
				return e[1]
		return null
	var far: bool = pick[1] == f.moorings().spot("visit:" + str(pick[0]).trim_prefix("route:")) if str(pick[0]).begins_with("route:") else false
	var home := (float(S.out_to) if far else float(S.back_to)) * day
	if not str(pick[0]).begins_with("route:"):
		home = float(f.boat_hours(node.call(), f.fish_hours()).back_to) * day
	var starts: float = BigToss.numbers().home[QA.arg("boat", "leudo")]
	Growth.speed = "slow"
	# (another boat's turn makes it later: look for the moment it is there)
	Coin.clock = home - 20.0
	for i in 3000:
		await m.get_tree().process_frame
		var b: Node3D = node.call()
		if b != null and b.get_node_or_null("MooringLine") != null and b.get_node("MooringLine").visible and Vector2(b.position.x, b.position.z).distance_to(pick[1].at) < 0.05:
			home = Coin.clock
			break
	if str(pick[0]).begins_with("fish:"):                      # (Y2: her rope is shown a third of the way through her crew's rest)
		home -= 3.3
	print("Big toss day: %s is home at %.2f s of the day" % [pick[0], home])
	for q in QA.arg("looks").split(","):
		var p := q.split(":")
		var c := float(p[2])
		Growth.speed = "slow"
		if q == QA.arg("looks").split(",")[0]:
			Coin.clock = home - starts + minf(c, 2.0) - 4.0
		while Coin.clock < home - starts + c:
			await m.get_tree().process_frame
		Growth.speed = "paused"
		var V: Array = VIEWS[p[1]]
		var sd := 1.0 if (Transform3D(Basis(Vector3.UP, float(pick[1].yaw)), Vector3.ZERO).affine_inverse() * Vector3(pick[1].foot.x - pick[1].at.x, 0, pick[1].foot.y - pick[1].at.y)).x > 0.0 else -1.0
		var P: Array = BigToss.numbers()[QA.arg("boat", "leudo")].stands
		var at := Transform3D(Basis(Vector3.UP, float(pick[1].yaw)), Vector3(pick[1].at.x, 0, pick[1].at.y)) * Vector3(sd * 2.4, 1.5, float(P[2]) - (0.0 if p[1] == "near" else 3.0))
		QA.look(m, at, rad_to_deg(float(pick[1].yaw)) + float(V[0]) * sd, -float(V[1]), V[2])
		await m.get_tree().process_frame
		var b2: Node3D = node.call()
		print("Big toss day: picture %s, second %.2f, toss %s" % [p[0], Coin.clock - home + starts, _toss(b2) != null and _toss(b2)._does == 1])
		m.get_viewport().disable_3d = false
		await QA.snap(m, "%s/%s.png" % [QA.arg("out"), p[0]], 3)
		m.get_viewport().disable_3d = true
