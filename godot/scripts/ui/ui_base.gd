@abstract
extends CanvasLayer
## The game's screen, lowest part (ARCH2, out of game_ui.gd): the variables its files share, its pictures, colours and styles, and the list of what a lower file asks of a higher one.
## The screen (scripts/game_ui.gd, class GameUI) is one object in several files, each built on the one before, from this one up to game_ui.gd:
##   ui_base   what they share (this file)
##   ui_bar    the top bar: its pictures and numbers, the clock, the speed buttons, what it says under the mouse
##   ui_menu   the Menu: saves, sound and music, credits, the map layers, the Test tools window
##   game_ui   the class itself: the goal box, the tool bar and the row above it, messages, the pop-up, the round buttons by a plot, each picture
## So any of them may call any other as before, and from outside there is only GameUI.

static var cfg := {}
var production: ProductionUI            # P2: the production screen
static var icon_list := {}


## The picture called `name` (data/icons.json, top_bar or build_cards), or null when there is none.
static func icon(name: String) -> Texture2D:
	ready()
	if icon_list.is_empty():
		var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/icons.json"))
		for set_name in ["top_bar", "build_cards"]:
			for k in d[set_name]:
				icon_list[k] = str(d[set_name][k].file)
	if not icon_list.has(name) or not ResourceLoader.exists(icon_list[name]):
		return null
	return preload("res://scripts/pictures_ahead.gd").have(icon_list[name])


## Put a picture on a button: beside the text (top = false) or above it (a card).
static func set_icon(b: Button, name: String, width: int, top := false) -> void:
	var t := icon(name)
	if t == null:
		return
	b.icon = t
	b.expand_icon = true
	b.add_theme_constant_override("icon_max_width", width)
	if top:
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP


static func ready() -> void:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/ui.json"))


static func col(name: String, alpha := 1.0) -> Color:
	ready()
	var c: Array = cfg.colours[name]
	return Color(c[0], c[1], c[2], alpha)


## How strongly two colours differ, by the usual rule (1 = the same, 21 = black on white).
static func contrast(a: Color, b: Color) -> float:
	var lum := func(c: Color) -> float:
		var f := func(v: float) -> float:
			return v / 12.92 if v <= 0.03928 else pow((v + 0.055) / 1.055, 2.4)
		return 0.2126 * f.call(c.r) + 0.7152 * f.call(c.g) + 0.0722 * f.call(c.b)
	var la: float = lum.call(a)
	var lb: float = lum.call(b)
	return (maxf(la, lb) + 0.05) / (minf(la, lb) + 0.05)


static func panel_style(border := false) -> StyleBoxFlat:
	ready()
	var sb := StyleBoxFlat.new()
	sb.bg_color = col("panel", float(cfg.colours.panel_alpha))
	sb.set_corner_radius_all(5)
	sb.set_content_margin_all(10)
	if border:
		sb.border_color = col("accent")
		sb.set_border_width_all(1)
	return sb


static func style_label(l: Label, kind := "text") -> Label:
	ready()
	l.begin_bulk_theme_override()                              # (tool stops: one change of looks, not one after the other: each has the words set again)
	l.add_theme_color_override("font_color", col(kind if kind != "big" else "heading"))
	l.add_theme_font_size_override("font_size", int(cfg.sizes[kind if cfg.sizes.has(kind) else "text"]))
	l.end_bulk_theme_override()
	return l


static func style_button(b: Button, chosen := false) -> Button:
	ready()
	b.begin_bulk_theme_override()
	for state in ["normal", "hover", "pressed", "disabled", "focus"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = col("raised_hover" if state == "hover" or state == "pressed" else "raised")
		sb.set_corner_radius_all(4)
		sb.content_margin_left = 12
		sb.content_margin_right = 12
		sb.content_margin_top = 6
		sb.content_margin_bottom = 6
		if chosen:
			sb.border_color = col("accent")
			sb.set_border_width_all(2)
		b.add_theme_stylebox_override(state, sb)
	b.add_theme_color_override("font_color", col("text"))
	b.add_theme_color_override("font_hover_color", col("text"))
	b.add_theme_color_override("font_pressed_color", col("heading"))
	b.add_theme_color_override("font_disabled_color", col("quiet"))
	b.add_theme_font_size_override("font_size", int(cfg.sizes.text))
	b.end_bulk_theme_override()
	b.focus_mode = Control.FOCUS_NONE
	return b


func _button(parent: Control, text: String, tip: String, action: Callable) -> Button:
	var b := style_button(Button.new())
	b.text = text
	b.tooltip_text = tip
	b.pressed.connect(action)
	parent.add_child(b)
	return b


## Long words broken into lines for a tip (Godot's own tips never wrap).
static func wrap_tip(t: String) -> String:
	var out := PackedStringArray()
	for para in t.split("\n"):
		var line := ""
		for w in para.split(" "):
			if line != "" and line.length() + w.length() + 1 > int(cfg.bar.wrap):
				out.append(line)
				line = w
			else:
				line = w if line == "" else line + " " + w
		out.append(line)
	return "\n".join(out)


## A square picture button's look: a thin frame, lit when chosen. tint: colour a line picture (the models' pictures keep theirs).
static func square_style(b: Button, chosen: bool, tint: bool) -> void:
	for state in ["normal", "hover", "pressed", "disabled", "focus"]:
		var sb := StyleBoxFlat.new()
		var over: bool = state == "hover" or state == "pressed"
		sb.bg_color = col("accent") if chosen else col("raised_hover" if over else "raised")
		sb.border_color = col("accent", 1.0 if chosen or over else 0.45)
		sb.set_border_width_all(1)
		sb.set_corner_radius_all(6)
		sb.set_content_margin_all(4)
		b.add_theme_stylebox_override(state, sb)
	if tint:
		var c := col("panel") if chosen else col("text")
		for n in ["icon_normal_color", "icon_hover_color", "icon_pressed_color", "icon_hover_pressed_color"]:
			b.add_theme_color_override(n, c)


## A trade's tip; Y2 (26 Dec 2026): for a fishing family with the line on where its boat lies.
static func use_tip(use: String) -> String:
	var t := str(Uses.cfg.uses[use].get("tip", ""))
	return t + (" " + Berthing.words("beach") if use == "fishing" else "")


## Y2 (26 Dec 2026): what a dock, a pier, a quay or a slipway means for a fishing boat, as a line of its own in its tip.
static func berth_tip(k: String) -> String:
	var t := Berthing.words(k)
	return "\n" + wrap_tip(t) if t != "" else ""


## Plan T3: the good a bar item stands for when it is tracked on the map ("" = it cannot be).
## The good a picture on the bar stands for. RC5: with Real carrying the generic food picture is all food (it was fish).
static func bar_good(id: String) -> String:
	return "food" if id == "food" and RealCarry.on else str(cfg.production.bar_goods.get(id, id))


## How far down the clock's plate reaches: what drops from the top right opens under it.
static func under_clock() -> float:
	return float(cfg.sizes.bar_height) + float(cfg.speed.plate)


@abstract func _fit_panels() -> void
@abstract func _need_count(need: String) -> Array
@abstract func _need_share(need: String) -> float
@abstract func _of_town() -> String
@abstract func detail(id: String) -> String
@abstract func open_menu() -> void
@abstract func toast(text: String) -> void
@abstract func update() -> void
