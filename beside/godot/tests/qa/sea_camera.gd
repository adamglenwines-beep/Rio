extends RefCounted
const QA := preload("res://tests/qa/qa.gd")
## Y5 (26 Dec 2026): zoomed all the way in over deep water with the wheel's own steps: before (the camera does not know of the water) and now. --out=<dir>
## Prints how high the camera ends over the still water; two pictures: camera-before.jpg, camera-now.jpg.


func run(m) -> void:
	var out := QA.arg("out", "/tmp/sea_camera")
	QA.prep(m, 12.0)
	Engine.time_scale = 0.0
	var water: Callable = m.cam.water
	for tk in ["before", "now"]:
		m.cam.water = water if tk == "now" else Callable()
		QA.look(m, Vector3(260.0, 0.0, -60.0), 215.0, -30.0, 90.0)
		m.cam._take_over()
		for i in 60:
			m.cam._zoom(0.88, null)
			m.cam._process(0.1)
		for i in 40:
			m.cam._process(0.1)
		Sea._clock = 30.0
		print("SEA camera %s: %.2f m over the still water, highest crest there %.2f m" % [tk, m.cam.global_position.y, m.valley_sea.highest_at(Vector2(m.cam.global_position.x, m.cam.global_position.z))])
		await QA.snap(m, "%s/camera-%s.jpg" % [out, tk], 6)
	m.get_tree().quit()
