extends "res://tests/qa/gaps.gd"
## N14, N15: pictures of the filled gaps (PC renderer): each filling in a gap of its own, from Adam's usual height (-far), nearer (-near) and small for the button (-card);
## and the tool in use, with its small pictures beside the gap (tool.jpg).
##   --play --plotdraw --askplots --qa=res://tests/qa/gaps_shots.gd --qasave=late --out=<dir> [--fills=pots,court] [--only=far,near,card,tool]

## The side it is seen from: the one where the least stands between the eye and the gap.
func side_of(at: Vector2, d: float, pitch: float) -> float:
	var best := 0.0
	var least := INF
	for k in 24:
		var yaw := k * 15.0
		var hid := 0.0
		var way := Vector2(sin(deg_to_rad(yaw)), cos(deg_to_rad(yaw)))
		for i in range(1, 16):
			var p := at + way * i * d / 16.0
			var up := PlotField.height(at.x, at.y) + i * d / 16.0 * tan(deg_to_rad(pitch))
			for h in f.plots.houses:
				if Geometry2D.is_point_in_polygon(p, PackedVector2Array(h.poly)) and float(h.floor_y) + 6.5 > up:
					hid += 1.0
			if PlotField.height(p.x, p.y) > up:
				hid += 1.0
		if hid < least:
			least = hid
			best = yaw
	return best


func run(m_) -> void:
	m = m_
	f = m.field
	P = m.play("play_test")
	G = f.gaps()
	var out := QA.arg("out")
	var only := QA.arg("only", "far,near,card,tool").split(",")
	await frames(12)
	f.finish_steps()
	for t in Towns.books:
		Towns.book(int(t)).stock["stone"] = 400
		Towns.book(int(t)).purse = 5000
	f.set_tool("gaps")
	m.get_viewport().disable_3d = true
	var all := find().filter(func(g): return str(g.why) == "" and not g.open.is_empty())
	var small := all.filter(func(g): return float(g.area) <= 15.0 and float(g.area) > 6.0)
	var large := all.filter(func(g): return float(g.area) > 20.0 and float(g.area) < 135.0)
	small.sort_custom(func(a, b): return a.area > b.area)
	large.sort_custom(func(a, b): return a.area > b.area)
	m.get_viewport().disable_3d = false
	var want := QA.arg("fills", "pots,gear,lemon,court,lemons,vegetables").split(",")
	if "tool" in only and not large.is_empty():
		var g: Dictionary = large[0]
		var q := spot(g)
		m.sun_follows = false
		m._set_time(15.0)
		QA.look(m, f._v3(q, PlotField.height(q.x, q.y)), side_of(q, 34.0, 42.0), -42.0, 34.0)
		await frames(20)
		f.finish_steps()
		f._hover = q
		f._hover_ok = true
		G.click()
		f._draw_preview()
		await QA.snap(m, out + "/tool.jpg")
		print("Gaps: a picture tool")
		G.close()
	QA.prep(m, 15.0)
	var made := []
	for what in want:
		var from: Array = small if G.Fills.cfg.fills[what].size == "small" else large
		if from.is_empty():
			from = small if not small.is_empty() else large
		var g: Dictionary = from.pop_front()
		var own: Dictionary = G.build(what, G.ground.look(spot(g), 1.0e6))
		f.finish_steps()
		print("Gaps: %s for the pictures: %s (%s)" % [what, str(own.get("things", []).map(func(t): return t.p)), f.note])
		if not own.is_empty():
			made.append(own)
	f._hover_ok = false
	f._draw_preview()
	for own in made:
		var q := spot(own)
		var at: Vector3 = f._v3(q, PlotField.height(q.x, q.y))
		for shot in [["far", 42.0, 45.0], ["near", 38.0, 13.0 if float(own.area) <= 15.0 else 22.0], ["card", 48.0, 10.0 if float(own.area) <= 15.0 else 17.0]]:
			if not shot[0] in only:
				continue
			QA.look(m, at, side_of(q, shot[2], shot[1]), -shot[1], shot[2])
			await QA.snap(m, "%s/%s-%s.jpg" % [out, own.fill, shot[0]])
			print("Gaps: a picture %s %s" % [own.fill, shot[0]])
	m.get_tree().quit()
