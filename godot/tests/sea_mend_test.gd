extends SceneTree
## V12 (25 Dec 2026): the repairs of the sea (scripts/sea_mend.gd, data/water.json -> mend): the switch, both looks in one file, and every number known to the shader.
## godot --headless --path godot -s tests/sea_mend_test.gd

var bad := 0
var n := 0


func ok(what: String, yes: bool) -> void:
	n += 1
	if not yes:
		bad += 1
		print("FAILED: ", what)


func _init() -> void:
	StoneRun.ready()
	var sw: Dictionary = StoneRun.cfg.switches.get("sea_mend", {})
	ok("the switch is there, on, with a start word for the old sea", bool(sw.get("on", false)) and sw.get("off", "") == "--oldsea" and sw.get("button", "") == "Sea: repairs")
	var new_one := SeaMend.shader()
	StoneRun.set_on("sea_mend", false)
	var old_one := SeaMend.shader()
	ok("off gives another shader, the same one each time", old_one != new_one and SeaMend.shader() == old_one)
	StoneRun.set_on("sea_mend", true)
	ok("on again gives the first", SeaMend.shader() == new_one)
	ok("the old one is the same text with OLD_SEA set", old_one.code.replace("\n#define OLD_SEA\n#define OLD_FLOOR\n#define OLD_WAVES\n#define OLD_ISLES\n#define OLD_DEPTH\n#define OLD_SHORE\n#define OLD_OPEN", "") == new_one.code and old_one.code.contains("#define OLD_SEA") and not new_one.code.contains("#define OLD_SEA"))

	var water: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/water.json"))
	var mend: Dictionary = water.mend
	var known := {}
	for line in new_one.code.split("\n"):
		if line.begins_with("uniform ") and line.contains(" mend_"):
			known[line.split(" mend_")[1].split(" ")[0].trim_suffix(";")] = line.split(" ")[1]
	var kinds := {"float": 0, "vec2": 2, "vec3": 3}
	var told := ""
	for key in mend:
		if str(key).begins_with("_"):
			told += str(mend[key])
	for key in mend:
		if str(key).begins_with("_"):
			continue
		if key == "sky_high":                                  # (V12b: read by main.gd, which mixes the sky's colour for the shader)
			ok("sky_high is a share", float(mend[key]) >= 0.0 and float(mend[key]) <= 1.0)
			continue
		ok("the shader knows mend.%s" % key, known.has(key))
		var size: int = (mend[key] as Array).size() if mend[key] is Array else 0
		ok("mend.%s has as many numbers as the shader wants" % key, size == int(kinds.get(known.get(key, ""), -1)))
	for key in known:
		ok("mend_%s has its number in data/water.json" % key, mend.has(key))
	ok("the numbers are told in plain words", told.length() > 800)

	# what was asked for, and what had to stay
	var was: Array = water.depth.floor_sand
	ok("the shared sand is darker and less yellow", mend.sand[0] < was[0] - 0.1 and mend.sand[1] < was[1] - 0.1 and mend.sand[0] - mend.sand[2] < was[0] - was[2])
	ok("more mirror, and a softer one", float(mend.gloss) >= 0.3 and float(mend.rough[0]) > float(water.rolling.rough) + 0.2)
	ok("no pale patches low along the water (26 Dec): the mirror is no sharper at a slant than from above, never sharp, and the sky's sheen leaves the big waves out",
		float(mend.rough[1]) >= float(mend.rough[0]) and float(mend.rough_far) >= 0.2 and new_one.code.contains("float past = 1.0 - clamp(to_eye.y + dot(rip, to_eye.xz)"))
	ok("a glint fits in its place", float(mend.glint_size[0]) * 2.0 < float(mend.glint_cell) and float(mend.glint_size[1]) * 2.0 < float(mend.glint_apart))
	ok("the run from sand to turquoise to blue is as it was", water.sea3.shallow == [0.13, 0.42, 0.44] and water.sea3.deep == [0.09, 0.25, 0.37] and water.sea3.body == [2.0, 20.0] and water.sea1.absorb == [0.45, 0.16, 0.12])
	ok("so are the small ripples", water.sea3.ripples == [10.0, 24.0] and water.rolling.look.ripple_amount == 0.24)
	ok("and Cala's own sand (V12b)", water.sea2.bright == 1.2)
	var m := ShaderMaterial.new()
	m.shader = new_one
	SeaMend.numbers(m, water)
	ok("the numbers arrive", m.get_shader_parameter("mend_glints") == float(mend.glints) and m.get_shader_parameter("mend_sheen") is Vector2 and m.get_shader_parameter("mend_sand") is Color)
	print("%d checks, %d failed" % [n, bad])
	quit(1 if bad > 0 else 0)
