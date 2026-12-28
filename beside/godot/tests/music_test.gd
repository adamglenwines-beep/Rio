extends SceneTree
## N12: the music: the files load, quiet between pieces, silent in a pause, off and on, soft ends. Run from the repo root:
##   godot --headless --path godot -s tests/music_test.gd

var fails := 0
var checks := 0


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("FAIL: ", what)


func _initialize() -> void:
	DirAccess.remove_absolute(Music.FILE)
	var m := Music.new()
	root.add_child(m)
	await process_frame
	m.set_process(false)
	for p in m.cfg.pieces:
		var s: AudioStream = load(str(p.file))
		ok(s != null and s.get_length() > 100.0, "loads: " + str(p.file))
		ok(s != null and not bool(s.get("loop")), "does not loop: " + str(p.file))
		ok(FileAccess.file_exists(str(p.file).get_basename() + ".licence.txt"), "licence beside: " + str(p.file))
	m.step(float(m.cfg.first_wait) - 1.0, false)
	ok(not m.sounding, "quiet at the start")
	m.step(5.0, true)
	ok(not m.sounding, "a pause does not count towards the quiet")
	m.step(2.0, false)
	ok(m.sounding and m.at == 0, "the first piece")
	m.step(1.0, true)
	ok(m.sounding and m.held == 0.0 and m.player.stream_paused, "silent in a pause, the piece waits")
	m.step(1.0, false)
	ok(m.held == 1.0 and not m.player.stream_paused, "goes on after the pause")
	ok(m.gain(0.0, 100.0) == 0.0 and m.gain(100.0, 100.0) == 0.0, "soft beginning and end")
	ok(is_equal_approx(m.gain(50.0, 100.0), m.volume * m.volume), "full in the middle")
	m.over()
	ok(not m.sounding and m.quiet >= float(m.cfg.quiet_minutes[0]) * 60.0 and m.quiet <= float(m.cfg.quiet_minutes[1]) * 60.0, "minutes of quiet")
	m.step(m.quiet + 1.0, false)
	ok(m.sounding and m.at == 1, "then the next")
	m.set_on(false)
	m.step(1.0, false)
	ok(not m.sounding and not m.player.playing, "switched off: stops")
	m.step(1000.0, false)
	ok(not m.sounding, "stays off")
	m.set_volume(0.3)
	var again := Music.new()
	ok(not again.on and is_equal_approx(again.volume, 0.3), "slider and switch are remembered")
	again.free()
	m.set_on(true)
	m.step(float(m.cfg.back_wait) + 0.1, false)
	ok(m.sounding and m.at == 0, "on again: soon the next, round again")
	m.player.stop()
	DirAccess.remove_absolute(Music.FILE)
	print("music: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)
