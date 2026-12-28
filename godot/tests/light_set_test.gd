extends SceneTree
## LOOK1: the light sliders without a game. All at 0: the light is handed back untouched, at every hour. Moved: each does what its word says, by day
## only. They are kept on their own, and forgotten when the game's own light becomes another.
##   godot --headless --path godot -s tests/light_set_test.gd

var checks := 0
var fails := 0


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("FAIL: ", what)


func height(hour: float) -> float:
	return sin((hour - 6.0) / 12.0 * PI)


func light(which := "", v := 0.0, hour := 12.0) -> Dictionary:
	LightSet.at = LightSet.own()
	if which != "":
		LightSet.put(which, v)
	return LightSet.over(Look.shade_at(height(hour)), height(hour))


func _init() -> void:
	Look.ready()
	if FileAccess.file_exists(LightSet.FILE):
		DirAccess.remove_absolute(LightSet.FILE)                  # (the test's own save folder)
	LightSet.ready()
	for k in LightSet.cfg.order:                                # the rules are tried from 0, whatever the game's own light is
		LightSet.cfg.own[k] = 0
	LightSet.at = LightSet.own()
	ok(LightSet.cfg.order.size() == 6 and not LightSet.moved() and LightSet.told() == "", "six sliders, none moved")
	for i in 97:
		var h := height(i * 0.25)
		var sh := Look.shade_at(h)
		ok(is_same(LightSet.over(sh, h), sh) and LightSet.haze(0.00012345, h) == 0.00012345, "all at 0: nothing is touched at %.2f" % (i * 0.25))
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
	ok(LightSet.haze(0.0001, 1.0) > 0.002, "haze: more")
	light("haze", -100)
	ok(LightSet.haze(0.0001, 1.0) == 0.0, "haze: none")
	for hour: float in [0.0, 6.0, 7.2, 17.0, 21.0]:
		ok(is_same(light("sun", 100, hour).sun, Look.shade_at(height(hour)).sun), "nothing of it at %.1f" % hour)
	# old and new
	light("sun", 50)
	LightSet.old = true
	ok(LightSet.now().sun == 0.0 and LightSet.at.sun == 50.0, "old: the light as delivered, and his sliders stay where they are")
	# kept
	LightSet.write()
	LightSet.old = false
	LightSet.at = LightSet.own()
	LightSet.read()
	ok(LightSet.at.sun == 50.0 and LightSet.old, "kept for the next time")
	LightSet.cfg.own.sun = 20
	LightSet.at = LightSet.own()
	LightSet.old = false
	LightSet.read()
	ok(LightSet.at.sun == 20.0 and not LightSet.moved() and not LightSet.old, "the game's own light is another now: his old sliders are not laid on top of it")
	LightSet.cfg.own.sun = 0
	for broken in ["{\"at\": {\"sun\": ", "[1]", "{\"at\": {\"sun\": \"x\", \"warm\": 900}, \"own\": {}}"]:
		FileAccess.open(LightSet.FILE, FileAccess.WRITE).store_string(broken)
		LightSet.at = LightSet.own()
		LightSet.read()
		ok(LightSet.at.sun == 0.0 and LightSet.at.warm <= 100.0, "a broken file does no harm")
	DirAccess.remove_absolute(LightSet.FILE)
	print("%d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)
