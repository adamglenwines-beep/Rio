class_name ChainUI
extends PanelContainer
## The resource chain screen, after Adam's locked template (14 Dec 2026; v1.170, put back in v1.172 with store
## houses, time spans and the "Also" line he chose). One good at a time:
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
var span := 1                       # v1.172: index into records.json "spans" (set from ui.json chain.span when built)
var span_box: HBoxContainer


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
	span = int(GameUI.cfg.chain.get("span", 1))
	span_box = HBoxContainer.new()                          # v1.172: the day, the week, longer
	span_box.name = "Spans"
	top.add_child(span_box)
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
	var sig := "%d|%s|%s|%d" % [Records.today, good, str(ids), span]
	if sig == _sig:
		return
	_sig = sig
	Records.ready()
	var spans: Array = Records.cfg.spans
	span = clampi(span, 0, spans.size() - 1)
	for c in span_box.get_children():
		span_box.remove_child(c)
		c.queue_free()
	for i in spans.size():
		var b := GameUI.style_button(Button.new(), i == span)
		b.text = str(spans[i].name)
		b.tooltip_text = str(spans[i].tip)
		b.pressed.connect(func():
			span = i
			refresh())
		span_box.add_child(b)
	model = Chain.build(field, ids, good, int(spans[span].days))
	var W: Dictionary = GameUI.cfg.chain.words
	var where := str(Towns.book().name) if ids.size() <= 1 and str(Towns.book().name) != "" else ("%d towns" % ids.size() if ids.size() > 1 else "This town")
	title_l.text = str(W.title) % [str(model.name), where]
	day_l.text = (str(W.day) % int(model.day)) if int(model.days) <= 1 else (str(W.days) % [int(model.days), int(model.day)])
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


## (NUM1: what is drawn says week for day too, as every label does.)
func _text(at: Vector2, words: String, size: int, colour: Color, width := -1.0, align := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	canvas.draw_string(canvas.get_theme_default_font(), at, NewTime.weekly(words), align, width, size, colour)


func _width(words: String, size: int) -> float:
	return canvas.get_theme_default_font().get_string_size(NewTime.weekly(words), HORIZONTAL_ALIGNMENT_LEFT, -1, size).x


## A line of straight pieces with an arrowhead at its end. Amber and thicker when `ok` is false (NUM1: goods were left behind; red is for families that go without).
func _arrow(pts: Array, ok: bool) -> void:
	var colour := _c("line") if ok else _c("wait")
	var w := 2.0 if ok else 3.0
	for i in range(1, pts.size()):
		canvas.draw_line(pts[i - 1], pts[i], colour, w, true)
	var tip: Vector2 = pts[-1]
	var d: Vector2 = (tip - (pts[-2] as Vector2)).normalized()
	var side := Vector2(-d.y, d.x)
	canvas.draw_colored_polygon(PackedVector2Array([tip, tip - d * 12.0 + side * 6.0, tip - d * 12.0 - side * 6.0]), colour)


## The two lines of an arrow: the word above, the figure below (green, or amber when goods are left behind).
func _arrow_words(mid: Vector2, label: String, amount: float, ok: bool, beside := false) -> void:
	var T := int(GameUI.cfg.sizes.quiet)
	var fig := str(GameUI.cfg.chain.words.a_day) % Chain.num(amount)
	var fc := _c("good") if ok else _c("wait")
	if beside:
		_text(mid + Vector2(10, -4), label, T, GameUI.col("quiet"))
		_text(mid + Vector2(10, T + 2), fig, T + 1, fc)
		return
	_text(mid + Vector2(-110, -9), label, T, GameUI.col("quiet"), 220.0, HORIZONTAL_ALIGNMENT_CENTER)
	_text(mid + Vector2(-110, T + 8), fig, T + 1, fc, 220.0, HORIZONTAL_ALIGNMENT_CENTER)


## A building box with its resource box joined under it. Returns the resource box.
## without: families go without it because too little is made (red); else what is not right is amber.
func _maker(at: Vector2, w: float, who: String, n: int, good_name: String, made: float, ok: bool, without := false) -> Rect2:
	var H := int(GameUI.cfg.sizes.text)
	var top := Rect2(at, Vector2(w, 42))
	_box(top, "building")
	var words := who if n <= 0 else "%s x %d" % [who, n]
	_text(top.position + Vector2(8, 27), words, H, GameUI.col("text"), w - 16.0, HORIZONTAL_ALIGNMENT_CENTER)
	var low := Rect2(at + Vector2(0, 45), Vector2(w, 38))
	_box(low, "resource")
	_text(low.position + Vector2(14, 25), good_name, H, GameUI.col("text"))
	_text(low.position + Vector2(22 + _width(good_name, H), 25), str(GameUI.cfg.chain.words.a_day) % Chain.num(made), H, _c("bad") if without else _c("good") if ok else _c("wait"))
	return low


## The lines under a maker's box: why its makers stand idle (NUM1), and where else the good went. Returns where they end.
func _under(s: Dictionary, low: Rect2, wide: float) -> float:
	var T := int(GameUI.cfg.sizes.quiet)
	var y := low.end.y
	for l in [[str(s.idle), _c("wait")], [str(s.also), GameUI.col("quiet")]]:
		if l[0] != "":
			_text(Vector2(low.position.x, y + 18.0), l[0], T, l[1], wide)
			y += 18.0
	return y + 6.0 if y > low.end.y else y


## A blue box: a place where a good waits.
func _stop(sr: Rect2, head: String, what: String, held: float, bad: bool) -> void:
	var T := int(GameUI.cfg.sizes.quiet)
	var H := int(GameUI.cfg.sizes.text)
	_box(sr, "store")
	_text(sr.position + Vector2(8, 24), head, H, GameUI.col("text"), sr.size.x - 16.0, HORIZONTAL_ALIGNMENT_CENTER)
	_text(sr.position + Vector2(14, 48), what, T, GameUI.col("text"))
	_text(sr.position + Vector2(8, 48), Chain.num(held) + (" !" if bad else ""), H, _c("wait") if bad else GameUI.col("text"), sr.size.x - 22.0, HORIZONTAL_ALIGNMENT_RIGHT)


func _paint() -> void:
	if model.is_empty():
		return
	var W: Dictionary = GameUI.cfg.chain.words
	var T := int(GameUI.cfg.sizes.quiet)
	var H := int(GameUI.cfg.sizes.text)
	var size := canvas.size
	var col_w := 240.0
	var x0 := 16.0
	var xs := 392.0                                          # the storage column
	var sw := 240.0
	var xr := size.x - 16.0 - 330.0                          # the works and the market
	var lx := (xs + sw + xr) * 0.5                           # where an arrow's words stand, right of the storage column
	var has_works := not (model.works as Dictionary).is_empty()
	var row_h := 150.0
	var src: Array = model.sources
	var market_rows: Array = model.market
	var market_h := 46.0 + 24.0 * maxi(1, market_rows.size())
	var market_at := Vector2(xr, 0)
	var also_at := Vector2(x0, 0)                            # the product's "Also" line
	var also_words := ""
	var branch := {}                                         # the one way that goes to the market on its own: {"from", "ok", "amount"}
	var rows_end := 0.0
	if has_works:
		var wk: Dictionary = model.works
		var wr := Rect2(xr, 10.0, 330.0, maxf(108.0, row_h * (src.size() - 1) + 108.0))
		_box(wr, "building")
		_text(wr.position + Vector2(8, 28), "%s x %d" % [str(wk.name), int(wk.n)], H + 2, GameUI.col("text"), 314.0, HORIZONTAL_ALIGNMENT_CENTER)
		_text(wr.position + Vector2(8, 50), str(wk.recipe), T, GameUI.col("text"), 314.0, HORIZONTAL_ALIGNMENT_CENTER)
		_text(wr.position + Vector2(8, 72), str(W.can_make) % int(wk.can), H, GameUI.col("text"), 314.0, HORIZONTAL_ALIGNMENT_CENTER)
		if str(wk.why) != "":
			canvas.draw_multiline_string(canvas.get_theme_default_font(), wr.position + Vector2(10, 94), str(W.waiting) % str(wk.why), HORIZONTAL_ALIGNMENT_CENTER, 310.0, T, 3, _c("wait"))
		var res := Rect2(wr.position + Vector2(0, wr.size.y + 3.0), Vector2(330, 38))
		_box(res, "resource")
		_text(res.position + Vector2(14, 25), str(wk.good_name), H, GameUI.col("text"))
		_text(res.position + Vector2(22 + _width(str(wk.good_name), H), 25), str(W.a_day) % Chain.num(float(wk.made)), H, _c("bad") if bool(wk.without) else _c("good") if bool(wk.made_ok) else _c("wait"))
		market_at = Vector2(xr, res.end.y + 50.0)
		also_words = str(wk.also)
		for i in src.size():
			var s: Dictionary = src[i]
			var low := _maker(Vector2(x0, 10.0 + row_h * i), col_w, str(s.who), int(s.n), str(s.name), float(s.made), bool(s.made_ok), bool(s.without))
			rows_end = low.end.y
			var y := low.position.y + 19.0
			var from := Vector2(low.end.x, y)
			var has_store := not (s.store as Dictionary).is_empty()
			var up := y - 56.0 if has_store else y                # what is set aside parts from the line before the store houses
			var into := Vector2(wr.position.x, clampf(up, wr.position.y + 14.0, wr.end.y - 14.0))
			if not (s.stock as Dictionary).is_empty():        # the town's stock: one arrow in, one arrow out, on one line
				var sr := Rect2(xs, y - 32.0, sw, 64.0)
				_arrow([from, Vector2(sr.position.x, y)], true)
				_stop(sr, str(W.store), str(W.in_storage) % str(s.name), float(s.stock.held), false)
				_arrow([Vector2(sr.end.x, y), into], bool(s.carried_ok))
				_arrow_words(Vector2(lx, y), str(s.label), float(s.carried), bool(s.carried_ok))
			elif has_store:
				var split := from.x + 30.0
				_arrow([from, Vector2(split, y), Vector2(split, into.y), into], bool(s.carried_ok))
				_arrow_words(Vector2(lx, into.y), str(s.label), float(s.carried), bool(s.carried_ok))
			else:
				_arrow([from, into], bool(s.carried_ok))
				_arrow_words(Vector2(lx, y), str(s.label), float(s.carried), bool(s.carried_ok))
			if not (s.side as Dictionary).is_empty():         # families want this input too: its own way to the market
				branch = {"low": low, "y": y, "store": s.store, "ok": bool(s.side.ok), "amount": float(s.side.carried), "name": str(s.name)}
			rows_end = _under(s, low, xs + sw - x0)
		if not (model.out as Dictionary).is_empty() and not market_rows.is_empty():
			var a := Vector2(res.position.x + 165.0, res.end.y)
			_arrow([a, Vector2(a.x, market_at.y)], bool(model.out.ok))
			_arrow_words(Vector2(a.x, (a.y + market_at.y) * 0.5), str(W.transport), float(model.out.carried), bool(model.out.ok), true)
		also_at = Vector2(xr, market_at.y + market_h + 20.0)
	else:
		var s: Dictionary = src[0]
		var low := _maker(Vector2(x0, 40.0), col_w, str(s.who), int(s.n), str(s.name), float(s.made), bool(s.made_ok), bool(s.without))
		rows_end = low.end.y
		var y := low.position.y + 19.0
		market_at = Vector2(xr, y - market_h * 0.5)
		var from := Vector2(low.end.x, y)
		if not (s.stock as Dictionary).is_empty():
			var sr := Rect2(xs, y - 32.0, sw, 64.0)
			_arrow([from, Vector2(sr.position.x, y)], true)
			_stop(sr, str(W.store), str(W.in_storage) % str(s.name), float(s.stock.held), false)
			from = Vector2(sr.end.x, y)
		elif not (s.store as Dictionary).is_empty():          # makers -> store houses -> market, on one line
			var sr := Rect2(xs, y - 32.0, sw, 64.0)
			_arrow([from, Vector2(sr.position.x, y)], bool(s.store.in_ok))
			_arrow_words(Vector2((from.x + sr.position.x) * 0.5, y), str(W.transport), float(s.store.in), bool(s.store.in_ok))
			_stop(sr, "%s x %d" % [str(W.store_house), int(s.store.n)], str(W.waiting_here) % str(s.name), float(s.store.held), float(s.store.held) > 0.0)
			from = Vector2(sr.end.x, y)
		if not market_rows.is_empty():
			_arrow([from, Vector2(xr, y)], bool(s.carried_ok))
			_arrow_words(Vector2(lx, y), str(s.label), float(s.carried), bool(s.carried_ok))
		rows_end = _under(s, low, xr - x0 - 20.0)
	# the market at the end: supply against demand
	var side_y := -1.0
	if not market_rows.is_empty():
		var mr := Rect2(market_at, Vector2(330, market_h))
		_box(mr, "building")
		_text(mr.position + Vector2(16, 24), str(W.market), H + 1, GameUI.col("text"))
		_text(mr.position + Vector2(180, 24), str(W.supply), T - 1, GameUI.col("quiet"), 66.0, HORIZONTAL_ALIGNMENT_CENTER)
		_text(mr.position + Vector2(250, 24), str(W.demand), T - 1, GameUI.col("quiet"), 66.0, HORIZONTAL_ALIGNMENT_CENTER)
		for i in market_rows.size():
			var m: Dictionary = market_rows[i]
			var yy := mr.position.y + 48.0 + 24.0 * i
			_text(Vector2(mr.position.x + 16.0, yy), str(m.name), H, GameUI.col("text"))
			var short := bool(m.short)
			_text(Vector2(mr.position.x + 180.0, yy), Chain.num(float(m.supply)) + (" !" if short else ""), H, _c("bad") if short else GameUI.col("text"), 66.0, HORIZONTAL_ALIGNMENT_CENTER)
			_text(Vector2(mr.position.x + 250.0, yy), Chain.num(float(m.demand)), H, GameUI.col("text"), 66.0, HORIZONTAL_ALIGNMENT_CENTER)
			if not branch.is_empty() and str(m.name) == str(branch.name):
				side_y = yy - 5.0
	else:
		_text(Vector2(xr, market_at.y + 20.0), str(W.no_market), T, GameUI.col("quiet"), 330.0)
	if also_words != "":
		_text(also_at, also_words, T, GameUI.col("quiet"), 330.0)
	if not branch.is_empty() and side_y >= 0.0:
		var low: Rect2 = branch.low
		var st: Dictionary = branch.store
		if st.is_empty():                                     # straight down from the good, then across
			var fx := low.position.x + 60.0
			_arrow([Vector2(fx, maxf(low.end.y, rows_end)), Vector2(fx, side_y), Vector2(xr, side_y)], bool(branch.ok))
		else:                                                 # the good -> store houses, then down from them and across
			var y: float = branch.y
			var sr := Rect2(xs, y - 32.0, sw, 64.0)
			_arrow([Vector2(low.end.x, y), Vector2(sr.position.x, y)], bool(st.in_ok))
			_arrow_words(Vector2((low.end.x + 30.0 + sr.position.x) * 0.5, y), str(W.transport), float(st.in), bool(st.in_ok))
			_stop(sr, "%s x %d" % [str(W.store_house), int(st.n)], str(W.waiting_here) % str(branch.name), float(st.held), float(st.held) > 0.0)
			var fx := sr.position.x + sw * 0.5
			_arrow([Vector2(fx, sr.end.y), Vector2(fx, side_y), Vector2(xr, side_y)], bool(branch.ok))
		_arrow_words(Vector2(lx, side_y), str(W.transport), float(branch.amount), bool(branch.ok))
	# the town's carriers
	var K: Dictionary = model.carriers
	var lines := []
	if K.is_empty():
		lines.append([str(W.carry_free), "", ""])
	else:
		for g in K.lost:
			lines.append([str(W.lost) % str(g), str(W.a_day) % Chain.num(float(K.lost[g])), "wait"])
		if float(K.waiting) > 0.0:
			lines.append([str(W.waiting_carrier), Chain.num(float(K.waiting)), "wait"])
		for k in ["porters", "mules", "carts"]:
			lines.append([str(W[k]), str(W.busy) % [int(K[k][0]), int(K[k][1])], ""])
		if str(K.cart_note) != "":
			lines.append([str(K.cart_note), "", "note"])
	var kh := 38.0 + 21.0 * lines.size()
	var kr := Rect2(x0, maxf(rows_end + 22.0, size.y - kh - 34.0), 270.0, kh)
	if not has_works:
		kr.position = Vector2(xs, maxf(rows_end, 40.0 + 83.0) + 40.0)
	_box(kr, "store")
	_text(kr.position + Vector2(8, 24), str(W.carriers), H, GameUI.col("text"), 254.0, HORIZONTAL_ALIGNMENT_CENTER)
	for i in lines.size():
		var yy := kr.position.y + 46.0 + 21.0 * i
		var lc := _c("wait") if str(lines[i][2]) == "wait" else GameUI.col("text")
		_text(Vector2(kr.position.x + 14.0, yy), str(lines[i][0]), T, GameUI.col("quiet") if str(lines[i][2]) == "note" else GameUI.col("text"))
		_text(Vector2(kr.position.x + 8.0, yy), str(lines[i][1]), T, lc, 248.0, HORIZONTAL_ALIGNMENT_RIGHT)
	# what the colours mean
	var ly := size.y - 8.0
	var kx := x0 if not has_works else kr.end.x + 30.0
	canvas.draw_line(Vector2(kx, ly - 5.0), Vector2(kx + 26.0, ly - 5.0), _c("line"), 2.0)
	_text(Vector2(kx + 32.0, ly), str(W.key_ok), T, GameUI.col("quiet"))
	var kx2 := kx + 44.0 + _width(str(W.key_ok), T)
	canvas.draw_line(Vector2(kx2, ly - 5.0), Vector2(kx2 + 26.0, ly - 5.0), _c("wait"), 3.0)
	_text(Vector2(kx2 + 32.0, ly), str(W.key_bad), T, GameUI.col("quiet"))
	var kx3 := kx2 + 44.0 + _width(str(W.key_bad), T)
	_text(Vector2(kx3, ly), "12", T, _c("bad"))
	_text(Vector2(kx3 + 22.0, ly), str(W.key_red), T, GameUI.col("quiet"))
