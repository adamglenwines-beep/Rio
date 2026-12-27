extends RefCounted
## O16, first part (28 Dec 2026): what the furniture maker's goods look like, though nobody makes any yet. On a saved town (--qasave=late), by day:
## three men and a woman with one, two and three pieces, and a cart behind them, walk along an open stretch of lane; crates of it stand beside it, at a
## store house, on a pier and on a tartana's deck; and a few houses wear the function's colour (they stand in for its makers).
##   --shot=<file without .jpg> [--good=pottery: the same picture with another good] [--hour=10.5]
const QA := preload("res://tests/qa/qa.gd")

## [metres along the lane, kind, who, how many, moment of the step]
const WALKERS := [[7.6, "people", "man", 1, 0.12], [6.1, "people", "woman", 1, 0.55], [4.6, "people", "man", 2, 0.3], [3.1, "people", "man", 3, 0.8], [-1.0, "cart", "", 30, 0.3]]

var f
var sun := Vector2.RIGHT               # on the map, towards the sun


func run(m) -> void:
	f = m.field
	Play.ready()
	Play.cfg["autosave"] = false
	m.get_viewport().disable_3d = true
	MoversView.on = true
	f.movers.dirty = true
	for i in 600:
		await m.get_tree().process_frame
		if not f.movers.dirty and not f.movers._building:
			break
	QA.prep(m, float(QA.arg("hour", "10.5")))
	sun = Vector2(m.sun.global_basis.z.x, m.sun.global_basis.z.z).normalized()
	var good := QA.arg("good", "furniture")
	var way := _stretch()
	print("Furniture: lane at ", way.mid, ", houses near ", way.near, ", room ", way.room, ", seen from ", way.yaw)
	MoversView.on = false
	Growth.speed = "paused"
	f.set_process(false)
	f.live_view.set_process(false)
	# the colour: the bakers' houses stand in for the makers', beside the trades whose colours come nearest
	Trades.cfg.colours["baker"] = Trades.cfg.colours.furniture_maker
	var near: Array = f.plots.houses.filter(func(h): return h.kind != "annex")
	near.sort_custom(func(a, b): return (a.m as Vector2).distance_to(way.mid) < (b.m as Vector2).distance_to(way.mid))
	for i in mini(12, near.size()):
		near[i].use = ["baker", "clothing_workshop", "olive_press", "winemaker"][i % 4]
		near[i]["level"] = maxi(2, int(near[i].get("level", 1)))
	f._sync_houses()
	# who walks there
	var L := []
	for e in WALKERS:
		var w := Movers.where(way.t, float(way.t.start) + (float(way.s) + float(e[0])) / float(way.t.speed))
		w.still = false
		w.walked = 0.0
		L.append({"kind": e[1], "who": e[2], "tall": 1.0, "aside": 0.0, "step": e[4], "look": Color(0.13 + 0.21 * L.size(), 0.35 + 0.17 * L.size(), 0.3, 0.0), "good": good, "n": e[3], "w": w})
	f.movers.guests = L
	f.movers.hands.wait = true
	var side := Vector2(L[2].w.dir.y, -L[2].w.dir.x)
	if Vector2(sin(deg_to_rad(way.yaw)), cos(deg_to_rad(way.yaw))).dot(side) < 0.0:
		side = -side
	for i in 3:                                               # and some of it packed, at the side of the lane
		var q: Vector2 = way.mid - side * 1.7 + (L[2].w.dir as Vector2) * (i * 0.95 - 3.0)
		PropKit.add(m, "furniture_crate", Vector3(q.x, f.stand_height(q), q.y), float(way.yaw) + 170.0 + i * 13.0)
	var ahead := signf(wrapf(rad_to_deg(atan2(L[2].w.dir.x, L[2].w.dir.y)) - float(way.yaw), -180.0, 180.0)) * 22.0   # (seen a little from the front)
	await _seen(m, "street", Vector3(L[1].w.at.x, float(L[1].w.y) + 0.85, L[1].w.at.y).lerp(Vector3(L[2].w.at.x, float(L[2].w.y) + 0.85, L[2].w.at.y), 0.6), float(way.yaw) + ahead, -12.0, 6.0)
	await _seen(m, "cart", Vector3(L[4].w.at.x, float(L[4].w.y) + 0.9, L[4].w.at.y), float(way.yaw) + ahead * 2.0, -24.0, 7.5)
	await _seen(m, "houses", Vector3(way.mid.x, float(L[2].w.y) + 3.0, way.mid.y), way.yaw, -38.0, 60.0)
	for sv in f.services:                                      # packed: at a store house, on a pier, and on a tartana's deck beside it
		if str(sv.kind) == "store_house" and not bool(sv.get("over_water", false)):
			var to := Vector2.ZERO
			for l in f.plots.lines:
				for p in l.pts:
					if to == Vector2.ZERO or (p as Vector2).distance_to(sv.at) < to.distance_to(sv.at):
						to = p
			var d: Vector2 = (to - (sv.at as Vector2)).normalized()
			var c: Vector2 = sv.at + d * 4.6
			for i in 4:
				var q := c + d.orthogonal() * (i * 0.9 - 1.3) + d * (0.12 * (i % 2))
				PropKit.add(m, "furniture_crate", Vector3(q.x, f.stand_height(q), q.y), rad_to_deg(atan2(d.x, d.y)) + i * 11.0 - 15.0)
			for by in [30.0, -30.0, 55.0, -55.0, 10.0, 80.0, -80.0]:
				var y := rad_to_deg(atan2(d.x, d.y)) + float(by)
				if not _behind(c, c + Vector2(sin(deg_to_rad(y)), cos(deg_to_rad(y))) * 8.0):
					await _seen(m, "store", Vector3(c.x, f.stand_height(c) + 0.7, c.y), y, -24.0, 7.0)
					break
			break
	for sv in f.services:
		if str(sv.kind) == "pier":
			var d: Vector2 = sv.dir
			for i in 3:
				var q: Vector2 = sv.at + d * (i * 0.9 - 0.9)
				PropKit.add(m, "furniture_crate", Vector3(q.x, f.stand_height(q), q.y), rad_to_deg(atan2(d.x, d.y)) + 80.0 + i * 12.0)
			print("Furniture: pier at height ", f.stand_height(sv.at), " / ", f.walk_y(sv.at), " / ", sv.y)
			var b: Vector2 = sv.at + d.orthogonal() * 5.0
			var boat := PropKit.add(m, "tartana", Vector3(b.x, 0.0, b.y), rad_to_deg(atan2(d.x, d.y)), "Afloat")
			f._show_cargo(boat, "tartana", {good: 30})
			await _seen(m, "pier", Vector3(lerpf(sv.at.x, b.x, 0.4), f.stand_height(sv.at) + 0.3, lerpf(sv.at.y, b.y, 0.4)), rad_to_deg(atan2(d.orthogonal().x, d.orthogonal().y)) + 180.0, -34.0, 9.0)
			boat.free()
			break
	m.get_tree().quit()


func _seen(m, name: String, at: Vector3, yaw: float, pitch: float, dist: float) -> void:
	QA.look(m, at, yaw, pitch, dist, 40.0)
	await _shot(m, name)


func _shot(m, name: String) -> void:
	if DisplayServer.get_name() == "headless":                 # (only to see that it runs)
		print("Furniture: would take ", name)
		return
	m.get_viewport().disable_3d = false
	var im: Image = await QA.snap(m, "")
	im.save_jpg("%s-%s.jpg" % [QA.arg("shot", "/tmp/furniture"), name], 0.92)
	print("Furniture: picture ", name, "; carried ", f.movers.hands.seen, ", in carts ", f.movers.loads.seen)


## The most level and open 12 m of a way that people walk today: houses about, the sun on it, and nothing between it and the camera.
func _stretch() -> Dictionary:
	var all := []
	for t in f.movers.trips:
		if float(t.len) < 16.0 or not t.has("ys"):
			continue
		var s := 2.0
		while s < float(t.len) - 11.0:
			var room := 9.0
			var ys := []
			var ps := []
			for d in range(0, 11, 2):
				var w := Movers.where(t, float(t.start) + (s + d - 1.5) / float(t.speed))
				ps.append(w.at)
				ys.append(float(w.y))
				room = minf(room, float((t.room[0] as PackedFloat32Array)[int(w.i)]))
			var mid: Vector2 = (ps[0] + ps[-1]) * 0.5
			var n: int = f.plots.houses.filter(func(h): return (h.m as Vector2).distance_to(mid) < 16.0).size()
			var worth: float = ps[0].distance_to(ps[-1]) + minf(room, 1.5) * 2.0 - absf(ys.max() - ys.min()) * 4.0 + mini(n, 8) * 0.7
			all.append({"t": t, "s": s - 1.5, "mid": mid, "near": n, "room": room, "worth": worth, "ps": ps})
			s += 4.0
	all.sort_custom(func(a, b): return a.worth > b.worth)
	for a in all.slice(0, 1500):
		if (a.ps as Array).any(func(p): return _behind(p, p + sun * 14.0)):
			continue
		var d: Vector2 = (a.ps[-1] - a.ps[0]).normalized()
		for by in [70.0, -70.0, 50.0, -50.0]:                   # from the side and a little ahead of them
			var y := rad_to_deg(atan2(d.x, d.y)) + float(by)
			var eye: Vector2 = a.mid + Vector2(sin(deg_to_rad(y)), cos(deg_to_rad(y))) * 14.0
			if not (a.ps as Array).any(func(p): return _behind(p, eye)):
				a["yaw"] = y
				return a
	print("Furniture: no open sunny stretch")
	all[0]["yaw"] = 0.0
	return all[0]


## Does a house stand between these two points?
func _behind(a: Vector2, b: Vector2) -> bool:
	for h in f.plots.houses:
		if (h.m as Vector2).distance_to((a + b) * 0.5) > a.distance_to(b) * 0.5 + 12.0:
			continue
		var poly := PackedVector2Array(h.poly)
		if Geometry2D.is_point_in_polygon(b, poly):
			return true
		for i in poly.size():
			if Geometry2D.segment_intersects_segment(a, b, poly[i], poly[(i + 1) % poly.size()]) != null:
				return true
	return false
