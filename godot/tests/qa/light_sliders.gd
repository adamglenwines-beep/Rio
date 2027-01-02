extends RefCounted
## LOOK1, LOOK4: the light sliders and the three hours as he uses them, with a real mouse and real keys, on a late town; what they do beside the graphics settings; and pictures.
##   xvfb-run ... godot --path godot --rendering-method forward_plus --rendering-driver vulkan --resolution 1920x1080 -- --play --plotdraw --askplots
##     --qasave=late --qa=res://tests/qa/light_sliders.gd [--out=DIR] [--examples=sun:25,warm:30/haze:60] [--hours=7.33334,12,16.66666] [--samples=4]
##   examples: pictures only; each example is laid on all three sets. --samples=4: without a graphics card the dark corners are not drawn with fewer.
##   A second run with --again: the sliders stand where they were left, then goes back to none.
const SHOTS := ["1-morning-new.jpg", "1-morning-old.jpg", "2-noon-new.jpg", "2-noon-old.jpg", "3-late-new.jpg", "3-late-old.jpg", "picture.jpg"]
const QA := preload("res://tests/qa/qa.gd")
var m
var s: LightSliders
var n := 0
var bad := 0
static var kept := {}                     # his sliders before the load (the script is started again after it), and what was counted till then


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
	return [m.sun.light_energy, m.sun.light_color, m.fill.light_energy, m.fill.light_color, m.bounce.light_energy, m.env.ambient_light_color, m.env.ambient_light_energy, m.env.adjustment_saturation, m.env.fog_density,
		m.sun.global_transform.basis.z, m.env.adjustment_contrast, m.env.tonemap_exposure, m.corner_full, m.sea_due]


func run(main) -> void:
	m = main
	Play.cfg["autosave"] = false
	Growth.speed = "paused"
	s = m.get_node("LightSliders")
	m.get_viewport().disable_3d = true                         # (the town itself only for the pictures: in the cloud each takes seconds)
	print("LIGHT begins")
	await _frames(20)
	if not kept.is_empty():
		await _loaded()
	elif QA.has("again"):
		ok(LightSet.at.late.warm != 0.0 and LightSet.moved(), "opened again: his sliders stand where he left them (%s)" % LightSet.told())
		s.open()
		await _frames(3)
		for k in LightSet.cfg.sets:
			await _click(s.hours[k])
			await _click(s.panel.find_child("Back", true, false))
		ok(not LightSet.moved(), "the round arrow at each hour: all as delivered")
	elif QA.has("examples") or QA.arg("examples") != "":
		await _pictures()
	else:
		await _clicks()
		return                                                  # (it goes on after the load)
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
	if s.test_btn != null:                                      # (no Graphics page: the old button in Test tools)
		u.set_test(true)
		await _frames(4)
		await _click(s.test_btn)
	else:                                                       # DEMO-LIGHT2: Menu, Graphics, Light
		s.open()
		await _frames(4)
	ok(s.seen() and not u.test_window.visible, "the Light tab (or the button in Test tools) shows the sliders, and Test tools are closed")
	var clock: float = m.time_h
	var before := _now()
	await _frames(5)
	ok(_now() == before and m.time_h == clock, "opening it changes nothing")
	m.sun_follows = false                                       # (the clock put at 10:00, as if it were that hour)
	m._set_time(10.0)
	await _frames(3)
	ok(s.shown == "noon", "10:00: the panel shows the noon set")
	var new_light := _now()                                     # LIGHT1: "Light: before 30 December"
	u.set_test(true)
	await _frames(4)
	await _click(s.before_btn)
	ok(_now() != new_light and LightSet.before and s.before_btn.text.ends_with(": on ") and not LightSet.moved(), "Test tools: the light of before 30 December (%s)" % s.before_btn.text)
	var before_light := _now()
	await _click(s.before_btn)
	ok(_now() == new_light and not LightSet.before and s.before_btn.text.ends_with(": off "), "once more: the new light, to the last digit")
	await _click(s.before_btn)
	u.set_test(false)
	await _frames(3)
	ok(_now() == before_light, "it stays when that window is closed")
	await _key(KEY_F2)
	ok(_now() == new_light and not LightSet.before, "F2 takes him back to the new light")
	u.set_test(true)                                            # LIGHT3: "Light: v1.559"
	await _frames(4)
	await _click(s.first_btn)
	var first_light := _now()
	ok(first_light != new_light and first_light != before_light and LightSet.first and not LightSet.before and s.first_btn.text.ends_with(": on ") and not LightSet.moved(), "Test tools: the light of v1.559 (%s)" % s.first_btn.text)
	await _click(s.before_btn)
	ok(_now() == before_light and LightSet.before and not LightSet.first and s.first_btn.text.ends_with(": off "), "the other old light takes its place, never both")
	await _click(s.first_btn)
	ok(_now() == first_light and not LightSet.before and s.before_btn.text.ends_with(": off "), "and back")
	u.set_test(false)
	await _frames(3)
	await _key(KEY_F2)
	ok(_now() == new_light and not LightSet.first, "F2 takes him back from there too")
	m._set_time(DayLength.clock(16.0))
	await _frames(3)
	ok(s.shown == "late" and s._held.is_empty(), "16:00: by itself the late set")
	await _drag("sun", 40.0)
	ok(absf(LightSet.at.late.sun - 40.0) <= 2.0 and LightSet.at.noon == LightSet.own().noon, "the mouse pulls the late sun's slider to about 40 (%d), noon keeps its own" % LightSet.at.late.sun)
	ok(is_equal_approx(m.light_h, 16.66666) and not s._held.is_empty(), "it was 16:00, where that set does not count in full: the sun is held where it stands at 16:40 when it sets at 18:00")
	await _click(s.hours.late)
	ok(is_equal_approx(m.light_h, 16.0) and s._held.is_empty(), "the lit hour once more lets it go")
	await _click(s.hours.late)
	await _click(s.panel.find_child("Back", true, false))
	ok(not LightSet.moved(), "the round arrow: all as delivered")
	for hour in LightSet.cfg.sets:                               # each hour: its button, its ten sliders, each by itself, with the mouse
		await _click(s.hours[hour])
		ok(is_equal_approx(m.light_h, float(LightSet.cfg.hours[hour])) and s.shown == hour and not s._held.is_empty(), "%s: a click holds the sun at %.2f" % [hour, m.light_h])
		var plain := _now()
		for k in LightSet.cfg.order:
			await _drag(k, 60.0)
			ok(_now() != plain and absf(LightSet.at[hour][k] - 60.0) <= 2.0, "%s, %s: works at once" % [hour, k])
			ok(LightSet.cfg.sets.all(func(o): return o == hour or LightSet.at[o] == LightSet.own()[o]), "%s, %s: the other two hours keep theirs" % [hour, k])
			await _click(s.rows[k].n)
			ok(_now() == plain, "%s, %s: its number puts it back, to the last digit" % [hour, k])
	# copy
	await _click(s.hours.noon)
	var plain := _now()
	await _drag("warm", 30.0)
	await _click(s.hours.morning)
	await _drag("haze", 20.0)
	await _click(s.hours.noon)
	await _click(s._copy)
	ok(LightSet.at.morning == LightSet.at.noon and LightSet.at.late == LightSet.at.noon and LightSet.at.late.warm > 20.0, "copy: the noon set for the other two as well")
	await _click(s._copy)
	ok(LightSet.at.morning.haze > 10.0 and LightSet.at.morning.warm == LightSet.own().morning.warm and LightSet.at.late == LightSet.own().late and LightSet.at.noon.warm > 20.0, "once more: the copy is taken back")
	await _click(s.hours.morning)
	await _click(s.panel.find_child("Back", true, false))
	await _click(s.hours.late)
	await _drag("warm", -20.0)
	await _click(s.hours.noon)
	await _click(s.rows.warm.n)
	ok(_now() == plain, "the late set does nothing at noon")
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
	ok(s.shown == "noon" and not s._held.is_empty(), "still held at noon")
	ok(not "\"warm\"" in var_to_str(SaveGame.collect(m.field)), "a saved game knows nothing of it")
	if QA.arg("out") != "":
		m.get_viewport().disable_3d = false
		await QA.snap(m, QA.arg("out") + "/panel.png", 14)
		m.get_viewport().disable_3d = true
	var room := m.get_viewport().get_visible_rect() as Rect2
	var mine := s.panel.get_global_rect()
	ok(room.encloses(mine) and mine.size.x < room.size.x * 0.3 and mine.size.y < room.size.y * 0.65, "the panel fits and leaves the town in view (%s in %s, window %s)" % [str(mine), str(room.size), str(DisplayServer.window_get_size())])
	for c in s.panel.find_children("*", "Button", true, false):
		ok(mine.encloses(c.get_global_rect()), "inside the panel: %s" % c.name)
	for one in u.find_children("*", "PanelContainer", true, false):
		if one.is_visible_in_tree() and one.get_global_rect().intersects(mine):
			print("LIGHT under the panel: ", one.get_path(), " ", one.get_global_rect())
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
			names = SHOTS + names
		ok(names == SHOTS + ["report.txt", "town.save"], "with the pictures of all three hours, old and new, his numbers and the town (%s)" % str(names))
		z.close()
		var dir := FaultReport.find(got[0])
		var sets = JSON.parse_string(FaultReport.fact(dir, "light"))
		ok(sets is Dictionary and LightSet.sound(sets) == LightSet.at, "the numbers in it are his: %s" % FaultReport.fact(dir, "light"))
		if QA.arg("out") != "":
			for p in SHOTS:
				DirAccess.copy_absolute((m.get_node("FaultReport") as FaultReport).last + "/" + p, QA.arg("out") + "/" + p)
		ok(FaultReport.unpacked().is_empty() and m.get_node("FaultReport").last != "", "the Menu does not count it as a fault report")
	ok(s.panel.visible and _now()[0] == m.sun.light_energy, "the panel is back")
	await _click(s.panel.find_child("Close", true, false))
	ok(not s.panel.visible and is_equal_approx(m.light_h, 16.0), "closed: the sun goes back to its hour")
	s.open()                                                   # FAULTS4: it lay over the Time tab's Dusk
	m.field.game_ui.set_test(true)
	await _frames(4)
	ok(not s.panel.visible or not s.panel.get_global_rect().intersects(m.field.game_ui.test_window.get_global_rect()), "the Test tools opened: it does not lie over them (%s)" % ("both have room" if s.panel.visible else "it stepped aside"))
	m.field.game_ui.set_test(false)
	ok(s.panel.visible, "the Test tools closed: it is back")
	s.close()
	await _drag_nothing()
	var t0 := Time.get_ticks_usec()
	for i in 200:
		m._apply_time()
	print("LIGHT one move of a slider costs %.2f ms" % ((Time.get_ticks_usec() - t0) / 200000.0))
	# the day goes on by itself: the light follows, step by step
	s.open()
	m.sun_follows = false
	var seen := []
	for i in 80:
		m._set_time(7.0 + i * 0.13)
		await _frames(1)
		if seen.is_empty() or seen[-1] != s.shown:
			seen.append(s.shown)
	ok(seen == ["morning", "noon", "late"], "while the day goes by the panel shows morning, noon, late (%s)" % str(seen))
	m._set_time(22.0)
	var night := _now()
	LightSet.old = true
	m._apply_time()
	ok(_now() == night, "at 22:00 his light and the old one are the same, to the last digit")
	LightSet.old = false
	# save, load, New game: his light stays, and a sun that was held is let go
	m.sun_follows = true
	await _click(s.hours.late)
	kept = {"at": LightSet.at.duplicate(true), "n": n, "bad": bad}
	m.field.save_game("light")
	m.field.load_game("light")


func _loaded() -> void:
	n = kept.n
	bad = kept.bad
	ok(LightSet.at == kept.at and m.sun_follows, "save and load: his light stays, the sun follows the clock")
	s.open()
	await _frames(3)
	await _click(s.hours.morning)
	ok(s.shown == "morning" and s.rows.warm.bar.value == kept.at.morning.warm, "and the panel works in the loaded game")
	m.field.new_game()
	await _frames(40)
	ok(LightSet.at == kept.at, "New game: his light stays")
	await _click(s.panel.find_child("Close", true, false))
	ok(m.sun_follows and s._held.is_empty() and not s.panel.visible, "New game: the sun follows the clock again once the panel closes")


func _drag_nothing() -> void:
	await _key(KEY_F2)
	ok(LightSet.old, "F2 works with the panel closed")
	await _key(KEY_F2)


## The same view with each of the examples (--examples=sun:25,warm:30/haze:60), and with none, at --hours=12
func _pictures() -> void:
	QA.prep(m, 12.0)
	LightSet.keeps = false
	if QA.arg("samples") == "4":
		m.get_viewport().msaa_3d = Viewport.MSAA_4X
	Engine.time_scale = 0.0
	for hour in QA.arg("hours", "12").split(","):
		m.time_h = float(hour)
		for dist in Array(QA.arg("dists", "120,45").split(",")).map(func(d): return float(d)):
			_view(dist)
			var i := 0
			for e in ("none/" + QA.arg("examples")).split("/", false):
				LightSet.at = LightSet.own()
				for one in e.split(",", false):
					LightSet.say(one if "." in one or one == "none" else "all." + one)
				m._apply_time()
				m.get_viewport().disable_3d = false
				await QA.snap(m, "%s/ex-%s-%d-%d.png" % [QA.arg("out"), hour, dist, i], 14)
				print("LIGHT picture ", hour, " ", dist, " ", e)
				i += 1
