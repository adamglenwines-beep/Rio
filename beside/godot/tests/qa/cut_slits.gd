extends RefCounted
## O1 (28 Dec 2026): slits in the cut hill. Wherever the ground ends at a cut and what one walks on inside lies lower, something must close the drop: a face of earth, a bank, a yard's or
## a lane's wall. From inside the cut it looks level at the ground's edge, at several heights, and counts what is open. Reads what is drawn; changes nothing. No window needed: separate
## stones cannot be read without one, so a place where a stone wall stands as well may be named too ("wall": the yard or lane has one there by the rules).
##   godot --headless --path godot -- --play --plotdraw --askplots --qasave=late --qa=res://tests/qa/cut_slits.gd [--list=40]
const QA := preload("res://tests/qa/qa.gd")
const SQ := 2.0
var walls := {}                            # square of 2 m -> [[a, b, c], ...]: everything that stands up
var floors := {}                           # the same: everything that lies


func _take(n: Node) -> void:
	if n is MeshInstance3D and n.mesh != null:
		for s in n.mesh.get_surface_count():
			var a: Array = n.mesh.surface_get_arrays(s)
			if a.is_empty():
				continue
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var ix = a[Mesh.ARRAY_INDEX]
			for t in range(0, ix.size() if ix != null else v.size(), 3):
				var p := []
				for k in 3:
					p.append((n as Node3D).global_transform * v[ix[t + k] if ix != null else t + k])
				var nr: Vector3 = (p[1] - p[0] as Vector3).cross(p[2] - p[0]).normalized()
				var to := floors if absf(nr.y) > 0.8 else walls
				var b := Rect2(Vector2(p[0].x, p[0].z), Vector2.ZERO).expand(Vector2(p[1].x, p[1].z)).expand(Vector2(p[2].x, p[2].z))
				for x in range(floori(b.position.x / SQ), floori(b.end.x / SQ) + 1):
					for z in range(floori(b.position.y / SQ), floori(b.end.y / SQ) + 1):
						to.get_or_add(Vector2i(x, z), []).append(p)
	for c in n.get_children():
		_take(c)


func _near(d: Dictionary, p: Vector2) -> Array:
	return d.get(Vector2i(floori(p.x / SQ), floori(p.y / SQ)), [])


func _floor(p: Vector2, under: float) -> float:
	var best := -INF
	for t: Array in _near(floors, p):
		var h = Geometry3D.ray_intersects_triangle(Vector3(p.x, under, p.y), Vector3.DOWN, t[0], t[1], t[2])
		if h != null:
			best = maxf(best, h.y)
	return best


func run(m) -> void:
	var f = m.field
	for i in 30:
		await m.get_tree().process_frame
	_take(f.lanes_mi)
	_take(f.yards_mi)
	_take(f.services_node)
	var homes := []
	for h in f.plots.houses:
		homes.append(PackedVector2Array(h.poly))
	var mr: Rect2 = PlotField.maps_rect()
	var size: float = PlotField.CUT_CELL
	var wide := int(mr.size.x / size)
	var cut: PackedByteArray = f.cut
	var dug: PackedByteArray = f.dug
	var out := []
	var looked := 0
	for c in range(wide, cut.size() - wide):
		if cut[c] == 0:
			continue
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			if cut[c + d.x + d.y * wide] != 0:
				continue
			var way := Vector2(d)
			var at := Vector2(c % wide + 0.5, c / wide + 0.5) + way * 0.5
			var p: Vector2 = Island.from_map(mr.position + at * size) if PlotField.land == "island" and Island.isles.size() > 1 else mr.position + at * size
			var land: float = f._hill_drawn(p + way * 0.16)
			var from := p - way * 0.14
			var low := _floor(from, land + 0.3)
			if _floor(from, land + 4.0) > land:                      # (something to walk on lies over the ground here: steps, a lane on its wall)
				continue
			if low == -INF:
				low = land - 1.0                                   # (nothing lies there: one looks in under the ground)
			if land - low < 0.12 or homes.any(func(q: PackedVector2Array) -> bool: return (q[0] as Vector2).distance_squared_to(p) < 900.0 and (Geometry2D.is_point_in_polygon(p, q) or Geometry2D.is_point_in_polygon(from, q))):
				continue
			looked += 1
			var open := 0.0
			for k in 5:
				var y := lerpf(low + 0.03, land - 0.04, k / 4.0)
				var hit := false
				for q: Vector2 in [from, from + way * 0.4]:
					for t: Array in _near(walls, q) + _near(floors, q):
						var h = Geometry3D.segment_intersects_triangle(Vector3(from.x, y, from.y), Vector3(from.x + way.x * 0.75, y, from.y + way.y * 0.75), t[0], t[1], t[2])
						if h != null:
							hit = true
							break
					if hit:
						break
				if not hit:
					open += (land - low) / 5.0
			if open > 0.05:
				out.append([open, p, dug[c] != 0, land, low])
	out.sort_custom(func(a, b): return a[0] > b[0])
	var spots := []
	for o: Array in out:                                        # (one line for each place)
		var g = null
		for s: Dictionary in spots:
			if (s.at as Vector2).distance_to(o[1]) < 1.0:
				g = s
				break
		if g == null:
			spots.append({"at": o[1], "n": 1, "most": o[0], "yard": o[2], "land": o[3], "low": o[4]})
		else:
			g.n += 1
	print("Slits: %d of %d looks open, in %d places" % [out.size(), looked, spots.size()])
	for s: Dictionary in spots.slice(0, int(QA.arg("list", "30"))):
		print("Slits:   %.1f,%.1f  %d looks, %.2f m open, ground %.2f floor %.2f %s" % [s.at.x, s.at.y, s.n, s.most, s.land, s.low, "(yard)" if s.yard else ""])
	print("Slits: done")
	m.get_tree().quit()
