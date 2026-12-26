extends RefCounted
const QA := preload("res://tests/qa/qa.gd")
## D6: does any roof reach far past its house? Every house of a save (--qasave=<slot>) or of the town there is: how far the corners of its roof lie from
## its walls (and where they would lie if every corner were the crossing of the two edges, as before D6), and how far the roof that is drawn reaches.
## Headless. --out=<dir>: pictures of the worst three as well (needs a window).

func run(m) -> void:
	var f = m.field
	QA.prep(m, 11.5)
	for i in 20:
		await m.get_tree().process_frame
	var by := {}
	var worst := []
	var drawn := 0
	for h in f.plots.houses:
		var pts: Array = h.local
		var n := pts.size()
		var nrm := []
		var eave := []
		for i in n:
			var d: Vector2 = (pts[(i + 1) % n] - pts[i]).normalized()
			nrm.append(Vector2(-d.y, d.x))
			eave.append(pts[i] + nrm[i] * (0.55 if i in h.eaves else (0.14 if str(h.faces[i]) != "party" else 0.02)))
		var was := 0.0
		var now := 0.0
		var corners := KitHouse.roof_corners(pts, nrm, eave)
		for i in n:
			was = maxf(was, _far(pts, KitHouse._line_cross(eave[(i - 1 + n) % n], nrm[(i - 1 + n) % n], eave[i], nrm[i])))
			now = maxf(now, maxf(_far(pts, corners[i][0]), _far(pts, corners[i][1])))
		var isle := str(Island.isles[Island.which(h.m.x, h.m.y)].get("name", Island.which(h.m.x, h.m.y)))
		var out := 0.0                                            # the roof as it is drawn
		var node = f.house_nodes.get(h.key)
		if node != null and is_instance_valid(node):
			for mi in (node as Node).find_children("*", "MeshInstance3D", true, false):
				if mi.mesh != null and (str(mi.name).begins_with("Roof") or str(mi.get_parent().name).begins_with("Roof")):
					var to: Transform3D = (node as Node3D).global_transform.affine_inverse() * (mi as Node3D).global_transform
					drawn += 1
					for e in _corners(mi.mesh):
						var q := to * (e as Vector3)
						out = maxf(out, _far(pts, Vector2(q.x, q.z)))
		var B: Dictionary = by.get_or_add(isle, {"houses": 0, "was": 0.0, "now": 0.0, "drawn": 0.0, "far before": 0})
		B.houses += 1
		B.was = maxf(B.was, was)
		B.now = maxf(B.now, now)
		B.drawn = maxf(B.drawn, out)
		B["far before"] += 1 if was > 1.3 else 0
		worst.append([was, now, out, h])
	worst.sort_custom(func(a, b): return a[0] > b[0])
	for k in by:
		print("D6 %s: %s" % [k, str(by[k])])
	print("D6 roof meshes looked at: %d" % drawn)
	for w in worst.slice(0, 8):
		print("D6 worst: a corner %.2f m out before, %.2f now; as drawn %.2f; house at (%.1f, %.1f), kind %s, walls %s" % [w[0], w[1], w[2], w[3].m.x, w[3].m.y, str(w[3].kind), str(w[3].faces)])
	if QA.has("out"):
		for i in 3:
			var h: Dictionary = worst[i][3]
			var y := PlotField.height(h.m.x, h.m.y) + 5.0
			var away: Vector2 = -((h.a + h.b) * 0.5 - h.m).normalized()
			for k in 2:
				QA.look(m, Vector3(h.m.x, y, h.m.y), rad_to_deg(atan2(away.x, away.y)) + 25.0, -38.0, [22.0, 70.0][k])
				await QA.snap(m, "%s/roof%d_%s.jpg" % [QA.arg("out"), i, ["close", "far"][k]], 6)
	print("D6 roofs: done")
	m.get_tree().quit()


## The points of a mesh, each once in 5 cm.
func _corners(mesh: Mesh) -> Array:
	var seen := {}
	for k in mesh.get_surface_count():
		for v in (mesh.surface_get_arrays(k)[Mesh.ARRAY_VERTEX] as PackedVector3Array):
			seen[v.snappedf(0.05)] = true
	return seen.keys()


func _far(pts: Array, q: Vector2) -> float:
	if Geometry2D.is_point_in_polygon(q, PackedVector2Array(pts)):
		return 0.0
	var d := INF
	for i in pts.size():
		d = minf(d, Geometry2D.get_closest_point_to_segment(q, pts[i], pts[(i + 1) % pts.size()]).distance_to(q))
	return d
