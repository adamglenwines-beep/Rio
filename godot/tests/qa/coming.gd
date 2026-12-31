extends RefCounted
## COMING1: the row "what is coming" in a real town and a real window: what stands there, whether it clears the words in the middle, where a real click on each picture leads, and what it costs.
##   xvfb-run -a -s "-screen 0 1920x1061x24" godot --path godot --resolution 1920x1061 -- --play --plotdraw --askplots --qasave=<slot> --qa=res://tests/qa/coming.gd --out=<dir> [--spot=x,z,dist,pitch,yaw]
## It puts the week to summer, week 3, and sends a boat to explore, so that all four are there. Nothing is saved.
const QA := preload("res://tests/qa/qa.gd")
var m
var f
var ui: GameUI
var fails := 0


func ok(yes: bool, what: String) -> void:
	print("Coming: %s %s" % ["ok:  " if yes else "WRONG:", what])
	fails += 0 if yes else 1


func frames(n: int) -> void:
	for i in n:
		await m.get_tree().process_frame


func shown() -> Array:
	return ui.coming.items.filter(func(b): return b.visible)


func tell(what: String) -> void:
	print("Coming: %s: %s" % [what, shown().map(func(b): return b.tooltip_text)])


func snap(name: String) -> void:
	if QA.arg("out") == "":
		return
	m.get_viewport().disable_3d = false
	await frames(int(QA.arg("wait", "12")))
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(QA.arg("out"))
	m.get_viewport().get_texture().get_image().save_png("%s/%s.png" % [QA.arg("out"), name])
	m.get_viewport().disable_3d = true


func click(at: Vector2) -> void:
	at = m.get_viewport().get_final_transform() * at             # (the whole screen is drawn larger in a larger window)
	for down in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = at
		e.global_position = at
		Input.parse_input_event(e)
		await frames(2)


func clear_of_others() -> void:
	var r: Rect2 = ui.clock_plate.get_global_rect()
	ok(r.end.x <= m.get_viewport().get_visible_rect().size.x and r.position.x >= 0.0, "the plate is inside the window: %s" % r)
	ok(not ui.paused_lbl.visible or not r.intersects(ui.paused_lbl.get_global_rect()), "and clear of the word Paused: %s" % ui.paused_lbl.get_global_rect())


func run(main) -> void:
	m = main
	f = m.field
	ui = f.game_ui
	Play.cfg["autosave"] = false
	m.get_viewport().disable_3d = true
	Growth.speed = "paused"
	await frames(6)
	while not f._steps.is_empty():
		await frames(1)
	await frames(40)
	ui.update()
	await frames(4)
	var tid := Towns.active
	tell("as it was saved, day %d" % Records.today)
	Records.today = int(RealCarry.cfg.seasons.per_season) + int(Feast.cfg.week)
	var isle := ""
	var far := 0.0
	for s in Island.isles:                                     # (the island farthest from every town)
		var free: float = Towns.ids().map(func(t): return (s.at as Vector2).distance_to(Towns.book(int(t)).at)).min()
		if free > far:
			far = free
			isle = str(s.name)
	Chart.on = true
	Chart.seen.erase(isle)
	if Towns.book(tid).purse < 100:
		Towns.book(tid).purse = 100
	for boat in ["tartana", "gozzo", "leudo"]:
		if Chart.trips.is_empty():
			print("Coming: a %s to %s: %s" % [boat, isle, f.explore(tid, isle, boat)])
	ui.update()
	await frames(4)
	tell("summer, week 3")
	clear_of_others()
	var v := QA.arg("spot", "66,-72,95,-30,75").split(",")
	m.cam.set_view({"target": Vector3(float(v[0]), maxf(0.0, m.cam.ground_h(float(v[0]), float(v[1]))), float(v[1])), "yaw": float(v[4]), "pitch": float(v[3]), "dist": float(v[2]), "fov": 45.0})
	await snap("row-%d" % int(m.get_viewport().get_visible_rect().size.x))
	for e in shown().map(func(b): return [b, b.what, b.tooltip_text]):
		var b: Control = e[0]
		var from: Vector2 = Towns.book(tid).at + Vector2(-22, 26)     # (near the town: far from it another town would be the one that is shown)
		m.cam.target = Vector3(from.x, 0, from.y)
		await frames(3)
		ui.update()
		await click(b.get_global_rect().get_center())
		var want := Coming.place(f, tid, e[1])
		ok(want != Vector2.INF and Vector2(m.cam.target.x, m.cam.target.z).distance_to(want) < 3.0, "a click on '%s' leads to %s (the view is at %s)" % [e[2], want, m.cam.target])
	ok(Growth.speed == "paused", "and the game still stands")
	var t0 := Time.get_ticks_usec()
	for i in 200:
		ui.coming.tell()
	print("Coming: asked twice a second, it takes %.3f ms each time (%d families, %d buildings)" % [(Time.get_ticks_usec() - t0) / 200000.0, Play.families(tid), f.services.size()])
	# the day goes on: the ship calls and is gone, the evening is over
	for part in [0.3, 0.5, 0.9]:
		Coin.clock = GameClock.day() * part
		ui.update()
		await frames(2)
		tell("part %.1f of the day" % part)
	Coming.cfg.on = false
	ui.update()
	await frames(2)
	ok(not ui.coming.visible and shown().is_empty(), "switched off: no row, and the plate is as before (%s)" % ui.clock_plate.get_global_rect())
	print("Coming: %d wrong" % fails)
	m.get_tree().quit(1 if fails > 0 else 0)
