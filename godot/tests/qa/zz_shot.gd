extends "res://tests/qa/stairs_stop.gd"
const DIR := "/tmp/claude-0/s/694582732614/scratchpad/spread/shots"
func run(m_) -> void:
	m = m_
	f = m.field
	m.get_viewport().disable_3d = true
	printerr("SHOT a")
	P = m.play("play_test")
	await frames(12)
	printerr("SHOT b")
	Play.ready()
	Play.cfg["autosave"] = false
	f.finish_steps()
	printerr("SHOT c")
	for t in Towns.books:
		Towns.book(int(t)).stock["stone"] = 60
	f.stairs().patience_ms = 1000.0
	await tool_of(true, false)
	var A := places("pad", 40)
	A = A.filter(func(e): return seen_from(e[2], 13.0))
	A.sort_custom(func(a, b): return int(a[2].n) > int(b[2].n))
	find_ramp()
	QA.prep(m, 15.0)
	m.get_viewport().disable_3d = false
	printerr("SHOT begins ", A.size(), " ", ramp_at)
	var L: Dictionary = A[0][2]
	seen_from(L, 13.0)
	await QA.snap(m, DIR + "/stairs-0before.jpg")
	printerr("SHOT took /stairs-0before.jpg ", Time.get_ticks_msec())
	PlotField.spread = true
	f.stairs().build(L)
	printerr("SHOT stairs behind ", f.town_behind(), " ", f.stairs()._new)
	f.set_process(false)                                       # (so that the picture is of the moment after the click)
	await QA.snap(m, DIR + "/stairs-1at-once.jpg")
	printerr("SHOT took /stairs-1at-once.jpg ", Time.get_ticks_msec())
	f.set_process(true)
	f.finish_steps()
	printerr("SHOT stairs after ", f.town_behind(), " ", f.stairs()._new)
	await QA.snap(m, DIR + "/stairs-2after.jpg")
	printerr("SHOT took /stairs-2after.jpg ", Time.get_ticks_msec())
	await tool_of(false, true)
	var w0: Dictionary = ramp_at.w
	var S0: Array = f.ramps()._steps_shape(w0)
	var c0 := Vector2.ZERO
	for p in S0[0]:
		c0 += p / S0[0].size()
	var d0: Vector2 = (c0 - (ramp_at.at as Vector2)).normalized()
	seen_from({"top": c0 - d0, "way": d0, "long": 2.0, "y": S0[2], "low": S0[1]}, 16.0)
	await QA.snap(m, DIR + "/ramp-0before.jpg")
	printerr("SHOT took /ramp-0before.jpg ", Time.get_ticks_msec())
	var q: Array = f.ramps()._steps_shape(ramp_at.w)
	var mid := Vector2.ZERO
	for p in q[0]:
		mid += p / q[0].size()
	f._hover = mid
	f._hover_ok = true
	f._ray = [Vector3(mid.x, PlotField.height(mid.x, mid.y) + 50.0, mid.y), Vector3.DOWN]
	f.ramps().click()
	printerr("SHOT ramp behind ", f.town_behind(), " ", f.stairs()._new, " ", f.note)
	f.set_process(false)
	await QA.snap(m, DIR + "/ramp-1at-once.jpg")
	printerr("SHOT took /ramp-1at-once.jpg ", Time.get_ticks_msec())
	f.set_process(true)
	f.finish_steps()
	await QA.snap(m, DIR + "/ramp-2after.jpg")
	printerr("SHOT took /ramp-2after.jpg ", Time.get_ticks_msec())
	printerr("SHOT done")
	m.get_tree().quit()
func seen_from(L: Dictionary, dist: float, more := 0.0, pitch := 32.0) -> bool:
	var mid: Vector2 = (L.top as Vector2) + (L.way as Vector2) * float(L.long) * 0.5
	var at := Vector3(mid.x, (float(L.y) + float(L.low)) * 0.5 + 0.3, mid.y)
	var out: Vector2 = L.land.out if L.has("land") else L.way
	for t: float in [25.0, -25.0, 50.0, -50.0, 0.0, 75.0, -75.0, 26.0, -26.0, 51.0, -51.0, 1.0]:
		var from := out.rotated(deg_to_rad(t + more))
		pitch = 58.0 if fmod(absf(t), 25.0) == 1.0 else pitch       # (from higher up, over the roofs)
		QA.look(m, at, rad_to_deg(atan2(from.x, from.y)), -pitch, dist)
		m.cam.force_update_transform()
		if [Vector2.ZERO, L.way, -(L.way as Vector2)].all(func(d): return not f.house_between(at + Vector3(d.x, 0.5, d.y))):
			return true
	return false
