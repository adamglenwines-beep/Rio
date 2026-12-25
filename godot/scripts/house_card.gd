class_name HouseCard
extends RefCounted
## Overnight 9 (v1.163): the house card, after Adam's mockup. Drawing only: it reads what the
## field already knows (the families and their needs, the house's level, the cost of the next
## one) and lays it out. Every colour, size and word is in data/ui.json "house_card".
## Under the ladder rule a house has one level; its families are the rungs below it.

static func C() -> Dictionary:
	GameUI.ready()
	return GameUI.cfg.house_card


static func W(key: String) -> Variant:
	return C().words[key]


static func colour(key: String, alpha := 1.0) -> Color:
	var c: Array = C()[key]
	return Color(float(c[0]), float(c[1]), float(c[2]), alpha)


static func _arr_col(c: Array) -> Color:
	return Color(float(c[0]), float(c[1]), float(c[2]))


## House card run (v1.285): is the new card on? data/ui.json house_card.new_card; flag --oldhousecard; Test tools.
static var new_on := -1
static func is_new() -> bool:
	if new_on < 0:
		new_on = 1 if bool(C().get("new_card", false)) and not OS.get_cmdline_user_args().has("--oldhousecard") else 0
	return new_on == 1


## The card's frame: the game's panel with a gold edge.
static func frame_style(house := false) -> StyleBoxFlat:
	if house and is_new():
		return HouseCardNew.frame_style()
	var sb := GameUI.panel_style(true)
	sb.bg_color = colour("panel", float(C().get("alpha", 0.95)))
	sb.border_color = colour("frame")
	sb.set_border_width_all(int(C().frame_width))
	sb.set_corner_radius_all(8)
	sb.set_content_margin_all(12)
	return sb


static func _label(parent: Control, text: String, kind := "text", col = null) -> Label:
	var l := GameUI.style_label(Label.new(), kind)
	l.text = text
	if col is Color:
		l.add_theme_color_override("font_color", col)
	parent.add_child(l)
	return l


static func _wrap(l: Label) -> Label:
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.custom_minimum_size.x = 40
	return l


## A row of diamond pips: `have` filled of `want`.
static func pips(have: int, want: int) -> Control:
	var s := float(C().pip)
	var c := Control.new()
	c.custom_minimum_size = Vector2(want * (s + 5.0) + 2.0, s * 1.6)
	c.name = "Pips"
	c.set_meta("have", have)
	c.set_meta("want", want)
	var on := colour("pip_on")
	var off := colour("pip_off")
	c.draw.connect(func():
		for i in want:
			var mid := Vector2(i * (s + 5.0) + s * 0.5 + 1.0, c.size.y * 0.5)
			var pts := PackedVector2Array([mid + Vector2(0, -s * 0.6), mid + Vector2(s * 0.6, 0), mid + Vector2(0, s * 0.6), mid + Vector2(-s * 0.6, 0)])
			if i < have:
				c.draw_colored_polygon(pts, on)
			var ring := pts.duplicate()
			ring.append(pts[0])
			c.draw_polyline(ring, on if i < have else off, 1.5, true))
	return c


## One need, as in the mockup: its picture, its name, a coloured line saying why (or where from), pips.
static func need_row(field, need: String, n: Dictionary, h: Dictionary) -> Control:
	var row := HBoxContainer.new()
	row.name = "Need_" + need
	row.add_theme_constant_override("separation", 10)
	var tex := GameUI.icon(str(C().need_icons.get(need, "")))
	var pic := TextureRect.new()
	pic.custom_minimum_size = Vector2(26, 26)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.texture = tex
	if not bool(n.met):
		pic.modulate = Color(1, 1, 1, 0.55)
	row.add_child(pic)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 0)
	row.add_child(col)
	var nw := str(field.need_words([need])[0])
	_label(col, nw.left(1).to_upper() + nw.substr(1), "text")
	var why := ""
	if bool(n.met):
		why = str(W("met_from")) % str(n.from) if str(n.get("from", "")) != "" else str(W("met"))
		if need == "water" and field.cistern_words(h) != "":   # W2: which cistern feeds it
			why = field.cistern_words(h)
	else:
		why = Households.why_not(need, n, field.need_context(need, h))
		if why == "":
			why = "not met"
	_wrap(_label(col, why, "quiet", colour("good") if bool(n.met) else colour("bad"))).name = "Why"
	var p := pips(1 if bool(n.met) else 0, 1)
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(p)
	return row


## The L1-L5 ladder: a bar per level, filled up to the house's level, the next one edged,
## the ones after it locked.
static func ladder(level: int, top: int) -> Control:
	var L: Array = C().ladder
	var c := Control.new()
	c.name = "Ladder"
	c.custom_minimum_size = Vector2(0, float(L[0]) + float(L[1]) * top + 18.0)
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var gold := colour("pip_on")
	var off := colour("pip_off")
	var dim := colour("tile_bg")
	var font := ThemeDB.fallback_font
	var txt := GameUI.col("text")
	var quiet := GameUI.col("quiet")
	c.draw.connect(func():
		var cell := c.size.x / float(top)
		var base := c.size.y - 16.0
		for i in top:
			var n := i + 1
			var hgt := float(L[0]) + float(L[1]) * n
			var r := Rect2(cell * i + cell * 0.5 - 13.0, base - hgt, 26.0, hgt)
			c.draw_rect(r, gold if n <= level else (dim if n > level + 1 else Color(gold, 0.25)))
			c.draw_rect(r, gold if n <= level + 1 else off, false, 1.0)
			if n > level + 1:                                   # a padlock: its shackle and body
				var m := r.get_center() + Vector2(0, 2)
				c.draw_arc(m + Vector2(0, -4), 3.5, PI, TAU, 10, off, 1.5, true)
				c.draw_rect(Rect2(m + Vector2(-5, -4), Vector2(10, 8)), off)
			c.draw_string(font, Vector2(cell * i, c.size.y - 2.0), "L%d" % n, HORIZONTAL_ALIGNMENT_CENTER, cell, 12, txt if n <= level + 1 else quiet))
	return c


## The tick box's box, drawn in the frame's gold so it shows on the dark card.
static func tick_icon(on: bool) -> Texture2D:
	var n := 18
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	var gold := colour("frame")
	for y in n:
		for x in n:
			var edge := x < 2 or y < 2 or x >= n - 2 or y >= n - 2
			var inner := on and x >= 5 and y >= 5 and x < n - 5 and y < n - 5
			img.set_pixel(x, y, gold if edge or inner else Color(0, 0, 0, 0))
	return ImageTexture.create_from_image(img)


## One cost tile: the good, how much the level takes, how much the town holds; edged green or red.
static func cost_tile(parent: Control, good: String, need: int, held: int) -> void:
	var p := PanelContainer.new()
	p.name = "Cost_" + good
	var sb := StyleBoxFlat.new()
	sb.bg_color = colour("tile_bg")
	sb.border_color = colour("tile_ok") if held >= need else colour("tile_short")
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(5)
	sb.set_content_margin_all(6)
	p.add_theme_stylebox_override("panel", sb)
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	p.add_child(v)
	_label(v, good.replace("_", " ").capitalize(), "quiet")
	var hb := HBoxContainer.new()
	v.add_child(hb)
	_label(hb, str(need), "heading", GameUI.col("text") if held >= need else colour("bad"))
	_label(hb, str(W("held")) % held, "quiet").size_flags_vertical = Control.SIZE_SHRINK_END
	parent.add_child(p)


## Fill `box` with the card for house `h`. `tab` is 0 needs, 1 families, 2 function.
static func fill(field, h: Dictionary, box: VBoxContainer, tab: int) -> void:
	if is_new():
		HouseCardNew.fill(field, h, box, tab)
		return
	var cfg := C()
	box.custom_minimum_size.x = float(cfg.width)
	box.add_theme_constant_override("separation", 8)
	var id: String = field.house_id(h)
	var tid := int(h.get("town", 0))
	var fams: Array = field.fam_by_house.get(id, [])
	var level := int(field.hh.get("house_level", {}).get(id, 1))
	if Households.ladder():
		level = int(field.households.house_level_of(id))
	var top := Households.top_level()
	var homes: int = int(h.get("families", maxi(1, int(h.floors) - 1)))
	# --- header: portrait with its level badge, name, the place and the counts, close
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	box.add_child(head)
	var ps := float(cfg.portrait)
	var port := Control.new()
	port.custom_minimum_size = Vector2(ps + 6.0, ps + 6.0)
	head.add_child(port)
	var bg := Panel.new()
	var bsb := StyleBoxFlat.new()
	bsb.bg_color = colour("portrait_bg")
	bsb.set_corner_radius_all(6)
	bsb.border_color = colour("frame")
	bsb.set_border_width_all(1)
	bg.add_theme_stylebox_override("panel", bsb)
	bg.size = Vector2(ps, ps)
	port.add_child(bg)
	var pic := TextureRect.new()
	pic.texture = GameUI.icon(str(GameUI.cfg.icons.jobs.get(str(h.get("use", "home")), "home")))
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.position = Vector2(4, 4)
	pic.size = Vector2(ps - 8.0, ps - 8.0)
	port.add_child(pic)
	var badge := Label.new()
	badge.name = "LevelBadge"
	badge.text = " L%d " % level
	badge.add_theme_font_size_override("font_size", 13)
	badge.add_theme_color_override("font_color", colour("badge_text"))
	var gsb := StyleBoxFlat.new()
	gsb.bg_color = colour("badge")
	gsb.set_corner_radius_all(9)
	badge.add_theme_stylebox_override("normal", gsb)
	badge.position = Vector2(ps - 22.0, ps - 14.0)
	port.add_child(badge)
	var names := VBoxContainer.new()
	names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	names.add_theme_constant_override("separation", 0)
	head.add_child(names)
	var title := _label(names, (Uses.cfg.uses[str(h.get("use", "home"))].now as String).capitalize(), "big")
	title.add_theme_font_size_override("font_size", int(GameUI.cfg.sizes.heading) + 5)
	var tname := str(Towns.book(tid).name) if Towns.on else ""
	_wrap(_label(names, str(W("sub")) % [tname if tname != "" else "Borgo", level, int(h.floors), "" if int(h.floors) == 1 else "s", homes, "y" if homes == 1 else "ies"], "quiet"))
	var fleet_line := Trades.fleet_words(str(h.get("use", "home")), level if Households.ladder() else homes)   # F2: a fishing house's boats
	if fleet_line != "":
		var fll := _label(names, fleet_line, "quiet")
		fll.name = "FleetLine"
		_wrap(fll)
	var x: Button = field._button(head, " × ", str(W("close_tip")), field.close_picker)
	x.name = "CloseCard"
	x.flat = true
	x.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	x.add_theme_font_size_override("font_size", 20)
	x.add_theme_color_override("font_color", GameUI.col("quiet"))
	# --- the banner: how far from the next level
	var missing := 0
	for fam in fams:
		for need in fam.needs:
			if not bool(fam.needs[need].met):
				missing += 1
	var ready: bool = Upgrades.ready.has(id)
	var capped: bool = field.house_capped(id, level)           # W2: rainwater only: this home goes no higher
	if capped:
		top = level
	var trade_top: int = Trades.level_most(str(h.get("use", "home")))   # F2: a fishing house stops at level 4
	if trade_top > 0 and not capped:
		top = mini(top, trade_top)
	var bkey := "banner_top" if level >= top else ("banner_ready" if ready else "banner_wait")
	var btxt := ""
	if capped:
		btxt = Cisterns.say("capped", {"n": Cisterns.level_most()})
		btxt = btxt.left(1).to_upper() + btxt.substr(1) + "."
	elif level >= top and trade_top > 0 and level >= trade_top and trade_top < Households.top_level():
		btxt = str(Trades.cfg.trades[str(h.get("use", "home"))].fleet.words.top) % level
	elif level >= top:
		btxt = str(W("top")) % level
	elif ready and field.fleet_needs(tid, str(h.get("use", "home")), level + 1).any(func(n): return not bool(n.met)):   # F3
		btxt = str(Trades.cfg.trades[str(h.get("use", "home"))].fleet.words.banner) % (level + 1)
		bkey = "banner_wait"
	elif ready:
		btxt = str(W("ready_auto" if Upgrades.auto else "ready")) % (level + 1)
	else:
		btxt = str(W("missing")) % [missing, "" if missing == 1 else "s", level + 1]
	var banner := PanelContainer.new()
	banner.name = "Banner"
	var bns := StyleBoxFlat.new()
	bns.bg_color = _arr_col(cfg[bkey][0])
	bns.border_color = _arr_col(cfg[bkey][1])
	bns.set_border_width_all(1)
	bns.set_corner_radius_all(5)
	bns.content_margin_left = 10
	bns.content_margin_right = 10
	bns.content_margin_top = 6
	bns.content_margin_bottom = 6
	banner.add_theme_stylebox_override("panel", bns)
	box.add_child(banner)
	_label(banner, btxt, "text", colour("banner_text"))
	# --- L3: with live fish, where its boat parks and how far the catch is carried
	if LiveFish.on() and field.live_parking.has(id):
		var pk: Dictionary = field.live_parking[id]
		var pw: Dictionary = LiveFish.cfg.words.parking
		var where_words := str(pw.get(str(pk.get("kind", "anchor")), pk.get("kind", "")))
		var pl := _wrap(_label(box, str(pw.line) % [where_words, int(round(float(pk.get("hours", 0.0)) * 60.0))], "text"))
		pl.name = "BoatParks"
		if Calm.on() and pk.has("calm"):                       # W1
			_wrap(_label(box, Calm.words(str(pk.calm)), "text")).name = "CalmWater"
	# --- L5: with live fish, the larder of the family and its last meal
	if LiveFish.on() and LiveFish.towns.has(tid):
		var LT: Dictionary = LiveFish.towns[tid]
		var lw: Dictionary = LiveFish.cfg.words
		var nl := 0
		var had := false
		for f in maxi(1, homes):
			nl += LiveFish._larder_n(LT, "%s/%d" % [id, f])
			had = had or (LT.get("fed", {}) as Dictionary).has("%s/%d" % [id, f])
		var lt := str(lw.larder) % [nl, "" if nl == 1 else "s"]
		lt += "\n" + str(lw.last_meal) % (str(lw.source) if had else str(lw.no_fish))
		if NewTime.on:                                         # T7: crates of any food, eaten at sunrise
			var cw: Dictionary = NewTime.cfg.get("card", {})
			var ate := ""
			for f in maxi(1, homes):
				var g := str((LT.get("ate_food", {}) as Dictionary).get("%s/%d" % [id, f], ""))
				if g != "" and not ate.contains(g):
					ate += ("" if ate == "" else ", ") + g.replace("_", " ")
			lt = str(cw.get("larder", "In the larder: %d crate%s")) % [nl, "" if nl == 1 else "s"]
			lt += "\n" + str(cw.get("last_meal", "At sunrise it ate: %s")) % (ate if ate != "" else str(cw.get("nothing", "nothing")))
		if NewTime.on:                                         # T2: a sunrise before it goes hungry, it eats the spare
			var sp := false
			var hu := false
			for f in maxi(1, homes):
				sp = sp or (LT.get("spare", {}) as Dictionary).has("%s/%d" % [id, f])
				hu = hu or (LT.get("hungry", {}) as Dictionary).has("%s/%d" % [id, f])
			if hu:
				lt += "\n" + str(NewTime.cfg.get("hungry_words", "Hungry"))
			elif sp:
				lt += "\n" + str(NewTime.cfg.get("spare_words", "Eating the spare"))
		_wrap(_label(box, lt, "text")).name = "Larder"
	# --- U1: being made bigger
	if BuildingWorks.has(id):
		var bw := _wrap(_label(box, BuildingWorks.words(id), "good"))
		bw.name = "BeingBuilt"
		if not BuildingWorks.supplied(id) and (BuildingWorks.list[id].get("need", {}) as Dictionary).size() > 0:   # U2: until the building starts
			var cb: Button = field._button(box, str(BuildingWorks.cfg.words.call_off), str(BuildingWorks.cfg.words.call_off_tip), func():
				field.works_call_off(id)
				field.note = str(BuildingWorks.cfg.words.called_off)
				field.refresh(false))
			cb.name = "CallOff"
	# --- live goods L1b: while a good is shown on the map, what this house does with it, in words (the mark shows a number)
	var tw: PackedStringArray = field.track_trip_words(h.m, "house") if h.has("m") else PackedStringArray()
	if not tw.is_empty():
		var tl := _wrap(_label(box, "\n".join(tw), "text"))
		tl.name = "TrackWords"
	# --- the tabs
	var tabs := HBoxContainer.new()
	tabs.name = "Tabs"
	box.add_child(tabs)
	var tnames: Array = W("tabs")
	for i in tnames.size():
		var tb: Button = field._button(tabs, " %s " % str(tnames[i]), "", func():
			field.card_tab = i
			field._fill_picker())
		tb.name = "Tab%d" % i
		tb.flat = true
		tb.add_theme_font_size_override("font_size", 13)
		tb.add_theme_color_override("font_color", GameUI.col("heading") if i == tab else GameUI.col("quiet"))
		if i == tab:
			var u := StyleBoxFlat.new()
			u.bg_color = Color(0, 0, 0, 0)
			u.border_color = colour("frame")
			u.border_width_bottom = 2
			u.content_margin_left = 8
			u.content_margin_right = 8
			for st in ["normal", "hover", "pressed"]:
				tb.add_theme_stylebox_override(st, u)
	# --- the tab's body, in a scroll so the card always fits the screen
	var scroll := ScrollContainer.new()
	scroll.name = "CardBody"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	var body := VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 6)
	scroll.add_child(body)
	if tab == 0:
		_needs_tab(field, h, fams, level, top, body)
	elif tab == 1:
		_families_tab(field, h, fams, body)
	else:
		_function_tab(field, h, body)
	# --- the next level's cost, the ladder, automatic, Upgrade
	var fleet_blocked := false
	if level < top and Play.on:
		var cost: Dictionary = Towns.trim(field.upgrade_cost_in(tid, level + 1), tid) if Towns.on else field.upgrade_cost_in(tid, level + 1)
		var coin := int((Households.cfg.get("ladder", {}).get("coin", {}) as Dictionary).get(str(level + 1), 0)) if Households.ladder() else 0
		var fc: Dictionary = field.fleet_cost(str(h.get("use", "home")), level + 1)   # F3: the boatyard builds the leudo as part of the upgrade
		if int(fc.get("wood", 0)) > 0:
			cost = cost.duplicate()
			cost["wood"] = int(cost.get("wood", 0)) + int(fc.wood)
		coin += int(fc.get("coin", 0))
		var cbox := VBoxContainer.new()
		cbox.name = "CostBox"
		box.add_child(cbox)
		var ch := HBoxContainer.new()
		cbox.add_child(ch)
		_label(ch, str(W("cost_head")), "heading").size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_label(ch, str(W("cost_sub")), "quiet")
		var tiles := HBoxContainer.new()
		tiles.add_theme_constant_override("separation", 6)
		cbox.add_child(tiles)
		var b := Towns.book(tid)
		var short := PackedStringArray()
		for g in cost:
			var held := int(b.stock.get(g, 0))
			cost_tile(tiles, str(g), int(cost[g]), held)
			if held < int(cost[g]):
				short.append(str(g).replace("_", " "))
		if coin > 0:
			cost_tile(tiles, str(W("coin")), coin, int(b.purse))
			if int(b.purse) < coin:
				short.append(str(W("coin")))
		if not short.is_empty():
			_wrap(_label(cbox, str(W("short")) % " and ".join(short), "quiet", colour("bad"))).name = "Short"
		var fneeds: Array = field.fleet_needs(tid, str(h.get("use", "home")), level + 1)   # F3: the boats' requirements, red until met
		if not fneeds.is_empty() or not fc.is_empty():
			var FW: Dictionary = Trades.cfg.trades[str(h.get("use", "home"))].fleet.words
			var fbox := VBoxContainer.new()
			fbox.name = "FleetNeeds"
			cbox.add_child(fbox)
			_label(fbox, str(FW.needs_head), "heading")
			for n in fneeds:
				var nl := _label(fbox, ("✓  " if bool(n.met) else "✗  ") + str(n.words), "quiet", colour("good") if bool(n.met) else colour("bad"))
				nl.name = "Need_" + str(n.key)
				_wrap(nl)
				if not bool(n.met):
					fleet_blocked = true
			if not fc.is_empty():
				_wrap(_label(fbox, str(FW.build) % [int(fc.wood), int(fc.coin)], "quiet"))
	box.add_child(ladder(level, Households.top_level()))
	if level < top and Play.on:
		var auto := CheckBox.new()
		auto.name = "AutoUpgrade"
		auto.text = str(W("auto"))
		auto.tooltip_text = str(W("auto_tip"))
		auto.focus_mode = Control.FOCUS_NONE
		auto.button_pressed = Upgrades.auto
		auto.add_theme_color_override("font_color", GameUI.col("text"))
		auto.add_theme_font_size_override("font_size", int(GameUI.cfg.sizes.quiet))
		auto.add_theme_icon_override("unchecked", tick_icon(false))
		auto.add_theme_icon_override("checked", tick_icon(true))
		auto.add_theme_constant_override("h_separation", 8)
		auto.toggled.connect(func(v: bool):
			Upgrades.auto = v
			if field.up_btn:
				field.up_btn.text = " Upgrades automatic: %s " % ("on" if v else "off")
			if v:
				field.refresh(false)
			field._fill_picker())
		box.add_child(auto)
		var ub: Button = field._button(box, "", str(W("button_tip")), func():
			var why: String = field.approve_upgrade(id)
			if field.game_ui:
				field.game_ui.toast("The house moved up a level." if why == "" else why)
			field._fill_picker())
		ub.name = "UpgradeHouse"
		ub.alignment = HORIZONTAL_ALIGNMENT_CENTER
		GameUI.style_button(ub, ready and not fleet_blocked)
		if ready and fleet_blocked:                             # F3: a hard stop: the button cannot be pressed
			ub.text = " %s " % (str(W("button")) % (level + 1))
			ub.disabled = true
			ub.tooltip_text = "The fishing house's boats are not ready: see the red lines above."
		elif ready:
			ub.text = " %s " % (str(W("button")) % (level + 1))
		else:
			ub.text = " %s " % (str(W("button_wait")) % [level + 1, missing, "" if missing == 1 else "s"])
			ub.disabled = true
		ub.custom_minimum_size.y = 36


## The top family's needs in full, in reach and from the market; the families below only for what
## they miss (their needs are fewer, and most are the same); then what the next level brings.
static func _needs_tab(field, h: Dictionary, fams: Array, level: int, top: int, body: VBoxContainer) -> void:
	if fams.is_empty():
		_wrap(_label(body, field.house_lines(h), "text"))
		return
	var market: Array = C().market
	var hd := HBoxContainer.new()
	body.add_child(hd)
	var first: Dictionary = fams[0]
	for fam in fams:
		if int(fam.floor) < int(first.floor):
			first = fam
	_label(hd, str(W("needs_head")) % int(first.level), "heading").size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var got := 0
	for need in first.needs:
		got += 1 if bool(first.needs[need].met) else 0
	var tally := HBoxContainer.new()
	hd.add_child(tally)
	_label(tally, "%d / %d " % [got, first.needs.size()], "quiet")
	for part in [["in_reach", false], ["from_market", true]]:
		var rows := []
		for need in first.needs:
			if market.has(need) == bool(part[1]):
				rows.append(need)
		if rows.is_empty():
			continue
		_label(body, str(W(part[0])), "quiet").add_theme_font_size_override("font_size", 11)
		for need in rows:
			body.add_child(need_row(field, need, first.needs[need], h))
	for fam in fams:
		if int(fam.floor) == int(first.floor):
			continue
		var miss := []
		for need in fam.needs:
			if not bool(fam.needs[need].met):
				miss.append(need)
		var lh := HBoxContainer.new()
		body.add_child(lh)
		_label(lh, str(W("lower")) % [int(fam.floor) + 1, int(fam.level)], "text").size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var p := pips(fam.needs.size() - miss.size(), fam.needs.size())
		lh.add_child(p)
		if miss.is_empty():
			_label(body, "  " + str(W("lower_all")) % fam.needs.size(), "quiet", colour("good"))
		for need in miss:
			body.add_child(need_row(field, need, fam.needs[need], h))
	if level < top:
		_label(body, str(W("brings_head")) % (level + 1), "heading")
		var br: Array = W("brings")
		var now: Array = Households.cfg.levels[str(level)].needs
		var new_needs: Array = (Households.cfg.levels[str(level + 1)].needs as Array).filter(func(n): return not now.has(n))
		for i in br.size():
			var line := str(br[i])
			if line.contains("%s"):
				if new_needs.is_empty():
					continue
				line = line % ", ".join(PackedStringArray(field.need_words(new_needs)))
			_wrap(_label(body, "•  " + line, "quiet"))


## Each family: its rung, band and needs in a line; then the house's other facts (job, sea, stone).
static func _families_tab(field, h: Dictionary, fams: Array, body: VBoxContainer) -> void:
	var sorted := fams.duplicate()
	sorted.sort_custom(func(a, b): return int(a.floor) < int(b.floor))
	for fam in sorted:
		var lh := HBoxContainer.new()
		body.add_child(lh)
		_label(lh, str(W("family")) % [int(fam.floor) + 1, int(fam.level), str(fam.band).replace("_", " ")], "text").size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var met := 0
		for need in fam.needs:
			met += 1 if bool(fam.needs[need].met) else 0
		lh.add_child(pips(met, fam.needs.size()))
		var yes := PackedStringArray()
		var no := PackedStringArray()
		for need in fam.needs:
			(yes if bool(fam.needs[need].met) else no).append(str(field.need_words([need])[0]))
		if not yes.is_empty():
			_wrap(_label(body, "  has: " + ", ".join(yes), "quiet", colour("good")))
		if not no.is_empty():
			_wrap(_label(body, "  lacks: " + ", ".join(no), "quiet", colour("bad")))
	var facts: String = field.house_facts(h)
	if facts != "":
		_wrap(_label(body, facts, "quiet"))


## The functions this house can take, two to a row.
static func _function_tab(field, h: Dictionary, body: VBoxContainer) -> void:
	var grid := GridContainer.new()
	grid.columns = 2
	grid.name = "FunctionGrid"
	body.add_child(grid)
	for use in field.function_list():
		var why := Uses.can(h, use)
		var b := GameUI.style_button(field._button(grid, "", str(Uses.cfg.uses[use].tip), func(): field.choose_function(use)), use == str(h.get("use", "home")))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var short := str(Uses.cfg.uses[use].pick).get_slice(" (", 0).trim_prefix("A ").trim_prefix("An ")   # the bracket is in the tooltip
		b.text = " %s " % (short.left(1).to_upper() + short.substr(1))
		b.tooltip_text = str(Uses.cfg.uses[use].pick) + "\n" + b.tooltip_text
		b.clip_text = true
		b.custom_minimum_size.x = (float(C().width) - 8.0) * 0.5
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		GameUI.set_icon(b, str(GameUI.cfg.icons.jobs.get(use, "")), 30)
		if why != "":
			b.disabled = true
			b.tooltip_text = why + "\n" + b.tooltip_text
			if bool((Uses.cfg.get(use, {}) as Dictionary).get("needs_piazza", false)):   # O1: say why on the card itself
				var wl := _label(body, "%s: %s." % [short.left(1).to_upper() + short.substr(1), why], "quiet", colour("bad"))
				wl.name = "Why_" + use
				_wrap(wl)


## After the card is built: the body scrolls if the whole card would not fit between the top bar and
## the build bar.
## How much of the foot of the screen the house card leaves free (the toasts and the build bar).
static func bottom_reserve() -> float:
	return float(C().new.bottom_reserve) if is_new() else float(C().bottom_reserve)


static func fit(box: VBoxContainer, view_h: float) -> void:
	var scroll := box.find_child("CardBody", true, false) as ScrollContainer
	if scroll == null:
		return
	var body := scroll.get_child(0) as Control
	var want := body.get_combined_minimum_size().y
	var head := box.find_child("CardHead", true, false) as Control
	if is_new() and head != null:                             # v1.286: the new card's left column is as tall as the body may be, so
		var room2 := view_h - float(GameUI.cfg.sizes.bar_height) - 8.0 - bottom_reserve() - head.get_combined_minimum_size().y - 36.0   # it is left out of the sum
		scroll.custom_minimum_size.y = clampf(want, 60.0, maxf(60.0, room2))
		return
	var rest := box.get_combined_minimum_size().y - scroll.get_combined_minimum_size().y
	var room := view_h - float(GameUI.cfg.sizes.bar_height) - 8.0 - bottom_reserve() - rest - 24.0
	scroll.custom_minimum_size.y = clampf(want, 60.0, maxf(60.0, room))


## A bar: `have` of `want`, coloured by the share (good from 80%, amber from 50%, else bad).
static func bar(have: int, want: int) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(110, 10)
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var share := 1.0 if want <= 0 else clampf(float(have) / float(want), 0.0, 1.0)
	var fill := colour("good") if share >= 0.8 else (colour("pip_on") if share >= 0.5 else colour("bad"))
	var back := colour("tile_bg")
	var edge := colour("pip_off")
	c.draw.connect(func():
		c.draw_rect(Rect2(Vector2.ZERO, c.size), back)
		c.draw_rect(Rect2(Vector2.ZERO, Vector2(c.size.x * share, c.size.y)), fill)
		c.draw_rect(Rect2(Vector2.ZERO, c.size), edge, false, 1.0))
	return c


## A count tile: a label, a big number, a small "/ want", edged green when it is reached.
static func count_tile(parent: Control, nm: String, label: String, have: int, want: int) -> void:
	var p := PanelContainer.new()
	p.name = nm
	p.set_meta("have", have)
	var sb := StyleBoxFlat.new()
	sb.bg_color = colour("tile_bg")
	sb.border_color = colour("tile_ok") if want <= 0 or have >= want else colour("tile_short")
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(5)
	sb.set_content_margin_all(6)
	p.add_theme_stylebox_override("panel", sb)
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	p.add_child(v)
	_label(v, label, "quiet")
	var hb := HBoxContainer.new()
	v.add_child(hb)
	_label(hb, str(have), "heading", GameUI.col("text") if want <= 0 or have >= want else colour("bad"))
	if want > 0:
		_label(hb, "/ %d" % want, "quiet").size_flags_vertical = Control.SIZE_SHRINK_END
	parent.add_child(p)


## Issue 17 (v1.164): the town card at the well, in the house card's style: the town's level as a
## badge, a banner for the next level, its houses by level and its purse as tiles, each need as a bar
## of the families who have it, and what the next level still wants as short red lines.
static func well(field, tid: int, box: VBoxContainer) -> void:
	var cfg := C()
	var WW: Dictionary = cfg.well_words
	box.custom_minimum_size.x = float(cfg.width)
	box.add_theme_constant_override("separation", 8)
	var b := Towns.book(tid)
	var s: Dictionary = field.town_sum.get(tid, {})
	var counts: Dictionary = field.town_counts(tid)
	var kinds: Dictionary = field.town_kinds(tid)
	var lv := int(b.get("level", 1))
	var top := (Towns.cfg.town_levels.levels as Array).size()
	var card := VBoxContainer.new()
	card.name = "WellCard"
	card.add_theme_constant_override("separation", 8)
	box.add_child(card)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	card.add_child(head)
	var ps := float(cfg.portrait)
	var port := Control.new()
	port.custom_minimum_size = Vector2(ps + 6.0, ps + 6.0)
	head.add_child(port)
	var bg := Panel.new()
	var bsb := StyleBoxFlat.new()
	bsb.bg_color = colour("portrait_bg")
	bsb.set_corner_radius_all(6)
	bsb.border_color = colour("frame")
	bsb.set_border_width_all(1)
	bg.add_theme_stylebox_override("panel", bsb)
	bg.size = Vector2(ps, ps)
	port.add_child(bg)
	var pic := TextureRect.new()
	pic.texture = GameUI.icon("well")
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.position = Vector2(4, 4)
	pic.size = Vector2(ps - 8.0, ps - 8.0)
	port.add_child(pic)
	var badge := Label.new()
	badge.name = "LevelBadge"
	badge.text = " L%d " % lv
	badge.add_theme_font_size_override("font_size", 13)
	badge.add_theme_color_override("font_color", colour("badge_text"))
	var gsb := StyleBoxFlat.new()
	gsb.bg_color = colour("badge")
	gsb.set_corner_radius_all(9)
	badge.add_theme_stylebox_override("normal", gsb)
	badge.position = Vector2(ps - 22.0, ps - 14.0)
	port.add_child(badge)
	var names := VBoxContainer.new()
	names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	names.add_theme_constant_override("separation", 0)
	head.add_child(names)
	var title := _label(names, str(b.name) if str(b.name) != "" else str(WW.unnamed), "big")
	title.add_theme_font_size_override("font_size", int(GameUI.cfg.sizes.heading) + 5)
	var nf := int(s.get("families", 0))
	_wrap(_label(names, str(WW.sub) % [lv, top, Towns.level_name(lv), nf, "y" if nf == 1 else "ies"], "quiet"))
	var miss: Array = Towns.level_missing(lv + 1, counts, kinds) if lv < top else []
	var bkey := "banner_top" if lv >= top else ("banner_ready" if miss.is_empty() else "banner_wait")
	var btxt := str(WW.top) % lv if lv >= top else (str(WW.ready) % Towns.level_name(lv + 1) if miss.is_empty() else str(WW.missing) % [Towns.level_name(lv + 1), miss.size(), "" if miss.size() == 1 else "s"])
	var banner := PanelContainer.new()
	banner.name = "Banner"
	var bns := StyleBoxFlat.new()
	bns.bg_color = _arr_col(cfg[bkey][0])
	bns.border_color = _arr_col(cfg[bkey][1])
	bns.set_border_width_all(1)
	bns.set_corner_radius_all(5)
	bns.content_margin_left = 10
	bns.content_margin_right = 10
	bns.content_margin_top = 6
	bns.content_margin_bottom = 6
	banner.add_theme_stylebox_override("panel", bns)
	card.add_child(banner)
	_label(banner, btxt, "text", colour("banner_text"))
	var town_part := VBoxContainer.new()                       # the Town tab; plot_field adds the Piazza tab beside it
	town_part.name = "TownPart"
	town_part.add_theme_constant_override("separation", 8)
	card.add_child(town_part)
	card = town_part
	# houses by level, with what the next level wants
	var W: Dictionary = (Towns.cfg.town_levels.levels as Array)[mini(lv, top - 1)] if lv < top else {}
	var tiles := HBoxContainer.new()
	tiles.add_theme_constant_override("separation", 6)
	card.add_child(tiles)
	for k in [["l2", "level2", "L2+"], ["l3", "level3", "L3+"], ["l4", "level4", "L4+"], ["l5", "level5", "L5"]]:
		count_tile(tiles, "Count_" + str(k[0]), str(WW.houses) % str(k[2]), int(counts.get(k[0], 0)), int(W.get(k[1], 0)))
	var tiles2 := HBoxContainer.new()
	tiles2.add_theme_constant_override("separation", 6)
	card.add_child(tiles2)
	count_tile(tiles2, "Count_families", str(WW.families), int(counts.get("families", nf)), int(W.get("families", 0)))
	count_tile(tiles2, "Count_purse", str(WW.purse), int(b.purse), 0)
	count_tile(tiles2, "Count_stone", str(WW.stone), int(b.stock.get("stone", 0)), 0)
	if counts.has("piazza_area") and bool(Towns.cfg.piazza.counts):   # B3: the piazza space the town level is judged by
		var want_p := int(W.get("piazza", 0))
		var pl := _wrap(_label(card, Towns.piazza_words(counts) + ((" · the next level asks %d m²" % want_p) if want_p > 0 else ""), "quiet"))
		pl.name = "PiazzaTotal"
	# what the next level still wants, short
	for m in miss:
		_wrap(_label(card, "•  " + str(m), "quiet", colour("bad")))
	# A2: at the lowest level families take goods from the makers' doors; say which will need a stall one level up
	var door_goods := PackedStringArray()
	var door_places := PackedStringArray()
	for d in field.trade_by.get(tid, {}).get("doors", []):
		var has_stall := false
		for sv in field.services:
			if int(sv.get("town", 0)) == tid and Trades.cfg.stalls.has(str(sv.kind)) and str(Trades.cfg.stalls[str(sv.kind)].good) == str(d.good):
				has_stall = true
		var gn := str(Trades.cfg.goods[d.good].get("name", "firewood" if str(d.good) == "wood" else d.good))
		if not has_stall and not door_goods.has(gn):
			door_goods.append(gn)
			door_places.append("a " + str(Trades.cfg.goods[d.good].get("place", str(Trades.cfg.goods[d.good].from).trim_prefix("the "))))
	if not door_goods.is_empty():
		var dn := _wrap(_label(card, str(WW.get("door_note", "Families take %s straight from the makers' houses. From the next town level they buy at market: build %s first.")) % [" and ".join(door_goods), " and ".join(door_places)], "quiet", colour("pip_on")))
		dn.name = "DoorNote"
	# each need: the families who have it
	_label(card, str(WW.needs_head), "heading")
	var scroll := ScrollContainer.new()                        # fitted to the screen with fit(), as the house card's body
	scroll.name = "CardBody"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	card.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	for need in s.get("needs", {}):
		var have := int(s.needs[need][0])
		var want := int(s.needs[need][1])
		var row := HBoxContainer.new()
		row.name = "TownNeed_" + str(need)
		row.add_theme_constant_override("separation", 8)
		list.add_child(row)
		var ic := TextureRect.new()
		ic.custom_minimum_size = Vector2(22, 22)
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.texture = GameUI.icon(str(cfg.need_icons.get(need, "")))
		row.add_child(ic)
		var nw := str(field.need_words([need])[0]).get_slice(" (", 0)
		var nl := _label(row, nw.left(1).to_upper() + nw.substr(1), "quiet")
		nl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		nl.clip_text = true
		nl.custom_minimum_size.x = 60
		row.add_child(bar(have, want))
		var nums := _label(row, "%d/%d" % [have, want], "quiet")
		nums.custom_minimum_size.x = 48
		nums.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var extra := PackedStringArray()
	if int(b.food) > 0:
		extra.append(str(WW.food) % int(b.food))
	if int(b.due) > 0:
		extra.append(str(WW.due) % [int(b.due), "y" if int(b.due) == 1 else "ies"])
	var held := PackedStringArray()
	for id in b.get("perks", []):
		held.append(str(Towns.perk(str(id)).get("name", id)))
	extra.append(str(WW.perks) % [", ".join(held) if not held.is_empty() else str(WW.no_perks), int(b.get("points", 0))])
	_wrap(_label(card, "\n".join(extra), "quiet"))


## A1 (v1.183): the Market tab of the town card: one row for each good the town has a stall for, with
## the most its market may sell of it in a day. Market.gd has the rules; `again` is called after a change.
static func market(field, tid: int, parent: Control, again: Callable, m := "") -> void:
	var MW: Dictionary = C().well_words.market
	var b := Market.holder(Towns.book(tid), m)                # B2: m = "" the main piazza, or a piazzetta's key
	var day: Dictionary = field.trade_by.get(tid, {}).get("goods", {})
	var msold: Dictionary = field.trade_by.get(tid, {}).get("market_sold", {})
	var have := {}
	for sv in field.services:
		if int(sv.get("town", 0)) == tid and not sv.has("site") and Trades.cfg.stalls.has(str(sv.kind)) and Towns.market_of(sv.at, field.services) == m:
			have[str(Trades.cfg.stalls[str(sv.kind)].good)] = true
	_label(parent, str(MW.head) if m == "" else str(MW.head_pz), "heading")
	if have.is_empty():
		_wrap(_label(parent, str(MW.none) if m == "" else str(MW.none_pz), "quiet"))
		return
	for good in Market.goods():
		if not have.has(good):
			continue
		var gname := str(Trades.cfg.goods[good].get("name", good))
		var row := HBoxContainer.new()
		row.name = "Cap_" + str(good)
		row.add_theme_constant_override("separation", 6)
		parent.add_child(row)
		var ic := TextureRect.new()
		ic.custom_minimum_size = Vector2(28, 28)
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.texture = GameUI.icon(Market.stall_of(good))
		row.add_child(ic)
		var names := VBoxContainer.new()
		names.add_theme_constant_override("separation", 0)
		names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(names)
		_label(names, gname.left(1).to_upper() + gname.substr(1), "text")
		var sold := int(msold.get(m + "|" + str(good), 0))
		var held := int(day.get(good, {}).get("capped", 0)) if m == "" else 0
		_label(names, (str(MW.held) % [sold, held]) if held > 0 else (str(MW.sold) % sold), "quiet").clip_text = true
		var c := Market.cap(b, good)
		var less: Button = GameUI.style_button(field._button(row, " - ", str(MW.tip_less) % gname, func():
			Market.change(Market.holder(Towns.book(tid), m), good, -1)
			again.call()))
		less.name = "Less"
		var v := _label(row, str(MW.no_limit) if c < 0 else (str(MW.not_sold) if c == 0 else str(c)), "text", GameUI.col("quiet") if c < 0 else (colour("bad") if c == 0 else GameUI.col("text")))
		v.name = "Value"
		v.custom_minimum_size.x = 64
		v.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var more: Button = GameUI.style_button(field._button(row, " + ", str(MW.tip_more) % [gname, int(Market.cfg.first)], func():
			Market.change(Market.holder(Towns.book(tid), m), good, 1)
			again.call()))
		more.name = "More"
		var clr: Button = GameUI.style_button(field._button(row, " x ", str(MW.tip_clear) % gname, func():
			Market.clear(Market.holder(Towns.book(tid), m), good)
			again.call()))
		clr.name = "Clear"
		clr.disabled = c < 0
	_wrap(_label(parent, str(MW.note) if m == "" else str(MW.note_pz), "quiet"))
