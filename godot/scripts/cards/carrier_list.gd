class_name CarrierList
extends PanelContainer
## IDLE1 (31 Dec 2026): the list in Logistics: a row for every porter, mule, cart and boat of the town: his picture, his load, from where to where; or why he stands still. Those who stand come first, and those who
## stand alike share a row (x3). Under it: how many crates were left waiting in each of the last weeks. A click on a row shows him in the town. While it is open small pictures stand over those who stand (CarrierSigns).
## Drawing and clicks only: what it says comes from CarriersNow. Words, marks and sizes: data/logistics.json. While Logistics is closed it asks nothing.

var ui                                    # GameUI
var wanted := true                        # its button in the row over the tool bar
var only := ""                            # one kind only ("" = all)
var all := []                             # everybody, as last looked up (the signs draw from it)
var signs: CarrierSigns
var fit: FitScroll
var graph: Weeks
var _box: VBoxContainer
var _heads := {}
var _said := ""
var _words := {}                          # row -> its label that tells the time (it changes without the row being made anew)
var _made := {}                           # row -> its control: it is kept as long as the row says the same
var _next := 0.0
var _town := -99


static func add(ui_) -> CarrierList:
	CarriersNow.ready()
	CardKit.ready()
	var l := CarrierList.new()
	l.ui = ui_
	l.name = "CarrierList"
	l.visible = false
	l._build()
	var over := Control.new()                                 # (what opens on pointing lies on this: the list itself would stretch it over all the rows)
	over.name = "Over"
	over.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_child(over)
	l.set_meta(&"hover_host", over)
	ui_.add_child(l)
	ui_.move_child(l, 0)
	l.signs = CarrierSigns.new()
	l.signs.list = l
	ui_.add_child(l.signs)
	ui_.move_child(l.signs, 0)
	return l


static func C() -> Dictionary:
	return CarriersNow.cfg.list


static func W(key: String) -> String:
	return str(CarriersNow.cfg.words[key])


static func kind_name(k: String) -> String:
	return str(CarriersNow.cfg.words.kinds[k])


func _build() -> void:
	add_theme_stylebox_override("panel", CardKit.box_style("glass", "edge_dim", 1, 10))
	custom_minimum_size.x = float(C().width)
	position = Vector2(float(C().left), float(GameUI.cfg.sizes.bar_height) + float(C().top))
	var v := CardKit.column(self, 6)
	var h := CardKit.row(v, 6)
	for k in ["porter", "mule", "cart", "boat"]:
		var b := CardKit.bare(h, "Kind_" + k, func() -> void:
			only = "" if only == k else k
			_said = ""
			look(), CardKit.box_style(""), CardKit.box_style("over"))
		b.custom_minimum_size = Vector2((float(C().width) - 38.0) / 4.0, 46)
		var r := CardKit.row(b, 5)
		r.set_anchors_preset(Control.PRESET_FULL_RECT)
		r.alignment = BoxContainer.ALIGNMENT_CENTER
		CardKit.picture(r, k if k != "boat" else "gozzo", 34)
		var n := CardKit.label(r, "", 19, "800")
		n.name = "N"
		CardKit.hover(b, func(box: VBoxContainer) -> void:
			var c := _count(k)
			CardKit.label(box, W("free") % [kind_name(k), c[0], c[1]], 18, "700"))
		_heads[k] = [b, n]
	CardKit.rule(v, true)
	_box = VBoxContainer.new()
	_box.name = "Rows"
	_box.add_theme_constant_override("separation", 0)
	var holder := PanelContainer.new()
	holder.name = "Holder"
	holder.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	v.add_child(holder)
	fit = FitScroll.between(holder, _box)
	CardKit.rule(v, true)
	CardKit.label(v, W("waited"), 17, "500", "quiet")
	graph = Weeks.new()
	graph.name = "Weeks"
	graph.custom_minimum_size.y = float(C().graph) + 20.0
	v.add_child(graph)


## Who stands, and how many there are, of one kind.
func _count(k: String) -> Array:
	var mine := all.filter(func(c): return c.kind == k)
	return [mine.filter(func(c): return not c.out).size(), mine.size()]


func open_now() -> bool:
	return wanted and ui.field != null and str(ui.field.tool) == "logistics" and not ui._big and not ui.menu.visible and not ui.graphics_page_open() and not ui.production.visible


func _process(delta: float) -> void:
	var on := open_now()
	if on != visible:
		visible = on
		signs.visible = on
		_next = 0.0
	if not on:
		return
	fit.fit(ui.foot(self) - position.y - 190.0 - float(C().graph) + 40.0)
	reset_size()
	_next -= delta
	if _next > 0.0 or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):   # (no row is taken away under a finger that is down)
		return
	_next = float(CarriersNow.cfg.look_s)
	look()


func look() -> void:
	var f = ui.field
	var tid := int(Towns.active)
	var T := CarryNow.town(tid)
	all = CarriersNow.all(T, CarryNow.waits_of(tid)) if not T.is_empty() else []
	CarriersNow.place(f, tid, T, all)
	all.append_array(CarriersNow.boats(f, tid) if Towns.on else [])
	for k in _heads:
		var c := _count(k)
		var n: Label = _heads[k][1]
		n.text = "%d/%d" % [int(c[0]), int(c[1])]                 # (free of all, as in the top bar)
		(_heads[k][0] as Button).add_theme_stylebox_override("normal", CardKit.box_style("picked" if only == k else ""))
		(_heads[k][0] as Control).modulate.a = 1.0 if int(c[1]) > 0 else 0.45
	var R := rows()
	var said := str([tid, only, R.map(func(q): return q.key)])
	if said != _said:
		_said = said
		_fill(R, T, tid)
	for q in R:
		if _words.has(q.key) and is_instance_valid(_words[q.key]):
			_words[q.key].text = str(q.c.words)
	var w := CarriersNow.weeks(tid, int(C().weeks))
	if w != graph.weeks:
		graph.weeks = w
		graph.queue_redraw()
	if tid != _town:
		_town = tid
		fit.scroll_vertical = 0
	signs.tell(all)


## One entry a row: {"key", "c" (the first of those in it), "n" (how many)}. Those who stand first; the order is always the same, so that no row jumps while he reads.
func rows() -> Array:
	var by := {}
	var out := []
	for c in all:
		if only != "" and c.kind != only:
			continue
		var key: String
		if c.kind == "boat":
			key = str([c.pic, c.title, c.good, c.n, c.why, c.out, c.id if c.out else ""])
		elif c.out:
			key = str([c.id, c.ld.get("id", -1)])
		else:
			key = str([c.kind, c.why, c.of, c.w.get("at", ""), c.w.get("good", ""), c.w.get("n", 0), c.w.get("to", "")])
		if by.has(key):
			by[key].n += 1
			continue
		by[key] = {"key": key, "c": c, "n": 1}
		out.append(by[key])
	var order := ["porter", "mule", "cart", "boat"]
	var i := 0
	for q in out:
		q["o"] = [1 if q.c.out else 0, order.find(q.c.kind), i]
		i += 1
	out.sort_custom(func(a, b): return a.o < b.o)
	return out


## Only the rows that are new are made (somebody sets off all the time, and 40 rows take 28 ms); the others move to their places.
func _fill(R: Array, T: Dictionary, tid: int) -> void:
	if tid != _town:
		_made = {}
	var made := {}
	var words := {}
	for q in R:
		var k := "%s x%d" % [q.key, q.n]
		made[k] = _made.get(k)
		if _words.has(q.key) and made[k] != null:
			words[q.key] = _words[q.key]
	_words = words
	for b in _box.get_children():
		if not made.values().has(b):
			_box.remove_child(b)
			b.queue_free()
	var i := 0
	for q in R:
		var k := "%s x%d" % [q.key, q.n]
		if made[k] == null:
			made[k] = _row(q, T, tid)
		_box.move_child(made[k], i)
		i += 1
	_made = made
	if R.is_empty():
		CardKit.label(_box, W("nobody"), 18, "500", "quiet")


func _row(q: Dictionary, T: Dictionary, tid: int) -> Control:
	var c: Dictionary = q.c
	var f = ui.field
	var px := int(C().pic)
	var b := CardKit.bare(_box, "Row", func() -> void: _show(q.key), CardKit.box_style(""), CardKit.box_style("over"))
	b.custom_minimum_size.y = float(C().high)
	var h := CardKit.row(b, 7)
	h.set_anchors_preset(Control.PRESET_FULL_RECT)
	h.offset_left = 4
	h.offset_right = -8
	var who := CardKit.picture(h, str(c.pic) if c.kind == "boat" else str(c.kind), px)
	if int(q.n) > 1:
		DockRoutes._times(who, int(q.n))
	if str(c.of) != "" and str(c.get("why", "")) != "kept":
		CardKit.picture(h, CardKit.mark("lock", "gold", 16), 16)
	if c.kind == "boat":
		if str(c.good) != "":
			CardKit.picture(h, str(c.good), px - 8)
		if int(c.n) > 0:
			CardKit.label(h, str(int(c.n)), 19, "800")
		if not c.out:
			_mark(h, str(c.why))
		var v := CardKit.column(h, -4)
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_cut(CardKit.label(v, str(c.title), 18, "700"))
		if str(c.words) != str(c.title):
			var l := CardKit.label(v, str(c.words), 16, "500", _ink(str(c.why)) if not c.out else "quiet")
			_cut(l)
			_words[q.key] = l
	elif c.out:
		var ld: Dictionary = c.ld
		if ld.is_empty() or int(ld.get("n", 0)) <= 0:
			CardKit.label(h, W("back"), 18, "500", "quiet")
		else:
			var g := LiveFish.food_of(ld.items[0])
			CardKit.picture(h, g, px - 8)
			CardKit.label(h, str(int(ld.n)), 19, "800")
			CardKit.spacer(h)
			_way(h, str(ld.from), str(ld.to), T, tid)
	else:
		_mark(h, str(c.why))
		var w: Dictionary = c.w
		if w.is_empty():
			_cut(CardKit.label(h, str(CarriersNow.cfg.reasons[c.why].words), 18, "500", _ink(str(c.why)))).size_flags_horizontal = Control.SIZE_EXPAND_FILL
			if str(c.of) != "":
				CardKit.picture(h, place(f, str(c.of), T, tid)[0], px - 4)
		else:                                                     # the good, how much lies there of how much he takes, and the way it is to go
			CardKit.picture(h, str(w.good), px - 8)
			CardKit.label(h, "%d/%d" % [int(w.n), CarriersNow.room(c.kind, w.good)] if str(c.why) == "load" and int(w.n) < CarriersNow.room(c.kind, w.good) else str(int(w.n)), 19, "800", _ink(str(c.why)))
			CardKit.spacer(h)
			_way(h, str(w.at), str(w.to), T, tid)
	for x in h.find_children("*", "Control", true, false):
		(x as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	CardKit.hover(b, _more.bind(c, T, tid), 250.0)
	return b


func _cut(l: Label) -> Label:
	l.clip_text = true
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	return l


static func _ink(why: String) -> String:
	return str(CarriersNow.cfg.reasons[why].ink) if why != "" else "ink"


func _mark(h: Control, why: String) -> void:
	CardKit.picture(h, CardKit.mark(str(CarriersNow.cfg.reasons[why].mark), _ink(why), 22), 22)


func _way(h: Control, from: String, to: String, T: Dictionary, tid: int) -> void:
	CardKit.picture(h, place(ui.field, from, T, tid)[0], int(C().pic) - 4)
	CardKit.picture(h, CardKit.mark("right", "quiet", 16), 16)
	CardKit.picture(h, place(ui.field, to, T, tid)[0], int(C().pic) - 4)


## A place of the live rules as a picture and a name: [picture, name].
static func place(f, key: String, T: Dictionary, tid: int) -> Array:
	var name: String = f._carry_place(key, tid)
	var kind := key.get_slice(":", 0)
	if key.begins_with("quay:") or key.begins_with("land:boat:"):
		return ["dock", name]
	if kind == "home":
		return ["home", name]
	if kind == "heap":
		return ["store_house", name]
	var at = f.live_spot(key, T)
	if at == null:
		return ["store_house", name]
	return [StoreFacts.place_at(f, tid, at).pic if kind != "site" else "stone", name]


## What more there is to know of him, on pointing at his row.
func _more(box: VBoxContainer, c: Dictionary, T: Dictionary, tid: int) -> void:
	var f = ui.field
	if c.kind != "boat" and not c.out:
		var R: Dictionary = CarriersNow.cfg.reasons[c.why]
		CardKit.label(box, str(R.words), 19, "800", _ink(str(c.why)))
		var more := str(R.more)
		if more.contains("{d}"):
			var d := roundi(float(StoreRules.cfg.loads.wait_most_h) / 24.0)
			more = more.replace("{d}", NewTime.weekly("%d days" % d) if NewTime.on else "%d days" % d)
		if more != "":
			var l := CardKit.label(box, more, 17, "500", "quiet")
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		if str(c.of) != "":
			CardKit.fact(box, place(f, str(c.of), T, tid)[0], W("for"), _short(place(f, str(c.of), T, tid)[1]))
	var from := str(c.w.get("at", c.ld.get("from", "")))
	var to := str(c.w.get("to", c.ld.get("to", "")))
	if from != "":
		CardKit.fact(box, place(f, from, T, tid)[0], W("from"), _short(place(f, from, T, tid)[1]))
		CardKit.fact(box, place(f, to, T, tid)[0], W("to"), _short(place(f, to, T, tid)[1]))


static func _short(t: String) -> String:
	return DockRoutes._first_big(t.trim_prefix("the ").trim_prefix("a "))


## A click: the view goes to him, or to where he stands.
func _show(key: String) -> void:
	for q in rows():
		if q.key == key and ui.field.jump_to.is_valid():
			var at = CarriersNow.where(ui.field, int(Towns.active), q.c)
			if at is Vector2:
				ui.field.jump_to.call(at)
			return


## The bars of the weeks: one a week, the newest at the right, with its number; the others say theirs on pointing.
class Weeks extends Control:
	var weeks := []

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_PASS

	func _slot() -> float:
		return size.x / float(CarrierList.C().weeks)

	func _get_tooltip(at: Vector2) -> String:
		var i := int(at.x / _slot()) - (int(CarrierList.C().weeks) - weeks.size())
		return CarrierList.W("week") % [int(weeks[i][0]), int(weeks[i][1])] if i >= 0 and i < weeks.size() else ""

	func _draw() -> void:
		var most := int(RealCarry.cfg.waits.short.crates)         # (a bar is not high for one crate: from so many on it is too few carriers)
		for w in weeks:
			most = maxi(most, int(w[1]))
		var high := float(CarrierList.C().graph)
		var foot := size.y - 2.0
		var s := _slot()
		draw_line(Vector2(0, foot), Vector2(size.x, foot), CardKit.col("edge_dim"), 1.0)
		if weeks.is_empty():
			draw_string(CardKit.font("500"), Vector2(0, foot - 12.0), CarrierList.W("no_weeks"), HORIZONTAL_ALIGNMENT_CENTER, size.x, 16, CardKit.col("quiet"))
			return
		for i in weeks.size():
			var x := s * (int(CarrierList.C().weeks) - weeks.size() + i)
			var h := maxf(2.0, high * float(weeks[i][1]) / most)
			var last := i == weeks.size() - 1
			var b := StyleBoxFlat.new()
			b.bg_color = Color(CardKit.col("wait"), 1.0 if last else 0.55)
			b.corner_radius_top_left = 4
			b.corner_radius_top_right = 4
			b.draw(get_canvas_item(), Rect2(x + s * 0.2, foot - h, s * 0.6, h))
			if last or int(weeks[i][1]) == most:
				draw_string(CardKit.font("800"), Vector2(x, foot - h - 4.0), str(int(weeks[i][1])), HORIZONTAL_ALIGNMENT_CENTER, s, 16, CardKit.col("ink"))
