extends SceneTree
## Y5 (26 Dec 2026): wind on the open water: the switch, the word for the old look, the numbers that reach the shader, and the picture of the wind's waves.
## godot --headless --path godot -s tests/open_sea_test.gd

var bad := 0
var n := 0


func ok(yes: bool, what: String) -> void:
	n += 1
	if not yes:
		bad += 1
		print("  FAILED: ", what)


func _initialize() -> void:
	StoneRun.ready()
	var sw: Dictionary = StoneRun.cfg.switches.get("sea_open", {})
	ok(sw.get("on", false) and sw.get("off", "") == "--oldopen" and sw.has("button"), "one switch, on by default, with a start word for the old way")
	StoneRun.set_on("sea_open", true)
	ok(not SeaMend.words().has("OLD_OPEN"), "on: the new open sea")
	StoneRun.set_on("sea_waves", false)
	ok(SeaMend.words().has("OLD_OPEN"), "without V13's waves it is off too")
	StoneRun.set_on("sea_waves", true)
	var fresh := {}
	for p in RenderingServer.get_shader_parameter_list(SeaMend.shader().get_rid()):
		fresh[p.name] = true
	StoneRun.set_on("sea_open", false)
	ok(SeaMend.words() == ["OLD_OPEN"], "off: only the open sea is the old one")
	var old := {}
	for p in RenderingServer.get_shader_parameter_list(SeaMend.shader().get_rid()):
		old[p.name] = true
	ok(not old.has("open_blow") and not old.has("open_patch") and old.has("mend_glints"), "the old look does not pay for the new one")
	StoneRun.set_on("sea_open", true)
	var W: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/water.json"))
	for key in W.open:
		if not str(key).begins_with("_"):
			ok(fresh.has("open_" + key), "the number open.%s reaches the shader" % key)
	var mat := ShaderMaterial.new()
	mat.shader = SeaMend.shader()
	SeaMend.numbers(mat, W)
	ok((mat.get_shader_parameter("open_wind") as Vector2).is_equal_approx(Wind.way()), "the patches go the way the one wind blows")
	# the picture repeats without a seam, and its crests are narrow, its hollows wide
	var img := Image.load_from_file("res://textures/wind_waves_n.png")
	var w := img.get_width()
	var seam := 0.0
	var inside := 0.0
	var top := 0.0
	var deep := 0.0
	for i in w:
		seam += absf(img.get_pixel(i, 0).b - img.get_pixel(i, w - 1).b)
		inside += absf(img.get_pixel(i, 300).b - img.get_pixel(i, 301).b)
		for k in range(0, w, 16):
			var bent := img.get_pixel(i, (k + 2) % w).b + img.get_pixel(i, (k + w - 2) % w).b - 2.0 * img.get_pixel(i, k).b
			top += bent * bent if bent < 0.0 and img.get_pixel(i, k).b > 0.6 else 0.0
			deep += bent * bent if bent > 0.0 and img.get_pixel(i, k).b < 0.4 else 0.0
	ok(seam < inside * 1.6, "no seam (%.1f at the edge, %.1f inside)" % [seam, inside])
	ok(top > deep * 1.3, "the crests are sharper than the hollows (%.2f, %.2f)" % [top, deep])
	print("open_sea_test: %d checks, %d failed" % [n, bad])
	quit(1 if bad else 0)
