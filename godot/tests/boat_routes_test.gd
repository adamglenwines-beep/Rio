extends SceneTree
## Tests for the fishing boats' day (BoatRoutes, C1). Run from the repo root:
##   godot --headless --path godot -s tests/boat_routes_test.gd

const B := preload("res://scripts/boat_routes.gd")
var fails := 0
var checks := 0


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("FAIL: ", what)


func _init() -> void:
	var S: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/trades.json")).boats.sail
	# a straight shore along z = 0: sea where z > 2
	var open_sea := func(p: Vector2) -> bool: return p.y > 2.0
	var home := Vector2(0, 6)
	var r := B.plan(home, Vector2(0, 1), open_sea, S)
	ok(r.ok, "open sea: a spot is found")
	ok(is_equal_approx(home.distance_to(r.spot), float(S.distance)), "open sea: the spot is the full distance out")
	ok(B.clear(home, r.spot, open_sea, float(S.step)), "the way to it is all water")
	# a headland straight ahead: the boat goes round by another bearing
	var headland := func(p: Vector2) -> bool: return p.y > 2.0 and not (absf(p.x) < 6.0 and p.y > 15.0 and p.y < 30.0)
	var r2 := B.plan(home, Vector2(0, 1), headland, S)
	ok(r2.ok, "headland ahead: a spot is still found")
	ok(absf(r2.spot.x) > 6.0, "headland ahead: the spot is off to one side")
	ok(B.clear(home, r2.spot, headland, float(S.step)), "headland ahead: the way keeps to water")
	# shut in on every side: no spot, the boat stays moored
	var pond := func(p: Vector2) -> bool: return p.distance_to(home) < 5.0
	ok(not B.plan(home, Vector2(0, 1), pond, S).ok, "a pond: no spot")
	# two boats from the same place go different ways
	ok(B.plan(home, Vector2(0, 1), open_sea, S, 0).spot != B.plan(home, Vector2(0, 1), open_sea, S, 1).spot, "different boats, different spots")
	# the day
	ok(B.state(0.0, S) == "moored" and B.state(0.99, S) == "moored", "moored at dawn and dusk")
	ok(B.state((float(S.out_from) + float(S.out_to)) * 0.5, S) == "out", "sailing out in the morning")
	ok(B.state((float(S.out_to) + float(S.back_from)) * 0.5, S) == "fishing", "fishing at midday")
	ok(B.state((float(S.back_from) + float(S.back_to)) * 0.5, S) == "back", "sailing back in the afternoon")
	ok(float(S.out_to) <= 0.5 and float(S.back_from) >= 0.5, "out before noon, back after")
	var spot: Vector2 = r.spot
	ok(B.at(0.0, home, 1.0, spot, S).at == home, "at dawn the boat is at its mooring")
	var mid := B.at((float(S.out_from) + float(S.out_to)) * 0.5, home, 1.0, spot, S)
	ok(mid.at.distance_to(home) > 5.0 and mid.at.distance_to(spot) > 5.0, "half way out it is between the two")
	ok(absf(angle_difference(mid.yaw, 0.0)) < 0.01, "and points the way it is going")
	var fish := B.at(0.5, home, 1.0, spot, S, 3.0)
	ok(fish.at.distance_to(spot) <= float(S.drift) + 0.01, "at midday it is at its spot")
	var prev: Vector2 = home
	var steady := true
	for i in 200:                                             # no jumps anywhere in the day
		var q: Vector2 = B.at(i / 200.0, home, 1.0, spot, S, i * 0.15).at
		steady = steady and q.distance_to(prev) < float(S.distance) * 0.06 + float(S.drift) * 2.0
		prev = q
	ok(steady, "the boat never jumps")
	ok(B.at(float(S.back_to), home, 1.0, spot, S).at == home, "home by the end of the afternoon")
	print("Boat route tests: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)
