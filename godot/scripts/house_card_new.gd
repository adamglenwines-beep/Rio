class_name HouseCardNew
extends RefCounted
## House card run HC2 (v1.285): the new house card, after the mockup Adam approved (docs/mockups/house-card/needs-tab.png).
## Drawing only: every fact, mark and word comes from HouseFacts (through field.card_facts); every colour and size is
## in data/ui.json house_card.new. Light panels, dark text.

static func N() -> Dictionary:
	GameUI.ready()
	return GameUI.cfg.house_card.new


static func W(key: String) -> Variant:
	return N().words[key]


static func col(key: String, alpha := 1.0) -> Color:
	var c: Array = N().colours[key]
	return Color(float(c[0]), float(c[1]), float(c[2]), alpha)


static func mark_col(mark: String) -> Color:
	return col("green" if mark == "green" else ("amber" if mark == "amber" else "red"))


## The card's frame: one light panel with a thin dark edge.
static func frame_style() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = col("panel")
	sb.border_color = col("head")
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(8)
	sb.set_content_margin_all(0)
	return sb


static func box_style(key := "box", edge := true, radius := 6, margin := 8) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = col(key)
	if edge:
		sb.border_color = col("line")
		sb.set_border_width_all(1)
	sb.set_corner_radius_all(radius)
	sb.set_content_margin_all(margin)
	return sb


static func label(parent: Control, text: String, size := "text", colour = null, bold := false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", int(GameUI.cfg.sizes[size]) if GameUI.cfg.sizes.has(size) else int(size))
	l.add_theme_color_override("font_color", colour if colour is Color else col("text"))
	if bold:
		l.add_theme_constant_override("outline_size", 1)
		l.add_theme_color_override("font_outline_color", colour if colour is Color else col("text"))
	parent.add_child(l)
	return l


static func wrapl(l: Label) -> Label:
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.custom_minimum_size.x = 40
	return l


static func panel(parent: Control, key := "box", margin := 8) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", box_style(key, true, 6, margin))
	parent.add_child(p)
	return p


## A round mark: a tick on green or amber, a cross on red.
static func mark(kind: String) -> Control:
	var c := Control.new()
	c.name = "Mark_" + kind
	c.custom_minimum_size = Vector2(22, 22)
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var bg := mark_col(kind)
	var fg := col("box")
	c.draw.connect(func():
		var m := c.size * 0.5
		c.draw_circle(m, 10.0, bg)
		if kind == "red":
			c.draw_line(m + Vector2(-4, -4), m + Vector2(4, 4), fg, 2.2, true)
			c.draw_line(m + Vector2(-4, 4), m + Vector2(4, -4), fg, 2.2, true)
		else:
			c.draw_polyline(PackedVector2Array([m + Vector2(-5, 0), m + Vector2(-1.5, 4), m + Vector2(5, -4)]), fg, 2.2, true))
	return c


## The larder: one square for each place, filled or dashed.
static func larder(places: int, filled: int) -> Control:
	var s := 28.0
	var c := Control.new()
	c.name = "Larder"
	c.set_meta("places", places)
	c.set_meta("filled", filled)
	c.custom_minimum_size = Vector2(places * (s + 6.0), s)
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var full := col("larder_full")
	var dash := col("quiet")
	c.draw.connect(func():
		for i in places:
			var r := Rect2(i * (s + 6.0), (c.size.y - s) * 0.5, s, s)
			if i < filled:
				c.draw_rect(r, full)
			else:
				for side in 4:
					var a: Vector2 = [r.position, r.position + Vector2(s, 0), r.position + Vector2(s, s), r.position + Vector2(0, s)][side]
					var b: Vector2 = [r.position + Vector2(s, 0), r.position + Vector2(s, s), r.position + Vector2(0, s), r.position][side]
					c.draw_dashed_line(a, b, dash, 1.5, 5.0))
	return c


## A tile of the left column: a word on the left, a value on the right, a quiet line under either.
static func side_tile(parent: Control, name: String, left: String, right: String, right_col: Color, under_left := "", under_right := "") -> PanelContainer:
	var p := panel(parent, "box_alt", 10)
	p.name = name
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	p.add_child(v)
	var hb := HBoxContainer.new()
	v.add_child(hb)
	label(hb, left).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label(hb, right, "text", right_col, true).name = "Value"
	if under_left != "" or under_right != "":
		var ub := HBoxContainer.new()
		v.add_child(ub)
		label(ub, under_left, "quiet", col("quiet")).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		label(ub, under_right, "quiet", col("quiet"))
	return p


## Fill `box` with the new card for house `h`. `tab` is 0 needs, 1 people, 2 function.
static func fill(field, h: Dictionary, box: VBoxContainer, tab: int) -> void:
	var cfg := N()
	var F: Dictionary = field.card_facts(h)
	var id: String = field.house_id(h)
	box.custom_minimum_size.x = float(cfg.width)
	box.add_theme_constant_override("separation", 0)
	box.set_meta("facts", F)
	# --- the header: the function's name, "Level 1 of 4", the tabs, close
	var head := PanelContainer.new()
	head.name = "CardHead"
	var hs := StyleBoxFlat.new()
	hs.bg_color = col("head")
	hs.corner_radius_top_left = 6
	hs.corner_radius_top_right = 6
	hs.content_margin_left = 18
	hs.content_margin_right = 12
	hs.content_margin_top = 10
	hs.content_margin_bottom = 0
	head.add_theme_stylebox_override("panel", hs)
	box.add_child(head)
	var hrow := HBoxContainer.new()
	hrow.add_theme_constant_override("separation", 12)
	head.add_child(hrow)
	var names := VBoxContainer.new()
	names.add_theme_constant_override("separation", -2)
	names.custom_minimum_size.x = float(cfg.left) - 6.0
	hrow.add_child(names)
	var title := label(names, str(F.title), "heading", col("head_text"), true)
	title.name = "CardTitle"
	title.add_theme_font_size_override("font_size", int(GameUI.cfg.sizes.heading) + 4)
	label(names, str(F.level_words), "text", col("head_quiet")).name = "LevelOf"
	var gap := Control.new()
	gap.custom_minimum_size.y = 8
	names.add_child(gap)
	var tabs := HBoxContainer.new()
	tabs.name = "Tabs"
	tabs.add_theme_constant_override("separation", 6)
	tabs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tabs.size_flags_vertical = Control.SIZE_SHRINK_END
	hrow.add_child(tabs)
	var tnames: Array = W("tabs")
	for i in tnames.size():
		var tb: Button = field._button(tabs, str(tnames[i]), "", func():
			field.card_tab = i
			field._fill_picker())
		tb.name = "Tab%d" % i
		tb.alignment = HORIZONTAL_ALIGNMENT_CENTER
		tb.custom_minimum_size = Vector2(96, 40)
		tb.add_theme_font_size_override("font_size", int(GameUI.cfg.sizes.text) + 1)
		for st in ["normal", "hover", "pressed", "focus"]:
			var ts := StyleBoxFlat.new()
			ts.bg_color = col("panel") if i == tab else col("tab").lightened(0.08 if st == "hover" else 0.0)
			ts.corner_radius_top_left = 6
			ts.corner_radius_top_right = 6
			ts.content_margin_left = 14
			ts.content_margin_right = 14
			tb.add_theme_stylebox_override(st, ts)
		for st in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
			tb.add_theme_color_override(st, col("text") if i == tab else col("head_text"))
	var x: Button = field._button(hrow, "×", str(HouseCard.W("close_tip")), field.close_picker)
	x.name = "CloseCard"
	x.alignment = HORIZONTAL_ALIGNMENT_CENTER
	x.custom_minimum_size = Vector2(36, 36)
	x.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	x.add_theme_font_size_override("font_size", 20)
	for st in ["normal", "hover", "pressed", "focus"]:
		var xs := StyleBoxFlat.new()
		xs.bg_color = col("close").lightened(0.12 if st == "hover" else 0.0)
		xs.set_corner_radius_all(5)
		x.add_theme_stylebox_override(st, xs)
	for st in ["font_color", "font_hover_color", "font_pressed_color"]:
		x.add_theme_color_override(st, col("head_text"))
	# --- the body: the left column, and the open tab
	var pad := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		pad.add_theme_constant_override("margin_" + side, 14)
	box.add_child(pad)
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 14)
	pad.add_child(cols)
	var left := VBoxContainer.new()
	left.name = "CardLeft"
	left.custom_minimum_size.x = float(cfg.left)
	left.add_theme_constant_override("separation", 8)
	cols.add_child(left)
	_left(field, h, F, left)
	var scroll := ScrollContainer.new()
	scroll.name = "CardBody"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size.x = float(cfg.width) - float(cfg.left) - 14.0 - 28.0
	cols.add_child(scroll)
	var body := VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 8)
	scroll.add_child(body)
	var tw: PackedStringArray = field.track_trip_words(h.m, "house") if h.has("m") else PackedStringArray()
	if not tw.is_empty():                                      # while a good is shown on the map: what this house does with it
		wrapl(label(body, "\n".join(tw), "quiet", col("quiet"))).name = "TrackWords"
	if tab == 0:
		_needs(field, h, id, F, body, box)
	elif tab == 1:
		_people(field.card_tabs(h), body)
	else:
		_function(field, h, field.card_tabs(h), body)


## Until HC4: the People and Function tabs as they were, on a dark inset so their light text can be read.
static func _old_body(body: VBoxContainer, make: Callable) -> void:
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = HouseCard.colour("panel")
	sb.set_corner_radius_all(6)
	sb.set_content_margin_all(10)
	p.add_theme_stylebox_override("panel", sb)
	body.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	p.add_child(v)
	make.call(v)


## The left column: the house's picture, tax, population, and the walks from the house.
static func _left(field, h: Dictionary, F: Dictionary, left: VBoxContainer) -> void:
	var cfg := N()
	var pic_box := panel(left, "box_alt", 8)
	pic_box.name = "HousePicture"
	pic_box.custom_minimum_size.y = float(cfg.get("picture", 120))
	var pic := TextureRect.new()
	pic.texture = GameUI.icon(str(GameUI.cfg.icons.jobs.get(str(h.get("use", "home")), "home")))
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic_box.add_child(pic)
	side_tile(left, "Tax", str(W("tax")), str(F.tax.words), col("text"))
	side_tile(left, "Population", str(W("population")), str(int(F.people.n)), col("text"), "", str(F.people.words))
	label(left, str(W("walk_head")), "quiet", col("text"), true)
	for w in F.walks:
		var c := col("quiet")
		match str(w.band):
			"quick": c = col("green")
			"slow": c = col("amber")
			"very_slow", "too_far": c = col("red")
		var t := side_tile(left, "Walk_" + str(w.key), str(w.label), str(w.words) if str(w.name) != str(W("walk_home")) else "", c, str(w.name))
		t.set_meta("band", str(w.band))


## The Needs tab: the table, its key, the families below, what the next level adds, the upgrade.
static func _needs(field, h: Dictionary, id: String, F: Dictionary, body: VBoxContainer, box: VBoxContainer) -> void:
	var cfg := N()
	if (F.needs as Array).is_empty():
		wrapl(label(body, field.house_lines(h)))
		return
	var c1 := float(cfg.get("col_need", 118))
	var c2 := float(cfg.get("col_today", 176))
	var table := PanelContainer.new()
	table.name = "NeedsTable"
	table.add_theme_stylebox_override("panel", box_style("box", true, 6, 0))
	body.add_child(table)
	var tv := VBoxContainer.new()
	tv.add_theme_constant_override("separation", 0)
	table.add_child(tv)
	var th := PanelContainer.new()
	var ths := StyleBoxFlat.new()
	ths.bg_color = col("table_head")
	ths.corner_radius_top_left = 5
	ths.corner_radius_top_right = 5
	ths.content_margin_left = 12
	ths.content_margin_right = 12
	ths.content_margin_top = 7
	ths.content_margin_bottom = 7
	th.add_theme_stylebox_override("panel", ths)
	tv.add_child(th)
	var thr := HBoxContainer.new()
	th.add_child(thr)
	label(thr, str(W("needs_head")) % int(F.needs_level), "quiet", col("head_text"), true).custom_minimum_size.x = c1
	label(thr, str(W("today_head")), "quiet", col("head_text"), true).custom_minimum_size.x = c2
	label(thr, str(W("home_head")), "quiet", col("head_text"), true)
	var first := true
	for r in F.needs:
		if not first:
			var ln := ColorRect.new()
			ln.color = col("line")
			ln.custom_minimum_size.y = 1
			tv.add_child(ln)
		first = false
		var rp := MarginContainer.new()
		rp.name = "Need_" + str(r.need)
		rp.set_meta("mark", str(r.mark))
		rp.set_meta("hover", str(r.hover))
		rp.mouse_filter = Control.MOUSE_FILTER_STOP
		rp.mouse_entered.connect(func(): show_hover(box, rp))
		rp.mouse_exited.connect(func(): hide_hover(box))
		rp.add_theme_constant_override("margin_left", 12)
		rp.add_theme_constant_override("margin_right", 12)
		rp.add_theme_constant_override("margin_top", 6)
		rp.add_theme_constant_override("margin_bottom", 6)
		tv.add_child(rp)
		var row := HBoxContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rp.add_child(row)
		var nl := label(row, str(r.name), "text", col("text"), true)
		nl.custom_minimum_size.x = c1
		nl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		nl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var today := HBoxContainer.new()
		today.custom_minimum_size.x = c2
		today.add_theme_constant_override("separation", 8)
		today.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(today)
		var mk := mark(str(r.mark))
		mk.mouse_filter = Control.MOUSE_FILTER_IGNORE
		today.add_child(mk)
		var tcol := VBoxContainer.new()
		tcol.add_theme_constant_override("separation", -2)
		tcol.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		tcol.mouse_filter = Control.MOUSE_FILTER_IGNORE
		today.add_child(tcol)
		label(tcol, str(r.today)).mouse_filter = Control.MOUSE_FILTER_IGNORE
		if str(r.get("sub", "")) != "":
			var sub := HBoxContainer.new()
			sub.add_theme_constant_override("separation", 4)
			sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
			tcol.add_child(sub)
			label(sub, str(r.sub), "quiet", col("quiet")).mouse_filter = Control.MOUSE_FILTER_IGNORE
			var ft := GameUI.icon(str((cfg.get("food_icons", {}) as Dictionary).get(str(r.get("ate", "")).get_slice(",", 0), "")))
			if ft != null:                                        # the food it last ate, in that food's own picture
				var fp := TextureRect.new()
				fp.name = "AteIcon"
				fp.texture = ft
				fp.custom_minimum_size = Vector2(18, 18)
				fp.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				fp.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				fp.mouse_filter = Control.MOUSE_FILTER_IGNORE
				sub.add_child(fp)
		var home: Dictionary = r.home
		var hb := HBoxContainer.new()
		hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hb.add_theme_constant_override("separation", 10)
		hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(hb)
		var hcol := col("quiet")
		if str(home.kind) == "larder":
			var lc := larder(int(home.places), int(home.filled))
			lc.mouse_filter = Control.MOUSE_FILTER_IGNORE
			hb.add_child(lc)
		elif str(home.kind) == "reach" or not bool(r.met):
			hcol = col("green") if bool(r.met) else col("red")
		var hl := wrapl(label(hb, str(home.get("short", home.words)), "text", hcol))
		hl.name = "Home"
		hl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		hl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# --- the key
	var key := HFlowContainer.new()
	key.name = "Key"
	key.add_theme_constant_override("h_separation", 14)
	key.add_theme_constant_override("v_separation", 0)
	body.add_child(key)
	var K: Array = F.key
	var kc := [col("green"), col("amber"), col("red")]
	for i in 3:
		var kp := HBoxContainer.new()
		kp.add_theme_constant_override("separation", 0)
		key.add_child(kp)
		label(kp, str(K[i * 2]), "quiet", kc[i], true)
		label(kp, str(K[i * 2 + 1]), "quiet", col("quiet"))
	# --- the families on the other floors, in short
	for lw in F.lower:
		var ll := wrapl(label(body, str(lw.words), "quiet", col("green") if (lw.missing as PackedStringArray).is_empty() else col("red")))
		ll.name = "Lower_%d" % int(lw.floor)
	# --- what the next level adds, and the upgrade
	var U: Dictionary = F.upgrade
	if bool(U.at_top):
		var tp := panel(body, "box", 10)
		tp.name = "TopLevel"
		wrapl(label(tp, str(U.top_words) if str(U.top_words) != "" else str(W("top"))))
		return
	var low := HBoxContainer.new()
	low.add_theme_constant_override("separation", 12)
	body.add_child(low)
	var nx := PanelContainer.new()
	nx.name = "NextNeeds"
	nx.add_theme_stylebox_override("panel", box_style("box", true, 6, 0))
	nx.custom_minimum_size.x = float(cfg.get("next_w", 214))
	nx.size_flags_vertical = Control.SIZE_FILL
	low.add_child(nx)
	var nv := VBoxContainer.new()
	nv.add_theme_constant_override("separation", 0)
	nx.add_child(nv)
	var nh := PanelContainer.new()
	var nhs := StyleBoxFlat.new()
	nhs.bg_color = col("box_alt")
	nhs.corner_radius_top_left = 5
	nhs.corner_radius_top_right = 5
	nhs.set_content_margin_all(8)
	nh.add_theme_stylebox_override("panel", nhs)
	nv.add_child(nh)
	label(nh, str(F.next.head), "text", col("text"), true)
	for n in F.next.needs:
		var nm := MarginContainer.new()
		nm.name = "Next_" + str(n.need)
		nm.add_theme_constant_override("margin_left", 8)
		nm.add_theme_constant_override("margin_right", 8)
		nm.add_theme_constant_override("margin_top", 3)
		nm.add_theme_constant_override("margin_bottom", 3)
		nv.add_child(nm)
		var nr := VBoxContainer.new()
		nr.add_theme_constant_override("separation", -2)
		nm.add_child(nr)
		wrapl(label(nr, str(n.name)))
		label(nr, str(n.words), "quiet", col("green") if bool(n.ok) else col("red")).name = "State"
		var ln2 := ColorRect.new()
		ln2.color = col("line")
		ln2.custom_minimum_size.y = 1
		nv.add_child(ln2)
	var nn := MarginContainer.new()
	nn.add_theme_constant_override("margin_left", 8)
	nn.add_theme_constant_override("margin_right", 8)
	nn.add_theme_constant_override("margin_top", 6)
	nn.add_theme_constant_override("margin_bottom", 8)
	nv.add_child(nn)
	wrapl(label(nn, str(F.next.note), "quiet", col("quiet")))
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 8)
	low.add_child(right)
	var up := panel(right, "box", 10)
	up.name = "UpgradeBox"
	var uv := VBoxContainer.new()
	uv.add_theme_constant_override("separation", 6)
	up.add_child(uv)
	var wk: Dictionary = F.works
	if not wk.is_empty():                                      # HC3: the builders are at work: what has arrived, and the time left
		wrapl(label(uv, str(wk.head), "text", col("text"), true)).name = "BeingBuilt"
		var wt := HFlowContainer.new()
		wt.name = "Arrived"
		wt.add_theme_constant_override("h_separation", 6)
		wt.add_theme_constant_override("v_separation", 6)
		uv.add_child(wt)
		for r in wk.rows:
			var full := int(r.came) >= int(r.need)
			var rp2 := PanelContainer.new()
			rp2.name = "Came_" + str(r.name).to_lower()
			rp2.add_theme_stylebox_override("panel", box_style("box_alt", false, 5, 6))
			wt.add_child(rp2)
			var rv := VBoxContainer.new()
			rv.add_theme_constant_override("separation", 2)
			rp2.add_child(rv)
			label(rv, str(r.words), "text", col("green") if full else col("text"), true)
			var share := 1.0 if int(r.need) <= 0 else clampf(float(r.came) / float(r.need), 0.0, 1.0)
			var bar := Control.new()
			bar.custom_minimum_size = Vector2(96, 6)
			var bc := col("green") if full else col("amber")
			var bb := col("line")
			bar.draw.connect(func():
				bar.draw_rect(Rect2(Vector2.ZERO, bar.size), bb)
				bar.draw_rect(Rect2(Vector2.ZERO, Vector2(bar.size.x * share, bar.size.y)), bc))
			rv.add_child(bar)
		wrapl(label(uv, str(wk.time), "text", col("text"))).name = "TimeLeft"
		if str(wk.words) != "":
			wrapl(label(uv, str(wk.words), "quiet", col("quiet"))).name = "WorksWords"
		if BuildingWorks.has(id) and not BuildingWorks.supplied(id) and not (wk.rows as Array).is_empty():
			var cb: Button = field._button(uv, str(BuildingWorks.cfg.words.call_off), str(BuildingWorks.cfg.words.call_off_tip), func():
				field.works_call_off(id)
				field.note = str(BuildingWorks.cfg.words.called_off)
				field.refresh(false))
			cb.name = "CallOff"
			_button_look(cb, true)
	else:
		label(uv, str(U.head), "text", col("text"), true)
		var tiles := HFlowContainer.new()
		tiles.name = "Costs"
		tiles.add_theme_constant_override("h_separation", 6)
		tiles.add_theme_constant_override("v_separation", 6)
		uv.add_child(tiles)
		for c in U.costs:
			var tp2 := PanelContainer.new()
			tp2.name = "Cost_" + str(c.key)
			tp2.set_meta("ok", bool(c.ok))
			tp2.add_theme_stylebox_override("panel", box_style("box_alt" if bool(c.ok) else "tile_short", false, 5, 6))
			tp2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			tiles.add_child(tp2)
			var cv := VBoxContainer.new()
			cv.add_theme_constant_override("separation", -2)
			tp2.add_child(cv)
			var cl := label(cv, str(c.words), "text", col("text"), true)
			cl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			var chl := label(cv, str(c.have_words), "quiet", col("green") if bool(c.ok) else col("red"))
			chl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		for f in U.fleet:                                        # a boatyard, a deep berth: said in words, red until met
			if str(f.key) != "free":
				wrapl(label(uv, ("✓  " if bool(f.met) else "✗  ") + str(f.words), "quiet", col("green") if bool(f.met) else col("red"))).name = "Fleet_" + str(f.key)
		var ub: Button = field._button(uv, str(U.button), str(HouseCard.W("button_tip")), func():
			var why: String = field.approve_upgrade(id)
			if field.game_ui:
				field.game_ui.toast("The house moved up a level." if why == "" else why)
			field._fill_picker())
		ub.name = "UpgradeHouse"
		ub.alignment = HORIZONTAL_ALIGNMENT_CENTER
		ub.custom_minimum_size.y = 36
		ub.disabled = bool(U.blocked)
		_button_look(ub, not bool(U.blocked))
		if str(U.line) != "":
			wrapl(label(uv, str(U.line), "quiet", col("red"))).name = "Blocked"
		var lvl := int(U.level) - 1                               # N6: every house of this one's level, and every house
		var changed := func():
			field.refresh(false)
			field._fill_picker()
		uv.add_child(_auto_box("AutoLevel", str(W("auto_level")) % lvl, str(HouseCard.W("auto_level_tip")) % lvl, Upgrades.auto_levels.has(str(lvl)), func(v: bool):
			Upgrades.set_level(lvl, v)
			changed.call()))
		uv.add_child(_auto_box("AutoUpgrade", str(W("auto")), str(HouseCard.W("auto_tip")), Upgrades.auto, func(v: bool):
			Upgrades.auto = v
			if field.up_btn:
				field.up_btn.text = " Upgrades automatic: %s " % ("on" if v else "off")
			changed.call()))
	if str(U.get("gives", "")) != "":
		var gp := panel(right, "box", 10)
		gp.name = "UpgradeGives"
		var gh := HBoxContainer.new()
		gh.add_theme_constant_override("separation", 12)
		gp.add_child(gh)
		label(gh, str(W("gives_head")), "text", col("text"), true)
		var gl := wrapl(label(gh, str(U.gives)))
		gl.name = "Gives"
		gl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT


## A box to tick under the Upgrade button.
static func _auto_box(id: String, words: String, tip: String, ticked: bool, toggled: Callable) -> CheckBox:
	var auto := CheckBox.new()
	auto.name = id
	auto.text = words
	auto.tooltip_text = tip
	auto.focus_mode = Control.FOCUS_NONE
	auto.button_pressed = ticked
	for st in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		auto.add_theme_color_override(st, col("text"))
	auto.add_theme_font_size_override("font_size", int(GameUI.cfg.sizes.quiet))
	auto.add_theme_icon_override("unchecked", _tick_icon(false))
	auto.add_theme_icon_override("checked", _tick_icon(true))
	auto.add_theme_constant_override("h_separation", 8)
	auto.toggled.connect(toggled)
	return auto


static func _button_look(b: Button, on: bool) -> void:
	for st in ["normal", "hover", "pressed", "disabled", "focus"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = col("button" if on and st != "disabled" else "button_off").lightened(0.08 if st == "hover" else 0.0)
		sb.set_corner_radius_all(5)
		sb.content_margin_left = 12
		sb.content_margin_right = 12
		b.add_theme_stylebox_override(st, sb)
	for st in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(st, col("button_text"))
	b.add_theme_color_override("font_disabled_color", col("text"))
	b.add_theme_font_size_override("font_size", int(GameUI.cfg.sizes.text) + 1)


static func _tick_icon(on: bool) -> Texture2D:
	var n := 18
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	var ink := col("text")
	for y in n:
		for x in n:
			var edge := x < 2 or y < 2 or x >= n - 2 or y >= n - 2
			var inner := on and x >= 5 and y >= 5 and x < n - 5 and y < n - 5
			img.set_pixel(x, y, ink if edge or inner else Color(0, 0, 0, 0))
	return ImageTexture.create_from_image(img)


## HC3: the hover box of a need row: plain words on a dark box, under the row, kept inside the screen.
static func show_hover(box: VBoxContainer, row: Control) -> void:
	var hv := box.get_node_or_null("HoverBox") as PanelContainer
	if hv == null:
		hv = PanelContainer.new()
		hv.name = "HoverBox"
		hv.top_level = true
		hv.z_index = 50
		hv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var sb := StyleBoxFlat.new()
		sb.bg_color = col("hover_bg")
		sb.set_corner_radius_all(6)
		sb.set_content_margin_all(10)
		sb.shadow_color = Color(0, 0, 0, 0.35)
		sb.shadow_size = 6
		hv.add_theme_stylebox_override("panel", sb)
		var l := label(hv, "", "text", col("hover_text"))
		l.name = "Words"
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = float(N().get("hover_w", 340))
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(hv)
	(hv.get_node("Words") as Label).text = str(row.get_meta("hover", ""))
	hv.set_meta("row", row.name)
	hv.visible = true
	hv.reset_size()
	var r := row.get_global_rect()
	var view := box.get_viewport().get_visible_rect().size
	var at := Vector2(r.position.x + float(N().get("col_need", 118)), r.end.y + 2.0)
	if at.y + hv.size.y > view.y - 8.0:
		at.y = r.position.y - hv.size.y - 2.0
	at.x = clampf(at.x, 8.0, view.x - hv.size.x - 8.0)
	hv.global_position = at


static func hide_hover(box: VBoxContainer) -> void:
	var hv := box.get_node_or_null("HoverBox") as Control
	if hv != null:
		hv.visible = false


static func band_col(band: String) -> Color:
	match band:
		"quick": return col("green")
		"slow": return col("amber")
		"very_slow", "too_far": return col("red")
	return col("quiet")


## "85 · quick", in the band's colour.
static func walk_label(parent: Control, walk: Dictionary) -> void:
	if walk.is_empty():
		return
	var band := str(walk.band)
	var l := label(parent, "%d · %s" % [roundi(float(walk.effort)), str((W("pace") as Dictionary).get(band, band))], "text", band_col(band), true)
	l.name = "Walk"
	l.size_flags_vertical = Control.SIZE_SHRINK_BEGIN


## HC4: the People tab: a block for each family, lowest floor first.
static func _people(T: Dictionary, body: VBoxContainer) -> void:
	var i := 0
	for blk in T.people:
		var p := panel(body, "box", 10)
		p.name = "Family_%d" % i
		i += 1
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 5)
		p.add_child(v)
		var hd := HBoxContainer.new()
		v.add_child(hd)
		label(hd, str(blk.head), "text", col("text"), true).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		label(hd, HouseFacts.cap(str(blk.band)), "text", col("text"))
		label(v, str(blk.people), "quiet", col("quiet"))
		for ln in blk.lines:
			var rule := ColorRect.new()
			rule.color = col("line")
			rule.custom_minimum_size.y = 1
			v.add_child(rule)
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 10)
			v.add_child(row)
			var who := label(row, str(ln.who), "quiet", col("quiet"), true)
			who.custom_minimum_size.x = 76
			who.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
			var tx := VBoxContainer.new()
			tx.add_theme_constant_override("separation", -2)
			tx.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(tx)
			wrapl(label(tx, str(ln.words)))
			if str(ln.get("more", "")) != "":
				wrapl(label(tx, str(ln.more), "quiet", col("quiet")))
			walk_label(row, ln.get("walk", {}))
		if blk.has("larder"):
			var rule2 := ColorRect.new()
			rule2.color = col("line")
			rule2.custom_minimum_size.y = 1
			v.add_child(rule2)
			var lr := HBoxContainer.new()
			lr.add_theme_constant_override("separation", 10)
			v.add_child(lr)
			var lw := label(lr, str(W("larder_word")), "quiet", col("quiet"), true)
			lw.custom_minimum_size.x = 76
			lw.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			lr.add_child(larder(int(blk.larder.places), int(blk.larder.filled)))
			label(lr, str(blk.larder.ate), "text", col("text")).size_flags_vertical = Control.SIZE_SHRINK_CENTER
		if str(blk.has) != "":
			wrapl(label(v, str(blk.has), "quiet", col("green"))).name = "Has"
		if str(blk.lacks) != "":
			wrapl(label(v, str(blk.lacks), "quiet", col("red"))).name = "Lacks"
	if str(T.facts) != "":
		wrapl(label(body, str(T.facts), "quiet", col("quiet"))).name = "HouseNotes"


## HC4: the Function tab: what the house does now, then the buttons to change it.
static func _function(field, h: Dictionary, T: Dictionary, body: VBoxContainer) -> void:
	var p := panel(body, "box", 10)
	p.name = "FunctionNow"
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 5)
	p.add_child(v)
	var first := true
	for ln in T.function:
		if not first:
			var rule := ColorRect.new()
			rule.color = col("line")
			rule.custom_minimum_size.y = 1
			v.add_child(rule)
		first = false
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		v.add_child(row)
		var lb := label(row, str(ln.label), "quiet", col("quiet"), true)
		lb.custom_minimum_size.x = 110
		lb.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		if ln.has("good"):                                      # O8, O9: the good itself, as a picture
			var gi := TextureRect.new()
			gi.texture = GameUI.icon(Track.icon_of(str(ln.good)))
			gi.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			gi.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			gi.custom_minimum_size = Vector2(26, 26)
			gi.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
			row.add_child(gi)
		wrapl(label(row, str(ln.words)))
		walk_label(row, ln.get("walk", {}))
	label(body, str(W("change_head")), "text", col("text"), true)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.name = "FunctionGrid"
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	body.add_child(grid)
	var now := str(h.get("use", "home"))
	for use in field.function_list():
		var why := Uses.can(h, use)
		var b: Button = field._button(grid, "", GameUI.use_tip(str(use)), func(): field.choose_function(use))
		b.name = "Fn_" + str(use)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var short := str(Uses.cfg.uses[use].pick).get_slice(" (", 0).trim_prefix("A ").trim_prefix("An ")
		b.text = " %s " % HouseFacts.cap(short)
		b.tooltip_text = str(Uses.cfg.uses[use].pick) + "\n" + b.tooltip_text
		b.clip_text = true
		b.custom_minimum_size = Vector2(200, 38)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		for st in ["normal", "hover", "pressed", "disabled", "focus"]:
			var sb := StyleBoxFlat.new()
			sb.bg_color = col("box_alt") if use != now else col("button")
			if st == "hover":
				sb.bg_color = sb.bg_color.darkened(0.06)
			if st == "disabled":
				sb.bg_color = col("button_off")
			sb.border_color = col("line")
			sb.set_border_width_all(1)
			sb.set_corner_radius_all(5)
			sb.content_margin_left = 8
			sb.content_margin_right = 8
			b.add_theme_stylebox_override(st, sb)
		for st in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_disabled_color"]:
			b.add_theme_color_override(st, col("button_text") if use == now else col("text"))
		GameUI.set_icon(b, str(GameUI.cfg.icons.jobs.get(use, "")), 28)
		if why != "":
			b.disabled = true
			b.tooltip_text = why + "\n" + b.tooltip_text
			var wl := wrapl(label(body, "%s: %s." % [HouseFacts.cap(short), why], "quiet", col("red")))
			wl.name = "Why_" + str(use)
