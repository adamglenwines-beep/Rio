extends "res://tests/qa/stories.gd"
## A3 (v1.342), pictures: a late save (--qasave=<slot>), then "New game", and what is left standing where the old town was.
##   --shot=<file without .jpg>  [--at=x,z] [--yaw=] [--pitch=] [--dist=]

func run(main) -> void:
	m = main
	f = m.field
	Growth.speed = "paused"
	QA.prep(m, 11.0)
	await _frames(6)
	f.finish_steps()
	print("Shot: yards %s" % str(f.yards.map(func(y): return ((y.poly[0] as Vector2) + y.poly[2]) * 0.5).slice(0, 40)))
	var q := QA.arg("at", "66,-60").split(",")
	var at := Vector3(float(q[0]), PlotField.height(float(q[0]), float(q[1])), float(q[1]))
	QA.look(m, at, float(QA.arg("yaw", "200")), float(QA.arg("pitch", "35")), float(QA.arg("dist", "75")))
	await QA.snap(m, QA.arg("shot", "/tmp/new_game") + "-town.jpg", 4)
	f.new_game()
	f.finish_steps()
	Growth.speed = "paused"
	QA.prep(m, 11.0)
	QA.look(m, at, float(QA.arg("yaw", "200")), float(QA.arg("pitch", "35")), float(QA.arg("dist", "75")))
	await _frames(4)
	f.finish_steps()
	await QA.snap(m, QA.arg("shot", "/tmp/new_game") + "-after.jpg", 6)
	m.get_tree().quit(0)
