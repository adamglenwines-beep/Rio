extends SceneTree
## V2: less painting where it cannot be seen (scripts/less_painting.gd, data/less_painting.json): from where the soft dark in corners fades, and
## that it goes in small steps, never at his usual height.
##   godot --headless --path godot -s tests/less_painting_test.gd
var n := 0
var bad := 0


func ok(c: bool, what: String) -> void:
	n += 1
	if not c:
		bad += 1
		print("FAIL: ", what)


## The share of the soft dark for a camera so far from the spot it looks at, tilted down so many degrees, over flat ground.
func share(dist: float, tilt: float) -> float:
	return LessPainting.corner_share(dist, near(dist, tilt))


func near(dist: float, tilt: float) -> float:
	return LessPainting.nearest(dist * sin(deg_to_rad(tilt)), deg_to_rad(tilt), deg_to_rad(45.0))


func _init() -> void:
	LessPainting.ready()
	ok(LessPainting.on, "it is on when the game opens")
	# a test run's own quality.json (no smoothing) once got into the branch: the picture he plays with is this one
	var q: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/quality.json"))
	var now := func(k: String) -> Dictionary: return q.settings[k].choices.now.do
	ok(q.start == "now" and q.levels.now.set.is_empty() and int(now.call("edges").msaa) == 2 and float(now.call("size").scale) == 0.77 and now.call("corners").on, "\"As now\" in Menu, Graphics is the picture he plays with")
	for k: String in ["corner", "order", "sky"]:                  # (one of them may be put off in the data; its sums are checked all the same)
		LessPainting.cfg[k].on = true
	# the sum: the lower edge of the picture meets the ground (less the roofs) where geometry says it does
	var h := 150.0 * sin(deg_to_rad(34.0)) - float(LessPainting.cfg.corner.roofs)
	ok(is_equal_approx(near(150.0, 34.0), h / sin(deg_to_rad(56.5)) * cos(deg_to_rad(22.5))), "the nearest roofs from 150 m at 34 degrees (%.1f)" % near(150.0, 34.0))
	ok(is_equal_approx(near(200.0, 67.5), (200.0 * sin(deg_to_rad(67.5)) - 10.0) * cos(deg_to_rad(22.5))), "the lower edge straight down")
	ok(LessPainting.nearest(5.0, 0.0, deg_to_rad(45.0)) == 0.0, "down between the houses they are right in front")
	ok(LessPainting.nearest(100.0, deg_to_rad(-30.0), deg_to_rad(45.0)) > 1.0e5, "looking up there is no ground in the picture")
	# at his usual height and nearer, all of it, whatever the tilt
	for tilt in range(8, 89, 8):
		for dist in [6.0, 20.0, 40.0, 100.0, 150.0]:
			ok(share(dist, tilt) == 1.0, "%.0f m at %d degrees: all of it" % [dist, tilt])
	for tilt in [34.0, 45.0, 60.0, 88.0]:
		ok(share(202.0, tilt) == 0.0, "from 202 m at %.0f degrees: none, it is not worked out" % tilt)
	# a low view along the waterfront has houses in front, however far the spot it looks at
	ok(share(300.0, 10.0) == 1.0, "a low view keeps all of it from 300 m")
	ok(share(1500.0, 34.0) == 0.0, "the whole sea: none")
	# it goes one way only, in small steps: a turn of the wheel is a factor of 0.88, eased over many frames
	for tilt in [20.0, 34.0, 60.0, 85.0]:
		var was := 1.0
		var most := 0.0
		var d := 60.0
		while d < 1500.0:
			var s := share(d, tilt)
			ok(s <= was + 1e-6, "further up never more (%.0f m, %.0f degrees)" % [d, tilt])
			most = maxf(most, was - s)
			was = s
			d *= 1.01
		ok(most < 0.08 and was == 0.0, "from each hundredth further to the next little (%.3f at %.0f degrees)" % [most, tilt])
	# the order: land hides the sea, the sea hides its bed; never below 0
	ok(0 < LessPainting.order("ground") and LessPainting.order("ground") < LessPainting.order("sea") and LessPainting.order("sea") < LessPainting.order("sea_bed"), "ground, then sea, then sea bed")
	# the sky: seen as soon as the upper edge of the picture reaches the horizon, and a little before
	var fov := deg_to_rad(45.0)
	ok(LessPainting.sky_in(deg_to_rad(9.0), fov) and LessPainting.sky_in(deg_to_rad(22.5), fov) and LessPainting.sky_in(deg_to_rad(-5.0), fov), "a low view has sky in it")
	ok(not LessPainting.sky_in(deg_to_rad(34.0), fov), "his usual tilt has none")
	for hour: float in [9.0, 12.0, 15.0, 22.0, 0.0, 2.0]:
		ok(LessPainting.sky_step(hour) > 0.015 and LessPainting.sky_step(hour) <= 0.1, "at %.0f it waits longer than one step of the sun, and never long" % hour)
	for hour: float in [5.0, 6.0, 7.5, 16.5, 17.5, 18.0, 19.0]:
		ok(LessPainting.sky_step(hour) == 0.0, "at %.1f the colours change fast: every time" % hour)
	# each of the three can be put off alone ("on": false in the data)
	for off: String in ["corner", "order", "sky"]:
		LessPainting.cfg[off].on = false
		ok((share(1500.0, 34.0) == 1.0) == (off == "corner"), "%s off: the soft dark" % off)
		ok((LessPainting.order("sea") == 0) == (off == "order"), "%s off: the order" % off)
		ok((LessPainting.sky_step(12.0) == 0.0) == (off == "sky"), "%s off: the sky" % off)
		LessPainting.cfg[off].on = true
	LessPainting.on = false
	ok(LessPainting.order("sea") == 0 and LessPainting.sky_step(12.0) == 0.0, "--allpainting: any order, the sky every time")
	ok(share(1500.0, 34.0) == 1.0, "--allpainting: the old way, always all of it")
	print("Less painting: %d checks, %d failed" % [n, bad])
	quit(1 if bad > 0 else 0)
