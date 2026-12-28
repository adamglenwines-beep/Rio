extends SceneTree
## V14 (26 Dec 2026): a living shore. The islands' pictures of when each wave arrives and how much of the swell comes in (tools/sea/shore_waves.py), the calm behind
## breakwalls and quays built in play (scripts/shore_waves.gd), the switch, and that every number of data/water.json -> live is one the shaders know.
var n := 0
var bad := 0


func ok(what: String, yes: bool) -> void:
	n += 1
	if not yes:
		bad += 1
		print("FAILED: ", what)


func _init() -> void:
	StoneRun.ready()
	var sw: Dictionary = StoneRun.cfg.switches.get("sea_shore", {})
	ok("the switch is there, on, with a start word for the old way", bool(sw.get("on", false)) and sw.get("off", "") == "--oldshore" and str(sw.get("button", "")) != "")
	StoneRun.set_on("sea_waves", true)
	StoneRun.set_on("sea_shore", true)
	ok("on: the sea's shader has the living shore", not SeaMend.words().has("OLD_SHORE"))
	StoneRun.set_on("sea_shore", false)
	ok("off: it has the shore of before", SeaMend.words().has("OLD_SHORE"))
	StoneRun.set_on("sea_shore", true)
	StoneRun.set_on("sea_waves", false)
	ok("off too with the calmer waves off", SeaMend.words().has("OLD_SHORE"))
	StoneRun.set_on("sea_waves", true)

	var water: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/water.json"))
	var L: Dictionary = water.live
	var part := FileAccess.get_file_as_string("res://shaders/shore_sea.gdshaderinc")
	for key in L:
		if not str(key).begins_with("_") and not L[key] is Dictionary and key != "uneven":
			ok("live." + key + " is a setting of the sea's shader", part.contains(" live_" + key + " "))
	ok("every settings block says what it is about", L.has("_about") and L.land.has("_about") and L.walls.has("_about"))

	# N2: long foam fronts on these same waves
	var sf: Dictionary = StoneRun.cfg.switches.get("sea_fronts", {})
	ok("N2: the switch is there, on, with a start word for the old way", bool(sf.get("on", false)) and sf.get("off", "") == "--oldfronts" and str(sf.get("button", "")) != "")
	ok("N2: on, no word is set", ShoreWaves.fronts() and SeaMend.words() == [])
	StoneRun.set_on("sea_fronts", false)
	ok("N2: off, only its own word", SeaMend.words() == ["OLD_FRONTS"] and ShoreWaves.on() and SeaMend.shader().code.contains("\n#define OLD_FRONTS\n"))
	StoneRun.set_on("sea_fronts", true)
	StoneRun.set_on("sea_shore", false)
	ok("N2: without the living shore it is off too", not ShoreWaves.fronts())
	StoneRun.set_on("sea_shore", true)
	var F: Dictionary = water.fronts
	for key in F:
		if not str(key).begins_with("_") and not F[key] is Dictionary:
			ok("fronts." + key + " is a setting of the sea's shader and says what it is about", part.contains(" fronts_" + key + " ") and (F.has("_" + key) or key == "rocks"))
	ok("N2: a wave is white along its whole length before it is ashore, and gone before the next", F["break"][0] > F["break"][1] and F.lace[1] < 6.0 and F.land.long.size() == 4)
	var fp := (load("res://textures/foam_front.png") as Texture2D).get_image()
	ok("N2: the foam picture is there, with smaller copies for far off", fp != null and fp.get_width() == 1024 and fp.has_mipmaps())

	var sea := Sea.new()
	var mat := ShaderMaterial.new()
	mat.shader = SeaMend.shader()
	sea.setup(mat, 0.0)
	var way: Vector2 = sea.waves[0][0]
	var beat := TAU / float(sea.waves[0][4])
	var pace := float(sea.waves[0][4]) / float(sea.waves[0][1])
	ok("a small slow sea: 6 to 9 seconds between waves (%.2f)" % beat, beat > 6.0 and beat < 9.0)

	var S: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/sea.json"))
	for isl in S.islands:
		var name := str(isl.name)
		var half: float = isl.get("half", (JSON.parse_string(FileAccess.get_file_as_string("res://data/islands/%s.json" % name)) as Dictionary).half)
		var side := int(round(2.0 * (half + float(S.shore_margin))))
		var raw := FileAccess.get_file_as_bytes("res://data/islands/%s_waves.bin" % name).decompress(side * side * 4, FileAccess.COMPRESSION_DEFLATE)
		ok(name + ": its picture fits the island", raw.size() == side * side * 4)
		if raw.size() != side * side * 4:
			continue
		var im := Image.create_from_data(side, side, false, Image.FORMAT_RGH, raw)
		var deep := FileAccess.get_file_as_bytes("res://data/islands/%s_floor.bin" % name)
		var hgt := func(x: int, y: int) -> float: return deep.decode_half(2 * (y * side + x))
		# out at sea, along the edge of the square the waves come from, the crests must be those of the swell that is drawn there: way and pace
		var g := Vector2.ZERO
		var cnt := 0
		for i in range(10, side - 30, 7):
			var y := side - 12 if way.y < 0.0 else 12
			if hgt.call(i, y) < -8.0 and hgt.call(i + 8, y) < -8.0:
				var a := Vector2((im.get_pixel(i + 8, y).r - im.get_pixel(i, y).r) / 8.0, (im.get_pixel(i, y + 4).r - im.get_pixel(i, y - 4).r) / 8.0)
				if a.length() < 1.0:
					g += a
					cnt += 1
		g /= maxi(cnt, 1)
		ok("%s: made for today's first wave (%d spots, %.0f degrees off, %.2f of its pace). If not: tools/sea/shore_waves.py" % [name, cnt, rad_to_deg(absf(g.angle_to(way))), 1.0 / maxf(g.length(), 0.001) / pace],
			cnt > 10 and absf(g.angle_to(way)) < deg_to_rad(15.0) and absf(g.length() * pace - 1.0) < 0.2)
		# the last metres: going straight at the land, the wave must come later the nearer the land: the crests face it
		var turned := 0
		var all := 0
		var low := 9.0
		var high := 0.0
		for y in range(8, side - 8, 5):
			for x in range(8, side - 8, 5):
				var h: float = hgt.call(x, y)
				var c := im.get_pixel(x, y)
				low = minf(low, c.g)
				high = maxf(high, c.g)
				if h < -0.15 and h > -2.0:
					var up := Vector2(hgt.call(x + 3, y) - hgt.call(x - 3, y), hgt.call(x, y + 3) - hgt.call(x, y - 3))
					var t := Vector2(im.get_pixel(x + 3, y).r - im.get_pixel(x - 3, y).r, im.get_pixel(x, y + 3).r - im.get_pixel(x, y - 3).r)
					if up.length() > 0.3 and t.length() > 0.05:
						all += 1
						turned += 1 if absf(up.angle_to(t)) < deg_to_rad(60.0) else 0
		ok("%s: in under 2 m of water the waves face the land (%d of %d within 60 degrees)" % [name, turned, all], all > 20 and turned > all * 0.7)
		ok("%s: calm corners and open coast (%.2f to %.2f)" % [name, low, high], low >= 0.2 and low < 0.5 and high > 0.95)

	_walls(L.walls, way)
	print("%d checks, %d failed" % [n, bad])
	quit(0 if bad == 0 else 1)


## A bare open sea with one wall, or two, in it.
func _walls(W: Dictionary, way: Vector2) -> void:
	var side := 200
	var base := Image.create(side, side, false, Image.FORMAT_RGH)
	for y in side:
		for x in side:
			base.set_pixel(x, y, Color(0.2 * (way.x * x + way.y * y) + 40.0, 1.0, 0.0))
	var rect := Vector4(-100.0, -100.0, 1.0 / side, 1.0 / side)
	var over := way.orthogonal()
	var wall := PackedVector2Array([-over * 30.0, over * 30.0])
	var t0 := Time.get_ticks_msec()
	var im := ShoreWaves.calm(base, rect, wall, W, way)
	print("calm behind one wall of 60 m: ", Time.get_ticks_msec() - t0, " ms (on a thread in the game)")
	var at := func(i: Image, p: Vector2) -> float: return i.get_pixel(int(p.x + 100.0), int(p.y + 100.0)).g
	var behind: float = at.call(im, way * 8.0)
	ok("right behind a long wall it is calm (%.2f)" % behind, behind < 0.35)
	ok("further behind less so (%.2f, %.2f)" % [at.call(im, way * 22.0), at.call(im, way * 40.0)], at.call(im, way * 22.0) > behind and at.call(im, way * 40.0) > at.call(im, way * 22.0))
	ok("beyond its reach nothing is changed", at.call(im, way * (float(W.reach) + 10.0)) == 1.0)
	ok("before it, where the waves come from, nothing is changed (%.2f)" % at.call(im, way * -6.0), at.call(im, way * -6.0) > 0.98)
	ok("past its end the swell comes in (%.2f)" % at.call(im, way * 8.0 + over * 50.0), at.call(im, way * 8.0 + over * 50.0) > 0.75)
	ok("when a wave arrives is not changed", absf(im.get_pixelv(Vector2i(108, 92)).r - base.get_pixelv(Vector2i(108, 92)).r) < 0.05)
	ok("the picture as made is not touched", at.call(base, way * 8.0) == 1.0)
	ok("no wall: exactly the picture as made", ShoreWaves.calm(base, rect, PackedVector2Array(), W, way).get_data() == base.get_data())
	ok("the same wall twice gives the same picture", ShoreWaves.calm(base, rect, wall, W, way).get_data() == im.get_data())
	var twice := wall.duplicate()
	twice.append_array(wall)
	ok("two walls in one place do not calm twice", absf(at.call(ShoreWaves.calm(base, rect, twice, W, way), way * 8.0) - behind) < 0.01)
	# a list as the game has it
	var S := [{"kind": "breakwall", "pts": [Vector2(0, 0), Vector2(10, 0), Vector2(20, 5)]}, {"kind": "pier", "at": Vector2.ZERO}]
	ok("a breakwall of two pieces is two pieces, a pier is none", ShoreWaves.segments(S, func(p: Vector2) -> Vector2: return p).size() == 4)
	ok("a wall outside every island's picture is left out", ShoreWaves.segments(S, func(_p: Vector2) -> Vector2: return Vector2(INF, INF)).is_empty())
