extends RefCounted
const QA := preload("res://tests/qa/qa.gd")
## Y10 (26 Dec 2026): Gorgona's mountains from fixed places, so that old and new ground are seen from the very same spots.
##   ... -- --play --plotdraw --askplots --qasave=fresh --qa=res://tests/qa/gorgona_look.gd --out=<dir> [--hours=10.5,19] [--only=adam,sea_n] [--uncharted]
## Metres of the island itself (x east, z south, y up): what the camera looks at, then yaw (0 = it stands to the south, 90 = to the east), pitch, distance.
const VIEWS := [
	["adam", Vector3(-12, 14, 0), -48.0, -15.0, 250.0],
	["sea_sw", Vector3(-25, 20, 10), -40.0, -4.5, 235.0],
	["sea_n", Vector3(-5, 20, -5), 172.0, -5.0, 235.0],
	["sea_se", Vector3(-5, 18, 0), 40.0, -5.5, 245.0],
	["plain_se", Vector3(-2, 14, 10), 60.0, -3.0, 78.0],
	["plain_nw", Vector3(-42, 14, -30), 222.0, -3.0, 44.0],
	["plain_ne", Vector3(60, 12, -28), 20.0, -10.0, 62.0],
	["foot_se", Vector3(5, 7, 14), 75.0, -9.0, 26.0],
	["above", Vector3(0, 0, 0), 0.0, -88.0, 330.0],
	["slant", Vector3(-5, 5, 0), 35.0, -38.0, 260.0],
]

func run(m) -> void:
	var out := QA.arg("out", "/tmp/gorgona")
	var only := QA.arg("only")
	QA.prep(m, 10.5)
	var o: Vector2 = Island.isles[Island.index_of("gorgona")].at
	if not QA.has("uncharted"):                                  # an island nobody has sailed to is drawn as on an old chart, without rock, trees and plants
		Chart.see("gorgona")
	for i in 40:
		await m.get_tree().process_frame
	for h in QA.arg("hours", "10.5").split(","):
		m._set_time(float(h))
		for v in VIEWS:
			if only != "" and not v[0] in only.split(","):
				continue
			var at: Vector3 = v[1] + Vector3(o.x, 0.0, o.y)
			QA.look(m, at, v[2], v[3], v[4])
			await QA.snap(m, "%s/%s_%s.jpg" % [out, v[0], h.replace(".", "")], 5)
			print("QA gorgona: ", v[0], " ", h)
	print("QA gorgona: done")
	m.get_tree().quit()
