class_name PhotoView
extends CanvasLayer
## PHOTO1 (30 Dec 2026, Adam: "a camera button"): one click or key, and only the town is left: every panel, badge, ring, line and outline and the word "Paused" are put away. The game stands still, a slider moves the sun
## and nothing else, one click saves a large picture (photo_eye.gd), another puts it in the town's book. Esc: everything as it was, the hour, the speed and the camera too.
##
## Nothing is closed, let go of or changed to do this: whole layers of the screen are made unseen, signs in the town are taken off every camera's layers, the tool stays in the hand with whatever was begun. What was
## changed is written down in _was and _signs when it opens, and put back from there. Numbers and words: data/photo.json.

const Eye := preload("res://scripts/photo_eye.gd")
## The field's own marks on the ground, by the names they have there.
const FIELD_MARKS := ["preview_mi", "empty_mi", "springs_mi", "reach_mi", "plots_mi", "courses_mi", "edit_mi", "zd_fill_mi", "zd_line_mi"]
const CAMERA_KEYS := [KEY_TAB, KEY_M, KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8, KEY_9]

var m                                       # main.gd
var f                                       # the field
var eye
var on := false
var button: Button                          # beside the date
var strip: PanelContainer
var bar: HSlider
var _clock: Label
var _said: Button
var _save: Button
var _book: Button
var _was := {}                              # how everything was when it was opened
var _signs := []                            # [node, its layers, its material_overlay]
var _layers := []                           # [layer of the screen, was it seen?]
var _hour := -1.0                           # the slider was moved: this hour is due with the next picture
var _rest := 0.0
var _drag := false
var _leave := false
var _shot_at := Vector2.ZERO                # what the last picture looks at
var _booked := false
var _path := ""                             # the last picture's file


static func start(main, field) -> void:
	Photo.ready()
	if not bool(Photo.cfg.on) or field == null or field.game_ui == null:
		return
	var v := PhotoView.new()
	v.m = main
	v.f = field
	v.name = "PhotoView"
	v.layer = 70                                                # (over every panel, under the fault report)
	v.visible = false
	v.process_priority = 1000                                   # (after whoever shows or lights something)
	main.add_child(v)
	v.eye = Eye.new()
	v.add_child(v.eye)
	v.eye.done.connect(v._saved)
	v._put_button()
	v.set_process(false)


func _exit_tree() -> void:
	if on:                                                      # (the scene goes while it is open: what outlives a scene is put back)
		on = false
		Growth.speed = _was.speed


# ---------------------------------------------------------------- the button beside the date

func _put_button() -> void:
	var u: GameUI = f.game_ui
	if u.clock_plate == null:
		return
	var row := u.clock_plate.get_child(0)
	button = GameUI.style_button(Button.new())
	button.name = "PhotoButton"
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(38, 0)
	button.size_flags_vertical = Control.SIZE_FILL
	button.tooltip_text = str(Photo.W().tip).format({"key": Photo.cfg.key})
	button.pressed.connect(open)
	button.draw.connect(func() -> void: draw_camera(button, button.size * 0.5, GameUI.col("text")))
	row.add_child(button)
	if u.book != null and u.book.button != null and u.book.button.get_parent() == row:
		row.move_child(button, u.book.button.get_index() + 1)


## A camera in lines, as the other small pictures of the bar are drawn.
static func draw_camera(c: Control, mid: Vector2, col: Color) -> void:
	var o := mid + Vector2(0, 1)
	c.draw_polyline(PackedVector2Array([o + Vector2(-10, -5), o + Vector2(-5, -5), o + Vector2(-3, -8), o + Vector2(3, -8), o + Vector2(5, -5), o + Vector2(10, -5), o + Vector2(10, 7), o + Vector2(-10, 7), o + Vector2(-10, -5)]), col, 1.5, true)
	c.draw_arc(o + Vector2(0, 1), 3.8, 0.0, TAU, 24, col, 1.5, true)
	c.draw_circle(o + Vector2(7.4, -2.4), 0.9, col, true, -1.0, true)


# ---------------------------------------------------------------- open and shut

## Not while a question waits for its answer, a fault report is written, a town is being opened, or the window of the town is being chosen.
func may() -> bool:
	if on or FaultReport.asking or not SaveGame.pending.is_empty() or f.game_ui.hidden or not f.game_ui.visible:
		return false
	var w = m.get_node_or_null("TownWindow")
	if w != null and (w.choosing or w._album != null and w._album.visible):
		return false
	var l = m.get_node_or_null("LightSliders")
	if l != null and l._busy:
		return false
	return not _all(CanvasLayer).any(func(n) -> bool: return n is AskBox)


func open() -> void:
	if not may():
		return
	on = true
	LastActs.did("the camera")
	var w = m.get_node_or_null("TownWindow")
	if w != null and w.eye != null and w.eye.state in ["ready", "take"]:      # (the town's window is taking its picture just now: it takes it later, in its own light)
		w.eye.forget()
	var c = f.cam
	_was = {"speed": Growth.speed, "follows": m.sun_follows, "plays": m.time_playing, "hour": m.time_h, "hidden": f.game_ui.hidden,
		"cam": CAMERA.map(func(k): return c.get(k)), "stand": c.global_transform, "led": c.led, "goes": f.one_day != null and f.one_day.is_processing(), "ui": f.game_ui.is_processing()}
	f.game_ui.set_process(false)                                # (a message that is running out waits too)
	# it stands still. (The speed itself, and not the button: what the space bar goes back to stays as it was.)
	Growth.speed = "paused"
	m.sun_follows = false
	m.time_playing = false
	if c.led != null:                                           # it was going with somebody: they wait
		c.led = null
		f.one_day.set_process(false)
	var chart = m.get_node_or_null("SeaChart")
	if chart != null:                                           # no old sea chart far out: this is about the town
		_was["chart"] = chart.switched
		chart.switched = false
	_put_away()
	if strip == null:
		_build()
	bar.set_value_no_signal(m.time_h)
	_hour = -1.0
	_rest = 0.0
	_drag = false
	_path = ""
	_booked = false
	_say("", false)
	_show()
	strip.modulate.a = 1.0
	visible = true
	set_process(true)


func close() -> void:
	if not on:
		return
	if eye.busy:                                                # (as soon as the picture is saved)
		_leave = true
		return
	_leave = false
	on = false
	visible = false
	set_process(false)
	_bring_back()
	var c = f.cam
	for i in CAMERA.size():
		c.set(CAMERA[i], _was.cam[i])
	c.global_transform = _was.stand
	if _was.led != null and is_instance_valid(_was.led):
		c.led = _was.led
		f.one_day.set_process(_was.goes)
	var chart = m.get_node_or_null("SeaChart")
	if chart != null and _was.has("chart"):
		chart.switched = _was.chart
	m.time_playing = _was.plays
	m.sun_follows = _was.follows
	if m.time_h != _was.hour:
		m._set_time(_was.hour)
	Growth.speed = _was.speed
	f.game_ui.set_process(_was.ui)
	f.game_ui.speed_show()
	_was = {}


const CAMERA: Array[StringName] = [&"target", &"yaw", &"pitch", &"dist", &"fov", &"cur_target", &"cur_yaw", &"cur_pitch", &"cur_dist", &"_preset_view", &"isle_now"]


# ---------------------------------------------------------------- what is put away

func _all(kind) -> Array:
	var out := []
	var todo: Array = [m]
	while not todo.is_empty():
		var n: Node = todo.pop_back()
		if is_instance_of(n, kind):
			out.append(n)
		todo.append_array(n.get_children())
	return out


func _put_away() -> void:
	# the screen: each layer as a whole, so that nothing on it is opened or closed
	_layers = []
	f.game_ui.hidden = true                                     # (or it shows itself again twice a second)
	for l: CanvasLayer in _all(CanvasLayer):
		if l != self and not (l is FaultReport) and not (l is SeaChartView):
			_layers.append([l, l.visible])
			l.visible = false
	# the town: all signs that shine through walls, and the marks on the ground
	_signs = []
	var todo: Array = [m]
	while not todo.is_empty():
		var n: Node = todo.pop_back()
		if n is GeometryInstance3D and (_is_sign(n) or n.material_overlay != null):
			_unseen(n)
		todo.append_array(n.get_children())
	var marks: Array = FIELD_MARKS.map(func(k: String): return f.get(k))
	if f.live_view != null:
		marks.append(f.live_view._marks)
	for n in marks:
		if n != null:
			_unseen(n)
	for root in [f.track_view, f._decor.view.ghost if f._decor != null and f._decor.view != null else null]:     # a good on the map; the decoration in the hand
		if root != null:
			for n in [root] + root.find_children("*", "GeometryInstance3D", true, false):
				if n is GeometryInstance3D:
					_unseen(n)
	if not get_tree().node_added.is_connected(_new_one):
		get_tree().node_added.connect(_new_one)
	_washes(false)


static func _is_sign(n: Node) -> bool:
	return (n is Label3D or n is SpriteBase3D) and n.no_depth_test or n is GeometryInstance3D and n.has_meta(&"layer") and n.get_parent() != null and str(n.get_parent().name) == "IslandMarks"


func _unseen(n: GeometryInstance3D) -> void:
	if n.layers == 0:
		return
	var sign_ := _is_sign(n) or n.material_overlay == null
	_signs.append([n, n.layers, n.material_overlay])
	n.material_overlay = null                                   # (a building that is lit up for a good on the map stays, its glow goes)
	if sign_:
		n.layers = 0


## Made while it is open (a sign that comes with the camera's height, say).
func _new_one(n: Node) -> void:
	if n is Label3D or n is SpriteBase3D:
		(func() -> void:
			if on and is_instance_valid(n) and n.is_inside_tree() and _is_sign(n):
				_unseen(n)).call_deferred()


## What the ground itself shows: where a crop grows, and a terrace's height lines.
func _washes(back: bool) -> void:
	var fert = f.fertility_view
	if fert != null and fert._mat != null and fert._on > 0.0:
		fert._mat.set_shader_parameter("soil_on", fert._on if back else 0.0)
	var ter = f.terrace_view
	if ter != null and ter._lines_now > 0.0 and not ter.mats.is_empty():
		(ter.mats[0] as ShaderMaterial).set_shader_parameter("lines_on", ter._lines_now if back else 0.0)


func _bring_back() -> void:
	if get_tree().node_added.is_connected(_new_one):
		get_tree().node_added.disconnect(_new_one)
	_signs.reverse()                                            # (a thing may be there twice: its overlay went first, then the thing itself)
	for s in _signs:
		if is_instance_valid(s[0]):
			s[0].layers = s[1]
			s[0].material_overlay = s[2]
	_signs = []
	_washes(true)
	for l in _layers:
		if is_instance_valid(l[0]):
			l[0].visible = l[1]
	_layers = []
	f.game_ui.hidden = _was.hidden


func _process(d: float) -> void:
	for l in _layers:                                           # (some show themselves again)
		if is_instance_valid(l[0]) and l[0].visible:
			l[0].visible = false
	_washes(false)
	if _hour >= 0.0 and not eye.busy:
		m._set_time(minf(_hour, 23.999))
		_hour = -1.0
		_show()
	_rest = 0.0 if _drag or eye.busy or _over_strip() else _rest + d
	var to := 0.0 if _rest > float(Photo.cfg.rest_s) else 1.0
	strip.modulate.a = move_toward(strip.modulate.a, to, d / (float(Photo.cfg.fade_s) if to == 0.0 else 0.12))


func _over_strip() -> bool:
	return strip.get_global_rect().has_point(strip.get_global_mouse_position())


# ---------------------------------------------------------------- mouse and keys

func _input(e: InputEvent) -> void:
	if e is InputEventKey:
		var mine: bool = OS.get_keycode_string(e.keycode) == str(Photo.cfg.key)
		if not on:
			if mine and may():
				if e.pressed and not e.echo:
					open()
				get_viewport().set_input_as_handled()
			return
		if FaultReport.asking:
			return
		get_viewport().set_input_as_handled()                   # (no key does anything to the town. W, A, S, D, Q, E, R, F: the camera asks for them itself)
		if not e.pressed or e.echo:
			return
		if mine or e.keycode == KEY_ESCAPE:
			close()
		elif e.keycode in [KEY_ENTER, KEY_KP_ENTER]:
			save()
		elif e.keycode in CAMERA_KEYS and not eye.busy:
			f.cam._unhandled_input(e)
	elif on and e is InputEventMouse:
		_rest = 0.0


## The view is turned, moved and zoomed as always; a click on the town does nothing.
func _unhandled_input(e: InputEvent) -> void:
	if not on or FaultReport.asking:
		return
	if not eye.busy and not (e is InputEventKey):
		f.cam._unhandled_input(e)
	get_viewport().set_input_as_handled()


# ---------------------------------------------------------------- the picture

func save() -> void:
	if not on or eye.busy:
		return
	var at := Vector2(f.cam.cur_target.x, f.cam.cur_target.z)
	var dir := ProjectSettings.globalize_path(Photo.DIR)
	_shot_at = at
	_say(str(Photo.W().saving), false)
	f.cam.set_process(false)                                    # (from this spot)
	_save.disabled = true
	bar.editable = false
	eye.take(f.cam, "%s/%s.jpg" % [dir, Photo.next_name(Photo.town_near(at), Records.today, dir)], func() -> void: visible = false, func() -> void: visible = true)


func _saved(path: String) -> void:
	f.cam.set_process(true)
	_save.disabled = false
	bar.editable = true
	_rest = 0.0
	if path == "":
		_say(str(Photo.W().failed), false)
	else:
		_path = path
		_booked = false
		_say(str(Photo.W().saved).format({"file": path.get_file()}), true)
	_show()
	if _leave:
		close()


## The last picture, smaller, in the book of the town it looks at.
func to_book() -> void:
	var tid := Photo.town_near(_shot_at)
	if _path == "" or _booked or eye.image == null or not TownBook.books.has(tid):
		return
	var im: Image = eye.image.duplicate()
	var wide := mini(int(Photo.cfg.book_wide), im.get_width())
	im.resize(wide, maxi(1, roundi(float(wide) * im.get_height() / im.get_width())), Image.INTERPOLATE_LANCZOS)
	var file := Photo.Art.keep(im.save_jpg_to_buffer(float(Photo.cfg.book_good)), ProjectSettings.globalize_path(Photo.BOOK), ".jpg", "photo ")
	if Photo.to_book(tid, Records.today, file, _shot_at):
		_booked = true
		var nm := str(Towns.book(tid).name)
		_say(str(Photo.W().in_book).format({"town": nm if nm != "" else str(TownBook.cfg.words.no_name)}), false)
	else:
		_say(str(Photo.W().failed), false)
	_show()


func folder() -> void:
	var dir := ProjectSettings.globalize_path(Photo.DIR)
	DirAccess.make_dir_recursive_absolute(dir)
	if _path != "" and FileAccess.file_exists(_path):
		OS.shell_show_in_file_manager(_path)
	else:
		OS.shell_open(dir)


# ---------------------------------------------------------------- the strip

func _say(words: String, link: bool) -> void:
	_said.text = words
	_said.visible = words != ""
	_said.disabled = not link
	_said.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if link else Control.CURSOR_ARROW
	_place.call_deferred()


func _show() -> void:
	var h := float(m.time_h)
	_clock.text = "%02d:%02d" % [int(h) % 24, int(fposmod(h, 1.0) * 60.0)]
	var tid := Photo.town_near(_shot_at)
	var there: bool = TownBook.on() and TownBook.books.has(tid)
	_book.visible = TownBook.on()
	_book.disabled = _path == "" or _booked or not there
	_book.tooltip_text = str(Photo.W()["book_done" if _booked else "book_first" if _path == "" else "book" if there else "book_none"])
	_book.queue_redraw()


func _icon(to: Control, name_: String, tip: String, does: Callable, draws: Callable) -> Button:
	var b := GameUI.style_button(Button.new())
	b.name = name_
	b.tooltip_text = tip
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(40, 34)
	b.pressed.connect(does)
	b.draw.connect(func() -> void: draws.call(b, b.size * 0.5, GameUI.col("text", 0.35 if b.disabled else 1.0)))
	to.add_child(b)
	return b


func _build() -> void:
	var W := Photo.W()
	strip = PanelContainer.new()
	strip.name = "Strip"
	strip.add_theme_stylebox_override("panel", GameUI.panel_style(true))
	strip.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(strip)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	strip.add_child(v)
	_said = GameUI.style_button(Button.new())
	_said.name = "Said"
	_said.focus_mode = Control.FOCUS_NONE
	for s in ["normal", "hover", "pressed", "disabled", "focus"]:
		_said.add_theme_stylebox_override(s, StyleBoxEmpty.new())
	_said.add_theme_color_override("font_disabled_color", GameUI.col("text"))
	_said.add_theme_color_override("font_color", GameUI.col("heading"))
	_said.tooltip_text = str(W.folder)
	_said.pressed.connect(folder)
	v.add_child(_said)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	v.add_child(row)
	var sun := Control.new()
	sun.custom_minimum_size = Vector2(22, 22)
	sun.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	sun.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sun.draw.connect(func() -> void:
		var o := Vector2(11, 11)
		sun.draw_circle(o, 4.6, Color("ffd873"), true, -1.0, true)
		for i in 8:
			var d := Vector2.from_angle(TAU * i / 8.0)
			sun.draw_line(o + d * 6.8, o + d * 9.8, Color("ffd873"), 1.6, true))
	row.add_child(sun)
	bar = HSlider.new()
	bar.name = "Hour"
	bar.min_value = 0.0
	bar.max_value = 24.0
	bar.step = 0.0                                              # (no steps: the hour it opens at is not moved to the next one)
	bar.scrollable = false                                      # (the wheel is the camera's)
	bar.focus_mode = Control.FOCUS_NONE
	bar.tooltip_text = str(W.hour)
	bar.custom_minimum_size = Vector2(float(Photo.cfg.slider), 26)
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.add_theme_stylebox_override("slider", _track(Photo.cfg.track))
	for part in ["grabber_area", "grabber_area_highlight"]:
		bar.add_theme_stylebox_override(part, StyleBoxEmpty.new())
	bar.value_changed.connect(func(h: float) -> void: _hour = h)
	bar.drag_started.connect(func() -> void: _drag = true)
	bar.drag_ended.connect(func(_c: bool) -> void: _drag = false)
	row.add_child(bar)
	_clock = GameUI.style_label(Label.new(), "text")
	_clock.name = "Clock"
	_clock.custom_minimum_size.x = 50
	_clock.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_clock)
	_save = GameUI.style_button(Button.new(), true)
	_save.name = "Save"
	_save.text = str(W.save)
	_save.tooltip_text = str(W.save_tip)
	_save.focus_mode = Control.FOCUS_NONE
	for s in ["normal", "hover", "pressed", "disabled", "focus"]:
		_save.get_theme_stylebox(s).content_margin_left = 40
	_save.draw.connect(func() -> void: draw_camera(_save, Vector2(22, _save.size.y * 0.5), GameUI.col("text", 0.4 if _save.disabled else 1.0)))
	_save.pressed.connect(save)
	row.add_child(_save)
	_book = _icon(row, "Book", "", to_book, func(b: Button, o: Vector2, col: Color) -> void:
		for s in [-1.0, 1.0]:
			b.draw_polyline(PackedVector2Array([o + Vector2(0, -5), o + Vector2(s * 5, -7), o + Vector2(s * 11, -5.5), o + Vector2(s * 11, 6), o + Vector2(s * 5, 4.5), o + Vector2(0, 6.5), o + Vector2(0, -5)]), col, 1.5, true)
		if _booked:
			b.draw_polyline(PackedVector2Array([o + Vector2(2, 0), o + Vector2(6, 4), o + Vector2(14, -7)]), GameUI.col("good"), 2.4, true))
	_icon(row, "Folder", str(W.folder), folder, func(b: Button, o: Vector2, col: Color) -> void:
		b.draw_polyline(PackedVector2Array([o + Vector2(-10, 7), o + Vector2(-10, -7), o + Vector2(-3, -7), o + Vector2(-1, -4), o + Vector2(10, -4), o + Vector2(10, 7), o + Vector2(-10, 7)]), col, 1.5, true))
	_icon(row, "Back", str(W.back), close, func(b: Button, o: Vector2, col: Color) -> void:
		for s in [-1.0, 1.0]:
			b.draw_line(o + Vector2(-6, -6 * s), o + Vector2(6, 6 * s), col, 1.8, true))
	get_viewport().size_changed.connect(_place)
	_place.call_deferred()


func _place() -> void:
	if strip == null:
		return
	var s := get_viewport().get_visible_rect().size
	strip.reset_size()
	strip.position = Vector2((s.x - strip.size.x) * 0.5, s.y - strip.size.y - float(Photo.cfg.foot)).round()


static func _track(colours: Array) -> StyleBoxTexture:
	var g := Gradient.new()
	var at := PackedFloat32Array()
	var c := PackedColorArray()
	for i in colours.size():
		at.append(float(i) / (colours.size() - 1))
		c.append(Color(str(colours[i])))
	g.offsets = at
	g.colors = c
	var t := GradientTexture2D.new()
	t.gradient = g
	t.width = 256
	t.height = 6
	var sb := StyleBoxTexture.new()
	sb.texture = t
	sb.content_margin_top = 5
	sb.content_margin_bottom = 5
	return sb
