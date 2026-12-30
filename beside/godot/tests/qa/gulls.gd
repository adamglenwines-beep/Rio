extends RefCounted
## GULL1: the gulls in a saved town. Every number is looked at in the town as it is drawn.
##   --check    without a window (--headless --fixed-fps 30): through the day, at 1x, 5x, 10x and in a pause: who has gulls and does it have fish aboard, is any gull in a house, a hill, a boat, how well those that sit stand
##   --cost     what they cost a picture at each place, drawn and not (without and with taking turns: lines "GullCost")
##   --gullpics=DIR pictures: a boat with its gulls from far and near, the pier, the wall, the ridge, then a film sheet's pictures
##   godot ... -- --play --plotdraw --askplots --qasave=late --qa=res://tests/qa/gulls.gd --check
const QA := preload("res://tests/qa/qa.gd")
const Roofs := preload("res://scripts/one_day_roofs.gd")
var m
var f
var G
var _on := ""


func run(main) -> void:
	m = main
	f = m.field
	Play.ready()
	Play.cfg["autosave"] = false
	if QA.has("check") or QA.has("cost"):
		m.get_viewport().disable_3d = QA.has("check")
	for i in 40:
		await m.get_tree().process_frame
	G = m.find_children("Gulls", "Node3D", true, false)
	G = G[0] if not G.is_empty() else null
	if QA.arg("wall") != "":                                      # a breakwall and a pier for the picture, where the town has none
		var w := QA.arg("wall").split(",")
		var pts := []
		for i in range(0, w.size(), 2):
			pts.append(Vector2(float(w[i]), float(w[i + 1])))
		f.services.append({"kind": "breakwall", "at": pts[0], "y": 0.0, "pts": pts, "side": f.wall_side(PackedVector2Array(pts)), "town": int(f.services[0].get("town", 0)), "level": 1})
		f.services_changed()
	Growth.speed = "slow"
	if QA.has("check"):
		await _check()
	elif QA.has("cost"):
		await _cost()
	else:
		await _pictures()
	m.get_tree().quit()


func hour_to(h: float) -> void:
	Coin.clock = NewTime.real_at(h)


## The nearest boat to the first town that has fish aboard now.
func boat():
	for k in G._flock:
		if G._flock[k].has("node"):
			return G._flock[k].node
	return null


## The one farthest out, for a picture over open water.
func far_boat():
	var best = null
	for k in G._flock:
		var n = G._flock[k].get("node")
		if n != null and is_instance_valid(n) and (best == null or n.position.distance_to(Vector3(78, 0, -70)) > best.position.distance_to(Vector3(78, 0, -70))):
			best = n
	return best


func _check() -> void:
	var R = Roofs.new(f)
	var bad := {"house": 0, "ground": 0, "boat": 0, "night": 0, "nofish": 0, "jump": 0}
	var looked := 0
	var was := {}
	QA.look(m, Vector3(80, 0, -85), 20.0, -40.0, 90.0)
	var hours := 0
	var most := 0
	var said := -1
	var where := ""
	var in_boat := {}
	var in_house := {}
	var went := ""
	for speed in ["slow", "fast", "fastest"]:
		if speed == "slow":
			hour_to(7.05)
		Growth.speed = speed
		var last := -1.0
		var over := false                                          # through the night into the next day, which has fish again
		var day_us := 0.0
		var worst := 0.0
		var n := 0
		while n < 20000:
			var b = boat()
			if b != null and n % 90 == 0:
				QA.look(m, Vector3(b.position.x, 0, b.position.z), 20.0, -40.0, 90.0)
			await m.get_tree().process_frame
			n += 1
			var hour: float = f.live_hour()
			if speed == "slow" and hour > 12.5 or over and hour > 22.0 and hour < 24.0:
				break
			over = over or hour < last
			last = hour
			day_us += G.us
			if int(hour) != said:
				said = int(hour)
				var modes := {}
				for q in G.rules.birds:
					modes[q.mode] = int(modes.get(q.mode, 0)) + 1
				print("Gulls: %s %5.2f  boats %s  %s  perches %d  %.0f us  R %d" % [speed, hour, G._flock.values().map(func(e): return "%s:%d fish %s" % [e.kind, e.n, e.get("fish", "-")]), modes, G.rules.perches.size(), G.us, G.rules.pushed])
			most = maxi(most, G.rules.birds.size())
			for q in G.rules.birds:
				if q.fade <= 0.05:
					was.erase(q)
					continue
				looked += 1
				if hour > 19.5 and hour < 29.5:
					bad.night += 1
				if was.has(q) and (q.pos - was[q]).length() > 0.8 * (1.0 if speed == "slow" else 4.0):
					bad.jump += 1
					went = "%s %s -> %s %s" % [q.mode, was[q], q.pos, speed]
				was[q] = q.pos
				var h: Vector3 = G.rules._held(q.pos, -0.2)
				if h != Vector3.ZERO and not q.mode in ["sit", "land", "rise"]:
					bad.boat += 1
					var who := "%s sits %s " % [q.mode, q.sits]
					for so in G.rules.solids:
						if G.rules._held(q.pos, -0.2, [so]) != Vector3.ZERO:
							who += "%s free %.0f" % [so.kind, so.free]
					in_boat[who] = [int((in_boat.get(who, [0, 0.0]) as Array)[0]) + 1, maxf(float((in_boat.get(who, [0, 0.0]) as Array)[1]), h.length())]
				if n % 5 == 0:
					if q.pos.y < PlotField.height(q.pos.x, q.pos.z) + 0.15 * float(Gulls.cfg.size):
						bad.ground += 1
						where = "%s %s" % [q.mode, q.pos]
					var top: float = R._at(q.pos.x, q.pos.z).y
					if is_finite(top) and q.pos.y < top - (1.8 if q.mode in ["sit", "land", "rise"] else 0.0):
						bad.house += 1
						var who := "%s sits %s at %d %d" % [q.mode, q.sits, roundi(q.pos.x / 8.0) * 8, roundi(q.pos.z / 8.0) * 8]
						in_house[who] = [int((in_house.get(who, [0, 0.0]) as Array)[0]) + 1, maxf(float((in_house.get(who, [0, 0.0]) as Array)[1]), top - q.pos.y)]
						where = "%s %s top %.1f" % [q.mode, q.pos, top]
		print("Gulls: %s: %d pictures, on average %.0f us" % [speed, n, day_us / n])
	print("Gulls: looked at %d, at most %d at once, wrong: %s %s %s" % [looked, most, bad, where, went])
	print("Gulls: in boats (how often, how deep): ", in_boat)
	print("Gulls: in houses (how often, how deep): ", in_house)
	# those that sit: is there something right under their feet?
	hour_to(12.0)
	Growth.speed = "slow"
	QA.look(m, Vector3(80, 0, -85), 20.0, -40.0, 60.0)
	for i in 1500:
		await m.get_tree().process_frame
	RoofTiles.pump(-1.0)
	for i in 60:
		await m.get_tree().process_frame
	for q in G.rules.birds:
		if q.sits and q.mode == "sit":
			print("Gulls: sits ", q.home, " at ", q.pos, " mode ", q.mode, " over what is drawn there: %.3f (%s)" % [_under(q.pos - Vector3(0, Gulls.foot(), 0)), _on])
	Growth.speed = "paused"
	for i in 40:
		await m.get_tree().process_frame
	var before: Array = G.rules.birds.map(func(q): return q.pos)
	for i in 60:
		await m.get_tree().process_frame
	print("Gulls: a pause: ", "still" if before == G.rules.birds.map(func(q): return q.pos) else "THEY MOVE")
	# a house where one sits is made higher: is it up?
	Growth.speed = "slow"
	for k in G.rules.perches:
		var P: Dictionary = G.rules.perches[k]
		if P.has("house"):
			P.house.visible = false
			for i in 4:
				await m.get_tree().process_frame
			print("Gulls: its house has gone: ", G.rules.birds.filter(func(q): return q.home == k).map(func(q): return q.mode))
			P.house.visible = true
			break
	QA.look(m, Vector3(80, 0, -85), 20.0, -60.0, 420.0)
	for i in 5:
		await m.get_tree().process_frame
	print("Gulls: from far up: ", G.rules.birds.size(), " gulls")


## How far the highest thing drawn at this spot is under these feet.
func _under(p: Vector3) -> float:
	var best := INF
	for n in m.find_children("*", "MeshInstance3D", true, false):
		if n.mesh == null or not n.is_visible_in_tree():
			continue
		var box: AABB = n.global_transform * n.get_aabb()
		if box.size.x > 80.0 or not box.grow(0.3).has_point(p):
			continue
		var T: TriangleMesh = n.mesh.generate_triangle_mesh()
		if T == null:
			continue
		for d in [Vector2.ZERO, Vector2(0.03, 0), Vector2(-0.03, 0), Vector2(0, 0.03), Vector2(0, -0.03)]:
			var inv: Transform3D = n.global_transform.affine_inverse()
			var hit: Dictionary = T.intersect_ray(inv * (p + Vector3(d.x, 0.3, d.y)), (inv.basis * Vector3.DOWN).normalized())
			if not hit.is_empty():
				var d2: float = p.y - (n.global_transform * (hit.position as Vector3)).y
				if d2 < best:
					best = d2
					_on = "%s of %s" % [n.name, n.get_parent().name]
	return best


func _cost() -> void:
	var W: Window = m.get_window()
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	RenderingServer.viewport_set_measure_render_time(W.get_viewport_rid(), true)
	for v in [["harbour", Vector3(80, 0, -85), 70.0], ["high", Vector3(80, 0, -85), 160.0]]:
		hour_to(9.0)
		QA.look(m, v[1], 20.0, -40.0, v[2])
		await _wait(200)
		for i in 10:
			await m.get_tree().process_frame
		var sums := {false: [], true: []}
		for turn in 12:                                            # without and with them, taking turns in the same view
			var with := turn % 2 == 1
			Gulls.cfg["on"] = with
			if not with:
				G.clear()
			hour_to(9.0)
			var first := Time.get_ticks_usec()
			await m.get_tree().process_frame
			first = Time.get_ticks_usec() - first
			for i in 3:
				await m.get_tree().process_frame
			var t := Time.get_ticks_usec()
			var gpu := 0.0
			for i in 15:
				await m.get_tree().process_frame
				gpu += RenderingServer.viewport_get_measured_render_time_gpu(W.get_viewport_rid())
			var ms := (Time.get_ticks_usec() - t) / 15000.0
			sums[with].append(ms)
			print("GullCost %s %s: %.2f ms a picture, card %.2f ms, gulls %d, own %.0f us, the first picture %.1f ms, draw calls %d" % [v[0], "with" if with else "without", ms, gpu / 15.0, G.rules.birds.size(), G.us, first / 1000.0, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)])
		for w in sums:
			sums[w].sort()
		print("GullCost %s: the middle one of six: without %.2f, with %.2f ms" % [v[0], sums[false][3], sums[true][3]])


func _wait(n: int) -> void:
	var vp: Viewport = m.get_viewport()
	vp.disable_3d = true
	for i in n:
		await m.get_tree().process_frame
	vp.disable_3d = false


## Until some gull does this (or so many pictures have gone by).
func _until(want: Callable, n := 1500):
	m.get_viewport().disable_3d = true
	for i in n:
		await m.get_tree().process_frame
		for q in G.rules.birds:
			if q.fade >= 1.0 and want.call(q):
				m.get_viewport().disable_3d = false
				return q
	m.get_viewport().disable_3d = false
	return null


func _snap(name: String) -> void:
	RoofTiles.pump(-1.0)
	for i in 2:
		await m.get_tree().process_frame
	await RenderingServer.frame_post_draw
	m.get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [QA.arg("gullpics"), name], 0.93)
	print("Gulls: picture ", name)


func _pictures() -> void:
	DirAccess.make_dir_recursive_absolute(QA.arg("gullpics"))
	QA.prep(m, 10.0)
	QA.look(m, Vector3(78, 1, -86), 25.0, -38.0, 100.0)
	hour_to(9.0)
	for i in 20:
		await m.get_tree().process_frame
	var b = null
	for i in 40:
		await _wait(15)
		b = boat()
		if b != null and G.rules.birds.filter(func(q): return not q.sits and q.fade >= 1.0).size() >= 3:
			break
	# his usual height
	QA.look(m, Vector3(78, 1, -86), 25.0, -38.0, 100.0)
	await _wait(120)
	await QA.snap(m, "%s/town.jpg" % QA.arg("gullpics"))
	b = far_boat()
	if b != null:
		var at: Vector3 = b.position
		QA.look(m, at, 25.0, -36.0, 70.0)
		await _wait(60)
		await _snap("boat70")
		G.set_process(false)                                      # the same without them
		G.mi.visible = false
		await _snap("boat70_before")
		G.mi.visible = true
		G.set_process(true)
		QA.look(m, at + Vector3(0, 2, 0), 25.0, -24.0, 32.0)
		await _wait(20)
		for i in 12:                                                # the film sheet: four pictures a second
			b = far_boat() if not is_instance_valid(b) else b
			QA.look(m, b.position + Vector3(0, 3, 0), 25.0, -24.0, 32.0)
			await _wait(5)
			await _snap("film%02d" % i)
	for want in ["hang", "touch"]:
		hour_to(8.6)
		await _wait(200)
		var q = await _until(func(x): return x.mode == want and (want != "hang" or x.vel.length() < 0.8 and x.amp < 0.1))
		if q != null:
			var h: Vector3 = q.pos
			QA.look(m, h, 60.0, -8.0, 9.0)
			await _snap(want)
	hour_to(11.5)
	var kinds := {}
	for k in G.rules.perches:
		var P: Dictionary = G.rules.perches[k]
		var kind := "roof" if P.has("house") else ("pier" if absf(P.at.y - 2.3) < 0.1 else "wall")
		if kinds.get(kind, 0) >= 2:
			continue
		kinds[kind] = int(kinds.get(kind, 0)) + 1
		var q = await _until(func(x): return x.mode == "sit" and x.home == k and x.fold >= 1.0, 900)
		if q == null:
			continue
		QA.look(m, q.pos, rad_to_deg(q.yaw) + 70.0, -14.0, 5.0)
		await _snap("sit_%s%d" % [kind, kinds[kind]])
		QA.look(m, q.pos, rad_to_deg(q.yaw) + 70.0, -30.0, 28.0)
		await _snap("sit_%s%d_far" % [kind, kinds[kind]])
