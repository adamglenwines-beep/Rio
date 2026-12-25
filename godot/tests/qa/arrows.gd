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
	for key in keys:
		if not Track.can(str(key)):
			continue
		if Track.good != str(key):
			Track.toggle(str(key))
		var ms := []
		for k in 7:
			V._sig = ""
			var t0 := Time.get_ticks_usec()
			V.build()
			ms.append((Time.get_ticks_usec() - t0) / 1000.0)
			await m.get_tree().process_frame
		var again := ms.slice(1)
		again.sort()
		var by := {}
		for mk in V.last.marks:
			by[int(mk.town)] = int(by.get(int(mk.town), 0)) + 1
		print("QA arrows: %s: %d marks %s, %d lines, first %.1f ms, again %.1f ms (middle of six)" % [key, V.last.marks.size(), str(by), V.last.lines.size(), ms[0], again[3]])
		if QA.has("list") and str(key) in ["fish", "food", "wine"]:
			for ln in V.last.lines:
				var p: PackedVector2Array = ln.path
				print("QA arrows:   %s %s -> %s n %d %d m in %d points, effort %.0f %s" % ["sea" if ln.get("sea", false) else str(ln.kind), str(p[0].round()), str(p[-1].round()), int(ln.n), Track.length_of(p), p.size(), float(ln.get("effort", 0.0)), str(ln.get("town", ""))])
	for tid in LiveFish.towns:
		for L in LiveFish.towns[tid].get("plan", {}).get("landings", []):
			print("QA arrows: landing town %s house %s at %s to %s n %s own %d good %s" % [str(tid), L.house, str((L.at as Vector2).round()), L.to, str(L.get("n")), (L.get("own", []) as Array).size(), str(L.get("good", "fish"))])
	for s in f.services:
		if s.kind in ["piazza", "well", "store_house"] or "stall" in str(s.kind) or "salt" in str(s.kind):
			print("QA arrows: place %s %s town %s" % [s.kind, str((s.at as Vector2).round()), str(s.get("town"))])


## Let the game run on to this hour of its day, then stop it there.
func _until(hour: float) -> void:
	m.get_viewport().disable_3d = true
	Growth.speed = "10x"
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
