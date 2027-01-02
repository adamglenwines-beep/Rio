class_name LightSliders
extends CanvasLayer
## LOOK1 (28 Dec 2026), LOOK4 (29 Dec): the panel with the ten light sliders. It opens from Test tools (Look) and lies at the side, so that he sees his
## town while he moves them. Each works at once. Three buttons at the top: morning, noon, late afternoon, each with sliders of its own; a click holds
## the sun at that hour, another click lets it go. F2: the old light or his, with the panel closed too. "Keep this": pictures and his numbers, packed like
## a fault report (fault_report.gd). What the sliders do: light_set.gd; numbers and words: data/light.json.
## The panel shows the set of the hour it is. Where that set does not count in full, moving a slider holds the sun at its hour until the panel closes;
## the game's clock is not touched.

var main: Node3D
var panel: PanelContainer
var test_btn: Button
var before_btn: Button                     # LIGHT1: the light of before 30 December
var dusk_btn: Button                       # WINTER1: when the sun sets
var first_btn: Button                      # LIGHT3: the light of v1.559
var rows := {}                             # slider -> {"bar": HSlider, "n": Button}
var _look: Button
var hours := {}                            # set -> its button
var shown := "noon"                        # the set the sliders show
var _copy: Button
var _before := {}                          # the sets before the copy, while it can be taken back
var _keep: Button
var _new := false                          # something moved: the light is set once a picture, however often the mouse says so
var _held := {}                            # the sun as it was before it was held at noon
var _drag := false                         # he has a slider in hand: the hour may not change the set under it
var _aside := false                        # out of the way of the open Test tools
var _busy := false                         # the pictures are being taken
var _host: GraphicsPage                    # DEMO-LIGHT2: the sliders lie on the Light tab of Menu, Graphics (null: the old panel at the side)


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
	var page := u.test_tabs.get_node("Look").get_child(0)
	if u.graphics_page != null:                                # DEMO-LIGHT2 (Adam, 2 Jan 2027): the sliders move to Menu, Graphics, Light
		_into_graphics(u.graphics_page)
	else:
		_test_button(u, page, W)
	_rest_of_look(u, page, W)


## The old way in, where there is no Graphics page: a button in Test tools, Look, opens the panel at the side.
func _test_button(u: GameUI, page: Node, W: Dictionary) -> void:
	test_btn = Button.new()
	test_btn.name = "LightSlidersButton"
	test_btn.text = " %s " % W.button
	test_btn.tooltip_text = "%s (%s)" % [W.button_tip, LightSet.cfg.key]
	test_btn.focus_mode = Control.FOCUS_NONE
	test_btn.pressed.connect(func() -> void:
		u.set_test(false)                                       # that window lies over the middle of the town
		open())
	page.add_child(test_btn)
	page.move_child(test_btn, 0)


## DEMO-LIGHT2: the panel goes on the Light tab, without its own frame and Close; it counts as open while that tab is seen.
func _into_graphics(g: GraphicsPage) -> void:
	_host = g
	_build()
	remove_child(panel)
	panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	panel.grow_vertical = Control.GROW_DIRECTION_END
	g.light_box.add_child(panel)
	var x := panel.find_child("Close", true, false)
	if x != null:
		x.visible = false
	panel.visibility_changed.connect(func() -> void:
		if _busy:
			return
		if panel.is_visible_in_tree():
			_show()
		else:
			_let_go()
			LightSet.write())


func _rest_of_look(u: GameUI, page: Node, W: Dictionary) -> void:
	before_btn = Button.new()
	before_btn.name = "LightBeforeButton"
	before_btn.tooltip_text = str(W.before_tip)
	before_btn.focus_mode = Control.FOCUS_NONE
	before_btn.pressed.connect(func() -> void: _to_before(not LightSet.before))
	page.add_child(before_btn)
	page.move_child(before_btn, 0 if test_btn == null else 1)
	first_btn = Button.new()                                   # LIGHT3
	first_btn.name = "LightFirstButton"
	first_btn.tooltip_text = str(W.first_tip)
	first_btn.focus_mode = Control.FOCUS_NONE
	first_btn.pressed.connect(func() -> void: _to_before(false, not LightSet.first))
	page.add_child(first_btn)
	page.move_child(first_btn, 1 if test_btn == null else 2)
	_to_before(LightSet.before, LightSet.first)
	var map: ShadeMap = main.get_node_or_null("ShadeMap")      # LIGHT2
	if map != null:
		map.put_button(page, 3)
	u.test_window.visibility_changed.connect(_one_of_two)
	dusk_btn = Button.new()                                    # WINTER1
	dusk_btn.name = "DuskButton"
	dusk_btn.tooltip_text = str(DayLength.cfg.words.tip)
	dusk_btn.focus_mode = Control.FOCUS_NONE
	dusk_btn.pressed.connect(func() -> void:
		DayLength.next_mode()                                  # (main.gd sees it in its next frame)
		LieOff.again()
		_say_dusk())
	dusk_btn.visibility_changed.connect(_say_dusk)             # (another week may have begun since)
	page.add_child(dusk_btn)
	page.move_child(dusk_btn, 3)
	_say_dusk()
	if main.field.feast != null:                               # FEAST1
		main.field.feast.put_button(page, 3)


func _say_dusk() -> void:
	dusk_btn.text = " %s " % DayLength.button_words()


## LIGHT1: the light of before 30 December, or today's; LIGHT3: or that of v1.559 (first). Whatever he does with the sliders takes him back to today's.
func _to_before(on: bool, first := false) -> void:
	if _busy:
		return
	_new = _new or LightSet.before != on or LightSet.first != first
	LightSet.before = on
	LightSet.first = first
	if before_btn != null:
		before_btn.text = " %s: %s " % [LightSet.cfg.words.before, "on" if on else "off"]
		first_btn.text = " %s: %s " % [LightSet.cfg.words.first, "on" if first else "off"]


# ---------------------------------------------------------------- the panel

func open() -> void:
	if _host != null:                                          # DEMO-LIGHT2: Menu, Graphics, at its Light tab
		_host.open_light()
		_show()
		return
	if panel == null:
		_build()
	panel.visible = true
	_show()


## The sliders can be seen: the panel at the side is open, or the Light tab is.
func seen() -> bool:
	return panel != null and panel.is_visible_in_tree()


func close() -> void:
	if _host != null:
		if not _busy:
			_host.visible = false                                # (its visibility_changed lets the sun go and writes)
		return
	if panel != null and not _busy:
		panel.visible = false
		_let_go()
		LightSet.write()


## The Test tools open: where there is no room for both, the panel would lie over their buttons (Dusk). It steps aside until they are closed; a sun it holds stays held.
func _one_of_two() -> void:
	var w: Control = main.field.game_ui.test_window
	if panel == null or _busy or _host != null:
		return
	if not w.visible:
		if _aside:
			_aside = false
			panel.visible = true
			_show()
		return
	await get_tree().process_frame                             # (it has its size then)
	if w.visible and panel.visible and panel.get_global_rect().intersects(w.get_global_rect()):
		_aside = true
		panel.visible = false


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
	for k in C.sets:
		var b := _button(top, "Hour_" + k, str(W.sets[k][0]), str(W.sets[k][1]), _hour.bind(k))
		b.alignment = HORIZONTAL_ALIGNMENT_RIGHT
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.draw.connect(_hour_picture.bind(b, k))
		hours[k] = b
	_copy = _button(top, "Copy", " ", str(W.copy_tip), copy)
	_copy.draw.connect(_copy_picture)
	_button(top, "Back", "↺", str(W.back), func() -> void:
		LightSet.at[shown] = LightSet.own()[shown]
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
	bar.value = LightSet.at[shown][k]
	bar.scrollable = false                                     # (the wheel is the camera's)
	bar.focus_mode = Control.FOCUS_NONE
	bar.tooltip_text = str(S.tip)
	bar.custom_minimum_size = Vector2(float(LightSet.cfg.width), 24)
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.add_theme_stylebox_override("slider", _track(S.track))
	for part in ["grabber_area", "grabber_area_highlight"]:
		bar.add_theme_stylebox_override(part, StyleBoxEmpty.new())
	bar.draw.connect(func() -> void:                          # a small mark where it stands as delivered
		var x := lerpf(8.0, bar.size.x - 8.0, (float(LightSet.cfg.own[shown][k]) + 100.0) / 200.0)
		bar.draw_line(Vector2(x, 0), Vector2(x, 5), GameUI.col("quiet"), 2.0))
	bar.value_changed.connect(_moved.bind(k))
	bar.drag_started.connect(func() -> void: _drag = true)
	bar.drag_ended.connect(func(_c: bool) -> void:
		_drag = false
		LightSet.write())
	row.add_child(bar)
	var n := _button(row, "Number", "", str(LightSet.cfg.words.one_back), func() -> void:
		LightSet.put(k, float(LightSet.cfg.own[shown][k]), shown)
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


## The small picture in front of an hour's word: the sun over a hill in the morning, high at noon, low over the sea in the late afternoon.
func _hour_picture(b: Button, k: String) -> void:
	var o := Vector2(9, b.size.y * 0.5 - 9.0)
	var gold := Color("ffd873") if k != "late" else Color("ff9b4a")
	var m: Vector2 = o + {"morning": Vector2(6, 10), "noon": Vector2(10, 8), "late": Vector2(13, 11)}[k]
	for i in 8:
		var d := Vector2.from_angle(TAU * i / 8.0)
		if k == "noon" or d.y < 0.1:
			b.draw_line(m + d * 5.5, m + d * 8.0, gold, 1.5, true)
	b.draw_circle(m, 4.0, gold, true, -1.0, true)
	if k == "morning":
		b.draw_colored_polygon(PackedVector2Array([o + Vector2(1, 18), o + Vector2(13, 6), o + Vector2(20, 18)]), Color("8f9a6a"))
	elif k == "late":
		b.draw_rect(Rect2(o + Vector2(1, 12), Vector2(19, 6)), Color("4f86a8"))
		b.draw_line(o + Vector2(9, 15), o + Vector2(17, 15), gold, 1.5)
	else:
		b.draw_line(o + Vector2(2, 18), o + Vector2(18, 18), GameUI.col("quiet"), 1.5)


## Two sheets, one over the other; an arrow back while the copy can be taken back.
func _copy_picture() -> void:
	var o := _copy.size * 0.5 - Vector2(8, 8)
	var c := GameUI.col("quiet" if _copy.disabled else "text")
	if not _before.is_empty():
		_copy.draw_arc(o + Vector2(8, 9), 5.5, -PI * 0.8, PI * 0.6, 16, c, 2.0, true)
		_copy.draw_colored_polygon(PackedVector2Array([o + Vector2(-0.5, 7.5), o + Vector2(3.5, 1), o + Vector2(7, 7.5)]), c)
		return
	_copy.draw_rect(Rect2(o + Vector2(1, 1), Vector2(9, 11)), c, false, 1.5)
	_copy.draw_rect(Rect2(o + Vector2(5, 4), Vector2(10, 12)), GameUI.col("raised"))
	_copy.draw_rect(Rect2(o + Vector2(6, 5), Vector2(9, 11)), c, false, 1.5)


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
		"high":                                                 # a sun with an arrow up and down
			on.draw_circle(Vector2(7, 11), 5.0, gold, true, -1.0, true)
			on.draw_line(Vector2(17, 4), Vector2(17, 18), GameUI.col("text"), 1.5)
			for y in [[2.0, 6.5], [20.0, 15.5]]:
				on.draw_colored_polygon(PackedVector2Array([Vector2(17, y[0]), Vector2(13.5, y[1]), Vector2(20.5, y[1])]), GameUI.col("text"))
		"corner":                                               # two walls and the ground, dark where they meet
			for i in 9:
				var dark := Color("e8e0cf").lerp(Color("14120f"), 1.0 - absf(i - 4) / 4.0)
				on.draw_rect(Rect2(2.0 + i * 2.0, 2.0, 2.0, 18.0), dark)
		"contrast":                                             # four greys, far apart
			for i in 4:
				on.draw_rect(Rect2(2.0 + (i % 2) * 9.0, 2.0 + (i / 2) * 9.0, 9.0, 9.0), Color("ffffff") if i in [0, 3] else Color("0c0b0a"))
		"bright":                                               # from dark to bright, in steps
			for i in 4:
				on.draw_rect(Rect2(1.0 + i * 5.0, 15.0 - i * 4.0, 4.0, 5.0 + i * 4.0), Color("55524c").lerp(Color("fff8e2"), i / 3.0))
		"haze":
			for i in 3:
				var line := PackedVector2Array()
				for x in range(1, 22, 2):
					line.append(Vector2(x, 5.0 + i * 6.0 + sin(x * 0.6) * 1.6))
				on.draw_polyline(line, Color("c9d8e2"), 2.0, true)


# ---------------------------------------------------------------- what he does

func _moved(v: float, k: String) -> void:
	if LightSet.at[shown][k] == v:
		return
	LightSet.at[shown][k] = v
	LightSet.old = false                                       # he moves it, so he sees it
	_to_before(false)
	_before = {}
	_hold_if_low()
	_new = true


## One of the three hours: held, with its own sliders. The one that is held already: let go.
func _hour(k: String) -> void:
	if _busy:
		return
	if not _held.is_empty() and shown == k:
		_let_go()
	else:
		_hold(k)
	_show()


## The set shown, for the other two as well. Once more, before anything else is moved: the other two as they were.
func copy() -> void:
	if _busy:
		return
	if not _before.is_empty():
		LightSet.at = _before
		_before = {}
		_done(true)
		return
	var was: Dictionary = LightSet.at.duplicate(true)
	for k in LightSet.cfg.sets:
		LightSet.at[k] = (was[shown] as Dictionary).duplicate()
	_before = was
	_done(true)


func _done(copied := false) -> void:
	if not copied:
		_before = {}
	LightSet.old = false
	_to_before(false)
	LightSet.write()
	_new = true


## Old or new.
func swap() -> void:
	if LightSet.before or LightSet.first:
		_to_before(false)
		return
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


## The set shown counts in full only around its hour: at another hour the sun is held there.
func _hold_if_low() -> void:
	if _held.is_empty() and LightSet.weights(float(main.light_h))[shown] < 1.0:
		_hold(shown)


func _hold(k: String) -> void:
	shown = k
	if _held.is_empty():
		_held = {"follows": main.sun_follows, "at": main.time_h}
	main.sun_follows = false
	main._set_time(DayLength.clock(float(LightSet.cfg.hours[k])))        # (WINTER1: when the sun stands there on this day)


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
	if panel != null and panel.is_visible_in_tree() and not _busy:
		if _held.is_empty() and not _drag and LightSet.set_of(float(main.light_h)) != shown:       # the day goes on: the sliders of the hour it is
			_before = {}
			_show()
		var seen: bool = main.env.ssao_enabled                   # from high up, or with the dark corners off in Menu, Graphics, this slider does nothing
		(rows.corner.bar as HSlider).modulate.a = 1.0 if seen else 0.35


## The panel says what is.
func _show() -> void:
	if panel == null:
		return
	var W: Dictionary = LightSet.cfg.words
	if _held.is_empty() and not _drag:
		shown = LightSet.set_of(float(main.light_h))
	for k in rows:
		(rows[k].bar as HSlider).set_value_no_signal(LightSet.at[shown][k])
		var off: bool = LightSet.at[shown][k] != float(LightSet.cfg.own[shown][k])
		(rows[k].n as Button).text = "%+d" % roundi(LightSet.at[shown][k]) if LightSet.at[shown][k] != 0.0 else "0"
		(rows[k].n as Button).disabled = not off
		((rows[k].bar as HSlider).get_parent() as Control).modulate.a = 0.5 if LightSet.old or LightSet.before or LightSet.first else 1.0
	var seen_old := LightSet.old or LightSet.before or LightSet.first or not LightSet.moved()
	_look.text = str(W.old if seen_old else W.new) % str(LightSet.cfg.key)
	_look.disabled = not (LightSet.moved() or LightSet.before or LightSet.first)
	_keep.disabled = not LightSet.moved()
	GameUI.style_button(_look, not seen_old)
	for k in hours:                                            # a frame: held at that hour. Bright: the set the sliders show
		var b: Button = hours[k]
		GameUI.style_button(b, not _held.is_empty() and k == shown)
		b.add_theme_color_override("font_color", GameUI.col("text" if k == shown else "quiet"))
		for state in ["normal", "hover", "pressed", "disabled", "focus"]:                 # room for its picture
			b.get_theme_stylebox(state).content_margin_left = 34
			b.get_theme_stylebox(state).content_margin_right = 8
	_copy.disabled = _before.is_empty() and LightSet.cfg.sets.all(func(k): return LightSet.at[k] == LightSet.at[shown])
	_copy.tooltip_text = str(W.copy_tip if _before.is_empty() else W.uncopy_tip)
	_copy.queue_redraw()


## "Keep this": the three hours, each in the old light and in his, from the same spot, without this panel; then the report. The game goes on meanwhile.
func keep() -> void:
	if _busy:
		return
	_to_before(false)
	_busy = true
	if _host != null:                                          # DEMO-LIGHT2: the pictures are of the town, without the Graphics page
		_host.visible = false
	else:
		panel.visible = false
	var was := {"old": LightSet.old, "held": not _held.is_empty(), "shown": shown}
	var more := {}
	var pairs := []
	for i in LightSet.cfg.sets.size():
		var k: String = LightSet.cfg.sets[i]
		_hold(k)
		for o in [true, false]:
			LightSet.old = o
			main._apply_time()
			for n in int(LightSet.cfg.keep_frames):                # the sky's light follows the hour over some frames
				await get_tree().process_frame
			var shot: Image = null
			if DisplayServer.get_name() != "headless":
				await RenderingServer.frame_post_draw
				shot = get_viewport().get_texture().get_image()
			more["%d-%s-%s.jpg" % [i + 1, k, "old" if o else "new"]] = shot
			pairs.append(shot)
	LightSet.old = false
	LightSet.write()
	(main.get_node("FaultReport") as FaultReport).keep_light(_sheet(pairs), more)
	LightSet.old = was.old
	if was.held:
		_hold(was.shown)
	else:
		_let_go()
	_busy = false
	if _host != null:
		_host.open_light()
	else:
		panel.visible = true
	_new = true
	_one_of_two()                                              # (opened while the pictures were being taken)


## All six at half size on one picture: morning, noon, late from the top, the old light at the left.
func _sheet(pairs: Array) -> Image:
	if pairs[0] == null:
		return null
	var size: Vector2i = (pairs[0] as Image).get_size() / 2
	var out := Image.create_empty(size.x * 2, size.y * 3, false, Image.FORMAT_RGB8)
	for i in pairs.size():
		var one: Image = (pairs[i] as Image).duplicate()
		one.convert(Image.FORMAT_RGB8)
		one.resize(size.x, size.y, Image.INTERPOLATE_BILINEAR)
		out.blit_rect(one, Rect2i(Vector2i.ZERO, size), Vector2i(i % 2, i / 2) * size)
	return out
