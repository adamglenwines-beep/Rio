extends Control
## TH1: the small buttons over a terrace wall that is a plan (scripts/terrace_plan.gd): drop it, its height (low, normal, high), build it, and under them what it costs and how much
## flat ground it gives. Round and in the colours of the plots' own (game_ui.gd _round), with the same hammer. They follow the wall on the screen while he turns the view.
## Numbers: data/terraces.json plan.

const CLAY := Color(0.72, 0.27, 0.16)
const DARK := Color(0.17, 0.13, 0.09)
const GOLD := Color(0.95, 0.80, 0.45)

var plan                                    # TerracePlan
var _high := []                             # [height, its button, its number]
var _build: Button
var _row := HBoxContainer.new()
var _facts := PanelContainer.new()
var _line := HBoxContainer.new()
var _shown := ""
var _next := 0


func _init(of) -> void:
	plan = of
	name = "TerracePlan"


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var D: Dictionary = plan.C()
	add_child(_row)
	_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_row.add_theme_constant_override("separation", int(D.gap))
	_round("Terrace_drop", "res://ui/terrace/cross.svg", float(D.small), DARK, plan.t.say("drop_tip"), func():
		plan.t.again()
		_told())
	var all := Terraces.heights()
	for i in all.size():
		var h: float = all[i]
		var b := _round("Terrace_high_%d" % i, "res://ui/terrace/%s.svg" % D.icons[mini(i, D.icons.size() - 1)], float(D.small), DARK, "", func():
			plan.choose(h)
			_told())
		b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		var l := Label.new()                                   # its number, under the picture
		l.text = plan.t.metres(h)
		l.add_theme_font_size_override("font_size", 13)
		l.add_theme_color_override("font_color", Color.WHITE)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		l.size = Vector2(float(D.small), 18)
		l.position = Vector2(0, float(D.small) - 21.0)
		b.add_child(l)
		_high.append([h, b, l])
	_build = _round("Terrace_build", "res://ui/plot_draw/hammer.svg", float(D.big), CLAY, plan.t.say("build_tip"), func():
		plan.build()
		_told())
	add_child(_facts)
	_facts.name = "Terrace_facts"
	_facts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := GameUI.panel_style()
	sb.set_content_margin_all(5)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.set_corner_radius_all(12)
	_facts.add_theme_stylebox_override("panel", sb)
	_facts.add_child(_line)
	_line.add_theme_constant_override("separation", 5)
	_place()


func _told() -> void:
	if plan.f.game_ui:
		plan.f.game_ui.update()


func _round(nm: String, icon: String, size_: float, col: Color, tip: String, action: Callable) -> Button:
	var b := Button.new()
	b.name = nm
	b.icon = load(icon)
	b.expand_icon = true
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.custom_minimum_size = Vector2(size_, size_)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.focus_mode = Control.FOCUS_NONE
	b.tooltip_text = tip
	_dress(b, size_, col, false)
	b.pressed.connect(action)
	b.gui_input.connect(func(e: InputEvent) -> void:           # (a right-click builds, wherever the pointer is)
		if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_RIGHT and not e.pressed:
			plan.t.finish()
			_told())
	_row.add_child(b)
	return b


func _dress(b: Button, size_: float, col: Color, chosen: bool) -> void:
	for st in ["normal", "hover", "pressed", "disabled"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = col.lightened(0.15) if st == "hover" else (Color(col, 0.45) if st == "disabled" else col)
		sb.set_corner_radius_all(int(size_ * 0.5))
		sb.set_border_width_all(4 if chosen else 2)
		sb.border_color = GOLD if chosen else (Color(1, 1, 1, 0.45) if st == "disabled" else Color.WHITE)
		sb.set_content_margin_all(size_ * 0.2)
		if b.name.begins_with("Terrace_high"):                  # (room for its number)
			sb.content_margin_top = size_ * 0.08
			sb.content_margin_bottom = size_ * 0.36
		sb.shadow_color = Color(0, 0, 0, 0.35)
		sb.shadow_size = 3
		b.add_theme_stylebox_override(st, sb)


func _process(_dt: float) -> void:
	if not plan.up or not plan.fresh():
		visible = false
		return
	plan.next()
	_place()


## Its place on the screen, and what is written there, where that has changed.
func _place() -> void:
	var L: Dictionary = plan.look(plan.high)
	var town := Towns.book(plan.t.town)
	var key := str([plan.high, plan.looks.keys(), plan.looks.values().map(func(l): return l.why), int(town.stock.get("stone", 0)), L.why])
	if key != _shown:
		_shown = key
		_fill(L)
	var at: Vector2 = plan.spot()
	visible = at.is_finite()
	if not visible:
		return
	var view := get_viewport_rect().size
	_row.reset_size()
	_facts.reset_size()
	at.x = clampf(at.x, _row.size.x * 0.5 + 10.0, view.x - _row.size.x * 0.5 - 10.0)
	at.y = clampf(at.y, _row.size.y + _facts.size.y + 70.0, view.y - 190.0)
	_row.position = (at - Vector2(_row.size.x * 0.5, _row.size.y + _facts.size.y + 6.0)).round()
	_facts.position = (at - Vector2(_facts.size.x * 0.5, _facts.size.y)).round()


func _fill(L: Dictionary) -> void:
	var small := float(plan.C().small)
	for e in _high:
		var b: Button = e[1]
		var l: Dictionary = plan.looks.get(e[0], {})
		var tip: String = plan.t.say("high_tip") % plan.t.metres(e[0])
		b.disabled = str(l.get("why", "")) != ""
		if b.disabled:
			tip += "\n" + str(l.why)
		elif bool(l.get("same", false)):
			tip += plan.t.say("now")
		b.tooltip_text = GameUI.wrap_tip(tip)
		_dress(b, small, DARK, absf(float(e[0]) - plan.high) < 0.01)
		(e[2] as Label).modulate.a = 0.45 if b.disabled else 1.0
		b.add_theme_color_override("icon_disabled_color", Color(1, 1, 1, 0.45))
	_build.disabled = str(L.why) != "" or bool(L.same)
	for c in _line.get_children():
		_line.remove_child(c)
		c.queue_free()
	if str(L.why) != "":
		_word(str(L.why), GameUI.col("problem"))
		return
	if not L.same:
		if int(L.back) > 0:
			_fact("res://ui/icons/stone.png", "+%d" % int(L.back), "good", plan.t.say("back_tip"))
		else:
			_fact("res://ui/icons/stone.png", str(int(L.stone)), "problem" if plan.short() else "text", plan.t.say("stone_tip"))
	_fact("res://ui/terrace/flat.svg", "%d m²" % roundi(L.area), "text", plan.t.say("flat_tip"))
	if float(L.was) > 0.0 and not L.same:
		_word("%s%d" % ["+" if L.area >= L.was else "−", absi(roundi(L.area - L.was))], GameUI.col("good" if L.area >= L.was else "problem"))
	if int(L.trees) > 0 or bool(L.vines):
		_fact(str(Terraces.crop_of(str(plan.old.crop)).icon), "−%d" % int(L.trees) if int(L.trees) > 0 else "−", "problem", plan.t.say("goes_tip"))


func _fact(icon: String, text: String, colour: String, tip: String) -> void:
	var p := TextureRect.new()
	p.texture = load(icon)
	p.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	p.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	p.custom_minimum_size = Vector2(24, 24)
	p.tooltip_text = tip
	_line.add_child(p)
	_word(text, GameUI.col(colour)).tooltip_text = tip


func _word(text: String, colour: Color) -> Label:
	var l := GameUI.style_label(Label.new(), "text")
	l.text = text
	l.add_theme_color_override("font_color", colour)
	_line.add_child(l)
	return l
