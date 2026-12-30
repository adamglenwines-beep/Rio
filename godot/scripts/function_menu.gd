class_name FunctionMenu
extends HBoxContainer
## O17 (28 Dec 2026, Adam: "smaller building functions menu ... icons that you can hover over"): the house functions
## as small coloured squares in two short rows, in groups by level, with small house marks above each group.
## Numbers, order and words: data/ui.json function_menu. Drawing and clicks only: PlotField, Uses and Trades decide.
## With no house chosen a square is a brush (drag over houses). With a house chosen it is for that house: the one it
## has is lit, those it cannot be are dimmed, and hovering says why.
## It is made once and kept, so that a card stays open while the town's numbers change.

var field: PlotField
var ui: GameUI
var squares := {}                         # function -> Button
var one: Button                           # back from the brush to looking at one house
var card: PanelContainer
var _card_box: VBoxContainer
var _over := ""                           # what the mouse is on: a function, "one", or ""
var _card_says := ""                      # what the card was last filled with


static func C() -> Dictionary:
	GameUI.ready()
	return GameUI.cfg.function_menu


## The groups from left to right: [functions of the group], only those the game offers; one that no group names goes last.
static func groups(offered: Array) -> Array:
	var out := []
	var named := {}
	for g in C().levels:
		var l := []
		for f in g:
			named[f] = true
			if offered.has(f):
				l.append(f)
		out.append(l)
	for f in offered:
		if not named.has(f):
			out[-1].append(f)
	return out


## Why house `h` cannot be `use`, in a few words ("" if it can).
static func short_why(h: Dictionary, use: String) -> String:
	if Uses.can(h, use) == "":
		return ""
	var W: Dictionary = C().words
	var no := str((C().cards.get(use, {}) as Dictionary).get("no", ""))
	var T: Dictionary = Trades.cfg.trades.get(use, {}) if Trades.cfg.trades.get(use) is Dictionary else {}
	var near: Dictionary = h.get("near", {})
	if T.has("near") and float(near.get(T.near, INF)) > float(T.near_within):
		return str(W.bad_terrace) if bool(T.get("planted", false)) and Trades.lack_words(use, near) != "" else no
	if T.has("shore_within"):
		return str(W.no_sea)
	return no


## How many houses of the town have each function: a home counts once a family lives in it, any other once it is given.
static func counts(houses: Array, tid: int) -> Dictionary:
	var out := {}
	for h in houses:
		if h.kind == "annex" or (Towns.on and int(h.get("town", 0)) != tid):
			continue
		var u := str(h.get("use", "home"))
		if int(Play.homes.get(Play.plot_id(h), 0)) > 0 or (u != "home" and Play.is_approved(h)):
			out[u] = int(out.get(u, 0)) + 1
	return out


static func picture(use: String) -> Texture2D:
	var p := "res://ui/icons/functions/%s.png" % use
	if ResourceLoader.exists(p):
		return load(p)
	return GameUI.icon(str(GameUI.cfg.icons.jobs.get(use, "")))


var asked := ""                         # WHY2: the work that would mend what the player clicked on: its square is marked until a house or a square is clicked


func setup(ui_: GameUI) -> void:
	ui = ui_
	field = ui.field
	name = "FunctionMenu"
	alignment = BoxContainer.ALIGNMENT_CENTER
	add_theme_constant_override("separation", int(C().group_gap))
	var side := float(C().square)
	one = Button.new()
	one.name = "OneHouse"
	one.icon = load("res://ui/tools/pick.svg")
	_plain(one, side)
	one.pressed.connect(func():
		field.set_tool("use")
		ui.update())
	_hovers(one, "one")
	var lone := _group(0)
	lone.get_child(1).add_child(one)
	var n := 0
	for g in groups(field.function_list()):
		n += 1
		if (g as Array).is_empty():
			continue
		var box := _group(n)
		var grid := GridContainer.new()
		grid.columns = maxi(1, ceili(g.size() / float(C().rows)))
		grid.add_theme_constant_override("h_separation", int(C().gap))
		grid.add_theme_constant_override("v_separation", int(C().gap))
		box.get_child(1).add_child(grid)
		for f in g:
			var b := Button.new()
			b.name = "Brush_" + str(f)
			b.icon = picture(f)
			_plain(b, side)
			b.pressed.connect(press.bind(str(f)))
			_hovers(b, str(f))
			var num := Label.new()
			num.name = "Count"
			num.mouse_filter = Control.MOUSE_FILTER_IGNORE
			num.add_theme_font_size_override("font_size", int(C().count))
			num.add_theme_color_override("font_color", Color.WHITE)
			var sb := StyleBoxFlat.new()
			sb.bg_color = Color(GameUI.col("panel"), 0.92)
			sb.set_corner_radius_all(4)
			sb.content_margin_left = 3
			sb.content_margin_right = 3
			num.add_theme_stylebox_override("normal", sb)
			num.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE)
			num.grow_horizontal = Control.GROW_DIRECTION_BEGIN
			num.grow_vertical = Control.GROW_DIRECTION_BEGIN
			b.add_child(num)
			squares[str(f)] = b
			grid.add_child(b)
	card = PanelContainer.new()
	card.name = "FunctionCard"
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_theme_stylebox_override("panel", GameUI.panel_style())
	card.visible = false
	_card_box = VBoxContainer.new()
	_card_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(_card_box)
	ui.add_child(card)
	visible = false


## One group: its house marks (none for the pointer), and below them room for its squares.
func _group(level: int) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.name = "Level%d" % level
	v.add_theme_constant_override("separation", 3)
	var marks := Control.new()
	marks.name = "Marks"
	marks.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var s := float(C().mark)
	marks.custom_minimum_size = Vector2(0, s)
	marks.draw.connect(func():
		var gap := s * 0.35
		var x := (marks.size.x - level * s - (level - 1) * gap) * 0.5
		for i in level:
			var o := Vector2(x + i * (s + gap), 0)
			marks.draw_colored_polygon(PackedVector2Array([o + Vector2(0, s * 0.5), o + Vector2(s * 0.5, 0), o + Vector2(s, s * 0.5), o + Vector2(s * 0.84, s * 0.5),
				o + Vector2(s * 0.84, s), o + Vector2(s * 0.16, s), o + Vector2(s * 0.16, s * 0.5)]), GameUI.col("heading")))
	v.add_child(marks)
	var room := CenterContainer.new()
	room.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(room)
	add_child(v)
	return v


func _plain(b: Button, side: float) -> void:
	b.expand_icon = true
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.vertical_icon_alignment = VERTICAL_ALIGNMENT_CENTER
	b.add_theme_constant_override("icon_max_width", int(C().picture))
	b.add_theme_color_override("icon_disabled_color", Color.WHITE)
	b.custom_minimum_size = Vector2(side, side)
	b.focus_mode = Control.FOCUS_NONE


func _hovers(b: Button, id: String) -> void:
	b.mouse_entered.connect(func():
		_over = id
		_show_card())
	b.mouse_exited.connect(func():
		if _over == id:
			_over = ""
			_show_card())


## A square is clicked: the chosen house becomes it; with no house chosen it is the brush, and once more puts the brush down.
func press(use: String) -> void:
	asked = ""
	if field.tool == "use" and field.picked_house() != null:
		field.choose_function(use)
	elif field.tool == "paint" and field.brush_use == use:
		field.set_tool("use")
	else:
		field.brush_use = use
		field.set_tool("paint")
	ui.update()


## The line above the squares.
func hint() -> String:
	if field.note != "":
		return field.note
	var W: Dictionary = C().words
	return str(W.hint_brush if field.tool == "paint" else (W.hint_house if field.picked_house() != null else W.hint_one))


## Every look of the screen (twice a second and after each click): which is lit, which are dimmed, how many houses.
func refresh() -> void:
	visible = field.tool == "use" or field.tool == "paint"
	if not visible or field.picked_house() == null:
		asked = ""
	if not visible:
		_over = ""
		_show_card()
		return
	var h = field.picked_house() if field.tool == "use" else null
	var now := counts(field.plots.houses, Towns.active if Towns.on else 0)
	_look(one, "", field.tool == "use" and h == null, false)
	for f in squares:
		var b: Button = squares[f]
		var lit: bool = str(h.get("use", "home")) == f if h != null else (field.tool == "paint" and field.brush_use == f)
		_look(b, f, lit, h != null and not lit and Uses.can(h, f) != "")
		var num: Label = b.get_node("Count")
		num.text = str(int(now.get(f, 0)))
		num.visible = int(now.get(f, 0)) > 0
	_show_card()


func _look(b: Button, use: String, lit: bool, no: bool) -> void:
	var here := use != "" and use == asked
	var key := "%s|%s|%s" % [lit, no, here]
	lit = lit or here
	if str(b.get_meta("look", "")) == key:
		return
	b.set_meta("look", key)
	b.disabled = no
	b.modulate = Color(1, 1, 1, float(C().dim)) if no else Color.WHITE
	var c := GameUI.col("raised") if use == "" else Trades.key_colour(use)
	for st in ["normal", "hover", "pressed", "disabled"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = c.lightened(0.18) if st == "hover" else c
		sb.set_corner_radius_all(6)
		sb.set_content_margin_all(2)
		sb.set_border_width_all(int(C().edge) if lit else 1)
		sb.border_color = Color(1.0, 0.98, 0.9) if lit or st == "hover" else c.darkened(0.45)
		if lit:                                                # a glow round the bright edge, so that it stands out on the pale squares too
			sb.shadow_color = GameUI.col("accent")
			sb.shadow_size = 3
		b.add_theme_stylebox_override(st, sb)


## The small card above the square the mouse is on.
func _show_card() -> void:
	if card == null:
		return
	if _over == "" or not visible:
		card.visible = false
		_card_says = ""
		return
	var b: Button = one if _over == "one" else squares[_over]
	var h = field.picked_house() if field.tool == "use" else null
	var no := short_why(h, _over) if h != null and _over != "one" else ""
	var grow: Dictionary = Trades.growing(_over, h.get("near", {})) if h != null and no == "" and Trades.planted(_over) else {}      # GROW1: he can, but the trees bear nothing yet
	var key := _over + "|" + no + str(grow.get("left", ""))
	if key != _card_says:
		_card_says = key
		for c in _card_box.get_children():
			_card_box.remove_child(c)
			c.queue_free()
		var K: Dictionary = {"name": C().words.one, "line": C().words.one_line} if _over == "one" else C().cards.get(_over, {"name": str(Uses.cfg.uses[_over].one).capitalize()})
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		_card_box.add_child(row)
		var nm := GameUI.style_label(Label.new(), "heading")
		nm.text = str(K.name)
		row.add_child(nm)
		for p in K.get("from", []):
			_small(row, str(p))
		if not (K.get("to", []) as Array).is_empty():
			var arrow := GameUI.style_label(Label.new(), "quiet")
			arrow.text = "→"
			row.add_child(arrow)
			for p in K.to:
				_small(row, str(p))
		var line := no if no != "" else str(K.get("line", "")) if grow.is_empty() else TerraceTool.grow_words(str(Trades.cfg.trades[_over].near), {"bears": 0.0, "left": grow.left})
		if line != "":
			var l := GameUI.style_label(Label.new(), "quiet")
			l.name = "Line"
			l.text = line
			if no != "":
				l.add_theme_color_override("font_color", GameUI.col("problem"))
			_card_box.add_child(l)
	card.visible = true
	card.reset_size()
	var view := get_viewport().get_visible_rect().size
	var r := b.get_global_rect()
	card.position = Vector2(clampf(r.get_center().x - card.size.x * 0.5, 8.0, view.x - card.size.x - 8.0), ui.strip.global_position.y - card.size.y - 6.0)


func _small(row: Control, picture_name: String) -> void:
	var t := GameUI.icon(picture_name)
	if t == null:
		return
	var r := TextureRect.new()
	r.texture = t
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.custom_minimum_size = Vector2(30, 26)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(r)
