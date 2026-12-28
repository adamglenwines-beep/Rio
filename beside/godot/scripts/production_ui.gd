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
# v1.170: the screen after Adam's mock-up (supply against demand, numbered causes, a fix line)
var sort := "level"                 # the goods list: "level" (by housing level, then A to Z) or "az"
var sort_box: HBoxContainer
var title_l: Label
var spoil_row: HBoxContainer            # O5
var cards: HBoxContainer            # "Short by" and "To fix it", for goods families ask for
var short_big: Label
var short_sub: Label
var fix_big: Label
var fix_sub: Label
var chain_button: Button
var track_button: Button
var chain: ChainUI                  # the resource chain screen (set by GameUI)
var _causes: Array = []             # [{"n": number, "day": day}] the numbered causes of the good shown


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
	var left := VBoxContainer.new()
	left.custom_minimum_size = Vector2(float(S.list_width), 0)
	left.add_theme_constant_override("separation", 6)
	body.add_child(left)
	sort_box = HBoxContainer.new()
	sort_box.name = "Sort"
	sort_box.add_theme_constant_override("separation", 6)
	left.add_child(sort_box)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	left.add_child(scroll)
	goods_box = VBoxContainer.new()
	goods_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(goods_box)
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 4)
	body.add_child(right)
	var trow := HBoxContainer.new()
	trow.add_theme_constant_override("separation", 18)
	right.add_child(trow)
	title_l = GameUI.style_label(Label.new(), "heading")
	trow.add_child(title_l)
	var tsp := Control.new()
	tsp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	trow.add_child(tsp)
	legend = HBoxContainer.new()
	legend.add_theme_constant_override("separation", 18)
	trow.add_child(legend)
	chart = LineChart.new()
	chart.empty_text = ""
	chart.custom_minimum_size = Vector2(0, float(S.chart_height))
	chart.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_child(chart)
	spoil_row = HBoxContainer.new()                        # O5: what spoiled last night, in the colour of its bars
	spoil_row.name = "Spoiled"
	spoil_row.add_theme_constant_override("separation", 8)
	right.add_child(spoil_row)
	cards = HBoxContainer.new()
	cards.name = "Cards"
	cards.add_theme_constant_override("separation", 10)
	right.add_child(cards)
	var mk := func(caption: String) -> Array:
		var pc := PanelContainer.new()
		var sb := StyleBoxFlat.new()
		sb.bg_color = GameUI.col("raised")
		sb.set_corner_radius_all(5)
		sb.set_content_margin_all(10)
		pc.add_theme_stylebox_override("panel", sb)
		pc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cards.add_child(pc)
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 1)
		pc.add_child(v)
		var cap := GameUI.style_label(Label.new(), "quiet")
		cap.text = caption
		v.add_child(cap)
		var big := GameUI.style_label(Label.new(), "heading")
		big.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(big)
		var sub := GameUI.style_label(Label.new(), "quiet")
		sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(sub)
		return [big, sub]
	var c1: Array = mk.call(str(S.words.short_by))
	short_big = c1[0]
	short_sub = c1[1]
	var c2: Array = mk.call(str(S.words.to_fix))
	fix_big = c2[0]
	fix_sub = c2[1]
	second_head = GameUI.style_label(Label.new(), "quiet")
	right.add_child(second_head)
	second = LineChart.new()
	second.empty_text = ""
	second.custom_minimum_size = Vector2(0, float(S.second_height))
	right.add_child(second)
	head = GameUI.style_label(Label.new(), "quiet")
	head.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	right.add_child(head)
	summary = GameUI.style_label(Label.new(), "quiet")
	summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	right.add_child(summary)
	limits_row = HBoxContainer.new()                       # P4
	limits_row.name = "Limits"
	limits_row.add_theme_constant_override("separation", 6)
	right.add_child(limits_row)
	var side_col := VBoxContainer.new()
	side_col.custom_minimum_size = Vector2(float(S.who_width), 0)
	side_col.add_theme_constant_override("separation", 8)
	body.add_child(side_col)
	var side := ScrollContainer.new()                      # P3
	side.name = "Who"
	side.size_flags_vertical = Control.SIZE_EXPAND_FILL
	side.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	side_col.add_child(side)
	chain_button = GameUI.style_button(Button.new(), true)   # v1.170: to the resource chain of the good shown
	chain_button.name = "OpenChain"
	chain_button.tooltip_text = "Where this good comes from, how it is carried and where it gets stuck."
	chain_button.pressed.connect(func():
		if chain != null and good != "":
			visible = false
			chain.open(good, towns()))
	side_col.add_child(chain_button)
	track_button = GameUI.style_button(Button.new())        # plan T3: show this good on the map
	track_button.name = "TrackOnMap"
	track_button.pressed.connect(func():
		if Track.toggle(good) != "":
			visible = false
		_sig = "")
	side_col.add_child(track_button)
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
func _fill_who(ids: Array, span_days := 7) -> void:
	_clear(who_box)
	_causes = []
	if good == "" or not Records.on:
		return
	var by := Records.latest_by(ids, good)
	var many := ids.size() > 1
	# v1.170: Why. Each cause has a number; the same number stands on the graph above the day it began.
	_who_head(str(GameUI.cfg.production.words.why))
	var num := 0
	var ws: Dictionary = Records.series(ids, good, "wanted", span_days)
	var want: Array = ws.values
	var start := -1
	for i in want.size():
		if start < 0 and float(want[i]) > 0.0:
			start = i
	if start >= 0 and float(want[-1]) > float(want[start]):
		var rise := 0.0
		var at := start
		for i in range(start + 1, want.size()):
			if float(want[i]) - float(want[i - 1]) > rise:
				rise = float(want[i]) - float(want[i - 1])
				at = i
		num += 1
		var more := int(float(want[-1]) - float(want[start]))
		_who_line(str(GameUI.cfg.production.words.more_want) % [num, more, "y wants" if more == 1 else "ies want", int(ws.first) + start], [], "")
		_causes.append({"n": num, "day": int(ws.first) + at})
	var held := Records.latest_idle_for(ids, good)
	var lines := {}                                        # the same words from several houses make one line with several places
	var order := []
	for w in held:
		var where := (" (%s)" % str(Towns.book(int(w.town)).name)) if many else ""
		var text := Records.idle_words(w) + where
		if not lines.has(text):
			lines[text] = {"places": [], "hard": false, "since": Records.idle_since(w)}
			order.append(text)
		if w.has("at"):
			lines[text].places.append(w.at)
		lines[text].hard = bool(lines[text].hard) or not bool(w.get("soft", false))
		lines[text].since = mini(int(lines[text].since), Records.idle_since(w))
	for text in order:
		var np := (lines[text].places as Array).size()
		num += 1
		_who_line("%d.  %s" % [num, text + (" (at %d houses)" % np if np > 1 else "")], lines[text].places, "Click to go and look%s." % (" (click again for the next)" if np > 1 else ""), bool(lines[text].hard))
		_causes.append({"n": num, "day": int(lines[text].since)})
	if num == 0:
		_who_line("Nothing: every maker of it worked a full day.", [], "")
	_who_head("Who makes it")
	var n := 0
	for g in Records.latest_who(ids, good, "makers"):
		var where := (" (%s)" % str(Towns.book(int(g.town)).name)) if many else ""
		_who_line(str(g.words) + where, g.places, "Click to go and look%s." % (" (click again for the next house)" if (g.places as Array).size() > 1 else ""))
		n += 1
	for reason in Records.cfg.reasons:
		var side := str(Records.cfg.reasons[reason].side)
		if (side == "made" or side == "in") and int(by.get(reason, 0)) > 0 and not (reason in ["made", "outpost"] and n > 0):
			_who_line("%d %s" % [int(by[reason]), Records.why_words(str(reason), good)], [], "")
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
			_who_line("%d %s" % [int(by[reason]), Records.why_words(str(reason), good)], [], "")
			n += 1
	if n == 0:
		_who_line("Nobody, on the last day.", [], "")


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
		_step("-", "Lower %s's limit on %s by %d." % [str(b.name), good, int(Limits.cfg.step)] + ("" if Limits.by_rule(good) >= 0 else " Below %d: %s." % [int(Limits.cfg.least), "by itself, at about %d days of what the town uses" % int(Trades.cfg.keeping.rest.days) if Keeping.rests(good) else "there is no limit"]), func():
			Limits.change_limit(Towns.book(), good, -1)
			again.call())
		var v := GameUI.style_label(Label.new(), "text")
		v.name = "LimitValue"
		v.text = Limits.limit_words(b, good)
		v.custom_minimum_size = Vector2(62, 0)
		v.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		limits_row.add_child(v)
		_step("+", "A limit on %s in %s: once the stock holds this much, the town's makers of it (and its outposts) add no more." % [good, str(b.name)] + ("" if Limits.by_rule(good) >= 0 else ("" if Keeping.rests(good) else " First click: %d." % int(Limits.cfg.first))), func():
			Limits.change_limit(Towns.book(), good, 1)
			again.call())
	var LT := CarryNow.town(int(b.id))
	if StockLive.has(good) and not LT.is_empty():             # O11 step 8: what the limit is held against, and what is still on its way to it
		var road := int(StockLive.outside(LT).get(good, 0))
		var nl := GameUI.style_label(Label.new(), "quiet")
		nl.name = "StockNow"
		nl.text = str(GameUI.cfg.carry_words.stock_now) % int(b.stock.get(good, 0)) + (str(GameUI.cfg.carry_words.stock_road) % road if road > 0 else "")
		limits_row.add_child(nl)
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
	var sum := {"own": 0, "porter": 0, "mule": 0, "cart": 0, "waited": 0}
	for tid in ids:                                           # O11: as it was really carried, trip by trip
		var D := CarryNow.last_day(CarryNow.town(int(tid)))
		var g: Dictionary = D.get("good", {}).get(key, {})
		for k in g:
			sum["porter" if k == "dock" else k] += int(g[k])
		sum.waited += int(D.get("late", {}).get(key, 0))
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


## v1.170: the housing level that first asks for what this good gives (99 = none: building goods, coin).
static func level_of(key: String) -> int:
	Households.ready()
	Trades.ready()
	var need := ""
	if Trades.cfg.goods.has(key) and Trades.cfg.goods[key] is Dictionary:
		need = str(Trades.cfg.goods[key].get("need", ""))
	elif Households.cfg.needs.has(key):
		need = key
	var best := 99
	if need == "":
		return best
	for l in Households.cfg.levels:
		if str(l).is_valid_int() and (Households.cfg.levels[l].get("needs", []) as Array).has(need):
			best = mini(best, int(l))
	return best


static func _one(ids: Array, key: String, what: String) -> float:
	var v: Array = Records.series(ids, key, what, 1).values
	return float(v[0]) if not v.is_empty() else 0.0


## v1.170: the few words beside a good in the list: {"text", "trouble"}. A good that is stored says how many
## days its stock lasts at the last week's use; a day good says whether every family that wants it got it.
static func badge_of(ids: Array, key: String) -> Dictionary:
	var W: Dictionary = GameUI.cfg.production.words
	if (Records.series(ids, key, "made", 1).values as Array).is_empty():
		return {"text": "", "trouble": false}
	var short := _one(ids, key, "wanted") > _one(ids, key, "got")
	if Records.is_stored(key):
		var stock := int(_one(ids, key, "stock"))
		if key == "coin":
			return {"text": str(stock), "trouble": false}
		var u: Array = Records.series(ids, key, "used", 7).values
		var o: Array = Records.series(ids, key, "out", 7).values
		var use := 0.0
		for i in u.size():
			use += (float(u[i]) + float(o[i])) / float(u.size())
		if stock <= 0:
			return {"text": str(W.none_left), "trouble": use > 0.0 or short}
		if use <= 0.0:
			return {"text": str(W.in_stock) % stock, "trouble": short}
		var d := float(stock) / use
		var most := float(GameUI.cfg.production.days_most)
		return {"text": str(W.days_plus) % int(most) if d >= most else (str(W.under_day) if d < 1.0 else str(W.days) % [int(d), "" if int(d) == 1 else "s"]), "trouble": short}
	if _one(ids, key, "wanted") > 0.0:
		return {"text": str(W.short_today) if short else str(W.enough), "trouble": short}
	if level_of(key) < 99:
		return {"text": str(W.no_demand), "trouble": false}      # made, but no family asks for it yet
	return {"text": "%d / %d" % [int(_one(ids, key, "made") + _one(ids, key, "in")), int(_one(ids, key, "used") + _one(ids, key, "out"))], "trouble": false}


## v1.170: what closes the gap, in plain words: [headline, second line]. `short` = families without it.
func fix_words(ids: Array, short: int, lost: int) -> Array:
	var W: Dictionary = GameUI.cfg.production.words
	if short <= 0:
		return [str(W.fix_none), ""]
	var makers := Records.latest_who(ids, good, "makers")
	var fams := 0
	var amount := 0
	var job := ""
	for m in makers:
		if int(m.n) > 0:
			fams += int(m.n)
			amount += int(m.amount)
			job = str(m.job).replace(" (placeholder)", "").to_lower() if job == "" else job
	var idle := 0
	for w in Records.latest_idle_for(ids, good):
		if str(w.get("key", w.get("good", ""))) == good and not bool(w.get("soft", false)) and str(w.get("reason", "")) in ["no_boat", "no_hull", "no_workers", "no_input", "no_press", "no_terrace", "no_pans"]:
			idle += int(w.get("n", 0))
	var per := int(round(float(amount) / float(fams))) if fams > 0 else 0
	if lost >= short:                                       # enough is made; it does not reach the families
		return [str(W.fix_lost), str(W.fix_lost_sub) % lost]
	if Keeping.rests(good) and _one(ids, good, "kept_out") >= short:   # O8, O9: it lies there, and its makers may be resting: more of them would not help
		return [str(W.fix_lost), str(W.fix_kept_sub) % int(_one(ids, good, "kept_out"))]
	if per <= 0:
		return [str(W.fix_nobody) % Records.name_of(good), ""]
	if idle > 0:
		if idle * per >= short:
			return [str(W.fix_idle) % [idle, job, "y" if idle == 1 else "ies"], str(W.fix_idle_sub)]
		var more := int(ceil(float(short - idle * per) / float(per)))
		return [str(W.fix_idle_more) % [idle, job, "y" if idle == 1 else "ies", more], str(W.fix_idle_more_sub) % (short - idle * per)]
	var add := int(ceil(float(short) / float(per)))
	return [str(W.fix_add) % [add, job, "y" if add == 1 else "ies"], str(W.fix_add_sub) % per]


## O5 (28 Dec 2026): is the good shown a food that spoils (all food too)? Then the graph has its bars, and a line under it says how many last night.
func _spoils() -> bool:
	return good == "food" or (Records.is_food(good) and not Records.is_stored(good) and Keeping.keeps(good) >= 0)


## O5: the line under the graph ("Spoiled last night: 9 fish"). Returns the days' numbers for the bars ([] = this good has none).
func _fill_spoiled(ids: Array, lost: Array, days: int) -> Array:
	if not _spoils() or lost.is_empty():
		return []
	var C: Dictionary = GameUI.cfg.production
	var W: Dictionary = C.words
	spoil_row.visible = true
	var last := int(lost[-1])
	var what := str(W.crate if last == 1 else W.crates) if good == "food" else (str(C.one.get(good, good)) if last == 1 else Records.name_of(good))
	var mark := ColorRect.new()
	mark.color = Color(str(C.spoiled))
	mark.custom_minimum_size = Vector2(12, 12)
	mark.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	spoil_row.add_child(mark)
	var big := GameUI.style_label(Label.new(), "heading")
	big.name = "SpoiledLastNight"
	big.text = str(W.spoiled_night) % [last, what]
	if last > 0:
		big.add_theme_color_override("font_color", Color(str(C.spoiled)))
	spoil_row.add_child(big)
	if lost.size() > 1:
		var sum := 0
		for v in lost:
			sum += int(v)
		var more := GameUI.style_label(Label.new(), "quiet")
		more.text = "·  " + str(W.spoiled_span) % [sum, lost.size()]
		spoil_row.add_child(more)
	return lost


func _spoil_bars(values: Array) -> Array:
	return [] if values.is_empty() else [{"name": str(GameUI.cfg.production.words.spoiled), "colour": Color(str(GameUI.cfg.production.spoiled)), "values": values, "bars": true}]


## Bring the screen up to date (called twice a second while it is open; it only rebuilds
## when the day, the town or a choice has changed).
func refresh() -> void:
	if not visible:
		return
	var ids := towns()
	var keys := Records.keys(ids)
	if RealCarry.on and not keys.has("food") and keys.any(func(k): return Records.is_food(str(k))):
		keys.push_front("food")                                # RC5: the generic food picture: every food added together
	if good == "" or not keys.has(good):
		good = "fish" if keys.has("fish") else (str(keys[0]) if not keys.is_empty() else "")
	var sig := "%d|%s|%s|%d|%s|%s|%s" % [Records.today, str(ids), good, span, scope, str(keys), sort]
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
		var sn := str(spans[i].name)
		if NewTime.on and int(spans[i].days) < 9999 and i < spans.size() - 1:   # a sunrise is a week: "1 week", "7 weeks", not two buttons that both say Week
			sn = "%d week%s" % [int(spans[i].days), "" if int(spans[i].days) == 1 else "s"]
		_pick(span_box, sn, i == span, str(spans[i].tip), func():
			span = i
			refresh())
	_clear(sort_box)                                       # v1.170: the list by housing level or A to Z
	var PW: Dictionary = C.words
	var sl := GameUI.style_label(Label.new(), "quiet")
	sl.text = str(PW.sort_by)
	sort_box.add_child(sl)
	_pick(sort_box, str(PW.sort_level), sort == "level", "Group the goods by the housing level that first asks for them. Inside a group they run A to Z.", func():
		sort = "level"
		refresh())
	_pick(sort_box, str(PW.sort_az), sort == "az", "One list, A to Z.", func():
		sort = "az"
		refresh())
	_clear(goods_box)
	if not Records.on:
		head.text = "Production records are switched off (Test tools). Nothing is being written down."
	var listed := keys.duplicate()
	listed.sort_custom(func(a, b):
		if (str(a) == "food") != (str(b) == "food"):            # all food first
			return str(a) == "food"
		if sort == "level" and level_of(str(a)) != level_of(str(b)):
			return level_of(str(a)) < level_of(str(b))
		return _title(str(a)).to_lower() < _title(str(b)).to_lower())
	var group := -1
	for key in listed:
		if sort == "level" and level_of(key) != group:
			group = level_of(key)
			var gh := GameUI.style_label(Label.new(), "quiet")
			gh.text = (str(PW.group_level) % group) if group < 99 else str(PW.group_other)
			goods_box.add_child(gh)
		var badge := badge_of(ids, key)
		var stopped := false                                   # P3: a real stoppage (not just a smaller yield) marks the good
		for w in Records.latest_idle_for(ids, key):
			stopped = stopped or not bool(w.get("soft", false))
		var trouble := stopped or bool(badge.trouble)
		var b := _pick(goods_box, "%s   %s" % [_title(key), str(badge.text)], key == good,
			("Show %s. Beside it: how long the stock lasts at the last week's use." if Records.is_stored(key) else "Show %s. Beside it: whether every family that wants it got it on the last day.") % Records.name_of(key), func():
			good = key
			refresh())
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.set_meta("trouble", trouble)
		if trouble:
			b.add_theme_color_override("font_color", GameUI.col("problem"))
			b.add_theme_color_override("font_hover_color", GameUI.col("problem"))
			b.tooltip_text += " Red: families went without it, or something that makes or sells it stood idle on the last day. See Why."
		if GameUI.icon(key) != null:
			GameUI.set_icon(b, key, int(GameUI.cfg.icons.bar))
	_clear(legend)
	_clear(spoil_row)
	spoil_row.visible = false
	if good == "":
		_clear(who_box)
		_clear(limits_row)
		chart.show_data([], 1, "")
		second.show_data([], 1, "")
		second_head.text = ""
		summary.text = ""
		title_l.text = ""
		cards.visible = false
		chain_button.visible = false
		track_button.visible = false
		if Records.on:
			head.text = "Nothing recorded yet. The first numbers come with the next rent day."
		return
	var days := int(spans[span].days)
	_fill_who(ids, days)
	_fill_limits()
	title_l.text = str(PW.title) % _title(good)
	chain_button.visible = good != "coin" and good != "food" and chain != null
	track_button.visible = Track.can(good)
	track_button.text = str(Track.cfg.words.button_off if Track.good == good else Track.cfg.words.button)
	chain_button.text = str(PW.open_chain) % Records.name_of(good).replace(" (placeholder)", "")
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
	# v1.170: a good families ask for is drawn as supply against demand (in families), with the shortage shaded
	var want: Array = Records.series(ids, good, "wanted", days).values
	var got: Array = Records.series(ids, good, "got", days).values
	var from := -1
	for i in want.size():
		if from < 0 and float(want[i]) > 0.0:
			from = i
	var need_view := from >= 0 and good != "coin"
	cards.visible = need_view
	second.visible = stored or Keeping.rests(good) or not (need_view or _spoils())   # (O5: what spoils is in the big graph)
	second_head.visible = second.visible
	var spoil := _fill_spoiled(ids, lost, days)
	if need_view:
		var sup := []
		var eaten: Array = Records.series(ids, good, "eaten", days).values
		var bought: Array = Records.series(ids, good, "bought", days).values
		var KG: Dictionary = {} if good == "food" else Trades.cfg.goods.get(good, {}) if Trades.cfg.goods.get(good, {}) is Dictionary else {}
		for i in want.size():                                  # a kept good (salted fish, plain cloth) is sold from the stock in pieces
			sup.append(float(bought[i]) * float(KG.get("serves", 1)) if bool(KG.get("kept", false)) else (float(got[i]) if stored else float(eaten[i]) + float(bought[i])))
		var first_day := int(made.first) + from              # days before the demand was written down are left out
		var supply_c := made_c
		var demand_c := GameUI.col("text")
		var short_c := Color(str(C.shortage))
		legend.add_child(_swatch(supply_c, str(PW.supply)))
		legend.add_child(_swatch(demand_c, str(PW.demand)))
		legend.add_child(_swatch(short_c, str(PW.shortage)))
		if not spoil.is_empty():
			legend.add_child(_swatch(Color(str(C.spoiled)), str(PW.spoiled)))
		chart.show_data([{"name": str(PW.supply), "colour": supply_c, "values": sup.slice(from)}, {"name": str(PW.demand), "colour": demand_c, "values": want.slice(from), "dash": true}] + _spoil_bars(spoil.slice(from)), first_day, "families")
		var marks := []
		for c in _causes:
			marks.append({"i": clampi(int(c.day) - first_day, 0, want.size() - from - 1), "n": int(c.n)})
		chart.show_extras({"top": want.slice(from), "bottom": got.slice(from), "colour": short_c}, marks)
		var short := int(want[-1]) - int(got[-1])
		var what := str(field.need_tally(ids, good).get("words", Records.name_of(good))) if field != null else Records.name_of(good)
		short_big.text = (str(PW.short_big) % [short, "y" if short == 1 else "ies"]) if short > 0 else str(PW.short_none)
		short_big.add_theme_color_override("font_color", GameUI.col("problem") if short > 0 else GameUI.col("heading"))
		short_sub.text = str(PW.short_sub) % [int(got[-1]), what, int(want[-1])]
		if int(sup[-1]) < int(got[-1]):
			short_sub.text += " " + str(PW.short_others) % [int(sup[-1]), Records.name_of(good)]
		var fx := fix_words(ids, short, int(lost[-1]) if not stored and not lost.is_empty() else 0)
		fix_big.text = str(fx[0])
		fix_sub.text = str(fx[1])
		fix_sub.visible = str(fx[1]) != ""
	else:
		legend.add_child(_swatch(made_c, up_words))
		legend.add_child(_swatch(used_c, down_words))
		if not spoil.is_empty():
			legend.add_child(_swatch(Color(str(C.spoiled)), str(PW.spoiled)))
		chart.show_data([{"name": up_words, "colour": made_c, "values": up}, {"name": down_words, "colour": used_c, "values": down}] + _spoil_bars(spoil), int(made.first), unit)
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
		verdict = "More comes in than is used: the stock grows" if stored else ("More is made than is used: the rest spoils" if Keeping.keeps(good) == 1 else ("More is made than is used: the rest is kept" if Keeping.keeps(good) < 0 else "More is made than is used: the rest is kept until it spoils (%s)" % Keeping.words(good)))
		if good == "food":
			verdict = "More is made than is used: what keeps is kept until it spoils"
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
	if not second.visible:
		second_head.text = ""
	elif stored:
		second_head.text = "In stock (%s)" % unit
		second.show_data([{"name": "In stock", "colour": GameUI.col("quiet"), "values": stock}], int(made.first), unit)
	elif Keeping.keeps(good) < 0:                              # O8, O9: it never spoils: what the town keeps of it, in place of a loss that is always none
		second_head.text = "Kept (%s)" % unit
		second.show_data([{"name": "Kept", "colour": GameUI.col("quiet"), "values": Records.series(ids, good, "kept_out", days).values.map(func(v): return maxi(0, int(v)))}], int(made.first), unit)
	else:
		second_head.text = ("Lost: left unsold at the end of the day (%s)" if Keeping.keeps(good) == 1 else "Lost: spoiled (%s); it " + Keeping.words(good)) % unit
		second.show_data([{"name": "Lost", "colour": GameUI.col("quiet"), "values": lost}], int(made.first), unit)
	var by := Records.latest_by(ids, good)
	var parts := PackedStringArray()
	for reason in Records.cfg.reasons:
		if int(by.get(reason, 0)) != 0:
			parts.append("%d %s" % [int(by[reason]), Records.why_words(str(reason), good)])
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
