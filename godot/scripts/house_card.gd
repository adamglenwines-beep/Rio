class_name HouseCard
extends RefCounted
## The town card at the well and the market's limits (issue 17, v1.164), in the style of the first house card (overnight 9,
## v1.163), and what the house card (house_card_new.gd) shares with them. Drawing only: it reads what the field already
## knows and lays it out. Every colour, size and word is in data/ui.json "house_card".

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


## The card's frame: the game's panel with a gold edge.
static func frame_style() -> StyleBoxFlat:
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


## After the card is built: the body scrolls if the whole card would not fit between the top bar and
## the build bar.
## How much of the foot of the screen the house card leaves free (the toasts and the build bar).
static func bottom_reserve() -> float:
	return float(C().new.bottom_reserve)


static func fit(box: VBoxContainer, view_h: float) -> void:
	var scroll := box.find_child("CardBody", true, false) as ScrollContainer
	if scroll == null:
		return
	var body := scroll.get_child(0) as Control
	var want := body.get_combined_minimum_size().y
	var head := box.find_child("CardHead", true, false) as Control
	if head != null:                                         # v1.286: the house card's left column is as tall as the body may be, so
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
