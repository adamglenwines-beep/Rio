class_name ProductionUI
extends Control
## P2, made anew by UI2 (28 Dec 2026, after docs/mockups/new-cards/production.png): the production screen, one dark card. Left: every good with two bars, made
## against wanted, and what is in store; red with a sign where families go without or a maker stands idle. Right: the good that is picked: the two lines over
## the weeks, how much is short and what would mend it, who makes it, what spoiled, what is stored and how it was carried, the town's limits, the chain and the map.
## The player picks whose numbers: one town, the towns of this island, or all. Drawing and buttons only: the numbers are ProdFacts' (from records.gd), words and
## colours in data/cards.json. Nothing is made before it is first opened, and nothing is worked out while it is closed.

var field: PlotField
var good := ""
var span := 1                       # index into records.json "spans"
var scope := "town"                 # "town" / "island" / "all"
var town := -1                      # the town shown (with "town")
var sort := "level"                 # the list: "level" (by housing level, then A to Z) or "az"
var view := "made"                  # the graph: "made" against wanted, "store", "spoiled"
var box := ""                       # what lies open over the card: "who", "towns", "copy"
var jumped := Callable()            # P3, for tests: called with the place a click jumps to
var chain: ChainUI                  # the resource chain screen (set by GameUI)
var list: VBoxContainer             # one Line a good
var chart: ProdChart
var right: VBoxContainer            # all of the right part but the graph is put in here, anew for each good and week
var over: Control                   # boxes over the card
var limits_row: HBoxContainer       # P4: the town's limit and reserve for the good shown
var causes: Array = []              # why it is as it is, numbered as on the graph (ProdFacts.causes)
var row_of := {}                    # {good: its Line}
var R := {}                         # the good's line of numbers (ProdFacts.rows)
var fix := {}                       # what would mend it (ProdFacts.mend)
var _head: HBoxContainer
var _head_said := ""
var _sig := ""
var _active := -1                   # the town of the top bar when it was last looked at
var _half := false                  # the right side comes in the next picture
var _turn := {}                     # which of a line's places the next click goes to


func _init() -> void:
	visible = false


## Its numbers and colours.
static func C() -> Dictionary:
	CardKit.ready()
	return CardKit.cfg.production


static func say(path: String) -> String:
	return NewTime.weekly(CardKit.say("production." + path))


## Make the parts (once, when it is first opened).
func build() -> void:
	if list != null:
		return
	Records.ready()
	GameUI.ready()
	name = "Production"
	visible = false
	set_meta(&"hover_host", true)
	var S := C()
	custom_minimum_size = Vector2(float(S.width), float(S.height))
	set_anchors_preset(Control.PRESET_CENTER_TOP)
	offset_left = -float(S.width) * 0.5
	offset_right = float(S.width) * 0.5
	offset_top = float(GameUI.cfg.big_card.top)
	offset_bottom = offset_top + float(S.height)
	var F := CardKit.frame(custom_minimum_size, say("title"), [], "", Callable(), close)
	(F.root as Control).set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(F.root)
	_head = (F.title as Label).get_parent()
	var wide := HBoxContainer.new()
	wide.set_anchors_preset(Control.PRESET_FULL_RECT)
	wide.add_theme_constant_override("separation", 0)
	(F.body as Control).add_child(wide)
	var lp := PanelContainer.new()
	var ls := CardKit.box_style("list")
	ls.content_margin_left = 20
	ls.content_margin_right = 20
	ls.content_margin_top = 12
	ls.content_margin_bottom = 14
	lp.add_theme_stylebox_override("panel", ls)
	lp.custom_minimum_size.x = float(S.list)
	wide.add_child(lp)
	var lv := CardKit.column(lp, 4)
	var key := CardKit.row(lv, 14)
	key.custom_minimum_size.y = 28
	var gap := Control.new()
	gap.custom_minimum_size.x = Line.BARS - 14.0
	key.add_child(gap)
	for k in ["made", "want"]:
		var c := ColorRect.new()
		c.color = Color(str(S[k]))
		c.custom_minimum_size = Vector2(14, 14)
		c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		key.add_child(c)
		CardKit.label(key, say(k), 18, "700")
	CardKit.spacer(key)
	CardKit.label(key, say("in_store"), 18, "700")
	var tail := Control.new()
	key.add_child(tail)
	var sc := ScrollContainer.new()
	sc.name = "Goods"
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	lv.add_child(sc)
	list = CardKit.column(sc, 4)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var rp := PanelContainer.new()
	var rs := CardKit.box_style("foot")
	rs.content_margin_left = 24
	rs.content_margin_right = 28
	rs.content_margin_top = 16
	rs.content_margin_bottom = 18
	rp.add_theme_stylebox_override("panel", rs)
	rp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	wide.add_child(rp)
	right = CardKit.column(rp, 10)
	chart = ProdChart.new()
	chart.name = "Graph"
	chart.custom_minimum_size = Vector2(float(S.chart[0]), float(S.chart[1]))
	right.add_child(chart)
	over = Control.new()
	over.name = "Over"
	over.set_anchors_preset(Control.PRESET_FULL_RECT)
	over.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(over)


## The towns whose numbers are shown.
func towns() -> Array:
	var ids := Towns.ids()
	if scope == "all":
		return ids
	if scope == "island":
		return ids.filter(func(t): return _isle(t) == _isle(Towns.active))
	return [town if ids.has(town) else Towns.active]


static func _isle(tid: int) -> int:
	return Island.which(Towns.book(tid).at.x, Towns.book(tid).at.y) if PlotField.land == "island" else 0


## Open it, at a good or where it was. `same` = with the town it had (back from the chain).
## Tool stops (29 Dec 2026): in the game its parts are made in one picture, the head and the list are filled in the next, the right side in the one after that; a test that opens it gets all of it at once.
func open(with_good := "", same := false) -> void:
	var bit := field != null and field.soon() and is_inside_tree()
	var first := list == null
	build()
	if with_good != "":
		good = with_good
		view = "made"
	if not same:
		town = Towns.active
	_active = Towns.active
	box = ""
	visible = true
	_sig = ""
	if bit and first and not _half:
		_half = true
		await get_tree().process_frame
		_half = false
	refresh(bit)


func close() -> void:
	visible = false
	box = ""


## Esc shuts the box that lies open, then the card.
func _unhandled_key_input(ev: InputEvent) -> void:
	if visible and ev is InputEventKey and ev.pressed and not ev.echo and ev.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		if box != "":
			show_box("")
		else:
			close()


## P3: go and look: the camera jumps to the place, the screen closes, the words stay as a note.
func jump(at: Vector2, words: String) -> void:
	if jumped.is_valid():
		jumped.call(at)
	if field != null:
		if field.jump_to.is_valid():
			field.jump_to.call(at)
		if field.game_ui:
			field.game_ui.toast(words)
	close()


## Bring the screen up to date (called twice a second while it is open; it only works anything out when the week, the town or a choice has changed).
func refresh(bit := false) -> void:
	if not visible or list == null or _half:
		return
	if Towns.active != _active:                                   # the top bar went to another town
		_active = Towns.active
		if scope == "town":
			town = _active
	var ids := towns()
	var sig := _now_sig(ids)
	if sig == _sig:
		_store_now(ids)
		return
	_sig = sig
	var keys := ProdFacts.keys(ids, sort)
	if good == "" or not keys.has(good):
		good = "fish" if keys.has("fish") else (str(keys[0]) if not keys.is_empty() else "")
		_sig = _now_sig(ids)
	_fill_head(ids)
	_fill_list(ProdFacts.rows(ids, keys))
	if bit:                                                     # (nothing of the good before it is seen or pressed meanwhile)
		_half = true
		right.visible = false
		await get_tree().process_frame
		_half = false
		right.visible = true
		if not visible:                                           # (closed again: all of it anew when it is opened)
			_sig = ""
			return
		if _now_sig(towns()) != _sig:   # something else was chosen, or a week went by, in between
			_sig = ""
			refresh()
			return
	_fill_right(ids)
	show_box(box)


## NUM1: what lies in store changes all day long: every hour of the game it is looked up again, and nothing else is made anew (a box that is open stays open).
var _store_h := -1
func _store_now(ids: Array) -> void:
	var h := int(field.day_hour()) if field != null else 0
	if h == _store_h:
		return
	_store_h = h
	_fill_list(ProdFacts.rows(ids, ProdFacts.keys(ids, sort)))
	var n := right.find_child("FactStore", true, false)
	if n != null and not R.is_empty() and n.find_child("N", true, false) is Label:
		(n.find_child("N", true, false) as Label).text = str(int(R.store))


func _now_sig(ids: Array) -> String:
	return "%d|%s|%s|%d|%s|%s|%s|%s|%s" % [Records.today, str(ids), good, span, scope, sort, view, Track.good, str(Records.on)]


# ---- the head ----

## The towns' names (as many as there is room for), all of them together, and the order of the list.
func _fill_head(ids: Array) -> void:
	var all := Towns.ids()
	var isles := {}
	for t in all:
		isles[_isle(t)] = int(isles.get(_isle(t), 0)) + 1
	var now := str([all.map(func(t): return Towns.book(t).name), ids, scope, sort, isles])
	if now == _head_said:
		return
	_head_said = now
	for b in _head.get_children().filter(func(c): return c.has_meta("tab")):
		_head.remove_child(b)
		b.queue_free()
	var room := float(C().width) - 520.0
	var more := [["island", say("island")]] if isles.size() > 1 and int(isles.get(_isle(Towns.active), 0)) > 1 else []   # (else it is the same as this town, or as all)
	if all.size() > 1:
		more.append(["all", say("all")])
	var at := 1
	var shown := 0
	var order: Array = [ids[0]] if scope == "town" else []          # the town that is picked always has its name there
	for t in all:
		if not order.has(t):
			order.append(t)
	var fit := {}
	for m in more:
		room -= CardKit.tab_wide(str(m[1]))
	for t in order:
		room -= CardKit.tab_wide(_name(t))
		if room < 0.0 and not fit.is_empty():
			break
		fit[t] = true
		shown += 1
	var put := func(id: String, words: String, lit: bool, action: Callable, where: int) -> void:
		var b := CardKit.head_tab(_head, id, words, lit, action)
		b.set_meta("tab", true)
		_head.move_child(b, where)
	for t in all:
		if fit.has(t):
			put.call("Town_%d" % t, _name(t), scope == "town" and ids[0] == t, _pick.bind("town", t), at)
			at += 1
	if shown < all.size():
		put.call("MoreTowns", say("more_towns") % (all.size() - shown), box == "towns", func(): show_box("" if box == "towns" else "towns"), at)
		at += 1
	for m in more:
		put.call("Scope_" + str(m[0]), str(m[1]), scope == str(m[0]), _pick.bind(str(m[0]), -1), at)
		at += 1
	at += 1                                                          # (the empty stretch between)
	for s in [["level", say("level")], ["az", say("az")]]:
		put.call("Sort_" + str(s[0]), str(s[1]), sort == str(s[0]), func() -> void:
			sort = str(s[0])
			refresh(), at)
		at += 1


static func _name(tid: int) -> String:
	return str(Towns.book(tid).name) if str(Towns.book(tid).name) != "" else "This town"


func _pick(what: String, tid: int) -> void:
	scope = what
	if tid >= 0:
		town = tid
	box = ""
	_head_said = ""
	refresh()


# ---- the list ----

func _fill_list(rows: Array) -> void:
	var have := {}
	for i in rows.size():
		var r: Dictionary = rows[i]
		var key := str(r.key)
		have[key] = true
		if not row_of.has(key):
			var l := Line.new()
			l.setup(self, key)
			list.add_child(l)
			row_of[key] = l
		(row_of[key] as Line).show_row(r, key == good)
		list.move_child(row_of[key], i)
		if key == good:
			R = r
	for key in row_of.keys():
		if not have.has(key):
			list.remove_child(row_of[key])
			row_of[key].queue_free()
			row_of.erase(key)
	if not have.has(good):
		R = {}


## One good: its picture and name, its level as diamonds, the two bars with their numbers, a sign when something is wrong, and what is in store. Drawn as one piece.
class Line:
	extends Button
	const BARS := 232.0                                              # where the bars begin
	var r := {}
	var words := ""
	var lit := false
	var ui: ProductionUI
	var _sign: Control
	var _store: Control
	var _bars: Control

	func setup(screen: ProductionUI, key: String) -> void:
		ui = screen
		name = "Good_" + key
		words = ProductionUI._title(key)
		focus_mode = Control.FOCUS_NONE
		custom_minimum_size.y = float(ProductionUI.C().row)
		for s in ["normal", "disabled", "focus", "hover", "pressed", "hover_pressed"]:
			add_theme_stylebox_override(s, StyleBoxEmpty.new())
		mouse_entered.connect(queue_redraw)
		mouse_exited.connect(queue_redraw)
		pressed.connect(func() -> void:
			ui.good = key
			ui.view = "made"
			ui.refresh())
		_sign = _spot(118.0, 80.0)
		CardKit.hover(_sign, _said_sign)
		_store = _spot(80.0, 6.0)
		CardKit.hover(_store, _said_store)
		_bars = _spot(120.0, 120.0)
		_bars.set_anchors_preset(Control.PRESET_FULL_RECT)
		_bars.offset_left = BARS
		_bars.offset_right = -120.0
		CardKit.hover(_bars, func(v: VBoxContainer) -> void: ui.said_want(v, r))

	func _spot(from: float, to: float) -> Control:                       # a part that says something when it is pointed at; clicks go through to the line
		var c := Control.new()
		c.mouse_filter = Control.MOUSE_FILTER_PASS
		c.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
		c.offset_left = -from
		c.offset_right = -to
		add_child(c)
		return c

	func show_row(row: Dictionary, on: bool) -> void:
		if row == r and on == lit:
			return
		r = row
		lit = on
		_sign.visible = bool(r.trouble)
		set_meta("trouble", bool(r.trouble))
		set_meta("mark", mark())
		queue_redraw()

	## NUM1: which sign stands there. Red means one thing: families go without. "short" = too little is made; "barred" = enough is there and does not reach them; "idle" (amber) = nobody goes without, but a maker stands idle or none is left.
	func mark() -> String:
		return "" if not bool(r.trouble) else "idle" if float(r.short) <= 0.0 else "barred" if bool(r.barred) else "short"

	func _said_sign(v: VBoxContainer) -> void:
		if float(r.short) > 0.0:
			CardKit.label(v, ProductionUI.say("hover.short") % int(r.short), 20, "700", "bad")
			if bool(r.barred):
				CardKit.label(v, ProductionUI.say("hover.barred"), 18)
		if bool(r.stopped):
			CardKit.label(v, ProductionUI.say("hover.stopped"), 20, "700", "wait")
		if v.get_child_count() == 0:
			CardKit.label(v, ProductionUI.say("none_left"), 20, "700", "wait")

	func _said_store(v: VBoxContainer) -> void:
		ui.said_store(v, r)

	func _draw() -> void:
		if r.is_empty():
			return
		var S := ProductionUI.C()
		if lit or is_hovered():
			draw_rect(Rect2(Vector2.ZERO, size), CardKit.col("picked" if lit else "over"))
		var short := float(r.short) > 0.0
		var ink := CardKit.col("bad" if short else "ink")
		var heavy := CardKit.font("800")
		var tex := CardKit.pic(str(r.key))
		if tex != null:
			draw_texture_rect(tex, Rect2(6, (size.y - 52.0) * 0.5, 52, 52), false)
		var level := int(r.level)
		var fs := 21
		while fs > 14 and heavy.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > 154.0:
			fs -= 1
		draw_string(heavy, Vector2(70, 30.0 if level < 99 else 36.0), words, HORIZONTAL_ALIGNMENT_LEFT, 156, fs, ink)
		for i in level if level < 99 else 0:
			var m := Vector2(76.0 + 13.0 * i, 42.0)
			draw_colored_polygon(PackedVector2Array([m + Vector2(-5.5, 0), m + Vector2(0, -5.5), m + Vector2(5.5, 0), m + Vector2(0, 5.5)]), CardKit.col("gold"))
		var long := size.x - BARS - 176.0
		var most := maxf(1.0, maxf(float(r.made), float(r.want)))
		var y := size.y * 0.5 - 14.5
		for k in [["made", "short" if short and not bool(r.barred) else "made"], ["want", "want"]]:
			var n := float(r[k[0]])
			draw_rect(Rect2(BARS, y, long, 12), Color(str(S.track)))
			draw_rect(Rect2(BARS, y, long * maxf(0.0, n) / most, 12), Color(str(S[k[1]])))
			draw_string(heavy, Vector2(BARS + long + 4.0, y + 12.0), str(roundi(n)), HORIZONTAL_ALIGNMENT_RIGHT, 44, 19, ink)
			y += 17.0
		if bool(r.trouble):
			var m := mark()
			draw_texture_rect(CardKit.pic("stuck") if m == "idle" else CardKit.mark("alert" if m == "short" else "not_there", "bad", 34), Rect2(size.x - 116.0, (size.y - 34.0) * 0.5, 34, 34), false)
		draw_string(heavy, Vector2(size.x - 78.0, size.y * 0.5 + 8.0), str(roundi(float(r.store))), HORIZONTAL_ALIGNMENT_RIGHT, 66, 23, ink)


## NUM1: who wanted it on the last day, and that together it is the number beside the bar.
func said_want(v: VBoxContainer, r: Dictionary) -> void:
	if str(r.key) == "coin":
		return
	var W := ProdFacts.who_wants(towns(), str(r.key))
	CardKit.fact(v, "", say("want"), str(roundi(float(r.want))))
	for k in ["families", "workshops", "away", "missed"]:
		if roundi(float(W[k])) != 0:
			CardKit.fact(v, "", say("hover.by_" + k), str(roundi(float(W[k]))), "bad" if k == "missed" else "quiet")


## What is in store, in words: how long it lasts, how long it keeps, and where stone came from (M1).
func said_store(v: VBoxContainer, r: Dictionary) -> void:
	var key := str(r.key)
	var ids := towns()
	if key == "coin":
		return
	var d := ProdFacts.lasts(ids, key, float(r.store))
	var most := float(C().most_days)
	var words := say("none_left") if float(r.store) <= 0.0 else (say("hover.unused") if d < 0.0 else (say("hover.days_plus") % int(most) if d >= most else (say("hover.under_day") if d < 1.0 else (say("hover.day") if int(d) == 1 else say("hover.days") % int(d)))))
	CardKit.fact(v, "", say("hover.lasts"), words) if d >= 0.0 and float(r.store) > 0.0 else CardKit.label(v, words, 20, "700")
	if key != "food":
		var k := Keeping.keeps(key)
		CardKit.label(v, say("hover.never") if k < 0 else (say("hover.keeps_one") if k == 1 else say("hover.keeps") % k), 18, "500", "quiet")
	if key == "stone" and Origins.on:
		var heap := {}
		for tid in ids:
			Origins.settle_book(Towns.book(int(tid)))
			Origins.pour(Origins.heap(Towns.book(int(tid))), heap)
		if not heap.is_empty():
			var l := CardKit.label(v, "%s: %s" % [say("hover.from"), Origins.words(heap)], 18, "500", "quiet")
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			l.custom_minimum_size.x = 260


# ---- the good that is picked ----

func _fill_right(ids: Array) -> void:
	for c in right.get_children():
		if c != chart:
			right.remove_child(c)
			c.queue_free()
	limits_row = null
	causes = []
	fix = {}
	var S := C()
	if good == "" or R.is_empty():
		chart.show_lines([], 1, {}, [], say("nothing") if Records.on else say("off"))
		return
	var spans: Array = Records.cfg.spans
	span = clampi(span, 0, spans.size() - 1)
	var O := ProdFacts.over(ids, good, int(spans[span].days))
	causes = ProdFacts.causes(ids, good, O)
	fix = ProdFacts.mend(ids, R)
	# its name, and how many weeks
	var h := CardKit.row(right, 6)
	h.name = "Title"
	right.move_child(h, 0)
	var who := CardKit.row(h, 12)
	who.name = "TheGood"
	who.mouse_filter = Control.MOUSE_FILTER_STOP
	CardKit.picture(who, good, 68)
	CardKit.label(who, _title(good), 32, "800").name = "GoodName"
	CardKit.hover(who, _said_good.bind(ids, O), 250.0)
	CardKit.spacer(h)
	CardKit.label(h, say("weeks" if NewTime.on else "days"), 18, "700")
	for i in spans.size():
		var words := say("all_time") if i == spans.size() - 1 else str(int(spans[i].days))
		CardKit.head_tab(h, "Span_%d" % i, words, i == span, func() -> void:
			span = i
			refresh(), true)
	_fill_chart(O)
	_fill_state()
	_fill_soon(ids)
	_fill_facts(ids, O)
	_fill_limits()
	if not Records.on:                                              # what was written down before stays to be read
		CardKit.label(right, say("off"), 18, "700", "wait")
	CardKit.spacer(right)
	var b := CardKit.row(right, 12)
	if good != "coin" and good != "food" and chain != null:
		var c := CardKit.bar(b, "OpenChain", say("chain"), "gold", func() -> void:
			visible = false
			chain.open(good, towns()))
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if Track.can(good):
		var t := CardKit.small(b, "TrackOnMap", say("map_off" if Track.good == good else "map"), _track, "gold" if Track.good == good else "ink")
		t.custom_minimum_size.y = 54
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL


## Plan T3: this good on the map, in the town that is shown; again takes it off.
func _track() -> void:
	if Track.toggle(good) != "":
		if scope == "town" and town != Towns.active and field != null and Towns.ids().has(town):
			field.show_town(town, true)
		close()
	refresh()


## O5: is it a food that spoils (all food too)? Then the graph has bars for it.
func spoils() -> bool:
	return good == "food" or (Records.is_food(good) and not Records.is_stored(good) and Keeping.keeps(good) >= 0)


func _fill_chart(O: Dictionary) -> void:
	var S := C()
	var lines := []
	if view == "store":
		lines.append({"name": say("in_store"), "colour": Color(str(S.store)), "values": O.store})
	elif view == "spoiled":
		lines.append({"name": say("spoiled").replace("%s", "").strip_edges().capitalize(), "colour": Color(str(S.spoiled)), "values": O.lost, "bars": true})
	else:
		if spoils():
			lines.append({"name": say("spoiled").replace("%s", "").strip_edges().capitalize(), "colour": Color(str(S.spoiled)), "values": O.lost, "bars": true})
		lines.append({"name": say("want"), "colour": Color(str(S.want)), "values": O.want, "dash": true})
		lines.append({"name": say("made"), "colour": Color(str(S.made)), "values": O.made})
	if lines.size() == 3 and int(O.n) == 1:                           # (one week: made first)
		lines = [lines[2], lines[1], lines[0]]
	elif lines.size() == 2 and int(O.n) == 1:
		lines.reverse()
	var low := PackedFloat64Array()
	for i in int(O.n):
		low.append(O.want[i] - O.missed[i])
	var marks := []
	for i in causes.size():
		marks.append({"i": clampi(int(causes[i].day) - int(O.first), 0, maxi(0, int(O.n) - 1)), "n": i + 1})
	chart.show_lines(lines, int(O.first), {"top": O.want, "bottom": low, "colour": Color(str(S.miss))} if view == "made" else {}, marks if view == "made" else [], say("nothing"))


## NUM1: after a change of work: who has begun, and when it shows in the numbers above.
func _fill_soon(ids: Array) -> void:
	var B := ProdWork.begun(ids, good)
	if B.is_empty() or str(fix.get("why", "")) == "begun":        # (it says so already)
		return
	var h := CardKit.row(right, 8)
	h.name = "Soon"
	CardKit.picture(h, CardKit.mark("clock", "quiet", 24), 24)
	CardKit.label(h, ProdWork.begun_words(B), 18, "700", "quiet").name = "SoonWords"


## Short, idle, or enough; and beside it what would mend it, if the game knows.
func _fill_state() -> void:
	var h := CardKit.row(right, 12)
	h.name = "State"
	h.custom_minimum_size.y = 90
	var short := int(R.short)
	var idle := int(fix.get("n", 0)) if not fix.is_empty() else (ProdFacts.waiting(towns(), good) if short <= 0 else 0)   # (families that stand idle for want of it: flour)
	if short > 0 or idle > 0:
		var c := "bad" if short > 0 else "wait"
		var p := PanelContainer.new()
		p.name = "ShortBy" if short > 0 else "Idle"
		p.add_theme_stylebox_override("panel", CardKit.box_style("", c, 1, 10))
		p.custom_minimum_size.x = 170
		p.mouse_filter = Control.MOUSE_FILTER_STOP
		h.add_child(p)
		var v := CardKit.column(p, -8)
		CardKit.label(v, say("barred" if bool(R.barred) else "short_by") if short > 0 else say("waiting" if bool(fix.get("waits", false)) else "idle"), 18, "700", c)
		var n := CardKit.row(v, 8)
		CardKit.label(n, str(short if short > 0 else idle), 46, "800", c).name = "Big"
		if short > 0 or not bool(fix.get("waits", false)):
			CardKit.label(n, say("families"), 18, "500", c)
		if short > 0:
			CardKit.hover(p, _said_need)
	if not fix.is_empty():
		var b := CardKit.bare(h, "FixIt", _go_fix, CardKit.box_style("", "edge"), CardKit.box_style("over", "gold"))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size.y = 90
		var r := CardKit.row(b, 12)
		r.set_anchors_preset(Control.PRESET_FULL_RECT)
		r.offset_left = 12
		r.offset_right = -10
		CardKit.picture(r, str(fix.pic), 68)
		var v := CardKit.column(r, -2)
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		CardKit.label(v, say("why" if bool(fix.get("tells", false)) else "fix"), 18, "700", "quiet")
		var w := CardKit.label(v, str(fix.words), 24 if str(fix.words).length() < 28 else 20, "800")
		w.name = "FixWords"
		w.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		if str(fix.sub) != "":
			CardKit.label(v, str(fix.sub), 17, "500", "quiet").name = "FixSub"
	if short > 0 or idle > 0:
		return
	var asked := float(R.asked) > 0.0
	var gone := bool(R.trouble) and float(R.store) <= 0.0                                      # (used every week, and none left)
	var words := say("enough") if asked else (say("none_left") if gone else say("not_asked"))
	if not asked and not gone and int(R.level) == 99:
		words = say(verdict(towns()))
	var c := "good" if asked else ("wait" if gone else "edge")
	var e := PanelContainer.new()
	e.name = "Enough"
	var s := CardKit.box_style("", c, 1)
	s.content_margin_left = 18
	e.add_theme_stylebox_override("panel", s)
	e.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(e)
	var r := CardKit.row(e, 14)
	if asked or gone:
		CardKit.picture(r, CardKit.mark("tick" if asked else "cross", c, 40), 40)
	CardKit.label(r, words, 27, "800", c if asked or gone else "ink").name = "Words"


## Does what is stored grow or fall ("grows", "falls", "even")? On average over so many weeks. WHY2: 1 = the week whose numbers stand in the list beside it ("The stock falls" stood beside "made 9, used 5", for a building bought two weeks before).
func verdict(ids: Array, days := 1) -> String:
	var up := ProdFacts.a_day(ids, good, "made", days)
	var down := ProdFacts.a_day(ids, good, "taken", days)
	return "grows" if up > down * 1.08 + 0.3 else ("falls" if down > up * 1.08 + 0.3 else "even")


func _said_need(v: VBoxContainer) -> void:
	CardKit.fact(v, "", say("hover.want"), str(int(R.asked)))
	CardKit.fact(v, "", say("hover.got"), str(int(R.asked) - int(R.short)))


## Pointing at the good's name: a week on average, and who wants it.
func _said_good(v: VBoxContainer, ids: Array, O: Dictionary) -> void:
	CardKit.label(v, say("hover.a_week"), 18, "700", "quiet")
	for k in ["made", "want"]:
		var sum := 0.0
		for x in O[k]:
			sum += x
		CardKit.fact(v, "", say(k), LineChart._num(sum / maxf(1.0, float(O.n))))
	if Records.is_stored(good):
		CardKit.label(v, say(verdict(ids, int(Records.cfg.spans[span].days))), 20, "700")
	if float(R.asked) > 0.0:
		CardKit.rule(v)
		_said_need(v)


func _go_fix() -> void:
	if fix.get("at") is Vector2:
		var words := str(fix.words)
		for c in causes:
			if (c.places as Array).has(fix.at):
				words = str(c.words)
		jump(fix.at, words)
	else:
		show_box("who")


## Who makes it, what spoiled, what is stored, how it was carried. The first opens a box; two of them turn the graph.
func _fill_facts(ids: Array, O: Dictionary) -> void:
	var h := CardKit.row(right, 4)
	h.name = "Facts"
	var n := ProdFacts.makers(ids, good)
	_fact(h, "FactMakers", ProdFacts.maker_pic(good), str(n) if n > 0 else "", (say("maker" if n == 1 else "makers") if n > 0 else say("from")).replace("%s ", ""), box == "who", func(): show_box("" if box == "who" else "who"))
	if spoils() or float(O.lost[-1]) > 0.0:
		var b := _fact(h, "FactSpoiled", "", str(int(O.lost[-1])), say("spoiled").replace("%s ", ""), view == "spoiled", _turn_graph.bind("spoiled"))
		CardKit.hover(b, func(v: VBoxContainer) -> void:
			var sum := 0.0
			for x in O.lost:
				sum += x
			CardKit.fact(v, "", say("hover.last"), str(int(O.lost[-1])))
			CardKit.fact(v, "", say("hover.span") % int(O.n), str(int(sum))))
	var s := _fact(h, "FactStore", "coin" if good == "coin" else "store_house", str(int(R.store)), say("purse" if good == "coin" else "stored").replace("%s ", ""), view == "store", _turn_graph.bind("store"))
	CardKit.hover(s, said_store.bind(R))
	var K := ProdFacts.carried(ids, good)
	var sum := int(K.own) + int(K.porter) + int(K.mule) + int(K.cart)
	if sum + int(K.waited) > 0:                                     # issue 13: how it was carried on the last day
		var c := _fact(h, "FactCarried", "porters", str(sum), say("carried").replace("%s ", ""), false, Callable())
		CardKit.hover(c, func(v: VBoxContainer) -> void:
			for k in ["own", "porter", "mule", "cart", "waited"]:
				if int(K[k]) > 0:
					CardKit.fact(v, {"own": ProdFacts.maker_pic(good), "porter": "porters", "mule": "mules", "cart": "cart", "waited": "stuck"}[k], say("hover." + k), str(int(K[k])), "wait" if k == "waited" else "ink"))


func _fact(parent: Node, nm: String, pic: String, n: String, words: String, lit: bool, action: Callable) -> Button:
	var b := CardKit.bare(parent, nm, action, CardKit.box_style("gold_wash" if lit else "", "gold" if lit else "edge_dim", 1), CardKit.box_style("over", "gold") if action.is_valid() else null)
	var h := CardKit.row(b, 6)
	h.set_anchors_preset(Control.PRESET_FULL_RECT)
	h.offset_left = 6
	h.offset_right = -8
	if pic == "":
		CardKit.picture(h, CardKit.mark("bin", "quiet", 28), 28)
	else:
		CardKit.picture(h, pic, 40)
	if n != "":
		CardKit.label(h, n, 23, "800").name = "N"
	CardKit.label(h, words, 18)
	b.custom_minimum_size = Vector2(h.get_combined_minimum_size().x + 16.0, 48)
	return b


func _turn_graph(to: String) -> void:
	view = "made" if view == to else to
	refresh()


# ---- limits (P4) ----

## This town's limit and reserve for the good shown, and the button that gives the same to other towns. Limits.gd has the rules.
func _fill_limits() -> void:
	Limits.ready()
	if good == "" or scope != "town" or not Limits.on or not (Limits.can_limit(good) or Limits.can_reserve(good)):
		return
	var tid: int = towns()[0]
	var b := Towns.book(tid)
	limits_row = CardKit.row(right, 8)
	limits_row.name = "Limits"
	var step := func(what: String, sign: String, by: int) -> void:
		CardKit.square(limits_row, what + ("Less" if by < 0 else "More"), sign, func() -> void:
			if what == "Limit":
				Limits.change_limit(Towns.book(tid), good, by)
			else:
				Limits.change_reserve(Towns.book(tid), good, by)
			_again(), true, 40)
	var value := func(nm: String, words: String, wide: float) -> Label:
		var l := CardKit.label(limits_row, words, 22, "800")
		l.name = nm
		l.custom_minimum_size.x = wide
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.mouse_filter = Control.MOUSE_FILTER_STOP
		return l
	if Limits.can_limit(good):
		CardKit.tip(_word(say("limit")), say("tip.limit"))
		step.call("Limit", "minus", -1)
		var words := Limits.limit_words(b, good)
		var v: Label = value.call("LimitValue", words, 76.0 if words.length() < 9 else 92.0)
		CardKit.hover(v, _said_limit.bind(tid))
		step.call("Limit", "plus", 1)
	if Limits.can_reserve(good):
		CardKit.tip(_word(say("reserve")), say("tip.reserve"))
		step.call("Reserve", "minus", -1)
		value.call("ReserveValue", str(Limits.reserve(b, good)), 40.0)
		step.call("Reserve", "plus", 1)
	if Towns.ids().size() > 1:
		CardKit.spacer(limits_row)
		var c := CardKit.small(limits_row, "CopyLimits", say("copy"), func(): show_box("" if box == "copy" else "copy"))
		c.custom_minimum_size.y = 40
		CardKit.tip(c, say("tip.copy"))


func _word(words: String) -> Label:
	var l := CardKit.label(limits_row, words, 19, "500", "quiet")
	l.mouse_filter = Control.MOUSE_FILTER_STOP
	return l


## O11 step 8: what the limit is held against, and what is still on its way to it. Looked up when it is pointed at.
func _said_limit(v: VBoxContainer, tid: int) -> void:
	var b := Towns.book(tid)
	var LT := CarryNow.town(tid)
	if Limits.limit(b, good) < 0 and Limits.by_rule(good) < 0 and Keeping.rests(good):
		CardKit.fact(v, "", say("hover.auto"), str(Keeping.enough(b, good)))
	if StockLive.has(good) and not LT.is_empty():
		var road := int(StockLive.outside(LT).get(good, 0))
		CardKit.fact(v, "store_house", say("hover.stock"), str(int(b.stock.get(good, 0)))).name = "StockNow"
		if road > 0:
			CardKit.fact(v, "porters", say("hover.road"), str(road))
	if v.get_child_count() == 0:
		CardKit.label(v, say("tip.limit"), 20, "700")


## A setting was changed: the town's day is worked out again with it.
func _again() -> void:
	_sig = ""
	if field != null:
		field.refresh(false)
	refresh()


# ---- boxes over the card ----

func show_box(what: String) -> void:
	box = what
	for c in over.get_children():
		over.remove_child(c)
		c.queue_free()
	if what == "" or good == "":
		return
	var done := func() -> void: show_box("")
	match what:
		"towns":
			var v := CardKit.over_box(over, "Towns", say("towns"), 420.0, done)
			(v.get_parent() as Control).position = Vector2(220, 70)
			v.add_theme_constant_override("separation", 6)
			for t in Towns.ids():
				CardKit.choice_line(v, "PickTown_%d" % t, _name(t), scope == "town" and town == t, _pick.bind("town", t))
		"copy":
			var v := CardKit.over_box(over, "Copy", "%s: %s" % [_name(towns()[0]), say("copy")], 380.0, done)
			(v.get_parent() as Control).position = Vector2(1070, 440)
			var from := Towns.book(towns()[0])
			var same := Towns.ids().filter(func(t): return _isle(t) == _isle(int(from.id)))
			CardKit.choice_line(v, "CopyIsland", say("copy_island"), false, _copy.bind(same), same.size() > 1)
			CardKit.choice_line(v, "CopyAll", say("all"), false, _copy.bind(Towns.ids()))
		"who":
			_who_box(done)


func _copy(to: Array) -> void:
	var n := Limits.copy(Towns.book(towns()[0]), to.map(func(t): return Towns.book(t)))
	if field != null and field.game_ui:
		field.game_ui.toast(say("copied") % n)
	box = ""
	_again()


## P3: why it is as it is, who makes it and who uses it. A line with a place is a button: click to go and look, again for the next house.
func _who_box(done: Callable) -> void:
	var ids := towns()
	var v := CardKit.over_box(over, "Who", _title(good), 780.0, done)
	(v.get_parent() as Control).position = Vector2(12, 70)
	v.add_theme_constant_override("separation", 6)
	CardKit.heading(v, say("why"))
	if causes.is_empty():
		CardKit.label(v, say("no_cause"), 19, "500", "quiet")
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var l := CardKit.column(sc, 4)
	l.name = "Why"
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for i in causes.size():
		_place_line(l, "Why_%d" % (i + 1), str(causes[i].words), causes[i].places, bool(causes[i].hard), i + 1, 730.0)
	if not causes.is_empty():
		v.add_child(sc)
		sc.custom_minimum_size.y = minf(46.0 * causes.size(), 230.0)
	else:
		sc.free()
	CardKit.rule(v, true)
	var two := CardKit.row(v, 16)
	for w in [["Makes", "in", "makes"], ["Uses", "out", "uses"]]:
		var c := CardKit.column(two, 4)
		c.name = str(w[0])
		c.custom_minimum_size.x = 364
		CardKit.heading(c, say(w[2]))
		var p := ProdFacts.people(ids, good, w[1])
		for i in p.size():
			_place_line(c, "%s_%d" % [w[0], i], str(p[i].words), p[i].places, false, 0, 364.0)
		if p.is_empty():
			CardKit.label(c, say("nobody"), 19, "500", "quiet")


func _place_line(parent: Node, nm: String, words: String, places: Array, hard: bool, n: int, wide: float) -> void:
	var action := Callable()
	if not places.is_empty():
		action = func() -> void:
			var k := int(_turn.get(words, 0)) % places.size()
			_turn[words] = k + 1
			jump(places[k], words)
	var b := CardKit.bare(parent, nm, action, CardKit.box_style("well" if action.is_valid() else "", "edge" if action.is_valid() else ""), CardKit.box_style("over", "gold") if action.is_valid() else null)
	b.set_meta("words", words)
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if action.is_valid() else Control.CURSOR_ARROW
	var h := CardKit.row(b, 10)
	h.set_anchors_preset(Control.PRESET_FULL_RECT)
	h.offset_left = 10
	h.offset_right = -10
	if n > 0:
		CardKit.label(h, str(n), 20, "800", "wait" if hard else "gold")
	var l := CardKit.label(h, words, 18, "500", "wait" if hard else "ink")      # (NUM1: red is for families that go without)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if places.size() > 1:
		CardKit.label(h, "%d ×" % places.size(), 18, "700", "quiet")
	var rows := ceili(CardKit.font("500").get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x * 1.02 / (wide - (92.0 if n > 0 else 60.0)))
	b.custom_minimum_size = Vector2(wide, maxf(40.0, 20.0 + 20.0 * rows))


# ---- names and levels ----

## A good's name with a capital, for headings.
static func _title(key: String) -> String:
	var n := Records.name_of(key).replace(" (placeholder)", "")
	return n.left(1).to_upper() + n.substr(1)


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
