extends SceneTree
## GS1: the graphics settings' choices, levels and file (scripts/quality.gd), without a picture.

var bad := 0
var n := 0


func ok(yes: bool, what: String) -> void:
	n += 1
	if not yes:
		bad += 1
		print("  FAILED: " + what)


func _file(text: String) -> Dictionary:
	var p := "user://graphics_test.json"
	var f := FileAccess.open(p, FileAccess.WRITE)
	f.store_string(text)
	f.close()
	var out := Quality.read(p)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	return out


func _initialize() -> void:                                # (not _init: there is no tree to call then)
	Quality.ready()
	var C: Dictionary = Quality.cfg
	Quality.chosen = {}
	ok(Quality.level() == "now" and Quality.told() == "", "nothing chosen is as now")
	# the data: every row has its place, every choice its word, cost and numbers; every level names what there is
	ok(C.order.size() == C.settings.size(), "every setting has its row")
	for k in C.order:
		var S: Dictionary = C.settings[k]
		ok(S.choices.has("now"), k + " has an as-now")
		for o in S.choices:
			var c: Dictionary = S.choices[o]
			ok(c.word != "" and (c.cost == "" or C.costs.has(c.cost)), "%s %s: word and cost" % [k, o])
			ok(k == "sea" or c.do.keys() == S.choices.now.do.keys(), "%s %s: the same numbers as as-now" % [k, o])
	for l in C.levels:
		ok(Quality.sound(C.levels[l].set) == C.levels[l].set, "level %s names what there is" % l)
	for l in C.old:
		ok(Quality.sound(C.old[l]) == C.old[l], "the old %s names what there is" % l)
	# as now is what project.godot says
	var P := func(k: String): return ProjectSettings.get_setting("rendering/" + k)
	ok(int(C.settings.shadows.choices.now.do.map) == int(P.call("lights_and_shadows/directional_shadow/size")), "as now: the shadows' picture")
	ok(int(C.settings.soft.choices.now.do.filter) == int(P.call("lights_and_shadows/directional_shadow/soft_shadow_filter_quality")), "as now: the shadows' edges")
	var soft: Dictionary = C.settings.soft.choices.very.do      # an edge as wide as Godot's level 5 draws (4 dots), from fewer looks
	ok(absf({3: 2.0, 4: 3.0, 5: 4.0}[int(soft.filter)] * float(soft.wider) - 4.0) < 0.01, "softest: the shadows' edge is 4 dots wide")
	ok(float(C.settings.small.choices.now.do.shapes) == float(P.call("mesh_lod/lod_change/threshold_pixels")), "as now: how fine the shapes are")
	# choosing (not kept: a test must not change anybody's file)
	ok(Quality.set_one("sea", "plain", false) and Quality.choice("sea") == "plain" and Quality.level() == "", "one thing by name")
	ok(not Quality.set_one("sea", "pink", false) and not Quality.set_one("moon", "off", false) and Quality.choice("sea") == "plain", "a name that is not there changes nothing")
	Quality.set_one("limit", "sixty", false)
	for l in C.levels:
		ok(Quality.set_level(l, false) and Quality.level() == l and Quality.choice("limit") == "sixty", "level %s, and the limit stays" % l)
	# BRUSH1, RAIN1: matters of taste, so a level leaves them alone; the marks follow their row at once
	Brush.ready()
	ok(Brush.on and not Rain.on(), "brush marks on and rain off at first")
	Quality.set_one("brush", "off", false)
	Quality.set_one("rain", "on", false)
	ok(not Brush.on, "the row takes the brush marks away")
	for l in C.levels:
		ok(Quality.set_level(l, false) and Quality.level() == l and not Brush.on and Quality.choice("rain") == "on", "level %s leaves brush marks and rain as chosen" % l)
	Quality.back(false)
	ok(Brush.on and Quality.choice("rain") == "now", "back to as now: marks on, rain off")
	Quality.set_level("low", false)
	Quality.back(false)
	ok(Quality.chosen.is_empty(), "back to as now: everything")
	# the file
	ok(_file('{"sea": "plain", "size": "half"}') == {"sea": "plain", "size": "half"}, "a good file")
	ok(_file('{"sea": "plain", "size": "hal') == {}, "a file broken off in the middle")
	ok(_file("") == {} and _file("[1, 2]") == {} and _file("null") == {}, "an empty file, a list, nothing")
	ok(_file('{"sea": 3, "size": "gone", "moon": "off", "glow": "off", "edges": "now"}') == {"glow": "off"}, "only what is known counts, the rest is as now")
	ok(Quality.read("user://not_there.json") == {}, "no file")
	# a sea material gets its own numbers back
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/water.gdshader")
	m.set_shader_parameter("sea2_on", 1.0)
	m.set_shader_parameter("y4_far", Vector2(0.07, 0.22))
	m.set_meta(&"own_numbers", {"sea2_on": 1.0, "y4_far": Vector2(0.07, 0.22)})
	m.set_shader_parameter("sea2_on", 0.0)
	Quality.sea_look(m)
	ok(m.get_shader_parameter("sea2_on") == 1.0 and not m.has_meta(&"own_numbers"), "the sea as it was")
	print("Graphics settings: %d checks, %d failed" % [n, bad])
	quit(0 if bad == 0 else 1)
