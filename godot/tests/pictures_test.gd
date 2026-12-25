extends SceneTree
## V1 (24 Dec 2026): every picture used in 3D is made ready for the graphics card as data/pictures.json says: with smaller copies for far off, and
## packed unless its line says "plain". So a new picture that somebody forgets is noticed here. Run from the repo root:
##   godot --headless --path godot -s tests/pictures_test.gd            (to mend: python3 tools/textures/set_imports.py, then godot --headless --path godot --import)

var fails := 0
var checks := 0


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("FAIL: ", what)


func _init() -> void:
	var cfg: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/pictures.json"))
	var kinds: Dictionary = cfg.kinds
	ok(str(cfg.about) != "" and not kinds.is_empty(), "data/pictures.json has its list")
	for k in kinds:
		ok(bool(kinds[k]["mipmaps/generate"]), "kind %s: with smaller copies" % k)
	for r in cfg.rules:
		ok(kinds.has(r[1]), "rule %s names a kind there is" % r[0])
	ok(cfg.rules[-1][0] == "*", "the last rule fits everything")
	var used := {}
	var all := _pictures("res://")
	ok(all.size() > 250, "found the pictures (%d)" % all.size())
	for p in all:
		var name: String = p.trim_prefix("res://")
		var c := ConfigFile.new()
		ok(c.load(p + ".import") == OK, name + ": its .import file can be read")
		var alone: bool = (cfg.leave as Array).any(func(w): return name.match(w))
		if alone:
			continue
		var line := 0
		while not name.match(cfg.rules[line][0]):
			line += 1
		used[line] = true
		var want: Dictionary = kinds[cfg.rules[line][1]].duplicate()
		want.merge(cfg.all)
		want.erase("about")
		for key in want:
			var is_now = c.get_value("params", key)
			ok(is_now != null and _same(is_now, want[key]), "%s (%s): %s is %s, should be %s" % [name, cfg.rules[line][1], key, str(is_now), str(want[key])])
	for i in cfg.rules.size():
		ok(used.has(i), "rule %s fits at least one picture" % cfg.rules[i][0])
	_bumps(cfg)
	print("%d checks, %d failed" % [checks, fails])
	quit(1 if fails else 0)


## A picture of bumps packed as two directions has no blue. Shaders must not read a third number from one, or must work it out.
func _bumps(cfg: Dictionary) -> void:
	if int(cfg.kinds.bumps.get("compress/mode", 1)) != 2:
		return
	var plaster := FileAccess.get_file_as_string("res://shaders/plaster_tex.gdshader")
	ok("nm.z = sqrt(" in plaster, "plaster_tex.gdshader works out the third direction of its bumps")
	# what the game itself gets from such a picture: x and y as before, and lengths that leave room for the third
	var img := (load("res://textures/cobble_n.jpg") as Texture2D).get_image()
	ok(img.get_format() == Image.FORMAT_RGTC_RG, "cobble_n is packed as two directions")
	ok(img.has_mipmaps(), "cobble_n has its smaller copies")
	# the numbers written down in data because they were read from an unpacked picture before
	var roofs: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/roofs.json"))
	for f in roofs.models.clay:
		var a: Array = roofs.models.clay[f]
		ok(a.size() == 3 and a.min() > 0.0 and a.max() < 1.0, "roofs.json clay %s is a colour" % f)
	var water: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/water.json"))
	ok((water.floor.bed_mean as Array).size() == 3, "water.json has the pebbles' light")
	ok('Vector3(fv[0], fv[1], fv[2]) if key == "bed_mean"' in FileAccess.get_file_as_string("res://scripts/main.gd"), "the pebbles' light reaches the sea as numbers (as a Color it arrives as 0, and the shallows shone, 25 Dec 2026)")
	_means()
	var sea := FileAccess.get_file_as_string("res://shaders/water.gdshader")
	for k in ["far_crisp", "pebble_crisp"]:                    # (second try, 25 Dec 2026: the far sea went flat and the pebbles ran together)
		ok(float(water.floor.get(k, -1.0)) >= 0.0 and float(water.floor.get(k, -1.0)) <= 1.0, "water.json floor.%s is between 0 and 1" % k)
		ok(sea.count(k) >= 2, "the sea uses " + k)
	ok(sea.count("NOISE(") > 20, "the sea reads noise.png by the slant (NOISE), so that it does not go flat towards the horizon")
	ok("bed_mean" in FileAccess.get_file_as_string("res://shaders/water.gdshader") and not "textureLod(bed_tex" in FileAccess.get_file_as_string("res://shaders/water.gdshader"), "the sea uses that number")


## The averages written down in picture_means.gdshaderinc: each names its picture, and lies close to that picture's own average (which must be the one
## the ground's and the walls' data name).
func _means() -> void:
	var ground: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/ground.json"))
	var look: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/look.json"))
	var water: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/water.json"))
	var named := {"MEAN_SCRUB": str(ground.scrub) + "_c.jpg", "MEAN_DRY": str(ground.dry) + "_c.jpg", "MEAN_SOIL": str(ground.soil) + "_c.jpg",
		"MEAN_STONE_A": str(look.w2.stones[0]), "MEAN_STONE_B": str(look.w2.stones[1]), "MEAN_STONE_C": str(look.w2.stones[2])}
	ok(str(water.floor.floor_sand_tex) == named.MEAN_DRY, "the sea's sand is the dry ground's picture, whose average its shader takes")
	var n := 0
	for l in FileAccess.get_file_as_string("res://shaders/picture_means.gdshaderinc").split("\n"):
		if not l.begins_with("const vec"):
			continue
		n += 1
		var who := l.get_slice(" ", 2)
		var pic := l.get_slice("textures/", 1).get_slice(" ", 0).strip_edges()
		if named.has(who):
			ok(named[who] == pic, "%s is for %s, and the data name %s" % [who, pic, named[who]])
		var nums := l.get_slice("(", 1).get_slice(")", 0).split_floats(",")
		var img := (load("res://textures/" + pic) as Texture2D).get_image()
		if img.is_compressed():
			img.decompress()
		var sum := [0.0, 0.0, 0.0]
		for i in 64:
			for j in 64:
				var c := img.get_pixel(i * img.get_width() / 64 + 5, j * img.get_height() / 64 + 5).srgb_to_linear()
				sum = [sum[0] + c.r, sum[1] + c.g, sum[2] + c.b]
		for k in 3:
			var is_now: float = sum[k] / 4096.0
			ok(absf(is_now - nums[k]) < 0.12 * is_now + 0.004, "%s number %d: %.4f, the picture's %.4f" % [who, k, nums[k], is_now])
	ok(n == 9, "nine averages (%d)" % n)
	ok('load("res://textures/cliff_smooth_c.webp")' in FileAccess.get_file_as_string("res://scripts/cliffs.gd"), "the blocks by the cliffs still use the picture whose average is written down")
	var asks := RegEx.create_from_string("textureLod\\([^;]*, 20\\.0\\)")
	for f in DirAccess.get_files_at("res://shaders"):          # nobody asks a picture for its average any more (packed, that one dot is up to 14% off)
		if f.ends_with(".gdshader") or (f.ends_with(".gdshaderinc") and f != "picture_means.gdshaderinc"):
			ok(asks.search(FileAccess.get_file_as_string("res://shaders/" + f)) == null, f + " reads no average from a picture's smallest copy")


func _same(a, b) -> bool:
	return bool(a) == bool(b) if a is bool or b is bool else int(a) == int(b)


func _pictures(d: String) -> Array:
	var out := []
	for f in DirAccess.get_files_at(d):
		if f.ends_with(".import"):
			var c := ConfigFile.new()
			if c.load(d.path_join(f)) == OK and str(c.get_value("remap", "importer", "")) == "texture":
				out.append(d.path_join(f.trim_suffix(".import")))
	for s in DirAccess.get_directories_at(d):
		if not s.begins_with(".") and not FileAccess.file_exists(d.path_join(s).path_join(".gdignore")):
			out.append_array(_pictures(d.path_join(s)))
	return out
