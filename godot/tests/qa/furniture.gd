extends RefCounted
## O16, first part (28 Dec 2026): what the furniture maker's goods look like, though nobody makes any yet. On a saved town (--qasave=late), by day:
## two men and a woman with one, two and three pieces, and a cart behind them, walk along an open stretch of lane; crates of it stand at a store
## house and on a pier or quay; and a few houses wear the function's colour (they stand in for its makers).
##   --shot=<file without .jpg> [--good=pottery: the same picture with another good] [--find: only say where] [--hour=10.5]
const QA := preload("res://tests/qa/qa.gd")

var f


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
	var good := QA.arg("good", "furniture")
	var way := _stretch()
	print("Furniture: lane at ", way.get("mid"), " houses near ", way.get("near"), " room ", way.get("room"))
	var stores := []
	for sv in f.services:
		if str(sv.kind) in ["store_house", "pier", "quay", "dock"]:
			stores.append(sv)
			print("Furniture: ", sv.kind, " ", sv.at, " ", sv.keys())
	if QA.has("find"):
		m.get_tree().quit()
		return
	MoversView.on = false
	Growth.speed = "paused"
	f.set_process(false)
	f.live_view.set_process(false)
	# the colour: the bakers' houses stand in for the makers'
	Trades.cfg.colours["baker"] = Trades.cfg.colours.furniture_maker
	var near: Array = f.plots.houses.filter(func(h): return h.kind != "annex")
	near.sort_custom(func(a, b): return (a.m as Vector2).distance_to(way.mid) < (b.m as Vector2).distance_to(way.mid))
	for i in range(0, mini(7, near.size()), 3):
		near[i].use = "baker"
		near[i]["level"] = maxi(2, int(near[i].get("level", 1)))
	f._sync_houses()
	QA.prep(m, float(QA.arg("hour", "10.5")))
	# who walks there
	var L := []
	for e in [[7.4, "people", "man", 1, 0.12], [6.0, "people", "woman", 1, 0.55], [4.6, "people", "man", 2, 0.3], [3.2, "people", "man", 3, 0.8], [-1.2, "cart", "", 30, 0.3]]:
		var w := Movers.where(way.t, float(way.t.start) + (float(way.s) + float(e[0])) / float(way.t.speed))
		w.still = false
		w.walked = 0.0
		L.append({"kind": e[1], "who": e[2], "tall": 1.0, "aside": 0.35 if e[2] == "woman" else 0.0, "step": e[4], "look": Color(0.13 + 0.21 * L.size(), 0.35 + 0.17 * L.size(), 0.3, 0.0), "good": good, "n": e[3], "w": w})
	f.movers.guests = L
	f.movers.hands.wait = true
	var c: Dictionary = L[2].w
	var at := Vector3(c.at.x, float(c.y) + 0.85, c.at.y)
	var yaw := rad_to_deg(atan2(-c.dir.y, c.dir.x))
	var k := 0
	for v in [[yaw + 25.0, -15.0, 8.0], [yaw + 205.0, -20.0, 9.0], [yaw + 40.0, -32.0, 26.0]]:
		var y := _free(at, v[0], v[2])
		QA.look(m, at, y, v[1], v[2], 40.0)
		await _shot(m, "street%d" % k)
		k += 1
	m.get_tree().quit()


func _shot(m, name: String) -> void:
	m.get_viewport().disable_3d = false
	var im: Image = await QA.snap(m, "")
	im.save_jpg("%s-%s.jpg" % [QA.arg("shot", "/tmp/furniture"), name], 0.92)
	print("Furniture: picture ", name, "; carried ", f.movers.hands.seen, ", in carts ", f.movers.loads.seen)


## The most open and level 12 m of a way that people walk today, with houses beside it.
func _stretch() -> Dictionary:
	var best := {}
	var most := -INF
	for t in f.movers.trips:
		if float(t.len) < 16.0 or not t.has("ys"):
			continue
		var s := 2.0
		while s < float(t.len) - 11.0:
			var room := 9.0
			var ys := []
			var a: Dictionary = {}
			var b: Dictionary = {}
			for d in range(0, 11, 2):
				var w := Movers.where(t, float(t.start) + (s + d - 1.5) / float(t.speed))
				if d == 0:
					a = w
				b = w
				ys.append(float(w.y))
				room = minf(room, float((t.room[0] as PackedFloat32Array)[int(w.i)]))
			var straight: float = (a.at as Vector2).distance_to(b.at) / 10.0
			var mid: Vector2 = ((a.at as Vector2) + (b.at as Vector2)) * 0.5
			var n: int = f.plots.houses.filter(func(h): return (h.m as Vector2).distance_to(mid) < 13.0).size()
			var worth := straight * 10.0 + minf(room, 1.5) * 2.0 - absf(ys.max() - ys.min()) * 4.0 + mini(n, 6) * 0.5
			if worth > most:
				most = worth
				best = {"t": t, "s": s - 1.5, "mid": mid, "near": n, "room": room}
			s += 4.0
	return best


## The nearest way to look from which no house stands between.
func _free(at: Vector3, yaw: float, dist: float) -> float:
	for by: float in [0.0, 15.0, -15.0, 30.0, -30.0, 45.0, -45.0, 180.0, 160.0, 200.0]:
		var y := deg_to_rad(yaw + by)
		var eye := Vector2(at.x + sin(y) * dist, at.z + cos(y) * dist)
		if not f.plots.houses.any(func(h):
			var poly := PackedVector2Array(h.poly)
			return range(poly.size()).any(func(i): return Geometry2D.segment_intersects_segment(Vector2(at.x, at.z), eye, poly[i], poly[(i + 1) % poly.size()]) != null)):
			return yaw + by
	return yaw
