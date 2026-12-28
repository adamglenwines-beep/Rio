extends SceneTree
## V12b (26 Dec 2026): the sea floor at Cala: dark beds, the lane of sand, the stones' shadows and the net of light (scripts/sea_beds.gd, data/sea_beds.json,
## the pictures of tools/sea/cala_beds.py and caustics.py).
## godot --headless --path godot -s tests/sea_beds_test.gd

var checks := 0
var failed := 0


func ok(what: String, good: bool) -> void:
	checks += 1
	if not good:
		failed += 1
		print("  WRONG: ", what)


func _picture(name: String) -> Image:
	return Image.load_from_file(ProjectSettings.globalize_path("res://kit/sea/" + name))


func _initialize() -> void:
	SeaBeds.ready()
	var C: Dictionary = SeaBeds.cfg.cala
	var water: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/water.json"))
	# the switch, and which words the sea's text is read with
	StoneRun.ready()
	var sw: Dictionary = StoneRun.cfg.switches.get("sea_beds", {})
	ok("the switch is there, on, with a start word for the old floor", bool(sw.get("on", false)) and sw.get("off", "") == "--oldfloor" and sw.get("button", "") == "Sea floor at Cala: dark beds")
	var now := SeaMend.shader()
	ok("both on: no word is set", SeaMend.words() == [] and not now.code.contains("#define OLD_"))
	StoneRun.set_on("sea_beds", false)
	ok("the floor off: only the old floor", SeaMend.words() == ["OLD_FLOOR", "OLD_ISLES", "OLD_DEPTH"] and SeaMend.shader().code.contains("\n#define OLD_FLOOR\n") and not SeaMend.shader().code.contains("#define OLD_SEA"))
	var old := SeaMend.shader()
	StoneRun.set_on("sea_mend", false)
	ok("the old sea has the old floor under it", SeaMend.words() == ["OLD_SEA", "OLD_FLOOR", "OLD_WAVES", "OLD_ISLES", "OLD_DEPTH", "OLD_SHORE", "OLD_FRONTS", "OLD_OPEN"] and SeaMend.shader() != old)
	StoneRun.set_on("sea_beds", true)
	ok("also when the floor's own switch is on", not SeaBeds.on() and SeaMend.words() == ["OLD_SEA", "OLD_FLOOR", "OLD_WAVES", "OLD_ISLES", "OLD_DEPTH", "OLD_SHORE", "OLD_FRONTS", "OLD_OPEN"])
	StoneRun.set_on("sea_mend", true)
	ok("on again gives the first", SeaMend.shader() == now and SeaBeds.on())
	# every number has a place in the shader and gets there
	for key in SeaBeds.cfg.look:
		if not str(key).begins_with("_"):
			ok("the shader knows %s" % key, RegEx.create_from_string("uniform (float|vec2|vec3) %s\\b" % key).search(now.code) != null)
	var m := ShaderMaterial.new()
	m.shader = now
	SeaBeds.numbers(m, water)
	ok("the pictures get there", m.get_shader_parameter("sea2_col") != null and m.get_shader_parameter("beds_light") != null and m.get_shader_parameter("net_stack") is Texture2DArray)
	StoneRun.set_on("sea_beds", false)
	var m2 := ShaderMaterial.new()
	m2.shader = SeaMend.shader()
	SeaBeds.numbers(m2, water)
	ok("off: the old floor's pictures", m2.get_shader_parameter("sea2_col") != m.get_shader_parameter("sea2_col") and m2.get_shader_parameter("net_stack") == null)
	StoneRun.set_on("sea_beds", true)
	# the sun's arc of the picture is the game's
	var main_text := FileAccess.get_file_as_string("res://scripts/main.gd")
	var tilt := float(RegEx.create_from_string("const SUN_TILT := ([0-9.]+)").search(main_text).get_string(1))
	ok("the shadows are worked out for the game's own sun (%.2f degrees)" % rad_to_deg(tilt), absf(rad_to_deg(tilt) - float(C.sun_tilt)) < 0.05)
	_floor(C, "cala_beds", 0.28)
	_floor(C, "cala_deep", 0.17)                             # Y4: the same beds, opened up: the same rules hold
	_depth_look(now.code)
	_nets()
	_ways()
	_clock()
	print("Sea beds tests: %d checks, %d failed" % [checks, failed])
	quit(1 if failed > 0 else 0)


## The painted floor against the depths of the game: nothing near the surface, nothing dark in the way of a boat.
func _floor(C: Dictionary, name: String, least: float) -> void:
	print("  ", name)
	var col := _picture(name + "_c.png")
	var hgt := _picture(name + "_h.png")
	var lig := _picture(name + "_s.png")
	var info: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://kit/sea/%s.json" % name))
	ok("colour and height are of one size, the light half as fine", col.get_size() == hgt.get_size() and lig.get_size() * 2 == col.get_size())
	ok("the square is the one in the data", is_equal_approx(float(info.rect[0]), float(C.square[0])) and is_equal_approx(float(info.rect[2]), float(C.square[2])))
	var depths := FileAccess.get_file_as_bytes("res://data/islands/capraia_sea1_floor.bin")
	var rocks: Array = JSON.parse_string(FileAccess.get_file_as_string("res://kit/sea/cala_rocks.json")).rocks
	var spot: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/sea_rocks.json")).spots[0]
	var at := Vector2(spot.at[0], spot.at[1])
	var out := Vector2.from_angle(deg_to_rad(float(spot.open[0][0])))
	var half := float(spot.open[0][1])
	var cell := float(info.rect[2]) / col.get_width()
	var nearest := 99.0
	var dark_in_way := 0
	var high_in_way := 0
	var in_way := 0
	var bedded := 0
	var wet := 0
	var shut := 0
	for i in range(0, col.get_height(), 5):
		for j in range(0, col.get_width(), 5):
			var p := Vector2(float(info.rect[0]) + (j + 0.5) * cell, float(info.rect[1]) + (i + 0.5) * cell)
			var d := _depth(depths, p)
			if d < 0.3:
				continue
			var h := hgt.get_pixel(j, i).r * float(info.hmax)
			var c := col.get_pixel(j, i)
			var light := 0.21 * c.r + 0.72 * c.g + 0.07 * c.b
			var by_rock := false
			for r in rocks:
				if Vector2(float(r.x), float(r.z)).distance_to(p) < float(r.s) * 0.42 + 3.2:
					by_rock = true
			if h > 0.03 and not by_rock:
				nearest = minf(nearest, d - h)
			var q := p - at
			var along := q.dot(out)
			if along > 0.0 and absf(q.dot(out.orthogonal())) < half and c.a > 0.5:
				in_way += 1
				dark_in_way += int(light < 0.24)
				high_in_way += int(h > 0.05)
			if d > 1.3 and d < 9.0 and c.a > 0.9 and not by_rock:
				wet += 1
				bedded += int(light < 0.27)
				var l := lig.get_pixel(j / 2, i / 2)
				shut += int(l.r * 1.2 - 0.1 > 0.5 or l.g * 1.2 - 0.1 < 0.5)
	ok("every stone's top lies at least 1.2 m under the water (nearest %.2f m)" % nearest, nearest >= 1.2)
	ok("K1's open way is there to be looked at (%d dots)" % in_way, in_way > 1000)
	ok("no stone stands in it (%d dots)" % high_in_way, high_in_way == 0)
	ok("and nothing dark lies in it (%d dots)" % dark_in_way, dark_in_way == 0)
	var share := float(bedded) / wet
	ok("%s: between %.0f%% and half of the floor between 1.3 and 9 m is dark bed (%.0f%%)" % [name, least * 100, share * 100], share > least and share < 0.5)
	ok("at noon some of it lies in a stone's shadow, not most (%.1f%%)" % (100.0 * shut / wet), shut > 0 and shut < wet / 3)
	# sand all the way from the beach to the open sea: straight along the lane's middle, six metres to each side
	var bad := 0
	var lane: Array = C.lane
	for k in lane.size() - 1:
		var a := Vector2(lane[k][0], lane[k][1])
		var b := Vector2(lane[k + 1][0], lane[k + 1][1])
		var side := (b - a).normalized().orthogonal()
		for s in 40:
			for w in range(-6, 7):
				var p := a.lerp(b, s / 40.0) + side * w
				var j := int((p.x - float(info.rect[0])) / cell)
				var i := int((p.y - float(info.rect[1])) / cell)
				if j < 0 or i < 0 or j >= col.get_width() or i >= col.get_height() or _depth(depths, p) < 0.3:
					continue
				bad += int(hgt.get_pixel(j, i).r * float(info.hmax) > 0.05 or col.get_pixel(j, i).g < 0.24)
	ok("the lane is plain sand, 12 m wide, from the beach to the open sea (%d places are not)" % bad, bad == 0)


## Y4: the floor with depth: its switch and word, every number in the shader, and the sums that make the deep soft and pale (as the shader does them).
func _depth_look(code: String) -> void:
	var sw: Dictionary = StoneRun.cfg.switches.get("sea_depth", {})
	ok("Y4: the switch is there, on, with a start word", bool(sw.get("on", false)) and sw.get("off", "") == "--flatfloor" and sw.get("button", "") == "Sea: a floor with depth")
	StoneRun.set_on("sea_depth", false)
	ok("off: only its own word, and the floor's pictures of before", SeaMend.words() == ["OLD_DEPTH"] and not SeaBeds.deep())
	StoneRun.set_on("sea_depth", true)
	var D: Dictionary = SeaBeds.cfg.depth
	for key in D:
		if not str(key).begins_with("_"):
			var kind: String = ("vec%d" % D[key].size()) if D[key] is Array else "float"
			ok("the shader knows %s as %s" % [key, kind], code.contains("uniform %s %s =" % [kind, key]))
	var soft := func(way): return float(D.y4_soft[1]) * pow(maxf(way - float(D.y4_soft[0]), 0.0), 1.5)
	var left := func(way): return exp(-float(D.y4_veil[1]) * maxf(way - float(D.y4_veil[0]), 0.0))
	ok("a stone at the beach (1.5 m) is as crisp as before: under 2 cm of blur, nothing lost", soft.call(1.5) < 0.02 and left.call(1.5) == 1.0)
	ok("at 3 m it is still a stone: under 10 cm, four fifths left", soft.call(3.5) < 0.1 and left.call(3.5) > 0.8)
	ok("at 8 m it is a soft shape: over 30 cm, under 0.7 left (%.2f m, %.2f)" % [soft.call(9.0), left.call(9.0)], soft.call(9.0) > 0.3 and left.call(9.0) < 0.7)
	ok("the nets of light are gone by about 8 m", float(D.y4_net[3]) <= 8.5 and float(D.y4_net[2]) + 2.0 < float(D.y4_net[3]))


func _depth(b: PackedByteArray, p: Vector2) -> float:
	var x := clampf(p.x + 223.5, 0.0, 446.99)                      # (between the four squares round it, as the shader reads it)
	var z := clampf(p.y + 223.5, 0.0, 446.99)
	var a := int(z) * 448 + int(x)
	var fx := x - int(x)
	return -lerpf(lerpf(b.decode_half(a * 2), b.decode_half(a * 2 + 2), fx), lerpf(b.decode_half((a + 448) * 2), b.decode_half((a + 449) * 2), fx), z - int(z))


## The nets: each as light on average as no net, and the last as near to the first as any two neighbours.
func _nets() -> void:
	var N: Dictionary = SeaBeds.cfg.nets
	var sheet := _picture("sea_net.png")
	sheet.convert(Image.FORMAT_RG8)
	var side := int(N.dots)
	var steps := int(N.steps)
	var across := int(N.across)
	ok("the sheet holds all moments", sheet.get_size() == Vector2i(side * across, side * steps / across))
	ok("the stack too", SeaBeds.nets().get_layers() == steps and SeaBeds.nets().has_mipmaps())
	var size := side * side
	var d := PackedByteArray()                                   # (red of them all, one after the other)
	var other := 0
	var all: Array[PackedByteArray] = []
	for s in steps:
		all.append(sheet.get_region(Rect2i(s % across * side, s / across * side, side, side)).get_data())
	for s in steps:
		var one := PackedByteArray()
		one.resize(size)
		for i in range(0, size, 3):
			one[i] = all[s][i * 2]
			other += int(all[s][i * 2 + 1] != all[(s + 1) % steps][i * 2])
		d.append_array(one)
	ok("KA10: green is the moment after red, everywhere", other == 0)
	var worst := 0.0
	var gaps := []
	for s in steps:
		var sum := 0
		var gap := 0
		var next := (s + 1) % steps
		for i in range(0, size, 3):
			sum += d[s * size + i]
			gap += absi(d[s * size + i] - d[next * size + i])
		worst = maxf(worst, absf(sum / (size / 3.0) / 255.0 * float(N.most) - 1.0))
		gaps.append(gap)
	ok("a net makes the sand neither lighter nor darker on average (at most %.1f%% off)" % (worst * 100), worst < 0.03)
	ok("KA10: one step of it is short, under 0.15 s, so the lines do not pulse as one moment melts into the next", float(SeaBeds.cfg.look.net_seconds) / steps < 0.15)
	ok("it goes round without a jump", float(gaps[steps - 1]) < 1.35 * (gaps.slice(0, steps - 1).max() as float))


## KA10: the way the net of light runs: a picture for every island that fits its map; where the net is seen it runs towards land, under a metre a second, and neighbours alike.
func _ways() -> void:
	var W: Dictionary = SeaBeds.cfg.ways
	var cell := int(W.cell)
	var mg := float(Island.sea.get("shore_margin", 32.0)) if Island.ready() else 32.0
	var pk := Island.pack(1)
	var all: Image = SeaBeds.ways(int(pk.size.x), int(pk.size.y)).get_image()
	for isl: Dictionary in Island.isles:
		var side := int(round(2.0 * (float(isl.half) + mg)))
		var n := side / cell
		var by := FileAccess.get_file_as_bytes("res://data/islands/%s_lace.bin" % str(isl.name))
		ok("%s: a square of the ways lies on whole metres of its map" % isl.name, side % cell == 0 and by.size() == n * n * 2)
		if by.size() != n * n * 2:
			continue
		var fp := "res://data/islands/%s_sea1_floor.bin" % str(isl.name)
		if not FileAccess.file_exists(fp):
			fp = "res://data/islands/%s_floor.bin" % str(isl.name)
		var fl := FileAccess.get_file_as_bytes(fp)
		var h := func(p: Vector2) -> float: return fl.decode_half((clampi(int(p.y), 0, side - 1) * side + clampi(int(p.x), 0, side - 1)) * 2)
		var seen := 0
		var in_ := 0
		var fast := 0.0
		var pull := 0.0
		for z in range(1, n - 1):
			for x in range(1, n - 1):
				var p := Vector2(x + 0.5, z + 0.5) * cell
				var d: float = h.call(p)
				if d >= -0.3 or d < -6.0:
					continue
				var v := func(a: int, b: int) -> Vector2: return (Vector2(by[(b * n + a) * 2], by[(b * n + a) * 2 + 1]) - Vector2(127.5, 127.5)) / 127.5
				var v0: Vector2 = v.call(x, z)
				fast = maxf(fast, v0.length())
				pull = maxf(pull, maxf(v0.distance_to(v.call(x + 1, z)), v0.distance_to(v.call(x, z + 1))) / cell)
				seen += 1
				var up := 0.0                                      # the floor rises that way, some metres on
				for m in [6.0, 12.0, 20.0]:
					up = maxf(up, float(h.call(p + v0.normalized() * m)) - d)
				in_ += int(up > 0.2)
		ok("%s: it runs in to the shore (%d of %d places)" % [isl.name, in_, seen], in_ > seen * 0.93)
		ok("%s: at a walking pace at most (%.2f m a second)" % [isl.name, fast], fast > 0.5 and fast < 1.0)
		var bent := pull * float(SeaBeds.cfg.look.net_fresh) * 0.5
		ok("%s: before another piece takes over the net is pulled out of shape by two fifths at the very most (%.2f)" % [isl.name, bent], bent < 0.4)
		var lo := Vector2(-(Island.half + mg), -(Island.half + mg))
		var at: Vector2 = ((isl.at as Vector2) - Vector2.ONE * (float(isl.half) + mg) - lo + ((isl.shift[1] as Vector2) if Island.isles.size() > 1 else Vector2.ZERO)) / cell
		var c := all.get_pixelv(Vector2i(at.round()) + Vector2i(n / 2, n / 2))
		ok("%s: it lies in its place in the picture of all islands" % isl.name, c.r8 == by[(n / 2 * n + n / 2) * 2] and c.g8 == by[(n / 2 * n + n / 2) * 2 + 1])


## KA10: the net goes by the sea's clock, which knows nothing of the game's speed: at 1x, 5x and 10x it runs alike, and it stands in a pause.
func _clock() -> void:
	Play.ready()
	var was := Growth.speed
	var went := {}
	for sp in Play.cfg.arrivals.speeds:
		Growth.speed = sp
		for i in 30:
			Sea.tick(1.0 / 30.0)                                  # (it comes to rest, or gathers way)
		var t0 := Sea.now()
		for i in 60:
			Sea.tick(1.0 / 30.0)
		went[sp] = Sea.now() - t0
	Growth.speed = was
	for sp in went:
		var x := float(Play.cfg.arrivals.speeds[sp])
		ok("at %.0fx the net's clock goes %.2f s in 2 s" % [x, went[sp]], is_equal_approx(went[sp], 2.0) if x > 0.0 else went[sp] == 0.0)
	ok("all speeds were tried", went.size() >= 4)
