extends SceneTree
## MIRROR1 (30 Dec 2026): the mirror on the water, without a picture: when it is there, where, what the shaders share, and its row in Menu, Graphics.
## godot --headless --path godot -s tests/sea_mirror_test.gd

var bad := 0
var n := 0


func ok(yes: bool, what: String) -> void:
	n += 1
	if not yes:
		bad += 1
		print("  FAILED: ", what)


func _initialize() -> void:
	var M := SeaMirror.numbers()
	# by the tilt: nothing from his usual height, all of it low down, and no jump between
	ok(SeaMirror.share(38.0) == 0.0 and SeaMirror.share(60.0) == 0.0, "from his usual height there is none")
	ok(SeaMirror.share(8.0) == 1.0 and SeaMirror.share(20.0) == 1.0, "low down all of it")
	var most := 0.0
	for i in 60:
		most = maxf(most, absf(SeaMirror.share(i) - SeaMirror.share(i + 1.0)))
	ok(most < 0.15, "a degree of tilt changes it by %.2f at most" % most)
	# the squares: only with water near land. A made island: land where x < 0, so the water within 100 m of it is x from 0 to 100
	var shore := Image.create_empty(256, 256, false, Image.FORMAT_RF)
	var heights := Image.create_empty(256, 256, false, Image.FORMAT_RF)
	for y in 256:
		for x in 256:
			var at := (x - 128) * 2.0 + 1.0
			shore.set_pixel(x, y, Color(absf(at), 0, 0))
			heights.set_pixel(x, y, Color(-at * 0.1, 0, 0))
	var sq := SeaMirror.squares([{"at": Vector2.ZERO, "half": 224.0}], shore, heights, Vector4(-256, -256, 1 / 512.0, 1 / 512.0), func(p: Vector2) -> Vector2: return p, 64.0, 100.0)
	ok(sq.size() == 2 * 8, "two rows of squares hold water within 100 m of land (%d)" % sq.size())
	for p in sq:
		ok(p.x > 0.0 and p.x < 128.0, "none on dry land, none out at sea")
	# the shaders
	var sea := FileAccess.get_file_as_string(SeaMend.FILE)
	var sheet := FileAccess.get_file_as_string("res://shaders/sea_mirror.gdshader")
	ok(sea.contains("stencil_mode write, 64;") and sheet.contains("stencil_mode read, compare_equal, 64;"), "the sea leaves the mark that the mirror asks for")
	ok(not sea.contains("hint_screen_texture") and not sea.contains("hint_depth_texture"), "the sea itself stays among the solid things")
	var names := {}
	for u in (load("res://shaders/sea_mirror.gdshader") as Shader).get_shader_uniform_list():
		names[str(u.name)] = true
	for k in M:
		if not str(k).ends_with("about") and not k in ["tilt", "tile"]:
			ok(names.has("mir_" + k), "the number %s reaches the shader" % k)
	var theirs := {}
	for u in SeaMend.shader().get_shader_uniform_list():
		theirs[str(u.name)] = true
	for u in names:
		ok(u.begins_with("mir_") or u in ["picture", "far_off"] or theirs.has(u), "%s is one of the sea's own numbers" % u)
	# the row
	Quality.ready()
	ok(Quality.cfg.settings.has("mirror") and Quality.cfg.order.find("mirror") == Quality.cfg.order.find("sea") + 1, "its row stands under the sea's")
	ok(Quality.cfg.levels.low.set.get("mirror", "") == "off" and not Quality.cfg.levels.high.set.has("mirror"), "off at Low, on at High")
	print("Sea mirror test: %d checks, %d failed" % [n, bad])
	quit(1 if bad > 0 else 0)
