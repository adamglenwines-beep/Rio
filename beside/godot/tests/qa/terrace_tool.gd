extends "res://tests/qa/stories.gd"
## K7: the Terraces tool in the hand of a player: pictures with the game's panels, finished walls, houses on a terrace, a film, and how long pictures take meanwhile.
##   --play --plotdraw --askplots --qa=res://tests/qa/terrace_tool.gd --do=tool,walls,homes,film,time --out=DIR [--qasave=late] [--fps=20]
## Lines begin with "Tool".
var P
var out := ""
var spot := Vector2(90, 12)
var at_once := true                       # walls are finished as soon as they are begun, if their stone is there


func run(main) -> void:
	Fertility.everywhere = true                                # (O13: every crop grows everywhere for this test)
	m = main
	f = m.field
	Growth.speed = "slow"
	Play.ready()
	Play.cfg["autosave"] = false
	Play.cfg.arrivals.first_families = 400
	P = m.play("play_test")
	out = QA.arg("out", "")
	if QA.arg("spot") != "":
		spot = Vector2(float(QA.arg("spot").split(",")[0]), float(QA.arg("spot").split(",")[1]))
	await _frames(5)
	m.sun_follows = false
	m._set_time(10.5)
	for what in QA.arg("do", "time").split(","):
		await call("_do_" + what)
	print("Tool done")
	m.get_tree().quit()


func _cam(at: Vector2, yaw: float, pitch: float, dist: float) -> void:
	QA.look(m, Vector3(at.x, PlotField.bare_height(at.x, at.y), at.y), yaw, pitch, dist)
	await _frames(3)


## Without the 3D picture while something is clicked or waited for (it costs seconds each).
func _quick(yes: bool) -> void:
	m.get_viewport().disable_3d = yes


func _pic(name: String) -> void:
	_quick(false)
	for i in 200:
		if f.terrace_view.lines_ready() and not f.terrace_view.busy():
			break
		await _frames(1)
	await QA.snap(m, "%s/%s.jpg" % [out, name], 5)
	_quick(true)


## The panels away, for a picture of the hill alone.
func _bare(yes: bool) -> void:
	for n in [m.get_node_or_null("UI"), f.get_node("PlotUI"), f.game_ui, m.sea_map]:
		if n != null:
			n.visible = not yes
	f.game_ui.hidden = yes
	f.game_ui.update()
	MapLayers.set_quiet(yes)                                   # (the rings and signs of the map)
	f.empty_mi.visible = not yes
	f.preview_mi.visible = not yes
	f.terrace_view.show_lines(false if yes else f.tool == "terrace")


## A height line round the spot: [spot at -a metres, ..., spot at +b].
func _on(K: int, s: float) -> Vector2:
	var c := Terraces.snap(spot, K)
	return Terraces.run(c, s > 0.0, absf(s))[-1] if absf(s) > 0.01 else c.at


## A wall by two clicks.
func _wall(K: int, a: float, b: float) -> void:
	await P._in_click(P._in_at(_on(K, a)))
	await P._in_click(P._in_at(_on(K, b)))
	await P._in_press("Terrace_build")                          # (TH1)
	await _frames(2)
	print("Tool: ", f.terraces().said)
	if at_once:                                                # (N17: the masons take a minute and more)
		f.terraces().done_now()
	f.terrace_view.all_now()


# ---- the tool as it looks: its button, the lines, the first click, the preview, a refusal
func _do_tool() -> void:
	_quick(true)
	await _town([])
	var K: int = Terraces.snap(spot).K
	await _tool("terrace")
	await _cam(spot, 60, -36, 150)
	await P._in_move(P._in_at(_on(K, -6.0)))
	await _pic("1_lines")
	await _cam(spot, 60, -40, 62)
	await P._in_move(P._in_at(_on(K + 1, -4.0)))
	await _pic("2_hover")
	await P._in_click(P._in_at(_on(K, -14.0)))
	await P._in_move(P._in_at(_on(K, 12.0)))
	await _pic("3_preview")
	await P._in_click(P._in_at(_on(K, 12.0)))
	await P._in_press("Terrace_build")
	f.terraces().done_now()
	await P._in_click(P._in_at(_on(K + 1, -14.0)))
	Towns.book(0).stock["stone"] = 2
	await P._in_move(P._in_at(_on(K + 1, 12.0)))
	await _pic("4_short")
	await P._in_key(KEY_ESCAPE)
	await P._in_key(KEY_ESCAPE)
	await P._in_click(P._in_at(_on(K, 0.0) + Terraces.grad(0, _on(K, 0.0)).normalized() * 3.0))
	await _pic("5_card")
	await P._in_key(KEY_ESCAPE)


# ---- finished walls: none, two, four
func _do_walls() -> void:
	_quick(true)
	await _town([])
	Towns.book(0).stock["stone"] = 900
	var K: int = Terraces.snap(spot).K
	var views := func(tag: String, which: Array) -> void:
		f.set_tool("select")
		_bare(true)
		for v in which:
			await _cam(spot + v[1], v[2], v[3], v[4])
			await _pic("%s_%s" % [tag, v[0]])
		_bare(false)
	var near := ["near", Vector2(2, 0), 78.0, -24.0, 34.0]
	var usual := ["usual", Vector2(-4, 4), 60.0, -40.0, 85.0]
	await views.call("w0", [near, usual])
	for r in 4:
		await _tool("terrace")
		await _cam(spot, 60, -70, 70)
		await _wall(K + r, -14.0 + r, 13.0 - r)
		if r == 1:
			await views.call("w2", [near, usual])
	await views.call("w4", [near, usual])
	m._set_time(16.7)
	await views.call("w4eve", [near, usual])
	m._set_time(10.5)


# ---- houses on a terrace, with the Roads tool and the Plots tool as anywhere
func _do_homes() -> void:
	_quick(true)
	await _town([], false)
	PlotRows.off = false
	Towns.book(0).stock["stone"] = 900
	var K: int = Terraces.snap(spot).K
	for r in 2:
		await _tool("terrace")
		await _cam(spot, 60, -70, 80)
		await _wall(K + r, -22.0, 20.0)
	await P._in_key(KEY_ESCAPE)
	var lane := []
	var back := []
	for i in range(-18, 17, 5):
		var q := _on(K, i)
		var up := Terraces.grad(0, q).normalized()
		lane.append(q + up * 2.3)
		back.append(q + up * 10.0)
	f.plots.add_path(lane, false)
	f.refresh()
	f.finish_steps()
	back.reverse()
	await _draw_quick(PackedVector2Array(lane + back))
	var n := _planned().size()
	var fall := []
	for h in _planned():
		var lo := INF
		var hi := -INF
		for q in h.poly:
			lo = minf(lo, f.height(q.x, q.y))
			hi = maxf(hi, f.height(q.x, q.y))
		fall.append(snappedf(hi - lo, 0.1))
	print("Tool: the Plots tool says: %s" % str(f.note))
	print("Tool: %d houses planned on the terrace; the ground under each falls %s m" % [n, fall])
	f.zd_approve_all()
	f.finish_steps()
	var tick := float(Coin.cfg.rent.every_seconds) / 60.0
	for k in 240:
		if _homes().size() >= n:
			break
		f._play_tick(tick)
	f.finish_steps()
	print("Tool: %d homes lived in" % _homes().size())
	var held: String = f.terraces().holds(Terraces.walls[0])
	print("Tool: the wall under them: '%s'" % held)
	f.set_tool("select")
	_bare(true)
	for h in [10.5, 16.7]:
		m._set_time(h)
		for v in [["near", 78.0, -22.0, 36.0], ["usual", 60.0, -40.0, 70.0], ["side", 130.0, -20.0, 34.0]]:
			if h > 12.0 and v[0] == "side":
				continue
			await _cam(spot, v[1], v[2], v[3])
			await _pic("h_%s_%s" % ["day" if h < 12.0 else "eve", v[0]])
	m._set_time(10.5)
	_bare(false)


# ---- a film: the mouse draws two walls. Every picture is a whole one; the hand is drawn by this script (a picture does not hold the mouse).
var _hand: Polygon2D
var _shot_n := 0
func _film_frame() -> void:
	await m.get_tree().process_frame
	await RenderingServer.frame_post_draw
	m.get_viewport().get_texture().get_image().save_jpg("%s/film/%04d.jpg" % [out, _shot_n], 0.9)
	_shot_n += 1
	if _shot_n % 10 == 0:
		print("Tool: picture %d of the film, after %d s" % [_shot_n, Time.get_ticks_msec() / 1000])


func _glide(from: Vector2, to: Vector2, secs: float, fps: float) -> void:
	var n := int(secs * fps)
	for i in range(1, n + 1):
		var t := smoothstep(0.0, 1.0, float(i) / n)
		var sp := from.lerp(to, t)
		_hand.position = sp
		var mv := InputEventMouseMotion.new()
		mv.position = sp
		mv.global_position = sp
		m.get_viewport().push_input(mv, true)
		await _film_frame()


func _press(sp: Vector2) -> void:
	for pressed in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.position = m.get_viewport().get_final_transform() * sp
		ev.global_position = ev.position
		ev.pressed = pressed
		Input.parse_input_event(ev)
		_hand.scale = Vector2.ONE * (0.82 if pressed else 1.0)
		await _film_frame()
		await _film_frame()


func _do_film() -> void:
	var fps := float(QA.arg("fps", "20"))
	DirAccess.make_dir_recursive_absolute(out + "/film")
	_quick(true)
	await _town([])
	Towns.book(0).stock["stone"] = 60
	var K: int = Terraces.snap(spot).K
	await _cam(spot + Vector2(-2, 0), 66, -38, 58)
	var over := CanvasLayer.new()
	over.layer = 90
	m.add_child(over)
	_hand = Polygon2D.new()
	_hand.polygon = PackedVector2Array([Vector2(0, 0), Vector2(0, 26), Vector2(6, 20), Vector2(10, 30), Vector2(14, 28), Vector2(10, 19), Vector2(18, 19)])
	_hand.color = Color.WHITE
	var rim := Line2D.new()
	rim.points = _hand.polygon
	rim.closed = true
	rim.width = 2.0
	rim.default_color = Color(0.1, 0.1, 0.1)
	_hand.add_child(rim)
	over.add_child(_hand)
	var at := func(k: int, s: float) -> Vector2: return P._in_at(_on(K + k, s))
	var button: Vector2 = (f.game_ui.tool_buttons.terrace as Control).get_global_rect().get_center()
	var a: Vector2 = at.call(0, -13.0)
	_hand.position = button + Vector2(60, -120)
	await _frames(60)
	_quick(false)
	await _frames(8)
	await _glide(_hand.position, button, 0.7, fps)
	await _press(button)
	await _glide(button, a, 1.3, fps)
	await _press(a)
	var last_ := a
	for s in range(-9, 13, 3):                                # along the hill, a little beside the line as a hand is
		var to: Vector2 = at.call(0, float(s)) + Vector2(3 * (s % 2), 4 * ((s / 3) % 2))
		await _line_to(last_, to, 0.42, fps)
		last_ = to
	await _press(last_)
	for i in int(1.3 * fps):
		await _film_frame()
	var b: Vector2 = at.call(1, 11.0)
	await _glide(last_, b, 0.9, fps)
	await _press(b)
	last_ = b
	for s in range(8, -14, -3):
		var to: Vector2 = at.call(1, float(s))
		await _line_to(last_, to, 0.3, fps)
		last_ = to
	await _press(last_)
	for i in int(0.6 * fps):
		await _film_frame()
	await _glide(last_, last_ + Vector2(-160, 160), 0.6, fps)
	await P._in_key(KEY_ESCAPE)
	for i in int(1.0 * fps):
		await _film_frame()
	print("Tool: a film of %d pictures" % _shot_n)
	over.queue_free()


func _line_to(from: Vector2, to: Vector2, secs: float, fps: float) -> void:
	var n := maxi(1, int(secs * fps))
	for i in range(1, n + 1):
		var sp := from.lerp(to, float(i) / n)
		_hand.position = sp
		var mv := InputEventMouseMotion.new()
		mv.position = sp
		mv.global_position = sp
		m.get_viewport().push_input(mv, true)
		await _film_frame()


# ---- how long pictures take (no window): nothing going on, the mouse over the hill, a wall drawn, the wall built, taken away
func _do_time() -> void:
	PlotField.spread = true
	Terraces.ready()
	for tid in Towns.ids():
		Towns.book(tid).stock["stone"] = 900
	await _cam(spot, 60, -36, 60)
	await _frames(240)
	var K: int = Terraces.snap(spot).K
	var T: TerraceTool = f.terraces()
	var span := func(what: String, n: int, each: Callable) -> void:
		var by := []
		var worst := [0.0, 0]
		for i in n:
			var t := Time.get_ticks_usec()
			each.call(i)
			var own := (Time.get_ticks_usec() - t) / 1000.0
			if own > worst[0]:
				worst = [own, i]
			await m.get_tree().process_frame
			by.append((Time.get_ticks_usec() - t) / 1000.0)
		var when := by.find(by.max())
		by.sort()
		print("Tool time %-46s middle %5.1f ms, longest %5.1f ms (picture %d), the tool's own part at most %.1f ms (picture %d)" % [what, by[by.size() / 2], by[-1], when, worst[0], worst[1]])
	var to := func(q: Vector2) -> void:
		f._hover = q
		f._hover_ok = true
		f._draw_preview()
	await span.call("nothing going on", 200, func(_i): pass)
	await span.call("the tool picked, lines on the hill", 60, func(i): if i == 0: f.set_tool("terrace"))
	T.choose(QA.arg("crop"))                                   # (--crop=lemons: the walls below are planted with it)
	await span.call("the mouse over the hill, no wall yet", 120, func(i): to.call(spot + Vector2(sin(i * 0.31) * 14.0, i * 0.2 - 12.0)))
	for r in 2:
		to.call(_on(K + r, -14.0))
		T.click()
		await span.call("wall %d drawn, the mouse along the hill" % (r + 1), 120, func(i): to.call(_on(K + r, -14.0 + i * 0.24)))
		await span.call("wall %d built (%s)" % [r + 1, "from the click on"], 150, func(i): if i == 0: T.click())
		print("Tool time   ", T.said, " ", T.last, " ", f.terrace_view.last)
	if QA.arg("crop") != "":
		await span.call("the second wall replanted with olives", 150, func(i): if i == 0: T.plant(Terraces.walls[-1], "olives"))
	await span.call("Ctrl+Z", 150, func(i): if i == 0: T.take_back())
	f.set_tool("select")
	await span.call("nothing going on, walls there", 200, func(_i): pass)
