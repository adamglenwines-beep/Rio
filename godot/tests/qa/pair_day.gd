extends RefCounted
## PAIR1 (29 Dec 2026): a whole day of a saved town: do two people ever walk or stand in one another as a pair? Read from where they are really drawn, picture by picture: the carriers, the
## shoppers, the ways back, those with a rod, the trips of the day, and the man and child of every boat on a beach or a ramp.
##   godot --headless --fixed-fps 10 --path godot -- --play --plotdraw --askplots --qasave=late --qa=res://tests/qa/pair_day.gd [--near=0.35] [--for=1.0]
## As a pair = nearer than `near` metres for longer than `for` seconds, both the same way or both standing. Two who only meet or pass are through one another in a blink, and are not counted.
## Fault: the two are of one house (its boat's man and child, a grown-up and its child). Two of different houses on one line are counted apart: OTHERS.
const QA := preload("res://tests/qa/qa.gd")
var m
var f: PlotField
var near := 0.35
var pairs := {}                        # "a|b" -> [since when, the nearest, where, last seen, the way they go]
var bad := {}                          # "a|b" -> [how often, seconds, the nearest, when and where the longest was, its seconds]
var gap := {}                          # what one of the two of a boat is to the other: "house" -> the nearest


func run(m_) -> void:
	m = m_
	f = m.field
	for i in 10:
		await m.get_tree().process_frame
	m.get_viewport().disable_3d = true
	MoversView.on = true
	f.live_view.cfg["off_every"] = 1                           # (everybody, wherever the camera looks, and exactly where he is in each picture)
	f.movers._off_m = 1e9
	f.movers._dots = 0.0
	near = float(QA.arg("near", "0.35"))
	Growth.speed = QA.arg("qaspeed", "slow")
	var day := FishingDay.day_s()
	Coin.clock = day * float(QA.arg("from", "0.85"))
	var start := Records.today
	var frames := 0
	var most := 0
	while frames < int(QA.arg("frames", "60000")) and (Records.today <= start or Records.today == start + 1 and Coin.clock < day * float(QA.arg("to", "0.86"))):
		await m.get_tree().process_frame
		frames += 1
		var all := _drawn()
		most = maxi(most, all.size())
		_look(all, Coin.clock)
		if QA.has("list") and frames % 5 == 0:                  # (who is near whom: for looking into one place)
			for i in all.size():
				for j in i:
					var far: float = (all[i][1] as Vector2).distance_to(all[j][1])
					if far < 1.3:
						print("Pair day at %.2f: %s %s and %s %s: %.2f m, still %s %s" % [f.live_hour(), all[i][0], all[i][1], all[j][0], all[j][1], far, all[i][3], all[j][3]])
	for k in pairs:
		_over(k)
	var one := 0
	var other := 0
	var s1 := 0.0
	var s2 := 0.0
	var L := bad.keys()
	L.sort_custom(func(a, b): return bad[a][1] > bad[b][1])
	for k: String in L:
		var b: Array = bad[k]
		var same := _house(k.get_slice("|", 0)) == _house(k.get_slice("|", 1))
		if same:
			one += b[0]
			s1 += b[1]
		else:
			other += b[0]
			s2 += b[1]
		if same or QA.has("all"):
			print("Pair day %s: %s: %d times, %.1f s, nearest %.2f m; longest %.1f s at %s" % ["FAULT" if same else "OTHERS", k, b[0], b[1], b[2], b[4], b[3]])
	print("Pair day: %d faults, %.0f s in one another; others: %d, %.0f s; %d pictures, at most %d people" % [one, s1, other, s2, frames, most])
	m.get_tree().quit(0 if one == 0 else 1)


## The house a name belongs to.
static func _house(id: String) -> String:
	if id.begins_with("trip:"):
		return id.get_slice(":", 1)
	if id.begins_with("porter") or id.begins_with("dock") or id.begins_with("mason"):
		return id
	return id.substr(id.find(":") + 1).get_slice("#", 0).get_slice("/", 0)


## Everybody who is drawn: [name, where, which way, still].
func _drawn() -> Array:
	var out := []
	var M: MoversView = f.movers
	var V = f.live_view
	for R in V._out_quick:
		if R.has("quick") and R.quick.folk and not R.quick.hidden and Coin.clock > 0.0:
			var w: Walker = R.quick
			if M.guests_quick.has(w):
				out.append([str(R.g.carrier), Vector2(w.where.origin.x, w.where.origin.z), w.dir, w.still, w.y])
	for g in M.guests:
		if not str(g.kind) in ["people", "child"]:
			continue
		var w: Dictionary = g.w
		var by := float(g.aside)
		if w.has("room"):
			var room: PackedFloat32Array = w.room[1 if bool(w.back) else 0]
			by = minf(by, lerpf(room[int(w.i) - 1], room[int(w.i)], float(w.u)))
			if by < 0.0:
				room = w.room[0 if bool(w.back) else 1]
				by = maxf(by, -lerpf(room[int(w.i) - 1], room[int(w.i)], float(w.u)))
		out.append([str(g.get("id", "?")), (w.at as Vector2) + Vector2(-w.dir.y, w.dir.x) * by, w.dir, bool(w.still), float(w.y)])
	if MoversView.on and M._on_trips.size() == M.trips.size():
		for i in M.trips.size():
			var t: Dictionary = M.trips[i]
			if t.kind == "people" and Coin.clock >= float(t.start) and Coin.clock <= float(t.end):
				var w: Walker = M._on_trips[i]
				if not w.hidden:
					out.append(["trip:%s:%d" % [str((t.path[0] as Vector2).round()), i], Vector2(w.where.origin.x, w.where.origin.z), w.dir, w.still, w.y])
	for b: Node3D in f.boats_node.get_children():
		if b.has_meta("haul") and not b.is_queued_for_deletion():
			var H: BeachHaulShow = b.get_meta("haul")
			for who in H._who:
				var mi: MeshInstance3D = H._who[who]
				var g = mi.get_instance_shader_parameter("goes")
				if mi.visible and not H.walking.has(who) and g is Vector2 and g.x > 0.0:   # (on foot; how they stand at the boat is haul_day.gd's)
					var d := Vector2(mi.transform.basis.z.x, mi.transform.basis.z.z).normalized()
					out.append(["%s:%s" % ["boat man" if who == "man" else "boat child", str(b.get_meta("house", ""))], Vector2(mi.position.x, mi.position.z), d, false, mi.position.y])
	return out


func _look(all: Array, now: float) -> void:
	var grid := {}
	all = all.filter(func(e): return not _indoors(e[1]))      # (at the start of their way they stand in the middle of their own house: nobody sees them there)
	for e in all:
		(grid.get_or_add(Vector2i((e[1] as Vector2).floor()), []) as Array).append(e)
	for e in all:
		var c := Vector2i((e[1] as Vector2).floor())
		for x in [-1, 0, 1]:
			for z in [-1, 0, 1]:
				for o in grid.get(c + Vector2i(x, z), []):
					if str(o[0]) <= str(e[0]):
						continue
					var d: float = (o[1] as Vector2).distance_to(e[1])
					if d >= near or absf(float(o[4]) - float(e[4])) > 1.0 or not (o[3] and e[3] or (o[2] as Vector2).dot(e[2]) > 0.6):
						continue
					var k := "%s|%s" % [e[0], o[0]]
					var p: Array = pairs.get_or_add(k, [now, d, e[1], now])
					if d < p[1]:
						p[1] = d
						p[2] = e[1]
					p[3] = now
	for k in pairs.keys():
		if now - float(pairs[k][3]) > 0.5 or now < float(pairs[k][3]):
			_over(k)
			pairs.erase(k)


var _houses := {}                      # 8 m squares -> outlines
func _indoors(p: Vector2) -> bool:
	if _houses.is_empty():
		for h in f.plots.houses:
			var poly := PackedVector2Array(h.poly)
			var box := Rect2(poly[0], Vector2.ZERO)
			for q in poly:
				box = box.expand(q)
			for x in range(floori(box.position.x / 8.0), floori(box.end.x / 8.0) + 1):
				for z in range(floori(box.position.y / 8.0), floori(box.end.y / 8.0) + 1):
					(_houses.get_or_add(Vector2i(x, z), []) as Array).append(poly)
	return (_houses.get(Vector2i((p / 8.0).floor()), []) as Array).any(func(poly): return Geometry2D.is_point_in_polygon(p, poly))


func _over(k: String) -> void:
	var p: Array = pairs[k]
	var s: float = float(p[3]) - float(p[0])
	if s < float(QA.arg("for", "1.0")):
		return
	var b: Array = bad.get_or_add(k, [0, 0.0, 99.0, "", 0.0])
	b[0] += 1
	b[1] += s
	b[2] = minf(b[2], p[1])
	if s > b[4]:
		b[4] = s
		b[3] = "%.1f s (hour %.2f), %s" % [p[0], NewTime.hour_at(p[0]), str((p[2] as Vector2).snapped(Vector2.ONE * 0.1))]
