extends SceneTree
## BRUSH1 (30 Dec 2026): every house's own brush marks. The same seed gives the same hand, other seeds other ones, all inside the numbers of data/brush.json; worn walls are
## brushed deeper than fine ones; the picture has no lean and no light of its own, repeats without a seam and goes flat in its smaller copies; no other wall gets any.
##   godot --headless --path godot -s tests/brush_marks_test.gd

var checks := 0
var fails := 0


func ok(yes: bool, what: String) -> void:
	checks += 1
	if not yes:
		fails += 1
		print("FAIL: ", what)


func _init() -> void:
	var C := Brush.settings()
	var H: Dictionary = C.house
	# every house its own hand
	var left := 0
	var ways := {}
	var deep := []
	for seed in 400:
		var a := Brush.of(seed, 0.35)
		ok(a == Brush.of(seed, 0.35), "seed %d: the same hand twice" % seed)
		var w := absf(float(a.way))
		var x := absf(float(a.second) - float(a.way))
		ok(w >= float(H.way[0]) and w <= float(H.way[1]), "seed %d: slants %.1f degrees" % [seed, w])
		ok(x >= float(H.cross[0]) and x <= float(H.cross[1]), "seed %d: crosses at %.1f degrees" % [seed, x])
		ok(float(a.size) >= float(H.size[0]) and float(a.size) <= float(H.size[1]) and float(a.shared) >= float(H.shared[0]) and float(a.shared) <= float(H.shared[1]), "seed %d: brush and shares" % seed)
		ok(float(Brush.of(seed, 0.1).depth) < float(Brush.of(seed, 0.75).depth), "seed %d: a worn wall is brushed deeper than a fine one" % seed)
		left += 1 if float(a.way) < 0.0 else 0
		ways[roundi(float(a.way))] = true
		deep.append(float(a.depth))
	ok(left > 140 and left < 260, "about half of them slant to the left (%d of 400)" % left)
	ok(ways.size() > 50, "many different slants (%d)" % ways.size())
	ok(deep.max() - deep.min() > 0.2 * float(H.fresh), "not all equally deep")
	# the switch, and the colour is left alone
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/plaster.gdshader")
	m.set_shader_parameter("tint", Color(0.2, 0.4, 0.6))
	Brush.paint(m, 5, 0.5)
	ok(m.get_shader_parameter("tint") == Color(0.2, 0.4, 0.6), "the wall's colour is as it was")
	ok((m.get_shader_parameter("hand") as Vector4).x > 0.0, "a painted wall has its hand")
	Brush.turn(false)
	ok(not Brush.on, "off")
	Brush.turn(true)
	ok(Brush.on, "and on again")
	ok(FileAccess.get_file_as_string("res://shaders/brush.gdshaderinc").contains("uniform vec4 hand = vec4(0.0,"), "a wall that nobody painted has no marks")
	# the picture
	var im := Image.load_from_file(ProjectSettings.globalize_path("res://textures/" + str(C.picture.file)))
	ok(im != null and im.get_width() == 512 and im.get_height() == 1024, "the picture is there")
	var d := im.get_data()
	var n := im.get_width() * im.get_height()
	var step := d.size() / n
	var sum := [0.0, 0.0, 0.0]
	for i in range(0, d.size(), step):
		for k in 3:
			sum[k] += d[i + k]
	for k in 3:
		ok(absf(sum[k] / n / 255.0 - 0.5) < 0.004, "channel %d is %.4f on the whole, not a half: walls would lean or change their light" % [k, sum[k] / n / 255.0])
	var seam := 0.0
	var beside := 0.0
	for y in im.get_height():
		seam += absf(im.get_pixel(0, y).g - im.get_pixel(511, y).g)
		beside += absf(im.get_pixel(200, y).g - im.get_pixel(201, y).g)
	ok(seam < beside * 1.6, "no seam from end to end (%.1f against %.1f)" % [seam, beside])
	seam = 0.0
	beside = 0.0
	for x in im.get_width():
		seam += absf(im.get_pixel(x, 0).b - im.get_pixel(x, 1023).b)
		beside += absf(im.get_pixel(x, 500).b - im.get_pixel(x, 501).b)
	ok(seam < beside * 1.6, "no seam from top to bottom (%.1f against %.1f)" % [seam, beside])
	var tool_ := FileAccess.get_file_as_string("res://../tools/textures/brush_marks.py")
	if tool_ != "":                                             # (a checkout without the tools has nothing to compare)
		ok(tool_.contains("LONG, WIDE = %.1f, %.1f " % [float(C.picture.long), float(C.picture.wide)]) and tool_.contains("RANGE = %.2f " % float(C.picture.steep)), "the tool and data/brush.json have the same numbers")
	print("brush: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)
