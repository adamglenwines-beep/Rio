extends RefCounted
## D1 (plots, checks and cliffs run): does anything loose of the sea cliffs (bushes, broken blocks) stand where it may not? Counts, on the
## town that stands (--qasave=<slot>), what is in a lane, a plot, a building, on or beside what stands in the sea, and on a boat's way.
## Runs without a window, and on v1.339 too: godot --headless --path godot -- --play --qasave=late --qa=<this file>
## Then it builds in thought: a quay and a pier along every shore block in turn, and asks whether the block goes (--build).


func run(m) -> void:
	for i in 10:
		await m.get_tree().process_frame
	var f = m.field
	var hw: float = f.plots.half_w
	var lanes := []
	for L in f.plots.lines:
		var p: PackedVector2Array = L.pts
		for i in p.size() - 1:
			lanes.append([p[i], p[i + 1]])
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
	for c in m.cliffs:
		var shown := {"bush": 0, "stone": 0}
		var bad := {}
		var worst := {}
		for b in c._many:
			var mesh: Mesh = b[0].mesh
			var box := mesh.get_aabb()
			for i in b[1].size():
				if b[0].get_instance_transform(i).origin.y < -40.0:
					continue
				var t: Transform3D = b[1][i]
				var what := "stone" if box.size.x < 1.3 and box.position.y < -0.05 else "bush"
				if c._many.size() > 0 and b.size() > 2:
					what = str(b[2])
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
						var strip := Geometry2D.offset_polyline(PackedVector2Array([l[0], l[1]]), hw, Geometry2D.JOIN_ROUND, Geometry2D.END_BUTT)
						if not strip.is_empty() and _over(hull, strip[0]):
							hits.append("lane")
							break
				for e in [["plot", plots], ["building", built], ["sea building or berth", sea]]:
					for q: PackedVector2Array in e[1]:
						if q[0].distance_to(at) < 60.0 and _over(hull, q):
							hits.append(e[0])
							break
				if t.origin.y - 0.0 < 3.0:
					SeaLanes._build()
					for q in hull:
						var g := SeaLanes._cell(q)
						if SeaLanes._free(g.x, g.y) and PlotField.height_raw(q.x, q.y) < 0.0:
							hits.append("a boat's way")
							break
				for h in hits:
					bad[what + " in " + h] = int(bad.get(what + " in " + h, 0)) + 1
					worst[what + " in " + h] = [at.snapped(Vector2(0.1, 0.1)), snappedf(t.origin.y, 0.1), snappedf(t.basis.x.length(), 0.1)]
		print("PLACES %s: shown %s; reaching into: %s %s" % [c.name, str(shown), str(bad), str(worst)])
	var t0 := Time.get_ticks_usec()
	for i in 3:
		m._crags_rehide(m._crag_args[0], m._crag_args[1])
	print("PLACES hiding what is built on takes %.1f ms" % ((Time.get_ticks_usec() - t0) / 3000.0))
	print("PLACES done")
	m.get_tree().quit()


## Do the two outlines share more than a sliver?
func _over(a: PackedVector2Array, b: PackedVector2Array) -> bool:
	for q in Geometry2D.intersect_polygons(a, b):
		var area := 0.0
		for i in q.size():
			area += q[i].cross(q[(i + 1) % q.size()])
		if absf(area) * 0.5 > 0.04:
			return true
	return false
