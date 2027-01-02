class_name DockRoutes
extends RefCounted
## UI1 (28 Dec 2026): the Routes page of the dock card, after docs/mockups/new-cards/dock-routes.png: one row a route, the chart with the ways, and the picked route's
## buttons under it: boats, how often, pause, delete. "New route" opens a box over the chart. What it says: dock_facts.gd; what it does: Routes, end_route, route_more.

var card: DockCard
var f
var rows: Array = []                    # DockFacts.routes, as shown now
var _said := ""


func _init(c: DockCard) -> void:
	card = c
	f = c.f


func picked() -> Dictionary:
	for g in rows:
		if g.key == str(f.dock_pick):
			return g
	return {}


func fill() -> void:
	rows = DockFacts.routes(f, card.tid)
	if picked().is_empty():
		f.dock_pick = str(rows[0].key) if not rows.is_empty() else ""
	_said = _state()
	_list()
	_foot()
	_map()
	_box()


## Everything the page says, to see whether it has changed.
func _state() -> String:
	var bits := []
	for g in rows:
		bits.append([g.key, g.routes.size(), g.every, g.paused, g.stuck, g.load, g.hold, g.waiting, g.short, g.there, g.name, g.trips, g.brought, g.once, g.lent])
	return str([bits, DockFacts.no_new(f, card.tid), Chart.version, f.town_sites().keys(), DockFacts.no_boat(f, card.tid, str(picked().get("boat", "gozzo")))])


## Whether the page was made anew.
func look() -> bool:
	rows = DockFacts.routes(f, card.tid)
	if _state() != _said:
		fill()
		return true
	_boats()
	return false


# ---- the list ----

func when(g: Dictionary) -> String:
	if g.stuck != "":
		return g.stuck
	if g.paused:
		return CardKit.say("paused")
	if g.once:                                                 # TRADE2
		return CardKit.say("once")
	if g.lent:
		return CardKit.say("lent")
	return CardKit.say("land") if g.land else every(int(g.every))


static func every(n: int) -> String:
	return CardKit.say("every") if n == 1 else CardKit.say("every_n") % n


func _list() -> void:
	DockCard.clear(card.list)
	DockCard.clear(card.under_list)
	for g in rows:
		var lit: bool = g.key == str(f.dock_pick)
		var b := CardKit.bare(card.list, "Route_%d" % int(g.routes[0].id), func() -> void:
			f.dock_pick = g.key
			f.dock_box = ""
			fill(), CardKit.box_style("picked" if lit else ""), CardKit.box_style("picked" if lit else "over"))
		b.custom_minimum_size.y = 84
		var h := CardKit.row(b, 12)
		h.set_anchors_preset(Control.PRESET_FULL_RECT)
		h.offset_left = 8
		h.offset_right = -14
		var ink := "bad" if g.stuck != "" else ("off" if g.paused else "ink")
		CardKit.picture(h, g.good, 68, 0.5 if g.paused else 1.0)
		var v := CardKit.column(h, 0)
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var t := CardKit.label(v, g.name, 22, "800", ink)
		t.clip_text = true
		t.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		var wr := CardKit.row(v, 5)                                # TRADE2: a loop = it sails again and again; an arrow = once
		wr.name = "When"
		if not g.land:
			CardKit.picture(wr, CardKit.mark("once" if g.once or g.lent else "loop", "quiet", 17), 17)
		CardKit.label(wr, when(g), 18, "500", ink)
		var did := CardKit.row(v, 5)                               # IDLE1: its trips and what they brought, over the last four weeks
		did.name = "Did"
		CardKit.picture(did, CardKit.mark("trips", "quiet", 17), 17)
		CardKit.label(did, "%d    " % int(g.trips), 17, "700", "quiet")
		CardKit.picture(did, CardKit.mark("crate", "quiet", 17), 17)
		CardKit.label(did, str(int(g.brought)), 17, "700", "quiet")
		if g.stuck != "":
			CardKit.picture(h, "stuck", 34)
		var p := CardKit.picture(h, "carriers" if g.land else g.boat, 58, 0.5 if g.paused else 1.0)
		if g.routes.size() > 1:
			_times(p, g.routes.size())
		var n := CardKit.row(h, 0)
		n.custom_minimum_size.x = 86
		n.alignment = BoxContainer.ALIGNMENT_END
		CardKit.label(n, str(int(g.load)), 25, "800", ink)
		if int(g.hold) >= 0:
			CardKit.label(n, " / %d" % int(g.hold), 18, "500", ink)
		CardKit.hover(b, func(box: VBoxContainer): details(g, box), 300.0)
	if rows.is_empty():
		CardKit.label(card.list, CardKit.say("none"), 20, "500", "quiet")
	var no := DockFacts.no_new(f, card.tid)
	var nb := CardKit.bar(card.under_list, "RouteNew", CardKit.say("new_route"), "gold" if no == "" else "no", func() -> void:
		f.dock_box = "" if str(f.dock_box) == "new" else "new"
		f.route_pick["once"] = false                             # (TRADE2: a new route sails again and again, unless the player picks once)
		_box(), 56)
	if no != "":
		CardKit.why(nb, no)


## "×3" at the foot of a picture.
static func _times(p: Control, n: int) -> void:
	var l := CardKit.label(p, "×%d" % n, 20, "800", "gold")
	l.add_theme_color_override("font_outline_color", CardKit.col("glass"))
	l.add_theme_constant_override("outline_size", 6)
	l.position = Vector2(p.custom_minimum_size.x - 22.0, p.custom_minimum_size.y - 26.0)


## What more there is to know of a route, on pointing at it. Lines with nothing to say are left out.
func details(g: Dictionary, box: VBoxContainer) -> void:
	var W := "row."
	if g.from_store != "":
		CardKit.fact(box, "", CardKit.say(W + "from"), f.store_name(card.tid, g.from_store, "").capitalize())
	if g.to_store != "":
		CardKit.fact(box, "", CardKit.say(W + "into"), f.store_name(int(g.to), g.to_store, "").capitalize())
	if int(g.aboard) > 0:
		CardKit.fact(box, g.good, CardKit.say(W + "aboard"), str(int(g.aboard)))
		if g.there != "":
			CardKit.fact(box, g.boat, CardKit.say(W + "there"), g.there)
	elif int(g.last) > 0:
		CardKit.fact(box, g.good, CardKit.say(W + "last"), str(int(g.last)))
	if int(g.hold) >= 0:
		CardKit.fact(box, g.boat, CardKit.say(W + "hold"), str(int(g.hold)))
	CardKit.fact(box, "", CardKit.say(W + "weeks") % int(Routes.cfg.log_days), CardKit.say(W + "did") % [int(g.trips), int(g.brought)])   # IDLE1
	if int(g.waiting) > 0:
		CardKit.fact(box, "berths", CardKit.say(W + "waiting"), str(int(g.waiting)))
	if int(g.short) > 0:                                      # C3
		var beach: bool = not g.land and Haul.on and int(g.last) >= int(Haul.cfg.beach_most) and not f.docks_by_town().has(int(g.to))   # N37
		CardKit.fact(box, "stuck", CardKit.say(W + "stayed"), str(int(g.short)), "bad")
		CardKit.label(box, CardKit.say(W + "beach_most") % int(Haul.cfg.beach_most) if beach else CardKit.say(W + "no_carrier"), 18, "500", "bad")
	if g.land:
		var T := CarryNow.town(card.tid)
		var road := CarryNow.on_road(T, "#r%d" % int(g.routes[0].id))   # O11 step 8: who is on the road with it at this moment
		for k in ["cart", "mule", "porter", "own"]:
			if road.has(k):
				CardKit.fact(box, "porter" if k == "own" else k, CardKit.say(W + "road"), str(int(road[k][1])))
		var lie := CarryNow.want(card.tid, "", BoatsLive.places_of_route(T, int(g.routes[0].id)))
		if int(lie.n) > 0:
			var l := CardKit.label(box, str(RealCarry.cfg.waits.words[lie.why]) % int(lie.n), 18, "500", "wait")
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	elif not g.paused:
		CardKit.fact(box, "coin", CardKit.say(W + "costs"), str(int(g.costs)))


# ---- under the chart ----

func _foot() -> void:
	DockCard.clear(card.foot)
	var g := picked()
	if g.is_empty():
		return
	CardKit.picture(card.foot, g.good, 66)
	var v := CardKit.column(card.foot, 0)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.custom_minimum_size.x = 226
	CardKit.label(v, str(Routes.cfg.goods[g.good].name).trim_suffix(" (placeholder)").capitalize(), 22, "800")
	var sub := CardKit.label(v, CardKit.say("to") % g.name if g.to_store == "" else CardKit.say("to_store") % [g.name, f.store_name(int(g.to), g.to_store, "")], 18)
	sub.clip_text = true
	sub.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	if g.land:
		var C := DockFacts.compare(f, card.tid, {"to": g.to, "good": g.good, "boat": g.boat, "from_store": g.from_store, "to_store": g.to_store, "every": g.every}, "land")
		for x in C.parts if bool(C.can) else [{"who": "carriers"}]:   # UI5: who carries it: a cart as far as the road goes, then a mule
			CardKit.picture(card.foot, str(x.who), 58)
		CardKit.label(card.foot, CardKit.say("land"), 20, "700")
	elif g.once:                                               # TRADE2: one trip: no more boats, no how often
		CardKit.picture(card.foot, CardKit.mark("once", "ink", 30), 30)
		CardKit.picture(card.foot, g.boat, 58)
		CardKit.label(card.foot, CardKit.say("once"), 20, "700").name = "RouteOnceSays"
	else:
		var h := CardKit.row(card.foot, 6)
		var n: int = g.routes.size()
		var less := CardKit.square(h, "RouteFewer", "minus", func() -> void:
			f.end_route(g.routes[-1])                              # (N34: what its boat has aboard comes back)
			f.track_view.look_now()
			_changed(), n > 1)
		_says(less, "fewer", "why.one" if n <= 1 else "")
		CardKit.picture(h, g.boat, 58)
		CardKit.label(h, str(n), 25, "800").name = "RouteBoats"
		var no := DockFacts.no_boat(f, card.tid, g.boat)
		var more := CardKit.square(h, "RouteMore", "plus", func() -> void:
			var why: String = f.route_more(g.routes[0])
			if why != "" and f.game_ui:
				f.game_ui.toast(why)
			f.track_view.look_now()
			_changed(), no == "")
		if no != "":
			CardKit.why(more, no)
		else:
			CardKit.tip(more, CardKit.say("more"))
		var gap := Control.new()
		gap.custom_minimum_size.x = 2
		card.foot.add_child(gap)
		var e := CardKit.row(card.foot, 6)
		CardKit.picture(e, CardKit.mark("loop", "ink", 26), 26)    # TRADE2: it sails again and again
		var fewest := int(Routes.cfg.boats[g.boat].days)
		var most := int(Routes.cfg.every_most)
		var step := func(by: int) -> void:
			for r in g.routes:
				Routes.change_every(r, by)
			_changed()
		var often := CardKit.square(e, "RouteEveryLess", "minus", step.bind(-1), int(g.every) > fewest)
		if int(g.every) > fewest:
			CardKit.tip(often, CardKit.say("often"))
		else:
			CardKit.why(often, CardKit.say("why.daily") if fewest <= 1 else CardKit.say("why.trip") % fewest)
		var w := CardKit.label(e, every(int(g.every)), 19, "700")
		w.name = "RouteEverySays"
		w.custom_minimum_size.x = 104
		w.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var seldom := CardKit.square(e, "RouteEveryMore", "plus", step.bind(1), int(g.every) < most)
		if int(g.every) < most:
			CardKit.tip(seldom, CardKit.say("seldom"))
		else:
			CardKit.why(seldom, CardKit.say("why.most") % most)
	CardKit.spacer(card.foot)
	var ends := CardKit.row(card.foot, 8)
	if not g.land and not g.once:                              # TRADE2: send this boat once: the box for it, with this route's load
		CardKit.tip(CardKit.square(ends, "RouteOnce", "once", func() -> void:
			(f.route_pick as Dictionary).merge({"to": int(g.to), "good": str(g.good), "boat": str(g.boat), "land": false, "once": true, "from_store": str(g.from_store), "to_store": str(g.to_store), "from_route": str(g.key)}, true)
			f.dock_box = "new"
			_box(), DockFacts.no_new(f, card.tid, true) == "", 48), CardKit.say("send_once"))
	CardKit.tip(CardKit.square(ends, "RoutePause", "play" if g.paused else "pause", func() -> void:
		for r in g.routes:
			Routes.pause(r, not g.paused)
		f.live_replan(card.tid)
		_changed(), true, 48), CardKit.say("go_on" if g.paused else "pause"))
	CardKit.tip(CardKit.square(ends, "RouteDelete", "bin", func() -> void:
		for r in (g.routes as Array).duplicate():
			f.end_route(r)
		f.track_view.look_now()                                  # K3: its line goes at once
		_changed(), true, 48, "bad"), CardKit.say("remove"))


static func _says(b: Control, tip: String, why: String) -> void:
	if why != "":
		CardKit.why(b, CardKit.say(why))
	else:
		CardKit.tip(b, CardKit.say(tip))


func _changed() -> void:
	card._said_top()
	fill()


# ---- the chart ----

func _map() -> void:
	var c := card.chart
	c.towns = card.towns()
	card.set_sea(c.towns)
	c.lines = []
	for g in rows:
		var way := PackedVector2Array()
		if g.land:
			way = f.track_way(f.haul_spot(card.tid), f.haul_spot(int(g.to)))
		else:
			way = f._route_course(g.routes[0])
		if way.size() < 2:
			way = PackedVector2Array([DockFacts.town_at(f, card.tid), DockFacts.town_at(f, int(g.to))])
		c.lines.append({"id": g.key, "way": way, "lit": g.key == str(f.dock_pick)})
	if not c.town_picked.is_connected(_town):
		c.town_picked.connect(_town)
	_boats()
	c.show_these()


## The picked route's boats, where they are now.
func _boats() -> void:
	var out := []
	var g := picked()
	if not g.is_empty() and not g.land:
		for r in g.routes:
			var N: Dictionary = f.route_now(r)
			if N.has("at"):
				var b := {"id": "r%d" % int(r.id), "at": N.at, "pic": g.boat, "text": "", "lit": false, "dim": g.paused}
				if str(N.get("st", "")) in ["moored", "fishing"]:     # UI5: in harbour, here or there: beside the town's ring, not on it
					var ring := DockFacts.town_at(f, card.tid if N.st == "moored" else int(g.to))
					if card.chart.to_px(ring).distance_to(card.chart.to_px(N.at)) < float(CardKit.cfg.chart.near):
						b["beside"] = ring
				out.append(b)
	if str(out) != str(card.chart.boats):
		card.chart.boats = out
		card.chart.queue_redraw()


## A town clicked on the chart: the box for a new route takes it; else its route is picked.
func _town(id: int) -> void:
	if str(f.dock_box) == "new":
		if DockFacts.others(f, card.tid).has(id):
			_take({"to": id, "to_store": ""})
		return
	var mine := rows.filter(func(g): return int(g.to) == id)
	if mine.is_empty():
		return
	var at := -1
	for i in mine.size():
		if mine[i].key == str(f.dock_pick):
			at = i
	f.dock_pick = mine[(at + 1) % mine.size()].key
	fill()


# ---- a new route ----

func _take(what: Dictionary) -> void:
	(f.route_pick as Dictionary).merge(what, true)
	_box()


func _box() -> void:
	var old := card.over.get_node_or_null("NewRoute")
	if old != null:
		card.over.remove_child(old)
		old.queue_free()
	if str(f.dock_box) != "new":
		return
	var P: Dictionary = f.route_pick
	var once := bool(P.get("once", false))                     # TRADE2
	if DockFacts.no_new(f, card.tid, once) != "":
		f.dock_box = ""
		return
	var O := DockFacts.offer(f, card.tid, P)
	var M := "make."
	var all := CardKit.over_box(card.over, "NewRoute", CardKit.say("send_once" if once else "new_route"), 800.0, func() -> void:
		f.dock_box = ""
		_box())
	var cols := CardKit.row(all, 26)
	var left := CardKit.column(cols, 8)
	left.custom_minimum_size.x = 420
	var right := CardKit.column(cols, 8)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# to which town
	CardKit.heading(left, CardKit.say(M + "to"))
	var tw := GridContainer.new()
	tw.columns = 1 if (O.others as Array).size() <= 2 else 2
	tw.add_theme_constant_override("h_separation", 6)
	tw.add_theme_constant_override("v_separation", 6)
	left.add_child(tw)
	for t in O.others:
		var nm: String = str(O.names.get(int(t), "?"))
		var b := CardKit.choice_line(tw, "RouteTo_%d" % int(t), nm, int(t) == int(P.to), _take.bind({"to": int(t), "to_store": ""}), true, 42)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if not (O.wants as Dictionary).is_empty():                 # N37: a town being built: what it still waits for
		var w := CardKit.row(left, 8)
		w.name = "RouteSite"
		CardKit.label(w, CardKit.say(M + "wants"), 18, "500", "quiet")
		for g in O.wants:
			CardKit.picture(w, str(g), 32)
			CardKit.label(w, str(int(O.wants[g])), 20, "800")
	if not (O.lacks as Array).is_empty():                      # IDLE1: what the other town is short of: a click takes it
		var w := CardKit.row(left, 6)
		w.name = "RouteLacks"
		CardKit.label(w, CardKit.say(M + "lacks"), 18, "500", "quiet")
		for e in (O.lacks as Array).slice(0, 6):
			var can: bool = O.goods.any(func(x): return x[0] == e[0] and str(x[1]) == "")
			var b := CardKit.round_pic(w, "Lack_" + str(e[0]), str(e[0]), "met" if str(e[0]) == str(P.good) else "low", (_take.bind({"good": str(e[0])}) if can else Callable()))
			CardKit.hover(b, func(box: VBoxContainer):
				CardKit.label(box, str(Routes.cfg.goods[e[0]].name).trim_suffix(" (placeholder)").capitalize(), 20, "800")
				if int(e[1]) > 0:
					CardKit.fact(box, "home", CardKit.say(M + "without"), str(int(e[1])))
				if int(e[2]) > 0:
					CardKit.fact(box, "porter", CardKit.say(M + "idle"), str(int(e[2])))
				if int(e[1]) + int(e[2]) == 0:
					CardKit.label(box, CardKit.say(M + "homes"), 18, "500", "quiet"))
	# what
	CardKit.heading(left, CardKit.say(M + "what"))
	var gg := GridContainer.new()
	gg.columns = 7
	gg.add_theme_constant_override("h_separation", 5)
	gg.add_theme_constant_override("v_separation", 5)
	left.add_child(gg)
	for e in O.goods:
		var g := str(e[0])
		var b := CardKit.choice(gg, "RouteGood_" + g, g, "", g == str(P.good), _take.bind({"good": g}), str(e[1]) == "", Vector2(55, 50), 44)
		var here := DockFacts.here_now(f, card.tid, g)            # IDLE1: how much of it lies here
		if here >= 0:
			var l := CardKit.label(b, TownBar.short(here), 15, "800", "ink" if here > 0 else "off")
			l.name = "Here"
			l.add_theme_color_override("font_outline_color", CardKit.col("glass"))
			l.add_theme_constant_override("outline_size", 6)
			l.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 2)
			l.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		if str(e[1]) != "":
			CardKit.why(b, str(e[1]))
		else:
			CardKit.hover(b, func(box: VBoxContainer):
				CardKit.label(box, str(Routes.cfg.goods[g].name).trim_suffix(" (placeholder)").capitalize(), 20, "800")
				var n := DockFacts.here_now(f, card.tid, g)
				if n >= 0:
					CardKit.fact(box, "", CardKit.say(M + "has"), str(n)))
	# TRADE2: again and again, or once
	var th := CardKit.row(right, 8)
	th.name = "RouteTrip"
	CardKit.label(th, CardKit.say(M + "trip"), 20, "700")
	CardKit.spacer(th)
	CardKit.tip(_toggle(th, "RouteRegular", "loop", not once, _take.bind({"once": false})), CardKit.say("regular_tip"))
	CardKit.tip(_toggle(th, "RouteOnceOnly", "once", once, _take.bind({"once": true, "land": false})), CardKit.say("once_tip"))
	# by which boat, or by land
	CardKit.heading(right, CardKit.say(M + "by"))
	var bg := GridContainer.new()
	bg.columns = 2 if bool(O.land.can) else 3
	bg.add_theme_constant_override("h_separation", 8)
	bg.add_theme_constant_override("v_separation", 8)
	right.add_child(bg)
	var wide := 154.0 if bool(O.land.can) else 100.0
	for e in O.boats:
		var k := str(e[0])
		var b := CardKit.choice(bg, "RouteBoat_" + k, k, CardKit.say("boats." + k), k == str(P.boat) and not bool(P.land), _take.bind({"boat": k, "land": false}), str(e[1]) == "", Vector2(wide, 84), 54)
		if str(e[1]) != "":
			CardKit.why(b, str(e[1]))
		elif k != str(P.boat) or bool(P.land):                    # (what the picked one does stands below)
			CardKit.hover(b, _compares.bind(k), 240.0)
	if bool(O.land.can):                                      # C3: no boat, no coin, but only what the carriers can take
		var b := CardKit.choice(bg, "RouteByLand", "carriers", CardKit.say("boats.land"), bool(P.land), _take.bind({"land": true}), str(O.land.why) == "", Vector2(wide, 84), 54)
		if str(O.land.why) != "":
			CardKit.why(b, str(O.land.why))
		elif not bool(P.land):
			CardKit.hover(b, _compares.bind("land"), 240.0)
	if not bool(P.land) and not once:
		var h := CardKit.row(right, 6)
		CardKit.label(h, CardKit.say(M + "sails"), 20, "700")
		CardKit.spacer(h)
		CardKit.square(h, "NewEveryLess", "minus", _take.bind({"every": int(P.every) - 1}), int(P.every) > int(O.days), 40)
		var l := CardKit.label(h, every(int(P.every)), 19, "700")
		l.custom_minimum_size.x = 104
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		CardKit.square(h, "NewEveryMore", "plus", _take.bind({"every": int(P.every) + 1}), int(P.every) < int(Routes.cfg.every_most), 40)
	for e in [["from", "from_store", O.from], ["into", "to_store", O.into]]:   # which store house, where there is a choice
		if (e[2] as Array).size() < 2:
			continue
		var at := 0
		for i in (e[2] as Array).size():
			if str(e[2][i][0]) == str(P[e[1]]):
				at = i
		var h := CardKit.row(right, 6)
		CardKit.label(h, CardKit.say(M + str(e[0])), 20, "700")
		CardKit.spacer(h)
		var turn := func(by: int) -> void: _take({e[1]: str(e[2][posmod(at + by, e[2].size())][0])})
		CardKit.square(h, "Route%sBack" % str(e[0]).capitalize(), "left", turn.bind(-1), true, 36)
		var l := CardKit.label(h, _first_big(str(e[2][at][1])), 18, "700")
		l.custom_minimum_size.x = 116
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		CardKit.square(h, "Route%sNext" % str(e[0]).capitalize(), "right", turn.bind(1), true, 36)
	var facts := CardKit.column(right, 0)
	facts.name = "RouteFacts"
	_compares(facts, "land" if bool(P.land) else str(P.boat))
	if once and f.boat_free_why(card.tid, str(P.boat)) != "" and O.why == "":   # TRADE2: no boat of that kind is free: one of a regular route goes, and that route waits
		var lr := Routes.lendable(card.tid, str(P.boat), str(P.get("from_route", "")))
		if not lr.is_empty():
			var bw := CardKit.row(right, 6)
			bw.name = "RouteBorrow"
			CardKit.picture(bw, CardKit.mark("loop", "quiet", 20), 20)
			CardKit.label(bw, CardKit.say(M + "borrow"), 18, "500", "quiet")
			CardKit.label(bw, str(f.town_names().get(int(lr.to), "?")), 18, "700", "quiet")
	var go := CardKit.bar(all, "RouteAdd", CardKit.say(M + ("go_once" if once else "go")) if O.why == "" else str(O.why), "go" if O.why == "" else "no", func() -> void:
		var got: Dictionary = f.send_once(card.tid, P, O.opts, str(P.get("from_route", ""))) if once else Routes.add(card.tid, int(P.to), str(P.good), str(P.boat), f.docks_by_town(), O.opts)
		if str(got.why) != "":
			if f.game_ui:
				f.game_ui.toast(str(got.why))
			return
		f.dock_box = ""
		f.dock_pick = Routes.key_of(got.route)
		f.track_view.look_now()                                  # K3
		_changed())
	go.set_meta(&"why", str(O.whole))
	var p := all.get_parent() as Control
	p.reset_size()
	p.position = Vector2(580.0, float(CardKit.cfg.dock.height) - 20.0 - p.size.y)


## TRADE2: a small square to choose with a mark on it, lit when it is the one.
static func _toggle(parent: Node, name: String, sign: String, lit: bool, action: Callable) -> Button:
	var b := CardKit.bare(parent, name, action, CardKit.box_style("gold_wash" if lit else "well", "gold" if lit else "edge", 2), CardKit.box_style("over", "gold", 2))
	b.custom_minimum_size = Vector2(44, 44)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var t := CardKit.picture(b, CardKit.mark(sign, "ink", 24), 24)
	t.position = Vector2(10, 10)
	return b


static func _first_big(t: String) -> String:
	return t.left(1).to_upper() + t.substr(1)


## The same load by this boat, or by land: what it takes, when it is there, what it costs.
func _compares(box: VBoxContainer, kind: String) -> void:
	var C := DockFacts.compare(f, card.tid, f.route_pick, kind)
	var W := "row."
	if kind == "land":
		if not bool(C.can):
			return
		CardKit.fact(box, str(f.route_pick.good), CardKit.say(W + "hold"), str(int(C.units)))
		for x in C.parts:                                       # UI5: one line for each carrier (a cart as far as the road goes, then a mule)
			CardKit.fact(box, str(x.who), CardKit.say(W + "trips"), str(int(x.trips)))
		CardKit.fact(box, "", CardKit.say(W + "time"), Haul._time(float(C.hours)))
		CardKit.fact(box, "coin", CardKit.say(W + "costs"), "0")
		return
	CardKit.fact(box, str(f.route_pick.good), CardKit.say(W + "hold"), str(int(C.units)))
	CardKit.fact(box, kind, CardKit.say(W + "there"), str(C.there))
	CardKit.fact(box, "coin", CardKit.say(W + "costs"), str(int(C.costs)))
	if int(C.beach) > 0:
		CardKit.fact(box, "porter", CardKit.say(W + "beach"), str(int(C.beach))).name = "BeachDay"
