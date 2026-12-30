class_name GraphicsPage
extends PanelContainer
## GS1 (28 Dec 2026): Menu, Graphics: the page in the Menu's place, so that the town stays in view, and the small counter of pictures a second. Only buttons and clicks: what
## a choice does is in quality.gd, every word and number in data/quality.json. Nothing here runs in every picture (the counter looks twice a second).

var ui                                   # GameUI
var counter: Label
var _rows := {}                          # setting -> {"buttons": {choice: Button}, "cost": Label}
var _levels := {}                        # level -> Button
var _beat: Timer


func setup(game_ui) -> void:
	ui = game_ui
	Quality.ready()
	name = "GraphicsPage"
	anchor_left = 1.0
	anchor_right = 1.0
	offset_top = GameUI.under_clock() + 6
	offset_right = -12
	grow_horizontal = Control.GROW_DIRECTION_BEGIN
	add_theme_stylebox_override("panel", GameUI.panel_style(true))
	visible = false
	add_to_group(&"graphics")
	var W: Dictionary = Quality.cfg.words
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 5)
	add_child(v)
	var h := GameUI.style_label(Label.new(), "heading")
	h.text = str(W.title)
	h.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var head := HBoxContainer.new()
	v.add_child(head)
	head.add_child(h)
	_button(head, "×", str(W.close), "CloseGraphics", func(): visible = false)
	var top := HBoxContainer.new()
	top.name = "Levels"
	v.add_child(top)
	for l in Quality.cfg.levels:
		var L: Dictionary = Quality.cfg.levels[l]
		_levels[l] = _button(top, str(L.word), str(L.tip), "Level_" + l, func(): Quality.set_level(l))
	v.add_child(HSeparator.new())
	var g := GridContainer.new()
	g.columns = 3
	g.add_theme_constant_override("h_separation", 12)
	g.add_theme_constant_override("v_separation", 4)
	v.add_child(g)
	for k in Quality.cfg.order:
		var S: Dictionary = Quality.cfg.settings[k]
		var n := GameUI.style_label(Label.new())
		n.text = str(S.word)
		n.tooltip_text = str(S.tip)
		n.mouse_filter = Control.MOUSE_FILTER_STOP
		g.add_child(n)
		var row := HBoxContainer.new()
		g.add_child(row)
		var c := GameUI.style_label(Label.new(), "quiet")
		c.custom_minimum_size.x = 58
		g.add_child(c)
		var bs := {}
		for o in S.choices:
			bs[o] = _button(row, str(S.choices[o].word), str(S.tip), "%s_%s" % [k, o], func(): Quality.set_one(k, o))
		_rows[k] = {"buttons": bs, "cost": c}
	v.add_child(HSeparator.new())
	_button(v, str(W.back), str(W.back_tip), "BackToNow", func(): Quality.back())
	counter = GameUI.style_label(Label.new())
	counter.name = "PicturesASecond"
	counter.add_theme_color_override("font_outline_color", GameUI.col("panel"))
	counter.add_theme_constant_override("outline_size", 6)
	counter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	counter.anchor_left = 1.0
	counter.anchor_right = 1.0
	counter.anchor_top = 1.0
	counter.anchor_bottom = 1.0
	counter.offset_right = -12
	counter.offset_bottom = -8
	counter.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	counter.grow_vertical = Control.GROW_DIRECTION_BEGIN
	ui.add_child(counter)
	_beat = Timer.new()
	_beat.timeout.connect(_count)
	add_child(_beat)
	ui.menu.visibility_changed.connect(func() -> void:
		if ui.menu.visible:
			visible = false)
	graphics_changed.call_deferred([])                            # (a timer cannot start before it stands in the scene)


func _button(to: Control, text: String, tip: String, called: String, does: Callable) -> Button:
	var b: Button = ui._button(to, text, tip, does)
	b.name = called
	return b


## The Menu is wide and covers most of the town, so it makes way: what he picks has to be seen at once.
func open() -> void:
	ui.menu.visible = false
	visible = true
	move_to_front()


## Quality calls this (group "graphics") after every choice.
func graphics_changed(_what: Array) -> void:
	var now := Quality.level()
	for l in _levels:
		GameUI.style_button(_levels[l], l == now)
	for k in _rows:
		var c := Quality.choice(k)
		for o in _rows[k].buttons:
			_tight(GameUI.style_button(_rows[k].buttons[o], o == c))
		var cost := str(Quality.cfg.settings[k].choices[c].cost)
		_rows[k].cost.text = cost
		if cost != "":
			_rows[k].cost.add_theme_color_override("font_color", GameUI.col(str(Quality.cfg.costs[cost])))
	ui.picture_btn.text = str(Quality.cfg.words.menu) % Quality.level_word()
	var C := Quality.numbers("counter")
	counter.visible = bool(C.on)
	if bool(C.on):
		_count()
		_beat.start(float(C.every))
	else:
		_beat.stop()


## Thirteen rows have to fit under each other: less air above and below the words than on the Menu's own buttons.
func _tight(b: Button) -> void:
	for state in ["normal", "hover", "pressed", "disabled", "focus"]:
		var sb: StyleBoxFlat = b.get_theme_stylebox(state)
		sb.content_margin_top = 2
		sb.content_margin_bottom = 2


func _count() -> void:
	counter.text = str(Quality.cfg.words.counter) % [int(Engine.get_frames_per_second()), FreezeLog.slowest_now()]
