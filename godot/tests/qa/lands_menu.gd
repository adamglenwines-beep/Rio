extends RefCounted
const QA := preload("res://tests/qa/qa.gd")
## CT1: from one land to the other and back through the Menu and the saves, with the game closing and opening again by itself, as for a player.
##   ... -- --play --qa=res://tests/qa/lands_menu.gd --out=<file> [--to=manarola|riomaggiore]
## 1 Capraia: save, "New game" in the Menu, Hard, Vernazza (or --to), Start. 2 Vernazza: a well and a lane, save, load again there, then load Capraia's save. 3 Capraia with its town: done.
## What happened is written into <file>, one line a step (the later games are not the program that was started).

func run(m) -> void:
	var file := QA.arg("out", "user://lands_menu.txt")
	var was := FileAccess.get_file_as_string(file) if FileAccess.file_exists(file) else ""
	var f: PlotField = m.field
	for i in 20:
		await m.get_tree().process_frame
	if was == "":
		_line(file, "1 start on %s, %d islands" % [Lands.home, Island.isles.size()])
		_well(f, file)
		_line(file, "1 saved: %s, home %s" % [str(SaveGame.save(f, "landa")), SaveGame.home_of("landa")])
		(f.game_ui.find_child("NewGame", true, false) as Button).pressed.emit()   # START1: the land is chosen on the screen a new game begins with
		var scr = f.game_ui.get_node("StartScreen")
		(scr.find_child("Card_hard", true, false) as Button).pressed.emit()
		var b: Button = scr.find_child("Land_" + QA.arg("to", "vernazza"), true, false)
		if b == null:
			_line(file, "FAIL: no button")
			m.get_tree().quit(1)
			return
		_line(file, "1 press '%s'" % b.name)
		b.pressed.emit()
		(scr.find_child("Start", true, false) as Button).pressed.emit()
		await m.get_tree().process_frame
		for q in m.get_tree().root.find_children("*", "Button", true, false):   # "Leave without saving" in the box that asks first
			if (q as Button).text.strip_edges() == str(f.game_ui.cfg.ask.leave) and (q as Button).is_visible_in_tree():
				_line(file, "1 the box asks first: '%s'" % (q as Button).text)
				(q as Button).pressed.emit()
				return
		_line(file, "FAIL: no box asked")
		m.get_tree().quit(1)
	elif not "2 start" in was:
		_line(file, "2 start on %s, %s, a new game: %s, other lands %s" % [Lands.home, str(Island.isles.map(func(s): return s.name)), str(f.services.is_empty()), str(Lands.others().map(func(o): return o[1]))])
		_line(file, "2 begun as Hard: %s, %s in store, no screen over it: %s" % [str(GameStart.name_of(GameStart.now) == "Hard"), str(Towns.book(0).stock), str(f.game_ui.get_node_or_null("StartScreen") == null)])
		_well(f, file)
		_line(file, "2 saved: %s, home %s" % [str(SaveGame.save(f, "landb")), SaveGame.home_of("landb")])
		f.load_game("landb")                                      # (a loaded town: the scene opens anew, and this script with it)
	elif not "2 loaded" in was:
		_line(file, "2 loaded on the same land: %s, its well stands: %s" % [Lands.home, str(f.services.size() == 1 and (f.services[0].at as Vector2).distance_to(f.springs()[0]) < 20.0)])
		_line(file, "2 and is still Hard: %s" % str(GameStart.name_of(GameStart.now) == "Hard"))
		f.load_game("landa")
	else:
		_line(file, "3 start on %s, with the saved town: %s, opened '%s'" % [Lands.home, str(f.services.size() == 1), Lands.to_open()])
		_line(file, "3 that one was Normal: %s" % str(GameStart.name_of(GameStart.now) == "Normal"))
		_line(file, "PASS" if GameStart.name_of(GameStart.now) == "Normal" and Lands.home == "capraia" and f.services.size() == 1 and not "FAIL" in was and not "false" in was.replace("a new game: false", "FAIL") else "FAIL")
		m.get_tree().quit()


func _well(f: PlotField, file: String) -> void:
	var sp: Vector2 = f.springs()[0]
	for ring in 12:
		for k in 12:
			if f.place_service("fountain", sp + Vector2.from_angle(TAU * k / 12.0) * ring * 1.5) == "":
				_line(file, "  a well at %s" % str(f.services[0].at))
				return
	_line(file, "FAIL: no well at %s" % str(sp))


func _line(file: String, t: String) -> void:
	print("Lands: ", t)
	var old := FileAccess.get_file_as_string(file) if FileAccess.file_exists(file) else ""
	var w := FileAccess.open(file, FileAccess.WRITE)
	w.store_string(old + t + "\n")
	w.close()
