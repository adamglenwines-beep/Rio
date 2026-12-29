extends RefCounted
const QA := preload("res://tests/qa/qa.gd")
## CT1: the ground of Vernazza (or the town a save has on it) from fixed places.
##   ... -- --play --plotdraw --askplots --land=vernazza --qasave=<slot or fresh> --qa=res://tests/qa/vernazza_look.gd --out=<dir> [--hours=10.5] [--only=sea,above] [--tag=bare_]
## What the camera looks at (x east, z south, y up), then yaw (0 = it stands to the south, 270 = to the west, out at sea), pitch, distance.
const VIEWS := [
	["sea", Vector3(-62, 10, 66), 283.0, -7.0, 175.0],
	["sea_high", Vector3(-30, 12, 60), 300.0, -24.0, 300.0],
	["above", Vector3(0, 0, 0), 0.0, -88.0, 480.0],
	["slant", Vector3(-10, 8, 20), 322.0, -36.0, 400.0],
	["harbour", Vector3(-84, 4, 58), 318.0, -15.0, 78.0],
	["street", Vector3(-20, 8, 94), 292.0, -14.0, 90.0],
	["castle", Vector3(-110, 18, 100), 330.0, -12.0, 120.0],
	["back", Vector3(60, 20, 40), 95.0, -12.0, 300.0],
]

func run(m) -> void:
	var out := QA.arg("out", "/tmp/vernazza")
	var only := QA.arg("only")
	QA.prep(m, 10.5)
	for i in 40:
		await m.get_tree().process_frame
	for h in QA.arg("hours", "10.5").split(","):
		m._set_time(float(h))
		for v in VIEWS:
			if only != "" and not v[0] in only.split(","):
				continue
			QA.look(m, v[1], v[2], v[3], v[4])
			await QA.snap(m, "%s/%s%s_%s.jpg" % [out, QA.arg("tag"), v[0], h.replace(".", "")], 5)
			print("QA vernazza: ", v[0], " ", h)
	print("QA vernazza: done")
	m.get_tree().quit()
