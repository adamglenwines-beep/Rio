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
				trips.append({"path": V._seen_part(ln, C), "n": int(ln.n), "effort": 1.0})
			say.call("4 seen part")
			t = Time.get_ticks_usec()
			var N := Track.net(trips, C.clear.net)
			say.call("5 net")
			t = Time.get_ticks_usec()
			var G := {"solid": TrackView._Paint.new(), "behind": TrackView._Paint.new(), "marks": TrackView._Paint.new()}
			V._draw_net(N, false, C.clear, C.colours, G)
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
			print("QA arrows: parts, %s: %s %.2f ms" % [key, k, by[k][4] / 1000.0])
