extends SceneTree
## DEMO-MUSIC1: skip, remove (kept after a restart), put back, play one, all removed = quiet; a title and composer for each.
## N12: the music: the files load, quiet between pieces, silent in a pause, off and on, soft ends. MUS2: a chance start, each piece once a round, no two of a kind in a row, licence and credit for each. Run from the repo root:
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
	var credits: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/credits.json")).entries.filter(func(e: Dictionary) -> bool: return str(e.kind) == "music" and bool(e.in_game))
	for p in m.cfg.pieces:
		var s: AudioStream = load(str(p.file))
		ok(s != null and s.get_length() > 100.0, "loads: " + str(p.file))
		ok(s != null and not bool(s.get("loop")), "does not loop: " + str(p.file))
		var txt := FileAccess.get_file_as_string(str(p.file).get_basename() + ".licence.txt")
		ok(txt.contains("Licence: "), "licence beside: " + str(p.file))
		# DEMO-MUSIC2: several pieces can come from one page; each then names its own track's page, and the credit that
		# names the page most exactly (the longest address found in its licence file) is its own.
		var named: Array = credits.filter(func(e: Dictionary) -> bool: return txt.contains(str(e.url)))
		var longest := 0
		for e in named:
			longest = maxi(longest, str(e.url).length())
		ok(named.filter(func(e: Dictionary) -> bool: return str(e.url).length() == longest).size() == 1, "one credit for: " + str(p.file))
		ok(FileAccess.get_file_as_bytes(str(p.file)).size() < 20000000, "at most 20 MB: " + str(p.file))
		ok(str(p.get("title", "")) != "" and str(p.get("composer", "")) != "", "a title and composer: " + str(p.file))
		ok(s != null and absf(float(p.get("minutes", 0.0)) * 60.0 - s.get_length()) < 2.0, "its minutes: " + str(p.file))
	var n: int = m.cfg.pieces.size()
	ok(credits.size() == n, "as many credits as pieces")
	for f in DirAccess.get_files_at("res://music"):
		if f.ends_with(".mp3") or f.ends_with(".ogg"):
			ok(m.cfg.pieces.any(func(p: Dictionary) -> bool: return str(p.file).get_file() == f), "in the list: " + f)
	for i in n:
		ok(str(m.cfg.pieces[i].kind) != str(m.cfg.pieces[(i + 1) % n].kind), "two of a kind in a row: %d" % i)
	var starts := {}
	for i in 60:
		var one := Music.new()
		starts[one.at] = true
		one.free()
	ok(starts.size() > n / 2, "a game begins with a chance piece")
	var first: int = (m.at + 1) % n
	m.step(float(m.cfg.first_wait) - 1.0, false)
	ok(not m.sounding, "quiet at the start")
	m.step(5.0, true)
	ok(not m.sounding, "a pause does not count towards the quiet")
	m.step(2.0, false)
	ok(m.sounding and m.at == first, "the first piece")
	m.step(1.0, true)
	ok(m.sounding and m.held == 0.0 and m.player.stream_paused, "silent in a pause, the piece waits")
	m.step(1.0, false)
	ok(m.held == 1.0 and not m.player.stream_paused, "goes on after the pause")
	ok(m.gain(0.0, 100.0) == 0.0 and m.gain(100.0, 100.0) == 0.0, "soft beginning and end")
	ok(is_equal_approx(m.gain(50.0, 100.0), m.volume * m.volume), "full in the middle")
	m.over()
	ok(not m.sounding and m.quiet >= float(m.cfg.quiet_minutes[0]) * 60.0 and m.quiet <= float(m.cfg.quiet_minutes[1]) * 60.0, "minutes of quiet")
	m.step(m.quiet + 1.0, false)
	ok(m.sounding and m.at == (first + 1) % n, "then the next")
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
	ok(m.sounding and m.at == (first + 2) % n, "on again: soon the next")
	var heard := {m.at: true}
	for i in n - 1:
		m.over()
		m.step(m.quiet + 1.0, false)
		heard[m.at] = true
	ok(heard.size() == n, "each piece once before one comes back")
	var began := []
	m.began.connect(func(i: int) -> void: began.append(i))
	var was: int = m.at
	m.skip()
	ok(m.sounding and m.at == (was + 1) % n and began == [m.at], "skip: the next piece at once")
	var gone: int = m.at
	m.remove(gone)
	ok(m.sounding and m.at == (gone + 1) % n and not m.is_in(gone), "remove: it stops, the next begins")
	var later := Music.new()
	ok(not later.is_in(gone) and later.removed.size() == 1, "removed stays removed after a restart")
	later.free()
	for k in n:                                  # round and round: never the removed one
		m.skip()
		ok(m.at != gone, "a removed piece is not played: %d" % k)
	m.play(gone)
	ok(m.sounding and m.at == gone, "played from the list, though taken out")
	m.put_back(gone)
	var back := Music.new()
	ok(back.is_in(gone) and back.removed.is_empty(), "put back, also after a restart")
	back.free()
	for i in n:
		m.remove(i)
	ok(not m.sounding, "all removed: quiet")
	m.step(10000.0, false)
	ok(not m.sounding, "all removed: stays quiet")
	for i in n:
		m.put_back(i)
	m.step(float(m.cfg.first_wait) + 1.0, false)
	ok(m.sounding, "put back: plays again")
	m.player.stop()
	DirAccess.remove_absolute(Music.FILE)
	print("music: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)
