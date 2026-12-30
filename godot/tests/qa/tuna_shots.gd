extends RefCounted
## TUNA1 (30 Dec 2026), pictures: a saved town with tartanas, put into spring, week 3: the small tuna beside the season; a tartana that lands them; what Production says; and the next week the line in the town's book.
##   --qasave=town270 --out=<folder> [--hour=10.9]
const QA := preload("res://tests/qa/qa.gd")


func run(m) -> void:
	var f: PlotField = m.field
	var out := QA.arg("out", "/tmp")
	Play.ready()
	Play.cfg["autosave"] = false
	m.get_viewport().disable_3d = true
	for i in 6:
		await m.get_tree().process_frame
	Growth.speed = "paused"
	Records.today = 18
	f.refresh(false)
	_day(f)
	_to(f, float(QA.arg("hour", "10.9")))
	Track.good = "tuna"
	var best: Node3D = null                                    # the tartana with the most tuna aboard or beside it
	var most := -1
	for L in LiveFish.towns[Towns.active].plan.landings:
		if str(L.get("good", "")) == "tuna":
			print("Shots: %s lands %d at %.2f, %s" % [L.house, L.n, float(L.hour), "ashore" if bool(L.get("landed", false)) else "at sea"])
			for b in f.boats_node.get_children():
				if b.has_meta("house") and str(b.get_meta("house")) == str(L.house).get_slice("#", 0) and BigBoats.kind_of(b) == "tartana" and int(L.n) > most:
					most = int(L.n)
					best = b
	m.get_viewport().disable_3d = false
	if best != null:
		QA.look(m, best.global_position + Vector3(0, 1.5, 0), float(QA.arg("yaw", "35")), float(QA.arg("pitch", "-24")), float(QA.arg("dist", "34")))
	if f.track_view != null:
		f.track_view.look_now()
	f.game_ui.update()
	print("Shots: looking")
	await QA.snap(m, out + "/bar.png", 14)
	print("Shots: the bar is there")
	Track.good = ""
	m.get_viewport().disable_3d = true
	_day(f)
	f.game_ui.production.open("tuna")
	f.game_ui.update()
	for i in 12:
		await m.get_tree().process_frame
	await _snap(m, out + "/production.png")
	f.game_ui.production.close()
	f.game_ui.book.open()
	for i in 12:
		await m.get_tree().process_frame
	await _snap(m, out + "/book.png")
	print("Shots: done; ", TownBook.entries(Towns.active).filter(func(e): return str(e.kind) == "tuna"))
	m.get_tree().quit()


func _day(f) -> void:
	Growth.speed = "normal"
	var d0 := Coin.rent_days
	while Coin.rent_days == d0:
		f._play_tick(float(Coin.cfg.rent.every_seconds) / 240.0)
	Growth.speed = "paused"


func _to(f, hour: float) -> void:
	Growth.speed = "normal"
	while f.live_hour() < hour:
		f._play_tick(float(Coin.cfg.rent.every_seconds) / 960.0)
	Growth.speed = "paused"


func _snap(m, path: String) -> void:
	await RenderingServer.frame_post_draw
	m.get_viewport().get_texture().get_image().save_png(path)
