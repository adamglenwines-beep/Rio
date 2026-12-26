extends RefCounted
## U1: the speed buttons in the top bar, clicked with a real mouse, and the space bar. Needs a window of the size asked for:
##   xvfb-run ... godot --path godot --rendering-driver opengl3 --rendering-method gl_compatibility --resolution 1600x900 -- --play --plotdraw --askplots
##     --qasave=late --qa=res://tests/qa/speed_buttons.gd [--out=DIR: a picture at each speed]
const QA := preload("res://tests/qa/qa.gd")
var m
var f
var faults := 0


func _frames(n: int) -> void:
	for i in n:
		await m.get_tree().process_frame


func _mouse(at_: Vector2) -> void:
	var at: Vector2 = m.get_viewport().get_screen_transform() * at_      # (in a window that is not 1600 wide the screen is drawn smaller or bigger)
	var mv := InputEventMouseMotion.new()
	mv.position = at
	mv.global_position = at
	Input.parse_input_event(mv)
	await _frames(1)
	for down in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.position = at
		ev.global_position = at
		ev.pressed = down
		Input.parse_input_event(ev)
		await _frames(1)


func _space() -> void:
	for down in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = KEY_SPACE
		ev.physical_keycode = KEY_SPACE
		ev.pressed = down
		Input.parse_input_event(ev)
		await _frames(1)


func _want(what: String, speed: String) -> void:
	await _frames(2)
	var lit := []
	for sid in f.game_ui.speed_btns:
		if (f.game_ui.speed_btns[sid] as Button).get_theme_stylebox("normal").bg_color.is_equal_approx(f.game_ui.col("accent")):
			lit.append(sid)
	var good: bool = Growth.speed == speed and lit == [speed] and f.game_ui.paused_lbl.visible == (speed == "paused")
	if not good:
		faults += 1
	print("SPEEDBUTTONS %-44s speed %s, lit %s, 'Paused' %s: %s" % [what, Growth.speed, lit, "shown" if f.game_ui.paused_lbl.visible else "not shown", "ok" if good else "WRONG, wanted " + speed])


func run(main) -> void:
	m = main
	f = m.field
	m.cam.set_view({"target": Vector3(60, 5, -20), "yaw": 60.0, "pitch": -42.0, "dist": 130.0, "fov": 45.0})
	m.get_viewport().disable_3d = true                         # the town is drawn only for a picture: a whole frame of it takes seconds without a graphics card
	await _frames(30)
	print("SPEEDBUTTONS begin")
	var G = f.game_ui
	var at := func(id: String) -> Vector2: return (G.speed_btns[id] as Control).get_global_rect().get_center()
	# are they all on the screen, and does nothing lie over them or over each other?
	var size: Vector2 = m.get_viewport().get_visible_rect().size
	for row in [(G.speed_btns["slow"] as Control).get_parent().get_parent(), G.menu_btn.get_parent()]:       # the clock's plate, and the bar
		var before := Rect2()
		for c in row.get_children():
			if not (c is Control) or not (c as Control).visible:
				continue
			var r: Rect2 = (c as Control).get_global_rect()
			if r.end.x > size.x + 0.5 or (before.size != Vector2.ZERO and r.intersects(before.grow(-0.5))):
				faults += 1
				print("SPEEDBUTTONS %s lies over its neighbour or off the screen: %s" % [c.name, r])
			before = r
		print("SPEEDBUTTONS the last thing in %s ends at %.0f of %.0f" % [row.get_parent().name, before.end.x, size.x])
	for what in [G.menu, G.map_panel]:                         # what drops from the top right opens under the plate
		what.visible = true
		await _frames(2)
		if (what as Control).get_global_rect().intersects(G.clock_plate.get_global_rect()):
			faults += 1
			print("SPEEDBUTTONS %s lies over the clock: %s, %s" % [what.name, (what as Control).get_global_rect(), G.clock_plate.get_global_rect()])
		what.visible = false
	for step in [["fast", "a click on 5x"], ["fastest", "a click on 10x"], ["slow", "a click on 1x"], ["fast", "a click on 5x again"]]:
		await _mouse(at.call(step[0]))
		await _want(step[1], step[0])
		await _picture(step[0])
	await _space()
	await _want("the space bar", "paused")
	await _picture("paused")
	var c0: float = Coin.clock
	await _frames(40)
	var c1: float = Coin.clock
	if not is_equal_approx(c0, c1):
		faults += 1
		print("SPEEDBUTTONS the clock goes on while it is paused: %s, %s" % [c0, c1])
	await _space()
	await _want("the space bar again", "fast")
	await _mouse(at.call("paused"))
	await _want("a click on the pause button", "paused")
	await _mouse(at.call("fastest"))
	await _want("a click on 10x while it is stopped", "fastest")
	await _mouse(at.call("paused"))
	await _mouse(at.call("paused"))
	await _want("the pause button twice", "fastest")
	await _mouse(at.call("slow"))
	await _want("back to 1x", "slow")
	print("SPEEDBUTTONS ", "PASS" if faults == 0 else "FAIL: %d" % faults)
	m.get_tree().quit()


func _picture(name: String) -> void:
	if QA.arg("out") == "":
		return
	m.get_viewport().disable_3d = false
	await _frames(2)
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(QA.arg("out"))
	m.get_viewport().get_texture().get_image().save_png("%s/bar-%d-%s.png" % [QA.arg("out"), int(m.get_viewport().get_visible_rect().size.x), name])
	m.get_viewport().disable_3d = true
