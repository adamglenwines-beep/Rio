extends RefCounted
const QA := preload("res://tests/qa/qa.gd")
## FOG1: the cover over the unknown sea from fixed places, a boat going out into it, an island opening, and the charts.
##   ... -- --play --plotdraw --askplots [--qasave=<slot>] --qa=res://tests/qa/fog_look.gd --out=<dir> [--parts=views,boat,chart] [--tag=new_] [--fresh] [--hours=10.5]
## --fresh: only the home island is known (else what the save knows), and --known=<islands>. What the camera looks at (x east, z south), yaw (270 = it stands to the west), pitch, distance, hour.
const VIEWS := [
	["harbour", Vector3(110, 2, -54), 262.0, -24.0, 190.0, 10.5],
	["low", Vector3(150, 2, -54), 262.0, -8.0, 110.0, 10.5],
	["far", Vector3(0, 0, 0), 330.0, -42.0, 720.0, 10.5],
	["north", Vector3(-10, 8, -120), 8.0, -16.0, 260.0, 10.5],
	["dawn", Vector3(110, 2, -54), 262.0, -14.0, 190.0, 6.3],
	["dusk", Vector3(0, 6, 60), 190.0, -14.0, 300.0, 18.6],
	["night", Vector3(110, 2, -54), 262.0, -20.0, 190.0, 23.0],
	["noon", Vector3(-20, 0, 0), 20.0, -60.0, 520.0, 12.5],
]
var m
var out := ""
var tag := ""


func shot(nm: String, n := 5) -> void:
	if DisplayServer.get_name() == "headless":                 # (only to see that it all runs)
		print("QA fog: ", nm, " no picture")
		return
	await QA.snap(m, "%s/%s%s.jpg" % [out, tag, nm], n)
	print("QA fog: ", nm)


func frames(n: int) -> void:
	m.get_viewport().disable_3d = true                         # (nothing is painted while it waits: a whole frame takes seconds without a card)
	for i in n:
		await m.get_tree().process_frame
	m.get_viewport().disable_3d = false


func run(main_) -> void:
	m = main_
	out = QA.arg("out", "/tmp/fog")
	tag = QA.arg("tag")
	var parts := QA.arg("parts", "views,boat").split(",")
	var has := ResourceLoader.exists("res://scripts/unknown_sea.gd")
	if QA.has("fresh"):
		Chart.reset(str(Island.isles[0].name))
		if has:
			load("res://scripts/unknown_sea.gd").reset()
		if QA.arg("known") != "":
			for k in QA.arg("known").split(","):
				Chart.seen[k] = true
			load("res://scripts/unknown_sea.gd").from_save(null)
	print("QA fog: begins")
	QA.prep(m, 10.5)
	await frames(40)
	if "views" in parts:
		for v in VIEWS:
			if QA.arg("only") != "" and not v[0] in QA.arg("only").split(","):
				continue
			m._set_time(v[5])
			QA.look(m, v[1], v[2], v[3], v[4])
			await frames(20)
			await shot(v[0])
	if "boat" in parts:
		m._set_time(10.5)
		var isle: String = QA.arg("isle", "giannutri")
		var f = m.field
		var e: Dictionary = f.explore_way(0, isle)
		var way: PackedVector2Array = e.path if e.has("path") else PackedVector2Array([e.a, e.b])
		var t := Chart.send(0, isle, "gozzo", 100.0, way[0], way[-1], way)
		for k in [15, 30, 45, 55, 70, 85, 97]:
			for j in range(int(t.gone), k):                      # (it sails, it does not jump)
				t.gone = float(j)
				await frames(1)
				load("res://scripts/unknown_sea.gd").look_from(Chart.at(t).at)
			t.gone = float(k)
			await frames(20)
			if k in [30, 55, 97]:
				var at: Vector2 = Chart.at(t).at
				QA.look(m, Vector3(at.x, 0, at.y), 285.0, -28.0, 330.0)
				await frames(10)
				await shot("boat_%d" % k)
		var mid: Vector2 = Island.isles[Island.index_of(isle)].at
		Chart.go(5.0)
		var at0 := Time.get_ticks_msec()
		QA.look(m, Vector3(mid.x - 40, 0, mid.y), 285.0, -34.0, 430.0)
		for k in 4:
			var fog = m.get("sea_fog")
			for i in 4000:
				await frames(1)
				if fog._from.z > [70.0, 150.0, 240.0, 9e5][k]:
					break
				if k > 0 and i % 2 == 0:
					fog._from.z += 1.0                             # (the pictures take long here: the opening goes by distance)
			var was: float = fog._pace
			fog._pace = 0.0
			await shot("open_%d" % (k + 1), 3)
			fog._pace = was
	if "chart" in parts:
		m._set_time(10.5)
		m.cam.set_view({"target": Vector3(150, 0, -100), "yaw": 0.0, "pitch": -84.0, "dist": 1450.0})
		await frames(60)
		await shot("chart")
	print("QA fog: done")
	m.get_tree().quit()
