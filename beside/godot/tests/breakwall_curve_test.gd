extends SceneTree
## BW1 (28 Dec 2026): curved breakwalls and the places where a pier leaves one. Rules only.
##   godot --headless --path godot -s tests/breakwall_curve_test.gd
var n := 0
var bad := 0


func ok(c: bool, what: String) -> void:
	n += 1
	if not c:
		bad += 1
		print("FAIL: ", what)


func _init() -> void:
	Breakwall.ready()
	BreakwallStone.ready()
	Piers.ready()
	Quay.ready()
	_line()
	_boulders()
	_join()
	print("breakwall_curve_test: %d checks, %d failed" % [n, bad])
	quit(1 if bad > 0 else 0)


const ARC := [Vector2(0, 0), Vector2(20, 2), Vector2(34, 14), Vector2(38, 32)]


func _line() -> void:
	var W: Dictionary = Breakwall.cfg.words
	var sea := func(q: Vector2) -> float: return 1.0 - q.x * 0.5 if q.x < 12.0 else -5.0
	ok(Breakwall.line(ARC, [false, false, false]) == Array(ARC), "straight from click to click, as before")
	var L := Breakwall.line(ARC, [true, true, true])
	ok(L.size() > 12 and L[0] == ARC[0] and L[-1] == ARC[3], "a curve through the clicks (%d points)" % L.size())
	ok(ARC.all(func(q): return Breakwall.dist(L, q) < 0.01), "it goes through each of them")
	ok(Breakwall.why(L, sea, [], true, ARC) == "", "it may be built (%s)" % Breakwall.why(L, sea, [], true, ARC))
	ok(Breakwall.length(L) > Breakwall.length(ARC), "and its price goes by its own length")
	# what stands there, for boats: no hole between two pieces, on neither side; and nothing far off
	for side: float in [1.0, -1.0]:
		for by: float in [0.0, 2.5]:
			for bends: Array in [[true, true, true], [true, true, false], [false, true, true]]:
				var M := Breakwall.line(ARC, bends)
				var sh := Breakwall.shapes(M, by)
				var holes := 0
				var out := 0
				var edge := BreakwallStone.beside(PackedVector2Array(M), (2.0 + by - 0.2) * side)
				for i in range(1, edge.size()):
					for k in 4:
						holes += 0 if sh.any(func(p): return Geometry2D.is_point_in_polygon(edge[i - 1].lerp(edge[i], (k + 0.37) / 4.0), PackedVector2Array(p))) else 1
				for p in sh:
					for q in p:
						out += 1 if Breakwall.dist(M, q) > (2.0 + by) * 1.6 else 0
				ok(holes == 0 and out == 0, "its outline %.1f m wider is whole (%d holes, %d corners too far out)" % [by, holes, out])
	ok(Breakwall.shapes(L).size() < L.size() * 0.6, "few pieces for the boats' ways (%d of %d)" % [Breakwall.shapes(L).size(), L.size()])
	# too tight, into itself
	var hook := [Vector2(0, 0), Vector2(12, 0), Vector2(14.1, 3.45)]
	ok(Breakwall.why(Breakwall.line(hook, [false, true]), func(_q): return -4.0, [], true, hook) == str(W.tight), "a hook too tight for the stones is refused")
	var ring := [Vector2(0, 0), Vector2(20, 0), Vector2(30, 14), Vector2(18, 26), Vector2(8, 14), Vector2(12, 1)]
	ok(Breakwall.why(Breakwall.line(ring, [true, true, true, true, true]), func(_q): return -4.0, [], true, ring) == str(W.itself), "nor does one run into itself")
	ok(not Breakwall.meets_itself([Vector2(0, 0), Vector2(0, 24), Vector2(12, 24)]) and not Breakwall.tight([Vector2(0, 0), Vector2(0, 24), Vector2(12, 24)]), "an L is neither")
	ok(Breakwall.why(L, sea, [], true, [ARC[0], ARC[1], ARC[1] + Vector2(2, 0), ARC[2], ARC[3]]) != "", "a stretch under 4 m is refused in a curve too")


## The pile on the sea side follows the curve without a gap, and none of it lies on the paving, whichever way it bends.
func _boulders() -> void:
	var C := BreakwallStone.cfg
	for flip: float in [1.0, -1.0]:
		for side: float in [1.0, -1.0]:
			var pts := PackedVector2Array(Breakwall.line(ARC.map(func(q): return Vector2(q.x, q.y * flip)), [true, true, true]))
			var all := BreakwallStone.boulders(pts, 2.0, func(_p): return -5.0, side, [false, false])
			var row := BreakwallStone.beside(pts, -(float(C.top_out) + 0.45) * side)
			var worst := 0.0
			for i in range(1, row.size()):
				var gap := INF
				for B in all:
					if float(B.y) > -0.6 and float(B.y) < 0.7:
						gap = minf(gap, (B.p as Vector2).distance_to(row[i]) - float(B.size) * 0.5)
				worst = maxf(worst, gap)
			ok(worst < 0.35, "no gap along the curve (%.2f m)" % worst)
			var over := 0
			for B in all:
				var a := BreakwallWay.along(pts, B.p)
				if not B.head and float(B.y) > -0.2 and (absf(a[1]) < float(C.top_out) or a[1] * side > 0.0):
					over += 1
			ok(over == 0, "none on its paving (%d)" % over)
			var J := Breakwall.join(pts, side, 2.0, float(C.top_out), 0.0, true, pts[pts.size() / 2], pts[pts.size() / 2] + BreakwallStone.sideways(PackedVector2Array([pts[pts.size() / 2 - 1], pts[pts.size() / 2 + 1]]), -side) * 20.0)
			ok(str(J.how) == "out", "a pier to the open sea (%s)" % str(J))
			BreakwallStone.make_room(all, {"at": J.at, "dir": J.dir, "len": 12.0})
			var high := 0
			for B in all:
				var o := (B.p as Vector2) - (J.at as Vector2)
				if o.dot(J.dir) > 0.0 and absf(o.dot((J.dir as Vector2).orthogonal())) < 1.1 and float(B.y) + float(B.tall) * 0.5 > 0.5:
					high += 1
			ok(high == 0, "the boulders under it lie low (%d do not)" % high)


func _join() -> void:
	var wall := PackedVector2Array([Vector2(0, 0), Vector2(40, 0)])          # out along x; to the right of it is -y
	var J := Breakwall.join(wall, 1.0, 2.0, 0.75, 4.0, true, Vector2(20, 0), Vector2(20, -30))
	ok(J.how == "in" and (J.dir as Vector2).is_equal_approx(Vector2(0, -1)) and absf((J.edge as Vector2).y + 2.0) < 0.01 and float(J.lip) < 0.3, "from the harbour side, square to it (%s)" % str(J))
	J = Breakwall.join(wall, 1.0, 2.0, 0.75, 4.0, true, Vector2(20, 0), Vector2(22, 30))
	ok(J.how == "out" and (J.dir as Vector2).is_equal_approx(Vector2(0, 1)) and absf((J.edge as Vector2).y - 0.75) < 0.01, "to the open sea, a little aslant = square (%s)" % str(J))
	J = Breakwall.join(wall, 1.0, 2.0, 0.75, 4.0, true, Vector2(20, 0), Vector2(36, -25))
	ok(J.how == "in" and absf(rad_to_deg((J.dir as Vector2).angle_to(Vector2(0, -1)))) > 25.0, "aslant where he wants it so (%s)" % str(J))
	var half := 1.2
	for hand: float in [1.0, -1.0]:                             # its first planks: both corners under the paving, and all of it off the wall after `lip`
		var c: Vector2 = (J.at as Vector2) + (J.dir as Vector2).orthogonal() * half * hand
		ok(c.y > -2.0 and c.y > -2.0 - 0.01, "no gap between the wall and its first planks (%s)" % str(c))
		ok((c + (J.dir as Vector2) * float(J.lip)).y < -1.95, "the sloping boards begin off the wall (%s)" % str(c + (J.dir as Vector2) * float(J.lip)))
	J = Breakwall.join(wall, 1.0, 2.0, 0.75, 4.0, true, Vector2(39.5, 1), Vector2(70, 3))
	ok(J.how == "end" and (J.dir as Vector2).is_equal_approx(Vector2(1, 0)) and absf((J.at as Vector2).x - 40.2) < 0.01, "straight on from its end (%s)" % str(J))
	J = Breakwall.join(wall, 1.0, 2.0, 0.75, 4.0, false, Vector2(39.5, 1), Vector2(70, 30))
	ok(J.how == "out" and (J.edge as Vector2).x <= 37.01, "not from an end where another wall goes on (%s)" % str(J))
	J = Breakwall.join(wall, 1.0, 2.0, 0.75, 9.0, true, Vector2(2, 0), Vector2(2, -30))
	ok(absf((J.edge as Vector2).x - 10.6) < 0.01, "a click where it still slopes to the land means the first level metres (%s)" % str(J))
	ok(Breakwall.join(wall, 1.0, 2.0, 0.75, 38.0, true, Vector2(2, 0), Vector2(2, -30)).is_empty(), "no room, no pier")
	# on a curve: always square to it, whichever way it bends, and its foot on the paving
	var L := PackedVector2Array(Breakwall.line(ARC, [true, true, true]))
	for k in range(3, 9):
		var p := BreakwallWay.at(L, Breakwall.length(Array(L)) * k / 10.0)
		for side: float in [1.0, -1.0]:
			for to: float in [1.0, -1.0]:
				var t := (BreakwallWay.at(L, Breakwall.length(Array(L)) * k / 10.0 + 0.5) - p).normalized()
				J = Breakwall.join(L, side, 2.0, 0.75, 0.0, true, p, p + Vector2(t.y, -t.x) * 25.0 * to)
				ok(J.how == ("in" if to == side else "out") and absf((J.dir as Vector2).dot(t)) < 0.12 and Breakwall.dist(L, J.foot) < 0.8 and Breakwall.dist(L, J.edge) > 0.7, "on a curve at %d tenths (%s)" % [k, str(J)])
