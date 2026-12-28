class_name SeaMend
extends RefCounted
## V12 (25 Dec 2026): the repairs of the sea: round glints only where the sun falls, darker sand, broken rock in place of dark blobs on the sea floor, and a
## softer mirror of the sky (data/water.json -> mend; Test tools "Sea: repairs"; --oldsea). Both looks are one file, shaders/water.gdshader: the old one is
## the same text with OLD_SEA set, made here the first time it is asked for. Drawing only.

const FILE := "res://shaders/water.gdshader"
static var _made := {}                                       # the other ways of reading it, made when first asked for


static func on() -> bool:
	return StoneRun.on("sea_mend")


## V13: a calmer sea whose swell reads from above, and foam as broken lace (water.json -> lace). With the old sea (V12 off) it is off too.
static func lace() -> bool:
	return StoneRun.on("sea_waves") and on()


## Y5: wind on the open water: patches of small sharp waves, white caps and streaks of sun, calmer and darker water between (water.json -> open).
static func open_water() -> bool:
	return StoneRun.on("sea_open") and lace()


## Which words are set in the shader's text: OLD_SEA = the sea before V12 (and then with the floor and the waves it had), OLD_FLOOR = the floor at Cala before V12b,
## OLD_WAVES = the swell's look and the foam before V13, OLD_ISLES = the floor of the other shores before V13.
static func words() -> Array:
	var w := []
	if not on():
		w.append("OLD_SEA")
	if not SeaBeds.on():
		w.append("OLD_FLOOR")
	if not lace():
		w.append("OLD_WAVES")
	if not SeaBeds.isles():
		w.append("OLD_ISLES")
	if not SeaBeds.deep():
		w.append("OLD_DEPTH")                                  # Y4: the floor as sharp and dark in the deep as in the shallows, one even net of light
	if not ShoreWaves.on():
		w.append("OLD_SHORE")                                  # V14: the shore of before the living one
	if not ShoreWaves.fronts():
		w.append("OLD_FRONTS")                                 # N2: the foam at the beach and the rocks as in v1.464
	if not open_water():
		w.append("OLD_OPEN")                                   # Y5: the open sea from high up as in v1.424
	return w


static func shader() -> Shader:
	var w := words()
	if w.is_empty():
		return load(FILE)
	var key := "+".join(w)
	if not _made.has(key):
		var sh := Shader.new()
		sh.code = (load(FILE) as Shader).code.replace("shader_type spatial;", "shader_type spatial;\n#define " + "\n#define ".join(w))
		_made[key] = sh
	return _made[key]


## The numbers of data/water.json -> mend, each as mend_<name>, and of -> lace (V13), each as lace_<name>.
static func numbers(m: ShaderMaterial, water: Dictionary) -> void:
	m.set_shader_parameter("open_waves", load("res://textures/wind_waves_n.png"))      # Y5
	m.set_shader_parameter("open_wind", Wind.way())
	for block in ["mend", "lace", "live", "fronts", "open"]:
		var d: Dictionary = water.get(block, {})
		for key in d:
			var v = d[key]
			if str(key).begins_with("_") or (block == "lace" and key in ["height", "sharp"]):      # (those two: scripts/sea.gd)
				continue
			if block in ["live", "fronts"]:                                     # V14 (bake: the tool's; land and uneven: scripts/shore_waves.gd)
				if v is Array:
					m.set_shader_parameter(block + "_" + key, Vector2(v[0], v[1]) if v.size() == 2 else (Vector3(v[0], v[1], v[2]) if v.size() == 3 else Vector4(v[0], v[1], v[2], v[3])))
				elif not v is Dictionary and key != "uneven":
					m.set_shader_parameter(block + "_" + key, float(v))
				continue
			if v is Array and v.size() == 3:
				m.set_shader_parameter("%s_%s" % [block, key], Color(v[0], v[1], v[2]))
			elif v is Array:
				m.set_shader_parameter("%s_%s" % [block, key], Vector2(v[0], v[1]))
			else:
				m.set_shader_parameter("%s_%s" % [block, key], float(v))
