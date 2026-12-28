extends SceneTree
## V13 (26 Dec 2026): the calmer open sea and the lace foam (data/water.json -> lace, scripts/sea.gd, scripts/sea_mend.gd).
var n := 0
var bad := 0


func ok(what: String, yes: bool) -> void:
	n += 1
	if not yes:
		bad += 1
		print("FAILED: ", what)


func _init() -> void:
	var sw: Dictionary = {}
	StoneRun.ready()
	sw = StoneRun.cfg.switches.get("sea_waves", {})
	ok("the switch is there, on, with a start word for the old way", bool(sw.get("on", false)) and sw.get("off", "") == "--oldwaves" and str(sw.get("button", "")) != "")
	var water: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/water.json"))
	var L: Dictionary = water.lace
	for key in L:
		if not str(key).begins_with("_") and not key in ["height", "sharp"]:
			ok("lace." + key + " is a setting of the sea's shader", (load(SeaMend.FILE) as Shader).code.contains(" lace_" + key + " ") or (load(SeaMend.FILE) as Shader).code.contains(" lace_" + key + ";"))
	StoneRun.set_on("sea_waves", true)
	var sea := Sea.new()
	var mat := ShaderMaterial.new()
	mat.shader = SeaMend.shader()
	sea.setup(mat, 0.0)
	var new_h := _heights(sea)
	var dirs := []
	for w in sea.waves:
		dirs.append([w[0], w[6]])
	var windy := Wind.way()
	ok("an ordinary day: about 1.2 m from dip to crest (%.2f)" % new_h[0], new_h[0] > 1.05 and new_h[0] < 1.35)
	ok("the boats still bob: over 0.5 m up and down in a minute somewhere at sea (%.2f)" % new_h[1], new_h[1] > 0.5)
	ok("the waves can never fold over", _fold(sea) < 1.0)
	ok("the shader has the same heights", is_equal_approx((mat.get_shader_parameter("roll_a") as Array)[0].w, sea.waves[0][2]))
	StoneRun.set_on("sea_waves", false)
	sea.set_waves()
	var old_h := _heights(sea)
	ok("switched off: the old height, about 2 m (%.2f)" % old_h[0], old_h[0] > 1.8 and old_h[0] < 2.2)
	ok("the ratio is the one number in data", absf(new_h[0] / old_h[0] - float(L.height)) < 0.02)
	var same := true
	for i in sea.waves.size():
		same = same and dirs[i][0].is_equal_approx(sea.waves[i][0]) and is_equal_approx(dirs[i][1], sea.waves[i][6])
	ok("directions and lengths stay, and with them the wind", same and Wind.way().is_equal_approx(windy))
	ok("the old way: its word is in the text", SeaMend.words() == ["OLD_WAVES", "OLD_SHORE", "OLD_FRONTS", "OLD_OPEN"] and SeaMend.shader().code.contains("#define OLD_WAVES"))
	StoneRun.set_on("sea_waves", true)
	ok("and on again: none", SeaMend.words() == [])
	print("SEA waves: %.2f m from dip to crest now, %.2f m before; one spot goes up and down %.2f and %.2f m in a minute" % [new_h[0], old_h[0], new_h[1], old_h[1]])
	sea.free()
	print("Sea waves tests: %d checks, %d failed" % [n, bad])
	quit(1 if bad else 0)


## [the usual measure of a sea: the mean of the highest third of the waves, dip to crest (four times the spread of the heights); the up and down of one spot in a minute]
func _heights(sea: Sea) -> Array:
	var sum := 0.0
	var sq := 0.0
	var many := 0
	for i in 400:
		var h := sea.height_at(Vector2(300.0 + (i % 20) * 37.0, 300.0 + (i / 20) * 53.0), i * 3.7, false)
		sum += h
		sq += h * h
		many += 1
	var lo := 9.0
	var hi := -9.0
	for i in 120:
		var h := sea.height_at(Vector2(321.0, 87.0), i * 0.5, false)
		lo = minf(lo, h)
		hi = maxf(hi, h)
	return [4.0 * sqrt(sq / many - pow(sum / many, 2.0)), hi - lo]


func _fold(sea: Sea) -> float:
	var s := 0.0
	for w in sea.waves:
		s += float(w[1]) * float(w[3]) * float(w[2])
	return s
