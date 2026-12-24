extends SceneTree
## L4 (v1.221): a stone breakwall: its cost, its outline, where it may go, and boats going round.
##   godot --headless --path . -s tests/breakwall_test.gd

var checks := 0
var fails := 0


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("FAIL: ", what)


func _init() -> void:
	Breakwall.ready()
	var W: Dictionary = Breakwall.cfg.words
	# an L: 24 m out, then 12 m along
	var L := [Vector2(0, 0), Vector2(0, 24), Vector2(12, 24)]
	ok(absf(Breakwall.length(L) - 36.0) < 0.001, "its length is along both runs")
	ok(int(Breakwall.cost(36.0).stone) == 30 and int(Breakwall.cost(2.4).stone) == 2 and int(Breakwall.cost(2.5).stone) == 4, "2 stone for every 2.4 m, rounded up (%s)" % str(Breakwall.cost(36.0)))
	ok(int(Breakwall.back({"stone": 30}, 0.5).stone) == 15, "half its stone comes back")
	var sh := Breakwall.shapes(L)
	ok(sh.size() == 2 and absf(((sh[0][0] as Vector2) - (sh[0][3] as Vector2)).length() - float(Breakwall.cfg.width)) < 0.001, "each run is a box 4 m wide")
	ok(Breakwall.dist(L, Vector2(6, 25)) < 1.01 and Breakwall.dist(L, Vector2(20, 0)) > 10.0, "how far a spot is from it")
	# where it may go: sea below 0 beyond the first metres, land above
	var sea := func(q: Vector2) -> float: return 2.0 - q.y * 0.5          # the shore at y = 4, deeper out
	ok(Breakwall.why(L, sea, [], true) == "", "an L out into the sea from the shore may be built")
	ok(Breakwall.why(L, sea, [], false) == str(W.start), "not from open water: it starts on the shore or a wall")
	ok(Breakwall.why([Vector2(0, 0), Vector2(0, 24), Vector2(2, 24)], sea, [], true) == str(W.short), "a run under 4 m is refused")
	ok(Breakwall.why([Vector2(0, 0), Vector2(40, 0)], sea, [], true) == str(W.land), "not along the land")
	var deep := func(q: Vector2) -> float: return -q.y
	ok(Breakwall.why([Vector2(0, 0), Vector2(0, 40)], deep, [], true) == str(W.deep), "not out in deep water")
	var pier := [[Vector2(-2, 10), Vector2(2, 10), Vector2(2, 14), Vector2(-2, 14)]]
	ok(Breakwall.why(L, sea, pier, true) == str(W.crosses), "not through a pier, dock, ramp or building")
	# boats: a straight course blocked by the wall, a way round it instead
	var S := {"fan": [0.0], "distance_shares": [1.0], "distance": 40.0, "spread": 0.0, "step": 1.0}
	var wall := [Vector2(-10, 20), Vector2(10, 20)]
	var water := func(q: Vector2) -> bool: return Breakwall.dist(wall, q) > 3.0
	var straight := BoatRoutes.plan(Vector2(0, 0), Vector2(0, 1), water, S, 0)
	ok(not bool(straight.ok), "with no way round known, a boat cannot sail through the wall")
	var round := func(a: Vector2, b: Vector2) -> PackedVector2Array: return PackedVector2Array([a, Vector2(15, 10), Vector2(15, 30), b])
	var p := BoatRoutes.plan(Vector2(0, 0), Vector2(0, 1), water, S, 0, round)
	ok(bool(p.ok) and (p.way as PackedVector2Array).size() == 4, "with a way round, it goes round (%s)" % str(p))
	var mid := BoatRoutes.along(p.way, 0.5)
	ok(Breakwall.dist(wall, mid.at) > 3.0 and (mid.at as Vector2).x > 10.0, "half way it is beside the wall, not on it (%s)" % str(mid.at))
	var S2 := {"out_from": 0.2, "out_to": 0.4, "back_from": 0.6, "back_to": 0.8, "drift": 0.0, "drift_turn": 0.0}
	var on_way := true
	for k in 21:
		var ph := 0.2 + 0.6 * k / 20.0
		var w := BoatRoutes.at(ph, Vector2(0, 0), 0.0, p.spot, S2, 0.0, p.way)
		on_way = on_way and Breakwall.dist(wall, w.at) > 2.9
	ok(on_way, "out and back, the boat never touches the wall")
	_head()
	_loops()
	print("%d checks, %d failed" % [checks, fails])
	quit(1 if fails else 0)


## G4: the boulders close round the outer end: walls at any angle, with corners, the sea on either side. Every spot along the end's own
## outline, from the sea side to a metre and a half round the harbour corner, has a boulder at the water within reach.
func _head() -> void:
	BreakwallStone.ready()
	var C := BreakwallStone.cfg
	var half := float(Breakwall.cfg.width) * 0.5
	var worst := 0.0
	var over := 0
	var stray := 0
	var walls := 0
	for turn in 12:
		for bend: float in [0.0, 35.0, 90.0, -90.0, 120.0, -140.0]:
			for side: float in [1.0, -1.0]:
				for far: float in [6.0, 11.3]:
					walls += 1
					var d := Vector2.from_angle(TAU * turn / 12.0 + 0.1)
					var line := PackedVector2Array([Vector2(50, -30), Vector2(50, -30) + d * 14.0])
					line.append(line[1] + d.rotated(deg_to_rad(bend)) * far)
					var end := line[2]
					var t := (end - line[1]).normalized()
					var sea := -Vector2(t.y, -t.x) * side
					var all := BreakwallStone.boulders(line, half, func(_p: Vector2) -> float: return -5.0, side, [false, false])
					var ring := []
					for k in 9:
						ring.append(end + sea * lerpf(float(C.top_out), -half, k / 8.0) + t * 0.45)
					for c: Array in [[end + sea * float(C.top_out), sea, t], [end - sea * half, t, -sea]]:
						for k in 5:
							ring.append(c[0] + (c[1] as Vector2).slerp(c[2], k / 4.0) * 0.45)
					for back: float in [0.2, 0.5]:
						ring.append(end - sea * (half + 0.45) - t * back)
					for q: Vector2 in ring:
						var gap := INF
						for B in all:
							if float(B.y) > -0.6 and float(B.y) < 0.7:
								gap = minf(gap, (B.p as Vector2).distance_to(q) - float(B.size) * 0.5)
						worst = maxf(worst, gap)
					for B in all:
						var out := (B.p as Vector2) - end
						if float(B.y) > -0.2 and B.head and out.dot(t) < 0.0 and out.dot(sea) < float(C.top_out) and out.dot(sea) > -half:
							over += 1
						if float(B.y) > -0.6 and Breakwall.dist(Array(line), B.p) + float(B.size) * 0.5 > (3.6 if out.dot(sea) > -half * 0.7 else half + 2.4):
							stray += 1
	ok(worst < 0.12, "no gap in the boulders round the outer end of %d walls (the widest: %.2f m)" % [walls, worst])
	ok(over == 0, "no boulder on the paving (%d)" % over)
	ok(stray == 0, "none out where boats go (%d)" % stray)


## G4: the paving's edge makes no loop on the inner side of a bend (the sheet behind the stones shot out over the sea there).
func _loops() -> void:
	var back := 0
	for bend: float in [40.0, 80.0, 100.0, -100.0, 130.0]:
		var c := Vector2(10, 0) + Vector2.from_angle(deg_to_rad(bend)) * 9.0
		var fine := PackedVector2Array()
		for k in 9:
			fine.append(Vector2(10.0 * k / 8.0, 0))
		for k in range(1, 8):
			fine.append(Vector2(10, 0).lerp(c, k / 7.0))
		for d: float in [2.0, -2.0, 0.75]:
			var q := BreakwallStone.unfold(BreakwallStone.beside(fine, d), fine)
			for i in range(1, q.size()):
				var way := (fine[i] - fine[i - 1]).normalized()
				if (q[i] - q[i - 1]).dot(way) < -0.001:
					back += 1
	ok(back == 0, "the edge of the paving never runs back on itself in a bend (%d times)" % back)
