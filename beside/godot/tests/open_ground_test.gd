extends SceneTree
## Tests for open ground (W1, stone and quay run): a piazza with a well, eight stalls and a building on it, and 200 walks
## between its edges, doors, stalls and well. Nobody walks into anything, every walk is found, and none is more than 10%
## longer than the shortest clear way (worked out here on its own, by trying every corner). Also: a stall taken away
## changes ways, a shut-in place falls back, and steps stop carts.
## Run:  godot --headless --path godot -s tests/open_ground_test.gd     (-- --map=<file.svg> draws the walks from above)

const H := preload("res://scripts/households.gd")
const M := preload("res://scripts/movers.gd")
const O := preload("res://scripts/open_ground.gd")
var fails := 0
var checks := 0
const R := 13.0


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("FAIL: ", what)


func box(at: Vector2, hx: float, hy: float, turn := 0.0) -> PackedVector2Array:
	var u := Vector2.from_angle(turn)
	var v := Vector2(-u.y, u.x)
	return PackedVector2Array([at - u * hx - v * hy, at + u * hx - v * hy, at + u * hx + v * hy, at - u * hx + v * hy])


func lane(a: Vector2, b: Vector2, ya := 0.0, yb := 0.0) -> Dictionary:
	var pts := []
	var ys := []
	var n := int(ceil(a.distance_to(b)))
	for i in n + 1:
		pts.append(a.lerp(b, float(i) / n))
		ys.append(lerpf(ya, yb, float(i) / n))
	return {"pts": pts, "ys": ys}


var stalls := [Vector2(-7, -3), Vector2(-7, 1), Vector2(-3.5, 6), Vector2(0.5, 6.5), Vector2(7, 3), Vector2(7.5, -1.5), Vector2(0, -6), Vector2(-4, -7)]

func services(leave_out := -1) -> Array:
	var well := {"kind": "fountain", "at": Vector2.ZERO, "y": 0.0, "edge_r": R}
	var ring := PackedVector2Array()
	for k in 8:
		ring.append(Vector2.from_angle(TAU * k / 8.0) * 1.6)
	var blocks := [ring, box(Vector2(5, 7.5), 2.5, 1.8, 0.4)]
	var out := [well]
	for i in stalls.size():
		if i != leave_out:
			blocks.append(box(stalls[i], 1.5, 0.75, 0.0 if i % 2 == 0 else 0.5 * i))
			out.append({"kind": "market_stall", "at": stalls[i], "y": 0.0})
	well["blocks"] = blocks
	return out


## The shortest clear way on its own: every corner of every shape, tried from every other (no lanes, no pruning).
func shortest(a: Vector2, b: Vector2, blocks: Array) -> float:
	var clear := float(O.cfg.clear)
	var big := []
	for p in blocks:
		big.append(Geometry2D.offset_polygon(Geometry2D.convex_hull(p), clear, Geometry2D.JOIN_MITER)[0])
	var free := func(p: Vector2, q: Vector2) -> bool:
		for k in big.size():
			if (p == a or q == a) and Geometry2D.is_point_in_polygon(a, blocks[k]) or (p == b or q == b) and Geometry2D.is_point_in_polygon(b, blocks[k]):
				continue                                        # stepping out of its own stall
			var L := p.distance_to(q)
			for s in range(1, int(L / 0.1)):
				if Geometry2D.is_point_in_polygon(p.lerp(q, s * 0.1 / L), big[k]):
					return false
		return true
	var pts := [a, b]
	for k in big.size():
		for p in Geometry2D.offset_polygon(big[k], 0.02, Geometry2D.JOIN_MITER)[0]:
			if p.length() < R:
				pts.append(p)
	var dist := []
	var done := []
	for i in pts.size():
		dist.append(INF)
		done.append(false)
	dist[0] = 0.0
	while true:
		var c := -1
		for i in pts.size():
			if not done[i] and dist[i] < INF and (c < 0 or dist[i] < dist[c]):
				c = i
		if c < 0:
			return INF
		if c == 1:
			return dist[1]
		done[c] = true
		for i in pts.size():
			var d: float = dist[c] + (pts[c] as Vector2).distance_to(pts[i])
			if not done[i] and d < dist[i] and d + (pts[i] as Vector2).distance_to(b) < dist[1] and free.call(pts[c], pts[i]):
				dist[i] = d
	return INF


func long(p: PackedVector2Array) -> float:
	var s := 0.0
	for i in range(1, p.size()):
		s += p[i].distance_to(p[i - 1])
	return s


func _init() -> void:
	H.ready()
	O.ready()
	var lanes := [lane(Vector2(-40, 0), Vector2(-R, 0)), lane(Vector2(R, -2), Vector2(38, -6)), lane(Vector2(3, R), Vector2(8, 40)), lane(Vector2(2, -R + 0.4), Vector2(6, -38), 0.0, 6.0)]
	var hh = H.new()
	var sv := services()
	var t0 := Time.get_ticks_usec()
	hh.set_lanes(lanes, H.piazzas_of(sv))
	print("Open ground: %d points, built in %.1f ms" % [hh._p.size(), (Time.get_ticks_usec() - t0) / 1000.0])
	var places := {}                                           # name -> spot
	for i in 4:
		places["edge %d" % i] = [Vector2(-R, 0), Vector2(R, -2), Vector2(3, R), Vector2(2, -R + 0.4)][i]
	for i in 6:
		places["door %d" % i] = Vector2.from_angle(0.5 + i * 1.02) * (R + 1.2)
	for i in stalls.size():
		places["stall %d" % i] = stalls[i]
	places["well"] = Vector2.ZERO
	var names := places.keys()
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var none := 0
	var into := 0
	var longer := 0
	var worst := 0.0
	var sharp := 0
	var other := 0
	var blocks: Array = sv[0].blocks
	var walks := []
	t0 = Time.get_ticks_usec()
	for n in 200:
		var a: String = names[rng.randi() % names.size()]
		var b: String = names[rng.randi() % names.size()]
		while b == a:
			b = names[rng.randi() % names.size()]
		var p: PackedVector2Array = M.route(hh, places[a], places[b])
		if p.size() < 2:
			none += 1
			print("  no way from ", a, " to ", b)
			continue
		walks.append([a, b, p])
	print("Open ground: 200 walks in %.1f ms" % ((Time.get_ticks_usec() - t0) / 1000.0))
	for w in walks:
		var p: PackedVector2Array = w[2]
		var hit := false
		for i in range(1, p.size()):
			var L := p[i].distance_to(p[i - 1])
			for s in int(L / 0.1) + 1:
				for q in blocks:
					if Geometry2D.is_point_in_polygon(p[i - 1].lerp(p[i], minf(1.0, s * 0.1 / maxf(L, 0.001))), Geometry2D.offset_polygon(q, 0.25)[0]):
						hit = true
		if hit:
			into += 1
			print("  walks into something: ", w[0], " to ", w[1])
		for i in range(2, p.size()):
			if (p[i] - p[i - 1]).normalized().dot((p[i - 1] - p[i - 2]).normalized()) < 0.5 and p[i].distance_to(p[i - 1]) > 0.05 and p[i - 1].distance_to(p[i - 2]) > 0.05:
				sharp += 1
		var best := shortest(places[w[0]], places[w[1]], blocks)
		var mine := long(p) + p[0].distance_to(places[w[0]]) + p[-1].distance_to(places[w[1]])
		worst = maxf(worst, mine / best)
		if mine > best * 1.1:
			longer += 1
			print("  longer: %s to %s %.1f m, shortest %.1f" % [w[0], w[1], mine, best])
		var src: int = 0 if not (w[1].begins_with("stall") or w[1] == "well") else 1   # (the game always counts from the stall or well)
		var e: float = H.over(hh.effort_map(["x"], [{"kind": "x", "at": places[w[src]], "y": 0.0}]), hh.hooks(places[w[1 - src]], 0.0))
		if absf(e - mine) > maxf(1.0, mine * 0.15) + 3.0:
			other += 1
			print("  counted %.1f, walked %.1f: %s to %s" % [e, mine, w[0], w[1]])
	ok(none == 0, "every walk is found (%d are not)" % none)
	ok(into == 0, "nobody walks into anything (%d do)" % into)
	ok(longer == 0, "none is more than 10%% longer than the shortest clear way (%d are; the worst is %.0f%%)" % [longer, worst * 100.0 - 100.0])
	ok(sharp == 0, "no sharp corners (%d)" % sharp)
	ok(other == 0, "what is counted is what is walked (%d differ)" % other)
	print("Open ground: the worst walk is %.1f%% longer than the shortest clear way" % (worst * 100.0 - 100.0))
	# a stall taken away: some ways change, and all still hold
	var hh2 = H.new()
	hh2.set_lanes(lanes, H.piazzas_of(services(7)))
	var changed := 0
	var none2 := 0
	for w in walks:
		if w[0] == "stall 7" or w[1] == "stall 7":
			continue
		var p: PackedVector2Array = M.route(hh2, places[w[0]], places[w[1]])
		if p.size() < 2:
			none2 += 1
		elif absf(long(p) - long(w[2])) > 0.02:
			changed += 1
	ok(changed > 0 and none2 == 0, "with a stall gone, ways change (%d) and none is lost (%d)" % [changed, none2])
	# shut in: four stalls close round a spot
	var shut := services()
	shut[0].blocks.append_array([box(Vector2(-10, -4.5), 1.6, 0.3), box(Vector2(-10, -7.5), 1.6, 0.3), box(Vector2(-11.6, -6), 0.3, 1.6), box(Vector2(-8.4, -6), 0.3, 1.6)])
	var hh3 = H.new()
	hh3.set_lanes(lanes, H.piazzas_of(shut))
	ok(M.route(hh3, Vector2(-10, -6), Vector2.ZERO).size() >= 2 and O.walled.has(Vector2(-10, -6)), "a place that is shut in still finds a way, and it is noted")
	# a new stall may not shut anything in
	var P: Array = [[Vector2.ZERO, "well"], [Vector2(-R, 0), "lane"], [Vector2(R, -2), "lane"], [Vector2(-7, -3), "stall"]]
	var near_shut := {"at": Vector2.ZERO, "edge_r": R, "blocks": [box(Vector2(-10, -2), 2.8, 0.3), box(Vector2(-10, 2), 2.8, 0.3)]}
	ok(O.shut_by(near_shut, box(Vector2(-7.4, 0), 0.75, 1.5), P) == "lane", "a stall that would shut a lane's end off is refused")
	ok(O.shut_by(near_shut, box(Vector2(4, 4), 1.5, 0.75), P) == "", "one in the open is not")
	# a lane that ends half a metre above the paving is joined by steps: people yes, carts no
	var hh4 = H.new()
	hh4.set_lanes([lane(Vector2(-40, 0), Vector2(-R, 0)), lane(Vector2(R, 0), Vector2(38, 0), 0.5, 0.5)], H.piazzas_of(services()))
	ok(M.route(hh4, Vector2(-30, 0), Vector2(30, 0)).size() >= 2, "people take the steps")
	ok(M.route(hh4, Vector2(-30, 0), Vector2(30, 0), 0.2).is_empty(), "a cart does not")
	ok(M.route(hh4, Vector2(-30, 0), Vector2(-7, 1), 0.2).size() >= 2, "a cart crosses level paving to a stall")
	# a lane runs beside the paving 0.8 m above it, then climbs; a second lane, from its high end down on to the paving,
	# may not make the walk to the well longer
	var beside := lane(Vector2(30, 14.5), Vector2(0, 14.5), 0.8, 0.8)
	var climb := lane(Vector2(0, 14.5), Vector2(-10, 14.5), 0.8, 2.6)
	beside.pts.append_array(climb.pts.slice(1))
	beside.ys.append_array(climb.ys.slice(1))
	var home := [{"id": "a", "at": Vector2(25, 16), "y": 0.8}]
	var e1: float = H.new().house_efforts({"lanes": [beside], "houses": home, "services": services()}, ["water"]).water.a
	var e2: float = H.new().house_efforts({"lanes": [beside, lane(Vector2(-10, 14.5), Vector2(-7, 8), 2.6, 0.0)], "houses": home, "services": services()}, ["water"]).water.a
	ok(e1 < 100.0 and e2 < e1 + 1.0, "a second lane on to a piazza makes nobody's walk longer (%.1f, then %.1f)" % [e1, e2])
	# a piazza with a bay in it: nobody cuts across the bay
	var bay := PackedFloat32Array()
	for k in 48:
		bay.append(6.0 if k in [10, 11, 12, 13, 14] else R)
	var sv5 := [{"kind": "fountain", "at": Vector2.ZERO, "y": 0.0, "edge_r": R, "rim": bay, "blocks": []}]
	var hh5 = H.new()
	hh5.set_lanes([lane(Vector2(10, 40), Vector2.from_angle(TAU * 7 / 48.0) * R), lane(Vector2(-10, 40), Vector2.from_angle(TAU * 17 / 48.0) * R)], H.piazzas_of(sv5))
	var pb := M.route(hh5, Vector2.from_angle(TAU * 7 / 48.0) * (R - 0.5), Vector2.from_angle(TAU * 17 / 48.0) * (R - 0.5))
	var off := 0
	for i in range(1, pb.size()):
		for s in 11:
			var q := pb[i - 1].lerp(pb[i], s * 0.1)
			if hh5._grounds[0].away(q) > 0.3:
				off += 1
	ok(pb.size() > 2 and off == 0, "a way keeps to the paving round a bay in its edge (%d places off it)" % off)
	print("Open ground tests: %d checks, %d failed" % [checks, fails])
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--map="):
			_map(a.trim_prefix("--map="), walks, blocks)
	quit(1 if fails > 0 else 0)


func _map(path: String, walks: Array, blocks: Array) -> void:
	var s := "<svg xmlns='http://www.w3.org/2000/svg' width='1000' height='1000' viewBox='-16 -16 32 32'><rect x='-16' y='-16' width='32' height='32' fill='#8e9a6a'/><circle r='13' fill='#d9c9a5'/>"
	for q in blocks:
		s += "<polygon fill='#7b5b3f' points='%s'/>" % " ".join(Array(q).map(func(p): return "%.2f,%.2f" % [p.x, p.y]))
	for i in walks.size():
		s += "<polyline fill='none' stroke='hsl(%d,70%%,35%%)' stroke-width='0.07' points='%s'/>" % [i * 47 % 360, " ".join(Array(walks[i][2]).map(func(p): return "%.2f,%.2f" % [p.x, p.y]))]
	FileAccess.open(path, FileAccess.WRITE).store_string(s + "</svg>")
