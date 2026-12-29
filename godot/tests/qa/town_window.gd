extends RefCounted
## WINDOW1 (30 Dec 2026): the town's window on a saved town (--qasave=<slot>). --parts=
##   views    small pictures round each town, to pick a view from (--out)
##   same     the game's own picture of a view, the window's from there, and the window's while the player is far away (--view=x,z,yaw,pitch,dist --hour= --out); is the player's own picture as before?
##   time     what each picture of the game costs while bands are taken, beside those before and after
##   ask      choosing and leafing with the real mouse and keys (any renderer)
##   keep     saving, loading, New game, a lost picture
##   show     pictures of the album with real ones in it (--from=<folder of dNNN.jpg>; --flat=1: without the town behind)
##   newgame  New game while a picture is taken
##   play     the town plays at 10x until there are --k=3 pictures: one a season, each at its hour
##   closing  the game is closed while a picture is taken (--when=take|write; put it last)

const QA := preload("res://tests/qa/qa.gd")
var m
var f
var v                                       # WindowView
var out := ""
var n := 0
var bad := 0


func _check(yes: bool, what: String) -> void:
	n += 1
	if not yes:
		bad += 1
		print("WINDOW FAILED: " + what)


func _frames(k: int) -> void:
	for i in k:
		await m.get_tree().process_frame


func _until(done: Callable, ms := 120000) -> bool:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < ms:
		if done.call():
			return true
		await m.get_tree().process_frame
	return false


func run(main) -> void:
	m = main
	f = m.field
	v = m.get_node("TownWindow")
	out = QA.arg("out")
	f.set_speed("paused")
	m.get_viewport().disable_3d = QA.arg("parts", "ask,keep").split(",")[0] in ["ask", "keep"] or QA.arg("flat") != ""
	await _frames(30)
	for p in QA.arg("parts", "ask,keep").split(","):
		await call("_" + p)
	print("WINDOW: %d checks, %d failed (%s)" % [n, bad, QA.arg("parts", "ask,keep")])
	m.get_tree().quit(0 if bad == 0 else 1)


## The clock itself is put at an hour, so that everything goes by it.
func _hour(h: float) -> void:
	Coin.clock = clampf(NewTime.real_at(h), 0.0, float(Coin.cfg.rent.every_seconds) - 0.5)
	m._set_time(fposmod(h, 24.0))


func _views() -> void:
	QA.prep(m, float(QA.arg("hour", "10")))
	for t in Towns.ids():
		var at: Vector2 = Towns.book(t).at
		for y in [0, 60, 120, 180, 240, 300]:
			QA.look(m, Vector3(at.x, PlotField.height(at.x, at.y), at.y), y, float(QA.arg("pitch", "-14")), float(QA.arg("dist", "130")))
			await QA.snap(m, "%s/town%d-%d.jpg" % [out, t, y])
			print("VIEW town%d-%d: %.0f,%.0f" % [t, y, at.x, at.y])


func _look() -> void:
	var a := QA.arg("view").split_floats(",")
	f.cam.set_view({"target": Vector3(a[0], PlotField.height(a[0], a[1]), a[1]), "yaw": a[2], "pitch": a[3], "dist": a[4], "fov": 45.0})


func _grab() -> Image:
	await _frames(2)
	await RenderingServer.frame_post_draw
	return m.get_viewport().get_texture().get_image()


func _picture(tid: int) -> String:
	var R: Dictionary = TownWindow.now(tid)
	var had: int = R.pics.size()
	v.eye.log_ = []
	v.eye.pace = 0.0
	_check(await _until(func(): return not v.eye.log_.is_empty()), "a picture is taken")
	_check(R.pics.size() == had + 1, "it is in the row: %s" % [v.eye.log_])
	return "" if R.pics.size() == had else str(R.pics[-1].f)


func _copy(file: String, to: String) -> void:
	DirAccess.copy_absolute(ProjectSettings.globalize_path("%s/%s.jpg" % [v.Eye.DIR, file]), "%s/%s.jpg" % [out, to])


static func _far_apart(a: Image, b: Image) -> Array:          # how much two pictures differ: the mean over all dots, and the share of dots over 8 of 255
	var x := a.duplicate() as Image
	var y := b.duplicate() as Image
	x.convert(Image.FORMAT_RGB8)
	y.convert(Image.FORMAT_RGB8)
	var p := x.get_data()
	var q := y.get_data()
	if p.size() != q.size():
		return [999.0, 1.0]
	var sum := 0
	var much := 0
	for i in p.size():
		var d := absi(p[i] - q[i])
		sum += d
		much += int(d > 8)
	return [float(sum) / p.size(), float(much) / p.size()]


func _same() -> void:
	var ids := Towns.ids()
	var tid := int(ids[int(QA.arg("win", "0"))])
	QA.prep(m, 10.0)
	m.sun_follows = true
	_hour(float(QA.arg("hour", "10")))
	_look()
	await QA.snap(m, "")
	var game := await _grab()
	var o: Rect2 = v.opening()
	var k: float = game.get_width() / m.get_viewport().get_visible_rect().size.x
	game.get_region(Rect2i(o.position * k, o.size * k)).save_png(out + "/game.png")
	m.cloud_shadows.visible = false
	game = await _grab()
	game.get_region(Rect2i(o.position * k, o.size * k)).save_png(out + "/game-clear.png")
	m.cloud_shadows.visible = true
	TownWindow.choose(tid, v.view_now(), f.live_hour(), Records.today)
	_copy(await _picture(tid), "near")
	var after := await _grab()
	m.cloud_shadows.visible = false
	var again := await _grab()
	print("WINDOW: the player's picture before and after: %s" % [_far_apart(game, again)])
	m.cloud_shadows.visible = true
	# while the player is far away, close to the ground, on another island if there is one
	var away: Vector2 = Towns.book(ids[-1] if ids[-1] != tid else ids[0]).at if ids.size() > 1 else Towns.book(tid).at + Vector2(300, 300)
	QA.look(m, Vector3(away.x, PlotField.height(away.x, away.y), away.y), 40.0, -30.0, 25.0)
	await QA.snap(m, "")
	var a := await _grab()
	TownWindow.now(tid).pics.clear()
	TownWindow.now(tid)["hour"] = f.live_hour() + 0.5              # (first the grass, then the hour)
	await _frames(120)
	_check(HillGrass.also.is_finite(), "the grass near the window is wanted before its hour")
	TownWindow.now(tid)["hour"] = f.live_hour()
	var row := TownWindow.now(tid)
	var files := []
	var t0 := Time.get_ticks_msec()
	v.eye.log_ = []
	while v.eye.state != "take" and Time.get_ticks_msec() - t0 < 60000:
		await m.get_tree().process_frame
	await _frames(3)
	var b := await _grab()
	b.save_png(out + "/player-while.png")
	print("WINDOW: the player's picture while a band is taken (state %s): %s" % [v.eye.state, _far_apart(a, b)])
	await _until(func(): return not v.eye.log_.is_empty())
	if not row.pics.is_empty():
		_copy(str(row.pics[-1].f), "far")
	a.save_png(out + "/player.png")
	var c := await _grab()
	print("WINDOW: .. and afterwards: %s; %s; its own part at most %.1f ms" % [_far_apart(a, c), v.eye.log_, v.eye.pace])


func _time() -> void:
	var tid := int(Towns.ids()[0])
	QA.prep(m, 10.0)
	m.sun_follows = true
	_hour(float(QA.arg("hour", "10")))
	_look()
	await QA.snap(m, "")
	for turn in 4:
		var T := {"plain": [], "band": []}
		var log := func(k: String):
			var t0 := Time.get_ticks_usec()
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			T[k].append((Time.get_ticks_usec() - t0) / 1000.0)
		for i in 6:
			await log.call("plain")
		TownWindow.of = {}
		TownWindow.choose(tid, v.view_now(), f.live_hour(), Records.today)
		while v.eye.state != "take":
			await m.get_tree().process_frame
		while v.eye.state == "take":
			await log.call("band")
		await _until(func(): return v.eye.state == "")
		print("WINDOWTIME plain %s band %s" % [T.plain.map(func(x): return roundi(x)), T.band.map(func(x): return roundi(x))])


# ---- with the mouse and the keys

func _shot(name: String) -> void:
	if out == "" or DisplayServer.get_name() == "headless":
		return
	await _frames(3)
	await RenderingServer.frame_post_draw
	m.get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [out, name], 0.92)


func _click(c: Control) -> void:
	await m.play("play_test")._in_click(c.get_global_rect().get_center())
	await _frames(4)


func _key(k: int) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.keycode = k
		e.pressed = down
		Input.parse_input_event(e)
		await _frames(2)


## Pictures as if taken (this renderer may not be able to): each its own colour.
func _made(row: Dictionary, k: int) -> void:
	for i in k:
		var im := Image.create_empty(1200, 800, false, Image.FORMAT_RGB8)
		im.fill(Color.from_hsv(i / 12.0, 0.5, 0.8))
		TownWindow.add(row, Records.today + i * TownBook.per_season(), v.Eye.Art.keep(im.save_jpg_to_buffer(0.9), ProjectSettings.globalize_path(v.Eye.DIR), ".jpg", TownWindow.file_words(int(Towns.ids()[0]), Records.today + i * TownBook.per_season()) + " "))


func _ask() -> void:
	var tid := int(Towns.ids()[0])
	var book = f.game_ui.book
	TownWindow.reset()
	await _frames(3)
	m.get_viewport().disable_3d = out == ""
	await _frames(4)
	await _click(book.button)
	var b: Button = v._way_in
	_check(b != null and b.is_visible_in_tree(), "the way in is on the page of the book")
	await _shot("book")
	await _click(b)
	_check(v.choosing and not book.visible and not f.game_ui.visible, "a town without a window: the opening, and nothing else")
	var was: Transform3D = f.cam.global_transform
	var mid: Vector2 = v.opening().get_center()
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_WHEEL_UP
	e.pressed = true
	e.position = mid
	e.global_position = mid
	Input.parse_input_event(e)
	await _frames(20)
	_check(f.cam.global_transform != was, "the camera goes as always in the opening")
	await _shot("choose")
	await _key(KEY_ESCAPE)
	_check(not v.choosing and f.game_ui.visible and TownWindow.now(tid).is_empty(), "Esc: nothing chosen, all is back")
	v.open(tid)
	await _frames(8)
	await _click(v._frame.find_child("No", true, false))
	_check(not v.choosing and TownWindow.now(tid).is_empty(), "Not now")
	v.open(tid)
	await _frames(8)
	await _click(v._frame.find_child("Yes", true, false))
	var R := TownWindow.now(tid)
	_check(not R.is_empty() and not v.choosing and f.game_ui.visible, "This is my window")
	if R.is_empty():
		return
	_check(R.view.eye.distance_to(f.cam.global_position) < 0.05 and R.view.lens < f.cam.fov, "from where he stands, as wide as the opening")
	await _frames(30)
	_check(m.get_node("UI").visible == false or f.game_ui.test_open, "the test switches did not come out")
	if not v.eye.is_processing():
		_made(R, 7)
	else:
		await _until(func(): return not R.pics.is_empty())
		_made(R, 6)
	await _click(book.button)
	await _click(v._way_in)
	_check(v._album != null and v._album.visible and v.at == 6, "now it opens at the newest picture")
	await _until(func(): return v._shown != "")
	var rect: Rect2 = v._under.get_global_rect()
	_check(rect == v._over.get_global_rect(), "one lies exactly on the other")
	var cam_at: Transform3D = f.cam.global_transform
	await _click(v._older)
	_check(v.at == 5, "back with the arrow")
	await _frames(4)
	await _shot("between")
	await _key(KEY_LEFT)
	await _key(KEY_LEFT)
	_check(v.at == 3 and f.cam.global_transform.is_equal_approx(cam_at), "and with the keys, and the map behind does not move")
	_check(await _until(func(): return v._shown == str(R.pics[3].f) and v._over.modulate.a == 1.0, 60000), "it comes")
	_check(v._under.get_global_rect() == rect and v._over.get_global_rect() == rect, "the frame stands still")
	_check(v._date.text == TownWindow.date(int(R.pics[3].d)), "the season and the year: " + v._date.text)
	await _shot("leaf")
	await _key(KEY_END)
	_check(v.at == 6 and not v._newer.visible, "the last")
	await _key(KEY_HOME)
	_check(v.at == 0 and not v._older.visible, "the first")
	# a lost one: an empty sheet
	DirAccess.remove_absolute(ProjectSettings.globalize_path("%s/%s.jpg" % [v.Eye.DIR, R.pics[2].f]))
	v._ready_ = {}
	await _key(KEY_RIGHT)
	await _key(KEY_RIGHT)
	_check(await _until(func(): return v._shown == str(R.pics[2].f), 60000), "a lost one")
	_check(v._over.texture == v._blank, ".. is an empty sheet")
	await _frames(20)
	await _shot("lost")
	# moved
	await _click(v._move)
	_check(v.choosing and not v._album.visible, "another window")
	await _click(v._frame.find_child("Yes", true, false))
	_check(TownWindow.rows(tid).size() == 2, "a new row")
	v.open(tid)
	await _frames(4)
	if TownWindow.now(tid).pics.is_empty():
		_check(v.row == 0, "it has nothing yet: the old row is shown")
		_made(TownWindow.now(tid), 2)
		v.open(tid)
		await _frames(4)
	_check(v.row == 1 and v._rows.get_child_count() == 2, "both rows are named")
	await _click(v._rows.get_child(0))
	_check(v.row == 0 and v.at == 6, "the old one is still there")
	await _shot("rows")
	await _key(KEY_ESCAPE)
	_check(not v._album.visible and f.cam.is_processing(), "Esc closes it, and the map moves again")
	m.get_viewport().disable_3d = true


func _keep() -> void:
	var tid := int(Towns.ids()[0])
	TownWindow.reset()
	await _frames(2)
	TownWindow.choose(tid, v.view_now(), 9.0, Records.today)
	_made(TownWindow.now(tid), 2)
	var files := TownWindow.names()
	_check(SaveGame.save(f, "9"), "saved")
	_check(SaveGame.inside("9").begins_with("day %d, " % Records.today), "the menu reads what is in the slot: " + SaveGame.inside("9"))
	TownWindow.reset()
	_check(SaveGame.save(f, "10"), "and another town in another slot")
	var before := Time.get_unix_time_from_system() + 100.0
	v.Eye.Art.tidy("user://saves", before, "windows", "_panes")
	var there := func(): return files.filter(func(x): return FileAccess.file_exists("%s/%s.jpg" % [v.Eye.DIR, x])).size()
	_check(there.call() == 2, "the pictures one slot speaks of stay")
	_check(SaveGame.load_into_statics("9") and TownWindow.names() == files, "loaded: the town has them again")
	SaveGame.load_into_statics("10")
	_check(TownWindow.of.is_empty(), "the other has none")
	DirAccess.remove_absolute(SaveGame.path("9"))
	v.Eye.Art.tidy("user://saves", before, "windows", "_panes")
	_check(there.call() == 0, "nobody speaks of them any more: they are gone")
	DirAccess.remove_absolute(SaveGame.path("10"))


## Another game in the middle of a picture (PC renderer): nothing of it goes into the new one, and the lights are as they were.
func _middle() -> void:
	var tid := int(Towns.ids()[0])
	m.sun_follows = true
	_hour(10.0)
	await _frames(5)
	for w in ["take", "wait", "write"]:
		TownWindow.reset()
		await _frames(2)
		TownWindow.choose(tid, v.view_now(), f.live_hour(), Records.today)
		var R := TownWindow.now(tid)
		_check(await _until(func(): return v.eye.state == w), "a picture is being taken: " + w)
		_check(SaveGame.save(f, "9"), "saved in the middle")
		_check(R.pics.is_empty(), ".. it has no picture yet")
		SaveGame.load_into_statics("9")
		await _frames(3)
		_check(v.eye._vp == null and v.eye.state in ["", "take"], "loaded in the middle: the old picture is dropped")
		_check(R.pics.is_empty(), ".. and in nobody's row")
		_check(await _until(func(): return TownWindow.now(tid).pics.size() == 1), "the loaded town takes its own")
		await _frames(2)
		_check(v.eye._isles.is_empty() and v.eye._vp == null, "nothing is left of it")
	DirAccess.remove_absolute(SaveGame.path("9"))


func _show() -> void:
	var tid := int(Towns.ids()[0])
	var book = f.game_ui.book
	m.sun_follows = true
	_hour(10.0)
	_look()
	TownWindow.reset()
	await QA.snap(m, "")
	await _click(book.button)
	await _shot("book")
	await _click(v._way_in)
	await _shot("choose")
	TownWindow.choose(tid, v.view_now(), f.live_hour(), 1)
	var R := TownWindow.now(tid)
	var from := QA.arg("from")
	for x in DirAccess.get_files_at(from):
		var day := int(x.substr(1, 3))
		TownWindow.add(R, day, v.Eye.Art.keep(FileAccess.get_file_as_bytes(from + "/" + x), ProjectSettings.globalize_path(v.Eye.DIR), ".jpg", TownWindow.file_words(tid, day) + " "))
	await _key(KEY_ESCAPE)
	v.open(tid)
	await _until(func(): return v._shown != "", 20000)
	var i := 0
	for to in [R.pics.size() - 1, R.pics.size() / 2, 0]:
		while v.at > to:
			await _key(KEY_LEFT)
		if i == 1:                                              # (half way through the change)
			await _until(func(): return v._over.modulate.a > 0.35 and v._over.modulate.a < 0.75, 20000)
			await RenderingServer.frame_post_draw
			m.get_viewport().get_texture().get_image().save_jpg(out + "/between.jpg", 0.92)
		_check(await _until(func(): return v._shown == str(R.pics[to].f) and v._over.modulate.a == (0.0 if i == 0 else 1.0), 60000), "shown: %d" % to)    # (the first one simply lies there)
		i += 1
		await _shot("leaf%d" % i)


func _play() -> void:
	var tid := int(Towns.ids()[0])
	m.sun_follows = true
	TownWindow.reset()
	_look()
	await _frames(5)
	TownWindow.choose(tid, v.view_now(), float(QA.arg("hour", "10")), Records.today)
	var R := TownWindow.now(tid)
	m.get_viewport().disable_3d = true
	f.set_speed("fastest")
	var days := []
	var hours := []
	await _until(func():
		if v.eye.state == "take" and days.size() == R.pics.size():
			days.append(Records.today)
			hours.append(snappedf(f.live_hour(), 0.01))
		return R.pics.size() >= int(QA.arg("k", "3")), 1500000)
	print("WINDOW: played to day %d: pictures %s, begun on the days %s at the hours %s, seasons %s" % [Records.today, R.pics, days, hours, R.pics.map(func(x): return TownWindow.season_no(int(x.d)))])
	_check(R.pics.size() >= int(QA.arg("k", "3")), "a picture in every season")
	m.get_viewport().disable_3d = false
	f.set_speed("paused")


func _newgame() -> void:
	m.sun_follows = true
	_hour(10.0)
	await _frames(5)
	TownWindow.reset()
	await _frames(2)
	TownWindow.choose(int(Towns.ids()[0]), v.view_now(), f.live_hour(), Records.today)
	_check(await _until(func(): return v.eye.state == "take"), "a picture is being taken")
	var log_: int = v.eye.log_.size()
	NewGame.forget()
	_check(TownWindow.of.is_empty(), "New game: no window is left")
	for i in 40:
		await m.get_tree().process_frame
	_check(v.eye.state == "" and v.eye._vp == null and v.eye._sea == null, "the picture is dropped, the sea is the game's own again")
	_check(m.valley_sea == null or m.valley_sea.layers == 1, "the sea is seen by everybody again")
	_check(v.eye.log_.size() == log_ and TownWindow.of.is_empty(), "and nothing comes in afterwards")


func _closing() -> void:
	TownWindow.reset()
	m.sun_follows = true
	_hour(10.0)
	await _frames(5)
	TownWindow.choose(int(Towns.ids()[0]), v.view_now(), f.live_hour(), Records.today)
	var w := QA.arg("when", "take")
	_check(await _until(func(): return v.eye.state == w), "a picture is being taken")
	print("WINDOW: closed at %d ms while: %s" % [Time.get_ticks_msec(), v.eye.state])
