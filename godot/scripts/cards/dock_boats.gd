class_name DockBoats
extends RefCounted
## UI5 (28 Dec 2026): the Boats page of the dock card, after docs/mockups/new-cards/dock-boats.png and dock-boats-order.png: every boat of the town and its job, those that do
## the same in one row; the chart with each where it is now; the picked one's buttons under it; an island nobody has been to and what a boat there needs; and the box
## "Order a boat". What it says: dock_facts.gd (boats, exploring, order); what it does: field.end_route, explore, order_boat.

var card: DockCard
var f
var rows: Array = []                    # DockFacts.boats, as shown now
var _said := ""
var _seen := ""                         # the row that was last brought into sight
var _marks := {}                        # what is drawn on the chart: its id -> [[row key, boat id], ...]
var _ways := {}                         # island -> the way there (looked for when it is clicked, and kept while this page is open)


func _init(c: DockCard) -> void:
	card = c
	f = c.f


func picked() -> Dictionary:
	for r in rows:
		if r.key == str(f.dock_boat):
			return r
	return {}


## The one boat of the picked row that was clicked on the chart, else its first.
func one() -> Dictionary:
	var r := picked()
	if r.is_empty() or r.boats.is_empty():
		return {}
	for b in r.boats:
		if b.id == str(f.dock_one):
			return b
	return r.boats[0]


func fill() -> void:
	_look_up()
	_said = _state()
	_list()
	_foot()
	_map()
	_box()


func _look_up() -> void:
	var was := picked()
	rows = DockFacts.boats(f, card.tid)
	if f.dock_isle != "" and not f.uncharted().has(f.dock_isle):
		f.dock_isle = ""
	if f.dock_isle == "" and picked().is_empty():              # its row has gone: the row its boat is in now (a boat that has turned for home), else the first
		var ids: Array = [str(f.dock_one)] if str(f.dock_one) != "" else was.get("boats", []).map(func(b): return b.id)
		var now := rows.filter(func(r): return r.boats.any(func(b): return ids.has(b.id)))
		f.dock_boat = str(now[0].key) if not now.is_empty() else (str(rows[0].key) if not rows.is_empty() else "")
		if now.is_empty():
			f.dock_one = ""


## Everything the page says, to see whether it has changed (where the boats are is looked at apart: _boats).
func _state() -> String:
	var bits := [Chart.version, f.town_sites().keys(), str(f.dock_isle), _why_no_order()]
	for r in rows:
		bits.append([r.key, r.title, r.sub, r.ink, r.good, r.n, r.dim, r.boats.map(func(b): return b.id)])
	if f.dock_isle != "":
		bits.append(_exploring())
	if str(f.dock_box) == "order":
		bits.append(DockFacts.order(f, card.tid, f.order_pick))
	return str(bits)


## Whether the page was made anew.
func look() -> bool:
	_look_up()
	if _state() != _said:
		fill()
		return true
	_boats()
	return false


func _why_no_order() -> String:
	return DockFacts.no_orders(DockFacts.yards(f, card.tid))


# ---- the list ----

func pick(key: String, id := "") -> void:
	f.dock_boat = key
	f.dock_one = id
	f.dock_isle = ""
	f.dock_box = ""
	fill()


func _list() -> void:
	DockCard.clear(card.list)
	DockCard.clear(card.under_list)
	for r in rows:
		var lit: bool = r.key == str(f.dock_boat) and f.dock_isle == ""
		var b := CardKit.bare(card.list, "Boat_" + str(r.key).validate_node_name(), pick.bind(r.key), CardKit.box_style("picked" if lit else ""), CardKit.box_style("picked" if lit else "over"))
		b.custom_minimum_size.y = 68
		var h := CardKit.row(b, 12)
		h.set_anchors_preset(Control.PRESET_FULL_RECT)
		h.offset_left = 8
		h.offset_right = -14
		var p := CardKit.picture(h, r.pic, 60, 0.45 if r.dim else 1.0)
		if r.boats.size() > 1:
			DockRoutes._times(p, r.boats.size())
		if str(r.get("mark", "")) != "":                         # LH1: it waits outside for daylight
			var mk := CardKit.picture(p, CardKit.mark(str(r.mark), "gold", 26), 26)
			mk.name = "Mark"
			mk.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT, Control.PRESET_MODE_MINSIZE, 0)
		var v := CardKit.column(h, 0)
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_cut(CardKit.label(v, r.title, 22, "800", r.ink))
		_cut(CardKit.label(v, r.sub, 18, "500", "bad" if r.ink == "bad" else "ink"))
		if r.good != "":
			CardKit.picture(h, r.good, 52, 0.45 if r.dim and r.job != "build" else 1.0)
		if r.good != "" or r.n != "":
			var n := CardKit.label(h, r.n, 23, "800")
			n.custom_minimum_size.x = 44
			n.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		CardKit.hover(b, details.bind(r), 300.0)
		if lit and str(f.dock_boat) != _seen:                    # (a row picked on the chart, or a new boat's, is brought into sight)
			_into_sight.call_deferred(b)
	_seen = str(f.dock_boat)
	if rows.is_empty():
		CardKit.label(card.list, CardKit.say("boat.none"), 20, "500", "quiet")
	var no := _why_no_order()
	var ob := CardKit.bar(card.under_list, "OrderBoat", CardKit.say("order.title"), "gold" if no == "" else "no", func() -> void:
		f.dock_box = "" if str(f.dock_box) == "order" else "order"
		if f.dock_box == "order":
			f.order_pick = {"town": card.tid, "kind": str(f.order_pick.kind), "n": 1}
		_box(), 56)
	if no != "":
		CardKit.why(ob, no)


func _into_sight(b: Control) -> void:
	if not card.is_inside_tree():                              # (closed again at once)
		return
	await card.get_tree().process_frame                        # (the list is laid out first)
	if is_instance_valid(card) and is_instance_valid(b) and b.is_inside_tree():
		(card.list.get_parent() as ScrollContainer).ensure_control_visible(b)


static func _cut(l: Label) -> Label:
	l.clip_text = true
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	return l


## What more there is to know of a row, on pointing at it.
func details(box: VBoxContainer, r: Dictionary) -> void:
	var W := "boat."
	match r.job:
		"free":
			CardKit.fact(box, r.kind, CardKit.say(W + "space"), str(int(Routes.cfg.boats[r.kind].hold)))
			CardKit.fact(box, "families", CardKit.say(W + "seats"), str(int(Voyages.cfg.boats[r.kind].seats)))
		"fish":
			for b in r.boats:
				if b.where == "sea":
					CardKit.fact(box, r.pic, CardKit.say(W + "home"), b.text)
		"route":
			var hold := 0
			var costs := 0
			for x in r.routes:
				hold += RealCarry.hold_for(int(Routes.cfg.boats[x.boat].hold), str(x.good))
				costs += Routes.route_upkeep(x)
			CardKit.fact(box, r.good, CardKit.say("row.aboard"), "%d / %d" % [r.load, hold])
			CardKit.fact(box, "coin", CardKit.say("row.costs"), str(costs))
			if Routes.upkeep(card.tid) != costs:
				CardKit.fact(box, "coin", CardKit.say(W + "all"), str(Routes.upkeep(card.tid)))
		"camp":
			var o: Dictionary = r.camp.outpost
			var last: Dictionary = o.get("last", {})
			CardKit.fact(box, "families", CardKit.say(W + "workers"), str(int(o.workers)))
			if not last.is_empty():
				CardKit.fact(box, r.good, CardKit.say(W + "brought"), str(int(last.get("made", 0))))
				if str(last.get("why", "")) != "":
					var l := CardKit.label(box, str(last.why), 18, "500", "bad")
					l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
					l.custom_minimum_size.x = 280
		"found":
			for g in r.voyage.cargo:
				if int(r.voyage.cargo[g]) > 0:
					CardKit.fact(box, str(g), str(Voyages.cfg.cargo[g].name).capitalize(), str(int(r.voyage.cargo[g])))
			if int(r.voyage.settlers) > 0:
				CardKit.fact(box, "families", CardKit.say(W + "seats"), str(int(r.voyage.settlers)))
		"explore":
			CardKit.fact(box, r.pic, CardKit.say(W + "home"), DockFacts.about("boat.home", Chart.told_whole(r.trip) - float(r.trip.gone)).trim_prefix(CardKit.say(W + "home") + " "))
		"build":
			CardKit.fact(box, r.pic, CardKit.say(W + "work"), str(int(r.order.left)))
			if int(r.lacks) > 0:
				CardKit.fact(box, "wood", CardKit.say(W + "wood"), str(int(r.lacks)))
			CardKit.fact(box, "families", CardKit.say(W + "wright"), CardKit.say(W + ("wright_yes" if int(r.men) > 0 else "wright_no")), "ink" if int(r.men) > 0 else "bad")


# ---- under the chart ----

func _foot() -> void:
	DockCard.clear(card.foot)
	if f.dock_isle != "":
		_foot_isle()
		return
	var r := picked()
	if r.is_empty():
		return
	_who(r.pic, r.title, r.sub if r.boats.size() == 1 or str(f.dock_one) == "" else _of(r, one()), 0.45 if r.dim else 1.0)
	if r.job == "route":
		var b := CardKit.small(card.foot, "BoatOff", CardKit.say("boat.off"), func() -> void:
			f.end_route(one().route)                               # (N34: what it has aboard is the town's again; N37: at sea, it sails home first)
			f.track_view.look_now()
			_changed(), "bad")
		if Routes.list.filter(func(x): return Routes.key_of(x) == Routes.key_of(one().route)).size() == 1:
			CardKit.tip(b, CardKit.say("boat.last"))
	elif r.job == "free":
		var isles: Array = f.uncharted()
		var to := isles.filter(func(i): return not Chart.going(i))
		var b := CardKit.small(card.foot, "BoatExplore", CardKit.say("boat.explore"), func() -> void: _isle(str(_nearest(to))), "ink", not to.is_empty() and card.dock != null)
		if to.is_empty() or card.dock == null:
			CardKit.why(b, CardKit.say("boat.charted") if isles.is_empty() else CardKit.say("why.going") if card.dock != null else CardKit.say("why.no_dock") % str(f.town_names().get(card.tid, "?")))
		_steer(f.cannot_sail(card.tid, r.kind), func() -> void: f.helm.take(card.tid, r.kind))   # EXPLORE1
	elif r.job == "explore":                                   # EXPLORE1: one that is out already
		_steer(Helm.cannot_steer(r.trip), func() -> void: f.helm.take_trip(r.trip))
	elif r.job == "found" and Voyages.waits(r.voyage):        # UI6: still at the quay
		CardKit.tip(CardKit.small(card.foot, "BoatCallOff", CardKit.say("boat.call_off"), func() -> void:
			FoundFleet.call_off(f, r.voyage)
			f.refresh(false)
			_changed(), "bad"), CardKit.say("boat.call_off_tip"))
	CardKit.small(card.foot, "BoatShow", CardKit.say("boat.show"), func() -> void:
		var at: Vector2 = one().at
		f.close_picker()
		if f.jump_to.is_valid():
			f.jump_to.call(at))


## EXPLORE1: he sets her course himself, with points on the water.
func _steer(why: String, take: Callable) -> void:
	if f.land != "island" or f.helm == null:
		return
	var b := CardKit.small(card.foot, "BoatSteer", CardKit.say("boat.steer"), take, "ink", why == "")
	if why == "":
		CardKit.tip(b, CardKit.say("boat.steer_tip"))
	else:
		CardKit.why(b, why)


## What the one that was clicked says, of a row of several ("Home 13:50").
func _of(r: Dictionary, b: Dictionary) -> String:
	if b.where != "sea" or r.job != "fish":
		return b.text if b.where == "home" else r.sub
	return "%s %s %s" % [CardKit.say("boat.home"), CardKit.say("boat.about"), b.text]


func _who(pic: String, title: String, sub: String, strength := 1.0) -> VBoxContainer:
	CardKit.picture(card.foot, pic, 66, strength)
	var v := CardKit.column(card.foot, 0)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_cut(CardKit.label(v, title, 22, "800"))
	_cut(CardKit.label(v, sub, 18))
	return v


func _nearest(isles: Array) -> String:
	var at := DockFacts.town_at(f, card.tid)
	var best := ""
	var bd := INF
	for i in isles:
		var d := (Island.isles[Island.index_of(i)].at as Vector2).distance_to(at)
		if d < bd:
			bd = d
			best = i
	return best


# ---- exploring ----

## An island nobody has been to was clicked: what a boat there takes. One on its way there already: that boat's row.
func _isle(isle: String) -> void:
	for r in rows:
		if r.job == "explore" and str(r.trip.isle) == isle:
			pick(r.key, r.boats[0].id)
			return
	f.dock_isle = isle
	f.dock_box = ""
	fill()


func _exploring() -> Dictionary:
	if card.dock != null and not _ways.has(f.dock_isle):
		_ways[f.dock_isle] = f.explore_way(card.tid, f.dock_isle)
	var r := picked()
	return DockFacts.exploring(f, card.tid, f.dock_isle, r.kind if r.get("job", "") == "free" else "", _ways.get(f.dock_isle, {}))


func _foot_isle() -> void:
	var O := _exploring()
	var v := _who(O.boat, CardKit.say("boat.explore_isle") % DockFacts.isle_words(f.dock_isle), DockFacts.about("boat.home", O.home) if O.has("home") else "")
	if not UnknownSea.on():                                   # (FOG1: nobody knows)
		var g := FertilityView.grows_row(Island.index_of(f.dock_isle), 24.0)   # O13: what would grow there
		g.custom_minimum_size.y = 26
		v.add_child(g)
	var n := CardKit.column(card.foot, 0)
	n.alignment = BoxContainer.ALIGNMENT_CENTER
	n.custom_minimum_size.x = 240
	CardKit.need_have(n, [{"pic": "coin", "name": "", "need": O.cost, "have": O.purse}])
	var kind := CardKit.say("boats." + str(O.boat)).to_lower()
	var go := CardKit.bar(card.foot, "ExploreSend", CardKit.say("boat.send") % kind if O.why == "" else O.why, "go" if O.why == "" else "no", func() -> void:
		var why: String = f.explore(card.tid, f.dock_isle, O.boat)
		if why != "":
			if f.game_ui:
				f.game_ui.toast(why)
			return
		_ways.clear()                                             # (the next one leaves from a place beside it)
		f.refresh(false)
		var id := "x%d" % int(Chart.trips[-1].id)
		card._said_top()
		pick(id, id), 50)
	go.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	for s in ["normal", "hover", "pressed", "disabled", "focus", "hover_pressed"]:
		var sb := go.get_theme_stylebox(s) as StyleBoxFlat
		sb.content_margin_left = 20
		sb.content_margin_right = 20
	if O.why != "":
		CardKit.why(go, O.why)
	elif O.from_fishing:
		CardKit.tip(go, CardKit.say("boat.from_fishing"))


func _changed() -> void:
	card._said_top()
	fill()


# ---- the chart ----

func _map() -> void:
	var c := card.chart
	c.towns = card.towns()
	card.set_sea(c.towns)
	for d in c.dark:
		d.lit = str(d.isle) == str(f.dock_isle)
	c.lines = []
	var said := {}
	for r in rows:
		var way := PackedVector2Array()
		var key: String = r.key
		if r.job == "route":
			key = Routes.key_of(r.routes[0])
			way = f._route_course(r.routes[0])
			if way.size() < 2:
				way = PackedVector2Array([DockFacts.town_at(f, card.tid), DockFacts.town_at(f, int(r.routes[0].to))])
		elif r.has("way"):
			way = r.way
		if way.size() < 2:
			continue
		if said.has(key):                                       # (two rows of one route have one line)
			said[key].lit = said[key].lit or _lit(r)
			continue
		said[key] = {"id": key, "way": way, "lit": _lit(r)}
		c.lines.append(said[key])
	if f.dock_isle != "" and _ways.has(f.dock_isle) and not UnknownSea.on():
		c.lines.append({"id": "isle", "way": _ways[f.dock_isle].way, "lit": true})
	if not c.boat_picked.is_connected(_boat):
		c.boat_picked.connect(_boat)
		c.isle_picked.connect(_isle)
		c.town_picked.connect(_town)
	c.boats = []
	_boats()
	c.show_these()


func _lit(r: Dictionary) -> bool:
	return r.key == str(f.dock_boat) and f.dock_isle == ""


## Each boat where it is now. Those in harbour stand beside the town's ring, one for each kind (the free ones apart); those of a kind that are close together at sea are one with their number.
func _boats() -> void:
	var C: Dictionary = CardKit.cfg.chart
	var c := card.chart
	var out := []
	_marks = {}
	var by := {}                                               # those at a town's ring
	for r in rows:
		for b in r.boats:
			var ring := DockFacts.town_at(f, int(b.town)) if int(b.town) >= 0 else Vector2.INF
			var near: bool = ring != Vector2.INF and c.to_px(b.at).distance_to(c.to_px(ring)) < float(C.near if b.where != "sea" else C.apart)
			var m := {}
			if near:
				var k := str([b.town, r.pic, b.where, r.dim, r.job == "free"])
				m = by.get(k, {})
			else:
				for x in out:
					if not x.has("beside") and x.pic == r.pic and x.where == b.where and x.dim == r.dim and c.to_px(x.at).distance_to(c.to_px(b.at)) < float(C.apart):
						m = x
						break
			if m.is_empty():
				m = {"id": b.id, "at": b.at, "pic": r.pic, "text": b.text, "lit": false, "dim": r.dim, "n": 0, "where": b.where}
				if near:
					m["beside"] = ring
					by[str([b.town, r.pic, b.where, r.dim, r.job == "free"])] = m
				_marks[b.id] = []
				out.append(m)
			m.n += 1
			m.lit = m.lit or _lit(r)
			if b.where != "home" and str(b.text) > str(m.text) and str(b.text).length() >= str(m.text).length():
				m.text = b.text                                       # (the last of them)
			_marks[m.id].append([r.key, b.id])
	if str(out) != str(c.boats):
		c.boats = out
		c.queue_redraw()


## A boat clicked on the chart: its row; clicked again, where several lie, the next.
func _boat(id: String) -> void:
	var L: Array = _marks.get(id, [])
	if L.is_empty():
		return
	var at := -1
	for i in L.size():
		if L[i][0] == str(f.dock_boat) and (L[i][1] == str(f.dock_one) or str(f.dock_one) == "") and f.dock_isle == "":
			at = i
			break
	var to: Array = L[(at + 1) % L.size()]
	pick(to[0], to[1])


## A town: the row of a boat that goes there, or of one at home.
func _town(id: int) -> void:
	var to := rows.filter(func(r): return r.job == "route" and int(r.routes[0].to) == id)
	if not to.is_empty():
		pick(to[(to.find(picked()) + 1) % to.size()].key)


# ---- a new boat ----

func _take(what: Dictionary) -> void:
	(f.order_pick as Dictionary).merge(what, true)
	_box()


func _box() -> void:
	var old := card.over.get_node_or_null("NewBoat")
	if old != null:
		card.over.remove_child(old)
		old.queue_free()
	if str(f.dock_box) != "order":
		return
	var P: Dictionary = f.order_pick
	var O := DockFacts.order(f, card.tid, P)
	if int(P.town) < 0:
		f.dock_box = ""
		return
	var all := CardKit.over_box(card.over, "NewBoat", CardKit.say("order.title"), 420.0, func() -> void:
		f.dock_box = ""
		_box())
	CardKit.heading(all, CardKit.say("order.town"))
	var tw := CardKit.column(all, 6)
	for t in O.towns:
		var b := CardKit.choice_line(tw, "OrderTown_%d" % int(t.tid), t.name, int(t.tid) == int(P.town), _take.bind({"town": int(t.tid), "n": 1}), t.why == "")
		if t.why != "":
			CardKit.why(b, t.why)
	var kg := CardKit.row(all, 8)
	for k in O.kinds:
		CardKit.choice(kg, "OrderKind_" + str(k), str(k), CardKit.say("boats." + str(k)), str(k) == str(P.kind), _take.bind({"kind": str(k)}), true, Vector2(122, 92), 62).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var h := CardKit.row(all, 4)
	CardKit.label(h, CardKit.say("order.many"), 20, "700")
	CardKit.spacer(h)
	var less := CardKit.square(h, "OrderFewer", "minus", _take.bind({"n": int(P.n) - 1}), int(P.n) > 1, 40)
	if int(P.n) <= 1:
		CardKit.why(less, CardKit.say("why.one_boat"))
	var n := CardKit.label(h, str(int(P.n)), 23, "800")
	n.name = "OrderMany"
	n.custom_minimum_size.x = 44
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var more := CardKit.square(h, "OrderMore", "plus", _take.bind({"n": int(P.n) + 1}), int(P.n) < int(O.most), 40)
	if int(P.n) >= int(O.most):
		CardKit.why(more, CardKit.say("why.orders") % int(Boatyard.cfg.queue_most))
	CardKit.need_have(all, O.needs)
	var go := CardKit.bar(all, "OrderGo", DockFacts.in_days("order.go", int(O.days)) if O.why == "" else O.why, "go" if O.why == "" else "no", func() -> void:
		var town := int(P.town)
		for i in int(P.n):
			var why: String = f.order_boat(town, str(P.kind))
			if why != "":
				if f.game_ui:
					f.game_ui.toast(why)
				break
		f.dock_box = ""
		f.refresh(false)
		card._said_top()
		_look_up()
		var mine := rows.filter(func(r): return r.job == "build" and r.pic == str(P.kind))
		if town == card.tid and not mine.is_empty():
			pick(mine[-1].key)
		else:
			if town != card.tid and f.game_ui:
				f.game_ui.toast(CardKit.say("order.done") % str(Towns.book(town).name))
			fill())
	if O.why != "":
		CardKit.why(go, O.why)
	var p := all.get_parent() as Control
	p.reset_size()
	p.position = Vector2(580.0, float(CardKit.cfg.dock.height) - 20.0 - p.size.y)
