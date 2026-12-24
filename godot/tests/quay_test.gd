extends SceneTree
## Q1 (stone and quay run): the quay's rules on made-up shores. D3: curved edges, and edges a little out over the water.
##   godot --headless --path . -s tests/quay_test.gd

var checks := 0
var fails := 0


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("FAIL: ", what)


## A straight shore along y = 0: land at y > 0 rising `up` metres a metre, sea at y < 0.
func shore(up: float, stop := Callable()) -> Dictionary:
	return {"ground": func(p: Vector2) -> float: return p.y * (up if p.y > 0.0 else 0.15),
		"stop": func(p: Vector2) -> String: return str(stop.call(p)) if stop.is_valid() else ""}


func _init() -> void:
	Quay.ready()
	var W: Dictionary = Quay.cfg.words
	ok(PlotField.dock_length() > 5.0, "a pier's length is known before anything is drawn (a save with a pier on a quay asks for it at once)")
	var flat := Quay.plan([Vector2(0, -2), Vector2(20, -2)], 1.2, shore(0.1))
	ok(flat.why == "", "a gentle shore takes a quay: " + str(flat.why))
	ok(absf(float(flat.area) - 20.0 * 12.0) < 6.0, "it goes 12 m back at most (%.0f m2)" % float(flat.area))
	var turned := Quay.plan([Vector2(20, -2), Vector2(0, -2)], 1.2, shore(0.1))
	ok(absf(float(turned.area) - float(flat.area)) < 0.5, "whichever way it is drawn")
	var lane := Quay.plan([Vector2(0, -2), Vector2(20, -2)], 1.2, shore(0.1, func(p: Vector2) -> String: return "lane" if p.y > 6.0 and p.y < 10.0 else ""))
	ok(absf(float(lane.area) - 20.0 * 8.0) < 4.0, "it stops at a lane (%.0f m2)" % float(lane.area))
	var hill := Quay.plan([Vector2(0, -2), Vector2(20, -2)], 1.2, shore(0.33))
	ok(hill.why == "" and absf(float(hill.area) - 20.0 * 7.0) < 8.0, "it stops where the ground rises over the deck (%.0f m2)" % float(hill.area))
	var cut := Quay.plan([Vector2(0, -2), Vector2(20, -2)], 1.2, shore(0.33, func(p: Vector2) -> String: return "piazza" if p.y > 8.0 else ""))
	ok(float(cut.area) > float(hill.area) + 40.0, "but it cuts into the slope to reach a piazza (%.0f m2)" % float(cut.area))
	ok(Quay.plan([Vector2(0, -2), Vector2(20, -2)], 1.2, shore(3.0)).why == str(W.steep), "a cliff is refused")
	ok(Quay.plan([Vector2(0, -55), Vector2(20, -55)], 1.2, shore(0.1)).why == str(W.deep) % 8, "deep water is refused")
	ok(Quay.plan([Vector2(0, -20), Vector2(20, -20)], 1.2, shore(0.1)).why == str(W.out) % 16, "a quay out at sea is refused")
	ok(Quay.plan([Vector2(0, 19), Vector2(20, 19)], 1.2, shore(0.1)).why == str(W.inland) % 1.65, "a quay far inland is refused")
	ok(Quay.plan([Vector2(0, -2), Vector2(4, -2)], 1.2, shore(0.1)).why.contains("too short"), "a very short one is refused")
	ok(Quay.plan([Vector2(0, -2), Vector2(100, -2)], 1.2, shore(0.1)).why.contains("too long"), "a very long one is refused")
	ok(Quay.plan([Vector2(0, -2), Vector2(12, -2), Vector2(2, -4)], 1.2, shore(0.1)).why == str(W.sharp), "a sharp corner is refused")
	var house := [Vector2(8, 3), Vector2(13, 3), Vector2(13, 8), Vector2(8, 8)]
	var in_house := func(p: Vector2) -> String: return "house" if Geometry2D.is_point_in_polygon(p, PackedVector2Array(house)) else ""
	var by := Quay.plan([Vector2(0, -2), Vector2(20, -2)], 1.2, shore(0.1, in_house))
	ok(by.why == "", "it goes round a house")
	var over := false
	for q in Quay.parts(by.poly):
		for i in 20:
			for j in 20:
				var p := Vector2(8.1 + i * 0.25, 3.1 + j * 0.25)
				over = over or (in_house.call(p) != "" and Geometry2D.is_point_in_polygon(p, PackedVector2Array(q)))
	ok(not over, "and does not cover it")
	ok(Quay.plan([Vector2(0, 0), Vector2(20, 0)], 1.2, shore(0.1, func(p: Vector2) -> String: return "house" if absf(p.x - 10.0) < 2.0 else "")).why == str(W.crosses) % "house", "one that runs through a house is refused")
	var ramp := Quay.plan([Vector2(0, -2), Vector2(20, -2)], 1.2, shore(0.1, func(p: Vector2) -> String: return "boat ramp" if p.x > 17.0 else ""))
	ok(ramp.why == "" and absf((ramp.pts[-1] as Vector2).x - 17.0) < 0.25, "it stops cleanly beside a ramp (%s)" % str(ramp.pts[-1]))
	# bends, both ways, and what the pieces cover
	for bend: float in [6.0, -5.0]:
		var B := {"ground": func(p: Vector2) -> float: return (p.y - (bend * clampf(absf(p.x - 12.0) / 12.0, 0.0, 1.0) - bend)) * 0.12, "stop": func(_p: Vector2) -> String: return ""}
		var P := Quay.plan([Vector2(0, -1), Vector2(12, -1 - bend), Vector2(24, -1)], 1.2, B)
		ok(P.why == "", "a bend of %.0f m: %s" % [bend, str(P.why)])
		var sum := 0.0
		for q in Quay.parts(P.poly):
			sum += Quay.size(PackedVector2Array(q))
		ok(absf(sum - float(P.area)) < 0.5, "its pieces make the whole (%.1f of %.1f)" % [sum, float(P.area)])
		ok(P.pts.all(func(q): return (P.poly as Array).has(q)), "its corners are where they were clicked")
		ok(not Geometry2D.triangulate_polygon(PackedVector2Array(P.poly)).is_empty(), "it can be paved")
		ok(str(Quay.plan([Vector2(0, -1), Vector2(12, -1 - bend), Vector2(24, -1)], 1.2, B)) == str(P), "and is the same every time")
	_as_before()
	_lines(W)
	_curves(W)
	_out(W)
	_side_by_side()
	_steps_down()
	_fewer_limits(W)
	_any_shore()
	var c := Quay.cost(256.0)
	ok(int(c.stone) == 26 and int(c.coin) == 77, "price of 256 m2: %s" % str(c))
	ok(int(Quay.back(c, 0.5).stone) == 13, "half comes back")
	print("Quay tests: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)


## D3: straight quays come out as in v1.339: its own figures for six of them.
func _as_before() -> void:
	var lane := func(p: Vector2) -> String: return "lane" if p.y > 6.0 and p.y < 10.0 else ""
	var house := func(p: Vector2) -> String: return "house" if Rect2(8, 3, 5, 5).has_point(p) else ""
	var two := [Vector2(0, -2), Vector2(20, -2)]
	for e in [[two, shore(0.1), 240.23, 4], [two, shore(0.33), 133.19, 4], [two, shore(0.1, lane), 160.10, 4], [two, shore(0.1, house), 189.07, 10],
			[[Vector2(0, -1), Vector2(12, -5), Vector2(24, -3)], shore(0.12), 262.26, 6], [[Vector2(0, -5), Vector2(12, -1), Vector2(18, -6), Vector2(30, -4)], shore(0.12, lane), 307.01, 14]]:
		var straight := []
		straight.resize(e[0].size() - 1)
		straight.fill(false)
		var E := Quay.line(e[0], straight)
		ok(str(E.pts) == str(e[0]) and E.turns == range(1, e[0].size() - 1), "straight: the edge is what was clicked, a corner at each click")
		var P := Quay.plan(E.pts, 1.2, e[1], E.turns)
		ok(P.why == "" and absf(float(P.area) - float(e[2])) < 0.02 and P.poly.size() == int(e[3]), "straight quays are as in v1.339 (%.2f m2, was %.2f)" % [float(P.area), float(e[2])])


## The sharpest bend between two pieces of a line that is not one of its corners, degrees; and its shortest piece.
func bends(E: Dictionary) -> Array:
	var worst := 0.0
	var least := INF
	for i in E.pts.size() - 1:
		least = minf(least, (E.pts[i] as Vector2).distance_to(E.pts[i + 1]))
		if i > 0 and not E.turns.has(i):
			worst = maxf(worst, rad_to_deg(absf(((E.pts[i] as Vector2) - E.pts[i - 1]).angle_to((E.pts[i + 1] as Vector2) - E.pts[i]))))
	return [worst, least]


## D3: the edge that clicks make.
func _lines(W: Dictionary) -> void:
	# clicks on a circle: the edge follows it, through every click
	for r: float in [9.0, 20.0, -14.0]:
		var clicks := []
		for k in 4:
			clicks.append(Vector2(0, r).rotated(-0.5 * signf(r) * k + 0.8) * Vector2(1, 1) if absf(r) < 12.0 else Vector2(0, r).rotated(0.4 * k))
		var E := Quay.line(clicks, [true, true, true])
		ok(clicks.all(func(q): return E.pts.has(q)) and E.turns.is_empty(), "a curve of %.0f m runs through every click, without a corner" % r)
		ok(bends(E)[0] < 5.0 and bends(E)[1] > 0.3, "in short pieces that hardly bend (%.1f degrees at most, none under %.2f m)" % bends(E))
		ok((E.pts as Array).all(func(q): return absf((q as Vector2).length() - absf(r)) < absf(r) * 0.012), "and it is round")
		var back := clicks.duplicate()
		back.reverse()
		var B := Quay.line(back, [true, true, true])
		var same: bool = B.pts.size() == E.pts.size()
		for i in E.pts.size():
			same = same and (E.pts[i] as Vector2).distance_to(B.pts[B.pts.size() - 1 - i]) < 0.02
		ok(same, "whichever way it is drawn")
	# a sharp corner stays one
	var at := func(deg: float) -> Array: return [Vector2(0, 0), Vector2(10, 0), Vector2(10, 0) + Vector2.from_angle(deg_to_rad(deg)) * 10.0]
	ok(Quay.line(at.call(55.0), [true, true]).turns.is_empty(), "a bend of 55 degrees is rounded")
	ok(Quay.line(at.call(65.0), [true, true]).turns.size() == 1 and Quay.line(at.call(65.0), [true, true]).pts.size() == 3, "one of 65 stays a corner")
	ok(Quay.line(at.call(20.0), [false, false]).turns == [1], "between two straight stretches every bend is a corner")
	# straight, then a curve: it leaves in the direction of the straight one
	var E := Quay.line([Vector2(0, 0), Vector2(10, 0), Vector2(18, 4)], [false, true])
	ok(E.pts[1] == Vector2(10, 0) and E.turns.is_empty() and absf((E.pts[1] as Vector2).direction_to(E.pts[2]).angle()) < deg_to_rad(4.5), "a curve goes on from a straight stretch without a kink")
	ok(E.pts.size() > 6, "and then bends")
	ok(Quay.line([Vector2(0, 0), Vector2(10, 0)], [true]).pts.size() == 2, "a curve with nothing to bend round is straight")
	ok(Quay.line([], []).pts.is_empty() and Quay.line([Vector2(3, 3)], []).pts.size() == 1, "one click is no edge yet")
	# an edge across itself
	var knot := [Vector2(0, -2), Vector2(16, -2), Vector2(16, -8), Vector2(8, -8), Vector2(8, 3)]
	ok(Quay.plan(knot, 1.2, shore(0.1)).why == str(W.loops), "an edge that runs across itself is refused: " + str(Quay.plan(knot, 1.2, shore(0.1)).why))


## D3: curved quays on a curved shore: out round a cape and in round a bay.
func _curves(W: Dictionary) -> void:
	for r: float in [30.0, 16.0, -30.0, -18.0]:
		var side := signf(r)                                    # a cape: land inside the circle; a bay: land outside it
		var R := absf(r)
		var land := func(p: Vector2) -> float:
			var d := (R - p.length()) * side
			return d * (0.1 if d > 0.0 else 0.15)
		var B := {"ground": land, "stop": func(_p: Vector2) -> String: return ""}
		var clicks := []
		for k in 4:
			clicks.append(Vector2(R + 2.0 * side, 0).rotated((k - 1.5) * 9.0 / R))
		var E := Quay.line(clicks, [true, true, true])
		var P := Quay.plan(E.pts, 1.2, B, E.turns)
		var name := "%s of %.0f m" % ["a cape" if side > 0.0 else "a bay", R]
		ok(P.why == "" and P.turns.is_empty(), "%s takes a curved quay: %s" % [name, str(P.why)])
		var poly := PackedVector2Array(P.poly)
		var ring := 0.5 * float(P.len) / (R + 2.0 * side) * absf(pow(R + 2.0 * side, 2.0) - pow(R - 10.0 * side, 2.0))   # a piece of a ring 12 m deep
		ok(absf(float(P.area) - ring) < ring * 0.06, "%s: paved 12 m back all along (%.0f m2, %.0f expected)" % [name, float(P.area), ring])
		ok((P.pts as Array).all(func(q): return poly.has(q)), "%s: its outline runs along the edge" % name)
		ok(not Geometry2D.triangulate_polygon(poly).is_empty(), "%s: it can be paved" % name)
		var sum := 0.0
		for q in Quay.parts(P.poly):
			sum += Quay.size(PackedVector2Array(q))
		ok(absf(sum - float(P.area)) < 1.5, "%s: its pieces make the whole (%.1f of %.1f)" % [name, sum, float(P.area)])
		ok(Quay.outline(P.poly).size() < P.poly.size() * 0.75, "%s: plainer for ways and foam (%d points of %d)" % [name, Quay.outline(P.poly).size(), P.poly.size()])
		# one run, that knows its places
		var runs := Quay.runs(P.poly, P.pts, 3.0, P.turns)
		ok(runs.size() == 1 and absf(float(runs[0].len) - float(P.len)) < 0.05, "%s: one run from end to end" % name)
		var good := true
		for k in 21:
			var e := Quay.spot(runs[0], float(P.len) * k / 20.0)
			good = good and absf((e[0] as Vector2).length() - R - 2.0 * side) < 0.1 and (e[2] as Vector2).dot((e[0] as Vector2).normalized()) * side > 0.998 and absf((e[1] as Vector2).dot(e[2])) < 0.001
			var n := Quay.nearest(runs[0], (e[0] as Vector2) + (e[2] as Vector2) * 1.5)
			good = good and absf(n[0] - 1.5) < 0.05 and absf(n[1] - float(P.len) * k / 20.0) < 0.3
		ok(good, "%s: every place on it looks straight out to sea" % name)
		var b := Quay.beside(runs[0], float(P.len) * 0.5, 13.0)
		var bow := (R + 2.0 * side) * (1.0 - cos(6.5 / (R + 2.0 * side)))
		ok(absf(float(b[3]) - bow) < 0.06, "%s: over 13 m it strays %.2f m from straight (%.2f)" % [name, float(b[3]), bow])
		ok(Piers.dist(runs[0], (Quay.spot(runs[0], 5.0)[0] as Vector2) + (Quay.spot(runs[0], 5.0)[2] as Vector2) * 4.0) > 3.8 and Piers.shapes(runs[0], 0.3).size() == runs[0].few.size() - 1, "%s: boats keep off all of it" % name)
	# its end drawn back from a boat ramp, along the curve; a corner further on keeps its number
	var E := Quay.line([Vector2(0, -2), Vector2(9, -4), Vector2(18, -4), Vector2(20, 2)], [true, true, false])
	ok(E.turns.size() == 1, "a curve and then a corner")
	var P := Quay.plan(E.pts, 1.2, shore(0.1, func(p: Vector2) -> String: return "boat ramp" if p.x < 3.0 else ""), E.turns)
	ok(P.why == "" and absf((P.pts[0] as Vector2).x - 3.0) < 0.3 and P.turns.size() == 1 and (P.pts[P.turns[0]] as Vector2).is_equal_approx(Vector2(18, -4)), "trimmed at a ramp it keeps its curve and its corner: %s %s" % [str(P.why), str(P.turns)])
	ok(Quay.runs(P.poly, P.pts, 3.0, P.turns).size() == 2, "and has two runs")
	ok(W.has("curved") and W.has("straight"), "both ways have their words")


## D3: a little out over the water, filled and paved back to the shore.
func _out(W: Dictionary) -> void:
	for far: float in [6.0, 9.5, 15.5]:
		var P := Quay.plan([Vector2(0, -far), Vector2(24, -far)], 1.2, shore(0.05))
		ok(P.why == "", "%.1f m out from the land is fine: %s" % [far, str(P.why)])
		ok(absf(float(P.area) - 24.0 * maxf(12.0, far + 4.0)) < 9.0, "it is paved back on to the shore (%.0f m2)" % float(P.area))
	ok(Quay.plan([Vector2(0, -17.5), Vector2(24, -17.5)], 1.2, shore(0.05)).why == str(W.out) % 16, "17.5 m is too far")
	ok(Quay.plan([Vector2(0, -2), Vector2(24, -17.5)], 1.2, shore(0.05)).why == str(W.out) % 16, "even at one end")
	var drop := {"ground": func(p: Vector2) -> float: return p.y * (0.05 if p.y > -5.0 else 1.0), "stop": func(_p: Vector2) -> String: return ""}
	ok(Quay.plan([Vector2(0, -4), Vector2(24, -4)], 1.2, drop).why == "" and Quay.plan([Vector2(0, -14), Vector2(24, -14)], 1.2, drop).why == str(W.deep) % 8, "deep water stops it sooner")
	# out from the shore, along, and back: straight and curved
	for c: bool in [false, true]:
		var clicks := [Vector2(0, 0.4), Vector2(0, -8), Vector2(18, -8), Vector2(18, 0.4)] if not c else [Vector2(0, 0.4), Vector2(5, -6), Vector2(13, -6), Vector2(18, 0.4)]
		var E := Quay.line(clicks, [c, c, c])
		for flip in 2:
			var pts: Array = E.pts.duplicate()
			var turns: Array = E.turns.duplicate()
			if flip == 1:
				pts.reverse()
				turns = turns.map(func(i): return pts.size() - 1 - int(i))
				turns.sort()
			var P := Quay.plan(pts, 1.2, shore(0.05), turns)
			var poly := PackedVector2Array(P.poly)
			ok(P.why == "", "a quay drawn out, along and back%s: %s" % [", curved" if c else "", str(P.why)])
			ok(Geometry2D.is_point_in_polygon(Vector2(9, -5), poly) and Geometry2D.is_point_in_polygon(Vector2(9, 2), poly), "is filled from its edge to the shore")
			var beyond := Array(poly).filter(func(q): return q.y < -0.6 and (q.x < -0.3 or q.x > 18.3))
			ok(beyond.is_empty(), "and nothing of it stands outside what was drawn (%s)" % str(beyond))
			ok((P.pts as Array).all(func(q): return poly.has(q)), "its outline runs along all of the edge, end to end")
			ok(not Geometry2D.triangulate_polygon(poly).is_empty(), "and it can be paved (%.0f m2)" % float(P.area))
	# a house stands at one corner of it: the last bit of its side is left off
	var close := func(p: Vector2) -> String: return "house" if Rect2(14, -3, 3.9, 9).has_point(p) else ""
	var B := Quay.plan([Vector2(0, 0.4), Vector2(0, -8), Vector2(18, -8), Vector2(18, 0.4)], 1.2, shore(0.05, close))
	ok(B.why == "" and absf((B.pts[-1] as Vector2).y + 3.0) < 0.5 and B.pts[-1].x == 18.0, "no bare edge beside a house: its side ends there (%s) %s" % [str(B.pts[-1]), str(B.why)])
	ok(Geometry2D.offset_polygon(PackedVector2Array(B.poly), -0.1).size() == 1 and (B.pts as Array).all(func(q): return B.poly.has(q)), "and no sliver of paving either")
	# a small horn, and an edge that comes and goes: one whole piece of paving, no slots in it
	for clicks: Array in [[Vector2(0, 0.2), Vector2(4, -6), Vector2(8, 0.2)], [Vector2(0, -1), Vector2(8, -6), Vector2(16, -2), Vector2(24, -7), Vector2(32, -1)]]:
		var all := []
		all.resize(clicks.size() - 1)
		all.fill(true)
		var E := Quay.line(clicks, all)
		var P := Quay.plan(E.pts, 1.2, shore(0.05), E.turns)
		var poly := PackedVector2Array(P.poly)
		ok(P.why == "", "%d clicks out and in: %s" % [clicks.size(), str(P.why)])
		var rough := size_of(Geometry2D.convex_hull(poly))
		var shut := Geometry2D.offset_polygon(Geometry2D.offset_polygon(poly, 0.8, Geometry2D.JOIN_ROUND)[0], -0.8, Geometry2D.JOIN_ROUND)[0]
		ok(size_of(shut) - float(P.area) < 1.2, "without a slot in its paving (%.1f of %.1f m2, hull %.0f)" % [float(P.area), size_of(shut), rough])
	# a straight mole: land near its start, but none behind it
	var mole := Quay.plan([Vector2(0, 0.3), Vector2(0, -9)], 1.2, shore(0.05))
	ok(mole.why == str(W.afloat), "one with only water behind it is refused: " + str(mole.why))


## A second quay drawn on from the end of one that stands, at an angle to it: no wedge of water between the two.
func _side_by_side() -> void:
	var first := PackedVector2Array(Quay.plan([Vector2(0, -2), Vector2(20, -2)], 1.2, shore(0.05)).poly)
	var stop := func(p: Vector2) -> String: return "quay" if Geometry2D.is_point_in_polygon(p, first) else ""
	for turn: float in [-50.0, -25.0, 0.0, 25.0]:                 # out from the land more and more, straight on, back towards it
		for ends in 2:
			var a := Vector2(20, -2)
			var b := a + Vector2.from_angle(deg_to_rad(turn)) * 10.0
			if ends == 1:                                            # the same at its other end, and drawn the other way round
				a.x = 0.0
				b.x = 20.0 - b.x
			for way in 2:
				var P := Quay.plan([a, b] if way == 0 else [b, a], 1.2, shore(0.05, stop))
				var what := "%.0f degrees at its %s, drawn %s it" % [turn, "end" if ends == 0 else "beginning", "from" if way == 0 else "towards"]
				ok(P.why == "", "a quay on from another, %s: %s" % [what, str(P.why)])
				var poly := PackedVector2Array(P.poly)
				var both := Geometry2D.merge_polygons(Geometry2D.offset_polygon(first, 0.06, Geometry2D.JOIN_MITER)[0], Geometry2D.offset_polygon(poly, 0.06, Geometry2D.JOIN_MITER)[0])
				ok(both.size() == 1, "one whole piece with it, nothing open between: " + what)
				var over := 0.0
				for q in Geometry2D.intersect_polygons(first, poly):
					over += size_of(q)
				ok(over < 0.5, "and not over it (%.2f m2): %s" % [over, what])
				var bare := 0
				for k in 8:                                             # along the first one's side, from just behind the sea edge
					var q := a + Vector2(0.25 if ends == 0 else -0.25, 0.4 + k * 1.2)
					if q.y > (b.y - a.y) / absf(b.x - a.x) * 0.25 + a.y + 0.1 and not Geometry2D.is_point_in_polygon(q, Geometry2D.offset_polygon(poly, 0.1)[0]):
						bare += 1
				ok(bare == 0, "paved right up to its side (%d bare): %s" % [bare, what])
				ok((P.pts as Array).any(func(q): return q.distance_to(a) < 0.15), "and its edge begins where the other's ends: " + what)


## A lane that ends at the back of a quay, higher than it: steps down on to the paving, easy ones where there is room, steeper and
## narrower ones where there is little, and none on a ledge.
func _steps_down() -> void:
	var Q := QuayTool.new(null)
	var K: Dictionary = Quay.cfg.walk
	for ragged: float in [0.0, 0.2]:
		for deep: float in [8.0, 3.4, 2.7, 1.5]:
			var poly := [Vector2(0, 0), Vector2(20, 0)]             # the sea at y = 0, the paving so deep, its back edge even or ragged
			for k in 41:
				poly.append(Vector2(20.0 - k * 0.5, deep + (ragged if k % 2 == 1 else 0.0)))
			var s := {"poly": poly, "y_deck": 1.2}
			var ring := QuayStone.fine(QuayStone.outward(PackedVector2Array(poly)), 0.5)
			var at_ := []
			for i in ring.size():
				var p := (ring[i] + ring[(i + 1) % ring.size()]) * 0.5
				var t := (ring[(i + 1) % ring.size()] - ring[i]).normalized()
				if p.y > deep - 0.01 and absf(p.x - 10.0) < 2.0:
					at_.append([p, Vector2(t.y, -t.x), 2.15, Vector2(10, deep + 0.4), i])
			var w: Dictionary = Q._flight(s, at_, [])
			var what := "paving %.1f m deep%s" % [deep, ", ragged behind" if ragged > 0.0 else ""]
			if deep < 2.0:
				ok(w.is_empty(), "no steps on a ledge: " + what)
				continue
			ok(not w.is_empty(), "steps down from a lane: " + what)
			if w.is_empty():
				continue
			var foot: Vector2 = (w.top as Vector2) + (w["in"] as Vector2) * (float(w.long) + 0.45)
			ok(Geometry2D.is_point_in_polygon(foot, PackedVector2Array(poly)), "with room to step off: " + what)
			ok((w["in"] as Vector2).dot(Vector2(0, -1)) > 0.95, "square to the edge as a whole: " + what)
			ok(float(w.half) == float(K.half) and int(w.n) == 5 and absf(float(w.long) - 5 * float(K.tread)) < 0.01 if deep > 5.0 else 0.95 / int(w.n) <= float(K.rise_most) + 0.001, "easy where there is room, else never too steep: " + what)


func size_of(p: PackedVector2Array) -> float:
	return Quay.size(p)


## G7 (Adam, 25 Dec 2026): further from the water on the land side, further out, against steeper banks, and drawn on from a quay that stands.
func _fewer_limits(W: Dictionary) -> void:
	var set_back := Quay.plan([Vector2(0, 11), Vector2(24, 11)], 1.2, shore(0.1))
	ok(set_back.why == "" and absf(float(set_back.area) - 24.0 * 5.4) < 12.0, "an edge 11 m from the water, on ground 1.1 m over it (%.0f m2) %s" % [float(set_back.area), str(set_back.why)])
	ok((set_back.poly as Array).all(func(q): return q.y > 10.9), "its paving lies behind that edge, none in front of it")
	var high := Quay.plan([Vector2(0, 16), Vector2(24, 16)], 1.2, shore(0.1))
	ok(high.why == "" and float(high.area) > 24.0 * 2.9, "on ground a little higher than its paving it is dug in (%.0f m2) %s" % [float(high.area), str(high.why)])
	# drawn from far up on the land down to the shore, along, and up again: what is too high is left off at both ends
	for up: float in [0.1, 0.3]:
		var P := Quay.plan([Vector2(0, 9), Vector2(0, -6), Vector2(20, -6), Vector2(20, 9)].map(func(q): return Vector2(q.x, q.y if q.y < 0.0 else q.y * 0.3 / up)), 1.2, shore(up))
		ok(P.why == "", "from up on the land, slope %.1f: %s" % [up, str(P.why)])
		var top := 1.65 / up
		ok(absf(P.pts[0].y - top) < 0.3 and absf(P.pts[-1].y - top) < 0.3, "its sides end where the ground stands 1.65 m over the water (%.1f and %.1f m up, wanted %.1f)" % [P.pts[0].y, P.pts[-1].y, top])
		ok(Geometry2D.is_point_in_polygon(Vector2(10, -5), PackedVector2Array(P.poly)) and Geometry2D.is_point_in_polygon(Vector2(10, 2), PackedVector2Array(P.poly)), "and it is paved between them")
	# a click that will not do is taken as the nearest place that will
	var g: Callable = shore(0.1).ground
	for e in [[Vector2(10, 5), Vector2(10, 5), "a place that will do stays"], [Vector2(10, -15), Vector2(10, -15), "out over the water too"], [Vector2(10, 30), Vector2(10, 10), "from too far up the land down to the shore"],
			[Vector2(10, -30), Vector2(10, -15.5), "from too far out in towards the land"], [Vector2(10, 90), Vector2(10, 90), "none within reach: as clicked"]]:
		var q := Quay.to_shore(e[0], g)
		ok(q.distance_to(e[1]) < 0.6, "%s: %s" % [e[2], str(q)])
	var steep_sea := func(p: Vector2) -> float: return p.y * (0.1 if p.y > 0.0 else 0.8)
	ok(Quay.to_shore(Vector2(10, -14), steep_sea).distance_to(Vector2(10, -9.9)) < 0.4, "from too deep in to where it is 8 m deep: %s" % str(Quay.to_shore(Vector2(10, -14), steep_sea)))
	# a steep bank: the paving is dug into it, as deep as a wall may hold the ground back
	var bank := Quay.plan([Vector2(0, 0), Vector2(20, 0)], 1.2, shore(1.0))
	ok(bank.why == "" and float(bank.area) > 20.0 * 2.3 and float(bank.area) < 20.0 * 3.1, "a bank of 45 degrees takes a narrow quay (%.0f m2) %s" % [float(bank.area), str(bank.why)])
	var foot := {"ground": func(p: Vector2) -> float: return 12.0 if p.y > 2.0 else (p.y - 2.0) * 0.4, "stop": func(_p: Vector2) -> String: return ""}
	var under := Quay.plan([Vector2(0, -4), Vector2(20, -4)], 1.2, foot)
	ok(under.why == "" and absf(float(under.area) - 20.0 * 6.0) < 12.0, "at the foot of a cliff it goes back to the rock (%.0f m2) %s" % [float(under.area), str(under.why)])
	ok(Quay.plan([Vector2(0, 1), Vector2(20, 1)], 1.2, foot).why == str(W.steep), "with no room before the cliff it is refused")
	# from the middle of a quay that stands, out at its side
	var old := PackedVector2Array([Vector2(-30, -2), Vector2(0, -2), Vector2(0, 10), Vector2(-30, 10)])
	var by := shore(0.1, func(p: Vector2) -> String: return "quay" if Geometry2D.is_point_in_polygon(p, old) else "")
	var on := Quay.plan([Vector2(-9, 0), Vector2(18, -1)], 1.2, by)
	ok(on.why == "" and absf((on.pts[0] as Vector2).x) < 0.3, "drawn on from the middle of a quay it begins at that quay's side (%s) %s" % [str(on.pts[0]), str(on.why)])
	ok(Geometry2D.intersect_polygons(PackedVector2Array(on.poly), Geometry2D.offset_polygon(old, -0.15)[0]).is_empty(), "and does not lie over it")
	# and square out from its front, then along: either way round, and out and back to it
	for e: Array in [[Vector2(-15, 4), Vector2(-15, -10), Vector2(3, -10)], [Vector2(-15, 4), Vector2(-15, -10), Vector2(-32, -10)], [Vector2(-22, 4), Vector2(-22, -9), Vector2(-8, -9), Vector2(-8, 4)]]:
		for corners: Array in [range(1, e.size() - 1), []]:
			var out := Quay.plan(e, 1.2, by, corners)
			ok(out.why == "", "from the middle of a quay straight out and along %s: %s" % [str(e), str(out.why)])
			if out.why != "":
				continue
			ok(absf((out.pts[0] as Vector2).y + 2.0) < 0.3, "it begins at that quay's front (%s)" % str(out.pts[0]))
			ok(Geometry2D.intersect_polygons(PackedVector2Array(out.poly), Geometry2D.offset_polygon(old, -0.15)[0]).is_empty(), "and does not lie over it")
			ok(float(out.area) > 60.0 and _between_them(out.poly, old), "with paving all the way from its front to that quay (%.0f m2)" % float(out.area))


## Is there paving on both sides of the seam between a new quay and one that stands, along most of it?
func _between_them(poly: Array, old: PackedVector2Array) -> bool:
	var beside := 0.0
	for k in 120:
		beside += 0.25 * int(Quay.away(poly, Vector2(-30.0 + k * 0.25, -2.15)) == 0.0 and Geometry2D.is_point_in_polygon(Vector2(-29.9 + k * 0.245, -1.9), old))
	return beside > 6.0


## G7: a few hundred edges drawn at random on crooked shores: whatever is not refused is one whole piece of paving with the edge along it,
## nothing in front of the edge, and nothing over what stands there.
func _any_shore() -> void:
	var rng := RandomNumberGenerator.new()
	var built := 0
	var bad := {}
	var slow := 0.0
	for n in 400:
		rng.seed = hash([n, "any shore"])
		var slope := rng.randf_range(0.04, 0.9)
		var deep := rng.randf_range(0.05, 0.5)
		var wave := rng.randf_range(0.0, 4.0)
		var turn := rng.randf_range(0.08, 0.3)
		var hx := rng.randf_range(4.0, 30.0)
		var hy := rng.randf_range(5.0, 14.0)
		var ground := func(p: Vector2) -> float:
			var y := p.y + sin(p.x * turn) * wave
			return y * (slope if y > 0.0 else deep)
		var stands := Rect2(hx, hy, 7, 7)
		var stop := func(p: Vector2) -> String: return "house" if stands.has_point(p) else ""
		var clicks := [Vector2(rng.randf_range(0.0, 6.0), rng.randf_range(-14.0, 12.0))]
		var bent := []
		for k in rng.randi_range(1, 4):
			clicks.append((clicks[-1] as Vector2) + Vector2(rng.randf_range(3.0, 16.0), 0).rotated(rng.randf_range(-1.3, 1.3)))
			bent.append(rng.randf() < 0.6)
		var E := Quay.line(clicks, bent)
		var t := Time.get_ticks_usec()
		var P := Quay.plan(E.pts, 1.2, {"ground": ground, "stop": stop}, E.turns)
		slow = maxf(slow, (Time.get_ticks_usec() - t) / 1000.0)
		if P.why != "":
			continue
		built += 1
		var poly := PackedVector2Array(P.poly)
		var why := ""
		if Geometry2D.triangulate_polygon(poly).is_empty():
			why = "it cannot be paved"
		elif not (P.pts as Array).all(func(q): return Quay.on_edge(q, Array(poly) + [poly[0]], 0.4)):
			why = "part of its edge has no paving behind it"
		elif Geometry2D.intersect_polygons(poly, PackedVector2Array([stands.position, stands.position + Vector2(7, 0), stands.end, stands.position + Vector2(0, 7)])).any(func(q): return size_of(q) > 0.4):
			why = "it lies over the house"
		else:
			for q in poly:
				if absf(q.x) > 200.0 or absf(q.y) > 200.0:
					why = "it runs off into the distance"
				if float(ground.call(q)) > 1.2 + 1.75 + 0.6:
					why = "it is dug in too deep (%.1f m)" % float(ground.call(q))
		if why != "":
			bad[why] = bad.get(why, []) + [n]
	ok(bad.is_empty(), "of %d quays on crooked shores: %s" % [built, str(bad)])
	ok(built > 120, "a good share of them may be built (%d of 400)" % built)
	print("Quay tests: %d of 400 random edges may be built; the longest plan took %.0f ms" % [built, slow])
