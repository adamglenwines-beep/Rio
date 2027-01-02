extends SceneTree
## LOAD1: a picture is picked, never the same twice in a row; a missing or broken one is no error; a scripted game never sees the screen.
## DEMO-LOAD1: a tip is picked the same way, each one short, and the next one comes after a while.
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
	# DEMO-LOAD1: the tips
	var tips: Array = LoadingScreen.cfg.tips
	ok(tips.size() >= 15 and tips.size() <= 25, "15 to 25 tips: %d" % tips.size())
	for t in tips:
		ok(str(t).length() <= 64 and not str(t).contains("\n"), "one short line: " + str(t))
	var was := -1
	var seen := {}
	var wrong := 0
	for i in 2000:                                             # (by chance: 200 missed one of 25 about once in 200 runs)
		var k := LoadingScreen.pick_tip(tips.size(), was)
		if k < 0 or k >= tips.size() or k == was:
			wrong += 1
		seen[k] = true
		was = k
	ok(wrong == 0, "2000 tips one after another, never the same twice in a row: %d wrong" % wrong)
	ok(seen.size() == tips.size(), "in time every tip comes: %d of %d" % [seen.size(), tips.size()])
	ok(LoadingScreen.pick_tip(1, 0) == 0 and LoadingScreen.pick_tip(0, -1) == -1 and LoadingScreen.pick_tip(3, 7) in [0, 1, 2], "one tip, none, or a lost one: no error")
	s = LoadingScreen.new()
	s.tip_at = 2
	s.make("", null)
	root.add_child(s)
	ok(s._tip != null and s._tip.text == str(tips[2]), "the tip that was picked is shown")
	var first := s._tip.text
	s.next_tip()
	await create_timer(float(LoadingScreen.cfg.tip_fade_s) + 0.2).timeout
	ok(s._tip.text != first and tips.has(s._tip.text), "after a while the next one")
	for t in tips:
		s._tip.text = str(t)
		ok(s._band.get_combined_minimum_size().x < 1200.0, "fits a small screen (%.0f points): %s" % [s._band.get_combined_minimum_size().x, t])
	s.queue_free()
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
