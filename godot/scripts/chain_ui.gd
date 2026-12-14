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
	canvas = Control.new()
	canvas.name = "Canvas"
	canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	canvas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	canvas.clip_contents = true
	canvas.draw.connect(_paint)
	col.add_child(canvas)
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
	if model.is_empty():
		return
	var W: Dictionary = GameUI.cfg.chain.words
	var T := int(GameUI.cfg.sizes.quiet)
	var H := int(GameUI.cfg.sizes.text)
	var size := canvas.size
	var col_w := 250.0
	var x0 := 34.0                                           # room on the left for a branch line to pass the rows below
	var xs := 330.0                                          # the storage column
	var xr := size.x - 16.0 - 320.0                          # the works and the market
	var has_works := not (model.works as Dictionary).is_empty()
	var row_h := 128.0
	var src: Array = model.sources
	var market_at := Vector2(xr, 0)
	var market_rows: Array = model.market
	var market_h := 46.0 + 24.0 * maxi(1, market_rows.size())
	var side_y := -1.0
	var side_from := Vector2.ZERO
	var side_ok := true
	var side_amount := 0
	if has_works:
		var wk: Dictionary = model.works
		var wr := Rect2(xr, 14.0, 320.0, maxf(104.0, row_h * src.size() - 24.0))
		_box(wr, "building")
		_text(wr.position + Vector2(8, 28), "%s x %d" % [str(wk.name), int(wk.n)], H + 2, GameUI.col("text"), 304.0, HORIZONTAL_ALIGNMENT_CENTER)
		_text(wr.position + Vector2(8, 50), str(wk.recipe), T, GameUI.col("text"), 304.0, HORIZONTAL_ALIGNMENT_CENTER)
		_text(wr.position + Vector2(8, 72), str(W.can_make) % int(wk.can), H, GameUI.col("text"), 304.0, HORIZONTAL_ALIGNMENT_CENTER)
		if str(wk.why) != "":
			canvas.draw_multiline_string(canvas.get_theme_default_font(), wr.position + Vector2(10, 92), str(W.waiting) % str(wk.why), HORIZONTAL_ALIGNMENT_CENTER, 300.0, T, 3, _c("bad"))
		var res := Rect2(wr.position + Vector2(0, wr.size.y + 3.0), Vector2(320, 38))
		_box(res, "resource")
		_text(res.position + Vector2(14, 25), str(wk.good_name), H, GameUI.col("text"))
		_text(res.position + Vector2(22 + _width(str(wk.good_name), H), 25), str(W.a_day) % int(wk.made), H, _c("good") if bool(wk.made_ok) else _c("bad"))
		market_at = Vector2(xr, res.end.y + 56.0)
		for i in src.size():
			var s: Dictionary = src[i]
			var low := _maker(Vector2(x0, 14.0 + row_h * i), col_w, str(s.who), int(s.n), str(s.name), int(s.made), bool(s.made_ok))
			var y := low.position.y + 19.0
			var from := Vector2(low.end.x, y)
			var into := Vector2(wr.position.x, clampf(y, wr.position.y + 14.0, wr.end.y - 14.0))
			if not (s.store as Dictionary).is_empty():        # a storage stop: one arrow in, one arrow out, on one line
				var sr := Rect2(xs, y - 32.0, 250.0, 64.0)
				_arrow([from, Vector2(sr.position.x, y)], true)
				_box(sr, "store")
				_text(sr.position + Vector2(8, 24), str(W.store), H, GameUI.col("text"), 234.0, HORIZONTAL_ALIGNMENT_CENTER)
				_text(sr.position + Vector2(14, 48), str(W.in_storage) % str(s.name), T, GameUI.col("text"))
				_text(sr.position + Vector2(8, 48), str(int(s.store.held)), H, GameUI.col("text"), 228.0, HORIZONTAL_ALIGNMENT_RIGHT)
				_arrow([Vector2(sr.end.x, y), Vector2(into.x - 30.0, y), Vector2(into.x - 30.0, into.y), into] if absf(into.y - y) > 1.0 else [Vector2(sr.end.x, y), into], bool(s.carried_ok))
				_arrow_words(Vector2((sr.end.x + into.x) * 0.5 - 15.0, y), str(s.label), int(s.carried), bool(s.carried_ok))
			else:
				_arrow([from, Vector2(into.x - 30.0, y), Vector2(into.x - 30.0, into.y), into] if absf(into.y - y) > 1.0 else [from, into], bool(s.carried_ok))
				_arrow_words(Vector2((from.x + into.x) * 0.5, y), str(s.label), int(s.carried), bool(s.carried_ok))
			if not (s.side as Dictionary).is_empty():         # families want this input too: a branch to the market
				side_from = Vector2(low.position.x, y)
				side_ok = bool(s.side.ok)
				side_amount = int(s.side.carried)
				side_y = market_at.y + market_h * 0.5
		if not (model.out as Dictionary).is_empty() and not market_rows.is_empty():
			var a := Vector2(res.position.x + 160.0, res.end.y)
			_arrow([a, Vector2(a.x, market_at.y)], bool(model.out.ok))
			_arrow_words(Vector2(a.x, (a.y + market_at.y) * 0.5), str(W.transport), int(model.out.carried), bool(model.out.ok), true)
	else:
		var s: Dictionary = src[0]
		var low := _maker(Vector2(x0, 40.0), col_w, str(s.who), int(s.n), str(s.name), int(s.made), bool(s.made_ok))
		var y := low.position.y + 19.0
		market_at = Vector2(xr, y - market_h * 0.5)
		var from := Vector2(low.end.x, y)
		if not (s.store as Dictionary).is_empty():
			var sr := Rect2(xs, y - 32.0, 250.0, 64.0)
			_arrow([from, Vector2(sr.position.x, y)], true)
			_box(sr, "store")
			_text(sr.position + Vector2(8, 24), str(W.store), H, GameUI.col("text"), 234.0, HORIZONTAL_ALIGNMENT_CENTER)
			_text(sr.position + Vector2(14, 48), str(W.in_storage) % str(s.name), T, GameUI.col("text"))
			_text(sr.position + Vector2(8, 48), str(int(s.store.held)), H, GameUI.col("text"), 228.0, HORIZONTAL_ALIGNMENT_RIGHT)
			from = Vector2(sr.end.x, y)
		if not market_rows.is_empty():
			_arrow([from, Vector2(xr, y)], bool(s.carried_ok))
			_arrow_words(Vector2((from.x + xr) * 0.5, y), str(s.label), int(s.carried), bool(s.carried_ok))
		side_y = y                                             # the carriers hang under this arrow
	# the market at the end: supply against demand
	if not market_rows.is_empty():
		var mr := Rect2(market_at, Vector2(320, market_h))
		_box(mr, "building")
		_text(mr.position + Vector2(16, 24), str(W.market), H + 1, GameUI.col("text"))
		_text(mr.position + Vector2(170, 24), str(W.supply), T - 1, GameUI.col("quiet"), 66.0, HORIZONTAL_ALIGNMENT_CENTER)
		_text(mr.position + Vector2(240, 24), str(W.demand), T - 1, GameUI.col("quiet"), 66.0, HORIZONTAL_ALIGNMENT_CENTER)
		for i in market_rows.size():
			var m: Dictionary = market_rows[i]
			var yy := mr.position.y + 48.0 + 24.0 * i
			_text(Vector2(mr.position.x + 16.0, yy), str(m.name), H, GameUI.col("text"))
			var short := bool(m.short)
			_text(Vector2(mr.position.x + 170.0, yy), str(int(m.supply)) + (" !" if short else ""), H, _c("bad") if short else GameUI.col("text"), 66.0, HORIZONTAL_ALIGNMENT_CENTER)
			_text(Vector2(mr.position.x + 240.0, yy), str(int(m.demand)), H, GameUI.col("text"), 66.0, HORIZONTAL_ALIGNMENT_CENTER)
	else:
		_text(Vector2(xr, market_at.y + 20.0), str(W.no_market), T, GameUI.col("quiet"), 320.0)
	if has_works and side_y >= 0.0:
		_arrow([side_from, Vector2(side_from.x - 18.0, side_from.y), Vector2(side_from.x - 18.0, side_y), Vector2(xr, side_y)], side_ok)
		_arrow_words(Vector2(side_from.x + 130.0, side_y), str(W.transport), side_amount, side_ok)
	# the town's carriers, beside the arrow they work on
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
	var kx := 330.0 if has_works else (xs + 280.0 if not (src[0].store as Dictionary).is_empty() else 360.0)
	kx = minf(kx, xr - 290.0)
	var ky := size.y - kh - 30.0
	if side_y >= 0.0:
		ky = (side_y + 34.0) if side_y + 34.0 + kh < size.y - 26.0 else maxf(4.0, side_y - 26.0 - kh)
	var kr := Rect2(kx, ky, 270.0, kh)
	_box(kr, "store")
	_text(kr.position + Vector2(8, 24), str(W.carriers), H, GameUI.col("text"), 254.0, HORIZONTAL_ALIGNMENT_CENTER)
	for i in lines.size():
		var yy := kr.position.y + 46.0 + 21.0 * i
		var lc := _c("bad") if str(lines[i][2]) == "bad" else GameUI.col("text")
		_text(Vector2(kr.position.x + 14.0, yy), str(lines[i][0]), T, GameUI.col("quiet") if str(lines[i][2]) == "note" else GameUI.col("text"))
		_text(Vector2(kr.position.x + 8.0, yy), str(lines[i][1]), T, lc, 248.0, HORIZONTAL_ALIGNMENT_RIGHT)
	# what the colours mean
	var ly := size.y - 8.0
	canvas.draw_line(Vector2(x0, ly - 5.0), Vector2(x0 + 26.0, ly - 5.0), _c("line"), 2.0)
	_text(Vector2(x0 + 32.0, ly), str(W.key_ok), T, GameUI.col("quiet"))
	var kx2 := x0 + 44.0 + _width(str(W.key_ok), T)
	canvas.draw_line(Vector2(kx2, ly - 5.0), Vector2(kx2 + 26.0, ly - 5.0), _c("bad"), 3.0)
	_text(Vector2(kx2 + 32.0, ly), str(W.key_bad), T, GameUI.col("quiet"))
