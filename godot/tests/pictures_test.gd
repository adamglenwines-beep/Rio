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
	ok("bed_mean" in FileAccess.get_file_as_string("res://shaders/water.gdshader") and not "textureLod(bed_tex" in FileAccess.get_file_as_string("res://shaders/water.gdshader"), "the sea uses that number")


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
