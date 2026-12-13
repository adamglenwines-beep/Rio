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
var limits_row: HBoxContainer       # P4: this town's limit and reserve for the good shown
var who_box: VBoxContainer          # P3: who makes it, who uses it, and what is held back
var jumped := Callable()            # P3, for tests: called with the place a click jumps to
var _turn := {}                     # which of a line's places the next click goes to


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
	limits_row = HBoxContainer.new()                       # P4
	limits_row.name = "Limits"
	limits_row.add_theme_constant_override("separation", 6)
	right.add_child(limits_row)
	var side := ScrollContainer.new()                      # P3
	side.name = "Who"
	side.custom_minimum_size = Vector2(float(S.who_width), 0)
	side.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(side)
	who_box = VBoxContainer.new()
	who_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	who_box.add_theme_constant_override("separation", 4)
	side.add_child(who_box)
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


## P3: go and look: the camera jumps to the place, the screen closes, the words stay as a note.
func jump(at: Vector2, words: String) -> void:
	if jumped.is_valid():
		jumped.call(at)
	if field != null:
		if field.jump_to.is_valid():
			field.jump_to.call(at)
		if field.game_ui:
			field.game_ui.toast(words)
	visible = false


func _who_head(text: String) -> void:
	var l := GameUI.style_label(Label.new(), "heading")
	l.text = text
	l.add_theme_font_size_override("font_size", int(GameUI.cfg.sizes.text))
	who_box.add_child(l)


func _who_line(text: String, places: Array, tip: String, problem := false) -> void:
	if places.is_empty():
		var l := GameUI.style_label(Label.new(), "quiet")
		l.text = text
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(float(GameUI.cfg.production.who_width) - 16.0, 0)
		who_box.add_child(l)
		return
	var b := GameUI.style_button(Button.new())
	b.text = text
	b.tooltip_text = tip
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.custom_minimum_size = Vector2(float(GameUI.cfg.production.who_width) - 16.0, 0)
	b.add_theme_font_size_override("font_size", int(GameUI.cfg.sizes.quiet))
	if problem:
		b.add_theme_color_override("font_color", GameUI.col("problem"))
		b.add_theme_color_override("font_hover_color", GameUI.col("problem"))
	b.pressed.connect(func():
		var k := int(_turn.get(text, 0)) % places.size()
		_turn[text] = k + 1
		jump(places[k], text))
	who_box.add_child(b)


## P3: the column on the right: who makes the good, who uses it, and what is held back, from the
## latest day's records. A line with a place is a button: click to go and look.
func _fill_who(ids: Array) -> void:
	_clear(who_box)
	if good == "" or not Records.on:
		return
	var by := Records.latest_by(ids, good)
	var many := ids.size() > 1
	_who_head("Who makes it")
	var n := 0
	for g in Records.latest_who(ids, good, "makers"):
		var where := (" (%s)" % str(Towns.book(int(g.town)).name)) if many else ""
		_who_line(str(g.words) + where, g.places, "Click to go and look%s." % (" (click again for the next house)" if (g.places as Array).size() > 1 else ""))
		n += 1
	for reason in Records.cfg.reasons:
		var side := str(Records.cfg.reasons[reason].side)
		if (side == "made" or side == "in") and int(by.get(reason, 0)) > 0 and not (reason in ["made", "outpost"] and n > 0):
			_who_line("%d %s" % [int(by[reason]), str(Records.cfg.reasons[reason].words)], [], "")
			n += 1
	if n == 0:
		_who_line("Nobody, on the last day.", [], "")
	_who_head("Who uses it")
	n = 0
	for g in Records.latest_who(ids, good, "users"):
		var where := (" (%s)" % str(Towns.book(int(g.town)).name)) if many else ""
		_who_line(str(g.words) + where, g.places, "Click to go and look.")
		n += 1
	for reason in Records.cfg.reasons:
		var side := str(Records.cfg.reasons[reason].side)
		if (side == "used" or side == "out" or side == "lost") and int(by.get(reason, 0)) > 0 and not (reason == "workshops" and n > 0):
			_who_line("%d %s" % [int(by[reason]), str(Records.cfg.reasons[reason].words)], [], "")
			n += 1
	if n == 0:
		_who_line("Nobody, on the last day.", [], "")
	_who_head("Held back")
	var held := Records.latest_idle_for(ids, good)
	var lines := {}                                        # the same words from several houses make one line with several places
	var order := []
	for w in held:
		var where := (" (%s)" % str(Towns.book(int(w.town)).name)) if many else ""
		var text := Records.idle_words(w) + where
		if not lines.has(text):
			lines[text] = {"places": [], "hard": false}
			order.append(text)
		if w.has("at"):
			lines[text].places.append(w.at)
		lines[text].hard = bool(lines[text].hard) or not bool(w.get("soft", false))
	for text in order:
		var np := (lines[text].places as Array).size()
		_who_line(text + (" (at %d houses)" % np if np > 1 else ""), lines[text].places, "Click to go and look%s." % (" (click again for the next)" if np > 1 else ""), bool(lines[text].hard))
	if held.is_empty():
		_who_line("Nothing: every maker of it worked a full day.", [], "")


func _small(text: String) -> Label:
	var l := GameUI.style_label(Label.new(), "quiet")
	l.text = text
	limits_row.add_child(l)
	return l


func _step(text: String, tip: String, action: Callable) -> Button:
	var b := _pick(limits_row, text, false, tip, action)
	b.custom_minimum_size = Vector2(30, 0)
	return b


## P4: the row under the graphs: this town's limit and reserve for the good shown, and the
## buttons that give the same settings to other towns. Limits.gd has the rules.
func _fill_limits() -> void:
	_clear(limits_row)
	Limits.ready()
	if good == "" or not Limits.on or not (Limits.can_limit(good) or Limits.can_reserve(good)):
		return
	var b := Towns.book()
	var again := func():
		_sig = ""
		if field != null:
			field.refresh(false)                             # the town's day is worked out again with the new setting
		refresh()
	if Limits.can_limit(good):
		_small("Stop making at")
		_step("-", "Lower %s's limit on %s by %d. Below %d the limit is taken away." % [str(b.name), good, int(Limits.cfg.step), int(Limits.cfg.least)], func():
			Limits.change_limit(Towns.book(), good, -1)
			again.call())
		var v := GameUI.style_label(Label.new(), "text")
		v.name = "LimitValue"
		v.text = Limits.limit_words(b, good)
		v.custom_minimum_size = Vector2(62, 0)
		v.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		limits_row.add_child(v)
		_step("+", "A limit on %s in %s: once the stock holds this much, the town's makers of it (and its outposts) add no more. First click: %d." % [good, str(b.name), int(Limits.cfg.first)], func():
			Limits.change_limit(Towns.book(), good, 1)
			again.call())
	if Limits.can_reserve(good):
		_small("   Workshops leave")
		_step("-", "Lower the reserve of %s by %d." % [good, int(Limits.cfg.reserve_step)], func():
			Limits.change_reserve(Towns.book(), good, -1)
			again.call())
		var v2 := GameUI.style_label(Label.new(), "text")
		v2.name = "ReserveValue"
		v2.text = str(Limits.reserve(b, good))
		v2.custom_minimum_size = Vector2(40, 0)
		v2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		limits_row.add_child(v2)
		_step("+", "A reserve of %s in %s: workshops use it only while the stock is above this much. Building and new homes may still use it." % [good, str(b.name)], func():
			Limits.change_reserve(Towns.book(), good, 1)
			again.call())
	if Towns.ids().size() > 1:
		var here := Island.which(b.at.x, b.at.y) if PlotField.land == "island" else 0
		var same := []
		var all := []
		for t in Towns.ids():
			all.append(Towns.book(t))
			if PlotField.land != "island" or Island.which(Towns.book(t).at.x, Towns.book(t).at.y) == here:
				same.append(Towns.book(t))
		var sp := Control.new()
		sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		limits_row.add_child(sp)
		_small("Copy %s's limits to" % str(b.name))
		var said := func(n: int, where: String):
			if field != null and field.game_ui:
				field.game_ui.toast("%s's limits and reserves copied to %d other town%s %s." % [str(Towns.book().name), n, "" if n == 1 else "s", where])
			again.call()
		var ib := _pick(limits_row, "This island", false, "Give every other town on this island the same limits and reserves as %s, for every good." % str(b.name), func():
			said.call(Limits.copy(Towns.book(), same), "on this island"))
		ib.disabled = same.size() < 2
		_pick(limits_row, "All towns", false, "Give every other town the same limits and reserves as %s, for every good." % str(b.name), func():
			said.call(Limits.copy(Towns.book(), all), "in all"))


## Issue 13: one line on how a good was carried on the last day in these towns: by its makers, by
## porters (families with no work), by mule, by cart, and how much waited. "" if nothing was carried.
func carry_line(ids: Array, key: String) -> String:
	if field == null or not Carrying.on:
		return ""
	var sum := {"own": 0, "porter": 0, "mule": 0, "cart": 0, "waited": 0}
	for tid in ids:
		var g: Dictionary = field.trade_by.get(int(tid), {}).get("carry", {}).get("goods", {}).get(key, {})
		for k in sum:
			sum[k] = int(sum[k]) + int(g.get(k, 0))
	var W: Dictionary = GameUI.cfg.get("carry_words", {})
	var parts := PackedStringArray()
	for k in ["own", "porter", "mule", "cart"]:
		if int(sum[k]) > 0:
			parts.append(str(W.get(k, "%d " + k)) % int(sum[k]))
	if parts.is_empty() and int(sum.waited) == 0:
		return ""
	var t := str(W.get("head", "Carried on the last day: %s.")) % (", ".join(parts) if not parts.is_empty() else str(W.get("nothing", "nothing")))
	if int(sum.waited) > 0:
		t += " " + str(W.get("waited", "%d waited for a carrier.")) % int(sum.waited)
	return t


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
		var stopped := false                                   # P3: a real stoppage (not just a smaller yield) marks the good
		for w in Records.latest_idle_for(ids, key):
			stopped = stopped or not bool(w.get("soft", false))
		var b := _pick(goods_box, "%s   %s%s" % [_title(key), tail, "   !" if stopped else ""], key == good,
			("Show %s. The number is the last day's change in the stock: made and brought in, less used and sent away." if Records.is_stored(key) else "Show %s. The numbers are the last day's made (or brought in) / used (or sent away), in families supplied. What is left over at the end of a day is kept until it spoils (fish: one day).") % Records.name_of(key), func():
			good = key
			refresh())
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if stopped:
			b.add_theme_color_override("font_color", GameUI.col("problem"))
			b.add_theme_color_override("font_hover_color", GameUI.col("problem"))
			b.tooltip_text += " The ! means something that makes or sells it stood idle on the last day: see Held back."
		if GameUI.icon(key) != null:
			GameUI.set_icon(b, key, int(GameUI.cfg.icons.bar))
	_clear(legend)
	if good == "":
		_clear(who_box)
		_clear(limits_row)
		chart.show_data([], 1, "")
		second.show_data([], 1, "")
		second_head.text = ""
		summary.text = ""
		if Records.on:
			head.text = "Nothing recorded yet. The first numbers come with the next rent day."
		return
	_fill_who(ids)
	_fill_limits()
	var days := int(spans[span].days)
	var made: Dictionary = Records.series(ids, good, "made", days)
	var inn: Array = Records.series(ids, good, "in", days).values
	var used: Array = Records.series(ids, good, "used", days).values
	var out: Array = Records.series(ids, good, "out", days).values
	var lost: Array = Records.series(ids, good, "lost", days).values
	var stock: Array = Records.series(ids, good, "stock", days).values
	var up := []
	var down := []
	var kin: Array = Records.series(ids, good, "kept_in", days).values     # issue 19: what was kept from one day to the next is neither
	var kout: Array = Records.series(ids, good, "kept_out", days).values   # brought in nor sent away
	for i in (made.values as Array).size():
		up.append(float(made.values[i]) + float(inn[i]) - float(kin[i]))
		down.append(float(used[i]) + float(out[i]) - float(kout[i]))
	var stored := Records.is_stored(good)
	var unit := "coin" if good == "coin" else ("pieces" if stored else "families supplied")
	var whose := tname if scope == "town" else ("this island's towns" if scope == "island" else "all towns")
	var up_words := "Made or brought in" if good != "coin" else "Coin in"
	var down_words := "Used (makers' own use too) or sent away" if good != "coin" else "Coin out"   # issue 9: it counts what the makers keep for themselves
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
		verdict = "More comes in than is used: the stock grows" if stored else ("More is made than is used: the rest is lost each day" if Keeping.keeps(good) == 1 else "More is made than is used: the rest is kept until it spoils (%s)" % Keeping.words(good))
	elif avg_down > avg_up * 1.08 + 0.3:
		verdict = "More is used than comes in: the stock is falling"
	if n == 1:
		head.text = "%s in %s on the last day: %s %s, %s %s (%s). %s." % [_title(good), whose, LineChart._num(avg_up), up_words.to_lower(), LineChart._num(avg_down), down_words.to_lower(), unit, verdict]
	else:
		head.text = "%s in %s over %d days: %s a day %s, %s a day %s (%s). %s." % [_title(good), whose, n, LineChart._num(avg_up), up_words.to_lower(), LineChart._num(avg_down), down_words.to_lower(), unit, verdict]
	if field != null:                                          # issue 9: how many families want what this good gives, and how many went without today
		var tally: Dictionary = field.need_tally(ids, good)
		if int(tally.get("wanted", 0)) > 0:
			var short := int(tally.wanted) - int(tally.got)
			var line := "Wanted by families: %d a day (%s)." % [int(tally.wanted), str(tally.words)]
			if short > 0:
				line = "Short: %d famil%s got no %s today. " % [short, "y" if short == 1 else "ies", str(tally.words)] + line
			head.text = line + "\n" + head.text
	if stored:
		second_head.text = "In stock (%s)" % unit
		second.show_data([{"name": "In stock", "colour": GameUI.col("quiet"), "values": stock}], int(made.first), unit)
	else:
		second_head.text = ("Lost: left unsold at the end of the day (%s)" if Keeping.keeps(good) == 1 else ("Lost (%s): none, it never spoils; what is left is kept for the next day" if Keeping.keeps(good) < 0 else "Lost: spoiled (%s); it " + Keeping.words(good))) % unit
		second.show_data([{"name": "Lost", "colour": GameUI.col("quiet"), "values": lost}], int(made.first), unit)
	var by := Records.latest_by(ids, good)
	var parts := PackedStringArray()
	for reason in Records.cfg.reasons:
		if int(by.get(reason, 0)) != 0:
			parts.append("%d %s" % [int(by[reason]), str(Records.cfg.reasons[reason].words)])
	summary.text = "Day %d: %s." % [Records.today, ", ".join(parts) if not parts.is_empty() else "nothing moved"]
	var cl := carry_line(ids, good)                          # issue 13: how this good was carried today
	if cl != "":
		summary.text += "\n" + cl
	if good == "stone" and Origins.on:                         # M1: where the stone in stock came from
		var heap := {}
		for tid in ids:
			Origins.settle_book(Towns.book(int(tid)))
			Origins.pour(Origins.heap(Towns.book(int(tid))), heap)
		summary.text += " In stock: %s." % Origins.words(heap)
