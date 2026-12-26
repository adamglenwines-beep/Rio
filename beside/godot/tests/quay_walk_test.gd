extends SceneTree
## Q2 (stone and quay run): W1's test on a quay: a paved quay with a bend, bollards and heaps of gear on it, a lane at its height, a
## flight of steps from a higher lane, a piazza beside it reached by its stairs, a pier and a boat ramp. 200 walks between them:
## every one is found, none goes through anything or off the paving, and none is more than 10% longer than the shortest clear way.
## D3: the same on a quay whose edge is a curve, out round a point and in again.
##   godot --headless --path . -s tests/quay_walk_test.gd

const H := preload("res://scripts/households.gd")
const M := preload("res://scripts/movers.gd")
const O := preload("res://scripts/open_ground.gd")
const DECK := 1.2
var fails := 0
var checks := 0
var quay := PackedVector2Array([Vector2(0, 0), Vector2(18, 0), Vector2(30, -9), Vector2(36, -2), Vector2(28, 8), Vector2(20, 12), Vector2(0, 12)])


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("FAIL: ", what)


func box(at: Vector2, hx: float, hy: float, turn := 0.0) -> PackedVector2Array:
	var u := Vector2.from_angle(turn)
	var v := Vector2(-u.y, u.x)
	return PackedVector2Array([at - u * hx - v * hy, at + u * hx - v * hy, at + u * hx + v * hy, at - u * hx + v * hy])


func lane(pts: Array, ys: Array) -> Dictionary:
	var p := []
	var y := []
	for i in pts.size() - 1:
		var n := maxi(1, int(ceil((pts[i] as Vector2).distance_to(pts[i + 1]))))
		for k in n:
			p.append((pts[i] as Vector2).lerp(pts[i + 1], float(k) / n))
			y.append(lerpf(ys[i], ys[i + 1], float(k) / n))
	p.append(pts[-1])
	y.append(ys[-1])
	return {"pts": p, "ys": y}


func inside(p: Vector2, slack := 0.05) -> bool:
	return Geometry2D.is_point_in_polygon(p, quay) or Quay.away(Array(quay), p) <= slack


## The shortest clear way on its own: every corner tried from every other.
func shortest(a: Vector2, b: Vector2, blocks: Array) -> float:
	var big := []
	for p in blocks:
		big.append(Geometry2D.offset_polygon(Geometry2D.convex_hull(p), float(O.cfg.clear), Geometry2D.JOIN_MITER)[0])
	var free := func(p: Vector2, q: Vector2) -> bool:
		var L := p.distance_to(q)
		for s in range(1, int(L / 0.1)):
			var at := p.lerp(q, s * 0.1 / L)
			if not inside(at, 0.4) or big.any(func(w): return Geometry2D.is_point_in_polygon(at, w)):
				return false
		return true
	var pts := [a, b]
	for w in big:
		for p in Geometry2D.offset_polygon(w, 0.02, Geometry2D.JOIN_MITER)[0]:
			if inside(p):
				pts.append(p)
	for p in quay:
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
			if not done[i] and d < dist[i] and free.call(pts[c], pts[i]):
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
	Quay.ready()
	H.level_at = func(p: Vector2) -> float: return DECK if inside(p, 0.8) else 2.2
	var blocks := [box(Vector2(4, 1), 0.3, 0.3), box(Vector2(10, 1), 0.3, 0.3), box(Vector2(16, 1), 0.3, 0.3), box(Vector2(24, -3), 0.3, 0.3), box(Vector2(6, 10.8), 1.0, 0.6),
		box(Vector2(14, 10.8), 0.95, 0.5), box(Vector2(23, 9), 0.7, 0.5, -0.4), box(Vector2(12, 6), 1.8, 0.9, 0.5), box(Vector2(22, 2), 1.5, 1.0, -0.6)]
	var quay_ground := {"at": Vector2(16, 5), "y": DECK, "outline": quay, "blocks": blocks, "spots": PackedVector2Array(), "stairs": [], "level": float(Quay.cfg.walk.level), "far": false}
	var well := {"kind": "fountain", "at": Vector2(10, 26), "y": 2.2, "edge_r": 10.0, "blocks": [box(Vector2(10, 26), 1.6, 1.6)], "stairs": []}
	var lanes := [
		lane([Vector2(-30, 6), Vector2(-0.4, 6)], [DECK, DECK]),                                       # a lane at the deck's height
		lane([Vector2(60, 3), Vector2(37.5, 3), Vector2(33, 14)], [2.6, 2.4, 2.4]),                     # one a metre higher, past its end
		lane([Vector2(37.5, 3), Vector2(33.6, 1.0), Vector2(31.2, 0.0), Vector2(30.6, -0.3)], [2.4, 2.4, DECK, DECK]),   # ... with steps down
		lane([Vector2(10, 14.5), Vector2(10, 12.6), Vector2(10, 11.4)], [2.2, DECK, DECK]),             # the piazza's stairs
		lane([Vector2(8, -14), Vector2(8, 0), Vector2(8, 1.0)], [DECK, DECK, DECK]),                    # a pier
		lane([Vector2(28, -7.9), Vector2(28.6, -7.0)], [DECK, DECK])]                                   # a ramp's top
	var hh = H.new()
	hh.set_lanes(lanes, H.piazzas_of([well, {"kind": "quay", "at": Vector2(16, 5), "ground": quay_ground}]))
	ok(hh._grounds.size() == 2, "the quay is open ground beside the piazza")
	var on := {"lane": Vector2(-0.3, 6), "steps": Vector2(30.6, -0.3), "stairs": Vector2(10, 11.4), "pier": Vector2(8, 0.9), "ramp": Vector2(28.5, -7.1), "west": Vector2(1, 11), "corner": Vector2(35, -2), "middle": Vector2(17, 6), "back": Vector2(19, 11), "edge": Vector2(13, 0.5)}
	var worst := _walks(hh, on, blocks, 200, "")
	# all the way: the end of the pier to the well, over the quay and up the stairs; and to the higher lane by the steps
	var up := M.route(hh, Vector2(8, -13), Vector2(10, 23.5))
	ok(up.size() > 2 and Array(up).any(func(q): return q.distance_to(Vector2(10, 12.6)) < 1.0), "from the pier's end to the well by the stairs")
	ok(M.route(hh, Vector2(8, -13), Vector2(55, 3)).size() > 2, "and to the higher lane by the steps")
	ok(M.route(hh, Vector2(-25, 6), Vector2(28.5, -7.1), 0.2).size() > 2, "a cart comes by the level lane to the ramp")
	ok(M.route(hh, Vector2(-25, 6), Vector2(55, 3), 0.2).is_empty(), "but not up the steps")
	worst = maxf(worst, _curved())
	print("Quay walk tests: %d checks, %d failed (the worst walk %.1f%% longer than the shortest)" % [checks, fails, worst * 100.0 - 100.0])
	H.level_at = Callable()
	quit(1 if fails > 0 else 0)


## So many walks between the places in `on`; how much longer than the shortest clear way the worst of them was.
func _walks(hh, on: Dictionary, blocks: Array, many: int, what: String) -> float:
	var names := on.keys()
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var none := 0
	var into := 0
	var off := 0
	var longer := 0
	var worst := 0.0
	for n in many:
		var a: String = names[rng.randi() % names.size()]
		var b: String = names[rng.randi() % names.size()]
		while b == a:
			b = names[rng.randi() % names.size()]
		var p: PackedVector2Array = M.route(hh, on[a], on[b])
		if p.size() < 2:
			none += 1
			print("  no way: ", a, " to ", b)
			continue
		var hit := false
		var out := false
		for i in range(1, p.size()):
			var L := p[i].distance_to(p[i - 1])
			for s in int(L / 0.1) + 1:
				var q := p[i - 1].lerp(p[i], minf(1.0, s * 0.1 / maxf(L, 0.001)))
				out = out or not inside(q, 0.45)
				hit = hit or blocks.any(func(w): return Geometry2D.is_point_in_polygon(q, Geometry2D.offset_polygon(w, 0.25)[0]))
		if hit:
			into += 1
			print("  walks into something: ", a, " to ", b)
		if out:
			off += 1
			print("  off the paving: ", a, " to ", b)
		var best := shortest(on[a], on[b], blocks)
		var mine := long(p) + p[0].distance_to(on[a]) + p[-1].distance_to(on[b])
		worst = maxf(worst, mine / best)
		if mine > best * 1.1 + 0.05:
			longer += 1
			print("  longer: %s to %s %.1f m, shortest %.1f" % [a, b, mine, best])
	ok(none == 0, what + "every walk is found (%d are not)" % none)
	ok(into == 0, what + "nobody walks into anything (%d do)" % into)
	ok(off == 0, what + "nobody leaves the paving (%d do)" % off)
	ok(longer == 0, what + "none is more than 10%% longer than the shortest clear way (%d are; the worst %.0f%%)" % [longer, worst * 100.0 - 100.0])
	return worst


## D3: a curved quay: 34 m of edge out round a point and in again, bollards along it, gear behind, and a level lane at its back.
func _curved() -> float:
	var E := Quay.line([Vector2(0, 0), Vector2(10, -6), Vector2(20, -5), Vector2(29, 1)], [true, true, true])
	quay = PackedVector2Array(E.pts + [Vector2(29, 11), Vector2(0, 11)])
	var ring := Quay.outline(Array(quay))
	var L: Dictionary = Quay.runs(Array(quay), E.pts, 3.0, E.turns)[0]
	var blocks := []
	for k in 5:
		var e := Quay.spot(L, 3.0 + 6.0 * k)
		blocks.append(box((e[0] as Vector2) - (e[2] as Vector2) * 0.95, 0.3, 0.3))
	blocks.append_array([box(Vector2(7, 9.8), 1.0, 0.6), box(Vector2(22, 9.6), 0.95, 0.5), box(Vector2(13, 3), 1.8, 0.9, 0.5), box(Vector2(23, 3), 1.2, 0.8, -0.6)])
	var hh = H.new()
	var ground := {"at": Vector2(15, 3), "y": DECK, "outline": ring, "blocks": blocks, "spots": PackedVector2Array(), "stairs": [], "level": float(Quay.cfg.walk.level), "far": false}
	hh.set_lanes([lane([Vector2(-20, 7), Vector2(-0.4, 7)], [DECK, DECK])], H.piazzas_of([{"kind": "quay", "at": Vector2(15, 3), "ground": ground}]))
	ok(hh._grounds.size() == 1, "a curved quay is open ground")
	var on := {"lane": Vector2(-0.3, 7), "back": Vector2(15, 10), "corner": Vector2(28.2, 10.2), "end": Vector2(28.0, 1.6)}
	for k in 4:                                                # along the water, between the bollards
		var e := Quay.spot(L, 6.0 + 6.0 * k)
		on["edge%d" % k] = (e[0] as Vector2) - (e[2] as Vector2) * 0.8
	return _walks(hh, on, blocks, 120, "on a curved quay ")
