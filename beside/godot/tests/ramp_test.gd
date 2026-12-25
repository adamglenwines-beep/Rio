extends SceneTree
## R9 (v1.181): a fishing boat that lives on a boat ramp: the rule for its day and how it lies on the stone.
## Run:  godot --headless --path godot -s tests/ramp_test.gd

var fails := 0
var checks := 0


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("FAIL: ", what)


func _init() -> void:
	var S: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/trades.json")).boats.sail
	var H: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/harbour.json"))
	var R := {"rest": float(H.slipway.rest), "launch": 10.0, "deck": float(H.deck_above_water), "slope_deg": 16.7, "keel": float(H.slipway.keel), "level_over": float(H.slipway.level_over)}
	ok(not bool(H.slipway.boat), "the fixed boat is off the ramp")
	# the day
	ok(float(BoatRoutes.ramp(0.0, S).u) == 0.0 and float(BoatRoutes.ramp(0.95, S).u) == 0.0, "at night it rests on the ramp")
	var o0 := float(S.out_from)
	var o1 := float(S.out_to)
	var b0 := float(S.back_from)
	var b1 := float(S.back_to)
	var slide := float(S.ramp_share) * (o1 - o0)
	ok(is_equal_approx(float(BoatRoutes.ramp(o0 + slide * 0.5, S).u), 0.5), "half way through the slide it is half way down")
	ok(float(BoatRoutes.ramp(o0 + slide * 0.5, S).phase) == o0, "while it slides it has not set off")
	ok(float(BoatRoutes.ramp(o0 + slide + 0.0001, S).u) == 1.0, "then it is afloat")
	ok(absf(float(BoatRoutes.ramp(o1 - 0.00001, S).phase) - o1) < 0.001, "it still reaches its fishing spot by the usual time")
	ok(float(BoatRoutes.ramp((o1 + b0) * 0.5, S).phase) == (o1 + b0) * 0.5 and float(BoatRoutes.ramp((o1 + b0) * 0.5, S).u) == 1.0, "it fishes as any boat does")
	var haul := float(S.ramp_share) * (b1 - b0)
	ok(float(BoatRoutes.ramp(b1 - haul - 0.0001, S).u) == 1.0, "it is home off the ramp before the haul starts")
	ok(BoatRoutes.state(float(BoatRoutes.ramp(b1 - haul - 0.0001, S).phase), S) == "back", "(and was sailing back until then)")
	ok(is_equal_approx(float(BoatRoutes.ramp(b1 - haul * 0.5, S).u), 0.5), "half way through the haul it is half way up")
	var last := 2.0
	var steady := true
	for i in 40:                                              # up the ramp without a jump
		var u := float(BoatRoutes.ramp(b1 - haul + haul * i / 40.0, S).u)
		steady = steady and u <= last + 0.0001 and last - u < 0.1 or i == 0
		last = u
	ok(steady, "the haul is steady")
	# how it lies
	var rest := BoatRoutes.ramp_pose(0.0, R)
	ok(is_equal_approx(float(rest.d), 3.0) and float(rest.dry) == 1.0, "at rest it is 3 m down the ramp, clear of the sea")
	ok(is_equal_approx(float(rest.pitch), deg_to_rad(16.7)), "pitched along the slope (%.1f degrees)" % rad_to_deg(float(rest.pitch)))
	var stone := float(R.deck) - 3.0 * tan(deg_to_rad(16.7))
	ok(float(rest.y) > stone + 0.3 and float(rest.y) < stone + 0.6, "its keel on the skids: waterline %.2f m up, the stone there %.2f m" % [float(rest.y), stone])
	var free := BoatRoutes.ramp_pose(1.0, R)
	ok(float(free.y) == 0.0 and float(free.pitch) == 0.0 and float(free.dry) == 0.0 and is_equal_approx(float(free.d), 10.0), "afloat: level, on the water, 10 m out")
	var py := 99.0
	var down := true
	for i in 41:
		var p := BoatRoutes.ramp_pose(i / 40.0, R)
		down = down and float(p.y) <= py + 0.0001 and float(p.pitch) >= -0.0001 and float(p.pitch) <= deg_to_rad(16.7) + 0.0001
		py = float(p.y)
	ok(down, "it only goes down as it slides, and never tips past the slope")
	print("Ramp tests: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)
