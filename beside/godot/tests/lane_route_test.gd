extends SceneTree
## Tests for lanes that go round what is there (R2, v1.174): scripts/lane_route.gd.
## Run from the repo root:  godot --headless --path godot -s tests/lane_route_test.gd

const L := preload("res://scripts/lane_route.gd")
const Pl := preload("res://scripts/plots.gd")
var fails := 0
var checks := 0
const HALF := 1.5
const GAP := 0.6


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("FAIL: ", what)


func box(x0: float, z0: float, x1: float, z1: float) -> Array:
	return [Vector2(x0, z0), Vector2(x1, z0), Vector2(x1, z1), Vector2(x0, z1)]


## The least distance from the finished (smoothed) lane's centre line to any of the shapes.
func clear_of(pts: Array, shapes: Array) -> float:
	var d := INF
	for q in Pl.smooth(pts, false, 0.5):
		for s in shapes:
			if Geometry2D.is_point_in_polygon(q, PackedVector2Array(s)):
				return -1.0
			for e in s.size():
				d = minf(d, Geometry2D.get_closest_point_to_segment(q, s[e], s[(e + 1) % s.size()]).distance_to(q))
	return d


func length(pts: Array) -> float:
	var t := 0.0
	for i in pts.size() - 1:
		t += (pts[i] as Vector2).distance_to(pts[i + 1])
	return t


func _init() -> void:
	# one house, a path clicked straight through it
	var house := box(-3, -3, 3, 3)
	var obs := L.obstacles([house], HALF + GAP)
	var r := L.route([Vector2(-20, 1), Vector2(20, 1)], obs)
	ok(int(r.round) == 1 and (r.bad as Array).is_empty(), "a path through one house goes round it")
	ok(clear_of(r.pts, [house]) >= HALF - 0.05, "and the finished lane's edge stays off its walls (centre %.2f m from them)" % clear_of(r.pts, [house]))
	ok(clear_of(r.pts, [house]) <= HALF + 1.2, "while hugging it")
	var north := 0
	for q in r.pts:
		north += 1 if (q as Vector2).y > 3.0 else 0
	ok(north >= 2, "by the shorter side (the path was nearer that wall)")
	ok((r.pts[0] as Vector2) == Vector2(-20, 1) and (r.pts[-1] as Vector2) == Vector2(20, 1), "the ends stay where they were clicked")
	# a path that misses everything is left alone
	var miss := L.route([Vector2(-20, 9), Vector2(20, 9)], obs)
	ok(int(miss.round) == 0 and (miss.pts as Array).size() == 2, "a path that touches nothing is not changed")
	# a row of five houses with shared walls: one thing to go round, by its end
	var row := []
	for i in 5:
		row.append(box(i * 6.0, 0, i * 6.0 + 6.0, 7))
	obs = L.obstacles(row, HALF + GAP)
	ok(obs.size() == 1, "a row of houses is one thing to go round (%d)" % obs.size())
	r = L.route([Vector2(9, -10), Vector2(9, 17)], obs)
	ok(int(r.round) == 1 and (r.bad as Array).is_empty() and clear_of(r.pts, row) >= HALF - 0.05, "a path through the row goes round it, clear of every house (%.2f)" % clear_of(r.pts, row))
	var west := true
	for q in r.pts:
		west = west and (q as Vector2).x < 10.0
	ok(west, "round the nearer end of the row")
	ok(length(r.pts) < 27.0 + 2.0 * 13.0, "and no further than it must (%.1f m)" % length(r.pts))
	# sea on the nearer side: it goes round the far end instead
	var dry := func(q: Vector2) -> bool: return q.x > -1.0
	r = L.route([Vector2(9, -10), Vector2(9, 17)], obs, dry)
	var east := false
	for q in r.pts:
		east = east or (q as Vector2).x > 30.0
	ok(east and (r.bad as Array).is_empty(), "with sea at the near end it goes round the far end")
	# no way round at all: the stretch is bad
	var strip := func(q: Vector2) -> bool: return q.x > -1.0 and q.x < 31.0
	r = L.route([Vector2(9, -10), Vector2(9, 17)], obs, strip)
	ok((r.bad as Array).size() == 1 and int(r.round) == 0, "sea at both ends: no way round, the stretch is marked")
	# a gap narrower than a lane between two houses is no way through
	var two := [box(0, 0, 6, 7), box(8, 0, 14, 7)]
	obs = L.obstacles(two, HALF + GAP)
	ok(obs.size() == 1, "two houses 2 m apart leave no room for a 3 m lane: one thing to go round")
	var wide := [box(0, 0, 6, 7), box(11, 0, 17, 7)]
	obs = L.obstacles(wide, HALF + GAP)
	ok(obs.size() == 2, "two houses 5 m apart leave room")
	r = L.route([Vector2(8.5, -10), Vector2(8.5, 17)], obs)
	ok(int(r.round) == 0, "and a lane between them runs straight")
	# the ground of a lane already there stays free: a new lane can join it between its houses
	var street := [box(0, 1.5, 6, 8), box(6, 1.5, 12, 8), box(0, -8, 6, -1.5), box(6, -8, 12, -1.5)]
	var old_lane := [Vector2(-10, 0), Vector2(22, 0)]
	obs = L.obstacles(street, HALF + GAP, [old_lane], HALF + GAP + 0.1)
	r = L.route([Vector2(-10, 0), Vector2(22, 0)], obs)
	ok(int(r.round) == 0 and (r.bad as Array).is_empty(), "a path along an existing street is left alone")
	r = L.route([Vector2(20, 12), Vector2(6, 0)], obs, Callable(), [PackedVector2Array(old_lane)], HALF + GAP + 0.4)
	ok((r.bad as Array).is_empty() and absf((r.pts[-1] as Vector2).y) < 0.05 and (r.pts[-1] as Vector2).x > 12.0, "a path to an existing lane in front of built houses joins that lane past the row's end (at %s)" % str(r.pts[-1]))
	ok(clear_of(r.pts, street) >= HALF - 0.05, "going round the row's end to reach it (%.2f)" % clear_of(r.pts, street))
	# a click inside a house is moved to its outline
	obs = L.obstacles([house], HALF + GAP)
	r = L.route([Vector2(-20, 0), Vector2(1, 0.5)], obs)
	ok(not Geometry2D.is_point_in_polygon(r.pts[-1], PackedVector2Array(house)) and clear_of(r.pts, [house]) >= HALF - 0.05, "a click inside a house ends the lane at its outline")
	print("Lane route tests: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)
