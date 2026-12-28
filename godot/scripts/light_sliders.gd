class_name LightSliders
extends CanvasLayer
## LOOK1 (28 Dec 2026): the panel with the six light sliders. It opens from Test tools (Look) and lies at the side, so that he sees his town while he
## moves them. Each works at once. F2: the old light or his, with the panel closed too. "Keep this": two pictures and his numbers, packed like a fault
## report (fault_report.gd). What the sliders do: light_set.gd; numbers and words: data/light.json.
## The sliders are for noon. If he moves one at another hour, the sun is held at noon until the panel closes; the game's clock is not touched.

var main: Node3D
var panel: PanelContainer
var test_btn: Button
var rows := {}                             # slider -> {"bar": HSlider, "n": Button}
var _look: Button
var _noon: Button
var _keep: Button
var _new := false                          # something moved: the light is set once a picture, however often the mouse says so
var _held := {}                            # the sun as it was before it was held at noon
var _busy := false                         # the two pictures are being taken


static func start(m: Node3D, f: PlotField) -> void:
	LightSet.ready()
	if f == null or f.game_ui == null:
		return
	var s := LightSliders.new()
	s.name = "LightSliders"
	s.layer = 3                                                # over the game's bars, under the questions
	s.main = m
	m.add_child(s)
	s._into_test_tools.call_deferred()


func _exit_tree() -> void:
	if not _held.is_empty() and is_instance_valid(main):
		main.sun_follows = _held.follows


func _into_test_tools() -> void:
	var u: GameUI = main.field.game_ui
	if u.test_tabs == null or not is_inside_tree():
		return
	var W: Dictionary = LightSet.cfg.words
	test_btn = Button.new()
	test_btn.name = "LightSlidersButton"
	test_btn.text = " %s " % W.button
	test_btn.tooltip_text = "%s (%s)" % [W.button_tip, LightSet.cfg.key]
	test_btn.focus_mode = Control.FOCUS_NONE
	test_btn.pressed.connect(func() -> void:
		u.set_test(false)                                       # that window lies over the middle of the town
		open())
	var page := u.test_tabs.get_node("Look").get_child(0)
	page.add_child(test_btn)
	page.move_child(test_btn, 0)


# ---------------------------------------------------------------- the panel

func open() -> void:
	if panel == null:
		_build()
	panel.visible = true
	_show()


func close() -> void:
	if panel != null and not _busy:
		panel.visible = false
		_let_go()
		LightSet.write()


func _build() -> void:
	var C: Dictionary = LightSet.cfg
	var W: Dictionary = C.words
	panel = PanelContainer.new()
	panel.name = "Panel"
	panel.add_theme_stylebox_override("panel", GameUI.panel_style(true))
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.anchor_top = 1.0                                     # at the left, over the bottom: free of the goal card, the tools and the small map
	panel.anchor_bottom = 1.0
	panel.offset_left = 12
	panel.offset_top = -100
	panel.offset_bottom = -100
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	panel.add_child(v)
	var top := HBoxContainer.new()
	v.add_child(top)
	var title := GameUI.style_label(Label.new(), "heading")
	title.text = str(W.title)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)
	_noon = _button(top, "Noon", "☀ 12:00", str(W.noon_tip), func() -> void:
		if _held.is_empty():
			_hold()
		else:
			_let_go()
		_show())
	_button(top, "Back", "↺", str(W.back), func() -> void:
		LightSet.at = LightSet.own()
		_done())
	_button(top, "Close", "×", str(W.close_tip), close)
	for k in C.order:
		_row(v, k)
	var low := HBoxContainer.new()
	low.add_theme_constant_override("separation", 8)
	v.add_child(low)
	_look = _button(low, "OldNew", "", str(W.look_tip), swap)
	_look.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_keep = _button(low, "Keep", str(W.keep), str(W.keep_tip), keep)
	_keep.size_flags_horizontal = Control.SIZE_EXPAND_FILL


func _button(to: Control, name_: String, text: String, tip: String, does: Callable) -> Button:
	var b := GameUI.style_button(Button.new())
	b.name = name_
	b.text = text
	b.tooltip_text = tip
	b.pressed.connect(does)
	to.add_child(b)
	return b


func _row(to: Control, k: String) -> void:
	var S: Dictionary = LightSet.cfg.sliders[k]
	var row := HBoxContainer.new()
	row.name = "Row_" + k
	row.tooltip_text = str(S.tip)
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	row.add_theme_constant_override("separation", 8)
	to.add_child(row)
	var pic := Control.new()
	pic.custom_minimum_size = Vector2(22, 22)
	pic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pic.draw.connect(_picture.bind(pic, k))
	row.add_child(pic)
	var word := GameUI.style_label(Label.new())
	word.text = str(S.word)
	word.custom_minimum_size.x = 84
	row.add_child(word)
	var bar := HSlider.new()
	bar.name = "Bar"
	bar.min_value = -100
	bar.max_value = 100
	bar.step = 1
	bar.value = LightSet.at[k]
	bar.scrollable = false                                     # (the wheel is the camera's)
	bar.focus_mode = Control.FOCUS_NONE
	bar.tooltip_text = str(S.tip)
	bar.custom_minimum_size = Vector2(float(LightSet.cfg.width), 24)
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.add_theme_stylebox_override("slider", _track(S.track))
	for part in ["grabber_area", "grabber_area_highlight"]:
		bar.add_theme_stylebox_override(part, StyleBoxEmpty.new())
	bar.draw.connect(func() -> void:                          # a small mark where it stands as delivered
		var x := lerpf(8.0, bar.size.x - 8.0, (float(LightSet.cfg.own[k]) + 100.0) / 200.0)
		bar.draw_line(Vector2(x, 0), Vector2(x, 5), GameUI.col("quiet"), 2.0))
	bar.value_changed.connect(_moved.bind(k))
	bar.drag_ended.connect(func(_c: bool) -> void: LightSet.write())
	row.add_child(bar)
	var n := _button(row, "Number", "", str(LightSet.cfg.words.one_back), func() -> void:
		LightSet.put(k, float(LightSet.cfg.own[k]))
		_done())
	n.custom_minimum_size.x = 56
	rows[k] = {"bar": bar, "n": n}


func _track(colours: Array) -> StyleBoxTexture:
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
	t.width = 128
	t.height = 4
	var sb := StyleBoxTexture.new()
	sb.texture = t
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	return sb


## The small picture before each slider.
func _picture(on: Control, k: String) -> void:
	var m := Vector2(11, 11)
	var gold := Color("ffd873")
	match k:
		"sun", "warm":
			on.draw_circle(m, 5.0, gold if k == "sun" else Color("ff8f35"))
			for i in 8:
				var d := Vector2.from_angle(TAU * i / 8.0)
				on.draw_line(m + d * 7.0, m + d * 10.0, gold if k == "sun" or i % 2 == 0 else Color("a9c8ff"), 2.0)
		"shade", "blue":
			on.draw_circle(m, 9.0, Color("e8e0cf"))
			var half := PackedVector2Array()
			for i in 13:
				half.append(m + Vector2.from_angle(-PI / 2.0 + PI * i / 12.0) * 9.0)
			on.draw_colored_polygon(half, Color("14120f") if k == "shade" else Color("3f6fd0"))
		"colour":
			for i in 3:
				on.draw_circle(m + Vector2.from_angle(-PI / 2.0 + TAU * i / 3.0) * 4.5, 5.0, [Color("d94a33"), Color("e8b01e"), Color("3f9a4a")][i])
		"haze":
			for i in 3:
				var line := PackedVector2Array()
				for x in range(1, 22, 2):
					line.append(Vector2(x, 5.0 + i * 6.0 + sin(x * 0.6) * 1.6))
				on.draw_polyline(line, Color("c9d8e2"), 2.0, true)


# ---------------------------------------------------------------- what he does

func _moved(v: float, k: String) -> void:
	if LightSet.at[k] == v:
		return
	LightSet.at[k] = v
	LightSet.old = false                                       # he moves it, so he sees it
	_hold_if_low()
	_new = true


func _done() -> void:
	LightSet.old = false
	LightSet.write()
	_new = true


## Old or new.
func swap() -> void:
	if _busy or not LightSet.moved():
		return
	LightSet.old = not LightSet.old
	LightSet.write()
	_new = true


func _input(e: InputEvent) -> void:
	if e is InputEventKey and not FaultReport.asking and OS.get_keycode_string(e.keycode) == str(LightSet.cfg.key):
		if e.pressed and not e.echo:
			swap()
		get_viewport().set_input_as_handled()


## At another hour than about noon the sliders do little or nothing: then the sun is held at noon.
func _hold_if_low() -> void:
	if _held.is_empty() and LightSet.share(sin((float(main.time_h) - 6.0) / 12.0 * PI)) < 1.0:
		_hold()


func _hold() -> void:
	_held = {"follows": main.sun_follows, "at": main.time_h}
	main.sun_follows = false
	main._set_time(float(LightSet.cfg.noon))


func _let_go() -> void:
	if _held.is_empty():
		return
	main.sun_follows = _held.follows                           # (true: main.gd puts the sun where the clock says, in its next frame)
	if not _held.follows:
		main._set_time(float(_held.at))
	_held = {}


func _process(_d: float) -> void:
	if _new and not _busy:
		_new = false
		main._apply_time()
		_show()


## The panel says what is.
func _show() -> void:
	if panel == null:
		return
	var W: Dictionary = LightSet.cfg.words
	for k in rows:
		(rows[k].bar as HSlider).set_value_no_signal(LightSet.at[k])
		var off: bool = LightSet.at[k] != float(LightSet.cfg.own[k])
		(rows[k].n as Button).text = "%+d" % roundi(LightSet.at[k]) if LightSet.at[k] != 0.0 else "0"
		(rows[k].n as Button).disabled = not off
		((rows[k].bar as HSlider).get_parent() as Control).modulate.a = 0.5 if LightSet.old else 1.0
	var seen_old := LightSet.old or not LightSet.moved()
	_look.text = str(W.old if seen_old else W.new) % str(LightSet.cfg.key)
	_look.disabled = not LightSet.moved()
	_keep.disabled = not LightSet.moved()
	GameUI.style_button(_look, not seen_old)
	GameUI.style_button(_noon, not _held.is_empty())


## "Keep this": one picture in his light and one in the old, from the same spot, without this panel; then the report. The game goes on meanwhile.
func keep() -> void:
	if _busy:
		return
	_busy = true
	panel.visible = false
	_hold_if_low()
	var was := LightSet.old
	var shots := []
	for o in [false, true]:
		LightSet.old = o
		main._apply_time()
		for i in 3:
			await get_tree().process_frame
		if DisplayServer.get_name() != "headless":
			await RenderingServer.frame_post_draw
			shots.append(get_viewport().get_texture().get_image())
		else:
			shots.append(null)
	LightSet.old = false
	LightSet.write()
	(main.get_node("FaultReport") as FaultReport).keep_light(shots[0], shots[1])
	LightSet.old = was
	_busy = false
	panel.visible = true
	_new = true
