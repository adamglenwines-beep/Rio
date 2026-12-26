extends SceneTree
## V13 (26 Dec 2026): the sea floors of all shores: the switch and its word, the plans' size and place, sand before every beach and in every lane, no stone near the
## surface, nothing of it in Cala's own square, and never more lookups than Cala's floor needs.
##   godot --headless --path godot -s tests/sea_isles_test.gd

var n := 0
var bad := 0


func ok(what: String, yes: bool) -> void:
	n += 1
	if not yes:
		bad += 1
		print("FAILED: ", what)


func _init() -> void:

	Island.ready()
	SeaBeds.ready()
	var I: Dictionary = SeaBeds.cfg.isles
	# the switch
	for s in ["sea_mend", "sea_beds", "sea_waves", "sea_isles"]:
		StoneRun.set_on(s, true)
	ok("on: no word is set", SeaMend.words() == [])
	StoneRun.set_on("sea_isles", false)
	ok("off: only its own word", SeaMend.words() == ["OLD_ISLES"] and SeaMend.shader().code.contains("\n#define OLD_ISLES\n"))
	StoneRun.set_on("sea_isles", true)
	StoneRun.set_on("sea_beds", false)
	ok("without Cala's floor these are off too", SeaMend.words() == ["OLD_FLOOR", "OLD_ISLES", "OLD_DEPTH"] and not SeaBeds.isles())
	StoneRun.set_on("sea_beds", true)
	var code: String = (load(SeaMend.FILE) as Shader).code
	for key in I.look:
		if not str(key).begins_with("_"):
			ok(key + " is a setting of the shader", code.contains(" " + key + " = "))
	# never more lookups than over Cala's floor (14 steps, colour, light): the plan, 8 steps, light
	var piece := code.substr(code.find("else if (fdep > isle_low"))
	piece = piece.left(piece.find("// shadows of boats"))          # (Y4 has blocks of its own in it)
	ok("one plan, one light, one place that steps", piece.count("texture(") == 1 and piece.count("textureGrad(") == 2 and piece.contains("k < 8;"))
	ok("a stone's top keeps its distance from the surface by itself", float(I.look.isle_full) >= float(I.tile.hmax))
	# the pictures
	var c := (load("res://kit/sea/isle_stones_c.png") as Texture2D)
	ok("the piece of floor has its size, smaller copies, and is packed", c.get_width() == int(I.tile.dots) and c.get_image().has_mipmaps() and c.get_image().is_compressed())
	# the plans
	var mg := float(Island.sea.get("shore_margin", 32.0))
	var B: Dictionary = (JSON.parse_string(FileAccess.get_file_as_string("res://data/mooring.json")) as Dictionary).beach
	var pk := Island.pack(1)
	var all: Image = SeaBeds.plans(int(pk.size.x), int(pk.size.y)).get_image()
	for isl: Dictionary in Island.isles:
		var side := int(round(2.0 * (float(isl.half) + mg)))
		var path := "res://data/islands/%s_beds.bin" % str(isl.name)
		var by := FileAccess.get_file_as_bytes(path)
		ok("%s: a plan of the depth map's size" % isl.name, by.size() == side * side * 2)
		if by.size() != side * side * 2:
			continue
		var fp := "res://data/islands/%s_sea1_floor.bin" % str(isl.name)
		if not FileAccess.file_exists(fp):
			fp = "res://data/islands/%s_floor.bin" % str(isl.name)
		var fl := FileAccess.get_file_as_bytes(fp)
		var h := func(x: int, z: int) -> float: return fl.decode_half((clampi(z, 0, side - 1) * side + clampi(x, 0, side - 1)) * 2)
		var stony := 0
		var shallow := 0
		var seen := 0
		var beach := 0
		var clean := 0
		var inside := 0
		var way := 0
		for z in range(4, side - 4):
			for x in range(4, side - 4):
				var y: float = h.call(x, z)
				var r := by[(z * side + x) * 2]
				if y < -1.9 and y > -8.0:
					seen += 1
					stony += int(r < 100)
				if y > -1.3 and r < 190:
					shallow += 1
				if y < -1.9 and r > 200:
					way += 1
				if str(isl.name) == "capraia" and r < 190:
					var w := Vector2(x + 0.5 - side * 0.5, z + 0.5 - side * 0.5)
					var q: Array = SeaBeds.cfg.cala.square
					inside += int(Rect2(q[0] + 1.0, q[1] + 1.0, q[2] - 2.0, q[2] - 2.0).has_point(w))
				# a place where a gozzo can be drawn up (data/mooring.json): the first 5 metres off it are sand
				if absf(y - float(B.height)) < 0.5:
					var g := Vector2(h.call(x + 3, z) - h.call(x - 3, z), h.call(x, z + 3) - h.call(x, z - 3)) / 6.0
					if g.length() > float(B.slope[0]) and g.length() < float(B.slope[1]):
						var d := -g.normalized()
						var wet := false
						for m in range(2, int(B.front) + 1):
							wet = wet or h.call(roundi(x + d.x * m), roundi(z + d.y * m)) < -0.45
						if wet:
							beach += 1
							var s := true
							for m in range(1, 6):
								s = s and by[(clampi(roundi(z + d.y * m), 0, side - 1) * side + clampi(roundi(x + d.x * m), 0, side - 1)) * 2] >= 190
							clean += int(s)
		var part := 100.0 * stony / maxf(seen, 1)
		print("%s: stones on %.0f %% of the floor between 1.9 and 8 m, %d m2 of lanes there; %d of %d landing places have sand before them" % [isl.name, part, way, clean, beach])
		ok("%s: there are beds, and sand between them" % isl.name, part > 25.0 and part < 80.0)
		ok("%s: no stones where the water is shallower than 1.3 m" % isl.name, shallow == 0)
		ok("%s: lanes lead out" % isl.name, way > 60)
		ok("%s: sand before every landing place (but on beaches under 8 m long)" % isl.name, beach > 20 and clean >= 0.99 * beach)
		ok("%s: none of it in Cala's own square" % isl.name, inside == 0)
		# and it lies in the packed map where the depth map has the same spot
		var good := true
		for k in 40:
			var x := (k * 37 + 11) % side
			var z := (k * 71 + 5) % side
			var w: Vector2 = (isl.at as Vector2) + Vector2(x + 0.5 - side * 0.5, z + 0.5 - side * 0.5)
			var p := Island.to_map(w, 1) - (pk.lo as Vector2)
			good = good and all.get_pixel(int(p.x), int(p.y)).r8 == by[(z * side + x) * 2]
		ok("%s: each square lies where the depth map has it" % isl.name, good)
	print("%d checks, %d failed" % [n, bad])
	quit(1 if bad > 0 else 0)
