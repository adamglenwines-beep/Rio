extends RefCounted
## RAIN1: one picture without rain and one with it. --out=<dir>
const QA := preload("res://tests/qa/qa.gd")
func run(m) -> void:
	DirAccess.make_dir_recursive_absolute(QA.arg("out", "/tmp/rain"))
	QA.prep(m, 11.0)
	for i in 3:
		await m.get_tree().process_frame
	m.get_viewport().msaa_3d = Viewport.MSAA_4X
	QA.look(m, Vector3(0, maxf(PlotField.height(0, 0), 0.0), 0), 30.0, -32.0, 45.0)
	for way in [false, true]:
		StoneRun.set_on("rain_now", way)
		Rain.see(m)
		for i in 4:
			await m.get_tree().process_frame
		await QA.snap(m, "%s/rain-%s.jpg" % [QA.arg("out", "/tmp/rain"), way], 3)
	print("RAINQA wet ", m.rain.wet, " seen ", m.rain.visible)
	m.get_tree().quit()
