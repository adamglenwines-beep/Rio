extends SceneTree
## LIGHT2: the map of light (scripts/shade_map.gd, data/shade_map.json): off as delivered, the copies of the shaders are the game's own with one thing more, and the twins of Godot's materials can do what those of the game use.
##   godot --headless --path godot -s tests/shade_map_test.gd
var n := 0
var bad := 0


func ok(c: bool, what: String) -> void:
	n += 1
	if not c:
		bad += 1
		print("FAIL: ", what)


func _init() -> void:
	ShadeMap.ready()
	var C: Dictionary = ShadeMap.cfg
	ok(not ShadeMap.on() and not bool(C.on), "off as delivered")
	ok(ShadeMap.corners_left() == 1.0, "then all of the soft dark in corners is drawn")
	ok(not ShadeMap.can(), "a run without a window has no map")
	ShadeMap.wanted = 1
	ok(ShadeMap.on(), "the button")
	ShadeMap.wanted = -1
	ok(float(C.day[0]) >= float(LightSet_night()[0]) and float(C.day[1]) <= 0.45, "the map is gone before the lamps are lit, and all there at 8 and at 16 o'clock")
	ok(fmod(float(C.look.square), 8.0 * float(C.look.dot)) == 0.0, "a square is whole groups of eight dots")
	# every shader of the game that the map is for: its own words stay, the reading is the last thing in fragment()
	var lit := 0
	for w: String in C.built + ["window_rooms", "painted_wood", "field", "cliff_solid", "cliff_stone", "wet_rock", "people", "hill_plant", "gozzo", "vine_leaves"]:
		var s: Shader = load("res://shaders/%s.gdshader" % w)
		var c := ShadeMap._copy(s.code)
		ok(c != null, "%s is understood" % w)
		if c == null:
			continue
		lit += 1
		ok(c.code.count("IRRADIANCE") == 1 and c.code.count("{") == c.code.count("}"), "%s: the map is asked once, and all brackets are closed" % w)
		ok(c.code.contains("void fragment()") and c.code.find("sm_light(vec3") < c.code.find("IRRADIANCE") and c.code.rfind("void fragment()") < c.code.find("IRRADIANCE"), "%s: at the end of its fragment()" % w)
	ok(lit >= 20, "%d kinds" % lit)
	for w: String in ["foot_shade", "cloud_shadow", "arrows"]:
		ok(ShadeMap._copy((load("res://shaders/%s.gdshader" % w) as Shader).code) == null, "%s has no light from outside: left alone" % w)
	var trees := {"leaf_cards": "trees", "lemon_leaves": "trees_lemon2", "pine_needles": "trees_pine2"}
	for w: String in C.leave + C.not_seen + C.built:
		ok(ResourceLoader.exists("res://%s/%s.gdshader" % ["kit/props/" + trees[w] if trees.has(w) else "shaders", w]), "there is a %s" % w)
	# brackets in notes, and notes over more than one line
	var odd := ShadeMap._copy("shader_type spatial;\n/* { \n { */\nvoid fragment() {\n\tif (true) { ALBEDO = vec3(1.0); } // }\n}\nvoid light() { }\n")
	ok(odd != null and odd.code.find("IRRADIANCE") < odd.code.find("void light()") and odd.code.find("IRRADIANCE") > odd.code.find("vec3(1.0)"), "a bracket in a note does not count")
	ok(ShadeMap._copy("shader_type spatial;\nrender_mode unshaded;\nvoid fragment() { }") == null, "without light: no map")
	# the twins
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.4, 0.5, 0.6)
	m.roughness = 0.7
	m.vertex_color_use_as_albedo = true
	var t := ShadeMap._twin(m)
	ok(t != null and t.get_shader_parameter("albedo") == m.albedo_color and t.get_shader_parameter("roughness") == m.roughness and "COLOR" in t.shader.code, "a twin has the same colour and roughness")
	var m2: StandardMaterial3D = m.duplicate()
	m2.albedo_color = Color.RED
	ok(ShadeMap._twin(m2).shader == t.shader, "two that can do the same share one shader")
	m2.uv1_triplanar = true
	ok(ShadeMap._twin(m2).shader != t.shader, "two that cannot, do not")
	for k in [["emission_enabled", true], ["transparency", BaseMaterial3D.TRANSPARENCY_ALPHA], ["shading_mode", BaseMaterial3D.SHADING_MODE_UNSHADED]]:
		var x: StandardMaterial3D = m.duplicate()
		x.set(k[0], k[1])
		ok(ShadeMap._twin(x) == null, "%s: left as it is" % k[0])
	print("Shade map: %d checks, %d failed" % [n, bad])
	quit(1 if bad > 0 else 0)


func LightSet_night() -> Array:
	LightSet.ready()
	return [LightSet.cfg.night.from, LightSet.cfg.night.to]
