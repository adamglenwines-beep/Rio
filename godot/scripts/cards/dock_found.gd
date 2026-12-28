class_name DockFound
extends RefCounted
## UI6 (28 Dec 2026): the New town page of the dock card, after docs/mockups/new-cards/new-town-too-few-boats.png and new-town-ready.png: the place (chosen in the world, spring_pick.gd), what to
## take (need, have, take), the boats that carry it, any mix, and three ways out when they are too few. What it says: found_facts.gd; what is done: found_fleet.gd.

var card: DockCard
var f
var _said := ""
var _way := {}                          # the course to the place, looked for once
var _way_for := ""
var _area: VBoxContainer                # under the chart: the boats, and "Set sail"
var _rows: Array = []                   # DockFacts.boats


func _init(c: DockCard) -> void:
	card = c
	f = c.f


func fill() -> void:
	Voyages.ready()
	card.bare_left()
	card.chart.custom_minimum_size.y = float(CardKit.cfg.dock.found_map)
	var fp := card.foot.get_parent() as PanelContainer
	fp.add_theme_stylebox_override("panel", CardKit.box_style("foot"))
	card.foot.visible = false
	_area = CardKit.column(fp, 0)
	_area.name = "FoundArea"
	_show()


func on() -> bool:
	return bool(Founding.cfg().on) and bool(Towns.book(card.tid).founded)


## Whether the page was made anew.
func look() -> bool:
	if _state() == _said:
		return false
	_show()
	return true


var _O := {}
func _state() -> String:
	if not on() or not FoundFacts.still_good(f, card.tid):
		f.fleet_plan = {}
		return "none"
	var P: Dictionary = f.fleet_plan
	if _way_for != str(P.site):
		_way_for = str(P.site)
		_way = FoundFleet.way(f, card.tid, P.site)
	_rows = DockFacts.boats(f, card.tid)
	_O = FoundFacts.page(f, card.tid, _way, _rows)
	return str([P, _O, str(f.dock_box), _busy().map(func(r): return [r.key, r.sub, r.boats.size()]) if str(f.dock_box) == "busy" else 0])


func _show() -> void:
	_said = _state()
	DockCard.clear(card.list)
	DockCard.clear(card.under_list)
	DockCard.clear(_area)
	if _said == "none":
		_nowhere()
	else:
		_place()
		_goods()
		_stay()
		_boats()
	_map()
	_busy_box()


# ---- the place ----

func pick() -> void:
	SpringPick.begin(f, card.tid, card.dock)


func _nowhere() -> void:
	if not on():
		CardKit.label(card.list, "Founding towns is switched off." if not bool(Founding.cfg().on) else "This town is not yet founded itself.", 20, "500", "quiet")
		return
	var h := CardKit.row(card.list, 16)
	CardKit.picture(h, "well", 64)
	CardKit.label(h, CardKit.say("found.no_place"), 23, "800")
	CardKit.bar(card.under_list, "ChooseSpring", CardKit.say("spring"), "gold", pick, 60)


func _place() -> void:
	var P: Dictionary = f.fleet_plan
	var h := CardKit.row(card.list, 14)
	h.custom_minimum_size.y = 68
	CardKit.picture(h, "well", 64)
	var v := CardKit.column(h, 0)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	DockBoats._cut(CardKit.label(v, str(P.name), 23, "800")).name = "FoundName"
	CardKit.label(v, DockFacts.isle_words(str(P.isle)) if str(P.isle) != "" else "", 18, "500", "ink")
	CardKit.small(h, "ChangePlace", CardKit.say("found.change"), pick)
	CardKit.rule(card.list)


# ---- what to take ----

func _goods() -> void:
	var g := GridContainer.new()
	g.name = "Take"
	g.columns = 8
	g.add_theme_constant_override("h_separation", 8)
	g.add_theme_constant_override("v_separation", 12)
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.list.add_child(g)
	for t in ["", "", "", "need", "have", "", "take", ""]:
		var l := CardKit.label(g, CardKit.say("found." + t) if t != "" else "", 18, "500", "quiet")
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for r in _O.rows:
		var tick := Control.new()
		tick.custom_minimum_size = Vector2(26, 56)
		g.add_child(tick)
		if int(r.need) > 0:
			CardKit.picture(tick, CardKit.mark("tick" if r.ok else "cross", "good" if r.ok else "bad", 24), 24).position = Vector2(0, 16)
		CardKit.picture(g, {"settlers": "families"}.get(r.good, r.good), 54)
		var v := CardKit.column(g, 0)
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		CardKit.label(v, CardKit.say("found.goods." + r.good), 21, "800")
		if r.sub != "":
			CardKit.label(v, r.sub, 17, "500", "ink")
		_number(g, "Need_" + r.good, str(r.need) if int(r.need) > 0 else "", 52, "ink", "800")
		_number(g, "Have_" + r.good, str(r.have), 60, "bad" if r.over else "quiet", "800")
		var less := CardKit.square(g, "Less_" + r.good, "minus", take.bind(r.good, -1), r.less)
		if not r.less:
			CardKit.why(less, CardKit.say("why.nothing_less"))
		_number(g, "Take_" + r.good, str(r.take), 46, "bad" if r.over else "ink", "800")
		var more := CardKit.square(g, "More_" + r.good, "plus", take.bind(r.good, 1), r.more)
		if not r.more:
			CardKit.why(more, CardKit.say("why.no_family" if r.good == "settlers" else "why.all_aboard"))


func _number(parent: Node, name: String, text: String, wide: float, colour: String, weight: String) -> void:
	var l := CardKit.label(parent, text, 23, weight, colour)
	l.name = name
	l.custom_minimum_size.x = wide
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


func take(g: String, by: int) -> void:
	var P: Dictionary = f.fleet_plan
	var n := FoundFacts.stepped(P, FoundFacts.have(f, card.tid, P), g, by)
	if g == "settlers":
		P.settlers = n
	else:
		P.take[g] = n
	_show()


func _stay() -> void:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", CardKit.box_style("", "edge", 1, 8))
	p.custom_minimum_size.y = 70
	card.under_list.add_child(p)
	var h := CardKit.row(p, 14)
	CardKit.picture(h, "gozzo", 50)
	CardKit.label(h, CardKit.say("found.stay_1" if Voyages.in_order(f.fleet_plan.boats).size() == 1 else "found.stay"), 19, "500")


# ---- the boats ----

func _boats() -> void:
	var P: Dictionary = f.fleet_plan
	var m := MarginContainer.new()
	for s in ["left", "right"]:
		m.add_theme_constant_override("margin_" + s, 20)
	m.add_theme_constant_override("margin_top", 10)
	m.add_theme_constant_override("margin_bottom", 10)
	m.size_flags_vertical = Control.SIZE_EXPAND_FILL
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_area.add_child(m)
	var h := CardKit.row(m, 20)
	var v := CardKit.column(h, 8)
	v.custom_minimum_size.x = 520
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# "You need 3 gozzi or 1 tartana"
	var y := CardKit.row(v, 6)
	y.name = "YouNeed"
	y.custom_minimum_size.y = 54
	CardKit.label(y, CardKit.say("found.you_need") + " ", 21, "800")
	for i in _O.need.size():
		if i > 0:
			CardKit.label(y, " " + CardKit.say("found.or") + " ", 21, "800")
		var first := true
		for k in _in_sizes(_O.need[i]):
			CardKit.label(y, ("" if first else "+ ") + str(int(_O.need[i][k])), 21, "800")
			CardKit.picture(y, k, 52)
			first = false
	_bar(v, "Hold", _crate(), _O.units)
	_bar(v, "Seats", CardKit.pic("families"), _O.seats)
	CardKit.spacer(v)
	var b := CardKit.row(v, 8)
	var own: Dictionary = f.boat_book(card.tid).get("boats", {})
	for k in Voyages.cfg.boats:
		_kind(b, str(k), int(P.boats.get(k, 0)), int(_O.use[k]) - int(P.boats.get(k, 0)), int(own.get(k, 0)) > 0 or not Boatyard.on)
	# enough, or the three ways out
	var w := CardKit.column(h, 8)
	w.name = "Ways"
	w.custom_minimum_size.x = 340
	if _O.fits:
		_enough(w)
	elif _O.auto:
		CardKit.label(w, CardKit.say("why.few"), 21, "800", "bad")
		CardKit.bar(w, "BoatsAuto", CardKit.say("found.auto"), "gold", func() -> void:
			P.auto = true
			_show(), 58)
	elif not _O.empty:
		_short(w)
	_sail()


## The kinds of a mix, the biggest first.
func _in_sizes(m: Dictionary) -> Array:
	var out := []
	for k in Voyages.in_order(m):
		if not out.has(k):
			out.append(k)
	return out


## One of the two bars: how much of the room, or of the seats, is taken; red when it is too much.
func _bar(parent: Node, name: String, picture: Texture2D, n: Array) -> void:
	var over: bool = int(n[0]) > int(n[1])
	var h := CardKit.row(parent, 10)
	h.custom_minimum_size.y = 42
	CardKit.picture(h, picture, 40)
	var p := Panel.new()
	p.name = name + "Bar"
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.custom_minimum_size.y = 28
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.add_theme_stylebox_override("panel", CardKit.box_style("well", "bad" if over else "edge", 2))
	h.add_child(p)
	var c := ColorRect.new()
	c.color = CardKit.col("full_over" if over else "full")
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.anchor_right = clampf(float(n[0]) / maxf(1.0, float(n[1])), 0.0, 1.0) if int(n[1]) > 0 else (1.0 if int(n[0]) > 0 else 0.0)
	c.offset_left = 2
	c.offset_top = 2
	c.offset_right = -2
	c.offset_bottom = -2
	c.visible = c.anchor_right > 0.0
	p.add_child(c)
	var l := CardKit.label(h, CardKit.say("found.of") % n, 19, "800", "bad" if over else "ink")
	l.name = name + "Of"
	l.custom_minimum_size.x = 92
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT


static var _crate_pic: ImageTexture
static func _crate() -> Texture2D:
	if _crate_pic == null:
		var im := Image.new()
		im.load_svg_from_string("<svg xmlns='http://www.w3.org/2000/svg' width='40' height='40' viewBox='0 0 40 40'><rect x='5' y='9' width='30' height='23' fill='#a9783f' stroke='#4c331a' stroke-width='2'/><path d='M5 16.6h30M5 24.3h30' stroke='#4c331a' stroke-width='1.6'/><path d='M10 9v23M30 9v23' stroke='#6d4a26' stroke-width='3.4'/></svg>", 2.0)
		_crate_pic = ImageTexture.create_from_image(im)
	return _crate_pic


func _kind(parent: Node, k: String, n: int, free: int, has: bool) -> void:
	var p := PanelContainer.new()
	p.name = "Kind_" + k
	p.add_theme_stylebox_override("panel", CardKit.box_style("gold_wash" if n > 0 else "", "gold" if n > 0 else ("edge" if has else "edge_dim"), 2, 8))
	p.custom_minimum_size = Vector2(168, 116)
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(p)
	var v := CardKit.column(p, 4)
	var t := CardKit.row(v, 6)
	t.alignment = BoxContainer.ALIGNMENT_CENTER
	CardKit.picture(t, k, 50, 1.0 if has else 0.4)
	CardKit.label(t, CardKit.say("found.free") % free, 19, "800", "ink" if has else "off").name = "Free_" + k
	var b := CardKit.row(v, 0)
	var less := CardKit.square(b, "Fewer_" + k, "minus", boats.bind(k, -1), n > 0)
	if n <= 0:
		CardKit.why(less, CardKit.say("why.none") % FoundFacts.many(k, 1))
	CardKit.spacer(b)
	var l := CardKit.label(b, str(n), 23, "800", "ink" if has else "off")
	l.name = "Boats_" + k
	CardKit.spacer(b)
	var more := CardKit.square(b, "Another_" + k, "plus", boats.bind(k, 1), free > 0)
	if free <= 0:
		CardKit.why(more, CardKit.say("why.none_free" if has else "why.none") % FoundFacts.many(k, 1))


func boats(k: String, by: int) -> void:
	var P: Dictionary = f.fleet_plan
	P.auto = false
	P.boats[k] = clampi(int(P.boats.get(k, 0)) + by, 0, int(_O.use[k]))
	_show()


func _enough(w: Node) -> void:
	CardKit.spacer(w)
	var p := PanelContainer.new()
	p.name = "Enough"
	p.add_theme_stylebox_override("panel", CardKit.box_style("", "go_edge", 1, 14))
	p.custom_minimum_size.y = 78
	w.add_child(p)
	var h := CardKit.row(p, 16)
	CardKit.picture(h, CardKit.mark("tick", "good", 36), 36)
	CardKit.label(h, CardKit.say("found.enough"), 24, "800", "good")
	CardKit.spacer(w)


func _short(w: Node) -> void:
	var S: Dictionary = _O.short
	CardKit.label(w, CardKit.say("found.short") % [int(S.n), FoundFacts.many(S.kind, int(S.n))] if not S.is_empty() else CardKit.say("why.few"), 21, "800", "bad").name = "Short"
	if not S.is_empty() and int(S.order) > 0:                  # 1. order the missing ones
		var b := _way_out(w, "OrderMissing", CardKit.say("found.order") % int(S.order), "", S.why == "", func() -> void:
			for i in int(S.order):
				var why: String = f.order_boat(card.tid, S.kind)
				if why != "":
					if f.game_ui:
						f.game_ui.toast(why)
					break
			f.refresh(false)
			_show())
		for c in S.costs:
			CardKit.picture(b, str(c.pic), 40, 1.0 if S.why == "" else 0.5)
			CardKit.label(b, str(int(c.need)), 19, "800", "ink" if S.why == "" else "off")
		if S.why != "":
			CardKit.why(b.get_parent(), S.why)
	var any := not _busy().is_empty()                          # 2. free a busy one
	var b2 := _way_out(w, "FreeBusy", CardKit.say("found.busy"), "", any, func() -> void:
		f.dock_box = "" if str(f.dock_box) == "busy" else "busy"
		_show())
	CardKit.picture(b2, CardKit.mark("right", "gold" if any else "edge_dim", 22), 22)
	if not any:
		CardKit.why(b2.get_parent(), CardKit.say("found.nobody_busy"))
	var ok: bool = _O.send_why == ""                            # 3. what fits now, the rest later
	var b3 := _way_out(w, "SendFits", CardKit.say("found.fits"), FoundFacts.words(_O.aboard) if ok else "", ok, sail)
	if not ok:
		CardKit.why(b3.get_parent(), _O.send_why)
	for c in _O.coming.slice(0, 2):                             # who is about to be free
		var h := CardKit.row(w, 8)
		h.name = "Coming"
		CardKit.picture(h, c.kind, 34)
		DockBoats._cut(CardKit.label(h, ("%d× " % int(c.n) if int(c.n) > 1 else "") + str(c.say), 18, "700", "wait")).size_flags_horizontal = Control.SIZE_EXPAND_FILL


## A wide dark button with a line of its own; what is returned takes pictures at its right end.
func _way_out(parent: Node, name: String, text: String, sub: String, ok: bool, action: Callable) -> HBoxContainer:
	var b := CardKit.bare(parent, name, action if ok else Callable(), CardKit.box_style("well", "edge" if ok else "edge_dim"), CardKit.box_style("over", "gold") if ok else null)
	b.disabled = not ok
	b.custom_minimum_size.y = 58 if sub == "" else 66
	var h := CardKit.row(b, 8)
	h.set_anchors_preset(Control.PRESET_FULL_RECT)
	h.offset_left = 12
	h.offset_right = -12
	var v := CardKit.column(h, 0)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	CardKit.label(v, text, 20, "800", "ink" if ok else "off")
	if sub != "":
		var l := DockBoats._cut(CardKit.label(v, sub, 17, "500"))
		l.name = "Fits"
	return h


func _sail() -> void:
	var ok: bool = _O.fits and _O.why == ""
	var b := CardKit.bar(_area, "SetSail", "", "go" if ok else "no", sail, 70)
	var h := CardKit.row(b, 16)
	h.set_anchors_preset(Control.PRESET_FULL_RECT)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	CardKit.label(h, CardKit.say("found.sail"), 27, "800", "white" if ok else "off")
	if ok and _O.when != "":
		CardKit.label(h, _O.when, 19, "500", "white").name = "When"
	if not ok:
		CardKit.why(b, _O.why)


## They go, with all of it or with what fits; what is left stays in the plan, for the next boats.
func sail() -> void:
	var P: Dictionary = f.fleet_plan
	var fresh := FoundFleet.well_at(f, P.site) == null
	var fishing: bool = P.fishing.values().any(func(n): return int(n) > 0)
	var R := FoundFleet.send(f, card.tid, P.site, P.take, int(P.settlers), P.boats, true)
	if R.why != "":
		if f.game_ui:
			f.game_ui.toast(R.why)
		_show()
		return
	var left: Dictionary = R.left
	f.dock_box = ""
	if fishing or not fresh:                                  # (a new well has had everything looked at anew already)
		f.refresh(false)
	if left.values().any(func(n): return int(n) > 0):
		P.settlers = int(left.settlers)
		for g in P.take:
			P.take[g] = int(left.get(g, 0))
		P.boats = {}
		P.auto = true
		P.fishing = {}
		_way_for = ""
		card._said_top()
		_show()
		return
	f.fleet_plan = {}
	f.dock_boat = "v%d" % int(R.voyages[0].id)
	f.dock_one = f.dock_boat
	f.dock_isle = ""
	card.go("boats")


# ---- free a busy boat ----

func _busy() -> Array:
	return _rows.filter(func(r): return r.job == "route" or (r.job == "fish" and int(f.fleet_plan.get("fishing", {}).get(r.pic, 0)) < _fish(r.pic)))


func _fish(kind: String) -> int:
	return _rows.reduce(func(n, r): return n + (r.boats.size() if r.job == "fish" and r.pic == kind else 0), 0)


func _busy_box() -> void:
	var old := card.over.get_node_or_null("Busy")
	if old != null:
		card.over.remove_child(old)
		old.queue_free()
	if str(f.dock_box) != "busy" or _said == "none":
		return
	var v := CardKit.over_box(card.over, "Busy", CardKit.say("found.busy"), 400.0, func() -> void:
		f.dock_box = ""
		_show())
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(sc)
	var l := CardKit.column(sc, 4)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var B := _busy()
	for r in B:
		var b := CardKit.bare(l, "Free_" + str(r.key).validate_node_name(), let_go.bind(r), CardKit.box_style("well", "edge"), CardKit.box_style("over", "gold"))
		b.custom_minimum_size.y = 66
		var h := CardKit.row(b, 10)
		h.set_anchors_preset(Control.PRESET_FULL_RECT)
		h.offset_left = 8
		h.offset_right = -12
		var p := CardKit.picture(h, r.pic, 56)
		if r.boats.size() > 1:
			DockRoutes._times(p, r.boats.size())
		var t := CardKit.column(h, 0)
		t.alignment = BoxContainer.ALIGNMENT_CENTER
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		DockBoats._cut(CardKit.label(t, r.title, 20, "800"))
		DockBoats._cut(CardKit.label(t, r.sub, 17))
		if r.good != "":
			CardKit.picture(h, r.good, 44)
	if B.is_empty():
		CardKit.label(l, CardKit.say("found.nobody_busy"), 19, "500", "quiet")
	sc.custom_minimum_size.y = minf(420.0, maxi(1, B.size()) * 70.0)
	var p := v.get_parent() as Control
	p.reset_size()
	p.position = Vector2(float(CardKit.cfg.dock.width) - 420.0, float(CardKit.cfg.dock.height) - 90.0 - p.size.y)


## A boat of a route is taken off it (at sea it sails home first); one of the fishing families' is spoken for: they fish from the shore meanwhile.
func let_go(r: Dictionary) -> void:
	if r.job == "route":
		f.end_route(r.routes[0])
		f.track_view.look_now()
	else:
		var P: Dictionary = f.fleet_plan
		P.fishing[r.pic] = int(P.fishing.get(r.pic, 0)) + 1
	card._said_top()
	_show()


# ---- the chart ----

func _map() -> void:
	var c := card.chart
	c.lines = []
	c.boats = []
	if _said == "none":
		c.towns = card.towns()
		card.set_sea(c.towns)
		_cut_sea(c.towns.map(func(t): return t.at))
		c.show_these()
		return
	var P: Dictionary = f.fleet_plan
	var way: PackedVector2Array = _way.way
	c.towns = card.towns().filter(func(t): return (t.at as Vector2).distance_to(P.site) > 1.0)
	for t in c.towns:
		t.here = false
	c.towns.append({"id": -1, "at": P.site, "name": str(P.name), "here": true})
	card.set_sea(c.towns)
	_cut_sea(Array(way) + [P.site, DockFacts.town_at(f, card.tid)])
	c.lines = [{"id": "fleet", "way": way, "lit": true}]
	var ks := _in_sizes(P.boats)
	for i in ks.size():
		c.boats.append({"id": ks[i], "at": SeaLanes.along(way, (i + 1.0) / (ks.size() + 1.0)).at, "pic": ks[i], "text": "", "lit": false, "dim": false, "n": int(P.boats[ks[i]])})
	c.show_these()


## As much of the sea as holds these places, in the shape of the low chart.
func _cut_sea(at: Array) -> void:
	var c := card.chart
	var r := Rect2(at[0], Vector2.ZERO)
	for p in at:
		r = r.expand(p)
	r = r.grow(float(CardKit.cfg.chart.found_edge))
	var k := float(CardKit.cfg.dock.map[0]) / float(CardKit.cfg.dock.found_map)
	var s := Vector2(maxf(r.size.x, r.size.y * k), 0.0)
	s.y = s.x / k
	var all := SeaChart.rect_of_sea()
	if c.picture and s.y > all.size.y:
		s *= all.size.y / s.y
	var o := r.get_center() - s * 0.5
	if c.picture:
		o.y = clampf(o.y, all.position.y, maxf(all.position.y, all.end.y - s.y))
		o.x = clampf(o.x, all.position.x, all.end.x - s.x) if s.x <= all.size.x else all.get_center().x - s.x * 0.5
	c.shows = Rect2(o, s)
