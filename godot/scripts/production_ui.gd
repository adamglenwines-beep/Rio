class_name ProductionUI
extends PanelContainer
## P2: the production screen. One good at a time: a line for what was made (or brought in)
## and a line for what was used (or sent away), day by day, from the towns' records
## (records.gd). The player picks the good, the time span, and whose numbers: this town,
## every town on this island, or all towns. Drawing and buttons only: no rule lives here.

var field: PlotField
var good := ""
var span := 1                       # index into records.json "spans"
var scope := "town"                 # "town" / "island" / "all"
var head: Label
var summary: Label
var legend: HBoxContainer
var chart: LineChart
var second_head: Label
var second: LineChart
var goods_box: VBoxContainer
var scope_box: HBoxContainer
var span_box: HBoxContainer
var _sig := ""


func _ready() -> void:
	build()


## Make the parts (once).
func build() -> void:
	if head != null:
		return
	name = "Production"
	Records.ready()
	GameUI.ready()
	var back := GameUI.panel_style(true)
	back.bg_color.a = 1.0                                  # nothing of the map shows through the graph
	back.set_content_margin_all(14)
	add_theme_stylebox_override("panel", back)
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
	top.add_theme_constant_override("separation", 8)
	col.add_child(top)
	var title := GameUI.style_label(Label.new(), "heading")
	title.text = "Production"
	top.add_child(title)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(16, 0)
	top.add_child(gap)
	scope_box = HBoxContainer.new()
	top.add_child(scope_box)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(sp)
	span_box = HBoxContainer.new()
	top.add_child(span_box)
	var close := GameUI.style_button(Button.new())
	close.text = "Close"
	close.tooltip_text = "Close the production screen."
	close.pressed.connect(func(): visible = false)
	top.add_child(close)
	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 12)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(body)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(float(S.list_width), 0)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(scroll)
	goods_box = VBoxContainer.new()
	goods_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(goods_box)
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 4)
	body.add_child(right)
	head = GameUI.style_label(Label.new(), "text")
	head.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	right.add_child(head)
	legend = HBoxContainer.new()
	legend.add_theme_constant_override("separation", 18)
	right.add_child(legend)
	chart = LineChart.new()
	chart.empty_text = ""
	chart.custom_minimum_size = Vector2(0, float(S.chart_height))
	chart.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_child(chart)
	second_head = GameUI.style_label(Label.new(), "quiet")
	right.add_child(second_head)
	second = LineChart.new()
	second.empty_text = ""
	second.custom_minimum_size = Vector2(0, float(S.second_height))
	right.add_child(second)
	summary = GameUI.style_label(Label.new(), "quiet")
	summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	right.add_child(summary)
	visible = false


## The towns whose numbers are shown.
func towns() -> Array:
	var ids := Towns.ids()
	if scope == "all":
		return ids
	if scope == "island":
		var here := Island.which(Towns.book().at.x, Towns.book().at.y) if PlotField.land == "island" else 0
		return ids.filter(func(t): return PlotField.land != "island" or Island.which(Towns.book(t).at.x, Towns.book(t).at.y) == here)
	return [Towns.active]


func open(with_good := "") -> void:
	build()
	if with_good != "":
		good = with_good
	visible = true
	_sig = ""
	refresh()


func _pick(parent: Control, text: String, chosen: bool, tip: String, action: Callable) -> Button:
	var b := GameUI.style_button(Button.new(), chosen)
	b.text = text
	b.tooltip_text = tip
	b.pressed.connect(action)
	parent.add_child(b)
	return b


static func _clear(box: Control) -> void:
	for c in box.get_children():
		box.remove_child(c)
		c.queue_free()


## A good's name with a capital, for headings.
static func _title(key: String) -> String:
	var n := Records.name_of(key).replace(" (placeholder)", "")
	return n.left(1).to_upper() + n.substr(1)


static func _swatch(c: Color, words: String) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	var r := ColorRect.new()
	r.color = c
	r.custom_minimum_size = Vector2(18, 4)
	r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(r)
	var l := GameUI.style_label(Label.new(), "quiet")
	l.text = words
	h.add_child(l)
	return h


## Bring the screen up to date (called twice a second while it is open; it only rebuilds
## when the day, the town or a choice has changed).
func refresh() -> void:
	if not visible:
		return
	var ids := towns()
	var keys := Records.keys(ids)
	if good == "" or not keys.has(good):
		good = "fish" if keys.has("fish") else (str(keys[0]) if not keys.is_empty() else "")
	var sig := "%d|%s|%s|%d|%s|%s" % [Records.today, str(ids), good, span, scope, str(keys)]
	if sig == _sig:
		return
	_sig = sig
	var C: Dictionary = GameUI.cfg.production
	var made_c := Color(str(C.made))
	var used_c := Color(str(C.used))
	var many := Towns.ids().size() > 1
	_clear(scope_box)
	var tname := str(Towns.book().name) if str(Towns.book().name) != "" else "This town"
	_pick(scope_box, tname, scope == "town", "Only this town's numbers. (The top bar chooses the town.)", func():
		scope = "town"
		refresh())
	if many:
		_pick(scope_box, "This island", scope == "island", "Every town on this town's island, added up.", func():
			scope = "island"
			refresh())
		_pick(scope_box, "All towns", scope == "all", "Every town you have, added up.", func():
			scope = "all"
			refresh())
	_clear(span_box)
	var spans: Array = Records.cfg.spans
	for i in spans.size():
		_pick(span_box, str(spans[i].name), i == span, str(spans[i].tip), func():
			span = i
			refresh())
	_clear(goods_box)
	if not Records.on:
		head.text = "Production records are switched off (Test tools). Nothing is being written down."
	for key in keys:
		var net := 0.0
		var last: Dictionary = Records.series(ids, key, "made", 1)
		if not (last.values as Array).is_empty():
			net = float(last.values[0]) + float(Records.series(ids, key, "in", 1).values[0]) - float(Records.series(ids, key, "used", 1).values[0]) - float(Records.series(ids, key, "out", 1).values[0])
		var tail := ("+%d" % int(net)) if net > 0.0 else str(int(net))
		if not Records.is_stored(key) and not (last.values as Array).is_empty():   # day goods: made and used side by side (the rest is lost)
			tail = "%d / %d" % [int(float(last.values[0]) + float(Records.series(ids, key, "in", 1).values[0])), int(float(Records.series(ids, key, "used", 1).values[0]) + float(Records.series(ids, key, "out", 1).values[0]))]
		var b := _pick(goods_box, "%s   %s" % [_title(key), tail], key == good,
			("Show %s. The number is the last day's change in the stock: made and brought in, less used and sent away." if Records.is_stored(key) else "Show %s. The numbers are the last day's made (or brought in) / used (or sent away), in families supplied. What is left over at the end of a day is lost.") % Records.name_of(key), func():
			good = key
			refresh())
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if GameUI.icon(key) != null:
			GameUI.set_icon(b, key, int(GameUI.cfg.icons.bar))
	_clear(legend)
	if good == "":
		chart.show_data([], 1, "")
		second.show_data([], 1, "")
		second_head.text = ""
		summary.text = ""
		if Records.on:
			head.text = "Nothing recorded yet. The first numbers come with the next rent day."
		return
	var days := int(spans[span].days)
	var made: Dictionary = Records.series(ids, good, "made", days)
	var inn: Array = Records.series(ids, good, "in", days).values
	var used: Array = Records.series(ids, good, "used", days).values
	var out: Array = Records.series(ids, good, "out", days).values
	var lost: Array = Records.series(ids, good, "lost", days).values
	var stock: Array = Records.series(ids, good, "stock", days).values
	var up := []
	var down := []
	for i in (made.values as Array).size():
		up.append(float(made.values[i]) + float(inn[i]))
		down.append(float(used[i]) + float(out[i]))
	var stored := Records.is_stored(good)
	var unit := "coin" if good == "coin" else ("pieces" if stored else "families supplied")
	var whose := tname if scope == "town" else ("this island's towns" if scope == "island" else "all towns")
	var up_words := "Made or brought in" if good != "coin" else "Coin in"
	var down_words := "Used or sent away" if good != "coin" else "Coin out"
	legend.add_child(_swatch(made_c, up_words))
	legend.add_child(_swatch(used_c, down_words))
	chart.show_data([{"name": up_words, "colour": made_c, "values": up}, {"name": down_words, "colour": used_c, "values": down}], int(made.first), unit)
	var n := up.size()
	if n == 0:
		head.text = "%s in %s: nothing recorded yet." % [_title(good), whose]
		second.show_data([], 1, "")
		second_head.text = ""
		summary.text = ""
		return
	var avg_up := 0.0
	var avg_down := 0.0
	for i in n:
		avg_up += float(up[i]) / n
		avg_down += float(down[i]) / n
	var verdict := "About even"
	if avg_up > avg_down * 1.08 + 0.3:
		verdict = "More comes in than is used: the stock grows" if stored else "More is made than is used: the rest is lost each day"
	elif avg_down > avg_up * 1.08 + 0.3:
		verdict = "More is used than comes in: the stock is falling"
	if n == 1:
		head.text = "%s in %s on the last day: %s %s, %s %s (%s). %s." % [_title(good), whose, LineChart._num(avg_up), up_words.to_lower(), LineChart._num(avg_down), down_words.to_lower(), unit, verdict]
	else:
		head.text = "%s in %s over %d days: %s a day %s, %s a day %s (%s). %s." % [_title(good), whose, n, LineChart._num(avg_up), up_words.to_lower(), LineChart._num(avg_down), down_words.to_lower(), unit, verdict]
	if stored:
		second_head.text = "In stock (%s)" % unit
		second.show_data([{"name": "In stock", "colour": GameUI.col("quiet"), "values": stock}], int(made.first), unit)
	else:
		second_head.text = "Lost: left unsold at the end of the day (%s)" % unit
		second.show_data([{"name": "Lost", "colour": GameUI.col("quiet"), "values": lost}], int(made.first), unit)
	var by := Records.latest_by(ids, good)
	var parts := PackedStringArray()
	for reason in Records.cfg.reasons:
		if int(by.get(reason, 0)) != 0:
			parts.append("%d %s" % [int(by[reason]), str(Records.cfg.reasons[reason].words)])
	summary.text = "Day %d: %s." % [Records.today, ", ".join(parts) if not parts.is_empty() else "nothing moved"]
