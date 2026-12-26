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
	print("%d checks, %d failed" % [checks, fails])
	quit(1 if fails else 0)
