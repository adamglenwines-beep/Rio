class_name ComingRow
extends HBoxContainer
## COMING1 (30 Dec 2026): the small row of pictures left of the clock: what is coming, each with the sunrises still to go over a rising sun; today's has a frame
## of gold, and a moon when it is this evening. A click goes there. What comes, and when: coming.gd. Numbers: data/coming.json.

var ui: GameUI
var items: Array = []                      # the buttons, made once; those not needed are hidden
var line: ColorRect
var _shown := ""


## Put it at the left end of the clock's plate.
static func add(row: Control, ui_: GameUI) -> ComingRow:
	Coming.ready()
	var r := ComingRow.new()
	r.name = "Coming"
	r.ui = ui_
	r.visible = false
	r.add_theme_constant_override("separation", 9)
	row.add_child(r)
	row.move_child(r, 0)
	for i in int(Coming.cfg.most):
		var b := Item.new()
		b.name = "Coming_%d" % i
		b.pressed.connect(r._go.bind(b))
		r.add_child(b)
		r.items.append(b)
	r.line = ColorRect.new()
	r.line.color = Color(GameUI.col("text"), 0.2)
	r.line.custom_minimum_size = Vector2(1, 22)
	r.line.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.add_child(r.line)
	return r


## Twice a second with the clock's words: made anew only when something has changed.
func tell() -> void:
	var all := Coming.list(ui.field, Towns.active)
	var n := mini(all.size(), _fits(all))
	var now := "%d %s" % [n, all]
	if now == _shown:
		return
	_shown = now
	for i in items.size():
		(items[i] as Item).set_to(all[i] if i < n else {})
	visible = n > 0


## So many of them have room between the words in the middle of the screen (Paused) and the clock.
func _fits(all: Array) -> int:
	if not is_inside_tree():                                   # (a load is putting this screen away)
		return 0
	var gap := float(get_theme_constant("separation"))
	var plate := ui.clock_plate.get_combined_minimum_size().x
	if visible:
		plate -= get_combined_minimum_size().x + float((get_parent() as Control).get_theme_constant("separation"))
	var view := get_viewport().get_visible_rect().size.x
	var room := view * 0.5 - ui.paused_lbl.get_combined_minimum_size().x * 0.5 - float(Coming.cfg.free) + ui.clock_plate.offset_right - plate
	room -= line.custom_minimum_size.x + float((get_parent() as Control).get_theme_constant("separation"))
	var n := 0
	for e in all:
		room -= Item.wide(e) + gap
		if room < 0.0:
			break
		n += 1
	return n


func _go(b: Item) -> void:
	var at := Coming.place(ui.field, Towns.active, b.what)
	if at != Vector2.INF:
		ui._bar_go(at, "")


## One picture and its number.
class Item extends Button:
	var what := {}
	var pic: Texture2D

	func _init() -> void:
		focus_mode = Control.FOCUS_NONE
		flat = true
		for s in ["normal", "hover", "pressed", "focus"]:
			add_theme_stylebox_override(s, StyleBoxEmpty.new())
		mouse_entered.connect(queue_redraw)
		mouse_exited.connect(queue_redraw)

	static func _num(n: int) -> float:
		return maxf(15.0, ceilf(ThemeDB.fallback_font.get_string_size(str(n), HORIZONTAL_ALIGNMENT_LEFT, -1, int(Coming.cfg.number)).x))

	static func wide(e: Dictionary) -> float:
		var t := float(Coming.cfg.tile)
		if int(e["in"]) == 0:
			return t + (19.0 if e.kind == "feast" else 0.0)
		return t + 4.0 + _num(int(e["in"]))

	func set_to(e: Dictionary) -> void:
		what = e
		visible = not e.is_empty()
		if e.is_empty():
			return
		var p := str(Coming.cfg.pictures[e.kind])
		pic = (preload("res://scripts/pictures_ahead.gd").have(p) as Texture2D) if p.begins_with("res://") else GameUI.icon(p)
		custom_minimum_size = Vector2(wide(e), float(Coming.cfg.tile) + 2.0)
		tooltip_text = Coming.words(e)
		queue_redraw()

	func _draw() -> void:
		if what.is_empty():
			return
		var t := float(Coming.cfg.tile)
		var r := Rect2(0.0, roundf((size.y - t) * 0.5), t, t)
		var today := int(what["in"]) == 0
		if pic != null:
			draw_texture_rect(pic, r, false, Color(1.12, 1.12, 1.12) if is_hovered() else Color.WHITE)
		if today:
			var sb := StyleBoxFlat.new()
			sb.draw_center = false
			sb.border_color = GameUI.col("accent")
			sb.set_border_width_all(2)
			sb.set_corner_radius_all(5)
			draw_style_box(sb, r.grow(1.0))
			if what.kind == "feast":
				_moon(Vector2(t + 12.0, size.y * 0.5), 6.0)
			return
		var f := ThemeDB.fallback_font
		var fs := int(Coming.cfg.number)
		var s := str(int(what["in"]))
		var x := t + 4.0 + _num(int(what["in"])) * 0.5
		draw_string(f, Vector2(roundf(x - f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x * 0.5), r.position.y + 16.0), s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, GameUI.col("text"))
		_sun(Vector2(x, r.position.y + 28.0))

	## A sun half over the edge of the sea.
	func _sun(c: Vector2) -> void:
		var col := GameUI.col("heading")
		var pts := PackedVector2Array()
		for i in 13:
			pts.append(c + Vector2(cos(PI + PI * i / 12.0), sin(PI + PI * i / 12.0)) * 3.6)
		draw_colored_polygon(pts, col)
		for i in 5:
			var a := PI + PI * (0.12 + 0.19 * i)
			draw_line(c + Vector2(cos(a), sin(a)) * 5.0, c + Vector2(cos(a), sin(a)) * 7.2, col, 1.2, true)
		draw_line(c + Vector2(-7.5, 0.6), c + Vector2(7.5, 0.6), col, 1.2, true)

	func _moon(c: Vector2, rad: float) -> void:
		var o := c + Vector2(0.48, -0.36) * rad                     # the dark disc in front of it
		var ro := rad * 0.86
		var d := c.distance_to(o)
		var mid := (o - c).angle()
		var a := acos((d * d + rad * rad - ro * ro) / (2.0 * d * rad))      # where the two edges meet, seen from each middle
		var b := acos((d * d + ro * ro - rad * rad) / (2.0 * d * ro))
		var pts := PackedVector2Array()
		for i in 21:
			pts.append(c + Vector2.from_angle(mid + lerpf(a, TAU - a, i / 20.0)) * rad)
		for i in range(1, 14):
			pts.append(o + Vector2.from_angle(mid + PI + lerpf(b, -b, i / 14.0)) * ro)
		draw_colored_polygon(pts, GameUI.col("heading"))
