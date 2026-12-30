extends RefCounted
## AHOY1 (30 Dec 2026): "Land ahoy!" on a saved town, with real boats, real clicks and the real clock:
##   -- --play --plotdraw --askplots --seachart --qasave=<slot> --qa=res://tests/qa/land_ahoy.gd [--parts=play] [--out=<dir>]
##   play  the button comes a little before the boat, once; the bell obeys slider and switch; it lies over nothing at several sizes and with every card open; clicks near by and in the old sea chart;
##         10x; two at once; save, new game and load with a button standing there. (works without a window)
##   pics  pictures for the job (a window)

const QA := preload("res://tests/qa/qa.gd")
const News := preload("res://scripts/news.gd")
const Ahoy := preload("res://scripts/land_ahoy.gd")
var m
var f
var ui
var c                                     # the old sea chart
var B                                     # the buttons
var cam
var bad := 0
var n := 0
var out := ""


func ok(yes: bool, what: String) -> void:
	n += 1
	if not yes:
		bad += 1
		print("LA FAILED: " + what)


func frames(k: int) -> void:
	for i in k:
		await m.get_tree().process_frame


func secs(s: float) -> void:
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < s * 1000.0:
		await m.get_tree().process_frame


func run(main) -> void:
	m = main
	f = m.field
	ui = f.game_ui
	cam = m.cam
	c = m.get_node_or_null("SeaChart")
	B = ui.get_node_or_null("NewsButtons")
	out = QA.arg("out")
	Play.cfg["autosave"] = false
	ok(B != null, "the buttons are there")
	_whole(DisplayServer.get_name() == "headless")
	await frames(20)
	if Engine.has_meta("la_loaded"):
		await _loaded()
	else:
		for p in QA.arg("parts", "play").split(","):
			await call("_" + p)
			if Engine.has_meta("la_loaded"):
				return                                         # (the scene is built again: this script starts anew)
	print("LA: %d checks, %d failed (%s)" % [n, bad, QA.arg("parts", "play")])
	m.get_tree().quit(0 if bad == 0 else 1)


func click(at: Vector2) -> void:
	for what in ["move", "down", "up"]:
		var e: InputEventMouse = InputEventMouseMotion.new() if what == "move" else InputEventMouseButton.new()
		if what != "move":
			e.button_index = MOUSE_BUTTON_LEFT
			e.pressed = what == "down"
		e.position = m.get_viewport().get_final_transform() * at
		e.global_position = e.position
		Input.parse_input_event(e)
		await frames(2)


## Boats go out to these islands, and are `before` seconds from there. Everything is uncharted again first.
func _out_to(isles: Array, before: float) -> void:
	News.reset()
	await frames(2)
	Chart.trips = []
	Chart.reset("capraia")
	var tid := int(Towns.ids()[0])
	Towns.book(tid).purse = 500
	f.set_speed("paused")
	for nm in isles:
		var W: Dictionary = f.explore_way(tid, nm)
		var t := Chart.send(tid, nm, "gozzo", SeaSpeed.seconds("gozzo", float(W.metres)), W.a, W.b, W.way)
		t.gone = maxf(1.0, float(t.secs) - before)
		print("LA: to %s %d m, %d s at 1x" % [nm, int(W.metres), int(t.secs)])


func _until(what: Callable, most: float) -> bool:
	var t := Time.get_ticks_msec()
	while not what.call():
		if Time.get_ticks_msec() - t > most * 1000.0:
			return false
		await m.get_tree().process_frame
	return true


func _button(k: String) -> Rect2:
	return B.rows[k].button.get_global_rect()


## Do button and words lie over anything of the screen?
func _clear(where: String) -> void:
	await secs(0.5)
	var view: Rect2 = m.get_viewport().get_visible_rect()
	if not B.visible:
		print("LA: no room, it waits: ", where)
		return
	for k in B.rows:
		for part in [B.rows[k].button, B.rows[k].plate]:
			if part.visible:
				var r: Rect2 = part.get_global_rect()
				ok(view.encloses(r), "%s: on the screen (%s of %s)" % [where, r, view.size])
				for o in B.covers():
					ok(not o.intersects(r), "%s: %s does not lie over %s" % [where, r, o])
	print("LA: %s: %s %s" % [where, B.at, B.rows.keys()])


func _play() -> void:
	var k := Ahoy.key("giannutri")
	await _out_to(["giannutri"], 90.0)
	f.set_speed("slow")
	ui.toast_label.text = ""
	ok(not News.has(k) and not B.visible, "nothing yet, 90 s before")
	ok(await _until(func(): return B.rows.has(k), 60.0), "land is sighted")
	if not B.rows.has(k):
		return
	var t: Dictionary = Chart.trips[0]
	print("LA: sighted %.1f s before the boat is there" % (float(t.secs) - float(t.gone)))
	ok(not Chart.known("giannutri"), "before the island is charted")
	var P = ui.place_sounds
	P.set_volume(0.7)
	P.set_on(true)
	await frames(3)
	ok(B.ring.playing and B.rows[k].plate.visible, "the bell rings, the words stand there")
	await _clear("the first")
	var loud: float = B.ring.volume_db
	P.set_volume(0.3)
	await frames(3)
	ok(B.ring.volume_db < loud - 8.0, "the slider counts (%.1f to %.1f dB)" % [loud, B.ring.volume_db])
	P.set_on(false)
	await secs(1.2)
	ok(B.ring.volume_db < -60.0, "switched off: silent (%.1f dB)" % B.ring.volume_db)
	P.set_on(true)
	P.set_volume(0.7)
	# at every size, with every card
	var was: Vector2i = m.get_window().size
	for s in [Vector2i(1920, 1080), Vector2i(1366, 768), Vector2i(1280, 800), Vector2i(1024, 768)]:
		m.get_window().size = s
		await frames(4)
		for words in [30.0, 0.0]:
			B.rows[k].words = words
			await _clear("%s%s" % [m.get_viewport().get_visible_rect().size, " with words" if words > 0.0 else ""])
		B.rows[k].words = 30.0
		for o in _cards():
			o[1].call()
			await frames(4)
			await _clear("%s, %s" % [s, o[0]])
			o[2].call()
			await frames(2)
	m.get_window().size = was
	B.rows[k].words = 0.0
	await secs(0.5)
	ok(not B.rows[k].plate.visible and B.visible, "the words go, the button stays")
	# charted: said once
	f.set_speed("fastest")
	ok(await _until(func(): return Chart.known("giannutri"), 40.0), "charted")
	await frames(3)
	ok(not str(ui.toast_label.text).contains("charted"), "no line of text beside it: '%s'" % ui.toast_label.text)
	ok(str(News.list[0].line).contains("charted") and News.list.size() == 1, "the button knows: %s" % str(News.list))
	# a click near by
	f.set_speed("paused")
	QA.look(m, Vector3(60, 2, 0), 72, -36, 90)
	await secs(0.5)
	var to: Vector2 = News.list[0].at
	await click(_button(k).get_center())
	ok(News.list.is_empty(), "a click: the button is done")
	await secs(2.0)
	ok(Vector2(cam.cur_target.x, cam.cur_target.z).distance_to(to) < 30.0, "the camera is there (%s, %s)" % [cam.cur_target, to])
	ok(not B.visible and B.rows.is_empty(), "and nothing is left on the screen")
	# two at once at 10x, over the old sea chart
	QA.look(m, Vector3(60, 2, 0), 72, -36, 1500)
	await _out_to(["giannutri", "gorgona"], 60.0)
	await secs(1.5)
	ok(c != null and c.is_on, "the old sea chart shows")
	f.set_speed("fastest")
	ok(await _until(func(): return B.rows.size() == 2, 40.0), "two islands, two buttons, at 10x")
	f.set_speed("paused")
	for t2 in Chart.trips:
		print("LA: at 10x %s: %.1f s of the game before it is there" % [t2.isle, float(t2.secs) - float(t2.gone)])
	await _clear("two, over the chart")
	var k2 := Ahoy.key("gorgona")
	if B.rows.has(k2) and B.rows.has(k):
		ok(not _button(k).intersects(_button(k2)), "one under the other")
		to = News.list.filter(func(e): return e.key == k2)[0].at
		await click(_button(k2).get_center())
		await secs(3.0)
		ok(c.share == 0.0, "the click flies out of the chart")
		ok(Vector2(cam.cur_target.x, cam.cur_target.z).distance_to(to) < 30.0, "to the right island")
		ok(News.list.size() == 1 and News.has(k), "the other button still stands there")
	# two sunrises
	var day := Records.today
	Records.today = day + int(News.cfg.sunrises)
	await frames(3)
	ok(News.list.is_empty() and not B.visible, "nobody clicks: gone at the second sunrise")
	Records.today = day
	# the card does not hide the click; a new game, a load
	News.tell("land", "land:giannutri", to, "Giannutri")
	await frames(3)
	f.save_game("ahoy")
	SaveGame.settle()
	await secs(1.0)
	News.reset()
	News.tell("land", "land:other", to, "Other")
	await frames(3)
	f.new_game()
	await secs(2.0)
	ok(News.list.is_empty() and not B.visible, "a new game: no button")
	Engine.set_meta("la_loaded", bad)
	News.tell("land", "land:other", to, "Other")
	await frames(3)
	print("LA: %d checks, %d failed before the load" % [n, bad])
	f.load_game("ahoy")


func _loaded() -> void:
	bad += int(Engine.get_meta("la_loaded"))
	await secs(1.0)
	ok(News.list.size() == 1 and News.has("land:giannutri") and B.visible, "loaded: the save's own button stands there: %s" % str(News.list))
	ok(not B.ring.playing and not B.rows["land:giannutri"].plate.visible, "without bell and words")
	News.tell("land", "land:last", Vector2(10, 10), "Last")
	await frames(3)
	ok(B.ring.playing, "and the game is left while the bell rings")


## [name, open, close] of what can stand on the screen.
func _cards() -> Array:
	var all := []
	var home = null
	for h in f.plots.houses:
		if str(h.get("kind", "")) != "annex":
			home = h
			break
	all.append(["house card", func(): 
		f.picked = home.m
		f._fill_picker(), f.close_picker])
	for s in f.services:
		if s.has("site"):
			continue
		if str(s.kind) in ["store_house", "dock", "well", "fish_stall"] and not all.any(func(a): return a[0] == str(s.kind)):
			all.append([str(s.kind), f._fill_service_popup.bind(s), f.close_picker])
	all.append(["production", func(): ui.production.open(), ui.production.close])
	all.append(["menu", func(): ui.menu.visible = true, func(): ui.menu.visible = false])
	all.append(["map layers", func(): ui.map_panel.visible = true, func(): ui.map_panel.visible = false])
	return all


# ---------------------------------------------------------------- pictures (a window)

## In the cloud a whole picture of the sea takes many seconds: while it waits the 3D picture is a small one.
func _whole(yes: bool) -> void:
	m.get_viewport().scaling_3d_scale = 1.0 if yes else 0.1


func _snap(name: String) -> void:
	_whole(true)
	await frames(3)
	await RenderingServer.frame_post_draw
	m.get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [out, name], 0.92)
	_whole(false)
	print("LA picture: ", name)


func _pics() -> void:
	m.sun_follows = false
	m._set_time(16.0)
	QA.look(m, Vector3(60, 2, 0), 72, -36, 90)
	await _out_to(["giannutri"], 50.0)
	await secs(2.0)
	f.set_speed(str(ui.cfg.speed.order[1]))
	await _until(func(): return B.rows.size() == 1, 200.0)
	f.set_speed("paused")
	B.rows.values()[0].words = 1000.0
	ui.toast_panel.visible = false
	await _snap("town")
	await click(_button(Ahoy.key("giannutri")).get_center())
	await secs(4.0)
	await _snap("there")
	QA.look(m, Vector3(60, 2, 0), 72, -36, 1500)
	await _out_to(["giannutri", "gorgona"], 40.0)
	Ahoy.look()
	await secs(4.0)
	for r in B.rows.values():
		r.words = 1000.0
	await _snap("chart")
	QA.look(m, Vector3(60, 2, 0), 72, -36, 90)
	for r in B.rows.values():
		r.words = 0.0
	m.get_window().size = Vector2i(1280, 720)
	await secs(2.0)
	for o in _cards().slice(0, 3):
		o[1].call()
		await secs(1.0)
		await _snap("card_" + str(o[0]).replace(" ", "_"))
		o[2].call()
