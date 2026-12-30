extends RefCounted
const QA := preload("res://tests/qa/qa.gd")
## CT1, CT2: the ground of Vernazza, Manarola or Riomaggiore (or the town a save has on it) from fixed places.
##   ... -- --play --plotdraw --askplots --land=vernazza|manarola|riomaggiore [--qasave=<slot>] --qa=res://tests/qa/vernazza_look.gd --out=<dir> [--hours=10.5] [--only=sea,above] [--tag=bare_]
## What the camera looks at (x east, z south, y up), then yaw (0 = it stands to the south, 270 = to the west, out at sea), pitch, distance.
const VIEWS := [
	["sea", Vector3(-62, 10, 66), 283.0, -7.0, 175.0],
	["sea_high", Vector3(-30, 12, 60), 300.0, -24.0, 300.0],
	["above", Vector3(0, 0, 0), 0.0, -88.0, 480.0],
	["slant", Vector3(-10, 8, 20), 322.0, -36.0, 400.0],
	["harbour", Vector3(-78, 5, 66), 236.0, -13.0, 74.0],
	["street", Vector3(-40, 6, 82), 84.0, -30.0, 84.0],
	["castle", Vector3(-110, 18, 100), 330.0, -12.0, 120.0],
	["back", Vector3(60, 20, 40), 95.0, -12.0, 300.0],
	["post", Vector3(-89, 4, 69), 215.0, -22.0, 26.0],
]
const VIEWS_MANAROLA := [
	["sea", Vector3(-62, 12, 100), 262.0, -7.0, 185.0],
	["sea_high", Vector3(-30, 14, 90), 250.0, -24.0, 300.0],
	["above", Vector3(0, 0, 0), 0.0, -88.0, 480.0],
	["slant", Vector3(-10, 12, 40), 232.0, -34.0, 420.0],
	["harbour", Vector3(-66, 6, 111), 262.0, -16.0, 74.0],
	["street", Vector3(-18, 15, 112), 268.0, -30.0, 105.0],
	["street_down", Vector3(-10, 15, 108), 74.0, -30.0, 92.0],
	["headland", Vector3(-120, 20, 40), 205.0, -14.0, 170.0],
	["back", Vector3(80, 60, -60), 150.0, -12.0, 330.0],
]
const VIEWS_RIOMAGGIORE := [
	["sea", Vector3(-92, 12, -6), 322.0, -7.0, 185.0],
	["sea_high", Vector3(-50, 14, 10), 318.0, -24.0, 310.0],
	["above", Vector3(0, 0, 0), 0.0, -88.0, 480.0],
	["slant", Vector3(-10, 12, 20), 330.0, -34.0, 420.0],
	["harbour", Vector3(-98, 5, -6), 338.0, -18.0, 74.0],
	["street", Vector3(-97, 13, -44), 350.0, -30.0, 105.0],
	["street_down", Vector3(-97, 13, -50), 176.0, -30.0, 92.0],
	["second", Vector3(40, 20, 60), 312.0, -28.0, 230.0],
	["back", Vector3(60, 50, -60), 135.0, -12.0, 330.0],
]


func run(m) -> void:
	var views: Array = {"manarola": VIEWS_MANAROLA, "riomaggiore": VIEWS_RIOMAGGIORE}.get(Lands.home, VIEWS)
	var out := QA.arg("out", "/tmp/vernazza")
	var only := QA.arg("only")
	QA.prep(m, 10.5)
	for i in 40:
		await m.get_tree().process_frame
	for h in QA.arg("hours", "10.5").split(","):
		m._set_time(float(h))
		for v in views:
			if only != "" and not v[0] in only.split(","):
				continue
			QA.look(m, v[1], v[2], v[3], v[4])
			await QA.snap(m, "%s/%s%s_%s.jpg" % [out, QA.arg("tag"), v[0], h.replace(".", "")], 5)
			print("QA vernazza: ", v[0], " ", h)
	print("QA vernazza: done")
	m.get_tree().quit()
