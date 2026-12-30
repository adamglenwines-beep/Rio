extends RefCounted
const QA := preload("res://tests/qa/qa.gd")
## START1: the pictures of the screen a new game begins with (ui/start/), taken in the game itself: the first town's well with a small, a middling and a big store beside it, and each land from the air.
##   ... -- --play --plotdraw --askplots [--land=<land>] --qa=res://tests/qa/start_cards.gd --out=<dir> [--only=cards,land] [--yaws=270] ; then tools/start/pictures.py cuts them to size

const LAND := {"capraia": [Vector3(20, 8, -10), 62.0, -34.0, 290.0], "vernazza": [Vector3(-10, 8, 20), 322.0, -34.0, 450.0], "manarola": [Vector3(-10, 12, 40), 232.0, -34.0, 450.0], "riomaggiore": [Vector3(-10, 12, 20), 330.0, -34.0, 450.0]}
const STORE := {"hard": [["TimberStack", -1.5, 2.2, 8.0], ["StoneStack", 1.7, 2.4, 20.0]],
	"normal": [["TimberStack", -2.3, 1.6, 8.0], ["TimberStack", -2.2, 3.3, 4.0], ["StoneStack", 1.9, 1.6, 20.0], ["StoneStack", 2.6, 3.2, -14.0]],
	"calm": [["TimberStack", -2.3, 0.6, 8.0], ["TimberStack", -2.2, 2.0, 4.0], ["TimberStack", -2.4, 3.4, 7.0], ["TimberStack", -2.2, 4.8, 2.0], ["StoneStack", 1.9, 1.0, 20.0], ["StoneStack", 3.6, 1.7, -14.0], ["StoneStack", 2.0, 2.9, 12.0], ["StoneStack", 3.4, 3.9, 5.0]]}
const HOURS := {"calm": 9.5, "normal": 15.0, "hard": 17.2}


func run(m) -> void:
	var f: PlotField = m.field
	var out := QA.arg("out", "user://")
	var only := QA.arg("only", "cards,land").split(",")
	for i in 10:
		await m.get_tree().process_frame
	if "land" in only:
		QA.prep(m, 10.5)
		m.field.springs_mi.visible = false
		MapLayers.ready()
		MapLayers.on["resources"] = false                         # (no signs over it)
		MapLayers.on["springs"] = false
		for i in 40:
			await m.get_tree().process_frame
		var v: Array = LAND[Lands.home]
		QA.look(m, v[0], v[1], v[2], v[3])
		await QA.snap(m, "%s/land_%s.png" % [out, Lands.home], 5)
	if "cards" in only:
		var at: Vector2 = f.springs()[0]
		f.place_service("fountain", at)
		at = f.services[0].at
		QA.prep(m, 10.5)
		f.springs_mi.visible = false
		for i in 60:
			await m.get_tree().process_frame
		var y := f._ground_y(at)
		for yaw in QA.arg("yaws", "270").split(","):
			var a := deg_to_rad(float(yaw))
			var back := Vector2(sin(a), cos(a))                      # from the well towards the camera
			var side := Vector2(back.y, -back.x)
			for k in STORE:
				m._set_time(HOURS[k])
				var root := Node3D.new()
				m.add_child(root)
				for s in STORE[k]:
					var p := at + side * float(s[1]) + back * float(s[2])
					PropKit.add(root, "site_props", Vector3(p.x, f._ground_y(p), p.y), float(yaw) + float(s[3]), str(s[0]))
				var to := at + back * 2.4
				QA.look(m, Vector3(to.x, y + 0.5, to.y), float(yaw), -14.0, 14.0, 40.0)
				await QA.snap(m, "%s/card_%s_%s.png" % [out, k, yaw], 5)
				root.queue_free()
	print("Start cards: done")
	m.get_tree().quit()
