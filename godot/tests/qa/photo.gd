extends RefCounted
## PHOTO1 (30 Dec 2026): the camera button in a real town, with the real mouse and keys (--qasave=<slot>). In a window of 1600 x 900. --parts=
##   back, back2 to back5 (each about a minute; they do not need each other)
##            opened at each speed, with a tool in the hand, a lane half drawn, a card open, a good on the map, rings on: everything is put away, no game time goes by, and Esc brings all back exactly (any renderer)
##   shoot    (without the town in the picture, which makes it quick) one click saves a picture, the next has a name of its own, one goes in the town's book and is on its page
##   show     pictures of before, during and after, and the saved ones (--out=, --view=x,z,yaw,pitch,dist): the PC's renderer
##   left     what is still seen on the town's layers and is painted without light: to look through for marks that were forgotten

const QA := preload("res://tests/qa/qa.gd")
var m
var f
var v                                       # PhotoView
var play
var n := 0
var bad := 0


func _check(yes: bool, what: String) -> void:
	n += 1
	if not yes:
		bad += 1
		print("PHOTO FAILED: " + what)


func _frames(k: int) -> void:
	for i in k:
		await m.get_tree().process_frame


func _key(k: int) -> void:
	await play._in_key(k)


func _mid(c: Control) -> Vector2:
	return c.get_global_rect().get_center()


func run(main) -> void:
	m = main
	f = m.field
	v = m.get_node("PhotoView")
	play = m.play("play_test")
	var parts := QA.arg("parts", "back,back2,back3,back4,back5,shoot").split(",")
	m.get_viewport().disable_3d = true
	await _frames(40)
	for p in parts:
		await call("_" + p)
	print("PHOTO: %d checks, %d failed (%s)" % [n, bad, ",".join(parts)])
	m.get_tree().quit(0 if bad == 0 else 1)


# ---------------------------------------------------------------- everything as it was

## All that is on the screen and in the town, and how the light and the camera stand: what must be the same afterwards.
func _all_now() -> Dictionary:
	var o := {"speed": Growth.speed, "was": f._speed_was, "clock": Coin.clock, "day": Records.today, "owed": GameClock.owed, "tool": f.tool, "drawing": f.drawing.duplicate(), "place": f.place_kind, "follows": m.sun_follows,
		"plays": m.time_playing, "hour": m.time_h, "hidden": f.game_ui.hidden, "good": Track.good, "cam": m.cam.global_transform, "fov": m.cam.fov, "mask": m.cam.cull_mask, "led": m.cam.led,
		"purse": Towns.ids().map(func(t): return Towns.book(t).purse), "families": Play.families(), "services": f.services.size(), "book": TownBook.version}
	for k in v.CAMERA:
		o["cam " + k] = m.cam.get(k)
	for l in [m.sun, m.moon, m.fill, m.bounce]:
		o["light %s" % l.name] = [l.visible, l.light_energy, l.light_color, l.transform]
	for p in m.env.get_property_list():
		if p.usage & PROPERTY_USAGE_STORAGE and typeof(m.env.get(p.name)) in [TYPE_FLOAT, TYPE_COLOR, TYPE_BOOL, TYPE_INT, TYPE_VECTOR3]:
			o["env " + p.name] = m.env.get(p.name)
	for k in m.sky_due:
		o["sky " + k] = m.sky_mat.get_shader_parameter(k)
	var ground: ShaderMaterial = f.terrace_view.mats[0]
	o["soil"] = ground.get_shader_parameter("soil_on")
	o["lines"] = ground.get_shader_parameter("lines_on")
	var todo: Array = [m]
	while not todo.is_empty():
		var x: Node = todo.pop_back()
		if x == v:
			continue
		if x is CanvasLayer or x is CanvasItem:
			o["seen %s %d" % [x.name, x.get_instance_id()]] = x.visible
		elif x is GeometryInstance3D and (v._is_sign(x) or x.layers == 0 or x.material_overlay != null or x in [f.preview_mi, f.empty_mi, f.springs_mi, f.reach_mi, f.plots_mi, f.courses_mi, f.edit_mi]):
			o["layers %s %d" % [x.name, x.get_instance_id()]] = [x.layers, x.material_overlay]
		todo.append_array(x.get_children())
	return o


## What differs, less what comes and goes by itself in a game that stands still (nothing, or it is named here).
func _differs(a: Dictionary, b: Dictionary) -> Array:
	var out := []
	for k in a:
		if not b.has(k):
			var id := int(str(k).get_slice(" ", str(k).get_slice_count(" ") - 1))
			if (k.begins_with("seen") or k.begins_with("layers")) and not is_instance_id_valid(id):
				continue
			out.append("%s: gone" % k)
		elif a[k] != b[k]:
			out.append("%s: %s, now %s" % [k, str(a[k]).left(120), str(b[k]).left(120)])
	return out


## Is there anything on the screen but the strip, or a sign in the town?
func _seen_now() -> Array:
	var out := []
	var todo: Array = [m]
	while not todo.is_empty():
		var x: Node = todo.pop_back()
		if x == v:
			continue
		if x is CanvasLayer and x.visible and not (x is FaultReport) and x.get_children().any(func(c): return c is CanvasItem and c.is_visible_in_tree()):
			out.append(str(x.name))
		if x is GeometryInstance3D and x.is_visible_in_tree() and x.layers != 0 and (v._is_sign(x) or x in [f.preview_mi, f.empty_mi, f.springs_mi, f.reach_mi, f.edit_mi] or x.material_overlay != null):
			out.append(str(x.name))
		todo.append_array(x.get_children())
	return out


## Open it, move everything there is to move, and go back.
func _once(what: String, by_button: bool, wait := 6) -> void:
	await _frames(wait)
	while f.game_ui._toast_t > 0.0:                             # (a message that runs out before it is opened is none of ours)
		await _frames(1)
	var a := _all_now()
	if by_button:
		await play._in_click(_mid(v.button))
	else:
		await _key(KEY_F3)
	_check(v.on and v.visible, what + ": it is open")
	if not v.on:
		return
	await _chart_rests()
	var clock := Coin.clock
	var s := _seen_now()
	_check(s.is_empty(), "%s: still seen: %s" % [what, s.slice(0, 8)])
	_check(GameClock.paused(), what + ": the game stands still")
	# the hour: with the mouse on the slider
	var r: Rect2 = v.bar.get_global_rect()
	await play._in_click(Vector2(lerpf(r.position.x, r.end.x, 0.79), r.get_center().y))
	_check(absf(m.time_h - 24.0 * 0.79) < 0.6, "%s: the light is that of the slider: %.2f" % [what, m.time_h])
	# the camera, and keys that would do something to the town
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_WHEEL_UP
	ev.pressed = true
	ev.position = Vector2(700, 300)
	ev.global_position = ev.position
	m.get_viewport().push_input(ev, true)
	for k in [KEY_SPACE, KEY_B, KEY_L, KEY_BACKSPACE, KEY_G, KEY_F2, KEY_2]:
		await _key(k)
	await play._in_click(Vector2(700, 330))
	await _frames(20)
	_check(m.cam.global_transform != a.cam, what + ": the camera can be moved")
	_check(Coin.clock == clock and Records.today == a.day, "%s: no time goes by: %s, now %s" % [what, clock, Coin.clock])
	_check(f.tool == a.tool and f.drawing == a.drawing, what + ": keys and clicks do nothing to the town")
	s = _seen_now()
	_check(s.is_empty(), "%s: seen again after a while: %s" % [what, s.slice(0, 8)])
	await _key(KEY_ESCAPE)
	_check(not v.on and not v.visible, what + ": Esc closes it")
	# (a game that runs goes on at once: it is stopped by hand before the comparison)
	if a.speed != "paused":
		_check(Growth.speed == a.speed, what + ": it goes on at its speed")
		_check(Coin.clock - clock < 0.6 * GameClock.times(a.speed), "%s: and from where it was: %s, now %s" % [what, clock, Coin.clock])
		return
	await _frames(1)
	await _chart_rests()
	var d := _differs(a, _all_now())
	_check(d.is_empty(), "%s: not as it was: %d: %s" % [what, d.size(), "\n   ".join(PackedStringArray(d.slice(0, 12)))])


## The old sea chart comes and goes over some moments.
func _chart_rests() -> void:
	var c = m.get_node_or_null("SeaChart")
	var t0 := Time.get_ticks_msec()
	while c != null and c.share != (1.0 if c.is_on else 0.0) and Time.get_ticks_msec() - t0 < 60000 or Time.get_ticks_msec() - t0 < 100:
		await m.get_tree().process_frame


func _back() -> void:
	_check(v.button != null and v.button.is_visible_in_tree(), "the button stands beside the date")
	f.set_speed("paused")
	await _once("nothing in the hand", true)
	await _once("the key", false)
	f.set_speed("fast")
	await _once("five times as fast", true, 2)
	f.set_speed("slow")
	await _once("the usual speed", false, 2)
	_check(f._speed_was == "slow" or f._speed_was == "fast", "what the space bar goes back to")


func _marks_on() -> void:
	f.set_speed("paused")
	# rings, signs and icons on, and marks over the houses that are ready
	Upgrades.show_marks = true
	MapLayers.on["resources"] = true
	MapLayers.on["springs"] = true
	MapLayers.version += 1
	await _frames(40)


func _back2() -> void:
	await _marks_on()
	# a lane half drawn
	f.set_tool("draw")
	await _frames(30)
	await play._in_click(Vector2(820, 420))
	await play._in_click(Vector2(900, 430))
	await _frames(4)
	_check(f.drawing.size() > 0, "a lane is begun")
	await _once("a lane half drawn", false)
	_check(f.drawing.size() > 0, ".. and is still in the hand")
	f.cancel_path()
	# the Build tool with a building in the hand, the terrace tool with its height lines and what grows where
	f.place_kind = "store_house"
	f.set_tool("place")
	await play._in_move(Vector2(800, 450))
	await _once("a storehouse in the hand", true)
	f.set_tool("terrace")
	await play._in_move(Vector2(780, 380))
	await _frames(60)
	await _once("the terrace tool", false)
	f.set_tool("select")


func _back3() -> void:
	await _marks_on()
	# a good on the map, with its lines, pictures and lit-up buildings
	for g in ["fish", "wine"]:
		Track.toggle(g)
		await _frames(80)
		await _once("%s on the map" % g, false)
	Track.stop()


## Far out: the round icons, and where the old sea chart lies over the picture.
func _back5() -> void:
	m.get_tree().process_frame.connect(func() -> void: m.get_viewport().disable_3d = true)      # (the chart switches the town's own picture off and on by itself; here nobody looks at it)
	await _marks_on()
	var was := [m.cam.dist]
	m.cam._take_over()
	m.cam.dist = m.cam.dist_max
	m.cam._apply()
	await _frames(80)
	print("PHOTO: the sea chart lies there: %s" % m.get_node("SeaChart").visible)
	await _once("far out", true)
	m.cam.dist = was[0]
	m.cam._apply()
	await _frames(60)


func _back4() -> void:
	await _marks_on()
	# a card open, the Menu open, the book open
	for hid in f.plots.houses.slice(0, 40):
		if hid.kind != "annex" and Play.homes.has(f.house_id(hid)):
			f.jump_to.call(hid.m)
			break
	await _frames(40)
	await play._in_click(Vector2(800, 450))
	await _frames(20)
	print("PHOTO: a card is open: %s" % (f.picker != null and f.picker.visible))
	await _once("a card open", false)
	f.close_picker()
	f.game_ui.menu.visible = true
	await _once("the Menu open", false)
	f.game_ui.menu.visible = false
	f.game_ui.book.open()
	await _frames(10)
	await _once("the book open", false)
	f.game_ui.book.close()
	# the light held by the light sliders
	var ls = m.get_node_or_null("LightSliders")
	if ls != null:
		ls.open()
		ls._hold("late")
		await _once("the light held at late", false)
		_check(ls.panel.visible and not ls._held.is_empty(), ".. it is still held")
		ls.close()
	# not over a question
	AskBox.open(f.game_ui, "?", "?", [{"words": "a"}, {"words": "b"}], func(_i): pass)
	await _key(KEY_F3)
	_check(not v.on, "not over a question")
	for b in v._all(CanvasLayer):
		if b is AskBox:
			b.queue_free()
	await _frames(3)


# ---------------------------------------------------------------- the picture

func _done() -> bool:
	var t0 := Time.get_ticks_msec()
	while v.eye.busy and Time.get_ticks_msec() - t0 < 600000:
		await m.get_tree().process_frame
	return not v.eye.busy


func _files() -> PackedStringArray:
	return DirAccess.get_files_at(ProjectSettings.globalize_path(Photo.DIR)) if DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(Photo.DIR)) else PackedStringArray()


func _shoot() -> void:
	f.set_speed("paused")
	await _frames(20)
	var a := _all_now()
	var had := _files().size()
	await _key(KEY_F3)
	_check(v._book.disabled, "the book waits for a picture")
	await play._in_click(_mid(v._save))
	_check(await _done(), "it is taken")
	await _frames(3)
	_check(_files().size() == had + 1 and _files().has(v._path.get_file()), "one picture more: %s" % v._path.get_file())
	_check(v._said.visible and v._path.get_file() in v._said.text, "it says what it is called")
	print("PHOTO: taken as %s, %s, %d kB" % [v.eye.how, v.eye.image.get_size() if v.eye.image != null else null, FileAccess.get_file_as_bytes(v._path).size() / 1024 if v._path != "" else 0])
	var first: String = v._path
	var sum := FileAccess.get_md5(first)
	await _key(KEY_ENTER)
	await _done()
	await _frames(3)
	_check(v._path != first and _files().size() == had + 2 and FileAccess.get_md5(first) == sum, "the next one has a name of its own")
	var tid := Photo.town_near(v._shot_at)
	var E := TownBook.entries(tid).size()
	_check(TownBook.books.has(tid) and not v._book.disabled, "it may go in the book")
	await play._in_click(_mid(v._book))
	await _frames(3)
	_check(TownBook.entries(tid).size() == E + 1 and v._booked and v._book.disabled, "it is in the book, once")
	await _key(KEY_ESCAPE)
	await _frames(1)
	a.erase("book")
	var d := _differs(a, _all_now())
	_check(d.is_empty(), "after two pictures everything is as it was: %s" % "\n   ".join(PackedStringArray(d.slice(0, 12))))
	f.game_ui.book.open()
	f.game_ui.book.show_year(tid, 0)
	await _frames(6)
	var on_page: Array = f.game_ui.book._list.find_children("Photo*", "TextureRect", true, false)
	_check(on_page.size() >= 1 and on_page[-1].size.y > 100.0, "it is on the book's page")
	# Esc while a picture is being saved
	f.game_ui.book.close()
	await _key(KEY_F3)
	await _key(KEY_ENTER)
	await _key(KEY_ESCAPE)
	await _done()
	await _frames(4)
	_check(not v.on and f.game_ui.visible, "Esc while it is saved: it closes afterwards")
	# saved and loaded: the line is there
	_check(SaveGame.save(f, "photo_test"), "the town is saved")
	var S := FileAccess.get_file_as_string("user://saves/photo_test.save")
	_check("\"photo\": \"photo " in S or "&\"photo\": \"photo " in S, "and the picture's name with it")


func _view() -> void:
	var a := QA.arg("view").split_floats(",")
	if a.size() < 5:
		var at: Vector2 = Towns.book(Towns.active).at
		a = PackedFloat64Array([at.x, at.y, 30.0, -20.0, 110.0])
	if a.size() >= 5:
		m.cam.set_view({"target": Vector3(a[0], PlotField.height(a[0], a[1]), a[1]), "yaw": a[2], "pitch": a[3], "dist": a[4], "fov": 45.0})


func _grab(name: String) -> Image:
	m.get_viewport().disable_3d = false
	var im: Image = await QA.snap(m, "%s/%s.jpg" % [QA.arg("out"), name])
	m.get_viewport().disable_3d = true                          # (quick, until the next one)
	print("PHOTO: %s, %d s" % [name, Time.get_ticks_msec() / 1000])
	return im


func _show() -> void:
	DirAccess.make_dir_recursive_absolute(QA.arg("out"))
	Coin.clock = clampf(NewTime.real_at(float(QA.arg("hour", "14.5"))), 0.0, float(Coin.cfg.rent.every_seconds) - 0.5)
	f.set_speed("paused")
	Upgrades.show_marks = true
	MapLayers.on["resources"] = true
	MapLayers.on["springs"] = true
	MapLayers.version += 1
	_view()
	f.set_tool("place")
	await _frames(30)
	var a := await _grab("1-before")
	await _key(KEY_F3)
	await play._in_move(_mid(v._clock))
	await _grab("2-open")
	for h in QA.arg("hours", "18.1").split(","):
		v.bar.value = float(h)
		await _frames(4)
		v.strip.visible = false
		var plain := await _grab("plain-" + h)
		v.strip.visible = true
		await play._in_move(_mid(v._clock))
		await _grab("3-hour-" + h)
		var t0 := Time.get_ticks_msec()
		v.save()
		await _done()
		var small: Image = v.eye.image.duplicate()
		small.resize(plain.get_width(), plain.get_height(), Image.INTERPOLATE_LANCZOS)
		print("PHOTO: the screen and the saved one: %s, %d ms" % [preload("res://tests/qa/town_window.gd")._far_apart(plain, small), Time.get_ticks_msec() - t0])
		await play._in_move(_mid(v._clock))
		DirAccess.copy_absolute(v._path, "%s/saved-%s.jpg" % [QA.arg("out"), h])
		print("PHOTO: %s, %s" % [v.eye.how, v.eye.image.get_size()])
	await _grab("4-saved")
	if QA.has("book"):
		v.to_book()
	await _key(KEY_ESCAPE)
	var b := await _grab("5-after")
	print("PHOTO: before and after: %s" % [preload("res://tests/qa/town_window.gd")._far_apart(a, b)])
	if QA.has("book"):
		f.set_tool("select")
		f.game_ui.book.open()
		await _grab("6-book")


## The large picture beside the one on the screen, at the screen's size: is it the same picture?
func _same() -> void:
	DirAccess.make_dir_recursive_absolute(QA.arg("out"))
	f.set_speed("paused")
	_view()
	await _key(KEY_F3)
	for h in QA.arg("hours", "14.5").split(","):
		v.bar.value = float(h)
		await _frames(14)
		v.strip.visible = false
		var a := await _grab("screen-" + h)
		v.strip.visible = true
		v.save()
		await _done()
		var b: Image = v.eye.image.duplicate()
		b.resize(a.get_width(), a.get_height(), Image.INTERPOLATE_LANCZOS)
		b.save_jpg("%s/large-%s.jpg" % [QA.arg("out"), h], 0.92)
		DirAccess.copy_absolute(v._path, "%s/full-%s.jpg" % [QA.arg("out"), h])
		print("PHOTO: %d s, %s at %s: screen and large: %s" % [Time.get_ticks_msec() / 1000, v.eye.how, h, preload("res://tests/qa/town_window.gd")._far_apart(a, b)])
	await _key(KEY_ESCAPE)


func _left() -> void:
	await _key(KEY_F3)
	var seen := {}
	var todo: Array = [m]
	while not todo.is_empty():
		var x: Node = todo.pop_back()
		todo.append_array(x.get_children())
		if x is GeometryInstance3D and x.is_visible_in_tree() and x.layers != 0:
			var M: Array = [x.material_override]
			var mesh: Mesh = x.mesh if x is MeshInstance3D else x.multimesh.mesh if x is MultiMeshInstance3D and x.multimesh != null else null
			if mesh != null:
				for i in mesh.get_surface_count():
					M.append(mesh.surface_get_material(i))
			for q in M:
				if q is BaseMaterial3D and (q.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED or q.no_depth_test):
					seen["%s / %s" % [str(x.get_parent().name).rstrip("0123456789"), str(x.name).rstrip("0123456789")]] = int(seen.get("%s / %s" % [str(x.get_parent().name).rstrip("0123456789"), str(x.name).rstrip("0123456789")], 0)) + 1
	for k in seen:
		print("PHOTO left: %s x%d" % [k, seen[k]])
	await _key(KEY_ESCAPE)
