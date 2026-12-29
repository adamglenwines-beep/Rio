extends SceneTree
## LD1: the ways a save keeps (scripts/kept_ways.gd). godot --headless --path godot -s tests/kept_ways_test.gd
var bad := 0
var n := 0


func ok(c: bool, what: String) -> void:
	n += 1
	if not c:
		bad += 1
		print("  FAIL: ", what)


func _init() -> void:
	var w := PackedVector2Array([Vector2(1.25, -7.1), Vector2(3.3, 4.7), Vector2(8.123456, 0.1)])
	var kept := {"land": {"key": 12, "ways": {"ta>b": w, "cta>b": w}, "near": {"ta>b": Rect2(1, 2, 3, 4)}, "ends": {"ta>b": Vector4(1, 2, 3, 4), "cta>b": Vector4(1, 2, 3, 4), "gone": Vector4()}, "effort": {"ta>b": [w, 17.25], "old": [w, 3.0], "cta>b": [PackedVector2Array(), 2.0]}},
		"boats": {"days": {77: {"a": {"out": [4.0, 0.01, 0.0]}}, 78: {}}, "alone": {"3": 5}}}
	var text := KeptWays.pack(kept)
	KeptWays.from_save(str_to_var(var_to_str(text)))
	ok(KeptWays.land.ways == {"ta>b": w, "cta>b": w} and KeptWays.land.near["ta>b"] == Rect2(1, 2, 3, 4), "the ways come out as they went in, to the last digit")
	ok(KeptWays.land.ends.keys() == ["ta>b", "cta>b"], "with the ends they were found for")
	ok(KeptWays.land.effort == {"ta>b": 17.25}, "an effort is kept only with the very way it is of")
	ok(KeptWays.boats.days.keys() == [77, 78] and KeptWays.boats.alone == {"3": 5}, "the boats' days in their order")
	for clean in [true, false]:                                 # (at once, or beside the game)
		var d: Variant = str_to_var(SaveGame._text({"_head": {"day": 3}, "uses": {"x": Vector2(1, 2)}, "ways": kept.duplicate(true), "zoo": [1, "@WAYS"]}, clean))
		KeptWays.from_save(d.ways if d is Dictionary else null)
		ok(d is Dictionary and d.uses.x == Vector2(1, 2) and d.zoo == [1, "@WAYS"] and KeptWays.land.get("ways", {}).size() == 2, "a whole save written down and read again")
	for wrong in ["", null, 3, "nonsense", "12", "5:AAAA", "-4:AAAA", text.left(40)]:
		KeptWays.from_save(wrong)
		ok(KeptWays.land.is_empty() and KeptWays.boats.is_empty(), "nothing usable in the save (%s): nothing is kept, and nothing breaks" % str(wrong).left(12))
	var a := {"key": "a", "home": Vector2(1, 2), "out": [0.1, 0.3], "bend": func() -> void: pass}
	ok(KeptWays.number(a) == KeptWays.number({"out": [0.1, 0.3], "key": "a", "home": Vector2(1, 2)}), "the same boat has the same number, however it is written down")
	ok(KeptWays.number({"home_yaw": -0.61086529}) == KeptWays.number({"home_yaw": -0.61086523}) and KeptWays.number({"home_yaw": 0.6}) != KeptWays.number({"home_yaw": 0.63}), "how it points: not to the last digit")
	for k in [["out", [0.1, 0.301]], ["home", Vector2(1, 2.01)], ["key", "b"], ["more", 1]]:
		var b := a.duplicate(true)
		b[k[0]] = k[1]
		ok(KeptWays.number(a) != KeptWays.number(b), "another %s, another number" % k[0])
	for f in KeptWays.LAND_RULES + KeptWays.BOAT_RULES:
		ok(FileAccess.file_exists(f), "%s is there" % f)
	# FPS2: the same version on Windows (its lines end otherwise) and on Linux is the same version; another word is another one
	var words := FileAccess.get_file_as_string("res://data/foot_ways.json").replace("\r", "")
	ok(KeptWays.words_mark(words) == KeptWays.words_mark(words.replace("\n", "\r\n")), "how the lines of a file end does not count")
	ok(KeptWays.words_mark(words) != KeptWays.words_mark(words + " "), "one sign more does")
	var dir := "user://kept_ways_test/"
	DirAccess.make_dir_recursive_absolute(dir)
	for e in ["\n", "\r\n"]:
		var to := FileAccess.open(dir + ("a" if e == "\n" else "b"), FileAccess.WRITE)
		to.store_string(words.replace("\n", e))
		to.close()
	ok(KeptWays.rules([dir + "a"]) == KeptWays.rules([dir + "b"]) and KeptWays.rules([dir + "a"]) != KeptWays.rules(["res://data/movers.json"]), "nor in the files themselves")
	for x in ["a", "b"]:
		DirAccess.remove_absolute(dir + x)
	ok(KeptWays.others({"x": 1, "y": 2}, {"x": 1, "y": 3}) == ["y"] and KeptWays.others({}, {"x": 1}).size() == 1, "the log can say which part is another one")
	KeptWays.reset()
	print("Kept ways tests: %d checks, %d failed" % [n, bad])
	quit(1 if bad else 0)
