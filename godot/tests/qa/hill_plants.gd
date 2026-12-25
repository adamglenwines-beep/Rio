extends RefCounted
## X3 (plots, checks and cliffs run): the plants of the hills. On the town that stands (--qasave=<slot>):
##   --view=name,x,z,yaw,pitch,dist[,hour] (again and again)  pictures into --out=<dir>; without a view: the places in VIEWS (--only=a,b)
##   --isles: a short lane on every island that has none, so that plants grow there too
const QA := preload("res://tests/qa/qa.gd")
const VIEWS := []


func run(m) -> void:
	for i in 6:
		await m.get_tree().process_frame
	var hour := float(QA.arg("hour", "11.5"))
	QA.prep(m, hour)
	var views := []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--view="):
			views.append(Array(a.trim_prefix("--view=").split(",")))
	if views.is_empty():
		views = VIEWS.filter(func(v): return QA.arg("only") == "" or v[0] in QA.arg("only").split(","))
	views.sort_custom(func(a, b): return (float(a[6]) if a.size() > 6 else hour) < (float(b[6]) if b.size() > 6 else hour))
	for v in views:
		var h := float(v[6]) if v.size() > 6 else hour
		if not is_equal_approx(float(m.time_h), h):
			m._set_time(h)
		var x := float(v[1])
		var z := float(v[2])
		QA.look(m, Vector3(x, maxf(PlotField.height(x, z), 0.0), z), float(v[3]), float(v[4]), float(v[5]))
		await QA.snap(m, "%s/%s.jpg" % [QA.arg("out", "/tmp/hill_plants"), v[0]], 14)
		print("PLANTS picture ", v[0])
	print("PLANTS done")
	m.get_tree().quit()
