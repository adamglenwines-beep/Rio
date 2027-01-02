class_name CardKit
extends RefCounted
## UI1 (28 Dec 2026): the parts the new dark cards are made of (docs/mockups/new-cards): the frame with its blue head, round
## pictures, the Need and Have rows, the green bar, small square buttons, and the box that opens when one points at something.
## Drawing only: nothing here knows the game. Colours, words and sizes: data/cards.json. Used by the dock card, and meant for the
## production screen, the house card and the store house card too.

static var cfg := {}
static var _fonts := {}
static var _pics := {}
static var _marks := {}


static func ready() -> void:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/cards.json"))


static func col(name: String) -> Color:
	ready()
	return Color(str(cfg.colours.get(name, name)))


## The words under a path such as "why.no_dock".
static func say(path: String) -> String:
	ready()
	var at = cfg.words
	for p in path.split("."):
		at = at[p]
	return str(at)


## weight: 400, 500, 700, 800, or "italic". spaced = wide letters, for headings in capitals.
static func font(weight := "500", spaced := false) -> Font:
	ready()
	var key := weight + ("s" if spaced else "")
	if not _fonts.has(key):
		var v := FontVariation.new()
		v.base_font = load("res://ui/cards/font/%s.woff2" % str(cfg.font[weight]))
		var ts := TextServerManager.get_primary_interface()
		v.opentype_features = {ts.name_to_tag("lnum"): 1, ts.name_to_tag("tnum"): 1}   # figures all of one height and width
		v.spacing_glyph = 1 if spaced else 0
		_fonts[key] = v
	return _fonts[key]


## A picture by its name: ui/cards/pics, with the names in data/cards.json -> pics for what is called otherwise.
static func pic(name: String) -> Texture2D:
	ready()
	var f := str(cfg.pics.get(name, name))
	if not _pics.has(f):
		var path := "res://ui/cards/pics/%s.png" % f
		_pics[f] = load(path) if ResourceLoader.exists(path) else null
	return _pics[f]


## Small drawn marks (IDLE1: "half_load", "lock", "nothing", "no_room", "no_way", "steps", "clock", NUM1: "alert", "not_there" too): "tick", "cross", "close", "pause", "play", "bin", "plus", "minus", "down", "up_house".
static func mark(name: String, colour: String, px: int) -> Texture2D:
	var key := "%s%s%d" % [name, colour, px]
	if not _marks.has(key):
		var c := "#" + col(colour).to_html(false)
		var shapes := {
			"tick": "<path d='M4 13l5 5L20 6' stroke-width='3.6'/>", "cross": "<path d='M5 5l14 14M19 5L5 19' stroke-width='3.6'/>",
			"close": "<circle cx='12' cy='12' r='10.2' stroke-width='1.6'/><path d='M8 8l8 8M16 8l-8 8' stroke-width='2.2'/>",
			"pause": "<path d='M8 4v16M16 4v16' stroke-width='4.4' stroke-linecap='butt'/>", "play": "<path d='M7 4l13 8-13 8z' fill='C' stroke-width='1'/>",
			"bin": "<path d='M3 6.5h18M9 6V3h6v3M5.5 7l1 14h11l1-14' stroke-width='2.2'/>",
			"plus": "<path d='M5 12h14M12 5v14' stroke-width='3.4'/>", "minus": "<path d='M5 12h14' stroke-width='3.4'/>",
			"down": "<path d='M4 8h16l-8 9z' fill='C' stroke-width='0'/>", "right": "<path d='M9 5l7 7-7 7' stroke-width='3'/>", "left": "<path d='M15 5l-7 7 7 7' stroke-width='3'/>",
			"flag": "<path d='M5 21.5V3' stroke-width='2.2'/><path d='M6 3.6c4-2 7 2 14 .2v8.6c-7 1.8-10-2.2-14-.2z' fill='C' stroke-width='1'/>",   # ROUGH1
			"moon": "<path d='M20 14.5A8.6 8.6 0 1 1 9.5 4a7 7 0 0 0 10.5 10.5z' fill='C' stroke-width='1.4'/>",
			"light": "<path d='M9.2 21l1.3-11h3l1.3 11zM8.5 21h7M10.2 9.8h3.6M10.6 9V6.6h2.8V9M12 6.4V4.6M7.6 7.6L3.6 6.4M7.6 9.2l-4 1.6M16.4 7.6l4-1.2M16.4 9.2l4 1.6' stroke-width='1.7'/>",   # LH1: a lit lighthouse
			"half_load": "<path d='M4 6v14h16V6' stroke-width='2.4'/><path d='M5 14h14v5H5z' fill='C' stroke-width='0'/>",   # IDLE1: a crate half full
			"trips": "<path d='M4 9h14M14 4.5L18.5 9 14 13.5M20 16H6M10 11.8L5.5 16 10 20.2' stroke-width='2.3'/>", "crate": "<path d='M4 6h16v13H4zM4 12.5h16M9.3 6v13M14.7 6v13' stroke-width='1.9'/>",
			"lock": "<path d='M5.5 11h13v9.5h-13z' fill='C' stroke-width='1.4'/><path d='M8 11V8a4 4 0 0 1 8 0v3' stroke-width='2.4'/>",
			"nothing": "<path d='M4.5 7.5h15v12h-15z' stroke-width='2.2' stroke-dasharray='3.2 3.4'/>",
			"no_room": "<path d='M4 12v8.5h16V12' stroke-width='2.4'/><path d='M5 14h14v6H5z' fill='C' stroke-width='0'/><path d='M8 3.5l8 6M16 3.5l-8 6' stroke-width='2.4'/>",
			"no_way": "<path d='M2.5 19c4 0 4-6 7-7M14.5 12c3-1 3-7 7-7' stroke-width='2.4'/><path d='M9.5 15.5l5 5M14.5 15.5l-5 5' stroke-width='2.4'/>",
			"alert": "<path d='M12 3.2L22 20.5H2z' fill='C' stroke-width='1.6'/><path d='M12 9.2v5.4M12 17.6v.2' stroke='#23201b' stroke-width='2.4'/>",   # NUM1: families go without
			"not_there": "<path d='M2.5 6.5h9v9h-9zM2.5 10.5h9' stroke-width='2'/><path d='M13.5 11h4M20.5 4v14' stroke-width='2.6'/><path d='M2 21h20' stroke-width='1.6'/>",   # NUM1: a crate that is stopped on its way
			"steps": "<path d='M3 20h5v-5h5v-5h5V5h3.5' stroke-width='2.6'/>",
			"loop": "<path d='M19.5 12a7.5 7.5 0 1 1-2.2-5.3' stroke-width='2.6'/><path d='M18.6 2.8v4.6H14' stroke-width='2.6'/>", "once": "<path d='M4 6v12M8 12h12M15 6.5l5.5 5.5-5.5 5.5' stroke-width='2.8'/>",   # TRADE2: a route sails again and again / a boat sent once
			"clock": "<circle cx='12' cy='12' r='8.8' stroke-width='2.2'/><path d='M12 7v5.4l3.6 2.2' stroke-width='2.2'/>",
			"up_house": "<path d='M3 11.5L12 3.5l9 8M5.8 10.5v10h12.4v-10M12 18v-6M9 14.5l3-3 3 3' stroke-width='2'/>"}
		var svg := "<svg xmlns='http://www.w3.org/2000/svg' width='24' height='24' viewBox='0 0 24 24'><g fill='none' stroke='C' stroke-linecap='round' stroke-linejoin='round'>%s</g></svg>" % str(shapes[name])
		var im := Image.new()
		im.load_svg_from_string(svg.replace("'C'", "'%s'" % c), px * 2.0 / 24.0)   # (twice as fine as it is shown: the screen is scaled up on a big window)
		_marks[key] = ImageTexture.create_from_image(im)
	return _marks[key]


# ---- plain parts ----

static func box_style(fill: String, edge := "", width := 1, pad := 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = col(fill) if fill != "" else Color(0, 0, 0, 0)
	if edge != "":
		s.border_color = col(edge)
		s.set_border_width_all(width)
	s.set_content_margin_all(pad)
	return s


static func label(parent: Node, text: String, size := 20, weight := "500", colour := "ink") -> Label:
	var l := Label.new()
	l.text = text
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_override("font", font(weight))
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col(colour))
	l.add_theme_constant_override("line_spacing", -2)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if parent != null:
		parent.add_child(l)
	return l


## A small heading in capitals ("TO WHICH TOWN").
static func heading(parent: Node, text: String) -> Label:
	var l := label(parent, text.to_upper(), 17, "700", "quiet")
	l.add_theme_font_override("font", font("700", true))
	return l


## The heading on a brown band that the house card uses for its parts.
static func band(parent: Node, text: String) -> Control:
	var p := PanelContainer.new()
	var t := StyleBoxTexture.new()
	t.texture = _fade([col("band"), Color(col("band"), 0.0)])
	t.content_margin_left = 10
	p.add_theme_stylebox_override("panel", t)
	p.custom_minimum_size.y = 30
	parent.add_child(p)
	heading(p, text).add_theme_color_override("font_color", col("ink"))
	return p


static func _fade(colours: Array) -> GradientTexture2D:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array(range(colours.size()).map(func(i): return float(i) / (colours.size() - 1)))
	g.colors = PackedColorArray(colours)
	var t := GradientTexture2D.new()
	t.gradient = g
	t.width = 256
	t.height = 1
	return t


## A thin gold line that fades out at both ends.
static func rule(parent: Node, plain := false) -> Control:
	var r := TextureRect.new()
	var c := col("rule")
	r.texture = _fade([Color(c, 1.0 if plain else 0.0), c, Color(c, 1.0 if plain else 0.0)])
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.custom_minimum_size.y = 1
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(r)
	return r


static func picture(parent: Node, name_or_texture, px := 58, strength := 1.0) -> TextureRect:
	var t := TextureRect.new()
	t.texture = name_or_texture if name_or_texture is Texture2D else pic(str(name_or_texture))
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	t.custom_minimum_size = Vector2(px, px)
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t.modulate.a = strength
	if parent != null:
		parent.add_child(t)
	return t


static func row(parent: Node, gap := 8) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", gap)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if parent != null:
		parent.add_child(h)
	return h


static func column(parent: Node, gap := 8) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", gap)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if parent != null:
		parent.add_child(v)
	return v


static func spacer(parent: Node) -> Control:
	var c := Control.new()
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(c)
	return c


# ---- buttons ----

## A bare button: its look is the four boxes given; what is on it is put in as children (they let the mouse through).
static func bare(parent: Node, name: String, action: Callable, normal: StyleBox, over: StyleBox = null) -> Button:
	var b := Button.new()
	if name != "":
		b.name = name
	b.focus_mode = Control.FOCUS_NONE
	for s in ["normal", "disabled", "focus"]:
		b.add_theme_stylebox_override(s, normal)
	for s in ["hover", "pressed", "hover_pressed"]:
		b.add_theme_stylebox_override(s, over if over != null else normal)
	if action.is_valid():
		b.pressed.connect(action)
	if parent != null:
		parent.add_child(b)
	return b


static func _written(b: Button, text: String, size: int, colour: String) -> Button:
	b.text = text
	b.add_theme_font_override("font", font("800"))
	b.add_theme_font_size_override("font_size", size)
	for s in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color", "font_disabled_color"]:
		b.add_theme_color_override(s, col(colour))
	return b


## The wide bar. sort: "go" = green, it can be done; "no" = dark, it cannot (it does nothing; say why with why()); "gold" = opens something.
static func bar(parent: Node, name: String, text: String, sort: String, action: Callable, high := 54) -> Button:
	var b: Button
	if sort == "go":
		b = bare(parent, name, action, box_style("go", "go_edge", 2), box_style("go_over", "go_edge", 2))
	elif sort == "gold":
		b = bare(parent, name, action, box_style("gold_wash", "gold", 1), box_style("picked", "gold", 2))
	else:
		b = bare(parent, name, Callable(), box_style("well", "edge_dim", 2))
		b.disabled = true
	_written(b, text, 22, {"go": "white", "gold": "gold"}.get(sort, "off"))
	b.custom_minimum_size.y = high
	return b


## A dark button with a thin edge and words on it ("Show me").
static func small(parent: Node, name: String, text: String, action: Callable, colour := "ink", on := true) -> Button:
	var b := bare(parent, name, action if on else Callable(), box_style("well", "edge" if on else "edge_dim", 1, 0), box_style("over", "gold", 1) if on else null)
	_written(b, text, 20, colour if on else "off")
	for s in ["normal", "hover", "pressed", "disabled", "focus", "hover_pressed"]:
		var sb := b.get_theme_stylebox(s) as StyleBoxFlat
		sb.content_margin_left = 20
		sb.content_margin_right = 20
	b.custom_minimum_size.y = 50
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.disabled = not on
	return b


## A square button with a drawn mark on it: "minus", "plus", "pause", "play", "bin".
static func square(parent: Node, name: String, sign: String, action: Callable, on := true, px := 44, colour := "ink") -> Button:
	var b := bare(parent, name, action if on else Callable(), box_style("well", "edge" if on else "edge_dim"), box_style("over", "gold") if on else null)
	b.custom_minimum_size = Vector2(px, px)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.disabled = not on
	var t := picture(b, mark(sign, colour if on else "edge_dim", 20), 20)
	t.position = Vector2(px - 20, px - 20) * 0.5
	return b


## A choice with a picture and a word under it, lit when it is the one ("Gozzo"). on = false: grey.
static func choice(parent: Node, name: String, picture_name: String, text: String, lit: bool, action: Callable, on := true, size := Vector2(122, 92), px := 62) -> Button:
	var b := bare(parent, name, action if on else Callable(), box_style("gold_wash" if lit else "", "gold" if lit else ("edge" if on else "edge_dim"), 2), box_style("over", "gold", 2) if on else null)
	b.custom_minimum_size = size
	b.disabled = not on
	var v := column(b, 0)
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	picture(v, picture_name, px, 1.0 if on else 0.35).size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	if text != "":
		var l := label(v, text, 18, "700", "ink" if on else "off")
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return b


## A line to choose, with a dot at its left (which town).
static func choice_line(parent: Node, name: String, text: String, lit: bool, action: Callable, on := true, high := 46) -> Button:
	var b := bare(parent, name, action if on else Callable(), box_style("gold_wash" if lit else "", "gold" if lit else ("edge" if on else "edge_dim"), 2), box_style("over", "gold", 2) if on else null)
	b.custom_minimum_size.y = high
	b.disabled = not on
	b.clip_contents = true
	var h := row(b, 10)
	h.set_anchors_preset(Control.PRESET_FULL_RECT)
	h.offset_left = 13
	var dot := Panel.new()
	var s := box_style("gold" if lit else "", "gold" if lit else ("edge" if on else "edge_dim"), 2)
	s.set_corner_radius_all(9)
	dot.add_theme_stylebox_override("panel", s)
	dot.custom_minimum_size = Vector2(18, 18)
	dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(dot)
	label(h, text, 20, "700", "ink" if on else "off")
	return b


## A round picture. state: "met" = whole gold ring, "not" = broken red ring, "low" = amber ring, "plain" = a thin quiet ring, "add" = a gold +.
## count = the small number at its foot ("" = none).
static func round_pic(parent: Node, name: String, picture_name: String, state: String, action := Callable(), count := "", px := 46) -> Button:
	var b := bare(parent, name, action, StyleBoxEmpty.new())
	b.custom_minimum_size = Vector2(px, px)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var c: Color = {"met": col("gold"), "not": col("no_ring"), "low": col("wait"), "plain": col("edge"), "add": col("gold")}[state]
	var tex: Texture2D = mark("plus", "gold", 20) if state == "add" else pic(picture_name)
	b.draw.connect(func() -> void:
		var m := b.size * 0.5
		var r := minf(m.x, m.y) - 1.5
		b.draw_circle(m, r, Color(c, 0.12))
		if state == "not":
			for i in 14:
				b.draw_arc(m, r, TAU * i / 14.0, TAU * (i + 0.6) / 14.0, 6, c, 2.0, true)
		else:
			b.draw_arc(m, r, 0.0, TAU, 48, c, 2.0, true)
		if tex != null:
			var s := Vector2.ONE * (20.0 if state == "add" else px - 8.0)
			b.draw_texture_rect(tex, Rect2(m - s * 0.5, s), false, Color(1, 1, 1, 0.5 if state == "not" else 1.0))
		if count != "":
			var f := font("800")
			var w := f.get_string_size(count, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
			var plate := StyleBoxFlat.new()
			plate.bg_color = Color(col("glass"), 1.0)
			plate.set_corner_radius_all(10)
			var q := Rect2(b.size.x - maxf(20.0, w + 8.0) + 7.0, b.size.y - 15.0, maxf(20.0, w + 8.0), 20.0)
			plate.draw(b.get_canvas_item(), q)
			b.draw_string(f, q.position + Vector2((q.size.x - w) * 0.5, 15.5), count, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, c))
	return b


# ---- Need and Have ----

## rows: [{"pic", "name", "need": int, "have": int}] (or "ok": bool where it is not have >= need). Returns true when nothing is missing.
## have_colour etc. as in the mock-up: a green tick or a red cross, the picture, the name, and the two numbers in columns of their own.
static func need_have(parent: Node, rows: Array, wide := 60) -> bool:
	var g := GridContainer.new()
	g.columns = 5
	g.add_theme_constant_override("h_separation", 10)
	g.add_theme_constant_override("v_separation", 2)
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(g)
	var all := true
	for t in ["", "", "", "Need", "Have"]:
		var l := label(g, t, 18, "500", "quiet")
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for r in rows:
		var ok := bool(r.get("ok", int(r.have) >= int(r.need)))
		all = all and ok
		picture(g, mark("tick" if ok else "cross", "good" if ok else "bad", 22), 22)
		picture(g, str(r.pic), 44)
		label(g, str(r.name), 20, "500").size_flags_horizontal = Control.SIZE_EXPAND_FILL
		for k in ["need", "have"]:
			var n := label(g, str(int(r[k])), 23, "800", "ink" if ok or k == "need" else "bad")
			n.name = k.capitalize() + "_" + str(r.pic)
			n.custom_minimum_size.x = wide
			n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return all


## A line of a box: a picture, a word and a value at the right.
static func fact(parent: Node, picture_name: String, name: String, value: String, colour := "ink") -> HBoxContainer:
	var h := row(parent, 10)
	h.custom_minimum_size.y = 36
	if picture_name != "":
		picture(h, picture_name, 34)
	label(h, name, 20, "500", colour if colour != "ink" else "quiet")
	spacer(h)
	label(h, value, 20, "800", colour)
	return h


## UI3: a head of two lines (house card, store house card): the name in capitals with a word beside it, and the level in gold under it. Where the two do not fit on a line of `wide` the word stands beside the level.
static func head_two(parent: Node, title: String, beside: String, under: String, close: Callable, wide := 400.0) -> void:
	var head := PanelContainer.new()
	head.name = "Head"
	head.add_theme_stylebox_override("panel", _head_style())
	head.custom_minimum_size.y = 62
	parent.add_child(head)
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 16)
	m.add_theme_constant_override("margin_right", 6)
	head.add_child(m)
	var h := row(m, 0)
	var v := column(h, 0)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	var top := row(v, 10)
	var t := label(top, title.to_upper(), 22, "800")
	t.name = "CardTitle"
	t.add_theme_font_override("font", font("800", true))
	var low := row(v, 10)
	var u := label(low, under.to_upper(), 17, "700", "gold")
	var whole := font("800", true).get_string_size(title.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x + font("italic").get_string_size(beside, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x + 10.0
	var b := label(top if whole <= wide - 80.0 else low, beside, 18, "italic", "tab")
	b.name = "CardTown"
	b.clip_text = true
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	u.name = "LevelOf"
	u.add_theme_font_override("font", font("700", true))
	close_button(h, "CardClose", close)


## UI3: the level as diamonds: filled up to n, empty up to `of`, dim beyond `most` (what this one cannot reach).
static func pips(parent: Node, n: int, of: int, most: int) -> Control:
	var c := Control.new()
	c.name = "Pips"
	c.custom_minimum_size = Vector2(of * 27.0, 24)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(func() -> void:
		for i in of:
			var m := Vector2(12.0 + i * 27.0, 12.0)
			var q := PackedVector2Array([m + Vector2(0, -9), m + Vector2(9, 0), m + Vector2(0, 9), m + Vector2(-9, 0)])
			if i < n:
				c.draw_colored_polygon(q, col("gold"))
			q.append(q[0])
			c.draw_polyline(q, col("gold") if i < most else col("edge_dim"), 2.0, true))
	parent.add_child(c)
	return c


## UI3: a line with a box to tick. The whole line is the button.
static func tick_line(parent: Node, name: String, text: String, on: bool, action: Callable) -> Button:
	var b := bare(parent, name, action, StyleBoxEmpty.new(), box_style("over"))
	b.custom_minimum_size.y = 32
	b.set_meta(&"on", on)
	var h := row(b, 9)
	h.set_anchors_preset(Control.PRESET_FULL_RECT)
	var p := Panel.new()
	p.add_theme_stylebox_override("panel", box_style("gold_wash" if on else "well", "gold" if on else "edge", 1))
	p.custom_minimum_size = Vector2(22, 22)
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(p)
	if on:
		picture(p, mark("tick", "gold", 16), 16).position = Vector2(3, 3)
	label(h, text, 18, "500", "ink" if on else "quiet")
	return b


# ---- the frame ----

## A whole card: the blue head with its title, the pages' names and the round close button; an empty body under it.
## tabs: [[id, words]]; close and on_tab(id) are called. Returns {"root": Control, "body": Control (fills what is under the head), "title": Label, "tabs": {id: Button}}.
static func frame(size: Vector2, title: String, tabs := [], now := "", on_tab := Callable(), close := Callable()) -> Dictionary:
	var root := PanelContainer.new()
	root.custom_minimum_size = size
	var g := box_style("glass")
	g.shadow_color = Color(0, 0, 0, 0.4)
	g.shadow_size = 22
	g.shadow_offset = Vector2(0, 10)
	root.add_theme_stylebox_override("panel", g)
	var v := column(root, 0)
	var head := PanelContainer.new()
	head.name = "Head"
	head.add_theme_stylebox_override("panel", _head_style())
	head.custom_minimum_size.y = 64
	v.add_child(head)
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 24)
	m.add_theme_constant_override("margin_right", 12)
	head.add_child(m)
	var h := row(m, 0)
	var t := label(h, title.to_upper(), 26, "800")
	t.add_theme_font_override("font", font("800", true))
	spacer(h)
	var by := {}
	for tb in tabs:
		var b := bare(h, "Tab_" + str(tb[0]), on_tab.bind(str(tb[0])) if on_tab.is_valid() else Callable(), StyleBoxEmpty.new())
		_written(b, str(tb[1]).to_upper(), 20, "gold" if str(tb[0]) == now else "tab")
		b.add_theme_color_override("font_hover_color", col("white"))
		b.add_theme_font_override("font", font("700", true))
		b.custom_minimum_size = Vector2(b.get_minimum_size().x + 46, 44)
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		by[str(tb[0])] = b
	var x := close_button(h, "CardClose", close)
	x.custom_minimum_size = Vector2(52, 44)
	var body := Control.new()
	body.name = "Body"
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(body)
	return {"root": root, "body": body, "title": t, "tabs": by}


## UI2: a name in a card's head (or, thin = true, a number with a gold line under it when it is the one: how many weeks a graph shows).
static func head_tab(parent: Node, name: String, text: String, lit: bool, action: Callable, thin := false) -> Button:
	var under := StyleBoxEmpty.new() as StyleBox
	if thin and lit:
		var u := box_style("", "gold")
		u.set_border_width_all(0)
		u.border_width_bottom = 2
		under = u
	var b := bare(parent, name, action, under)
	_written(b, text if thin else text.to_upper(), 20, "gold" if lit else ("edge" if thin else "tab"))
	if thin and not lit:
		b.add_theme_color_override("font_color", col("quiet"))
	b.add_theme_color_override("font_hover_color", col("white"))
	b.add_theme_font_override("font", font("700", not thin))
	b.custom_minimum_size = Vector2(maxf(44.0, b.get_minimum_size().x + 26.0) if thin else tab_wide(text), 44)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return b


## How wide such a name is.
static func tab_wide(text: String) -> float:
	return font("700", true).get_string_size(text.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x + 36.0


static func close_button(parent: Node, name: String, action: Callable) -> Button:
	var b := bare(parent, name, action, StyleBoxEmpty.new())
	b.custom_minimum_size = Vector2(44, 44)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.icon = mark("close", "white", 24)
	b.expand_icon = true
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.add_theme_constant_override("icon_max_width", 24)
	b.add_theme_color_override("icon_normal_color", Color(1, 1, 1, 0.9))
	b.add_theme_color_override("icon_hover_color", col("gold"))
	return b


## The head's blue with its pale scales.
static func _head_style() -> StyleBox:
	if not _marks.has("head"):
		var svg := "<svg xmlns='http://www.w3.org/2000/svg' width='28' height='14'><rect width='28' height='14' fill='#%s'/><path d='M0 14a14 14 0 0 1 28 0M7 14a7 7 0 0 1 14 0' fill='none' stroke='#fff' stroke-opacity='.09' stroke-width='1.5'/></svg>" % col("head").to_html(false)
		var im := Image.new()
		im.load_svg_from_string(svg, 1.0)
		_marks["head"] = ImageTexture.create_from_image(im)
	var s := StyleBoxTexture.new()
	s.texture = _marks["head"]
	s.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	s.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	return s


## A box of its own over a card ("Order a boat"): a heading, a close button, and a column to fill.
static func over_box(parent: Node, name: String, title: String, wide: float, close: Callable) -> VBoxContainer:
	var p := PanelContainer.new()
	p.name = name
	var s := box_style("box", "", 0, 18)
	s.content_margin_top = 12
	s.shadow_color = Color(0, 0, 0, 0.45)
	s.shadow_size = 18
	p.add_theme_stylebox_override("panel", s)
	p.custom_minimum_size.x = wide
	parent.add_child(p)
	var v := column(p, 12)
	var h := row(v)
	label(h, title, 24, "800")
	spacer(h)
	close_button(h, "Close" + name, close)
	var r := rule(v, true)
	r.modulate.a = 0.6
	return v


# ---- pointing ----

## Pointing at `c` opens a small box beside it; fill(v: VBoxContainer) puts the lines in. It goes when the mouse leaves. The box is put on the nearest
## parent that has the meta "hover_host" (the card itself), so that it lies over everything else and never beyond its edge.
static func hover(c: Control, fill: Callable, wide := 0.0) -> void:
	c.mouse_entered.connect(func() -> void: _open_hover(c, fill, wide, false))
	c.mouse_exited.connect(func() -> void: _close_hover(c))
	c.tree_exiting.connect(func() -> void: _close_hover(c))
	if c is Button:                                           # what a click opens is not covered by it
		(c as Button).button_down.connect(func() -> void: _close_hover(c))


## The same for a reason: a red cross and two or three words (why something is grey).
static func why(c: Control, words: String) -> void:
	c.set_meta(&"why", words)
	c.mouse_entered.connect(func() -> void: _open_hover(c, func(v: VBoxContainer):
		var h := row(v, 8)
		picture(h, mark("cross", "bad", 22), 22)
		label(h, words, 20, "800", "bad"), 0.0, true))
	c.mouse_exited.connect(func() -> void: _close_hover(c))
	c.tree_exiting.connect(func() -> void: _close_hover(c))


## The same for a few plain words (what a button without words does).
static func tip(c: Control, words: String) -> void:
	hover(c, func(v: VBoxContainer): label(v, words, 20, "700"))


static func _host(c: Node) -> Control:
	var n := c.get_parent()
	while n != null:
		if n.has_meta(&"hover_host"):
			return n.get_meta(&"hover_host") if n.get_meta(&"hover_host") is Control else n as Control   # (a container would stretch the box over all of itself: it names a plain sheet that lies over it)
		n = n.get_parent()
	return null


static func _close_hover(c: Control) -> void:
	var host := _host(c)
	var b: Control = host.get_node_or_null("HoverBox") if host != null else null
	if b != null and b.get_meta(&"of", 0) == c.get_instance_id():
		b.visible = false                                        # (not taken out here: `c` may be going at this very moment)
		b.name = "HoverGone"
		b.queue_free()


static func _open_hover(c: Control, fill: Callable, wide: float, red: bool) -> void:
	var host := _host(c)
	if host == null:
		return
	var old := host.get_node_or_null("HoverBox")
	if old != null:
		host.remove_child(old)
		old.queue_free()
	var p := PanelContainer.new()
	p.name = "HoverBox"
	p.set_meta(&"of", c.get_instance_id())
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.z_index = 20
	var s := box_style("box", "bad" if red else "edge", 2 if red else 1, 0)
	s.bg_color.a = 1.0
	s.content_margin_left = 12 if red else 16
	s.content_margin_right = 14 if red else 16
	s.content_margin_top = 6 if red else 10
	s.content_margin_bottom = 6 if red else 10
	s.shadow_color = Color(0, 0, 0, 0.5)
	s.shadow_size = 10
	p.add_theme_stylebox_override("panel", s)
	p.custom_minimum_size.x = wide
	host.add_child(p)
	var v := column(p, 2)
	fill.call(v)
	if v.get_child_count() == 0:
		host.remove_child(p)
		p.queue_free()
		return
	p.reset_size()
	var at := c.get_global_rect()
	var room := host.get_global_rect()
	var k := at.size / c.size if c.size.x > 0.0 and c.size.y > 0.0 else Vector2.ONE    # (the screen's own scale)
	var r := Rect2((at.position - room.position) / k, c.size)
	var q := Vector2(r.end.x + 8.0, r.position.y + (r.size.y - p.size.y) * 0.5)          # to its right, else to its left, else under or over it
	if r.size.y <= 60.0 and r.size.x <= 60.0 and r.position.y - 8.0 - p.size.y > 6.0:     # (a small button has others beside it: over it)
		q = Vector2(clampf(r.get_center().x - p.size.x * 0.5, 6.0, host.size.x - p.size.x - 6.0), r.position.y - 8.0 - p.size.y)
	elif q.x + p.size.x > host.size.x - 6.0:
		q = Vector2(r.position.x - 8.0 - p.size.x, q.y)
	if q.x < 6.0 or r.size.x > host.size.x * 0.5:
		q = Vector2(r.get_center().x - p.size.x * 0.5, r.end.y + 8.0)
		if q.y + p.size.y > host.size.y - 6.0:
			q.y = r.position.y - 8.0 - p.size.y
	p.position = Vector2(clampf(q.x, 6.0, maxf(6.0, host.size.x - p.size.x - 6.0)), clampf(q.y, 6.0, maxf(6.0, host.size.y - p.size.y - 6.0))).round()
