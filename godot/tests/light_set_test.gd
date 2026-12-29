extends SceneTree
## LOOK1, LOOK4: the light sliders without a game. All at 0: the light is handed back untouched, at every hour. Moved: each does what its word says, by day
## only, at its own hours. From set to set without a jump. They are kept on their own, and forgotten when the game's own light becomes another; a file
## of LOOK1 (six numbers) becomes the noon set.
##   godot --headless --path godot -s tests/light_set_test.gd

var checks := 0
var fails := 0


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("FAIL: ", what)


func height(hour: float) -> float:
	return LightSet.height(hour)


## Where the clock puts the sun (main.gd _apply_time).
func clock(hour: float) -> Vector3:
	var a := (hour - 6.0) / 12.0 * PI
	return Vector3(cos(a), sin(a) * cos(0.6747), sin(a) * sin(0.6747))


func up(hour: float) -> float:
	return rad_to_deg(asin(LightSet.sun_way(clock(hour), hour).y))


## Every number the sliders have a hand in, at one hour, in steps that can be compared (1 = clearly another light).
func all_at(hour: float) -> Array:
	var h := LightSet.over(Look.shade_at(height(hour)), hour)
	return [h.sun, h.sun_colour.r, h.sun_colour.b, h.ambient, h.fill, h.bounce, h.shade_colour.b, h.colour, h.strength / 4.0, h.get("contrast", 1.0), h.get("bright", 1.0), LightSet.haze(0.0002, hour) / 0.003, up(hour) / 20.0, h.shade_colour.g, LightSet.sea(hour).x, LightSet.sea(hour).y, LightSet.sea(hour).z * 0.3]        # (blue at its full: a third more)


func light(which := "", v := 0.0, hour := 12.0) -> Dictionary:
	LightSet.at = LightSet.own()
	if which != "":
		LightSet.put(which, v)
	return LightSet.over(Look.shade_at(height(hour)), hour)


## LIGHT1 (30 Dec 2026): the game's own light is no longer all 0. By day it is another, at night not; it glides; the light before it comes back untouched.
func delivered() -> void:
	ok(LightSet.now() == LightSet.own() and not LightSet.moved() and not LightSet.before, "a new game has the light as delivered")
	for s in LightSet.cfg.sets:
		ok(LightSet.cfg.before[s].size() == 10 and LightSet.cfg.before[s].values().all(func(v): return v == 0.0), "%s: the light before 30 December is all 0" % s)
		ok(LightSet.cfg.own[s].size() == 10 and LightSet.cfg.own[s] != LightSet.cfg.before[s], "%s: the light as delivered is another" % s)
	for i in 97:
		var h := i * 0.25
		var sh := Look.shade_at(height(h))
		var same := is_same(LightSet.over(sh, h), sh) and LightSet.haze(0.0001, h) == 0.0001 and LightSet.sun_way(clock(h), h) == clock(h)
		ok(same == (h < 6.7 or h > 17.3), "%.2f: %s" % [h, "by day the new light" if same else "nothing of it once the lamps are lit"])
		LightSet.before = true
		ok(is_same(LightSet.over(sh, h), sh) and LightSet.haze(0.0001, h) == 0.0001 and LightSet.sun_way(clock(h), h) == clock(h), "before 30 December: nothing is touched at %.2f" % h)
		LightSet.before = false
	LightSet.before = true
	LightSet.put("sun", -80.0)
	ok(LightSet.now().noon.sun == 0.0 and LightSet.moved(), "before 30 December: whatever his sliders say")
	LightSet.before = false
	LightSet.at = LightSet.own()
	touches()
	var most := 0.0
	var before := all_at(5.0)
	for i in range(1, 951):
		var now := all_at(5.0 + i * 0.015)
		for j in now.size():
			most = maxf(most, absf(now[j] - before[j]))
		before = now
	ok(most < 0.02, "the light as delivered goes through the day without a jump (the largest step %.3f)" % most)
	# what was kept on top of the light before is forgotten
	FileAccess.open(LightSet.FILE, FileAccess.WRITE).store_string(JSON.stringify({"at": {"noon": {"sun": 40.0}}, "own": LightSet.cfg.before, "old": true}))
	LightSet.read()
	ok(not LightSet.moved() and not LightSet.old, "sliders he kept on top of the light before are not laid on the new one")
	DirAccess.remove_absolute(LightSet.FILE)


## LIGHT3: what the game adds at hours of its own; the light of v1.559 has nothing of it and is kept to the last digit; the sea's own colours.
func touches() -> void:
	var words: Array = LightSet.cfg.order + ["rose", "sea", "sea_bright", "sea_blue"]
	for t: Dictionary in LightSet.cfg.touches:
		var H: Array = t.hours
		ok(H.size() == 4 and H[0] >= 6.7 and H[0] < H[1] and H[1] <= H[2] and H[2] < H[3] and H[3] <= 17.3, "%s: only by day, before and after the lamps nothing (%s)" % [t.name, H])
		ok((t.add as Dictionary).keys().all(func(k): return k in words and absf(float(t.add[k])) <= 100.0), "%s: moves only what there is" % t.name)
		ok(LightSet.touch_weight(t, H[0]) == 0.0 and LightSet.touch_weight(t, H[1]) == 1.0 and LightSet.touch_weight(t, H[2]) == 1.0 and LightSet.touch_weight(t, H[3]) == 0.0, "%s: comes and goes at its hours" % t.name)
	for hour in [8.0, 10.0, 12.0, 15.0, 16.66666]:
		var sh := Look.shade_at(height(hour))
		LightSet.first = true
		var was := LightSet.over(sh, hour)
		ok(LightSet.sea(hour) == LightSet.SEA, "v1.559: the sea has its own colours at %.1f" % hour)
		LightSet.first = false
		ok(was != LightSet.over(sh, hour), "today's light is another than that of v1.559 at %.1f" % hour)
	LightSet.first = true
	var own := LightSet.at
	for one in [["morning", 7.5, 47], ["noon", 12.0, 10], ["late", 16.66666, 47]]:
		ok(absf(LightSet.mix(one[1]).sun - one[2] / 100.0) < 0.01 and not LightSet.mix(one[1]).has("rose"), "v1.559 at %.1f: the sun of then" % one[1])
	ok(LightSet.at == own and not LightSet.moved(), "looking at it moves no slider")
	LightSet.first = false
	var c := Color(0.09, 0.25, 0.37)
	ok(LightSet.sea_colour(c, LightSet.SEA) == c, "the sea: untouched")
	var rich := LightSet.sea_colour(c, Vector3(1.3, 1.0, 0.0))
	ok(rich.s > c.s and absf(rich.srgb_to_linear().get_luminance() / c.srgb_to_linear().get_luminance() - 1.0) < 0.03, "the sea: stronger, as bright")
	ok(LightSet.sea_colour(c, Vector3(1.0, 1.2, 0.0)).v > c.v, "the sea: brighter")
	var blue := LightSet.sea_colour(c, Vector3(1.0, 1.0, 1.0), true)
	ok(blue.b / blue.g > c.b / c.g and LightSet.sea_colour(c, Vector3(1.0, 1.0, 1.0)).is_equal_approx(c), "the sea: its deep bluer, its shallows not")


func _init() -> void:
	Look.ready()
	if FileAccess.file_exists(LightSet.FILE):
		DirAccess.remove_absolute(LightSet.FILE)                  # (the test's own save folder)
	LightSet.ready()
	delivered()
	LightSet.cfg.touches = []
	for k in LightSet.cfg.order:                                # the rules are tried from 0, whatever the game's own light is
		for s in LightSet.cfg.sets:
			LightSet.cfg.own[s][k] = 0
	LightSet.at = LightSet.own()
	ok(LightSet.cfg.order.size() == 10 and LightSet.cfg.sets.size() == 3 and not LightSet.moved() and LightSet.told() == "", "three sets of ten sliders, none moved")
	for i in 97:
		var h := i * 0.25
		var sh := Look.shade_at(height(h))
		ok(is_same(LightSet.over(sh, h), sh) and LightSet.haze(0.00012345, h) == 0.00012345 and LightSet.sun_way(clock(h), h) == clock(h), "all at 0: nothing is touched at %.2f" % (i * 0.25))
	var was := light()
	ok(light("sun", 60).sun > was.sun and light("sun", -60).sun < was.sun, "sun: stronger, weaker")
	var warm: Color = light("warm", 60).sun_colour
	var cool: Color = light("warm", -60).sun_colour
	ok(warm.r / warm.b > was.sun_colour.r / was.sun_colour.b and cool.r / cool.b < was.sun_colour.r / was.sun_colour.b, "warmth: warmer, cooler")
	for k in ["ambient", "fill", "bounce"]:
		ok(light("shade", 60)[k] < was[k] and light("shade", -60)[k] > was[k], "shade: darker, lighter (%s)" % k)
	var blue: Color = light("blue", 60).shade_colour
	var brown: Color = light("blue", -60).shade_colour
	ok(blue.b / blue.r > was.shade_colour.b / was.shade_colour.r and brown.b / brown.r < was.shade_colour.b / was.shade_colour.r, "blue shade: bluer, browner")
	for pair in [[blue, "blue"], [brown, "brown"]]:
		ok(absf((pair[0] as Color).get_luminance() / (was.shade_colour as Color).get_luminance() - 1.0) < 0.08, "%s shade is about as bright as before (%.2f)" % [pair[1], pair[0].get_luminance() / was.shade_colour.get_luminance()])
	for pair in [[warm, "warm"], [cool, "cool"]]:
		ok(absf((pair[0] as Color).get_luminance() / (was.sun_colour as Color).get_luminance() - 1.0) < 0.08, "%s sun is about as bright as before (%.2f)" % [pair[1], pair[0].get_luminance() / was.sun_colour.get_luminance()])
	ok(light("colour", 60).colour > was.colour and light("colour", -60).colour < was.colour, "colours: stronger, weaker")
	light("haze", 100)
	ok(LightSet.haze(0.0001, 12.0) > 0.002, "haze: more")
	light("haze", -100)
	ok(LightSet.haze(0.0001, 12.0) == 0.0, "haze: none")
	ok(light("contrast", 60).contrast > 1.0 and light("contrast", -60).contrast < 1.0, "contrast: more, less")
	ok(light("bright", 60).bright > 1.0 and light("bright", -60).bright < 1.0, "brightness: more, less")
	ok(light("corner", 60).strength > was.strength and light("corner", -60).strength < was.strength and light("corner", -100).strength == 0.0, "corners: darker, lighter, none")
	light("high", 60)
	var high := up(12.0)
	var way := LightSet.sun_way(clock(10.0), 10.0)
	ok(absf(way.length() - 1.0) < 0.0001 and absf(Vector2(way.x, way.z).angle_to(Vector2(clock(10.0).x, clock(10.0).z))) < 0.0001, "sun height: the same way round")
	light("high", -60)
	ok(high > 55.0 and up(12.0) < 45.0, "sun height: higher (%.0f), lower (%.0f)" % [high, up(12.0)])
	# each set at its own hour, none at night
	for s in LightSet.cfg.sets:
		var w := LightSet.weights(float(LightSet.cfg.hours[s]))
		ok(w[s] == 1.0 and w.values().max() == 1.0 and w.values().reduce(func(a, b): return a + b) == 1.0 and LightSet.set_of(float(LightSet.cfg.hours[s])) == s, "%s: at its hour it counts alone" % s)
	for hour: float in [0.0, 3.0, 6.0, 6.6, 17.4, 18.0, 21.0, 24.0]:
		LightSet.at = LightSet.own()
		for s in LightSet.cfg.sets:
			for k in LightSet.cfg.order:
				LightSet.put(k, 100.0, s)
		var sh := Look.shade_at(height(hour))
		ok(is_same(LightSet.over(sh, hour), sh) and LightSet.haze(0.0001, hour) == 0.0001 and LightSet.sun_way(clock(hour), hour) == clock(hour), "nothing of it at %.1f" % hour)
	for hour in [9.5, 12.0, 14.5]:
		ok(LightSet.weights(hour).noon == 1.0, "noon counts in full at %.1f, as in LOOK1" % hour)
	# from set to set without a jump: the sliders at opposite ends, the day in steps as the game takes them
	for turn in 2:
		LightSet.at = LightSet.own()
		for k in LightSet.cfg.order:
			for i in 3:
				LightSet.put(k, 100.0 if (i + turn) % 2 == 0 else -100.0, LightSet.cfg.sets[i])
		var most := 0.0
		var when := 0.0
		var lowest := 90.0
		var before := all_at(5.0)
		for i in range(1, 951):
			var hour := 5.0 + i * 0.015
			var now := all_at(hour)
			for j in now.size():
				if absf(now[j] - before[j]) > most:
					most = absf(now[j] - before[j])
					when = hour
			before = now
			if hour > 7.0 and hour < 17.0:
				lowest = minf(lowest, up(hour))
		ok(most < 0.05, "no jump in the day (the largest step %.3f at %.2f)" % [most, when])
		ok(lowest > 9.9, "the sun is never lower than 10 degrees between 7 and 17 (%.1f)" % lowest)
	# old and new
	light("sun", 50)
	LightSet.old = true
	ok(LightSet.now().noon.sun == 0.0 and LightSet.at.noon.sun == 50.0, "old: the light as delivered, and his sliders stay where they are")
	# kept
	LightSet.put("haze", -30.0, "late")
	LightSet.write()
	LightSet.old = false
	LightSet.at = LightSet.own()
	LightSet.read()
	ok(LightSet.at.noon.sun == 50.0 and LightSet.at.late.haze == -30.0 and LightSet.at.morning.haze == 0.0 and LightSet.old, "kept for the next time")
	LightSet.cfg.own.noon.sun = 20
	LightSet.at = LightSet.own()
	LightSet.old = false
	LightSet.read()
	ok(LightSet.at.noon.sun == 20.0 and not LightSet.moved() and not LightSet.old, "the game's own light is another now: his old sliders are not laid on top of it")
	LightSet.cfg.own.noon.sun = 0
	# what LOOK1 wrote, letter by letter
	var six := {"sun": 12.0, "warm": -30.0, "shade": 45.0, "blue": 0.0, "colour": 8.0, "haze": -100.0}
	FileAccess.open(LightSet.FILE, FileAccess.WRITE).store_string(JSON.stringify({"at": six, "own": {"sun": 0.0, "warm": 0.0, "shade": 0.0, "blue": 0.0, "colour": 0.0, "haze": 0.0}, "old": false}, " "))
	LightSet.at = LightSet.own()
	LightSet.read()
	ok(six.keys().all(func(k): return LightSet.at.noon[k] == six[k]), "a file of LOOK1: his six numbers are the noon set (%s)" % LightSet.told())
	ok(LightSet.at.noon.high == 0.0 and LightSet.at.noon.contrast == 0.0 and LightSet.at.morning == LightSet.own().morning and LightSet.at.late == LightSet.own().late, "and nothing else is moved")
	LightSet.write()
	LightSet.at = LightSet.own()
	LightSet.read()
	ok(six.keys().all(func(k): return LightSet.at.noon[k] == six[k]), "written in the new form and read again: still his")
	ok(LightSet.sound(six) == LightSet.at, "a report of LOOK1 opens the same way")
	LightSet.at = LightSet.own()
	for one in ["sun:20", "late.haze:-40", "all.warm:30"]:
		LightSet.say(one)
	ok(LightSet.told() == "morning: warm +30; noon: sun +20, warm +30; late: warm +30, haze -40", "the start words: %s" % LightSet.told())
	for broken in ["{\"at\": {\"noon\": 3, \"late\": [1]}, \"own\": {}}", "{\"at\": {\"sun\": ", "[1]", "{\"at\": {\"sun\": \"x\", \"warm\": 900}, \"own\": {}}"]:
		FileAccess.open(LightSet.FILE, FileAccess.WRITE).store_string(broken)
		LightSet.at = LightSet.own()
		LightSet.read()
		ok(LightSet.at.noon.sun == 0.0 and LightSet.at.noon.warm <= 100.0, "a broken file does no harm")
	DirAccess.remove_absolute(LightSet.FILE)
	print("%d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)
