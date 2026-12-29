extends RefCounted
## LOOK1: the light sliders as he uses them, with a real mouse and real keys, on a late town; what they do beside the graphics settings; and pictures.
##   xvfb-run ... godot --path godot --rendering-method forward_plus --rendering-driver vulkan --resolution 1920x1080 -- --play --plotdraw --askplots
##     --qasave=late --qa=res://tests/qa/light_sliders.gd [--out=DIR] [--examples=sun:25,warm:30/haze:60]
##   a second run with --again: the sliders stand where they were left, then goes back to none.
const QA := preload("res://tests/qa/qa.gd")
var m
var s: LightSliders
var n := 0
var bad := 0


func ok(cond: bool, what: String) -> void:
	n += 1
	if not cond:
		bad += 1
	print("LIGHT %s %s" % ["ok   " if cond else "WRONG", what])


func _frames(k: int) -> void:
	for i in k:
		await m.get_tree().process_frame


func _button(at_: Vector2, down: bool) -> void:
	var at: Vector2 = m.get_viewport().get_screen_transform() * at_
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
	ev.position = at
	ev.global_position = at
	ev.pressed = down
	Input.parse_input_event(ev)
	await _frames(2)


func _move(at_: Vector2, held := false) -> void:
	var at: Vector2 = m.get_viewport().get_screen_transform() * at_
	var mv := InputEventMouseMotion.new()
	mv.position = at
	mv.global_position = at
	mv.button_mask = MOUSE_BUTTON_MASK_LEFT if held else 0
	Input.parse_input_event(mv)
	await _frames(2)


func _click(c: Control) -> void:
	var at := c.get_global_rect().get_center()
	await _move(at)
	await _button(at, true)
	await _button(at, false)


## Take the slider's handle and pull it to `v`.
func _drag(k: String, v: float) -> void:
	var b: HSlider = s.rows[k].bar
	var r := b.get_global_rect()
	var x := func(u: float) -> Vector2: return Vector2(lerpf(r.position.x + 8.0, r.end.x - 8.0, (u + 100.0) / 200.0), r.get_center().y)
	await _move(x.call(b.value))
	await _button(x.call(b.value), true)
	for i in 4:
		await _move(x.call(lerpf(b.value, v, (i + 1) / 4.0)), true)
	await _button(x.call(v), false)


func _key(code: int) -> void:
	for down in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = code
		ev.physical_keycode = code
		ev.pressed = down
		Input.parse_input_event(ev)
		await _frames(2)


## Every number of the light as the engine has it now.
func _now() -> Array:
	return [m.sun.light_energy, m.sun.light_color, m.fill.light_energy, m.fill.light_color, m.bounce.light_energy, m.env.ambient_light_color, m.env.ambient_light_energy, m.env.adjustment_saturation, m.env.fog_density]


func run(main) -> void:
	m = main
	Play.cfg["autosave"] = false
	Growth.speed = "paused"
	s = m.get_node("LightSliders")
	m.get_viewport().disable_3d = true                         # (the town itself only for the pictures: in the cloud each takes seconds)
	print("LIGHT begins")
	await _frames(20)
	if QA.has("again"):
		ok(LightSet.at.warm != 0.0 and LightSet.moved(), "opened again: his sliders stand where he left them (%s)" % LightSet.told())
		s.open()
		await _frames(3)
		await _click(s.panel.find_child("Back", true, false))
		ok(not LightSet.moved(), "the round arrow: all as delivered")
	elif QA.has("examples") or QA.arg("examples") != "":
		await _pictures()
	else:
		await _clicks()
	print("LIGHT RESULT %s: %d checks, %d wrong" % ["PASS" if bad == 0 else "FAIL", n, bad])
	m.get_tree().quit(1 if bad > 0 else 0)


func _view(dist := 120.0) -> void:
	var t: Vector2 = Towns.book(int(Towns.ids()[0])).at
	QA.look(m, Vector3(t.x, m.field.height(t.x, t.y), t.y), 72.0, -36.0, dist)


func _clicks() -> void:
	var u: GameUI = m.field.game_ui
	_view()
	m.sun_follows = true
	await _frames(5)
	ok(not LightSet.moved(), "nothing is moved in a game never opened before")
	u.set_test(true)
	await _frames(4)
	await _click(s.test_btn)
	ok(s.panel != null and s.panel.visible and not u.test_window.visible, "the button in Test tools opens the panel, and that window goes")
	var clock: float = m.time_h
	var before := _now()
	await _frames(5)
	ok(_now() == before and m.time_h == clock, "opening it changes nothing")
	m.sun_follows = false                                       # (the clock put at 16:30, as if it were that hour)
	m._set_time(16.5)
	await _drag("sun", 40.0)
	ok(absf(LightSet.at.sun - 40.0) <= 2.0, "the mouse pulls the sun's slider to about 40 (%d)" % LightSet.at.sun)
	ok(is_equal_approx(m.time_h, 12.0) and not s._held.is_empty(), "it was 16:30: the sun is held at noon")
	await _click(s._noon)
	ok(is_equal_approx(m.time_h, 16.5), "the noon button lets it go again")
	await _click(s._noon)
	ok(is_equal_approx(m.time_h, 12.0), "and holds it")
	await _click(s.panel.find_child("Back", true, false))
	var plain := _now()
	var one := {}
	for k in LightSet.cfg.order:                                # each slider by itself, with the mouse
		await _drag(k, 60.0)
		one[k] = _now()
		ok(one[k] != plain and absf(LightSet.at[k] - 60.0) <= 2.0, "%s works at once" % k)
		await _click(s.rows[k].n)
		ok(_now() == plain, "%s: its number puts it back, to the last digit" % k)
	await _drag("shade", 50.0)
	await _drag("warm", 30.0)
	var his := _now()
	await _key(KEY_F2)
	ok(_now() == plain and LightSet.old, "F2: the old light, to the last digit")
	await _key(KEY_F2)
	ok(_now() == his and not LightSet.old, "F2 again: his")
	await _click(s._look)
	ok(_now() == plain, "the button does the same")
	await _click(s._look)
	for one_ in [["low"], ["high"], ["now"]]:                   # the graphics settings beside it
		if one_[0] == "now":
			Quality.back(false)
		else:
			Quality.set_level(one_[0], false)
		await _frames(3)
		m._apply_time()
		ok(_now() == his, "Graphics '%s': his light stays" % one_[0])
	var lamps := Quality.choice("corners")
	await _drag("shade", 20.0)
	ok(Quality.choice("corners") == lamps and Quality.chosen.is_empty(), "and the sliders do not touch the graphics settings")
	ok(not "\"warm\"" in var_to_str(SaveGame.collect(m.field)), "a saved game knows nothing of it")
	if QA.arg("out") != "":
		m.get_viewport().disable_3d = false
		await QA.snap(m, QA.arg("out") + "/panel.png", 14)
	# Keep this
	print("LIGHT keeps")
	m.get_viewport().disable_3d = QA.arg("out") == ""
	var got := []
	FaultReport.show_file = func(at: String) -> void: got.append(at)
	await _click(s._keep)
	for i in 1200:
		await _frames(1)
		if not got.is_empty():
			break
	FaultReport.show_file = Callable()
	m.get_viewport().disable_3d = true
	ok(got.size() == 1 and str(got[0]).get_file().begins_with("light_"), "Keep this: one zip file (%s)" % str(got))
	if got.size() == 1:
		var z := ZIPReader.new()
		z.open(got[0])
		var names := Array(z.get_files()).map(func(f): return str(f).get_file()).filter(func(f): return f != "")
		names.sort()
		if DisplayServer.get_name() == "headless":                  # (no pictures without a window)
			names = ["picture-old-light.jpg", "picture.jpg"] + names
		ok(names == ["picture-old-light.jpg", "picture.jpg", "report.txt", "town.save"], "with both pictures, his numbers and the town (%s)" % str(names))
		z.close()
		var dir := FaultReport.find(got[0])
		var six = JSON.parse_string(FaultReport.fact(dir, "light"))
		ok(six is Dictionary and LightSet.sound(six) == LightSet.at, "the numbers in it are his: %s" % FaultReport.fact(dir, "light"))
		if QA.arg("out") != "":
			for p in ["picture-old-light.jpg", "picture.jpg"]:
				DirAccess.copy_absolute((m.get_node("FaultReport") as FaultReport).last + "/" + p, QA.arg("out") + "/" + p)
		ok(FaultReport.unpacked().is_empty() and m.get_node("FaultReport").last != "", "the Menu does not count it as a fault report")
	ok(s.panel.visible and _now()[0] == m.sun.light_energy, "the panel is back")
	await _click(s.panel.find_child("Close", true, false))
	ok(not s.panel.visible and is_equal_approx(m.time_h, 16.5), "closed: the sun goes back to its hour")
	await _drag_nothing()
	var t0 := Time.get_ticks_usec()
	for i in 200:
		m._apply_time()
	print("LIGHT one move of a slider costs %.2f ms" % ((Time.get_ticks_usec() - t0) / 200000.0))


func _drag_nothing() -> void:
	await _key(KEY_F2)
	ok(LightSet.old, "F2 works with the panel closed")
	await _key(KEY_F2)


## The same view with each of the examples (--examples=sun:25,warm:30/haze:60), and with none, at --hours=12
func _pictures() -> void:
	QA.prep(m, 12.0)
	LightSet.keeps = false
	for hour in QA.arg("hours", "12").split(","):
		m.time_h = float(hour)
		for dist in [120.0, 45.0]:
			_view(dist)
			var i := 0
			for e in ("none/" + QA.arg("examples")).split("/", false):
				LightSet.at = LightSet.own()
				for one in e.split(",", false):
					LightSet.put(one.get_slice(":", 0), float(one.get_slice(":", 1)))
				m._apply_time()
				m.get_viewport().disable_3d = false
				await QA.snap(m, "%s/ex-%s-%d-%d.png" % [QA.arg("out"), hour, dist, i], 14)
				print("LIGHT picture ", hour, " ", dist, " ", e)
				i += 1
