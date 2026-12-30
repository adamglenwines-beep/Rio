extends RefCounted
const QA := preload("res://tests/qa/qa.gd")
const RULES := preload("res://scripts/sea_chart_rules.gd")
## CT2 with FOG1 (30 Dec 2026): the cover over the unknown sea on another land, in the game itself: a new game, a boat that opens an island, saved and loaded, and back to Capraia, where nothing of it may be known.
##   ... -- --play --plotdraw --askplots --land=manarola --qa=res://tests/qa/fog_lands.gd --out=<file>
## The game opens itself again between the parts; what happened is written into <file>, one line a step.
var file := ""
var bad := 0


func ok(yes: bool, what: String) -> void:
	bad += int(not yes)
	_line(("ok:    " if yes else "WRONG: ") + what)


func run(m) -> void:
	file = QA.arg("out", "user://fog_lands.txt")
	var was := FileAccess.get_file_as_string(file) if FileAccess.file_exists(file) else ""
	var f: PlotField = m.field
	for i in 40:
		await m.get_tree().process_frame
	var others := Island.isles.slice(1).map(func(s): return str(s.name))
	if was == "":
		_line("1 a new game on %s" % Lands.home)
		var H: Dictionary = Island.isles[0]
		var hid := 0
		var dry := 0
		for z in range(-int(H.half), int(H.half) + 1, 4):
			for x in range(-int(H.half), int(H.half) + 1, 4):
				if Island.coast(x, z) > -60.0:
					dry += 1
					hid += int(UnknownSea.left_at(Vector2(x, z)) > 0)
		ok(hid == 0, "all of the land and 60 m of water round it are open (%d spots)" % dry)
		_hidden(m, others)
		ok(others.all(func(n): return UnknownSea.called(n).begins_with("the ")), "called: %s" % str(others.map(func(n): return UnknownSea.called(n))))
		var beasts := RULES.beasts(Chart.beasts, Island.isles.map(func(s): return {"name": str(s.name), "at": s.at, "reach": float(s.half), "known": Chart.known(str(s.name))}), [], [], UnknownSea.dark_round, int(UnknownSea.cfg.words.monsters))
		var mo := beasts.filter(func(b): return str(b.id).begins_with("monster"))
		ok(mo.size() >= 1 and mo.all(func(b): return UnknownSea.dark_round(b.at, b.room * 0.8) and (Island.which_at(b.at) != 0 or Island.coast(b.at.x, b.at.y) < -b.room)), "%d monsters, all on water nobody has seen" % mo.size())
		var isle: String = others[0]
		var from: Vector2 = Vector2.from_angle((Island.isles[1].at as Vector2).angle())
		from *= UnknownSea.reach(0, from) + 12.0
		var way: PackedVector2Array = f.sea_path(from, Island.isles[1].at - from.normalized() * float(Island.isles[1].half))
		var t := Chart.send(0, isle, "gozzo", 100.0, way[0], way[-1], way)
		var early := ""
		for k in 100:
			t.gone = float(k)
			UnknownSea.look_from(Chart.at(t).at)
			if early == "" and UnknownSea.shows(isle):
				early = "first seen at %d of 100" % k
		ok(early != "", "the boat to %s sees its coast before it lands: %s" % [UnknownSea.called(isle), early])
		Chart.go(5.0)
		Chart.news()
		for i in 60:
			await m.get_tree().process_frame
		ok(Chart.known(isle) and UnknownSea.seen_at(Island.isles[1].at) and _drawn(m, isle), "it landed: %s is open and drawn, and is called %s" % [isle, UnknownSea.called(isle)])
		_hidden(m, others.slice(1))
		_line("cover %s" % var_to_bytes(UnknownSea.cover).hex_encode().md5_text())
		ok(SaveGame.save(f, "fogb"), "saved")
		f.load_game("fogb")
	elif not "2 loaded" in was:
		_line("2 loaded on %s" % Lands.home)
		ok("cover %s" % var_to_bytes(UnknownSea.cover).hex_encode().md5_text() in was, "the map of what was seen is the same as before the save")
		ok(Chart.known(others[0]) and _drawn(m, others[0]), "%s is drawn" % others[0])
		_hidden(m, others.slice(1))
		(f.game_ui.find_child("NewGame", true, false) as Button).pressed.emit()   # START1: the land is chosen on the screen a new game begins with
		var scr = f.game_ui.get_node("StartScreen")
		(scr.find_child("Land_capraia", true, false) as Button).pressed.emit()
		(scr.find_child("Start", true, false) as Button).pressed.emit()
		await m.get_tree().process_frame
		for q in m.get_tree().root.find_children("*", "Button", true, false):
			if (q as Button).text.strip_edges() == str(f.game_ui.cfg.ask.leave) and (q as Button).is_visible_in_tree():
				(q as Button).pressed.emit()
				return
		ok(false, "the Menu did not ask")
		m.get_tree().quit(1)
	elif not "3 Capraia" in was:
		_line("3 Capraia, a new game, through the Menu: %s" % Lands.home)
		ok(Lands.home == "capraia" and UnknownSea.glimpsed.is_empty() and Chart.seen.size() == 1, "nothing is known here")
		_hidden(m, others)
		f.load_game("fogb")
	else:
		_line("4 its save opened from Capraia: %s" % Lands.home)
		ok(Lands.home != "capraia" and "cover %s" % var_to_bytes(UnknownSea.cover).hex_encode().md5_text() in was and _drawn(m, others[0]), "what was seen is there again")
		_hidden(m, others.slice(1))
		_line("PASS" if bad == 0 and not "WRONG" in was else "FAIL")
		m.get_tree().quit()


func _hidden(m, names: Array) -> void:
	for n in names:
		var s: Dictionary = Island.isles[Island.index_of(n)]
		var open := 0
		for z in range(-int(s.half), int(s.half) + 1, 8):
			for x in range(-int(s.half), int(s.half) + 1, 8):
				open += int(Island.coast(s.at.x + x, s.at.y + z) > 0.0 and UnknownSea.left_at(s.at + Vector2(x, z)) < 255)
		ok(open == 0 and not UnknownSea.shows(n) and not _drawn(m, n), "%s lies whole under the cover and is not drawn" % n)


## Is anything of an island's ground drawn?
func _drawn(m, n: String) -> bool:
	return m.other_islands.any(func(o): return str(o.name) == n and (o.near.visible or o.far.visible))


func _line(t: String) -> void:
	print("Fog lands: ", t)
	var old := FileAccess.get_file_as_string(file) if FileAccess.file_exists(file) else ""
	var w := FileAccess.open(file, FileAccess.WRITE)
	w.store_string(old + t + "\n")
	w.close()
