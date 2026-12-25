extends RefCounted
## X3 (plots, checks and cliffs run): the plants of the hills. On the town that stands (--qasave=<slot>):
##   --view=name,x,z,yaw,pitch,dist[,hour] (again and again)  pictures into --out=<dir>; without a view: the places in VIEWS (--only=a,b)
##   --isles: a short lane on every island that has none, so that plants grow there too
##   --count: how many of each kind stand on each island, and whether any grows on a lane, in a house, yard or building, on a quay or in the sea
const QA := preload("res://tests/qa/qa.gd")
const VIEWS := []


func run(m) -> void:
	for i in 6:
		await m.get_tree().process_frame
	if QA.has("isles"):
		lanes(m)
	var hour := float(QA.arg("hour", "11.5"))
	QA.prep(m, hour)
	if QA.has("count"):
		count(m)
	var views := []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--view="):
			views.append(Array(a.trim_prefix("--view=").split(",")))
	if views.is_empty():
		views = VIEWS.filter(func(v): return QA.arg("only") == "" or v[0] in QA.arg("only").split(","))
	views.sort_custom(func(a, b): return (float(a[6]) if a.size() > 6 else hour) < (float(b[6]) if b.size() > 6 else hour))
	for v in views:
		var h := float(v[6]) if v.size() > 6 else hour
		if not is_equal_approx(float(m.time_h), h):
			m._set_time(h)
		var x := float(v[1])
		var z := float(v[2])
		QA.look(m, Vector3(x, maxf(PlotField.height(x, z), 0.0), z), float(v[3]), float(v[4]), float(v[5]))
		await QA.snap(m, "%s/%s.jpg" % [QA.arg("out", "/tmp/hill_plants"), v[0]], 14)
		print("PLANTS picture ", v[0])
	print("PLANTS done")
	m.get_tree().quit()


## Plants grow round a town's lanes only: a lane of 12 m on each island without one, on open ground near its middle.
static func lanes(m) -> void:
	var cover: GroundCover = m.hill_grass.cover
	for i in Island.isles.size():
		if m.field.plots.lines.any(func(l): return PlotField.isle_at(l.pts[0]) == i):
			continue
		var at: Vector2 = Island.isles[i].at
		var done := false
		for r in range(0, 90, 3):
			for a in 24:
				var p := at + Vector2.from_angle(TAU * a / 24.0) * r
				if not done and [0, 4, 8, 12].all(func(x): return cover.suits(p + Vector2(x, 0)) and not DrawnGround.near_cliff(p + Vector2(x, 0), 3.0)):
					m.field.plots.add_path([p, p + Vector2(6, 0), p + Vector2(12, 0)], false)
					print("PLANTS lane on ", Island.isles[i].name, " at ", p)
					done = true
	m.field.refresh()
	m.field.finish_steps()


static func count(m) -> void:
	var cover: GroundCover = m.hill_grass.cover
	var by := {}
	var bad := {}
	for isle in cover._isle_kept:
		var nm := str(Island.isles[isle].name)
		by[nm] = {"all": 0}
		var groups := {}
		if HillPlants.on():                                   # (without a window a MultiMesh does not say where its things are: asked once more)
			for c in cover._cands[isle][2]:
				if c.size() > 10:
					cover._real_one(c, groups)
		for key in groups:
			by[nm][key[2]] = int(by[nm].get(key[2], 0)) + groups[key].size() / 2
			by[nm].all += groups[key].size() / 2
			var K := HillPlants.kind(key[2])
			var mid := Vector2(key[0] + 0.5, key[1] + 0.5) * float(K.patch_m)
			for i in range(0, groups[key].size(), 2):
				var t: Transform3D = groups[key][i]
				var p := Vector2(t.origin.x, t.origin.z) + mid
				var why := []
				if m.field.plots.lane_at(p) != 0: why.append("lane")
				if m.field.cut_at(p): why.append("yard")
				if m.field.plots.houses.any(func(h): return (h.m as Vector2).distance_squared_to(p) < 400.0 and Plots._inside(h.poly, p)): why.append("house")
				if Cliffs._in_works(p, 0.0, t.origin.y < 4.5): why.append("building")
				if t.origin.y < 1.0: why.append("sea")
				if absf(t.origin.y + 0.02 - DrawnGround.at(p).x) > 0.05: why.append("in the air or the ground")
				for q in m.field.services:
					if q.has("poly") and Geometry2D.is_point_in_polygon(p, PackedVector2Array(q.poly)): why.append(str(q.kind))
				for w in why:
					bad[w] = bad.get(w, []) + [[key[2], p]]
		var old := 0
		var stones := 0
		for mi in cover._isle_kept[isle][1][0]:
			if mi.multimesh.mesh in cover._meshes.stone: stones += mi.multimesh.instance_count
			else: old += mi.multimesh.instance_count
		print("PLANTS on %s: %s (standing: %d plants, %d stones, %d pieces to draw)" % [nm, by[nm], old, stones, (cover._isle_kept[isle][1][0] as Array).size()])
	print("PLANTS where they should not be: ", bad.keys().map(func(k): return "%s %d %s" % [k, bad[k].size(), bad[k].slice(0, 5)]) if not bad.is_empty() else "none")
