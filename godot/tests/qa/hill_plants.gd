extends RefCounted
## X3 (plots, checks and cliffs run): the plants of the hills. On the town that stands (--qasave=<slot>):
##   --view=name,x,z,yaw,pitch,dist[,hour] (again and again)  pictures into --out=<dir>; without a view: the places in VIEWS (--only=a,b)
##   --isles: a short lane on every island that has none, so that plants grow there too
##   --count: how many of each kind stand on each island, and whether any grows on a lane, in a house, yard or building, on a quay, in the sea or inside a boulder
const QA := preload("res://tests/qa/qa.gd")
##   --time=N: the old plants and the new ones taking turns, N turns each, in every view: the middle frame, drawing orders, triangles; then what planting
##     them again costs, a redraw of the whole town, and finding all places anew (a town whose middle has moved). No pictures are taken.
const VIEWS := [["n12", 62, 35, -10, -14, 12], ["n12b", 62, 35, 5, -20, 12], ["n40", 68, 8, -8, -22, 40], ["n120", 85, -25, 30, -32, 120],
	["giannutri", 483, 147, 164, -24, 40], ["palmaria", 525, -203, 28, -24, 40], ["gorgona", 7, -511, 54, -24, 40],
	["low", 35, -119, 71, -7, 30], ["shore", 88, 28, 60, -6, 25], ["dusk", 68, 8, -8, -22, 40, 18.6], ["night", 68, 8, -8, -22, 40, 22], ["morning", 68, 8, -8, -22, 40, 7.5]]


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
	for v in views if QA.arg("time") == "" else []:
		var h := float(v[6]) if v.size() > 6 else hour
		if not is_equal_approx(float(m.time_h), h):
			m._set_time(h)
		var x := float(v[1])
		var z := float(v[2])
		QA.look(m, Vector3(x, maxf(PlotField.height(x, z), 0.0), z), float(v[3]), float(v[4]), float(v[5]))
		await QA.snap(m, "%s/%s.jpg" % [QA.arg("out", "/tmp/hill_plants"), v[0]], 14)
		print("PLANTS picture ", v[0])
	if QA.arg("time") != "":
		await time(m, int(QA.arg("time")), views)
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
	for isle in Island.isles:                                 # (an island no boat has been to is drawn plain: here all have been seen)
		Chart.see(str(isle.name))
	m._chart_look()
	m.field.refresh()
	m.field.finish_steps()


static func count(m) -> void:
	var cover: GroundCover = m.hill_grass.cover
	var by := {}
	var bad := {}
	var all := []
	for isle in cover._isle_kept:
		var nm := str(Island.isles[isle].name)
		by[nm] = {"all": 0}
		var groups := {}
		if HillPlants.on():                                   # (without a window a MultiMesh does not say where its things are: asked once more)
			for c in cover._cands[isle][3]:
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
				all.append([key[2], p, t, groups[key][i + 1]])
				var why := []
				if m.field.plots.lane_at(p) != 0: why.append("lane")
				if m.field.cut_at(p): why.append("yard")
				if m.field.plots.houses.any(func(h): return (h.m as Vector2).distance_squared_to(p) < 400.0 and Plots._inside(h.poly, p)): why.append("house")
				if Cliffs._in_works(p, 0.0, t.origin.y < 4.5): why.append("building")
				if t.origin.y < 1.0: why.append("sea")
				for walls in TerraceWalls.boulders.values():          # the boulders at the ends of terrace walls
					for r: Vector3 in walls:
						if Vector2(r.x, r.z).distance_to(p) < r.y: why.append("boulder")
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
	print("PLANTS boulders at the ends of terrace walls: ", TerraceWalls.boulders.values().map(func(w): return w.size()))
	print("PLANTS as one number (the same after every load on one machine; another machine may differ in the last bits): ", hash(all))
	print("PLANTS where they should not be: ", bad.keys().map(func(k): return "%s %d %s" % [k, bad[k].size(), bad[k].slice(0, 5)]) if not bad.is_empty() else "none")


static func time(m, turns: int, views: Array) -> void:
	var cover: GroundCover = m.hill_grass.cover
	var both := [true, false]
	Engine.time_scale = 0.0
	for v in views:
		var x := float(v[1])
		var z := float(v[2])
		QA.look(m, Vector3(x, maxf(PlotField.height(x, z), 0.0), z), float(v[3]), float(v[4]), float(v[5]))
		var ms := {true: [], false: []}
		var said := {}
		for i in turns * 2:
			var new: bool = both[(i + i / 2) % 2]             # new old old new new old ...
			StoneRun.set_on("plants", new)
			cover.replant()
			m.get_viewport().disable_3d = true
			for k in 20:
				await m.get_tree().process_frame
			m.get_viewport().disable_3d = false
			for k in 2:
				await m.get_tree().process_frame
			for k in 4:
				var t := Time.get_ticks_usec()
				await RenderingServer.frame_post_draw
				await m.get_tree().process_frame
				ms[new].append((Time.get_ticks_usec() - t) / 1000.0)
			said[new] = "%d orders, %.3f million triangles" % [RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1e6]
		_say("frame %s" % v[0], ms, said)
	m.get_viewport().disable_3d = true
	var again := {true: [], false: []}
	var town := {true: [], false: []}
	var anew := {true: [], false: []}
	for i in turns * 2:
		var new: bool = both[(i + i / 2) % 2]
		StoneRun.set_on("plants", new)
		cover.replant()
		await m.get_tree().process_frame
		cover._cands = {}
		var t := Time.get_ticks_usec()
		cover.replant()
		anew[new].append((Time.get_ticks_usec() - t) / 1000.0)
		await m.get_tree().process_frame
		for k in 2:
			for isle in cover._isle_kept:
				cover._isle_kept[isle][0] = 0
			t = Time.get_ticks_usec()
			cover.replant()
			again[new].append((Time.get_ticks_usec() - t) / 1000.0)
			await m.get_tree().process_frame
			for isle in cover._isle_kept:
				cover._isle_kept[isle][0] = 0
			t = Time.get_ticks_usec()
			m.field.refresh()
			m.field.finish_steps()
			town[new].append((Time.get_ticks_usec() - t) / 1000.0)
			await m.get_tree().process_frame
	_say("planted again", again, {true: "", false: ""})
	_say("whole town redrawn", town, {true: "", false: ""})
	_say("places found anew", anew, {true: "", false: ""})
	print("PLANTS time: memory for pictures %.0f MB, for shapes %.0f MB; shapes made in %.1f ms" % [RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED) / 1048576.0, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_BUFFER_MEM_USED) / 1048576.0, HillPlants.made_ms])


static func _say(what: String, ms: Dictionary, more: Dictionary) -> void:
	for new in ms:
		ms[new].sort()
	var a: float = ms[false][ms[false].size() / 2]
	var b: float = ms[true][ms[true].size() / 2]
	print("PLANTS time %s: old %.1f ms (%.1f to %.1f) %s; new %.1f ms (%.1f to %.1f) %s: %+.1f%%" % [what, a, ms[false][0], ms[false][-1], more[false], b, ms[true][0], ms[true][-1], more[true], (b / a - 1.0) * 100.0])
