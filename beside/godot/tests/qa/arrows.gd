extends RefCounted
## X4: checks, timings, pictures and a film of the goods arrows, on a saved town.
##   godot --headless --path godot -- --play --plotdraw --askplots --qasave=late --qa=res://tests/qa/arrows.gd --facts
const QA := preload("res://tests/qa/qa.gd")
var m
var f: PlotField
var out := ""


func run(m_) -> void:
	m = m_
	f = m.field
	Play.ready()
	Play.cfg["autosave"] = false
	out = QA.arg("out", "/tmp/arrows")
	for i in 6:
		await m.get_tree().process_frame
	if QA.arg("until") != "":
		await _until(float(QA.arg("until")))
	if QA.has("facts"):
		await _facts()
	if QA.has("parts"):
		await _parts()
	if QA.has("numbers"):
		await _numbers()
	if QA.has("probe"):                                          # --probe --good=fish: where its lines begin and end, and how high the ground is around there
		Track.good = ""
		Track.toggle(QA.arg("good", "fish"))
		f.track_view.build()
		for e in f.track_view.last.heads + f.track_view.last.dots:
			var row := ""
			for z in range(-3, 4):
				row += "\n   "
				for x in range(-3, 4):
					var q := (e.at as Vector2) + Vector2(x, z) * 0.6
					row += " %5.2f" % f.walk_y(q)
			print("QA arrows: %s at %s: ground each 0.6 m%s" % ["head" if e.has("tip") else "dot", str(e.at), row])
	if QA.has("detours"):
		await _detours()
	if QA.has("frames"):
		await _frames()
	if QA.has("day"):
		await _day()
	if QA.has("film"):
		await _film()
	if QA.arg("goods") != "":
		await _shots()
	print("QA arrows: done")
	m.get_tree().quit()


## What each good shows in each town, and how long its marks and lines take to make.
func _facts() -> void:
	var V: TrackView = f.track_view
	print("QA arrows: hour %.2f day %d" % [f.live_hour(), Records.today])
	var keys := Records.keys(Towns.ids())
	keys.push_front("food")
	Track.good = ""
	for look in QA.arg("looks", "old,new").split(","):
		StoneRun.set_on("arrows", look == "new")
		Track.good = ""
		Track.version += 1
		await _facts_of(keys, V, look)
	for tid in LiveFish.towns:
		for L in LiveFish.towns[tid].get("plan", {}).get("landings", []):
			print("QA arrows: landing town %s house %s at %s to %s n %s own %d good %s" % [str(tid), L.house, str((L.at as Vector2).round()), L.to, str(L.get("n")), (L.get("own", []) as Array).size(), str(L.get("good", "fish"))])


func _facts_of(keys: Array, V: TrackView, look: String) -> void:
	for key in keys:
		if not Track.can(str(key)):
			continue
		if Track.good != str(key):
			Track.toggle(str(key))
		var ms := []
		for k in 7:
			V._sig = ""
			if look == "new" and not QA.has("kept"):
				V._kept_for = 0                                       # (made anew each time; with --kept as in the game)
			LiveFish.look_ahead(1e6)                                  # (K3: the day ahead is ready; how long that takes: tests/qa/goods_moves.gd)
			var t0 := Time.get_ticks_usec()
			V.build()
			ms.append((Time.get_ticks_usec() - t0) / 1000.0)
			await m.get_tree().process_frame
		var again := ms.slice(1)
		again.sort()
		var by := {}
		for mk in V.last.marks:
			by[int(mk.town)] = int(by.get(int(mk.town), 0)) + 1
		print("QA arrows: %s, %s: %d marks %s, %d lines, %d goods, %d stretches, %d heads, %d dots, first %.1f ms, again %.1f ms (middle of six)" % [look, key, V.last.marks.size(), str(by), V.last.lines.size(), V.last.lines.reduce(func(a, l): return a + int(l.n), 0), (V.last.get("flows", []) as Array).size(), (V.last.get("heads", []) as Array).size(), (V.last.get("dots", []) as Array).size(), ms[0], again[3]])
		if QA.has("list") and str(key) in ["fish", "food", "wine"]:
			for ln in V.last.lines:
				var p: PackedVector2Array = ln.path
				print("QA arrows:   %s %s -> %s n %d %d m in %d points, effort %.0f %s" % ["sea" if ln.get("sea", false) else str(ln.kind), str(p[0].round()), str(p[-1].round()), int(ln.n), Track.length_of(p), p.size(), float(ln.get("effort", 0.0)), str(ln.get("town", ""))])


## Let the game run on to this hour of its day, then stop it there.
func _until(hour: float) -> void:
	m.get_viewport().disable_3d = true
	Growth.speed = "fastest"
	while f.live_hour() < hour:
		await m.get_tree().process_frame
	Growth.speed = "paused"
	for i in 4:
		await m.get_tree().process_frame
	m.get_viewport().disable_3d = false
	print("QA arrows: stopped at hour %.2f" % f.live_hour())


## --goods=fish,food --looks=old,new --hours=10,22 --view=name,x,z,yaw,pitch,dist ...: a picture of each.
func _shots() -> void:
	var views := []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--view="):
			views.append(a.trim_prefix("--view=").split(","))
	for h in QA.arg("hours", "10").split(","):
		if QA.has("bar"):                                         # with the bar, the banner and its key
			m.sun_follows = false
			m._set_time(float(h))
			if QA.has("going"):
				Growth.speed = "slow"
		else:
			QA.prep(m, float(h))
		for look in QA.arg("looks", "new").split(","):
			StoneRun.set_on("arrows", look == "new")
			for key in QA.arg("goods").split(","):
				Track.good = ""
				Track.toggle(key)
				for v in views:
					var at := Vector2(float(v[1]), float(v[2]))
					QA.look(m, Vector3(at.x, maxf(0.0, PlotField.height(at.x, at.y)), at.y), float(v[3]), float(v[4]), float(v[5]))
					var to := "%s/%s-%s-%s-%s.png" % [out, str(v[0]), key, h, look]
					await QA.snap(m, to)
					print("QA arrows: ", to)


## A hundred places for the camera, from the same seed each time: do any two numbers cover each other once they stand still, and how far up are they?
func _numbers() -> void:
	var V: TrackView = f.track_view
	m.get_viewport().disable_3d = true
	for key in ["fish", "food"]:
		Track.good = ""
		Track.toggle(key)
		for i in 40:
			await m.get_tree().process_frame
		var r := RandomNumberGenerator.new()
		r.seed = 4
		for look in ["old", "new"]:
			StoneRun.set_on("arrows", look == "new")
			r.seed = 4
			var bad := 0
			var pairs := 0
			var seen := 0
			var far := 0.0
			var ups := []
			var us := []
			for k in 100:
				var at := Vector2(r.randf_range(55, 105), r.randf_range(-105, -10)) if k % 4 > 0 else Vector2(r.randf_range(515, 560), r.randf_range(95, 140))
				QA.look(m, Vector3(at.x, maxf(0.0, PlotField.height(at.x, at.y)), at.y), r.randf_range(0, 360), r.randf_range(-75, -20), r.randf_range(25, 200))
				StoneRun.set_on("arrows", true)
				for i in 3:
					await m.get_tree().process_frame
				V._spread.ups = {}
				var t0 := Time.get_ticks_usec()
				V._process(0.016)
				us.append(Time.get_ticks_usec() - t0)
				var h := float(m.get_viewport().get_visible_rect().size.y)
				var items: Array = V.numbers_on_screen.filter(func(q): return q.x > 0 and q.y > 0 and q.y < h and q.x < m.get_viewport().get_visible_rect().size.x)
				seen += items.size()
				var c := NumberSpread.covered(items, V._spread.ups if look == "new" else {})
				pairs += c
				bad += 1 if c > 0 else 0
				if look == "new":
					for q in items:
						ups.append(float(V._spread.ups[q.id]) / float(q.h))
						far = maxf(far, ups[-1])
			us.sort()
			ups.sort()
			print("QA arrows: numbers, %s, %s: in 100 places %d numbers seen, %d places where some cover each other, %d pairs; moved up at most %.1f times their height, half of them %.2f, nine in ten %.2f; %d microseconds (middle), %d at most" % [look, key, seen, bad, pairs, far, ups[ups.size() / 2] if ups else 0.0, ups[ups.size() * 9 / 10] if ups else 0.0, us[50], us[-1]])
	m.get_viewport().disable_3d = false


## Where the time of one making goes.
func _parts() -> void:
	var V: TrackView = f.track_view
	var C: Dictionary = Track.cfg
	for key in ["fish", "food"]:
		Track.good = ""
		Track.toggle(key)
		V.build()
		await m.get_tree().process_frame
		var by := {}
		for r in 9:
			var t := Time.get_ticks_usec()
			var at := [t]
			var say := func(what: String) -> void:
				(by.get_or_add(what, []) as Array).append(Time.get_ticks_usec() - at[0])
				at[0] = Time.get_ticks_usec()
			for tid in Towns.ids():
				for g in Track.shown():
					Track.marks(f.track_facts(tid, str(g)))
			say.call("1 facts")
			t = Time.get_ticks_usec()
			for ln in V.last.lines:
				V._effort(ln)
			say.call("2 effort")
			t = Time.get_ticks_usec()
			var ends := V._in_use_roots()
			say.call("3 which buildings")
			t = Time.get_ticks_usec()
			var trips := []
			for ln in V.last.lines:
				trips.append({"path": V._seen_part(ln, C), "n": int(ln.n), "effort": 1.0, "line": ln})
			say.call("4 seen part")
			t = Time.get_ticks_usec()
			var N := Track.net(trips, C.clear.net)
			say.call("5 net")
			if QA.has("same"):
				print("QA arrows: same? %s: points %d, ways %d: %s" % [key, N.at.size(), hash(trips.map(func(q): return q.path)), str(trips.map(func(q): return hash(q.path) % 1000))])
			t = Time.get_ticks_usec()
			var G := {"solid": TrackView._Paint.new(), "behind": TrackView._Paint.new(), "marks": TrackView._Paint.new()}
			V._draw_net(N, trips, false, C.clear, C.colours, G)
			say.call("6 draw")
			t = Time.get_ticks_usec()
			for q in N.at:
				f.walk_y(q)
			say.call("7 of which heights (%d points)" % N.at.size())
			t = Time.get_ticks_usec()
			for e in ends:
				for x in V._white_line(e):
					x.queue_free()
			say.call("8 white lines (%d)" % ends.size())
			await m.get_tree().process_frame
		for k in by:
			(by[k] as Array).sort()
			print("QA arrows: parts, %s: %s %.2f ms" % [key, k, by[k][by[k].size() / 2] / 1000.0])


## A day of the live numbers at 5x: how many there are at each hour, and how they behave while the camera stands over the piazza.
func _day() -> void:
	m.get_viewport().disable_3d = true
	var V: TrackView = f.track_view
	Track.good = ""
	Track.toggle(QA.arg("good", "fish"))
	var v := QA.arg("view", "p,76,-66,200,-45,60").split(",")
	QA.look(m, Vector3(float(v[1]), 6.0, float(v[2])), float(v[3]), float(v[4]), float(v[5]))
	Growth.speed = QA.arg("speed", "fast")
	var had := {}
	var said := -1
	var most := 0
	var jump := 0.0
	var pairs := 0
	var frames := 0
	var bare := 0                                                # the pairs there would be if no number were moved up
	var all := [0, 0, 0]
	while f.live_hour() < float(QA.arg("to", "20")):
		await m.get_tree().process_frame
		frames += 1
		var on: Array = V.numbers_on_screen.filter(func(q): return q.x > 0 and q.y > 0 and q.x < 1600 and q.y < 900)
		most = maxi(most, on.filter(func(q): return not " " in str(q.id)).size())
		var c := NumberSpread.covered(on, V._spread.ups)
		var w := NumberSpread.covered(on, {})
		pairs += c
		bare += w
		all = [all[0] + 1, all[1] + c, all[2] + w]
		for q in on:
			if had.has(q.id):
				jump = maxf(jump, absf(float(V._spread.ups[q.id]) - float(had[q.id])))
		had = V._spread.ups.duplicate()
		var h := int(f.live_hour() * 4.0)
		if h != said:
			said = h
			print("QA arrows: hour %.2f: at most %d moving numbers and %d in all on the screen, covering pairs %d (%d if none were moved) in %d pictures, furthest a number moved in one %.1f px" % [f.live_hour(), most, on.size(), pairs, bare, frames, jump])
			most = 0
			jump = 0.0
			pairs = 0
			bare = 0
			frames = 0
	print("QA arrows: day, speed %s: %d pictures, %d covering pairs, %d if none were moved" % [Growth.speed, all[0], all[1], all[2]])


## Eight seconds while the camera turns and comes closer. --film --good=fish --path=x,z,yaw,pitch,dist,x,z,yaw,pitch,dist --frames=96 (with --fixed-fps 12)
func _film() -> void:
	var V: TrackView = f.track_view
	QA.prep(m, float(QA.arg("hours", "10")))
	Track.good = ""
	Track.toggle(QA.arg("good", "fish"))
	var a := QA.arg("path").split_floats(",")
	var n := int(QA.arg("frames", "96"))
	for look in QA.arg("looks", "new").split(","):
		StoneRun.set_on("arrows", look == "new")
		Growth.speed = "paused"
		var clock := Coin.clock
		QA.look(m, Vector3(a[0], maxf(0.0, PlotField.height(a[0], a[1])), a[1]), a[2], a[3], a[4])
		await QA.snap(m, "")
		Growth.speed = QA.arg("speed", "slow")
		var had := {}
		var pairs := 0
		var jump := 0.0
		for i in n:
			var u := smoothstep(0.0, 1.0, float(i) / (n - 1))
			var at := Vector2(lerpf(a[0], a[5], u), lerpf(a[1], a[6], u))
			QA.look(m, Vector3(at.x, 6.0, at.y), lerpf(a[2], a[7], u), lerpf(a[3], a[8], u), lerpf(a[4], a[9], u))
			await QA.snap(m, "%s/%s/f%04d.jpg" % [out, look, i], 1)
			pairs += NumberSpread.covered(V.numbers_on_screen, V._spread.ups)
			for q in V.numbers_on_screen:
				if had.has(q.id):
					jump = maxf(jump, absf(float(V._spread.ups[q.id]) - float(had[q.id])))
			had = V._spread.ups.duplicate()
		print("QA arrows: film %s: %d pictures, covering pairs %d, furthest a number moved up or down in one %.1f px" % [look, n, pairs, jump])
		Coin.clock = clock


## The walking ways behind the lines, for every good: how much longer than straight, how far through houses, and are they the same after the lines were made.
func _detours() -> void:
	var V: TrackView = f.track_view
	var seen := {}
	for key in Records.keys(Towns.ids()):
		if not Track.can(str(key)):
			continue
		Track.good = ""
		Track.toggle(str(key))
		var before := {}
		for tid in Towns.ids():
			for h in f.track_facts(tid, str(key)).hauls:
				before[[h.path[0], h.path[-1]]] = str(h.path)
		V._kept_for = 0
		V.build()
		for tid in Towns.ids():
			for h in f.track_facts(tid, str(key)).hauls:
				if before.get([h.path[0], h.path[-1]], "") != str(h.path):
					print("QA arrows: CHANGED BY DRAWING: %s %s" % [key, str(h.path)])
		for ln in V.last.lines:
			var p: PackedVector2Array = ln.path
			var k := str(p)
			if seen.has(k):
				continue
			seen[k] = true
			var a := p[0]
			var b := p[-1]
			var inside := 0.0
			var who := {}
			for q in Track.even_points(p, 0.3):
				for h in f.plots.houses:
					if h.has("poly") and h.has("m") and (h.m as Vector2).distance_to(q) < 15.0 and (h.m as Vector2).distance_to(a) > 1.0 and (h.m as Vector2).distance_to(b) > 1.0 and Geometry2D.is_point_in_polygon(q, PackedVector2Array(h.poly)):
						inside += 0.3
						who[str((h.m as Vector2).round())] = true
				for sv in f.services:
					if not str(sv.kind) in ["pier", "dock", "quay", "breakwall", "slipway", "piazza"] and (sv.at as Vector2).distance_to(q) < 12.0 and (sv.at as Vector2).distance_to(a) > 1.0 and (sv.at as Vector2).distance_to(b) > 1.0 and Geometry2D.is_point_in_polygon(q, PackedVector2Array(PlotField.service_shape(sv))):
						inside += 0.3
						who["%s %s" % [sv.kind, str((sv.at as Vector2).round())]] = true
			var straight := a.distance_to(b)
			var long := Track.length_of(p)
			if bool(ln.get("sea", false)) or long > straight * 1.5 + 5.0 or inside > 1.0:
				print("QA arrows: way %s%s %s -> %s: %.0f m, straight %.0f m (%.1f times)%s" % [key, " by sea" if ln.get("sea", false) else "", str(a.round()), str(b.round()), long, straight, long / maxf(straight, 1.0), "; %.1f m through %s" % [inside, str(who.keys())] if inside > 0.0 else ""])
	print("QA arrows: %d different ways looked at" % seen.size())
	await m.get_tree().process_frame


## Old and new taking turns: a whole picture, and what the lines keep in memory (PC renderer).
func _frames() -> void:
	QA.prep(m, 10.0)
	for key in ["", "fish", "food"]:
		Track.good = ""
		Track.version += 1
		if key != "":
			Track.toggle(key)
		QA.look(m, Vector3(76, 6, -66), 200, -45, 60)
		await QA.snap(m, "")
		for r in 4:
			for look in ["old", "new"]:
				StoneRun.set_on("arrows", look == "new")
				for i in 3:
					await m.get_tree().process_frame
				var t := Time.get_ticks_usec()
				for i in 6:
					await m.get_tree().process_frame
				print("QA arrows: frames, %s, %s, round %d: %.0f ms a picture, %d things drawn, %.1f MB of pictures and shapes, %.2f ms of rules" % [key if key != "" else "nothing shown", look, r + 1, (Time.get_ticks_usec() - t) / 6000.0,
					Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0, Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0])
