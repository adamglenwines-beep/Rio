extends RefCounted
const QA := preload("res://tests/qa/qa.gd")
## V10 (25 Dec 2026): the soft foot of plastered houses. --info: what each painted house's walls stand on, headless.

## Views: a wall of a house by where the house stands, how far along the wall, how far the camera stands beside straight-on, how it looks down, how far off.
const WALLS := {
	"lane": [90.5, -7.5, 0, 0.55, -58, -22, 6.0], "lane2": [93.4, 7.7, 0, 0.5, 55, -20, 6.0], "yard": [90.3, -1.7, 2, 0.5, 25, -38, 6.0], "yard2": [92.9, -38.3, 2, 0.5, -25, -40, 6.0],
	"slope": [95.3, -42.7, 2, 0.5, 30, -14, 7.0], "slope2": [93.8, -47.8, 2, 0.4, -30, -14, 7.0], "shore": [83.1, -59.9, 3, 0.5, 20, -16, 7.0], "side": [96.5, -30.4, 3, 0.5, 15, -16, 6.0],
	"front": [74.7, -56.7, 0, 0.5, 40, -18, 6.0], "home": [90.3, -1.7, 0, 0.4, 60, -16, 4.5],
	"lane40": [92.0, -4.0, -1, 0.0, 60, -32, 40.0], "back40": [94.0, -40.0, -1, 0.0, 80, -28, 40.0], "piazza40": [78.0, -57.0, -1, 0.0, 200, -34, 40.0],
	"town100": [90.0, -30.0, -1, 0.0, 70, -38, 110.0], "town150": [88.0, -30.0, -1, 0.0, 200, -42, 150.0], "low": [97.0, -20.0, -1, 0.0, 95, -9, 45.0],
}


func run(m) -> void:
	var f = m.field
	for i in 10:
		await m.get_tree().process_frame
	if QA.has("paint"):                                      # every house painted, to see and time the most there can be
		for pid in Play.homes:
			Play.homes[pid].level = maxi(2, int(Play.homes[pid].level))
		f.refresh()
	if QA.has("info"):
		_info(f)
	if QA.arg("out") != "":
		await _shots(m, f)
	m.get_tree().quit()


func _info(f) -> void:
	var n := {}
	for h in f.plots.houses:
		var bare: bool = f.house_bare(h)
		var tag := "cottage" if h.has("cottage") else ("bare" if bare else "painted")
		n[tag] = int(n.get(tag, 0)) + 1
		if tag != "painted":
			continue
		var walls := []
		for i in (h.local as Array).size():
			var w: Dictionary = f._wall(h, i)
			if w.len < 1.0 or w.face == "party":
				continue
			var mid: Vector2 = (w.p as Vector2).lerp(w.q, 0.5) + (w.out as Vector2) * 0.45
			var show: float = float(h.floor_y) - float(f._foot_y(mid, w.face, h.floor_y))
			walls.append("%s%d %.1fm yaw%.0f show%.2f%s" % [w.face, i, w.len, rad_to_deg(atan2(w.out.x, w.out.y)), show, " cut" if f.cut_at(mid) else ""])
		print("QA H %s l%d %s at %.1f,%.1f y%.2f town%s | %s" % [str(h.use), int(h.level), str(h.wealth), h.m.x, h.m.y, h.floor_y, str(h.get("town", 0)), " ; ".join(walls)])
	print("QA counts ", n)
	for s in f.services:
		if Towns.has_piazza(str(s.kind)):
			print("QA piazza %.1f,%.1f" % [s.at.x, s.at.y])


func _shots(m, f) -> void:
	var first := true
	for hour in QA.arg("hours", "11.5").split(","):
		for how in QA.arg("how", "new").split(","):
			if StoneRun.cfg.switches.has("softfoot"):
				StoneRun.set_on("softfoot", how == "new")
				f.refresh()
			if first:
				QA.prep(m, float(hour))
				first = false
			m._set_time(float(hour))
			for v in WALLS:
				if QA.arg("only") != "" and not v in QA.arg("only").split(","):
					continue
				var W: Array = WALLS[v]
				var at := Vector3(W[0], 0, W[1])
				var yaw := float(W[4])
				if int(W[2]) >= 0:
					var h: Dictionary = {}
					for x in f.plots.houses:
						if not x.has("cottage") and (h.is_empty() or (x.m as Vector2).distance_to(Vector2(W[0], W[1])) < (h.m as Vector2).distance_to(Vector2(W[0], W[1]))):
							h = x
					var w: Dictionary = f._wall(h, int(W[2]))
					var p: Vector2 = (w.p as Vector2).lerp(w.q, float(W[3])) + (w.out as Vector2) * 0.4
					at = Vector3(p.x, float(f._foot_y(p, w.face, h.floor_y)) + 0.35, p.y)
					yaw += rad_to_deg(atan2(w.out.x, w.out.y))
				else:
					at.y = PlotField.height(at.x, at.z) + 1.0
				QA.look(m, at, yaw, float(W[5]), float(W[6]))
				await QA.snap(m, "%s/%s-%s-%s.jpg" % [QA.arg("out"), v, hour, how], 6)
	print("QA soft foot: done")
