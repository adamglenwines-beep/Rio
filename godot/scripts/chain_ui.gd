class_name ChainUI
extends PanelContainer
## v1.170: the resource chain screen, after Adam's template (14 Dec 2026). One good at a time:
## who makes it, where it waits, what it is made into, and the market at the end, with a
## figure on every arrow. An arrow turns red where goods are left behind. Drawing only: the
## numbers come from chain.gd. Sizes, colours and words are in data/ui.json "chain".

var field: PlotField
var good := ""
var ids: Array = []
var model := {}
var title_l: Label
var day_l: Label
var canvas: Control
var back := Callable()              # called by "Back to graph" (GameUI opens the production screen again)
var _sig := ""


func _ready() -> void:
	build()


func build() -> void:
	if canvas != null:
		return
	name = "Chain"
	GameUI.ready()
	var st := GameUI.panel_style(true)
	st.bg_color.a = 1.0
	st.set_content_margin_all(14)
	add_theme_stylebox_override("panel", st)
	var S: Dictionary = GameUI.cfg.production
	custom_minimum_size = Vector2(float(S.width), float(S.height))
	set_anchors_preset(Control.PRESET_CENTER)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BOTH
	offset_left = -float(S.width) * 0.5
	offset_right = float(S.width) * 0.5
	offset_top = -float(S.height) * 0.5 + float(S.shift_down)
	offset_bottom = float(S.height) * 0.5 + float(S.shift_down)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	add_child(col)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 14)
	col.add_child(top)
	title_l = GameUI.style_label(Label.new(), "heading")
	top.add_child(title_l)
	day_l = GameUI.style_label(Label.new(), "quiet")
	top.add_child(day_l)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(sp)
	var bk := GameUI.style_button(Button.new())
	bk.name = "Back"
	bk.text = str(GameUI.cfg.chain.words.back)
	bk.tooltip_text = "Back to the production graph of this good."
	bk.pressed.connect(func():
		visible = false
		if back.is_valid():
			back.call(good))
	top.add_child(bk)
	var close := GameUI.style_button(Button.new())
	close.text = "Close"
	close.tooltip_text = "Close the chain screen."
	close.pressed.connect(func(): visible = false)
	top.add_child(close)
	var scroll := ScrollContainer.new()                    # v1.171: a long chain scrolls
	scroll.name = "Scroll"
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(scroll)
	canvas = Control.new()
	canvas.name = "Canvas"
	canvas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	canvas.draw.connect(_paint)
	scroll.add_child(canvas)
	visible = false


func open(with_good: String, towns: Array) -> void:
	build()
	good = with_good
	ids = towns
	visible = true
	_sig = ""
	refresh()


## Bring it up to date (called while it is open; it only works when the day has changed).
func refresh() -> void:
	if not visible or good == "":
		return
	var sig := "%d|%s|%s" % [Records.today, good, str(ids)]
	if sig == _sig:
		return
	_sig = sig
	model = Chain.build(field, ids, good)
	var W: Dictionary = GameUI.cfg.chain.words
	var where := str(Towns.book().name) if ids.size() <= 1 and str(Towns.book().name) != "" else ("%d towns" % ids.size() if ids.size() > 1 else "This town")
	title_l.text = str(W.title) % [str(model.name), where]
	day_l.text = str(W.day) % int(model.day)
	canvas.custom_minimum_size = Vector2(0, _layout(false))
	canvas.queue_redraw()


# ---- drawing ----

func _c(name: String) -> Color:
	return Color(str(GameUI.cfg.chain.colours[name]))


func _box(r: Rect2, kind: String) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = _c(kind)
	sb.border_color = _c(kind + "_edge")
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(8)
	canvas.draw_style_box(sb, r)


func _text(at: Vector2, words: String, size: int, colour: Color, width := -1.0, align := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	canvas.draw_string(canvas.get_theme_default_font(), at, words, align, width, size, colour)


func _width(words: String, size: int) -> float:
	return canvas.get_theme_default_font().get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x


## A line of straight pieces with an arrowhead at its end. Red and thicker when `ok` is false.
func _arrow(pts: Array, ok: bool) -> void:
	var colour := _c("line") if ok else _c("bad")
	var w := 2.0 if ok else 3.0
	for i in range(1, pts.size()):
		canvas.draw_line(pts[i - 1], pts[i], colour, w, true)
	var tip: Vector2 = pts[-1]
	var d: Vector2 = (tip - (pts[-2] as Vector2)).normalized()
	var side := Vector2(-d.y, d.x)
	canvas.draw_colored_polygon(PackedVector2Array([tip, tip - d * 12.0 + side * 6.0, tip - d * 12.0 - side * 6.0]), colour)


## The two lines of an arrow: the word above, the figure below (green, or red and marked when goods are left behind).
func _arrow_words(mid: Vector2, label: String, amount: int, ok: bool, beside := false) -> void:
	var T := int(GameUI.cfg.sizes.quiet)
	var fig := str(GameUI.cfg.chain.words.a_day) % amount
	var fc := _c("good") if ok else _c("bad")
	if beside:
		_text(mid + Vector2(10, -4), label, T, GameUI.col("quiet"))
		_text(mid + Vector2(10, T + 2), fig, T + 1, fc)
		return
	_text(mid + Vector2(-110, -9), label, T, GameUI.col("quiet"), 220.0, HORIZONTAL_ALIGNMENT_CENTER)
	_text(mid + Vector2(-110, T + 8), fig, T + 1, fc, 220.0, HORIZONTAL_ALIGNMENT_CENTER)


## A building box with its resource box joined under it. Returns the resource box.
func _maker(at: Vector2, w: float, who: String, n: int, good_name: String, made: int, ok: bool) -> Rect2:
	var H := int(GameUI.cfg.sizes.text)
	var top := Rect2(at, Vector2(w, 42))
	_box(top, "building")
	var words := who if n <= 0 else "%s x %d" % [who, n]
	_text(top.position + Vector2(8, 27), words, H, GameUI.col("text"), w - 16.0, HORIZONTAL_ALIGNMENT_CENTER)
	var low := Rect2(at + Vector2(0, 45), Vector2(w, 38))
	_box(low, "resource")
	_text(low.position + Vector2(14, 25), good_name, H, GameUI.col("text"))
	_text(low.position + Vector2(22 + _width(good_name, H), 25), str(GameUI.cfg.chain.words.a_day) % made, H, _c("good") if ok else _c("bad"))
	return low


func _paint() -> void:
	if not model.is_empty():
		_layout(true)


func _stop_box(sr: Rect2, stop: Dictionary) -> void:
	var T := int(GameUI.cfg.sizes.quiet)
	var H := int(GameUI.cfg.sizes.text)
	_box(sr, "store")
	_text(sr.position + Vector2(8, 24), str(stop.name), H, GameUI.col("text"), 224.0, HORIZONTAL_ALIGNMENT_CENTER)
	_text(sr.position + Vector2(14, 48), str(stop.what), T, GameUI.col("text"))
	_text(sr.position + Vector2(8, 48), str(int(stop.held)), H, _c("bad") if bool(stop.carried) and int(stop.held) > 0 else GameUI.col("text"), 218.0, HORIZONTAL_ALIGNMENT_RIGHT)


func _end_h(e: Dictionary) -> float:
	return 70.0 if str(e.kind) == "market" else 36.0


## v1.171: one row per good, top to bottom: its maker on the left, the place it waits in the middle, every
## place it goes on the right. With `draw` false nothing is drawn: it only answers the height it needs.
func _layout(draw: bool) -> float:
	var W: Dictionary = GameUI.cfg.chain.words
	var T := int(GameUI.cfg.sizes.quiet)
	var H := int(GameUI.cfg.sizes.text)
	var S: Dictionary = GameUI.cfg.production
	var width := canvas.size.x if canvas.size.x > 100.0 else float(S.width) - 28.0
	var x0 := 16.0
	var col_w := 240.0
	var xs := 392.0                                          # where a good waits
	var xr := width - 16.0 - 330.0                           # where it goes
	var xt := xr - 150.0                                     # the arrows part here
	var step := float(GameUI.cfg.chain.end_step)
	var y := 10.0
	for r in model.rows:
		var has_recipe := str(r.recipe) != ""
		var top_h := 42.0 if not has_recipe else (86.0 if str(r.why) == "" else 126.0)
		var ry := y + top_h + 3.0 + 19.0                       # the row's line: the middle of the resource box
		if draw:
			var top := Rect2(x0, y, col_w, top_h)
			_box(top, "building")
			_text(top.position + Vector2(8, 27), str(r.who) if int(r.n) <= 0 else "%s x %d" % [str(r.who), int(r.n)], H, GameUI.col("text"), col_w - 16.0, HORIZONTAL_ALIGNMENT_CENTER)
			if has_recipe:
				_text(top.position + Vector2(6, 48), str(r.recipe), T - 1, GameUI.col("text"), col_w - 12.0, HORIZONTAL_ALIGNMENT_CENTER)
				_text(top.position + Vector2(8, 70), str(W.can_make) % int(r.can), T, GameUI.col("text"), col_w - 16.0, HORIZONTAL_ALIGNMENT_CENTER)
				if str(r.why) != "":
					canvas.draw_multiline_string(canvas.get_theme_default_font(), top.position + Vector2(8, 90), str(W.waiting) % str(r.why), HORIZONTAL_ALIGNMENT_CENTER, col_w - 16.0, T - 1, 2, _c("bad"))
			var low := Rect2(x0, y + top_h + 3.0, col_w, 38.0)
			_box(low, "resource")
			_text(low.position + Vector2(14, 25), str(r.name), H, GameUI.col("text"))
			_text(low.position + Vector2(22 + _width(str(r.name), H), 25), str(W.a_day) % int(r.made), H, _c("good") if bool(r.made_ok) else _c("bad"))
		var from := Vector2(x0 + col_w, ry)
		var stop: Dictionary = r.stop
		var on_way := not stop.is_empty() and bool(stop.carried)   # store houses stand on the way to the market only: what is set aside or kept at home never passes them
		var split := xt
		var lx := (xs + 240.0 + xr) * 0.5                        # where an arrow's words stand
		if not stop.is_empty() and not on_way:                 # the town's stock: everything passes through it
			var sr := Rect2(xs, ry - 32.0, 240.0, 64.0)
			if draw:
				_arrow([from, Vector2(sr.position.x, ry)], bool(stop.in_ok))
				_stop_box(sr, stop)
			from = Vector2(sr.end.x, ry)
		elif on_way:
			split = x0 + col_w + 20.0
		var ends: Array = r.ends
		var ey := ry
		if ends.is_empty():
			if draw:
				_text(Vector2(xr, ry + 5.0), str(W.nowhere), T, GameUI.col("quiet"), 330.0)
		elif draw:
			canvas.draw_line(from, Vector2(split, ry), _c("line"), 2.0, true)
		for pass_bad in [false, true]:                         # the red arrows last, so they lie on top
			ey = ry
			for i in ends.size():
				var e: Dictionary = ends[i]
				var eh := _end_h(e)
				var cy := ey if str(e.kind) != "market" else ey + 16.0   # a market's box hangs a little lower so its arrow meets its first line
				var through := on_way and str(e.kind) == "market"
				if draw and (bool(e.ok) and (not through or bool(stop.in_ok))) != pass_bad:
					var er := Rect2(xr, cy - eh * 0.5, 330.0, eh)
					var start := [Vector2(split, ry), Vector2(split, ey)] if i > 0 else [Vector2(split, ry)]
					if through:                                    # maker -> store houses -> market, on one line
						var sr := Rect2(xs, ey - 32.0, 240.0, 64.0)
						_arrow(start + [Vector2(sr.position.x, ey)], bool(stop.in_ok))
						_arrow_words(Vector2((split + sr.position.x) * 0.5 + 4.0, ey), str(W.to_store), int(stop.in), bool(stop.in_ok))
						_stop_box(sr, stop)
						_arrow([Vector2(sr.end.x, ey), Vector2(xr, ey)], bool(e.ok))
					else:
						_arrow(start + [Vector2(xr, ey)], bool(e.ok))
					_arrow_words(Vector2(lx, ey), str(e.label), int(e.amount), bool(e.ok))
					if str(e.kind) == "market":
						_box(er, "building")
						_text(er.position + Vector2(16, 24), str(e.name), H + 1, GameUI.col("text"))
						_text(er.position + Vector2(180, 24), str(W.supply), T - 1, GameUI.col("quiet"), 66.0, HORIZONTAL_ALIGNMENT_CENTER)
						_text(er.position + Vector2(250, 24), str(W.demand), T - 1, GameUI.col("quiet"), 66.0, HORIZONTAL_ALIGNMENT_CENTER)
						_text(er.position + Vector2(16, 52), str(e.good), H, GameUI.col("text"))
						_text(er.position + Vector2(180, 52), str(int(e.supply)) + (" !" if bool(e.short) else ""), H, _c("bad") if bool(e.short) else GameUI.col("text"), 66.0, HORIZONTAL_ALIGNMENT_CENTER)
						_text(er.position + Vector2(250, 52), str(int(e.demand)), H, GameUI.col("text"), 66.0, HORIZONTAL_ALIGNMENT_CENTER)
					else:
						_box(er, "building" if str(e.kind) == "works" else ("lost" if str(e.kind) == "lost" else "resource"))
						_text(er.position + Vector2(8, 24), str(e.name), H, GameUI.col("text"), 314.0, HORIZONTAL_ALIGNMENT_CENTER)
				var next_through := on_way and i + 1 < ends.size() and str(ends[i + 1].kind) == "market"
				ey += maxf(step + (14.0 if next_through or through else 0.0), eh + 22.0) if i < ends.size() - 1 else eh * 0.5 + (16.0 if str(e.kind) == "market" else 0.0)
		y = maxf(y + top_h + 3.0 + 38.0, ey) + float(GameUI.cfg.chain.row_gap)
	# the town's carriers
	var K: Dictionary = model.carriers
	var lines := []
	if K.is_empty():
		lines.append([str(W.carry_free), "", ""])
	else:
		for g in K.lost:
			lines.append([str(W.lost) % str(g), str(W.a_day) % int(K.lost[g]), "bad"])
		if int(K.waiting) > 0:
			lines.append([str(W.waiting_carrier), str(int(K.waiting)), "bad"])
		for k in ["porters", "mules", "carts"]:
			lines.append([str(W[k]), str(W.busy) % [int(K[k][0]), int(K[k][1])], ""])
		if str(K.cart_note) != "":
			lines.append([str(K.cart_note), "", "note"])
	var kh := 38.0 + 21.0 * lines.size()
	var kr := Rect2(xs, y, 270.0, kh)
	if draw:
		_box(kr, "store")
		_text(kr.position + Vector2(8, 24), str(W.carriers), H, GameUI.col("text"), 254.0, HORIZONTAL_ALIGNMENT_CENTER)
		for i in lines.size():
			var yy := kr.position.y + 46.0 + 21.0 * i
			var lc := _c("bad") if str(lines[i][2]) == "bad" else GameUI.col("text")
			_text(Vector2(kr.position.x + 14.0, yy), str(lines[i][0]), T, GameUI.col("quiet") if str(lines[i][2]) == "note" else GameUI.col("text"))
			_text(Vector2(kr.position.x + 8.0, yy), str(lines[i][1]), T, lc, 248.0, HORIZONTAL_ALIGNMENT_RIGHT)
		# what the colours mean
		var ly := kr.position.y + 16.0
		canvas.draw_line(Vector2(x0, ly - 5.0), Vector2(x0 + 26.0, ly - 5.0), _c("line"), 2.0)
		_text(Vector2(x0 + 32.0, ly), str(W.key_ok), T, GameUI.col("quiet"))
		canvas.draw_line(Vector2(x0, ly + 19.0), Vector2(x0 + 26.0, ly + 19.0), _c("bad"), 3.0)
		_text(Vector2(x0 + 32.0, ly + 24.0), str(W.key_bad), T, GameUI.col("quiet"))
	return kr.end.y + 10.0
