extends RefCounted
## WINDOW1 (30 Dec 2026): the town's window on a saved town (--qasave=<slot>). --parts=
##   views    small pictures round each town, to pick a view from (--out)
##   same     the game's own picture of a view, the window's from there, and the window's while the player is far away (--view=x,z,yaw,pitch,dist --hour= --out); is the player's own picture as before?
##   time     what each picture of the game costs while bands are taken, beside those before and after
##   ask      choosing and leafing with the real mouse and keys (any renderer)
##   keep     saving, loading, New game, a lost picture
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
	var tid := int(Towns.ids()[0])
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
	var ids := Towns.ids()
	var away: Vector2 = Towns.book(ids[-1]).at if ids.size() > 1 else Towns.book(tid).at + Vector2(300, 300)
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
