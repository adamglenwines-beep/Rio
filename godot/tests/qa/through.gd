extends RefCounted
const QA := preload("res://tests/qa/qa.gd")
## O11: does the way of anybody who carries lead through a house or a building? Plays --hours= (12) of a saved town (--qasave=), then looks at every way on foot that was asked for: metres inside a house
## (more than --least=, 0.6; not the house or building it begins or ends in, and not on a lane: a lane may go under an arch). PASS: no more than one in fifty (where nothing leads round they go on through: they must get there).
func run(m) -> void:
	var f = m.field
	Play.ready()
	Play.cfg["autosave"] = false
	RenderingServer.render_loop_enabled = false
	for i in 6:
		await m.get_tree().process_frame
	for i in int(float(QA.arg("hours", "12")) * 40.0):
		f._play_tick(float(Coin.cfg.rent.every_seconds) / 960.0)
	var solid := []
	for h in f.plots.houses:
		if f.feet()._stands(h):
			solid.append([PackedVector2Array(h.poly), "house " + f.house_id(h)])
	for s in f.services:
		if not s.has("site") and not Towns.is_stall(str(s.kind)) and not str(s.kind) in ["dock", "pier", "breakwall", "slipway", "quay", "shrine"] and not Towns.has_piazza(str(s.kind)) and not s.has("pools"):
			var p := PackedVector2Array(f.service_shape(s))
			if p.size() > 2:
				solid.append([p, str(s.kind)])
	var ways := 0
	var bad := []
	for k in f._land_ways:
		var w: PackedVector2Array = f._land_ways[k]
		if w.size() < 2:
			continue
		ways += 1
		for S in solid:
			if Geometry2D.is_point_in_polygon(w[0], S[0]) or Geometry2D.is_point_in_polygon(w[-1], S[0]) or _near(S[0], w[0]) or _near(S[0], w[-1]):
				continue
			var inside := 0.0
			for i in w.size() - 1:
				for piece in Geometry2D.intersect_polyline_with_polygon(PackedVector2Array([w[i], w[i + 1]]), S[0]):
					if f.plots.lane_dist((piece[0] + piece[-1]) * 0.5) > f.plots.half_w:
						inside += (piece[0] as Vector2).distance_to(piece[-1])
			if inside > float(QA.arg("least", "0.6")):
				bad.append([snappedf(inside, 0.1), S[1], k, w.size()])
	bad.sort_custom(func(a, b): return a[0] > b[0])
	var t := Time.get_ticks_usec()
	if QA.has("time"):
		f._land_ways = {}
		for k in f._efforts.keys():
			var c: PackedStringArray = str(k).substr(1).replace("(", "").replace(")", "").replace(">", ",").split(",")
			f.track_way(Vector2(float(c[0]), float(c[1])), Vector2(float(c[2]), float(c[3])))
		print("Through: %d ways found afresh in %.0f ms" % [f._land_ways.size(), (Time.get_ticks_usec() - t) / 1000.0])
	print("Through: %s: %d ways, %d of them lead through a house or a building" % ["PASS" if bad.size() * 50 <= ways else "WRONG", ways, bad.size()])
	for b in bad.slice(0, 14):
		print("Through:   ", b)
	m.get_tree().quit()


## (the spot of a building or a door lies at its wall)
func _near(poly: PackedVector2Array, p: Vector2) -> bool:
	for i in poly.size():
		if Geometry2D.get_closest_point_to_segment(p, poly[i - 1], poly[i]).distance_to(p) < 0.3:
			return true
	return false
