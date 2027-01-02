class_name MusicScreen
extends Node
## DEMO-MUSIC1: what the music shows. When a piece begins, its name and composer fade in at the bottom left, stay a few
## seconds and fade out, with Skip and Remove beside them. In the Menu, beside the music's slider, a button opens the list of
## every piece: play one now, take it out of the round, put it back. The rules are in scripts/music.gd; numbers and words in
## data/music.json ("screen").

var music: Music
var ui: GameUI
var on_switch: CheckButton                 # the Menu's music switch (Play in the list switches the music on)
var now: PanelContainer                    # the name at the bottom left
var title_lbl: Label
var composer_lbl: Label
var library: PanelContainer                # the list of every piece
var rows: VBoxContainer
var shown := -1.0                          # seconds since the name came up; below 0: not shown
var S: Dictionary                          # data/music.json "screen"


func setup(u: GameUI, m: Music, sw: CheckButton, menu_row: HBoxContainer) -> void:
	name = "MusicScreen"
	ui = u
	music = m
	on_switch = sw
	S = music.cfg.screen
	_now_playing()
	_library()
	var list_btn := ui._button(menu_row, "", str(S.words.list_tip), func() -> void:
		library.visible = not library.visible
		if library.visible:
			_fill()
			library.move_to_front()
			library.offset_right = ui.menu.offset_right - ui.menu.size.x - 8)
	list_btn.name = "MusicListButton"
	list_btn.custom_minimum_size = Vector2(36, 0)
	list_btn.draw.connect(_draw_list.bind(list_btn))
	menu_row.move_child(list_btn, on_switch.get_index() + 1)
	ui.menu.visibility_changed.connect(func() -> void:
		if not ui.menu.visible:
			library.visible = false)
	music.began.connect(_began)
	music.changed.connect(func() -> void:
		if library.visible:
			_fill())


## The name and composer, at the bottom left, clear of the tool bar in the middle.
func _now_playing() -> void:
	now = PanelContainer.new()
	now.name = "NowPlaying"
	now.anchor_top = 1.0
	now.anchor_bottom = 1.0
	now.offset_left = float(S.left)
	now.offset_top = -float(S.bottom)
	now.offset_bottom = -float(S.bottom)
	now.grow_vertical = Control.GROW_DIRECTION_BEGIN
	now.add_theme_stylebox_override("panel", GameUI.panel_style())
	now.visible = false
	now.modulate.a = 0.0
	ui.add_child(now)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	now.add_child(row)
	var words := VBoxContainer.new()
	words.add_theme_constant_override("separation", 0)
	words.custom_minimum_size.x = float(S.width)
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(words)
	title_lbl = GameUI.style_label(Label.new(), "heading")
	title_lbl.name = "Title"
	title_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	title_lbl.clip_text = true
	words.add_child(title_lbl)
	composer_lbl = GameUI.style_label(Label.new(), "quiet")
	composer_lbl.name = "Composer"
	composer_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	composer_lbl.clip_text = true
	words.add_child(composer_lbl)
	var skip := _small(row, "Skip", str(S.words.skip_tip), music.skip)
	skip.draw.connect(_draw_skip.bind(skip))
	var out := _small(row, "Remove", str(S.words.remove_tip), func() -> void:
		if music.sounding:
			music.remove(music.at))
	out.draw.connect(_draw_cross.bind(out))


func _small(parent: Control, id: String, tip: String, action: Callable) -> Button:
	var b := ui._button(parent, "", tip, action)
	b.name = id
	b.custom_minimum_size = Vector2.ONE * float(S.button)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return b


func _began(i: int) -> void:
	var p: Dictionary = music.cfg.pieces[i]
	title_lbl.text = str(p.get("title", ""))
	composer_lbl.text = str(p.get("composer", ""))
	title_lbl.tooltip_text = title_lbl.text
	shown = 0.0
	now.visible = true
	if library.visible:
		_fill()


func _process(delta: float) -> void:
	if shown < 0.0:
		return
	var fin := float(S.fade_in)
	var stay := float(S.stay)
	var fout := float(S.fade_out)
	if not music.sounding and shown < fin + stay:     # switched off, or skipped past the end: away now
		shown = fin + stay
	elif shown > fin and now.get_global_rect().has_point(now.get_global_mouse_position()):
		shown = fin                                     # the pointer on it: it stays
	shown += delta
	var a := 1.0
	if shown < fin:
		a = shown / maxf(fin, 0.01)
	elif shown > fin + stay:
		a = 1.0 - (shown - fin - stay) / maxf(fout, 0.01)
	now.modulate.a = clampf(a, 0.0, 1.0)
	if shown >= fin + stay + fout:
		shown = -1.0
		now.visible = false


## Every piece: play, in the round or taken out, its name, composer and minutes. Beside the Menu, as the credits are.
func _library() -> void:
	library = PanelContainer.new()
	library.name = "MusicLibrary"
	library.anchor_left = 1.0
	library.anchor_right = 1.0
	library.offset_top = ui.under_clock() + 6
	library.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	library.add_theme_stylebox_override("panel", GameUI.panel_style(true))
	library.visible = false
	ui.add_child(library)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(float(S.list_width), float(S.list_height))
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	library.add_child(scroll)
	rows = VBoxContainer.new()
	rows.name = "Pieces"
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows.add_theme_constant_override("separation", 4)
	scroll.add_child(rows)


func _fill() -> void:
	for c in rows.get_children():
		rows.remove_child(c)
		c.queue_free()
	var any := false
	for i in music.count():
		any = any or music.is_in(i)
	if not any:
		var l := GameUI.style_label(Label.new(), "quiet")
		l.name = "AllOut"
		l.text = str(S.words.all_out)
		rows.add_child(l)
	for i in music.count():
		var p: Dictionary = music.cfg.pieces[i]
		var inside := music.is_in(i)
		var playing := music.sounding and music.at == i
		var row := HBoxContainer.new()
		row.name = "Piece%d" % i
		row.add_theme_constant_override("separation", 8)
		rows.add_child(row)
		var play := _small(row, "Play", str(S.words.play_tip), music.play.bind(i))
		play.draw.connect(_draw_play.bind(play))
		play.pressed.connect(func() -> void:
			on_switch.set_pressed_no_signal(music.on))
		var tick := CheckBox.new()
		tick.name = "InRound"
		tick.button_pressed = inside
		tick.focus_mode = Control.FOCUS_NONE
		tick.tooltip_text = str(S.words.in_tip)
		tick.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		tick.toggled.connect(func(v: bool) -> void:
			if v:
				music.put_back(i)
			else:
				music.remove(i))
		row.add_child(tick)
		var words := VBoxContainer.new()
		words.add_theme_constant_override("separation", 0)
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(words)
		var t := GameUI.style_label(Label.new(), "heading" if playing else ("text" if inside else "quiet"))
		t.name = "Title"
		t.text = str(p.get("title", ""))
		t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		words.add_child(t)
		var c := GameUI.style_label(Label.new(), "quiet")
		c.name = "Composer"
		var mins := float(p.get("minutes", 0.0))
		c.text = str(p.get("composer", "")) + ("   %d:%02d" % [int(mins), int(roundf(fmod(mins, 1.0) * 60.0)) % 60] if mins > 0.0 else "")
		if not inside:
			c.text += "   " + str(S.words.out)
		words.add_child(c)


func _draw_skip(b: Button) -> void:                     # two triangles and a bar: not every font has the sign
	var c := b.get_theme_color("font_color")
	var m := b.size * 0.5
	for x in [-7.0, 0.0]:
		b.draw_colored_polygon(PackedVector2Array([m + Vector2(x, -6), m + Vector2(x + 7, 0), m + Vector2(x, 6)]), c)
	b.draw_rect(Rect2(m + Vector2(7, -6), Vector2(2, 12)), c)


func _draw_cross(b: Button) -> void:
	var c := b.get_theme_color("font_color")
	var m := b.size * 0.5
	b.draw_line(m + Vector2(-5, -5), m + Vector2(5, 5), c, 2.5, true)
	b.draw_line(m + Vector2(-5, 5), m + Vector2(5, -5), c, 2.5, true)


func _draw_play(b: Button) -> void:
	var c := b.get_theme_color("font_color")
	var m := b.size * 0.5
	b.draw_colored_polygon(PackedVector2Array([m + Vector2(-4, -6), m + Vector2(6, 0), m + Vector2(-4, 6)]), c)


func _draw_list(b: Button) -> void:                     # three lines with a dot before each
	var c := b.get_theme_color("font_color")
	var m := b.size * 0.5
	for k in 3:
		var y := m.y - 6.0 + k * 6.0
		b.draw_circle(Vector2(m.x - 7, y), 1.6, c)
		b.draw_line(Vector2(m.x - 3, y), Vector2(m.x + 8, y), c, 2.0)
