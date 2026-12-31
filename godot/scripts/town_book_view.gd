class_name TownBookView
extends Control
## BOOK1 (29 Dec 2026): the page of the town's book, and its small button beside the date. Only drawing and clicks: what is written is decided in town_book.gd.
## Paper, ink and old letters are the sea chart's (data/sea_chart.json, ui/seachart/font); sizes and words in data/town_book.json, page. Nothing here runs in every picture:
## it looks twice a second whether a line has come (a number, TownBook.version).

const Rules := preload("res://scripts/sea_chart_rules.gd")
const Art := preload("res://scripts/book_art.gd")
const Pdf := preload("res://scripts/book_pdf.gd")
const BOOKS := "user://books"              # where the copies to print go

var ui                                   # GameUI
var f                                    # the field
var button: Button
var town := 0                            # whose book is open
var year := 0                            # and at which year
var _seen := -1
var _page: Control
var _scroll: ScrollContainer
var _list: VBoxContainer
var _title: Label
var _head: Label
var _towns: HFlowContainer
var _older: Button
var _newer: Button
var _fonts := {}
var _beat: Timer
var _print: Button                       # BOOK3: a copy to print ..
var _told: Button                        # .. and where it lies
var _writer: Thread
var _halt := [false]
var _where := [""]
var _folder := ""
var art = Art.new()                      # BOOK3: who draws for the book


static func P() -> Dictionary:
	TownBook.ready()
	return TownBook.cfg.page


static func ink(strong := 1.0) -> Color:
	var a: Array = Rules.cfg.sheet.ink
	return Color(a[0], a[1], a[2], strong)


## The old letters: "rm" upright, "it" leaning; "" = the plain readable face of the entries.
func _font(which: String) -> Font:
	if not _fonts.has(which):
		if which == "":
			var s := SystemFont.new()
			s.font_names = PackedStringArray(str(P().font).split(", "))
			_fonts[which] = s
		else:
			_fonts[which] = load("res://ui/seachart/font/IMFePI%s28P.ttf" % which)
	return _fonts[which]


func setup(game_ui) -> void:
	ui = game_ui
	f = ui.field
	name = "TownBookView"
	Rules.ready()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	_beat = Timer.new()
	_beat.wait_time = 0.5
	_beat.autostart = true
	_beat.timeout.connect(_look)
	ui.add_child(_beat)
	art.setup(f)
	ui.add_child(art)


# ---- the button on the clock's plate

func make_button(parent: Control) -> void:
	button = Button.new()
	button.name = "TownBookButton"
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(38, 0)
	button.size_flags_vertical = Control.SIZE_FILL
	GameUI.style_button(button)
	button.tooltip_text = str(P().tip)
	button.pressed.connect(func(): close() if visible else open())
	button.draw.connect(_draw_book)
	parent.add_child(button)


## An open book, drawn in lines as the tools' icons are. Something new in it: a ribbon hangs out.
func _draw_book() -> void:
	var c := button.size * 0.5 + Vector2(0, -0.5)
	var col := GameUI.col("heading") if visible else GameUI.col("text")
	for s in [-1.0, 1.0]:
		var pts := PackedVector2Array()
		for i in 9:                                             # the upper edge of a leaf, a little bent
			var u := i / 8.0
			pts.append(c + Vector2(s * u * 11.0, -5.2 - 1.9 * sin(u * PI * 0.9) + u * 0.7))
		for i in 9:
			var u := 1.0 - i / 8.0
			pts.append(c + Vector2(s * u * 11.0, 6.4 - 1.9 * sin(u * PI * 0.9) + u * 0.7))
		pts.append(pts[0])
		button.draw_polyline(pts, col, 1.5, true)
		for k in 2:                                             # two lines of writing
			button.draw_line(c + Vector2(s * 3.2, -2.6 + k * 3.3), c + Vector2(s * 8.2, -2.9 + k * 3.3), Color(col, 0.75), 1.1, true)
	if _new():
		var r := Color(0.80, 0.30, 0.22)
		button.draw_colored_polygon(PackedVector2Array([c + Vector2(-1.7, -5), c + Vector2(1.7, -5), c + Vector2(1.7, 11.5), c + Vector2(0, 9.4), c + Vector2(-1.7, 11.5)]), r)


func _new() -> bool:
	return _ids().any(func(t): return TownBook.fresh(t))


## The towns that have a book, in order.
func _ids() -> Array:
	return Towns.ids().filter(func(t): return TownBook.books.has(t))


func _look() -> void:
	if button == null:
		return
	if _writer != null and not _writer.is_alive():
		_written()
	var on := TownBook.on()
	if button.visible != on:
		button.visible = on
	if visible and (ui._big or ui.production.visible or ui.chain.visible):      # (a big screen lies there now)
		close()
	if _seen == TownBook.version:
		return
	_seen = TownBook.version
	if visible:
		var last := TownBook.years(town)
		show_year(town, year if year in last else 0)
	button.tooltip_text = str(P().tip_new if _new() else P().tip)
	button.queue_redraw()


# ---- open and shut

func open() -> void:
	if _page == null:
		_build()
	var ids := _ids()
	visible = true
	show_year(Towns.active if Towns.active in ids or ids.is_empty() else ids[0], 0)
	button.queue_redraw()


func page() -> Control:                                       # FIT1: (what it lies over steps aside)
	return _page


func close() -> void:
	visible = false
	button.queue_redraw()


## A new game or another one loaded.
func forget() -> void:
	_seen = -1
	art.forget()
	_break_off()
	close()


func _input(e: InputEvent) -> void:
	if visible and e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		close()


# ---- the page

func _label(parent: Node, font: String, size: int, strong := 1.0) -> Label:
	var l := Label.new()
	l.add_theme_font_override("font", _font(font))
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", ink(strong))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l


func _flat(parent: Node, text: String, font: String, size: int, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_override("font", _font(font))
	b.add_theme_font_size_override("font_size", size)
	for s in ["font_color", "font_pressed_color", "font_hover_color", "font_hover_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(s, ink())
	for st in ["normal", "hover", "pressed", "focus", "disabled"]:
		b.add_theme_stylebox_override(st, _wash(float(P().wash) if st in ["hover", "pressed"] else 0.0))
	b.pressed.connect(action)
	parent.add_child(b)
	return b


func _wash(much: float) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = ink(much)
	s.set_corner_radius_all(3)
	s.content_margin_left = 8
	s.content_margin_right = 8
	s.content_margin_top = 3
	s.content_margin_bottom = 4
	return s


func _build() -> void:
	var C := P()
	_page = Control.new()
	_page.name = "Page"
	_page.mouse_filter = Control.MOUSE_FILTER_STOP              # (the wheel and clicks on the page are the page's)
	_page.gui_input.connect(func(e: InputEvent):                # (a wheel the lines have no use for goes no further: else the camera would take it)
		if e is InputEventMouseButton and e.button_index >= MOUSE_BUTTON_WHEEL_UP and e.button_index <= MOUSE_BUTTON_WHEEL_RIGHT:
			_page.accept_event())
	add_child(_page)
	var shade := Panel.new()
	var sh := StyleBoxFlat.new()
	sh.bg_color = Color(0, 0, 0, 0.0)
	sh.draw_center = false
	sh.shadow_color = Color(0.08, 0.04, 0.0, 0.42)
	sh.shadow_size = 14
	sh.shadow_offset = Vector2(3, 5)
	shade.add_theme_stylebox_override("panel", sh)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 3)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_page.add_child(shade)
	var paper := ColorRect.new()
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/town_book_page.gdshader")
	m.set_shader_parameter("noise_tex", load("res://textures/noise.png"))
	var pc: Array = Rules.cfg.sheet.paper
	m.set_shader_parameter("paper", Vector3(pc[0], pc[1], pc[2]))
	paper.material = m
	paper.set_anchors_preset(Control.PRESET_FULL_RECT)
	paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	paper.resized.connect(func(): m.set_shader_parameter("size", paper.size))
	_page.add_child(paper)
	var box := MarginContainer.new()
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i in 4:
		box.add_theme_constant_override(["margin_left", "margin_top", "margin_right", "margin_bottom"][i], int(C.margin[i]))
	_page.add_child(box)
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 4)
	box.add_child(v)
	_title = _label(v, "rm", int(C.title))
	_title.name = "Title"
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.clip_text = true
	var rule := Control.new()
	rule.custom_minimum_size.y = 16
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rule.draw.connect(_draw_rule.bind(rule))
	v.add_child(rule)
	_towns = HFlowContainer.new()
	_towns.name = "Towns"
	_towns.alignment = FlowContainer.ALIGNMENT_CENTER
	_towns.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(_towns)
	_head = _label(v, "it", int(C.year))
	_head.name = "Year"
	_head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_scroll = ScrollContainer.new()
	_scroll.name = "Lines"
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(_scroll)
	var bar := _scroll.get_v_scroll_bar()
	for st in ["scroll", "scroll_focus"]:
		bar.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	for st in ["grabber", "grabber_highlight", "grabber_pressed"]:
		var g := _wash(0.22 if st == "grabber" else 0.4)
		g.content_margin_left = 3
		g.content_margin_right = 3
		bar.add_theme_stylebox_override(st, g)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", int(C.gap))
	_list.mouse_filter = Control.MOUSE_FILTER_PASS
	_scroll.add_child(_list)
	var foot := HBoxContainer.new()
	foot.custom_minimum_size.y = 40
	foot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(foot)
	var sides := []                                            # (two halves alike, so that what is between them stands in the middle)
	for i in 2:
		var h := HBoxContainer.new()
		h.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.alignment = BoxContainer.ALIGNMENT_BEGIN if i == 0 else BoxContainer.ALIGNMENT_END
		h.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sides.append(h)
	foot.add_child(sides[0])
	_older = _flat(sides[0], "", "it", int(C.date) + 4, func(): _leaf(-1))
	_older.name = "Older"
	_older.tooltip_text = str(C.older)
	_print = _flat(foot, str(TownBook.cfg.printed.words.button), "it", int(C.date) + 2, _write_book)
	_print.name = "Print"
	_print.tooltip_text = str(TownBook.cfg.printed.words.tip)
	foot.add_child(sides[1])
	_newer = _flat(sides[1], "", "it", int(C.date) + 4, func(): _leaf(1))
	_newer.name = "Newer"
	_newer.tooltip_text = str(C.newer)
	_told = _flat(v, "", "it", int(C.date), _show_folder)
	_told.name = "Told"
	_told.visible = false
	_told.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	art.shaped.connect(func(_id: String): _redraw_art())
	art.drawn.connect(_drawn)
	var x := _flat(_page, "", "", 20, close)
	x.name = "CloseBook"
	x.tooltip_text = str(C.close)
	x.custom_minimum_size = Vector2(34, 34)
	x.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 14)
	x.draw.connect(func():
		var c: Vector2 = x.size * 0.5
		for s in [-1.0, 1.0]:
			x.draw_line(c + Vector2(-7, -7 * s), c + Vector2(7, 7 * s), ink(0.8), 1.8, true))
	get_viewport().size_changed.connect(_place)
	_place()


## It lies at the left, between the bar and the foot of the screen, so that a place that is shown (the middle of the screen) stays in view beside it.
func _place() -> void:
	var s := get_viewport_rect().size
	var top := float(GameUI.cfg.sizes.bar_height) + 16.0
	_page.size = Vector2(minf(float(P().width), s.x - 32.0), minf(float(P().height), s.y - top - float(P().foot)))
	_page.position = Vector2(16.0, top)


## A thin line with a small lozenge, as under the names of old maps.
func _draw_rule(c: Control) -> void:
	var y := 7.0
	var mid := c.size.x * 0.5
	var far := c.size.x * 0.34
	for s in [-1.0, 1.0]:
		c.draw_line(Vector2(mid + s * 12.0, y), Vector2(mid + s * far, y), ink(0.6), 1.0, true)
	c.draw_colored_polygon(PackedVector2Array([Vector2(mid - 6, y), Vector2(mid, y - 3.4), Vector2(mid + 6, y), Vector2(mid, y + 3.4)]), ink(0.75))


func _leaf(by: int) -> void:
	var Y := TownBook.years(town)
	var i := clampi(Y.find(year) + by, 0, Y.size() - 1)
	show_year(town, Y[i])


## Open the book of `tid` at a year (0 = its newest).
func show_year(tid: int, y: int) -> void:
	var C := P()
	town = tid
	var Y := TownBook.years(tid)
	year = y if y > 0 else (int(Y[-1]) if not Y.is_empty() else 1)
	var nm := str(Towns.book(tid).name) if Towns.books.has(tid) else ""
	_title.text = nm if nm != "" else str(TownBook.cfg.words.no_name)
	_head.text = _year_words(year) if not Y.is_empty() else ""
	var i := Y.find(year)
	_foot(_older, Y[i - 1] if i > 0 else 0, "‹  %s")
	_foot(_newer, Y[i + 1] if i >= 0 and i < Y.size() - 1 else 0, "%s  ›")
	var ids := _ids()
	for n in _towns.get_children():
		n.queue_free()
	_towns.visible = ids.size() > 1
	if ids.size() > 1:
		for t in ids:
			_town_button(t)
	for n in _list.get_children():
		_list.remove_child(n)
		n.queue_free()
	var said := -1
	for e in TownBook.entries(tid):
		if TownBook.year_of(e) == year:
			_entry(e, maxi(1, int(e.week)) != said)
			said = maxi(1, int(e.week))
	if _list.get_child_count() == 0:
		_label(_list, "", int(C.text), 0.7).text = str(C.empty)
	_print.visible = not Y.is_empty()
	TownBook.read(tid)
	_seen = TownBook.version
	button.tooltip_text = str(P().tip_new if _new() else P().tip)
	button.queue_redraw()
	var newest := i == Y.size() - 1
	_scroll.scroll_vertical = 0
	if newest:                                                 # the newest year: at its last lines
		await get_tree().process_frame
		await get_tree().process_frame
		if is_instance_valid(_scroll):
			_scroll.scroll_vertical = int(_scroll.get_v_scroll_bar().max_value)


static func _year_words(y: int) -> String:
	return str(TownBook.cfg.words.year_head).format({"nth": TownBook.nth(y)})


func _foot(b: Button, y: int, words: String) -> void:
	b.visible = y > 0
	if y > 0:
		b.text = words % _year_words(y)


func _town_button(t: int) -> void:
	var nm := str(Towns.book(t).name)
	var b := _flat(_towns, nm if nm != "" else str(TownBook.cfg.words.no_name), "it", int(P().date) + 3, func(): show_year(t, 0))
	b.name = "Book_%d" % t
	b.tooltip_text = str(P().town).format({"town": b.text})
	var mine := t == town
	var fresh := TownBook.fresh(t) and not mine
	b.draw.connect(func():
		if mine:
			b.draw_line(Vector2(8, b.size.y - 3), Vector2(b.size.x - 8, b.size.y - 3), ink(0.8), 1.2, true)
		if fresh:
			b.draw_circle(Vector2(b.size.x - 4, 6), 2.6, Color(0.70, 0.22, 0.15), true, -1.0, true))


## One entry: its week in the old letters, and what happened. When it is about a place that still stands, a small pin stands by it and a click goes there.
func _entry(e: Dictionary, dated: bool) -> void:
	var C := P()
	var box := PanelContainer.new()
	box.name = "Entry"
	box.set_meta(&"entry", e)
	box.mouse_filter = Control.MOUSE_FILTER_PASS
	box.add_theme_stylebox_override("panel", _wash(0.0))
	_list.add_child(box)
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 0)
	box.add_child(v)
	if dated:
		_label(v, "it", int(C.date) + 2, 0.72).text = TownBook.date_words(int(e.week), false)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 10)
	v.add_child(row)
	var l := _label(row, "", int(C.text))
	l.text = str(e.text)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.add_theme_constant_override("line_spacing", 4)
	var pin := Control.new()                                    # (its room is kept everywhere, so that all lines are as long)
	pin.custom_minimum_size = Vector2(18, 22)
	pin.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	pin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(pin)
	if str(e.get("art", "")) != "":
		_picture(v, str(e.art))
	Photo.on_page(v, e)                                         # PHOTO1: a picture the player put there
	if not TownBookFacts.still(f, e):
		return
	pin.draw.connect(func():
		var c := Vector2(9, 11)
		pin.draw_arc(c, 4.2, PI * 0.80, PI * 2.20, 18, ink(0.6), 1.4, true)
		pin.draw_line(c + Vector2(-3.4, 2.5), c + Vector2(0, 9), ink(0.6), 1.4, true)
		pin.draw_line(c + Vector2(3.4, 2.5), c + Vector2(0, 9), ink(0.6), 1.4, true)
		pin.draw_circle(c, 1.2, ink(0.6), true, -1.0, true))
	box.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	box.tooltip_text = str(C.go)
	box.mouse_entered.connect(func(): box.add_theme_stylebox_override("panel", _wash(float(C.wash))))
	box.mouse_exited.connect(func(): box.add_theme_stylebox_override("panel", _wash(0.0)))
	box.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			box.accept_event()
			if TownBookFacts.still(f, e) and f.jump_to.is_valid():
				f.jump_to.call(e.at))


# ---- BOOK3: the drawings, and the copy to print

## The drawing of a line, under its words: as wide as they are. Its room is there at once, the ink a moment later (made beside the game).
func _picture(v: VBoxContainer, id: String) -> void:
	var size_ := Art.size_of(id)
	if size_.x < 1.0:                                          # (it is not there: the line stands alone)
		return
	var c := Control.new()
	c.name = "Drawing"
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.set_meta(&"art", id)
	c.resized.connect(func():
		c.custom_minimum_size.y = roundf((c.size.x - 28.0) * size_.y / size_.x) + 12.0
		c.queue_redraw())
	c.draw.connect(func():
		var wide := c.size.x - 28.0
		var dot := Art.Pen.WIDE / (wide * get_viewport().get_screen_transform().get_scale().x)
		if wide < 60.0:
			return
		var m: ArrayMesh = art.shape(id, ink(0.92), snappedf(dot, 0.05))
		if m != null:
			c.draw_mesh(m, null, Transform2D(0.0, Vector2.ONE * wide / Art.Pen.WIDE, 0.0, Vector2(0, 6))))
	v.add_child(c)


func _redraw_art() -> void:
	for c in _list.find_children("Drawing*", "Control", true, false):
		c.queue_redraw()


## A drawing is finished: if its line is on the open page, it goes there; nothing else moves.
func _drawn(e: Dictionary) -> void:
	if not visible:
		return
	for b in _list.get_children():
		if b.has_meta(&"entry") and is_same(b.get_meta(&"entry"), e):
			_picture(b.get_child(0), str(e.art))


## The whole book of the town that is open, as book_pdf.gd wants it.
static func to_print(tid: int) -> Dictionary:
	var W: Dictionary = TownBook.cfg.printed.words
	var Y := TownBook.years(tid)
	var nm := str(Towns.book(tid).name) if Towns.books.has(tid) else ""
	var B := {"town": nm if nm != "" else str(TownBook.cfg.words.no_name), "from": TownBook.nth(int(Y[0])) if not Y.is_empty() else "", "to": TownBook.nth(int(Y[-1])) if not Y.is_empty() else "", "years": [],
		"goes_on": Play.families(tid) > 0, "file": Pdf.safe(str(W.name).format({"town": nm})) if Pdf.safe(nm) != "" else str(W.name_unnamed)}
	for y in Y:
		var E := []
		for e in TownBook.entries(tid):
			if TownBook.year_of(e) == y and not e.has("photo"):      # (PHOTO1: the printed copy has drawings only)
				E.append({"week": TownBook.date_words(int(e.week), false), "text": str(e.text), "art": str(e.get("art", ""))})
		B.years.append({"head": _year_words(y), "entries": E})
	return B


## A copy to print: written on another processor, into the game's own folder (user://books: the game writes nowhere else). The page says where it lies, and a click there opens the folder.
func _write_book() -> void:
	if _writer != null:
		return
	var W: Dictionary = TownBook.cfg.printed.words
	var B := to_print(town)
	var dirs := [ProjectSettings.globalize_path(BOOKS)]
	_halt = [false]
	_where = [""]
	_folder = ""
	_writer = Thread.new()
	_writer.start(Pdf.work.bind(B, {"rm": _font("rm"), "it": _font("it")}, TownBook.cfg.printed, dirs, B.file, ProjectSettings.globalize_path(Art.DIR), _halt, _where), Thread.PRIORITY_LOW)
	_say(str(W.busy), "")


func _written() -> void:
	_writer.wait_to_finish()
	_writer = null
	var W: Dictionary = TownBook.cfg.printed.words
	if _halt[0]:
		return
	var at: String = _where[0]
	if at == "":
		_say(str(W.failed).format({"where": ProjectSettings.globalize_path(BOOKS)}), "")
		return
	_folder = at
	_say(str(W.saved).format({"where": "%s  ›  %s  ›  %s" % [at.get_base_dir().get_base_dir().get_file(), at.get_base_dir().get_file(), at.get_file()]}), at + "\n" + str(W.show))


func _say(t: String, tip: String) -> void:
	_told.text = t
	_told.tooltip_text = tip
	_told.visible = t != ""


func _show_folder() -> void:
	if _folder != "":
		OS.shell_show_in_file_manager(_folder)


func _break_off() -> void:
	_halt[0] = true
	if _writer != null:
		_writer.wait_to_finish()
		_writer = null
	_folder = ""
	if _told != null:
		_say("", "")


func _exit_tree() -> void:
	_break_off()
