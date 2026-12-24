extends RefCounted
## D1 (plots, checks and cliffs run): does anything loose of the sea cliffs (bushes, broken blocks) stand where it may not? Counts, on the
## town that stands (--qasave=<slot>), what is in a lane, a plot, a building, on or beside what stands in the sea, and on a boat's way.
## Runs without a window: godot --headless --path godot -- --play --qasave=late --qa=<this file>   (--blockcliffs: the same for v1.339's)
## --build: then it asks at how many of the cliffs' own blocks a pier or a quay may start, builds one of each and a lane along a cliff's
## edge where most of the rock stands, and counts again. With a window --out=<dir> takes a picture of each place before and after.
const QA := preload("res://tests/qa/qa.gd")


func run(m) -> void:
	for i in 10:
		await m.get_tree().process_frame
	_count(m)
	if QA.has("build"):
		await _build(m)
	print("PLACES done")
	m.get_tree().quit()


func _count(m) -> void:
	var f = m.field
	var hw: float = f.plots.half_w
	var lanes := []
	for L in f.plots.lines:
		var p: PackedVector2Array = L.pts
		for i in p.size() - 1:
			for strip in Geometry2D.offset_polyline(PackedVector2Array([p[i], p[i + 1]]), hw, Geometry2D.JOIN_ROUND, Geometry2D.END_BUTT):
				lanes.append([p[i], p[i + 1], strip])
	var plots := []
	for h in f.plots.houses:
		plots.append(PackedVector2Array(h.poly))
	for id in Play.fixed:
		if Play.fixed[id].has("poly"):
			plots.append(PackedVector2Array(Play.fixed[id].poly))
	var built := []
	var sea := []
	var walk: float = PlotField.dock_length() - Piers.head()
	for s in f.services:
		var w := SeaRocks.in_the_way(s, walk)
		for q in w[0] + w[1]:
			sea.append(PackedVector2Array(q))
		if str(s.kind) in ["dock", "pier", "breakwall", "quay"]:
			continue
		if Towns.has_piazza(str(s.kind)):
			var ring := PackedVector2Array()
			for k in 32:
				ring.append((s.at as Vector2) + Vector2.from_angle(TAU * k / 32.0) * Towns.rim(s.at, TAU * k / 32.0))
			built.append(ring)
		else:
			built.append(PackedVector2Array(PlotField.service_shape(s, 0.0)))
	print("PLACES %d houses and plots, %d stretches of lane, %d other buildings, %d shapes in the sea" % [plots.size(), lanes.size(), built.size(), sea.size()])
	if SeaLanes._nx == 0:
		f.sea_path(Vector2(120, 0), Vector2(120, 10))
	if SeaLanes._ok.is_empty():
		SeaLanes._build()
	for c in m.cliffs:
		var shown := {"bush": 0, "stone": 0}
		var bad := {}
		var worst := {}
		for b in c._many:
			var mesh: Mesh = b[0].mesh
			var box := mesh.get_aabb()
			for i in b[1].size():
				if b[4][i] == 1:                                    # hidden (Cliffs.follow; without a window a MultiMesh does not tell)
					continue
				var t: Transform3D = b[1][i]
				var what := "stone" if box.size.x < 1.3 and box.position.y < -0.05 else "bush"
				if not Cliffs.solid():
					what = "stone" if mesh in c.cover._meshes["stone"] else "bush"
				shown[what] = int(shown.get(what, 0)) + 1
				var at := Vector2(t.origin.x, t.origin.z)
				# how far it reaches, seen from above: its box turned as it stands
				var pts := PackedVector2Array()
				for k in 8:
					var q := t * box.get_endpoint(k)
					pts.append(Vector2(q.x, q.z))
				var hull := Geometry2D.convex_hull(pts)
				var hits := []
				for l in lanes:
					if Geometry2D.get_closest_point_to_segment(at, l[0], l[1]).distance_to(at) < 12.0:
						if _over(hull, l[2]):
							hits.append("lane")
							break
				for e in [["plot", plots], ["building", built], ["sea building or berth", sea]]:
					for q: PackedVector2Array in e[1]:
						if q[0].distance_to(at) < 60.0 and _over(hull, q):
							hits.append(e[0])
							break
				if t.origin.y - 0.0 < 3.0:
					for q in hull:
						var g := SeaLanes._cell(q)
						if SeaLanes._free(g.x, g.y) and PlotField.height_raw(q.x, q.y) < 0.0:
							hits.append("a boat's way")
							break
				for h in hits:
					bad[what + " in " + h] = int(bad.get(what + " in " + h, 0)) + 1
					worst[what + " in " + h] = [at.snapped(Vector2(0.1, 0.1)), snappedf(t.origin.y, 0.1), snappedf(t.basis.x.length(), 0.1)]
		print("PLACES %s: shown %s; reaching into: %s %s" % [c.name, str(shown), str(bad), str(worst)])
	var ms := []                                              # as after a change: something trodden, then nothing new
	for i in 4:
		if i < 2 and Cliffs.solid():
			for c in m.cliffs:
				c.cover._wear[7] = 1 + i
		var t0 := Time.get_ticks_usec()
		m._crags_rehide(m._crag_args[0], m._crag_args[1])
		ms.append((Time.get_ticks_usec() - t0) / 1000.0)
	print("PLACES hiding what is built on takes, after a change %.1f and %.1f ms, with none %.1f ms" % [ms[0], ms[1], ms[3]])


func _build(m) -> void:
	var f = m.field
	var blocks := []                                          # those on the low rock at the water, and what grows along the top edge
	var brow := []
	for c in m.cliffs:
		for b in c._many:
			for t: Transform3D in b[1]:
				var p := Vector2(t.origin.x, t.origin.z)
				if Island.which_at(p) == 0:
					if t.origin.y < 2.0:
						blocks.append(p)
					elif t.origin.y > 8.0 and PlotField.height(p.x, p.y) > t.origin.y - 1.5:
						brow.append(p)
	for b in Towns.books.values():
		for k in ["wood", "stone", "lime"]:
			b.stock[k] = 900
		b.purse = 9000
	var near := func(list: Array, q: Vector2, far: float) -> int: return list.filter(func(o): return o.distance_to(q) < far).size()
	var done := {}
	var may := [0, 0, 0]
	var tried := 0
	for i in range(0, blocks.size(), maxi(1, blocks.size() / 250)):
		var p: Vector2 = blocks[i]
		var out := Island.seaward(p.x, p.y)
		var edge := p
		while Island.coast(edge.x, edge.y) < 0.0 and edge.distance_to(p) < 8.0:
			edge -= out * 0.5
		tried += 1
		var plan: Dictionary = f.pier_plan(edge, edge + out * 9.0)
		var side := out.orthogonal() * 7.0
		var q: Dictionary = f.quays().look([edge + out * 1.5 - side, edge + out * 1.5 + side])
		may[0] += 1 if str(plan.why) == "" else 0
		may[1] += 1 if str(q.why) == "" else 0
		if str(plan.why) == "" and near.call(blocks, edge, 4.0) > int((done.get("pier", [0]) as Array)[0]):
			done["pier"] = [near.call(blocks, edge, 4.0), edge, plan]
		if str(q.why) == "" and near.call(blocks, edge, 7.0) > int((done.get("quay", [0]) as Array)[0]):
			done["quay"] = [near.call(blocks, edge, 7.0), edge, q]
	print("PLACES of %d of the %d blocks at the water a pier may start at %d, a quay may lie along %d" % [tried, blocks.size(), may[0], may[1]])
	if done.has("quay") and done.has("pier") and (done.quay[1] as Vector2).distance_to(done.pier[1]) < 14.0:
		done.erase("quay")
	var lane := []                                            # from a lane of the town to the nearest thing growing on a cliff's edge, and on along it
	var best := INF
	for p: Vector2 in brow:
		for L in f.plots.lines:
			for a: Vector2 in L.pts:
				if a.distance_to(p) > 8.0 and a.distance_to(p) < best:
					best = a.distance_to(p)
					lane = [a, p]
	if not lane.is_empty():
		var on: Array = brow.filter(func(o): return o.distance_to(lane[1]) > 5.0 and o.distance_to(lane[1]) < 14.0 and (o - lane[1]).dot(lane[1] - lane[0]) > 0.0)
		if not on.is_empty():
			lane.append(on[0])
		done["lane"] = [near.call(brow, lane[1], 5.0), lane[1], lane]
	for a in OS.get_cmdline_user_args():                      # --view=name,x,y,z,yaw,pitch,dist : a place in the town as it is, first
		if a.begins_with("--view=") and QA.arg("out") != "":
			var b: PackedStringArray = a.trim_prefix("--view=").split(",")
			QA.prep(m, 11.5)
			QA.look(m, Vector3(float(b[1]), float(b[2]), float(b[3])), float(b[4]), float(b[5]), float(b[6]))
			await QA.snap(m, "%s/%s.jpg" % [QA.arg("out"), b[0]], 6)
	for w in 2:
		if QA.arg("out") != "":
			for k in done:
				var p: Vector2 = done[k][1]
				var o := Island.seaward(p.x, p.y)
				QA.prep(m, 11.5)
				QA.look(m, Vector3(p.x, maxf(PlotField.height(p.x, p.y), 0.5), p.y), rad_to_deg(atan2(o.x, o.y)) + 25.0, -28.0, 32.0 if k != "lane" else 45.0)
				await QA.snap(m, "%s/%s_%s.jpg" % [QA.arg("out"), k, "before" if w == 0 else "after"], 6)
		if w == 1:
			break
		for k in done:
			var said := ""
			match k:
				"pier": said = f.place_pier(done[k][2])
				"quay": said = f.quays().build(done[k][2])
				"lane": f.plots.add_path(done[k][2], false)
			print("PLACES built a %s at %s, where %d stood: '%s'" % [k, done[k][1], done[k][0], said])
		f.refresh()
		if f.has_method("finish_steps"):
			f.finish_steps()
		for i in 20:
			await m.get_tree().process_frame
		_count(m)


## Do the two outlines share more than a sliver?
func _over(a: PackedVector2Array, b: PackedVector2Array) -> bool:
	for q in Geometry2D.intersect_polygons(a, b):
		var area := 0.0
		for i in q.size():
			area += q[i].cross(q[(i + 1) % q.size()])
		if absf(area) * 0.5 > 0.04:
			return true
	return false
