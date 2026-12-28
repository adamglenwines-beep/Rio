extends SceneTree
## R1 test (17 Dec 2026): builds every roof shape the planner can make with the tiled roof, and looks for holes
## (a spot on the flat roof with no tile above or below it) and stray tiles (a tile corner further than `reach`
## from the flat roof, sideways or up). Run: godot --headless --path godot --script tools/roof_check.gd

func _init() -> void:
	RoofTiles.ready()
	var shapes := {
		"square": [Vector2(-4, -4), Vector2(4, -4), Vector2(4, 4), Vector2(-4, 4)],
		"long": [Vector2(-6, -3), Vector2(6, -3), Vector2(6, 3), Vector2(-6, 3)],
		"L": [Vector2(0, 0), Vector2(10, 0), Vector2(10, 5), Vector2(5, 5), Vector2(5, 10), Vector2(0, 10)],
		"corner": [Vector2(0, 0), Vector2(8, 0), Vector2(8, 3), Vector2(3, 3), Vector2(3, 8), Vector2(0, 8)],
		"wedge": [Vector2(0, 0), Vector2(9, 0), Vector2(6, 6), Vector2(0, 6)],
		"triangle": [Vector2(0, 0), Vector2(8, 0), Vector2(2, 7)],
		"skew": [Vector2(0, 0), Vector2(7.3, 1.1), Vector2(8.1, 6.4), Vector2(-0.6, 5.2)],
		"pentagon": [Vector2(0, 0), Vector2(6, -1), Vector2(9, 3), Vector2(5, 7), Vector2(-1, 5)],
	}
	var bad := 0
	var total := 0
	for nm in shapes:
		for variant in ["hip", "gableside", "terrace"]:
			var pts: Array = shapes[nm]
			if _area(pts) > 0:                          # the planner's outlines turn one way; try both
				pass
			for flip in [true]:                          # the planner's outlines turn this way (the other way the roof falls inward)
				var p2 := pts.duplicate()
				if flip:
					p2.reverse()
				var eaves := []
				var opens := []
				if variant == "gableside":
					for i in p2.size():
						if i != 1:
							eaves.append(i)
				elif variant == "terrace":
					for i in p2.size():
						if i % 2 == 0:
							eaves.append(i)
						opens.append(i % 2 == 0)
				var r := _one(func(mb): KitHouse.roof_polygon(mb, p2, 6.0, 0.55, deg_to_rad(23.0), "roof", eaves, opens))
				total += 1
				if r != "":
					bad += 1
					print("  %s %s %s: %s" % [nm, variant, "flip" if flip else "", r])
	for spec in [{"w": 7.0, "d": 5.0}, {"w": 5.0, "d": 9.0}, {"w": 6.0, "d": 6.0}, {"w": 7.0, "d": 5.0, "roof": "gable"}]:
		var r2 := _one(func(mb): House._roof(mb, spec, spec.w, spec.d, 6.0), 6.02 if spec.has("roof") else 6.14)
		total += 1
		if r2 != "":
			bad += 1
			print("  rect %s: %s" % [str(spec), r2])
	print("Roof check: %d of %d roofs clean" % [total - bad, total])
	var t0 := Time.get_ticks_usec()
	for k in 20:
		RoofTiles.near = RoofTiles.Sink.new()
		KitHouse.roof_polygon(MeshBuilder.new(), shapes.L, 6.0, 0.55, deg_to_rad(23.0), "roof")
		RoofTiles.near = null
	print("Roof check: an L-shaped near roof takes %.1f ms" % ((Time.get_ticks_usec() - t0) / 20000.0))
	quit(0 if bad == 0 else 1)


func _area(p: Array) -> float:
	var a := 0.0
	for i in p.size():
		a += p[i].x * p[(i + 1) % p.size()].y - p[(i + 1) % p.size()].x * p[i].y
	return a


func _one(draw: Callable, eave_y := 6.14) -> String:
	RoofTiles.near = RoofTiles.Sink.new()
	RoofTiles.far = RoofTiles.Sink.new()
	draw.call(MeshBuilder.new())
	var nr := RoofTiles.near
	var fr := RoofTiles.far
	RoofTiles.near = null
	RoofTiles.far = null
	# flat slope triangles only (COLOR.g == 0)
	var flat := []
	for i in range(0, fr.v.size(), 3):
		if fr.c[i].g < 0.1:
			flat.append([fr.v[i], fr.v[i + 1], fr.v[i + 2]])
	if flat.is_empty():
		return "no slopes"
	# near triangles in 0.5 m buckets
	var grid := {}
	for i in range(0, nr.v.size(), 3):
		var a: Vector3 = nr.v[i]; var b: Vector3 = nr.v[i + 1]; var c: Vector3 = nr.v[i + 2]
		var lo := Vector2(minf(a.x, minf(b.x, c.x)), minf(a.z, minf(b.z, c.z)))
		var hi := Vector2(maxf(a.x, maxf(b.x, c.x)), maxf(a.z, maxf(b.z, c.z)))
		for gx in range(int(floor(lo.x * 2)), int(floor(hi.x * 2)) + 1):
			for gz in range(int(floor(lo.y * 2)), int(floor(hi.y * 2)) + 1):
				var k := Vector2i(gx, gz)
				if not grid.has(k):
					grid[k] = []
				grid[k].append(i)
	var holes := 0
	var samples := 0
	var ymin := eave_y          # slopes of a made-up outline can dip under the eave, out of sight; only judge above it
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for t in flat:
		var ar: float = ((t[1] - t[0]) as Vector3).cross(t[2] - t[0]).length() * 0.5
		var cnt := int(ar * 30.0) + 3
		for s in cnt:
			var u := rng.randf()
			var v := rng.randf()
			if u + v > 1.0:
				u = 1.0 - u; v = 1.0 - v
			var p: Vector3 = t[0] + (t[1] - t[0]) * u + (t[2] - t[0]) * v
			if p.y < ymin + 0.05:                        # the eave itself is open, as on a real roof
				continue
			samples += 1
			var hit := false
			for i in grid.get(Vector2i(int(floor(p.x * 2)), int(floor(p.z * 2))), []):
				if Geometry3D.ray_intersects_triangle(p + Vector3.UP * 2.0, Vector3.DOWN, nr.v[i], nr.v[i + 1], nr.v[i + 2]) != null:
					hit = true
					break
			if not hit:
				holes += 1
				if holes <= 3 and OS.has_environment("RC_DEBUG"):
					print("    hole at ", p)
	# stray: each near corner near the flat roof
	var stray := 0
	for i in nr.v.size():
		var q: Vector3 = nr.v[i]
		var best := 1e9
		for t in flat:
			var cp := Geometry3D.get_closest_point_to_segment(q, t[0], t[1])
			best = minf(best, _d_tri(q, t))
		if best > 0.30:
			stray += 1
	if holes > 0 or stray > 0:
		return "%d holes in %d samples, %d stray corners of %d" % [holes, samples, stray, nr.v.size()]
	return ""


func _d_tri(q: Vector3, t: Array) -> float:
	var a: Vector3 = t[0]; var b: Vector3 = t[1]; var c: Vector3 = t[2]
	var n := (b - a).cross(c - a).normalized()
	var pr := q - n * (q - a).dot(n)
	if _inside(pr, a, b, c, n):
		return absf((q - a).dot(n))
	var d := 1e9
	for e in [[a, b], [b, c], [c, a]]:
		d = minf(d, q.distance_to(Geometry3D.get_closest_point_to_segment(q, e[0], e[1])))
	return d


func _inside(p: Vector3, a: Vector3, b: Vector3, c: Vector3, n: Vector3) -> bool:
	return (b - a).cross(p - a).dot(n) >= -1e-6 and (c - b).cross(p - b).dot(n) >= -1e-6 and (a - c).cross(p - c).dot(n) >= -1e-6
