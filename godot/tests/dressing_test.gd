extends SceneTree
## V2: pots by rule. Run: godot --headless --path godot --script tests/dressing_test.gd
const D := preload("res://scripts/dressing.gd")
var fails := 0
var checks := 0


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("FAIL: ", what)


func _init() -> void:
	D.ready()
	D.on = true
	var at := Vector2(40, 10)
	var r := 11.5
	var P: Dictionary = D.cfg.piazza
	var open := D.piazza(at, r, 3, 7, [], [], [])
	var poor := D.piazza(at, r, 1, 7, [], [], [])
	var rich := D.piazza(at, r, 6, 7, [], [], [])
	ok(poor.size() > 0 and poor.size() < open.size() and open.size() < rich.size(), "a town of a higher level has more pots round its piazza (%d, %d, %d)" % [poor.size(), open.size(), rich.size()])
	ok(D.piazza(at, r, 3, 7, [], [], []) == open, "the same piazza is dressed the same way every time")
	var all_on_ring := true
	for p in rich:
		all_on_ring = all_on_ring and absf((p.at as Vector2).distance_to(at) - (r - float(P.inset))) < 0.01
	ok(all_on_ring, "the pots stand just inside the rim")
	var lane := [Vector2(40, 10), Vector2(80, 10)]          # a lane out to the east
	var with_lane := D.piazza(at, r, 6, 7, [lane], [], [])
	var clear := true
	var gates := 0
	for p in with_lane:
		clear = clear and D.lane_dist(p.at, [lane]) >= float(P.lane_clear)
		gates += 1 if p.gate else 0
	ok(clear and with_lane.size() < rich.size(), "no pot stands in a lane's way")
	ok(gates == 2, "a tall piece stands either side of the lane's mouth (%d)" % gates)
	var low := D.piazza(at, r, 1, 7, [lane], [], [])
	var low_gates := 0
	for p in low:
		low_gates += 1 if p.gate else 0
	ok(low_gates == 0, "a hamlet has no tall pieces yet")
	var house := [Vector2(34, -4), Vector2(46, -4), Vector2(46, 0.4), Vector2(34, 0.4)]   # a house fronting the north rim
	var with_house := D.piazza(at, r, 6, 7, [], [house], [])
	var off_walls := true
	for p in with_house:
		off_walls = off_walls and D.wall_dist(p.at, [house]) >= float(P.wall_clear)
	ok(off_walls and with_house.size() < rich.size(), "no pot stands against a house front (doors stay clear)")
	ok(D.wall_dist(Vector2(40, -2), [house]) == 0.0, "inside a house counts as no room at all")
	var stall := Vector2(40, 10) + Vector2(0, r - 1.0)
	var with_stall := D.piazza(at, r, 6, 7, [], [], [stall])
	var off_stall := true
	for p in with_stall:
		off_stall = off_stall and (p.at as Vector2).distance_to(stall) >= float(P.thing_clear)
	ok(off_stall and with_stall.size() < rich.size(), "no pot stands at a stall")
	var slope := func(p: Vector2) -> float: return (p.x - at.x) * 0.1
	var on_slope := D.piazza(at, r, 6, 7, [], [], [], slope)
	var level_enough := true
	for p in on_slope:
		level_enough = level_enough and absf(slope.call(p.at)) <= float(P.slope_most)
	ok(level_enough and on_slope.size() < rich.size() and on_slope.size() > 0, "on an unlevelled slope pots stand only where the ground is near the middle's height")
	ok(D.blocked(at + Vector2(5, 0), [lane], [], [], 0.0) == "lane" and D.blocked(at + Vector2(0, 5), [lane], [], [], 2.0) == "slope" and D.blocked(at + Vector2(0, 5), [lane], [], [], 0.0) == "", "each reason for no pot has its name")
	var fl := D.flight(Vector2(0, 0), Vector2(1, 0), 8, 0.32, 0.18, 2.4, 2, 3)
	ok(fl.size() == 4, "a flight of eight steps has a pot on every second tread (%d)" % fl.size())
	var sides_ok := fl.size() == 4 and signf(fl[0].at.y) != signf(fl[1].at.y)
	var mid_free := true
	for p in fl:
		mid_free = mid_free and absf(p.at.y) > 0.7
	ok(sides_ok and mid_free, "the pots alternate sides and the middle of the flight stays free")
	ok(fl.size() == 4 and is_equal_approx(fl[1].drop, 3 * 0.18), "each pot stands at its tread's height")
	ok(D.well(at, 2, 1, []).is_empty() and D.well(at, 5, 1, []).size() == int(D.cfg.well.count), "bowls round the well's foot come with a higher town level")
	var cs := D.clay_slots(Color(0.5, 0.5, 0.52))
	ok(cs.Terracotta == Color(0.5, 0.5, 0.52) and (cs.TerracottaAged as Color).v < 0.5, "pots take the town's clay colour, the weathered parts darker")
	D.on = false
	ok(D.piazza(at, r, 6, 7, [], [], []).is_empty() and D.flight(Vector2.ZERO, Vector2(1, 0), 8, 0.32, 0.18, 2.4, 2, 3).is_empty() and D.clay_slots(Color.RED).is_empty() and D.well(at, 6, 1, []).is_empty(), "switched off: no pots by rule, terracotta as before")
	print("dressing: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)
