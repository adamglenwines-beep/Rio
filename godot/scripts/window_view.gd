class_name WindowView
extends CanvasLayer
## WINDOW1 (30 Dec 2026): where the player chooses the town's window, and where one leafs through its pictures. The way in is the small window on the page of the town's book. Paper, ink and letters are the book's.
## Leafing: the picture always lies on the very same dots of the screen, and the next one comes softly over it, so that only the town changes. Under it the season and the year, nothing else.

const Eye := preload("res://scripts/window_eye.gd")
const Rules := preload("res://scripts/sea_chart_rules.gd")

var m                                       # main.gd
var f                                       # the field
var book: TownBookView
var eye
var tid := 0
var row := 0                                # which of its rows is open
var at := 0                                 # and which picture
var choosing := false
var _way_in: Button
var _epoch := -1
var _hidden := []                           # what was put away while he chooses
var _frame: Control
var _album: Control
var _under: TextureRect
var _over: TextureRect
var _date: Label
var _older: Button
var _newer: Button
var _rows: HBoxContainer
var _move: Button
var _sheet: Control
var _blank: ImageTexture
var _fade: Tween
var _ready_ := {}                           # file -> its picture (null: it is being fetched; the empty paper: it is lost), in the order they were asked for
var _shown := ""                            # the file that lies there ("" = none yet)


static func W() -> Dictionary:
	TownWindow.ready()
	return TownWindow.cfg.words


static func start(main, field) -> void:
	if not TownWindow.on() or field == null or field.game_ui == null:
		return
	var v := WindowView.new()
	v.m = main
	v.f = field
	v.book = field.game_ui.book
	v.name = "TownWindow"
	v.layer = 3                                                 # (over the game's bars)
	main.add_child(v)
	v.eye = Eye.new()
	v.add_child(v.eye)
	v.eye.setup(main, field)
	v.eye.taken.connect(v._taken)
	v.book.visibility_changed.connect(v._book_open)


func _process(_d: float) -> void:
	if _epoch != TownWindow.epoch:                              # another game, or a new one
		if _epoch >= 0:
			eye.forget()
			close()
			_done_choosing()
			_ready_ = {}
		_epoch = TownWindow.epoch


func _exit_tree() -> void:
	_led_back()


# ---------------------------------------------------------------- the way in: a small window on the page of the town's book

func _book_open() -> void:
	if not book.visible or book._page == null or _way_in != null:
		return
	_way_in = book._flat(book._page, "", "", 20, func(): open(book.town))
	_way_in.name = "TownWindowButton"
	_way_in.tooltip_text = str(W().tip)
	_way_in.custom_minimum_size = Vector2(44, 34)
	_way_in.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT, Control.PRESET_MODE_MINSIZE, 14)
	_way_in.draw.connect(func(): draw_window(_way_in, _way_in.size * 0.5, TownBookView.ink(0.8)))


## A window with its shutters open and a line of sea in it.
static func draw_window(c: Control, mid: Vector2, col: Color) -> void:
	var r := Rect2(mid - Vector2(6.5, 9.0), Vector2(13.0, 18.0))
	c.draw_rect(r, col, false, 1.5, true)
	c.draw_line(Vector2(mid.x, r.position.y), Vector2(mid.x, r.end.y), col, 1.1, true)
	c.draw_line(Vector2(r.position.x, mid.y + 2.0), Vector2(r.end.x, mid.y + 2.0), Color(col, col.a * 0.8), 1.1, true)
	for s in [-1.0, 1.0]:                                       # the shutters, folded back
		var x: float = mid.x + s * 6.5
		var pts := PackedVector2Array([Vector2(x + s * 2.2, r.position.y + 0.5), Vector2(x + s * 8.6, r.position.y - 1.6), Vector2(x + s * 8.6, r.end.y + 1.6), Vector2(x + s * 2.2, r.end.y - 0.5)])
		pts.append(pts[0])
		c.draw_polyline(pts, col, 1.2, true)
		for k in 4:
			var y := r.position.y + 3.0 + k * 4.0
			c.draw_line(Vector2(x + s * 3.8, y), Vector2(x + s * 7.2, y), Color(col, col.a * 0.6), 1.0, true)


## The window of a town: its pictures, or, when it has none yet, choosing it.
func open(town: int) -> void:
	tid = town
	book.close()
	var R := TownWindow.rows(tid)
	for i in range(R.size() - 1, -1, -1):
		if not R[i].pics.is_empty():
			show_row(i)
			return
	choose()


# ---------------------------------------------------------------- choosing

## Everything else is put away; what is seen in the opening is the picture. The camera goes as always.
func choose() -> void:
	close()
	if choosing:
		return
	f.set_tool("select")
	if f.cam.led != null:
		f.cam.led.let_go()
	choosing = true
	_hidden = []
	f.game_ui.hidden = true
	f.game_ui.update()
	for n in [f.get_node_or_null("PlotUI"), m.get_node_or_null("UI"), m.sea_map]:
		if n != null and n.visible:
			n.visible = false
			_hidden.append(n)
	if _frame == null:
		_build_frame()
	_frame.modulate.a = 0.0
	_frame.visible = true
	create_tween().tween_property(_frame, "modulate:a", 1.0, 0.25)


func _done_choosing() -> void:
	if not choosing:
		return
	choosing = false
	f.game_ui.hidden = false
	f.game_ui.update()
	for n in _hidden:
		if is_instance_valid(n):
			n.visible = true
	_hidden = []
	var t := create_tween()
	t.tween_property(_frame, "modulate:a", 0.0, 0.35)
	t.tween_callback(func(): _frame.visible = choosing)


## The opening: as wide to its height as the picture, in the middle of the screen, so that it is what the camera sees there.
func opening() -> Rect2:
	var s := get_viewport().get_visible_rect().size
	var p: Array = TownWindow.cfg.size
	var high := s.y * float(TownWindow.cfg.frame)
	var wide := high * float(p[0]) / float(p[1])
	if wide > s.x * 0.92:
		wide = s.x * 0.92
		high = wide * float(p[1]) / float(p[0])
	return Rect2((s - Vector2(wide, high)) * 0.5, Vector2(wide, high))


func _build_frame() -> void:
	_frame = Control.new()
	_frame.name = "Opening"
	_frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_frame)
	_frame.draw.connect(func():
		var s := _frame.size
		var o := opening()
		var dark := Color(0.05, 0.035, 0.02, float(TownWindow.cfg.round))
		for r in [Rect2(0, 0, s.x, o.position.y), Rect2(0, o.end.y, s.x, s.y - o.end.y), Rect2(0, o.position.y, o.position.x, o.size.y), Rect2(o.end.x, o.position.y, s.x - o.end.x, o.size.y)]:
			_frame.draw_rect(r, dark)
		var a: Array = Rules.cfg.sheet.paper
		_frame.draw_rect(o.grow(4.0), Color(a[0], a[1], a[2]), false, 8.0)
		_frame.draw_rect(o, TownBookView.ink(0.8), false, 1.0)
		_frame.draw_rect(o.grow(8.0), TownBookView.ink(0.5), false, 1.0))
	_frame.resized.connect(_frame.queue_redraw)
	var strip := _paper(_frame)
	strip.name = "Ask"
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 18)
	var pad := MarginContainer.new()
	for k in ["margin_left", "margin_right"]:
		pad.add_theme_constant_override(k, 22)
	for k in ["margin_top", "margin_bottom"]:
		pad.add_theme_constant_override(k, 9)
	pad.add_child(h)
	strip.add_child(pad)
	book._label(h, "it", int(TownWindow.cfg.album.small) + 2, 0.7).text = str(W().say)
	var yes := book._flat(h, str(W().yes), "rm", int(TownWindow.cfg.album.small) + 6, this_one)
	yes.name = "Yes"
	yes.add_theme_stylebox_override("normal", book._wash(0.10))
	var no := book._flat(h, str(W().no), "it", int(TownWindow.cfg.album.small) + 2, _done_choosing)
	no.name = "No"
	var place := func():
		var o := opening()
		strip.size = strip.get_combined_minimum_size()
		strip.position = Vector2(roundf(o.get_center().x - strip.size.x * 0.5), roundf(minf(o.end.y + 8.0 + (_frame.size.y - o.end.y - 8.0 - strip.size.y) * 0.5, _frame.size.y - strip.size.y - 4.0)))
	pad.resized.connect(place)
	_frame.resized.connect(place)
	place.call_deferred()


## A piece of the book's paper that is as large as what lies on it.
func _paper(parent: Control) -> PanelContainer:
	var p := PanelContainer.new()
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0, 0, 0, 0)
	st.shadow_color = Color(0.08, 0.04, 0.0, 0.42)
	st.shadow_size = 12
	st.shadow_offset = Vector2(2, 4)
	p.add_theme_stylebox_override("panel", st)
	parent.add_child(p)
	var paper := ColorRect.new()
	var mt := ShaderMaterial.new()
	mt.shader = load("res://shaders/town_book_page.gdshader")
	mt.set_shader_parameter("noise_tex", load("res://textures/noise.png"))
	var a: Array = Rules.cfg.sheet.paper
	mt.set_shader_parameter("paper", Vector3(a[0], a[1], a[2]))
	paper.material = mt
	paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	paper.resized.connect(func(): mt.set_shader_parameter("size", paper.size))
	p.add_child(paper)
	return p


## "This is my window": what the opening shows now, and the hour it is.
func this_one() -> void:
	if not choosing:
		return
	TownWindow.choose(tid, view_now(), f.live_hour(), Records.today)
	_done_choosing()


func view_now() -> Dictionary:
	var c = f.cam
	var part := opening().size.y / get_viewport().get_visible_rect().size.y
	return {"eye": c.global_position + Vector3(0, 0.03, 0),      # (three centimetres up: never quite where the player's eye is, see first_pass.gd)
		"yaw": c.cur_yaw, "pitch": c.cur_pitch, "lens": rad_to_deg(2.0 * atan(tan(deg_to_rad(c.fov) * 0.5) * part)), "dist": c.cur_dist, "ground": c.cur_target.y, "aim": c.cur_target}


# ---------------------------------------------------------------- leafing

func show_row(i: int, pic := -1) -> void:
	if _album == null:
		_build_album()
	_album.visible = true
	_led(true)
	row = i
	var P: Array = TownWindow.rows(tid)[row].pics
	at = P.size() - 1 if pic < 0 else clampi(pic, 0, P.size() - 1)
	_shown = ""
	_put_rows()
	_put()


func close() -> void:
	if _album != null and _album.visible:
		_album.visible = false
		_led_back()


func leaf(by: int) -> void:
	var P: Array = TownWindow.rows(tid)[row].pics
	var to := clampi(at + by, 0, P.size() - 1)
	if to != at:
		at = to
		_put()


## The picture `at`: it comes softly over the one that lies there; words and arrows at once.
func _put() -> void:
	var P: Array = TownWindow.rows(tid)[row].pics
	_older.visible = at > 0
	_newer.visible = at < P.size() - 1
	_date.text = TownWindow.date(int(P[at].d)) if not P.is_empty() else ""
	for i in [at, at + 1, at - 1, at + 2, at - 2]:              # (its neighbours are fetched too)
		if i >= 0 and i < P.size():
			_fetch(str(P[i].f))
	_come()


func _come() -> void:
	if _album == null or not _album.visible:
		return
	var P: Array = TownWindow.rows(tid)[row].pics
	var file := str(P[at].f) if at < P.size() else ""
	var t = _ready_.get(file)
	if t == null or file == _shown:
		return
	if _fade != null and _fade.is_running():                    # (he leafs on before the last one is quite there)
		_fade.kill()
	if _shown == "":                                            # the first one simply lies there
		_under.texture = t
		_over.modulate.a = 0.0
	else:
		if _over.modulate.a > 0.5:
			_under.texture = _over.texture
		_over.texture = t
		_over.modulate.a = 0.0
		_fade = create_tween()
		_fade.tween_property(_over, "modulate:a", 1.0, float(TownWindow.cfg.album.soft)).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_shown = file


## A picture is read and unpacked on another processor; one that is not there, or broken, is an empty sheet.
func _fetch(file: String) -> void:
	if _ready_.has(file):
		return
	while _ready_.size() >= int(TownWindow.cfg.album.kept):
		_ready_.erase(_ready_.keys()[0])
	_ready_[file] = null
	WorkerThreadPool.add_task(_read.bind(file, ProjectSettings.globalize_path(Eye.DIR), get_instance_id()), false, "a picture of the town's window")


static func _read(file: String, dir: String, me: int) -> void:
	var path := "%s/%s.jpg" % [dir, file]
	var im := Image.new()
	var good := file != "" and file.is_valid_filename() and FileAccess.file_exists(path) and im.load_jpg_from_buffer(FileAccess.get_file_as_bytes(path)) == OK and not im.is_empty()
	if good:
		im.generate_mipmaps()
	(func() -> void:
		var o = instance_from_id(me)
		if o != null and o._ready_.has(file):
			o._ready_[file] = ImageTexture.create_from_image(im) if good else o._blank
			o._come()).call_deferred()


func _taken(_t: int) -> void:
	if _album != null and _album.visible:                      # (a new one while he leafs: the arrow to it is there)
		_newer.visible = at < TownWindow.rows(tid)[row].pics.size() - 1


## The arrow keys leaf here and do not move the map behind.
func _led(yes: bool) -> void:
	f.cam.set_process(not yes)
	f.cam.set_process_unhandled_input(not yes)


func _led_back() -> void:
	if f != null and is_instance_valid(f) and f.cam != null and is_instance_valid(f.cam):
		_led(false)


func _input(e: InputEvent) -> void:
	if choosing:
		if e is InputEventKey and e.pressed and not e.echo and e.keycode in [KEY_ESCAPE, KEY_ENTER, KEY_KP_ENTER]:
			get_viewport().set_input_as_handled()
			if e.keycode == KEY_ESCAPE:
				_done_choosing()
			else:
				this_one()
		return
	if _album == null or not _album.visible:
		return
	if e is InputEventKey:
		get_viewport().set_input_as_handled()
		if e.pressed:
			match e.keycode:
				KEY_ESCAPE:
					close()
				KEY_LEFT, KEY_A, KEY_PAGEUP:
					leaf(-1)
				KEY_RIGHT, KEY_D, KEY_PAGEDOWN:
					leaf(1)
				KEY_HOME:
					leaf(-100000)
				KEY_END:
					leaf(100000)


func _build_album() -> void:
	var A: Dictionary = TownWindow.cfg.album
	var im := Image.create_empty(4, 4, false, Image.FORMAT_RGB8)
	im.fill(Color(0.93, 0.885, 0.78))
	_blank = ImageTexture.create_from_image(im)
	_album = Control.new()
	_album.name = "Album"
	_album.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_album)
	var dim := ColorRect.new()
	dim.color = Color(0.05, 0.035, 0.02, 0.66)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			close())
	_album.add_child(dim)
	_sheet = _paper(_album)
	_sheet.name = "Sheet"
	_sheet.mouse_filter = Control.MOUSE_FILTER_STOP
	_sheet.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and e.pressed:
			if e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_LEFT]:
				leaf(-1)
			elif e.button_index in [MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_RIGHT]:
				leaf(1))
	var on := Control.new()
	on.name = "On"
	on.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sheet.add_child(on)
	for i in 2:
		var t := TextureRect.new()
		t.name = ["Under", "Over"][i]
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_SCALE
		t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		on.add_child(t)
	_under = on.get_node("Under")
	_over = on.get_node("Over")
	var line := Control.new()                                   # a thin line of ink round it
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.draw.connect(func(): line.draw_rect(Rect2(Vector2.ZERO, line.size), TownBookView.ink(0.75), false, 1.4, true))
	on.add_child(line)
	_date = book._label(on, "it", int(A.words), 0.9)
	_date.name = "Date"
	_date.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_older = book._flat(on, "‹", "rm", int(A.words) + 14, func(): leaf(-1))
	_older.name = "Older"
	_older.tooltip_text = str(W().older)
	_newer = book._flat(on, "›", "rm", int(A.words) + 14, func(): leaf(1))
	_newer.name = "Newer"
	_newer.tooltip_text = str(W().newer)
	_move = book._flat(on, str(W().move), "it", int(A.small), choose)
	_move.name = "Move"
	_move.tooltip_text = str(W().move_tip)
	_rows = HBoxContainer.new()
	_rows.name = "Rows"
	_rows.add_theme_constant_override("separation", 6)
	_rows.alignment = BoxContainer.ALIGNMENT_CENTER
	on.add_child(_rows)
	var x := book._flat(on, "", "", 20, close)
	x.name = "CloseWindow"
	x.tooltip_text = str(W().close)
	x.custom_minimum_size = Vector2(30, 30)
	x.draw.connect(func():
		var c: Vector2 = x.size * 0.5
		for s in [-1.0, 1.0]:
			x.draw_line(c + Vector2(-6, -6 * s), c + Vector2(6, 6 * s), TownBookView.ink(0.8), 1.7, true))
	var place := func():
		var s := get_viewport().get_visible_rect().size
		var p: Array = TownWindow.cfg.size
		var M: Array = A.margin
		var wide := minf(minf(s.x * float(A.wide), s.y * float(A.high) * float(p[0]) / float(p[1])), s.x - float(M[0]) - float(M[2]) - 24.0)
		var pic := Rect2(float(M[0]), float(M[1]), roundf(wide), roundf(wide * float(p[1]) / float(p[0])))
		on.custom_minimum_size = Vector2(pic.size.x + float(M[0]) + float(M[2]), pic.size.y + float(M[1]) + float(M[3]))
		_sheet.size = on.custom_minimum_size
		_sheet.position = ((s - _sheet.size) * 0.5).round()
		for t in [_under, _over, line]:
			t.position = pic.position
			t.size = pic.size
		_date.position = Vector2(pic.position.x, pic.end.y + 16.0)
		_date.size.x = pic.size.x
		_older.position = Vector2(pic.position.x, pic.end.y + 8.0)
		_newer.position = Vector2(pic.end.x - _newer.get_combined_minimum_size().x, pic.end.y + 8.0)
		_move.position = Vector2(pic.position.x - 6.0, 7.0)
		_rows.position = Vector2(pic.position.x + pic.size.x * 0.25, 7.0)
		_rows.size.x = pic.size.x * 0.5
		x.position = Vector2(pic.end.x - 26.0, 6.0)
	get_viewport().size_changed.connect(place)
	place.call()


## When the window was moved: the years of each row, small over the picture; the open one is underlined.
func _put_rows() -> void:
	for n in _rows.get_children():
		_rows.remove_child(n)
		n.queue_free()
	var R := TownWindow.rows(tid).filter(func(r): return not r.pics.is_empty())
	if R.size() < 2:
		return
	for r in R:
		var i := TownWindow.rows(tid).find(r)
		var b := book._flat(_rows, TownWindow.row_words(r), "it", int(TownWindow.cfg.album.small), func(): show_row(i))
		b.name = "Row_%d" % i
		b.tooltip_text = "" if i == TownWindow.rows(tid).size() - 1 else str(W().row_tip)
		var mine := i == row
		b.draw.connect(func():
			if mine:
				b.draw_line(Vector2(8, b.size.y - 3), Vector2(b.size.x - 8, b.size.y - 3), TownBookView.ink(0.8), 1.2, true))
