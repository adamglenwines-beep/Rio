extends RefCounted
const QA := preload("res://tests/qa/qa.gd")
## Parts S, W, L and Q of the stone and quay run: a real late save (--qasave=<slot>) seen from Adam's views, and what a
## frame and a redraw of the whole town cost. --info: what stands where. --time: the timing. --only=a,b  --out=<dir>  --hour=
## --view=name,x,z,yaw,pitch,dist : one more view. --charted: every island charted.

func run(m) -> void:
	var out := QA.arg("out", "/tmp/stone")
	var f = m.field
	QA.prep(m, float(QA.arg("hour", "11.5")))
	if QA.has("charted"):                                    # the other islands as they look once a boat has been there
		for s in Island.isles:
			Chart.see(str(s.name))
	for i in 10:
		await m.get_tree().process_frame
	if QA.has("info"):
		for i in f.services.size():
			var s: Dictionary = f.services[i]
			print("QA %d %s town %s at %.1f,%.1f %s" % [i, s.kind, str(s.get("town", 0)), s.at.x, s.at.y, ("pad %.2f R %.1f" % [float(s.pad_y), Towns.rim(s.at, 0.0)]) if s.has("pad_y") else ""])
		for li in f.plots.lines.size():
			var L: Dictionary = f.plots.lines[li]
			var p: PackedVector2Array = L.pts
			var st := 0
			for i in p.size() - 1:
				if absf(f.lane_ys[li][i + 1] - f.lane_ys[li][i]) / maxf(p[i].distance_to(p[i + 1]), 0.01) > f.STEP_GRADE:
					st += 1
			print("QA lane %d: %d points %.0f,%.0f > %.0f,%.0f > %.0f,%.0f; %d stepped; first steps at %s" % [li, p.size(), p[0].x, p[0].y, p[p.size() / 2].x, p[p.size() / 2].y, p[-1].x, p[-1].y, st, str(_steps(f, li))])
		print("QA houses %d" % f.plots.houses.size())
	var views := []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--view="):
			var b: PackedStringArray = a.trim_prefix("--view=").split(",")
			var g := PlotField.height(float(b[1]), float(b[2]))
			views.append([b[0], Vector3(float(b[1]), maxf(g, 0.0), float(b[2])), float(b[3]), float(b[4]), float(b[5])])
	for v in views:
		if QA.arg("only") != "" and not v[0] in QA.arg("only").split(","):
			continue
		QA.look(m, v[1], v[2], v[3], v[4])
		await QA.snap(m, "%s/%s.jpg" % [out, v[0]], int(QA.arg("frames", "5")))
	if QA.has("time"):
		await _time(m, f)
	print("QA stone: done")
	m.get_tree().quit()


func _steps(f, li: int) -> Array:
	var out := []
	var p: PackedVector2Array = f.plots.lines[li].pts
	var was := false
	for i in p.size() - 1:
		var st: bool = absf(f.lane_ys[li][i + 1] - f.lane_ys[li][i]) / maxf(p[i].distance_to(p[i + 1]), 0.01) > f.STEP_GRADE
		if st and not was:
			out.append(Vector2i(p[i]))
		was = st
	return out


## What the whole town costs: three redraws (the middle one counts), and the middle frame of 24 in the wide view and close by.
func _time(m, f) -> void:
	var t := []
	for i in 5:
		var t0 := Time.get_ticks_usec()
		f.refresh()
		t.append((Time.get_ticks_usec() - t0) / 1000.0)
		for k in 3:
			await m.get_tree().process_frame
	t.sort()
	print("QA time: refresh %.0f ms (%.0f to %.0f)" % [t[2], t[0], t[4]])
	for v in [["wide", 40.0, -34.0, 150.0], ["near", 40.0, -24.0, 30.0]]:
		QA.look(m, Vector3(70, 6, -72), v[1], v[2], v[3])
		for k in 12:
			await m.get_tree().process_frame
		var fr := []
		for k in 24:
			var t1 := Time.get_ticks_usec()
			await RenderingServer.frame_post_draw
			await m.get_tree().process_frame
			fr.append((Time.get_ticks_usec() - t1) / 1000.0)
		fr.sort()
		print("QA time: %s frame %.0f ms; %d draw calls, %.2f million triangles, %d objects" % [v[0], fr[12], RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1e6, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME)])
