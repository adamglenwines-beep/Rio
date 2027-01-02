class_name StoreCard
extends Control
## UI4 (28 Dec 2026): the store house's card, after docs/mockups/new-cards/store-house.png and store-house-warnings.png; the dockhouse, a store too, has the same. What it says: StoreFacts; what a click does: StoreRules
## (ranges, not allowed), Choices (Supplied by, Deliver to), Carrying (who works only here), field.raise_store. It lives in the field's pop-up (picker), is made when it opens and gone when it closes. The box beside it
## (one good, one route, the workers, the warnings) is `side`; what it draws in the town is store_arcs.gd.

var f
var s: Dictionary
var D := {}                             # StoreFacts.of, as shown now
var open_ := {}                         # what the box beside the card shows: {"what": "good" / "warn" / "route" / "crew", ...}
var arcs: StoreArcs
var side: PanelContainer
var _tiles := {}
var _order := []
var _parts := {}                        # the parts that are made anew when what they say changes: name -> [box, what it said]
var _bar: Control
var _side_said := ""
var _here: Label
var _next := 0.0
var _point := {}                        # the round picture the mouse is on: its route is drawn
var _mouse := Vector2(-1, -1)
var _slots := {"from": [], "to": []}    # IDLE1: the places in the order in which they stand on the card, and
var _rounds := {"from": [], "to": []}   # the round pictures in theirs ("" = one that is gone): nothing changes its place under the mouse while he chooses
var _chose := false                     # he has picked something, or taken it off, on this card


static func open(field, parent: Control, sv: Dictionary) -> StoreCard:
	CardKit.ready()
	var c := StoreCard.new()
	c.name = "StoreCard"
	c.f = field
	c.s = sv
	c.open_ = field.store_side
	c.set_meta(&"hover_host", true)
	parent.add_child(c)
	c._build()
	return c


func _exit_tree() -> void:
	if arcs != null:
		arcs.queue_free()
		arcs = null


func C() -> Dictionary:
	return CardKit.cfg.store


func _build() -> void:
	var wide := float(C().width)
	_ask()
	arcs = StoreArcs.new(f, s.at)
	f.add_child(arcs)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", CardKit.box_style("glass", "", 0, 0))
	p.custom_minimum_size.x = wide
	add_child(p)
	var v := CardKit.column(p, 0)
	_head(v)
	var pic := Control.new()                                   # the picture with the space on it
	pic.custom_minimum_size = Vector2(wide, float(C().picture))
	v.add_child(pic)
	pic.draw.connect(func() -> void:
		pic.draw_rect(Rect2(Vector2.ZERO, pic.size), CardKit.col("veil"))
		var t := CardKit.pic(StoreFacts.pic_of(str(s.kind), "store_house"))
		pic.draw_texture_rect(t, Rect2(pic.size.x * 0.5 - 52.0, -8.0, 104.0, 104.0), false))
	var bin := CardKit.square(pic, "DeleteThis", "bin", func() -> void: f.ask_remove(s.at, s, f.close_picker), true, 34, "quiet")
	bin.position = Vector2(wide - 46.0, 8.0)
	CardKit.tip(bin, CardKit.say("store.delete"))
	_bar = Control.new()
	_bar.name = "Space"
	_bar.position = Vector2(18.0, float(C().picture) - 38.0)
	_bar.size = Vector2(wide - 36.0, 30.0)
	pic.add_child(_bar)
	_bar.draw.connect(_draw_space)
	if int(D.get("yard", 0)) > 0:                                # DEMO-STORE: how the space is shared
		_bar.mouse_filter = Control.MOUSE_FILTER_STOP
		CardKit.tip(_bar, "%s %d  ·  %s %d" % [CardKit.say("store.inside"), int(D.inside), CardKit.say("store.outside"), int(D.yard)])
	var m := MarginContainer.new()
	for k in ["left", "right"]:
		m.add_theme_constant_override("margin_" + k, 18)
	m.add_theme_constant_override("margin_top", 8)
	m.add_theme_constant_override("margin_bottom", 14)
	v.add_child(m)
	var b := CardKit.column(m, 6)
	var band := CardKit.band(b, CardKit.say("store.goods"))
	var gh := Control.new()
	gh.mouse_filter = Control.MOUSE_FILTER_IGNORE
	band.add_child(gh)
	for yes in [true, false]:
		var q := CardKit.square(gh, "AllowAll" if yes else "AllowNone", "tick" if yes else "cross", func() -> void:
			for g in D.goods:
				StoreRules.allow(book(), D.name, g.good, yes)
			changed(), true, 28)
		q.position = Vector2(wide - 46.0 - (66.0 if yes else 32.0), 1.0)
		q.size = Vector2(28, 28)
		CardKit.tip(q, CardKit.say("store.all" if yes else "store.none"))
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.custom_minimum_size.y = float(C().rows) * 84.0
	b.add_child(sc)
	var grid := GridContainer.new()
	grid.name = "Goods"
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	sc.add_child(grid)
	var known: Array = D.goods.filter(func(g): return g.known or g.set)
	for g in known + D.goods.filter(func(o): return not known.has(o)):
		_order.append(g.good)
		_tile(grid, g.good)
	CardKit.band(b, CardKit.say("store.routes"))
	for k in ["from", "to"]:
		_part(b, "Routes_" + k, 50.0)
	CardKit.band(b, CardKit.say("store.workers"))
	_part(b, "Crew", 54.0)
	_part(b, "Up", 0.0)
	side = PanelContainer.new()
	side.name = "Side"
	side.top_level = true
	side.set_meta(&"hover_host", true)
	side.add_theme_stylebox_override("panel", CardKit.box_style("glass", "", 0, 16))
	add_child(side)
	_show()


func book() -> Dictionary:
	return Towns.book(int(s.get("town", 0)))


func _part(parent: Control, nm: String, high: float) -> void:
	var c := VBoxContainer.new()
	c.name = nm
	c.custom_minimum_size.y = high
	parent.add_child(c)
	_parts[nm] = [c, "?"]


func _head(v: Control) -> void:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", CardKit._head_style())
	p.custom_minimum_size.y = 62
	v.add_child(p)
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 16)
	m.add_theme_constant_override("margin_right", 6)
	p.add_child(m)
	var h := CardKit.row(m, 6)
	var t := CardKit.column(h, -4)
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var r := CardKit.row(t, 10)
	var l := CardKit.heading(r, StoreFacts.kind_name(str(s.kind)))
	l.add_theme_color_override("font_color", CardKit.col("ink"))
	l.add_theme_font_size_override("font_size", 22)
	CardKit.label(r, str(book().name), 18, "italic", "tab")
	var lv := CardKit.label(t, "", 17, "700", "gold")
	lv.name = "Level"
	_parts["Level"] = [lv, "?"]
	CardKit.spacer(h)
	var w := CardKit.bare(h, "Warnings", func() -> void: beside({"what": "warn"}), StyleBoxEmpty.new())
	w.custom_minimum_size = Vector2(38, 38)
	w.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	w.draw.connect(func() -> void:
		w.draw_circle(w.size * 0.5, 18.0, CardKit.col("bad"))
		w.draw_string(CardKit.font("800"), Vector2(0, 28), "!", HORIZONTAL_ALIGNMENT_CENTER, w.size.x, 26, CardKit.col("foot")))
	_parts["Warn"] = [w, "?"]
	CardKit.close_button(h, "CloseCard", f.close_picker)


func _draw_space() -> void:
	var r := Rect2(Vector2.ZERO, _bar.size)
	_bar.draw_rect(r, CardKit.col("glass"))
	_bar.draw_rect(Rect2(0, 0, r.size.x * minf(1.0, float(D.used) / float(D.most)), r.size.y), CardKit.col("no_ring" if int(D.used) >= int(D.most) else "store_bar"))
	_bar.draw_rect(r, CardKit.col("gold"), false, 2.0)
	var t := "%d / %d" % [int(D.used), int(D.most)]
	_bar.draw_string_outline(CardKit.font("800"), Vector2(0, 22), t, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 20, 6, Color(0, 0, 0, 0.7))
	_bar.draw_string(CardKit.font("800"), Vector2(0, 22), t, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 20, CardKit.col("ink"))


func good_(g: String) -> Dictionary:
	for o in D.goods:
		if o.good == g:
			return o
	return {}


# ---- the goods ----

func _tile(grid: Control, g: String) -> void:
	var b := CardKit.bare(grid, "Good_" + g, func() -> void: beside({"what": "good", "good": g}), StyleBoxEmpty.new())
	b.custom_minimum_size = Vector2(85, 78)
	_tiles[g] = b
	CardKit.tip(b, StoreFacts.good_name(g) + ("\n" + CardKit.say("store.roof") if good_(g).get("roof", false) else ""))
	b.draw.connect(func() -> void:
		var o := good_(g)
		if o.is_empty():
			return
		var lit: bool = str(open_.get("good", "")) == g
		var r := Rect2(Vector2.ZERO, b.size)
		b.draw_rect(r, CardKit.col("well"))
		if lit or b.is_hovered():
			b.draw_rect(r, CardKit.col("picked"))
		b.draw_rect(r.grow(-1), CardKit.col("gold" if lit else "edge_dim"), false, 2.0)
		var t := CardKit.pic(g)
		if t != null:
			b.draw_texture_rect(t, Rect2(4, 3, 52, 52), false, Color(1, 1, 1, 0.35 if not o.yes else 1.0 if o.known else 0.55))
		var low: bool = o.yes and int(o.n) < int(o.low) and (o.made or o.used or o.set)
		if o.yes or int(o.n) > 0:
			var w := CardKit.font("800").get_string_size(str(int(o.n)), HORIZONTAL_ALIGNMENT_LEFT, -1, 21).x
			var at := Vector2(b.size.x - 6.0 - w, 44.0)
			b.draw_string_outline(CardKit.font("800"), at, str(int(o.n)), HORIZONTAL_ALIGNMENT_LEFT, -1, 21, 6, Color(0, 0, 0, 0.8))
			b.draw_string(CardKit.font("800"), at, str(int(o.n)), HORIZONTAL_ALIGNMENT_LEFT, -1, 21, CardKit.col("bad" if low else "ink"))
		if o.get("roof", false):                                 # DEMO-STORE: no roof here: a little store house in its corner, greyed
			var rt := CardKit.pic("store_house")
			if rt != null:
				b.draw_texture_rect(rt, Rect2(b.size.x - 40.0, 4, 36, 36), false, Color(1, 1, 1, 0.9))
			b.draw_line(Vector2(b.size.x - 40.0, 40), Vector2(b.size.x - 4.0, 4), CardKit.col("bad"), 3.0, true)
			return
		if not o.yes:
			var c := Vector2(30, 29)
			b.draw_arc(c, 15.0, 0, TAU, 40, CardKit.col("bad"), 3.5, true)
			b.draw_line(c + Vector2(-10.5, -10.5), c + Vector2(10.5, 10.5), CardKit.col("bad"), 3.5, true)
			return
		var top := maxf(maxf(float(o.high) * 1.3, float(o.n)), 1.0)
		var bar := Rect2(6, b.size.y - 14.0, b.size.x - 12.0, 6)
		b.draw_rect(bar, CardKit.col("edge_dim"))
		b.draw_rect(Rect2(bar.position.x + bar.size.x * float(o.low) / top, bar.position.y, bar.size.x * float(int(o.high) - int(o.low)) / top, 6), CardKit.col("range"))
		b.draw_rect(Rect2(bar.position.x + (bar.size.x - 4.0) * float(o.n) / top, bar.position.y - 4.0, 4, 14), CardKit.col("bad" if low else "ink")))


# ---- what changes ----

## Something was set: the rules hear of it at once.
func changed() -> void:
	f.live_replan(int(D.tid))
	_look()


func beside(what: Dictionary) -> void:
	open_ = {} if str(what) == str(open_) else what
	f.store_side = open_
	_side_said = ""
	_look()


func _process(delta: float) -> void:
	_next -= delta
	if _next > 0.0 or not is_visible_in_tree() or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		return
	_next = float(C().look_s)
	if not f.services.any(func(o): return is_same(o, s)):
		f.close_picker()
		return
	_look()


func _input(e: InputEvent) -> void:
	if e is InputEventMouseMotion:
		_mouse = e.position


## What there is to say now. IDLE1: each place keeps its row: one that is supplied no longer since he picked another stays there ("gone"), with a + to take it as well.
func _ask() -> void:
	D = StoreFacts.of(f, s)
	for k in ["from", "to"]:
		var now := {}
		for p in D[k]:
			now[p.name] = p
		var L := []
		for p in _slots[k]:
			if now.has(p.name):
				L.append(now[p.name])
				now.erase(p.name)
			elif _chose:
				L.append((p as Dictionary).merged({"picked": false, "stop": false, "why": "", "gone": true}, true))
		L.append_array(now.values())
		_slots[k] = L
		D[k] = L


func _look() -> void:
	_ask()
	for g in D.goods:
		if not _tiles.has(g.good) and has_node("/root"):
			_order.append(g.good)
			_tile((_tiles.values()[0] as Control).get_parent(), g.good)
	_show()


func _show() -> void:
	_bar.queue_redraw()
	for g in _tiles:
		(_tiles[g] as Control).queue_redraw()
	var sz := CardKit.say("store.sizes." + str(D.get("size", "normal")))          # DEMO-STORE: Small yard, Medium yard, Large
	(_parts.Level[0] as Label).text = sz if StoreRules.no_roof(str(s.kind)) else (CardKit.say("store.level") % int(D.level)) + ("  ·  " + sz.to_upper() if sz != "" else "")
	(_parts.Warn[0] as Control).visible = not (D.warn as Array).is_empty()
	var anew := false
	for k in ["from", "to"]:
		var R := _in_place(k, _groups(D[k]))
		if _new("Routes_" + k, str(R.map(func(q): return [q.key, q.n, q.state] if not q.is_empty() else []))):
			_routes(_parts["Routes_" + k][0], k, R)
			anew = true
	if _new("Crew", str(D.crew)):
		_crew(_parts.Crew[0])
		anew = true
	if _new("Up", str(D.cost.map(func(q): return [q[0], q[1], int(q[2]) >= int(q[1])])) + str(D.level) + str(D.no_room)):
		_up(_parts.Up[0])
		anew = true
	_beside()
	_town()
	custom_minimum_size = (get_child(0) as Control).get_combined_minimum_size()
	if anew:
		_point_again.call_deferred()


func _new(part: String, said: String) -> bool:
	if _parts[part][1] == said:
		return false
	_parts[part][1] = said
	DockCard.clear(_parts[part][0])
	return true


func _point_again() -> void:                                   # (made anew under a mouse that lies still: what it points at says its word again)
	if not is_inside_tree():
		return
	await get_tree().process_frame
	if is_inside_tree() and is_visible_in_tree() and get_global_rect().has_point(_mouse):
		var e := InputEventMouseMotion.new()
		e.position = _mouse
		e.global_position = _mouse
		get_viewport().push_input(e, true)


## The arcs and the tag over the store. (Tool stops: how far it is comes a moment later where nobody has gone that way yet.)
func _town() -> void:
	f.when_known("StoreCard", _town_now, _town)


func _town_now() -> void:
	var E := []
	var add := func(p: Dictionary, k: String) -> void:
		if not p.get("stop", false) and not p.get("gone", false):
			E.append({"at": p.at, "side": k, "why": p.why, "metres": arcs.metres(p) if str(p.why) == "" else 0})
	var show_: Dictionary = _point if not _point.is_empty() else open_
	for k in ["from", "to"]:
		for p in D[k]:
			match str(show_.get("what", "")):
				"good":
					if (p.goods as Array).has(show_.good):
						add.call(p, k)
				"route":
					if show_.side == k and _in_group(p, str(show_.key)):
						add.call(p, k)
				"warn":
					if str(p.why) != "":
						add.call(p, k)
				_:
					if p.picked:
						add.call(p, k)
	arcs.ends = E
	var R := []
	for g in D.goods:
		if int(g.wanted) > 0 or int(g.coming) > 0:
			R.append([g.good, int(g.wanted), int(g.coming)])
	R.sort_custom(func(x, y): return [-x[2], -x[1], x[0]] < [-y[2], -y[1], y[0]])
	arcs.say(R.slice(0, int(C().tag_rows)))


# ---- where from and where to ----

## Does this place belong to the round picture with this name? One that was picked out of a sort stays in the sort's list too (IDLE1).
static func _in_group(p: Dictionary, key: String) -> bool:
	return key == "*" or str(p.name) == key or "%s|%s" % [p.pic, p.title] == key


## The round pictures where they stood: a new one takes the first place that is empty, else it comes last. {} = an empty place.
func _in_place(k: String, R: Array) -> Array:
	var by := {}
	for q in R:
		by[q.key] = q
	var L: Array = _rounds[k]
	for i in L.size():
		if not by.has(L[i]):
			L[i] = ""
	if not _chose:
		L = L.filter(func(x): return x != "")
	for q in R:
		if not L.has(q.key):
			var i := L.find("")
			if i >= 0:
				L[i] = q.key
			else:
				L.append(q.key)
	while not L.is_empty() and L[-1] == "":
		L.pop_back()
	_rounds[k] = L
	return L.map(func(x): return by.get(x, {}))


## One round picture stands for all the places of a sort that the town uses by itself; what he has picked has a picture each.
static func _group_key(p: Dictionary) -> String:
	return str(p.name) if p.picked or p.get("stop", false) or str(p.why) != "" else "%s|%s" % [p.pic, p.title]


static func _groups(L: Array) -> Array:
	var by := {}
	for p in L:
		var k := _group_key(p)
		if not by.has(k):
			by[k] = {"key": k, "pic": p.pic, "title": p.title, "places": [], "state": "not" if str(p.why) != "" or p.get("stop", false) else "met" if p.picked else "plain", "n": 0}
		by[k].places.append(p)
		by[k].n += 0 if p.get("gone", false) else 1
	var out := by.values()
	out.sort_custom(func(x, y): return [["not", "met", "plain"].find(x.state), x.key] < [["not", "met", "plain"].find(y.state), y.key])
	return out


func _routes(box: Control, k: String, R: Array) -> void:
	var h := CardKit.row(box, 5)
	h.custom_minimum_size.y = 50
	CardKit.label(h, CardKit.say("store." + k), 19, "700").custom_minimum_size.x = 100
	CardKit.spacer(h)
	var most := int(C().rounds)
	for i in mini(R.size(), most if R.size() <= most else most - 1):
		var q: Dictionary = R[i]
		if q.is_empty():
			var gap := Control.new()
			gap.custom_minimum_size = Vector2(46, 46)
			h.add_child(gap)
			continue
		var b := CardKit.round_pic(h, "%s_%d" % [k, i], q.pic, q.state, func() -> void: beside({"what": "route", "side": k, "key": q.key}), str(q.n) if q.n > 1 else "")
		b.modulate.a = 1.0 if q.n > 0 else 0.4                    # (nothing goes there any more since he picked others)
		CardKit.tip(b, str(q.title))
		b.mouse_entered.connect(func() -> void:
			_point = {"what": "route", "side": k, "key": q.key}
			_town())
		b.mouse_exited.connect(func() -> void:
			_point = {}
			if arcs != null:
				_town())
		b.tree_exiting.connect(func() -> void: _point = {})
	if R.size() > most:
		var m := CardKit.small(h, k + "_more", "+%d" % (R.size() - most + 1), func() -> void: beside({"what": "route", "side": k, "key": "*"}), "gold")
		m.custom_minimum_size = Vector2(46, 46)
		for st in ["normal", "hover", "pressed", "focus", "hover_pressed"]:
			(m.get_theme_stylebox(st) as StyleBoxFlat).content_margin_left = 4
			(m.get_theme_stylebox(st) as StyleBoxFlat).content_margin_right = 4
	CardKit.tip(CardKit.round_pic(h, k + "_add", "", "add", func() -> void: pick_on_map(k)), CardKit.say("store.pick"))


## The + : he clicks the buildings in the town.
## Tool stops: how far each of them is has to be known; where a way was never looked for, it is found in the next pictures, and then the map opens.
func pick_on_map(k: String) -> void:
	if is_inside_tree():
		f.when_known("StoreCard pick", _pick_now.bind(k), pick_on_map.bind(k))


func _pick_now(k: String) -> void:
	var sv := s
	var field = f
	var O := StoreFacts.options(f, s, k)
	if O.any(func(p: Dictionary) -> bool: return is_nan(float(p.effort))):
		return
	var items := []
	var by := {}
	var has := func(id: String) -> bool: return StoreFacts.picks(Towns.book(int(sv.get("town", 0))), k, StoreFacts.name_of(sv)).has(id)
	for p in O:
		by[p.name] = p
		items.append({"id": p.name, "at": p.at, "kind": p.kind, "pic": p.pic, "house": p.house, "pace": p.pace, "why": p.why, "gold": has.call(p.name)})
	field.deliver_view.open_job({"tid": int(sv.get("town", 0)), "s": sv, "items": items, "ask": CardKit.say("store.ask_" + k), "has_": has,
		"none": func() -> bool: return StoreFacts.picks(Towns.book(int(sv.get("town", 0))), k, StoreFacts.name_of(sv)).is_empty(),
		"click": func(id: String) -> void:
			if id == "":
				StoreFacts.clear(field, sv, k)
			else:
				StoreFacts.pick(field, sv, k, by[id], not has.call(id)),
		"still": func() -> bool: return field.services.any(func(o): return is_same(o, sv)),
		"done": func() -> void: field.open_store_card(sv)})


# ---- the workers, and the next level ----

func _crew(box: Control) -> void:
	var h := CardKit.row(box, 9)
	for k in ["porter", "mule", "cart"]:
		var c: Array = D.crew[k]
		var b := CardKit.bare(h, "Crew_" + k, func() -> void: beside({"what": "crew", "kind": k}), CardKit.box_style("well", "gold" if int(c[0]) > 0 else "edge_dim", 2), CardKit.box_style("over", "gold", 2))
		b.custom_minimum_size = Vector2(115, 54)
		CardKit.tip(b, CardKit.say("store.crew." + k))
		var r := CardKit.row(b, 3)
		r.set_anchors_preset(Control.PRESET_FULL_RECT)
		r.offset_left = 4
		r.offset_right = -6
		CardKit.picture(r, k, 42)
		CardKit.label(r, "%d/%d" % [c[0], c[1]] if int(c[1]) >= 0 else str(c[0]), 20, "800")
		CardKit.spacer(r)
		var lock := Control.new()
		lock.custom_minimum_size = Vector2(20, 22)
		lock.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		lock.mouse_filter = Control.MOUSE_FILTER_IGNORE
		r.add_child(lock)
		var shut: bool = int(c[0]) > 0
		lock.draw.connect(func() -> void:
			var q := CardKit.col("gold" if shut else "off")
			lock.draw_rect(Rect2(3, 10, 14, 10), q)
			lock.draw_arc(Vector2(10, 9) if shut else Vector2(13, 8), 4.5, PI, TAU, 14, q, 2.2, true)
			lock.draw_line(Vector2(5.5, 9) if shut else Vector2(17.5, 8), Vector2(5.5, 11) if shut else Vector2(17.5, 6), q, 2.2))


func _up(box: Control) -> void:
	if (D.cost as Array).is_empty():
		return
	var can: bool = str(D.no_room) == "" and (D.cost as Array).all(func(q): return int(q[2]) >= int(q[1]))
	var b := CardKit.bar(box, "Upgrade" if str(s.kind) != "dockhouse" else "RaiseLevel", CardKit.say("store.upgrade") % (int(D.level) + 1), "go" if can else "no", func() -> void:
		var why: String = f.raise_store(s)
		if why != "" and f.game_ui != null:
			f.game_ui.toast(why)
		_look(), 46)
	CardKit.hover(b, func(v: VBoxContainer) -> void:
		CardKit.need_have(v, (D.cost as Array).map(func(q): return {"pic": q[0], "name": StoreFacts.good_name(q[0]), "need": int(q[1]), "have": int(q[2])}))
		if str(D.no_room) != "":                                 # FIX1
			var no := CardKit.row(v, 10)
			no.name = "NoRoom"
			CardKit.picture(no, CardKit.mark("cross", "bad", 22), 22)
			CardKit.label(no, PlotField.no_room_words(str(D.no_room)), 20, "800", "bad")
		CardKit.rule(v, true)
		CardKit.fact(v, "store_house", CardKit.say("store.space"), "%d > %d" % [int(D.most), StoreRules.space(str(s.kind), int(D.level) + 1) + int(D.get("yard", 0))], "good")
		CardKit.fact(v, "porter", CardKit.say("store.crew.porter"), "%d > %d" % [int(D.crew.porter[1]), StoreRules.places_for(str(s.kind), int(D.level) + 1)], "good"), 340.0)


# ---- the box beside the card ----

func _beside() -> void:
	var said := str(open_)
	match str(open_.get("what", "")):
		"good":
			var o := good_(open_.good)
			said += str([o.yes, o.low, o.high, o.set, D.most, o.get("roof", false)])
		"warn":
			said += str(D.warn)
			if (D.warn as Array).is_empty():
				open_ = {}
		"route":
			var L: Array = D[open_.side].filter(func(p): return _in_group(p, str(open_.key)))
			said += str(L.map(func(p): return [p.name, p.picked, p.why, p.get("stop", false), p.get("gone", false), p.goods]))
			if L.is_empty():
				open_ = {}
		"crew":
			said += str(D.crew)
	side.visible = not open_.is_empty()
	arcs.taken = float(C().width) + 30.0 + (float(C().side) + 40.0 if side.visible else 0.0)
	if _here != null and is_instance_valid(_here) and open_.get("what") == "good":
		_here.text = CardKit.say("store.here") % int(good_(open_.good).n)
	if said != _side_said and side.visible:
		_side_said = said
		_here = null
		DockCard.clear(side)
		side.custom_minimum_size.x = float(C().side)
		var v := CardKit.column(side, 8)
		match str(open_.what):
			"good": _side_good(v)
			"warn": _side_warn(v)
			"route": f.when_known("StoreCard side", _side_route.bind(v), _beside_again)
			"crew": _side_crew(v)
		side.reset_size()
	_place_side.call_deferred()


func _beside_again() -> void:
	_side_said = ""
	_beside()


func _place_side() -> void:
	if side != null and is_inside_tree():
		var see := get_viewport_rect().size
		var y := global_position.y
		if open_.get("what") == "good" and _tiles.has(open_.good):
			y = clampf((_tiles[open_.good] as Control).global_position.y, global_position.y + 160.0, global_position.y + 420.0)
		elif open_.get("what") == "route":
			y = global_position.y + 400.0
		elif open_.get("what") == "crew":
			y = global_position.y + 580.0
		side.global_position = Vector2(global_position.x - side.size.x - 10.0, clampf(y, 8.0, maxf(8.0, see.y - side.size.y - 8.0))).round()


func _side_top(v: Control, title: String) -> HBoxContainer:
	var h := CardKit.row(v, 8)
	CardKit.label(h, title, 22, "800")
	CardKit.spacer(h)
	return h


func _side_good(v: Control) -> void:
	var g: String = open_.good
	var o := good_(g)
	_here = CardKit.label(_side_top(v, StoreFacts.good_name(g)), CardKit.say("store.here") % int(o.n), 20, "700", "gold")
	_here.name = "Here"
	CardKit.rule(v, true)
	if o.get("roof", false):                                     # DEMO-STORE: a yard takes only what may lie outside
		var fr := CardKit.fact(v, "store_house", CardKit.say("store.roof"), "", "bad")
		fr.name = "Roof"
		CardKit.tip(fr, CardKit.say("store.roof_tip"))
		return
	if o.yes:
		var r := RangeBar.new()
		r.card = self
		r.good = g
		r.name = "Range"
		r.custom_minimum_size = Vector2(0, 44)
		v.add_child(r)
		for end in [0, 1]:
			var h := CardKit.row(v, 8)
			CardKit.label(h, CardKit.say("store.low" if end == 0 else "store.high"), 20)
			CardKit.spacer(h)
			var now := int(o.low if end == 0 else o.high)
			CardKit.square(h, "Less%d" % end, "minus", func() -> void: set_range(g, end, step(now, -1)), now > (0 if end == 0 else 1), 36)
			var l := CardKit.label(h, str(now), 22, "800")
			l.custom_minimum_size.x = 42
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			CardKit.square(h, "More%d" % end, "plus", func() -> void: set_range(g, end, step(now, 1)), now < int(o.get("most", D.most)) / StoreRules.takes(g), 36)
	var n := CardKit.small(v, "Never", CardKit.say("store.never" if o.yes else "store.again"), func() -> void:
		StoreRules.allow(book(), D.name, g, not o.yes)
		changed(), "bad" if o.yes else "good")
	n.custom_minimum_size.y = 42
	n.size_flags_horizontal = Control.SIZE_FILL


## The next number: by ones up to ten, by fives above it.
static func step(n: int, by: int) -> int:
	if by > 0:
		return n + 1 if n < 10 else (n / 5 + 1) * 5
	return n - 1 if n <= 10 else ((n + 4) / 5 - 1) * 5


func set_range(g: String, end: int, n: int) -> void:
	StoreRules.set_range(book(), D.name, g, end, n, int(good_(g).get("most", D.most)))
	changed()


func _side_warn(v: Control) -> void:
	_side_top(v, CardKit.say("store.warnings"))
	CardKit.rule(v, true)
	for w in D.warn:
		CardKit.fact(v, w.pic, w.name, w.words, "bad")


func _far(p: Dictionary) -> String:
	var n: int = arcs.metres(p)
	return CardKit.say("store.metres") % n if n >= 0 else ""


func _side_route(v: Control) -> void:
	var k: String = open_.side
	var L: Array = D[k].filter(func(p): return _in_group(p, str(open_.key)))
	_side_top(v, str(L[0].title) if open_.key != "*" else CardKit.say("store." + k))
	CardKit.rule(v, true)
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.custom_minimum_size.y = minf(L.size() * 48.0, 288.0)
	v.add_child(sc)
	var b := CardKit.column(sc, 4)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for i in L.size():
		var p: Dictionary = L[i]
		var h := CardKit.row(b, 4)
		h.custom_minimum_size.y = 44
		h.modulate.a = 0.6 if p.get("gone", false) else 1.0
		for g in (p.goods as Array).slice(0, 3):
			CardKit.picture(h, str(g), 36)
		CardKit.label(h, CardKit.say("store.never_goes") if p.get("stop", false) else CardKit.say("store.why." + str(p.why)) if str(p.why) != "" else _far(p), 20, "700", "bad" if str(p.why) != "" or p.get("stop", false) else "ink")
		CardKit.spacer(h)
		if str(p.name).begins_with("quay:") or str(p.name).begins_with("salt:"):
			continue                                              # (the quay is served whatever is picked)
		if p.picked or p.get("stop", false):
			CardKit.tip(CardKit.square(h, "Off_%d" % i, "minus", func() -> void: _then(func() -> void:
				if p.get("stop", false):
					StoreFacts.stop(f, s, p, false)
				else:
					StoreFacts.pick(f, s, k, p, false)), true, 36), CardKit.say("store.off"))
		else:
			CardKit.tip(CardKit.square(h, "Only_%d" % i, "plus", func() -> void: _then(func() -> void: StoreFacts.pick(f, s, k, p, true)), true, 36, "gold"), CardKit.say("store.only"))
			if str(p.name).begins_with("stall:"):
				CardKit.tip(CardKit.square(h, "Stop_%d" % i, "cross", func() -> void: _then(func() -> void: StoreFacts.stop(f, s, p, true)), true, 36, "bad"), CardKit.say("store.stop"))


func _then(do: Callable) -> void:
	_chose = true
	do.call()
	_look()


func _side_crew(v: Control) -> void:
	var k: String = open_.kind
	var c: Array = D.crew[k]
	CardKit.label(_side_top(v, CardKit.say("store.crew." + k)), CardKit.say("store.free") % int(c[2]), 20, "700", "gold")
	CardKit.rule(v, true)
	var h := CardKit.row(v, 8)
	CardKit.picture(h, k, 44)
	CardKit.label(h, CardKit.say("store.only_here"), 20)
	CardKit.spacer(h)
	CardKit.square(h, "CrewLess", "minus", func() -> void: _then(func() -> void: StoreFacts.give(f, s, k, -1)), int(c[0]) > 0, 36)
	var l := CardKit.label(h, str(c[0]), 22, "800")
	l.custom_minimum_size.x = 36
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	CardKit.square(h, "CrewMore", "plus", func() -> void: _then(func() -> void: StoreFacts.give(f, s, k, 1)), int(c[2]) > 0 and (int(c[1]) < 0 or int(c[0]) < int(c[1])), 36)


## The range with its two handles.
class RangeBar extends Control:
	var card: StoreCard
	var good := ""
	var held := -1
	var at := 0

	func _top() -> float:
		return float(card.good_(good).get("most", card.D.most)) / StoreRules.takes(good)

	func _x(n: float) -> float:
		return 8.0 + (size.x - 16.0) * clampf(n / _top(), 0.0, 1.0)

	func _ready() -> void:
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	func _gui_input(e: InputEvent) -> void:
		var o := card.good_(good)
		if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
			accept_event()
			if e.pressed:
				held = 0 if absf(e.position.x - _x(o.low)) < absf(e.position.x - _x(o.high)) or (int(o.low) == int(o.high) and e.position.x < _x(o.low)) else 1
			elif held >= 0:
				var end := held
				held = -1
				card.set_range.call_deferred(good, end, at)
				return
		if held >= 0 and e is InputEventMouse:
			at = int(round((e.position.x - 8.0) / (size.x - 16.0) * _top()))
			at = clampi(at, 0, int(o.high)) if held == 0 else clampi(at, maxi(1, int(o.low)), int(_top()))
			queue_redraw()

	func _draw() -> void:
		var o := card.good_(good)
		var lo := at if held == 0 else int(o.low)
		var hi := at if held == 1 else int(o.high)
		var y := size.y * 0.5 + 4.0
		draw_rect(Rect2(8, y - 6, size.x - 16, 12), CardKit.col("edge_dim"))
		draw_rect(Rect2(_x(lo), y - 6, _x(hi) - _x(lo), 12), CardKit.col("range"))
		draw_rect(Rect2(_x(o.n) - 2, y - 10, 4, 20), CardKit.col("gold"))
		for n in [lo, hi]:
			draw_rect(Rect2(_x(n) - 6, y - 14, 12, 28), CardKit.col("ink"))
		if held >= 0:
			draw_string(CardKit.font("800"), Vector2(_x(at) - 20, y - 16), str(at), HORIZONTAL_ALIGNMENT_CENTER, 40, 18, CardKit.col("gold"))
