extends SceneTree
## LOAD1: a picture is picked, never the same twice in a row; a missing or broken one is no error; a scripted game never sees the screen.
##   godot --headless --path godot -s tests/loading_screen_test.gd
## With a window and --shots=FOLDER after "--": one picture of each painting.
var n := 0
var bad := 0


func ok(c: bool, what: String) -> void:
	n += 1
	if not c:
		bad += 1
		print("FAIL: ", what)


func _init() -> void:
	LoadingScreen.ready()
	var dir := str(LoadingScreen.cfg.folder)
	var all := LoadingScreen.files(dir)
	ok(all.size() >= 2, "there are pictures in the folder: %s" % str(all))
	for f in LoadingScreen.cfg.pictures:
		ok(all.has(f), "%s has a line and is in the folder" % f)
	var last := ""
	for i in 8:
		var got := LoadingScreen.pick(dir, all, last)
		ok(got[0] != "" and got[1] != null and got[0] != last, "pick %d: another one than %s" % [i, last])
		last = got[0]
	ok(LoadingScreen.pick(dir, PackedStringArray([last]), last)[0] == last, "the only one there is may come again")
	ok(LoadingScreen.pick(dir, PackedStringArray(["gone.jpg", "CREDITS.md", last]), "")[0] == last, "a missing and a broken one are passed over")
	ok(LoadingScreen.pick(dir, PackedStringArray(["gone.jpg"]), "")[1] == null, "none at all: no picture, no error")
	ok(LoadingScreen.files("res://no_such_folder").is_empty(), "no folder: no pictures")
	var s := LoadingScreen.new()
	s.make("", null)
	ok(s.file == "", "the screen stands without a picture too")
	s.free()
	LoadingScreen.due = true
	ok(DisplayServer.get_name() != "headless" or not LoadingScreen.wanted(false), "a run without a window does not see it")
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			ok(not LoadingScreen.wanted(false), "a scripted game does not see it")
			await _shots(a.trim_prefix("--shots="), dir, all)
	print("loading screen: %d checks, %d failed" % [n, bad])
	quit(1 if bad > 0 else 0)


func _shots(to: String, dir: String, all: PackedStringArray) -> void:
	await process_frame
	for f in all:
		var t := Time.get_ticks_msec()
		var got := LoadingScreen.pick(dir, PackedStringArray([f]), "")
		var s := LoadingScreen.new()
		s.make(f, got[1])
		print(f, " read in ", Time.get_ticks_msec() - t, " ms")
		root.add_child(s)
		for i in 3:
			await process_frame
		root.get_texture().get_image().save_jpg(to.path_join(f), 0.85)
		s.queue_free()
		await process_frame
