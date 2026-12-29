extends PanelContainer
## ST2 (29 Dec 2026): the small pictures beside the stairs he is placing or has clicked: seven ways to go, three widths, three kinds of sides, the hammer and the bin. Screen only; what
## they do is scripts/stair_plan.gd. They stay beside the stairs while the view moves. ST3 and ST4 put one more picture in a row, or one more row, in ROWS.

const Shape := preload("res://scripts/stair_shape.gd")
const Own := preload("res://scripts/own_stairs.gd")
const Works := preload("res://scripts/step_works.gd")
const ROWS := [[["go", Shape.GO]], [["wide", Shape.WIDE], ["steep", Shape.STEEP], ["sides", Shape.SIDES]], [["with", preload("res://scripts/stair_extras.gd").KINDS]]]      # (the last row, ST4: on or off, each by itself)

var plan
var buttons := {}                          # "go left" ... -> Button
var hammer: Button = null
var _cost: Label = null
var _ground: Label = null
var _seen := 0


static func put(plan_) -> void:
	var ui: Node = plan_.t.f.game_ui
	var old: Node = ui.get_node_or_null(plan_.PANEL)
	if old != null:
		ui.remove_child(old)
		old.queue_free()
	var box: PanelContainer = (load("res://scripts/stair_buttons.gd") as GDScript).new()
	box.name = plan_.PANEL
	box.plan = plan_
	box._fill()
	ui.add_child(box)
	box._process(0.0)


func _fill() -> void:
	add_theme_stylebox_override("panel", GameUI.panel_style(true))
	var W: Dictionary = Shape.cfg().words
	var row0 := HBoxContainer.new()
	row0.add_theme_constant_override("separation", 10)
	add_child(row0)
	var kind := str(plan.now.kind)
	var px := float(Shape.cfg().panel.px)
	if kind != "works":
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 6)
		row0.add_child(col)
		for R: Array in ROWS:
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 4)
			col.add_child(row)
			for S: Array in R:
				if row.get_child_count() > 0:
					var gap := Control.new()
					gap.custom_minimum_size = Vector2(px * 0.5, 0)
					gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
					row.add_child(gap)
				for k: String in S[1]:
					var b := Button.new()
					b.name = "Stairs_%s_%s" % [S[0], k]
					var pic_ := TextureRect.new()                         # (as large as the button lets it: a button's own picture keeps wide margins)
					pic_.texture = load("res://ui/stairs/%s.svg" % k)
					pic_.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
					pic_.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
					pic_.mouse_filter = Control.MOUSE_FILTER_IGNORE
					pic_.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, int(px * 0.12))
					b.add_child(pic_)
					b.focus_mode = Control.FOCUS_NONE
					b.custom_minimum_size = Vector2(px, px)
					b.tooltip_text = str(W[k])
					GameUI.style_button(b, plan.picked(S[0], k))
					b.pressed.connect(func(): plan.choose(S[0], k))
					buttons["%s %s" % [S[0], k]] = b
					row.add_child(b)
		_ground = GameUI.style_label(Label.new(), "text")            # ST3
		_ground.name = "Stairs_ground"
		_ground.text = plan.ground_words()
		_ground.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(_ground)
		if plan.unused():
			var l := GameUI.style_label(Label.new(), "short")
			l.name = "Unused"
			l.text = str(W.unused)
			l.mouse_filter = Control.MOUSE_FILTER_IGNORE
			col.add_child(l)
	var ends := VBoxContainer.new()
	ends.alignment = BoxContainer.ALIGNMENT_CENTER
	ends.add_theme_constant_override("separation", 6)
	row0.add_child(ends)
	if kind == "new" or plan.changed():
		var n: int = plan.price()
		hammer = _round("Stairs_build", "res://ui/plot_draw/hammer.svg", px * 1.15, Color(0.72, 0.36, 0.22), str(W.build) % n if kind == "new" else (str(W.change) % n if n > 0 else (str(W.less) % -n if n < 0 else str(W.even))), plan.build)
		ends.add_child(hammer)
		hammer.disabled = n > plan.stock()
		var cost := HBoxContainer.new()
		cost.alignment = BoxContainer.ALIGNMENT_CENTER
		cost.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ends.add_child(cost)
		var pic := TextureRect.new()
		pic.texture = GameUI.icon("stone")
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pic.custom_minimum_size = Vector2(18, 18)
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cost.add_child(pic)
		_cost = GameUI.style_label(Label.new(), "short" if hammer.disabled else "text")
		_cost.name = "Stairs_cost"
		_cost.text = str(n) if n >= 0 else "+%d" % -n
		_cost.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cost.add_child(_cost)
	if kind != "new":
		var w: Dictionary = plan.now.w
		var stops: bool = not w.is_empty() and w.what == "stairs" and w.has("own")
		var bin := _round("Stairs_bin", "res://ui/plot_draw/bin.svg", px * 1.15, Color(0.55, 0.2, 0.17), str(W.stop) if stops else str(W.bin) % plan.t._back_of(plan.now.m), plan.bin)
		ends.add_child(bin)


static func _round(nm: String, icon_: String, size_: float, col: Color, tip: String, action: Callable) -> Button:
	var b := Button.new()
	b.name = nm
	b.icon = load(icon_)
	b.expand_icon = true
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.custom_minimum_size = Vector2(size_, size_)
	b.focus_mode = Control.FOCUS_NONE
	b.tooltip_text = tip
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	for st in ["normal", "hover", "pressed", "disabled"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = col.lightened(0.15) if st == "hover" else (Color(col, 0.45) if st == "disabled" else col)
		sb.set_corner_radius_all(int(size_ * 0.5))
		sb.set_border_width_all(2)
		sb.border_color = Color.WHITE
		sb.set_content_margin_all(size_ * 0.2)
		b.add_theme_stylebox_override(st, sb)
	b.pressed.connect(action)
	return b


func _process(_dt: float) -> void:
	if plan == null or not plan.open() or plan.now.kind == "works" and not plan.now.w.is_empty() and not Works.list.any(func(w): return is_same(w, plan.now.w)):   # (another tool; or they are finished)
		if plan != null:
			plan.close()
		return
	for i in int(Shape.cfg().panel.steps):
		if plan.step():
			break
	if not plan.open():                                            # (what they leant on has gone)
		return
	var key: int = plan.fits.hash()
	if key != _seen:
		_seen = key
		if _ground != null:
			_ground.text = plan.ground_words()
		for id in buttons:
			var why := str(plan.fits.get(id, ""))
			var b: Button = buttons[id]
			b.disabled = why != ""
			b.modulate.a = 0.4 if why != "" else 1.0
			b.tooltip_text = str(Shape.cfg().words[str(id).get_slice(" ", 1)]) + ("\n" + Own.words(why) if why != "" else "")
	_beside()


## Beside the stairs on the screen, on the side with more room, and never over them.
func _beside() -> void:
	var f: PlotField = plan.t.f
	if f.cam == null or not plan.now.F.has("top"):
		return
	var box := Rect2()
	var some := false
	for p in Shape.parts(plan.now.F):
		for q in Shape.strip(p):
			for y: float in [p.y, p.low]:
				var at := f.cam.unproject_position(Vector3(q.x, y, q.y))
				box = box.expand(at) if some else Rect2(at, Vector2.ZERO)
				some = true
	var view := get_viewport().get_visible_rect().size
	var away := float(Shape.cfg().panel.away)
	var right := box.end.x + away
	var x := right if right + size.x < view.x - 8.0 or box.position.x < size.x + away + 8.0 else box.position.x - away - size.x
	position = Vector2(clampf(x, 8.0, maxf(8.0, view.x - size.x - 8.0)), clampf(box.get_center().y - size.y * 0.5, 56.0, maxf(56.0, view.y - size.y - 170.0)))
