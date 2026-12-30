class_name SpringPick
extends Control
## UI6 (28 Dec 2026): a place for a new town is chosen in the world, after docs/mockups/new-cards/new-town-spring.png: the dock card steps aside, a small bar lists the islands with their free
## springs ("?" = nobody has been there), and over each spring stands a sign with what it needs. A click on a sign, or on the ground near the spring (tool "spring"), chooses it and the card comes
## back. Esc or the cross: back to the card as it was. It is there only while the tool is in hand (plot_field.set_tool frees it).

var f
var tid := 0
var dock
var spots: Array = []                   # FoundFleet.spots
var isle := ""                          # whose springs have their signs
var _asked := ""
var _bar: Control
var _signs := {}                        # number in spots -> Button
var _turn := 0                          # which of the island's springs the camera goes to next


static func begin(field, town: int, dock_) -> void:
	CardKit.ready()
	Voyages.ready()
	field.close_picker()
	field.set_tool("spring")
	var p := SpringPick.new()
	p.name = "SpringPick"
	p.f = field
	p.tid = town
	p.dock = dock_ if dock_ != null else field._dock_of(town)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.set_anchors_preset(Control.PRESET_FULL_RECT)
	field.spring_pick = p
	field.picker.get_parent().add_child(p)
	field.picker.get_parent().move_child(p, 0)                 # (under the bars and the cards)
	p._look()
	if not p.spots.is_empty():
		var P: Dictionary = field.fleet_plan
		var to = P.site if P.has("site") and int(P.town) == town else p._nearest(DockFacts.town_at(field, town)).at
		p.isle = field.isle_name_at(to)
		p.make()
		p.jump(to)
	else:
		p.make()


## Back to the card, with the place it had.
func back() -> void:
	f.open_new_town(tid, dock)


func _nearest(at: Vector2) -> Dictionary:
	var best := {}
	for s in spots:
		if best.is_empty() or (s.at as Vector2).distance_to(at) < (best.at as Vector2).distance_to(at):
			best = s
	return best


## The springs are asked for once, and again when something was built or an island was charted.
func _look() -> bool:
	var now := str([f.services.size(), Chart.version, f.plots.houses.size(), f.town_sites().keys().map(func(t): return f.site_wants_left(t))])
	if now == _asked:
		return false
	_asked = now
	spots = FoundFleet.spots(f, tid)
	return true


func jump(to: Vector2) -> void:
	if f.jump_to.is_valid():
		f.jump_to.call(to)
	if f.cam != null and float(f.cam.dist) < float(Voyages.cfg.fleet.view):   # (wide enough to see the coast round the spring)
		f.cam.dist = float(Voyages.cfg.fleet.view)


func make() -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()
	_signs = {}
	for i in spots.size():
		if str(spots[i].isle) == isle:
			_signs[i] = _sign(i)
	_make_bar()


# ---- the bar ----

func _make_bar() -> void:
	var p := PanelContainer.new()
	p.name = "SpringBar"
	p.add_theme_stylebox_override("panel", CardKit.box_style("glass"))
	add_child(p)
	_bar = p
	var v := CardKit.column(p, 0)
	var head := PanelContainer.new()
	head.custom_minimum_size = Vector2(560, 56)
	head.add_theme_stylebox_override("panel", CardKit._head_style())
	v.add_child(head)
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 20)
	m.add_theme_constant_override("margin_right", 16)
	head.add_child(m)
	var h := CardKit.row(m, 10)
	var t := CardKit.label(h, CardKit.say("found.pick").to_upper(), 22, "800")
	t.add_theme_font_override("font", CardKit.font("800", true))
	CardKit.spacer(h)
	CardKit.close_button(h, "CloseSprings", back)
	var r := CardKit.row(v, 8)
	r.alignment = BoxContainer.ALIGNMENT_CENTER
	r.custom_minimum_size.y = 50
	var n := {}                                                # island -> its free springs, in the order of the sea's file
	for S in Island.isles:
		var c := spots.filter(func(s): return str(s.isle) == str(S.name)).size()
		if c > 0:
			n[str(S.name)] = str(c)
		elif f.uncharted().has(str(S.name)):
			n[str(S.name)] = "?"
	if f.land != "island" and not spots.is_empty():
		n[""] = str(spots.size())
	for i in n:
		_isle_tab(r, i, n[i])
	if n.is_empty():
		CardKit.label(r, CardKit.say("found.none"), 20, "700", "bad")


func _isle_tab(r: Node, i: String, n: String) -> void:
	var lit := i == isle and n != "?"
	var b := CardKit.bare(r, "Isle_" + i, _go.bind(i, n), CardKit.box_style("glass"), CardKit.box_style("over"))
	b.custom_minimum_size.y = 48
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var h := CardKit.row(b, 8)
	h.set_anchors_preset(Control.PRESET_FULL_RECT)
	h.offset_left = 14
	var word := DockFacts.isle_words(i) if i != "" else str(Towns.book(tid).name)
	CardKit.label(h, word.left(1).to_upper() + word.substr(1), 20, "700", "gold" if lit else "ink")
	var plate := CardKit.box_style("well")
	plate.set_corner_radius_all(13)
	plate.content_margin_left = 9
	plate.content_margin_right = 9
	var l := CardKit.label(h, n, 17, "800", "gold" if lit else "ink")
	l.add_theme_stylebox_override("normal", plate)
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.custom_minimum_size.x = h.get_combined_minimum_size().x + 28
	if lit:
		var u := ColorRect.new()
		u.color = CardKit.col("gold")
		u.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		u.offset_top = -3
		u.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(u)


## An island of the bar: the camera goes to its next spring; one nobody has been to: the Boats page, where a boat is sent there.
func _go(i: String, n: String) -> void:
	if n == "?":
		f.dock_isle = i
		f.set_tool("select")
		f.dock_tab = "boats"
		f.open_dock_card(dock, tid)
		return
	_turn = _turn + 1 if i == isle else 0
	isle = i
	var mine := spots.filter(func(s): return str(s.isle) == i)
	make()
	jump(mine[_turn % mine.size()].at)


# ---- the signs ----

func _sign(i: int) -> Button:
	var s: Dictionary = spots[i]
	var b := CardKit.bare(self, "Spring_%d" % i, choose.bind(s), CardKit.box_style("glass", "gold", 2), CardKit.box_style("box", "gold", 3))
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var v := CardKit.column(b, 4)
	v.position = Vector2(16, 12)
	var h := CardKit.row(v, 12)
	CardKit.picture(h, "well", 52)
	var t := CardKit.column(h, 0)
	t.alignment = BoxContainer.ALIGNMENT_CENTER
	CardKit.label(t, str(s.name), 22, "800")
	CardKit.label(t, CardKit.say("found.sites") if int(s.site) >= 0 else (DockFacts.isle_words(str(s.isle)) if str(s.isle) != "" else ""), 17, "500", "wait" if int(s.site) >= 0 else "ink")
	var n := CardKit.row(v, 8)
	CardKit.label(n, CardKit.say("found.needs"), 18, "500", "quiet")
	for g in Founding.GOODS:
		if int(s.need[g]) > 0:
			CardKit.picture(n, g, 40)
			CardKit.label(n, str(int(s.need[g])), 22, "800").name = "Needs_" + g
	if str(s.isle) != "" and int(s.site) < 0:                  # O13: what grows on that island
		v.add_child(FertilityView.grows_row(Island.index_of(str(s.isle)), 26.0))
	if int(s.plots) > 0:
		CardKit.label(v, CardKit.say("found.plots") % int(s.plots), 17, "700", "wait")
	b.size = Vector2(maxf(280.0, v.get_combined_minimum_size().x + 32.0), v.get_combined_minimum_size().y + 24.0)
	return b


func choose(s: Dictionary) -> void:
	FoundFleet.choose(f, tid, s)
	back()


## A click on the ground: the spring that is near.
func near(at: Vector2) -> void:
	var s := _nearest(at)
	if not s.is_empty() and (s.at as Vector2).distance_to(at) <= float(Voyages.cfg.fleet.spring_near):
		choose(s)
	elif GameStart.anywhere():                                  # START1: wells anywhere: any good ground of an island somebody has been to
		var chk := Households.place_check(str(Towns.cfg.well), at, f.springs(), f.services)
		var one := FoundFleet.spot(f, tid, chk.at) if bool(chk.ok) else {}
		if one.is_empty():
			var why: String = str(chk.why) if not bool(chk.ok) else FoundFleet._may(f, tid, chk.at, true)
			if why != "" and f.game_ui != null:
				f.game_ui.toast(why)
		else:
			choose(one)


func _process(_delta: float) -> void:
	if f.cam == null or f.spring_pick != self:
		return
	if _bar != null:
		_bar.reset_size()
		_bar.position = Vector2((size.x - _bar.size.x) * 0.5, 72.0 if size.x > 0.0 else 0.0)
	if Engine.get_process_frames() % 30 == 0 and _look():
		make()
	var view := _by_eye()                                       # he looks at another island: its springs have the signs then
	if view != "" and view != isle and spots.any(func(s): return str(s.isle) == view):
		isle = view
		_turn = 0
		make()
	for i in _signs:
		var at := _top(i)
		var b: Button = _signs[i]
		b.visible = at != Vector2.INF
		if b.visible:
			b.position = (at - Vector2(b.size.x * 0.5, b.size.y + float(Voyages.cfg.fleet.sign_up))).round()
			var under := _bar.position.y + _bar.size.y + 8.0
			if b.position.y < under and at.y > under and absf(at.x - size.x * 0.5) < (_bar.size.x + b.size.x) * 0.5:   # (never behind the bar)
				b.position.y = under
	queue_redraw()


func _by_eye() -> String:
	var c = f.cam.get("target")
	return f.isle_name_at(Vector2(c.x, c.z)) if c is Vector3 else ""


func _on_ground(p: Vector2) -> Vector3:
	return Vector3(p.x, maxf(0.0, f.height(p.x, p.y)) + 0.3, p.y)


func _top(i: int) -> Vector2:
	var p := _on_ground(spots[i].at)
	return Vector2.INF if f.cam.is_position_behind(p) else f.cam.unproject_position(p)


## The ring on the ground round each spring, and the line up to its sign.
func _draw() -> void:
	var gold := CardKit.col("gold")
	for i in _signs:
		var m := _top(i)
		if m == Vector2.INF:
			continue
		var on: bool = (_signs[i] as Button).is_hovered()
		for ring in [[float(Voyages.cfg.fleet.ring), gold, 5.0 if on else 4.0], [float(Voyages.cfg.fleet.ring) * 0.4, CardKit.col("spring"), 0.0]]:
			var w := PackedVector2Array()
			for k in 41:
				var q: Vector3 = _on_ground((spots[i].at as Vector2) + Vector2.from_angle(TAU * k / 40.0) * float(ring[0]))
				if f.cam.is_position_behind(q):
					w = PackedVector2Array()
					break
				w.append(f.cam.unproject_position(q))
			if w.size() < 41:
				continue
			if ring[2] == 0.0:
				if not Geometry2D.triangulate_polygon(w.slice(0, 40)).is_empty():
					draw_colored_polygon(w.slice(0, 40), Color(ring[1], 0.85))
				draw_polyline(w, Color(1, 1, 1, 0.8), 2.0, true)
			else:
				draw_polyline(w, ring[1], ring[2], true)
		var b: Button = _signs[i]
		if b.position.y + b.size.y < m.y:
			draw_line(m, Vector2(m.x, b.position.y + b.size.y), gold, 3.0, true)
