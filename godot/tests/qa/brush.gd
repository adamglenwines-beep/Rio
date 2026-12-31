extends RefCounted
## BRUSH1 (30 Dec 2026): pictures of the brush marks on painted walls, with them and without, and the proof that nothing flickers.
##   -- --play --qasave=<slot> --qa=res://tests/qa/brush.gd --list            (without a window) good places: rows of painted fronts with room before them
##   ... --out=<folder> --c=name,x,z,yaw,pitch,dist,height ... --hours=9.5,12 [--ways=on,off]      pictures <name>-<hour>-<way>.png
##   ... --out=<folder> --move=name,x,z,yaw,pitch,dist,height,dist2,steps,hour                      a row of pictures from a camera that draws back slowly
## In a version without brush marks the way "off" is taken alone, so that old and new can be laid on each other.
const QA := preload("res://tests/qa/qa.gd")


func run(m) -> void:
	var f = m.field
	Growth.speed = "paused"
	Play.cfg["autosave"] = false
	if QA.has("list"):
		await _list(m)
		m.get_tree().quit()
		return
	var brush = load("res://scripts/brush.gd") if ResourceLoader.exists("res://scripts/brush.gd") else null
	QA.prep(m, 10.5)
	f.set_tool("select")
	for i in 4:
		await m.get_tree().process_frame
	Engine.time_scale = 0.0
	var ways: PackedStringArray = QA.arg("ways", "on,off").split(",") if brush != null else PackedStringArray(["off"])
	for hour in QA.arg("hours", "10.5").split(",", false):
		m._set_time(float(hour))
		for a in OS.get_cmdline_user_args():
			if not a.begins_with("--c="):
				continue
			var c: PackedStringArray = a.trim_prefix("--c=").split(",")
			QA.look(m, Vector3(float(c[1]), float(c[6]), float(c[2])), float(c[3]), float(c[4]), float(c[5]))
			for way in ways:
				if brush != null:
					brush.turn(way == "on")
				var im := await QA.snap(m, "%s/%s-%s-%s.png" % [QA.arg("out"), c[0], hour, way], 8)
				print("BRUSH %s %s %s: average %s" % [c[0], hour, way, str(_mean(im))])
	for a in OS.get_cmdline_user_args():
		if not a.begins_with("--move="):
			continue
		var c: PackedStringArray = a.trim_prefix("--move=").split(",")
		m._set_time(float(c[9]))
		for way in ways:
			if brush != null:
				brush.turn(way == "on")
			for i in int(c[8]):
				QA.look(m, Vector3(float(c[1]), float(c[6]), float(c[2])), float(c[3]), float(c[4]), lerpf(float(c[5]), float(c[7]), float(i) / (int(c[8]) - 1)))
				await QA.snap(m, "%s/%s-%s-%02d.png" % [QA.arg("out"), c[0], way, i], 8 if i == 0 else 2)
				print("BRUSH %s %s %d" % [c[0], way, i])
	print("PICS ALLDONE")
	m.get_tree().quit()


func _mean(im: Image) -> Vector3:
	var s := im.duplicate() as Image
	s.convert(Image.FORMAT_RGB8)
	var d := s.get_data()
	var t := [0, 0, 0]
	for i in range(0, d.size() - 2, 21):
		for k in 3:
			t[k] += d[i + k]
	return (Vector3(t[0], t[1], t[2]) / (d.size() / 21.0)).snapped(Vector3.ONE * 0.01)


func _list(m) -> void:
	var f = m.field
	for i in 30:
		await m.get_tree().process_frame
	f.finish_steps()
	var walls := []
	var use := {}
	for h in f.plots.houses:
		if not f.house_nodes.has(h.key):
			continue
		var bare: bool = f.house_bare(h)
		use["bare" if bare else "painted"] = int(use.get("bare" if bare else "painted", 0)) + 1
		if bare:
			continue
		var node: Node3D = f.house_nodes[h.key]
		var pts: Array = h.local
		var a := node.to_global(Vector3(pts[0].x, 0, pts[0].y))
		var b := node.to_global(Vector3(pts[1].x, 0, pts[1].y))
		var d := Vector2(b.x - a.x, b.z - a.z)
		walls.append({"m": Vector2(a.x + b.x, a.z + b.z) * 0.5, "out": Vector2(-d.y, d.x).normalized(), "len": d.length(), "y": node.global_position.y, "wealth": str(h.wealth), "use": str(h.use), "floors": int(h.floors)})
	print("LIST ", use)
	for s in f.services:
		var id := str(s.get("building", s.kind))
		if HillGrass.cfg.plaster.buildings.has(id) or HillGrass.cfg.plaster.buildings.has(str(s.kind)):
			print("LIST placed: %s %s at %.1f,%.1f y %.1f turned %s" % [s.kind, id, s.at.x, s.at.y, f.height(s.at.x, s.at.y), str(s.get("yaw", 0.0))])
	for w in walls:
		w["n"] = 0.0
		for v in walls:
			var to: Vector2 = v.m - w.m
			if w.out.dot(v.out) > 0.93 and absf(to.dot(w.out)) < 3.5 and to.length() < 14.0:
				w.n += float(v.len) * float(v.floors)
		w["free"] = 30.0
		for h in f.plots.houses:
			var to: Vector2 = (h.m as Vector2) - (w.m as Vector2)
			if to.dot(w.out) > 1.0 and absf(to.dot((w.out as Vector2).orthogonal())) < 9.0:
				w.free = minf(w.free, to.dot(w.out) - 4.0)
	walls.sort_custom(func(p, q): return float(p.n) * minf(p.free, 18.0) > float(q.n) * minf(q.free, 18.0))
	for w in walls.slice(0, 24):
		print("LIST at %.1f,%.1f y %.1f faces %.0f painted %.0f m free %.0f m, %s %s %d floors" % [w.m.x, w.m.y, w.y, rad_to_deg(atan2(w.out.x, w.out.y)), w.n, w.free, w.wealth, w.use, w.floors])
