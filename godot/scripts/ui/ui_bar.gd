@abstract
extends "res://scripts/ui/ui_base.gd"
## The screen: the top bar (ARCH2, out of game_ui.gd). Its pictures and numbers, the clock and the speed buttons, the good that is tracked, and what it says under the mouse.
## Part of GameUI: see ui_base.gd.

var field: PlotField
var why_sign: WhySign                   # WHY2: over the free plots, while no home can be built
var light_sign: LightSign               # LH1
var _shares := {}                       # WHY2: need -> how many percent had it half a second ago
var version_text := ""
var bar_items := {}                     # id -> {"button", "value"}
var hover_panel: PanelContainer
var hover_box: VBoxContainer            # T1: the hover panel's lines
var bar_parts := {}                     # T1: id -> {"a": Label, "b": Label, "box": HBoxContainer}
var bar_facts := {}                     # T1: the facts the bar last showed (PlotField.bar_facts)
var _bar_cycle := {}                    # T1: id -> which place the next click on it goes to
var _hover_shown := ""
var hover_pin := false                  # pictures: the hover panel stays open without the mouse (--hover=)
var _hover_id := ""
var _hover_t := 0.0
var hint: HintView                       # HELP1: where it is done, once, when he has not got on
var menu: PanelContainer
var map_btn: Button                          # overnight 5: Map layers
var map_panel: PanelContainer
var menu_btn: Button
var speed_btns := {}                     # U1: the speed buttons in the top bar, by their names in data/play.json arrivals.speeds
var paused_lbl: Label
var clock_lbl: Label
var town_btn: Button                    # F1: which town the bar shows; FIT1: a click opens its panel
var next_btn: Button                    # FIT1: the next town
var fits := {}                          # FIT1: panel -> its FitScroll: it never reaches under the tool bar
var _door := Vector2.INF                # FIT1: where the well stands whose panel was opened by the town's name
var book := TownBookView.new()          # BOOK1: the town's book, and its button beside the date


## ---- Plan T1 (v1.201): the new top bar -------------------------------------------------------------

func _bar_style(b: Button) -> void:
	style_button(b)
	for state in ["normal", "hover", "pressed", "disabled", "focus"]:
		var sb: StyleBoxFlat = b.get_theme_stylebox(state).duplicate()
		sb.content_margin_left = float(TownBar.cfg.pad)
		sb.content_margin_right = float(TownBar.cfg.pad)
		sb.content_margin_top = 2
		sb.content_margin_bottom = 2
		b.add_theme_stylebox_override(state, sb)


## One item: a button holding its picture (or a few stand-in letters) and two numbers.
func _bar_item(row: Control, id: String) -> Button:
	var b := Button.new()
	_bar_style(b)
	b.name = "Bar_" + id
	var box := HBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 3)
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	b.add_child(box)
	var pic := icon(str(TownBar.cfg.icons.get(id, id)))
	if pic != null:
		var tr := TextureRect.new()
		tr.texture = pic
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.custom_minimum_size = Vector2(float(TownBar.cfg.icon), float(TownBar.cfg.icon))
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tr.name = "Icon"
		box.add_child(tr)
	else:                                                   # no picture yet (plan T2): a few letters stand in
		var st := style_label(Label.new(), "quiet")
		st.text = str(TownBar.cfg.stand_in.get(id, id.left(3).capitalize()))
		st.name = "StandIn"
		st.add_theme_color_override("font_color", col("heading"))
		box.add_child(st)
	var a := style_label(Label.new(), "text")
	a.name = "A"
	box.add_child(a)
	var b2 := style_label(Label.new(), "text")
	b2.name = "B"
	box.add_child(b2)
	bar_parts[id] = {"a": a, "b": b2, "box": box}
	bar_items[id] = b
	b.pressed.connect(func(): _bar_click(id))
	if track_key(id) != "":                                  # plan T3: a right-click shows the good on the map
		var mark := ColorRect.new()
		mark.name = "Tracked"
		mark.color = col("good")
		mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		mark.anchor_top = 1.0
		mark.anchor_bottom = 1.0
		mark.anchor_right = 1.0
		mark.offset_top = -3
		mark.visible = false
		b.add_child(mark)
		b.gui_input.connect(func(e: InputEvent):
			if e is InputEventMouseButton and e.pressed and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_RIGHT:
				Track.toggle(track_key(id))
				_track_show())
	b.mouse_entered.connect(func():
		if _hover_id != id:
			_hover_id = id
			_hover_t = 0.0)
	row.add_child(b)
	return b


func track_key(id: String) -> String:
	var key := ""
	if id in TownBar.cfg.materials:
		key = id
	elif cfg.production.bar_goods.has(id):
		key = bar_good(id)
	return key if Track.can(key) else ""


## TR1 (28 Dec 2026): the tip's line about the right-click: what it does now, so it changes when the good is tracked.
func track_tip(id: String) -> String:
	return str(Track.cfg.words.bar_tip_off if Track.good == track_key(id) else Track.cfg.words.bar_tip)

var track_banner: Label
var track_pick: HFlowContainer
var _track_seen := -1


## Plan T3: the bar, the banner and the Map layers picker follow the tracked good.
func _track_show() -> void:
	if _track_seen == Track.version and track_banner != null:
		return
	_track_seen = Track.version
	for id in bar_items:
		var b: Button = bar_items[id]
		if b.has_node("Tracked"):
			b.get_node("Tracked").visible = Track.good != "" and track_key(id) == Track.good
	for lb in hover_box.get_children():                       # TR1: the open tip says at once what the next right-click does
		if lb.has_meta("track"):
			lb.text = track_tip(str(lb.get_meta("track")))
	if track_banner == null:
		track_banner = style_label(Label.new(), "text")
		track_banner.name = "TrackBanner"
		track_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
		track_banner.z_index = -1                             # under the hover panels and screens
		track_banner.anchor_left = 0.5
		track_banner.anchor_right = 0.5
		track_banner.grow_horizontal = Control.GROW_DIRECTION_BOTH
		track_banner.offset_top = float(cfg.sizes.bar_height) + 8
		track_banner.add_theme_color_override("font_color", col("good"))
		track_banner.add_theme_color_override("font_outline_color", Color(0.08, 0.07, 0.06))
		track_banner.add_theme_constant_override("outline_size", 6)
		add_child(track_banner)
	track_banner.visible = Track.good != ""
	if Track.good != "":
		track_banner.text = str(Track.cfg.words.banner).replace("{good}", Records.name_of(Track.good).replace(" (placeholder)", ""))
	_track_key_show()
	if paused_lbl != null:
		paused_lbl.position.y = _under_track()
	_track_fill()

## X4 (25 Dec 2026): what the lines' colours mean, on a small plate under the words that name the good shown: "The carry is: easy, long, hard".
## Only while there is a line on the map. Words and sizes: data/track.json -> clear.key.
var track_key_plate: PanelContainer


func _track_key_show() -> void:
	var yes := TrackView.clearer() and Track.good != "" and track_banner != null and field != null and field.track_view != null and not (field.track_view.last.get("lines", []) as Array).is_empty()
	if track_key_plate == null:
		if not yes:
			return
		var K: Dictionary = Track.cfg.clear.key
		track_key_plate = PanelContainer.new()
		track_key_plate.name = "TrackKey"
		track_key_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
		track_key_plate.z_index = -1
		track_key_plate.anchor_left = 0.5
		track_key_plate.anchor_right = 0.5
		track_key_plate.grow_horizontal = Control.GROW_DIRECTION_BOTH
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.07, 0.10, 0.17, 0.88)
		sb.set_corner_radius_all(6)
		sb.content_margin_left = 12
		sb.content_margin_right = 12
		sb.content_margin_top = 3
		sb.content_margin_bottom = 4
		track_key_plate.add_theme_stylebox_override("panel", sb)
		var row := HBoxContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_theme_constant_override("separation", 7)
		track_key_plate.add_child(row)
		for what in ["text", "quick", "slow", "very_slow"]:
			if what != "text":
				var gap := Control.new()
				gap.custom_minimum_size.x = 4
				gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
				row.add_child(gap)
				var bar := ColorRect.new()
				var c: Array = Track.cfg.colours[what]
				bar.color = Color(c[0], c[1], c[2]).linear_to_srgb()   # (as the lines come out on the map)
				bar.custom_minimum_size = Vector2(K.bar[0], K.bar[1])
				bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
				bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
				row.add_child(bar)
			var lb := style_label(Label.new(), "quiet" if what == "text" else "text")
			lb.text = str(K[what])
			lb.add_theme_font_size_override("font_size", int(K.font))
			lb.mouse_filter = Control.MOUSE_FILTER_IGNORE
			row.add_child(lb)
		add_child(track_key_plate)
	track_key_plate.visible = yes
	track_key_plate.offset_top = track_banner.offset_top + track_banner.get_combined_minimum_size().y + 4.0


## Where the plate "Paused" hangs: under the top bar, or under the words and the key of a good shown on the map (it covered them).
func _under_track() -> float:
	var y := float(cfg.sizes.bar_height) + 8.0
	if field != null and field.deliver_view != null and field.deliver_view.is_open():   # O12: its own key hangs there
		return y + DeliverView.KEY_HIGH + 4.0
	if track_banner != null and track_banner.visible:
		y += track_banner.get_combined_minimum_size().y + 6.0
		if track_key_plate != null and track_key_plate.visible:
			y += track_key_plate.get_combined_minimum_size().y + 4.0
	return y


## The Map layers picker: a button for every good the towns have records of; the one shown is lit.
func _track_fill() -> void:
	if track_pick == null:
		return
	for c in track_pick.get_children():
		track_pick.remove_child(c)
		c.queue_free()
	var pick_keys := Records.keys(Towns.ids())
	if RealCarry.on and pick_keys.any(func(k): return Records.is_food(str(k))):
		pick_keys.push_front("food")                           # RC5: all food at once
	for key in pick_keys:
		var k := str(key)
		if not Track.can(k):
			continue
		var b := style_button(Button.new(), k == Track.good)
		b.name = "Track_" + k
		b.text = Records.name_of(k).replace(" (placeholder)", "")
		b.focus_mode = Control.FOCUS_NONE
		if icon(Track.icon_of(k)) != null:                  # live goods L1: the good's own picture (fish only for fish)
			set_icon(b, Track.icon_of(k), int(cfg.icons.bar))
		b.pressed.connect(func():
			Track.toggle(k)
			_track_show())
		track_pick.add_child(b)


func _bar_row(row: HBoxContainer) -> void:
	row.add_theme_constant_override("separation", int(TownBar.cfg.gap))
	var ver := style_label(Label.new(), "quiet")
	ver.text = version_text.split(" · ")[0]
	ver.name = "Version"
	ver.tooltip_text = version_text
	ver.mouse_filter = Control.MOUSE_FILTER_STOP
	row.add_child(ver)
	var left := HBoxContainer.new()
	left.name = "Left"
	left.alignment = BoxContainer.ALIGNMENT_END
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_theme_constant_override("separation", int(TownBar.cfg.gap))
	row.add_child(left)
	for id in TownBar.cfg.left:
		for one in (TownBar.cfg.boats if id == "boats" else [id]):
			_bar_item(left, str(one))
	town_btn = _button(row, "", "", town_door)              # FIT1: the name opens the town's own panel; the arrow beside it goes to the next town
	town_btn.name = "Bar_town"
	town_btn.custom_minimum_size = Vector2(float(TownBar.cfg.plate_width), 0)
	town_btn.clip_text = true
	town_btn.add_theme_color_override("font_color", col("heading"))
	town_btn.add_theme_color_override("font_hover_color", col("heading"))
	town_btn.add_theme_color_override("font_disabled_color", col("heading"))
	for state in ["normal", "hover", "pressed", "disabled", "focus"]:
		var sb: StyleBoxFlat = town_btn.get_theme_stylebox(state).duplicate()
		sb.border_color = col("accent")
		sb.set_border_width_all(1)
		town_btn.add_theme_stylebox_override(state, sb)
	bar_items["town"] = town_btn
	town_btn.mouse_entered.connect(func():
		if _hover_id != "town":
			_hover_id = "town"
			_hover_t = 0.0)
	next_btn = _button(row, "›", str(TownBar.cfg.words.next_town), func():
		var with_panel := field.picker.visible and _door != Vector2.INF
		if with_panel:
			field.close_picker()
		field.show_town(Towns.next_active(), true)
		if with_panel:                                       # (the town's own panel stays open and shows the next one)
			town_door())
	next_btn.name = "Bar_next_town"
	next_btn.visible = false
	_bar_style(next_btn)
	next_btn.add_theme_color_override("font_color", col("heading"))
	var right := HBoxContainer.new()
	right.name = "Right"
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", int(TownBar.cfg.gap))
	row.add_child(right)
	for id in TownBar.cfg.right:
		_bar_item(right, str(id))
	menu_btn = _button(row, "Menu", "New game, saving, Test tools, the reach view, the keys.", func():
		if menu.visible:
			menu.visible = false
		else:
			open_menu())
	_bar_style(menu_btn)
	map_btn = _button(row, "Map", "Map layers: tick what the map shows (resource spots, springs, reach rings, boat courses), or pick a good to show on the map. Zoomed out, a round icon shows at every resource spot; hover one for its name.", func():
		map_panel.visible = not map_panel.visible
		if map_panel.visible:
			_track_fill())
	map_btn.name = "MapLayersButton"
	_bar_style(map_btn)

## U1: the clock and the speed of the game, on a small plate of their own that hangs from the bar's right end: in a big town the bar itself is
## full, and four buttons more pushed Menu and Map off the screen.
var clock_plate: PanelContainer
var tuna_pic: TextureRect
var rough_pic: TextureRect               # ROUGH1: a small red flag beside the season when a rough sea is coming, or here
var coming: ComingRow


func _clock_plate() -> void:
	clock_plate = PanelContainer.new()
	clock_plate.name = "ClockPlate"
	clock_plate.anchor_left = 1.0
	clock_plate.anchor_right = 1.0
	clock_plate.offset_top = float(cfg.sizes.bar_height)
	clock_plate.offset_right = -12
	clock_plate.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	clock_plate.custom_minimum_size = Vector2(0, float(cfg.speed.plate))
	var sb := panel_style()
	sb.corner_radius_top_left = 0
	sb.corner_radius_top_right = 0
	sb.content_margin_top = 2
	sb.content_margin_bottom = 4
	sb.content_margin_right = 6
	clock_plate.add_theme_stylebox_override("panel", sb)
	add_child(clock_plate)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	clock_plate.add_child(row)
	book.make_button(row)                                    # BOOK1: what happened, beside the day it is
	clock_lbl = style_label(Label.new(), "quiet")
	clock_lbl.name = "Clock"
	row.add_child(clock_lbl)
	tuna_pic = TextureRect.new()                             # TUNA1: a small tuna beside the season while they run
	tuna_pic.name = "TunaRun"
	tuna_pic.texture = icon("tuna")
	tuna_pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tuna_pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tuna_pic.custom_minimum_size = Vector2.ONE * float(cfg.speed.tuna)
	tuna_pic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tuna_pic.mouse_filter = Control.MOUSE_FILTER_STOP
	tuna_pic.visible = false
	row.add_child(tuna_pic)
	rough_pic = tuna_pic.duplicate()
	rough_pic.name = "RoughSea"
	rough_pic.texture = CardKit.mark("flag", "bad", int(cfg.speed.tuna))
	row.add_child(rough_pic)
	_speed_row(row)
	coming = ComingRow.add(row, self)                        # COMING1: what is coming, left of the clock


## U1: the speed of the game: pause, 1x, 5x, 10x. The one in use is lit.
func _speed_row(row: Control) -> void:
	var S: Dictionary = cfg.speed
	var box := HBoxContainer.new()
	box.name = "Speed"
	box.add_theme_constant_override("separation", int(S.gap))
	row.add_child(box)
	for id in S.order:
		var sid := str(id)
		var tip := str(S.tips[sid])
		if "%s" in tip:
			tip = tip % _span(GameClock.day() / GameClock.times(sid))
		var b := _button(box, str(S.words[sid]), tip, func():
			if sid == "paused":
				field.pause_or_go()
			else:
				field.set_speed(sid))
		b.name = "Speed_" + sid
		b.custom_minimum_size = Vector2(float(S.width), 0)
		if str(S.words[sid]) == "":                             # the pause sign is drawn: not every font has one
			b.draw.connect(func():
				var h := roundf(b.size.y * 0.42)
				for x in [-4.0, 4.0]:
					b.draw_rect(Rect2(roundf(b.size.x * 0.5 + x - 1.5), roundf((b.size.y - h) * 0.5), 3.0, h), b.get_theme_color("font_color")))
		speed_btns[sid] = b
	paused_lbl = style_label(Label.new(), "heading")
	paused_lbl.name = "Paused"
	paused_lbl.text = str(S.paused)
	paused_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	paused_lbl.add_theme_stylebox_override("normal", panel_style(true))
	paused_lbl.visible = false
	add_child(paused_lbl)
	speed_show(true)


## So many real seconds in words.
static func _span(seconds: float) -> String:
	var n := int(round(seconds))
	if n < 90:
		return "%d seconds" % n
	return ("%d minutes" % int(round(n / 60.0))) if absf(n / 60.0 - round(n / 60.0)) < 0.1 else ("%.1f minutes" % (n / 60.0))

## U1: light the button of the speed in use.
var _speed_lit := ""


func speed_show(afresh := false) -> void:
	if speed_btns.is_empty() or (_speed_lit == Growth.speed and not afresh):
		return
	_speed_lit = Growth.speed
	for sid in speed_btns:
		var b: Button = speed_btns[sid]
		var on: bool = sid == Growth.speed
		style_button(b, on)
		for state in ["normal", "hover", "pressed", "disabled", "focus"]:
			var sb: StyleBoxFlat = b.get_theme_stylebox(state)
			sb.content_margin_left = 4
			sb.content_margin_right = 4
			sb.content_margin_top = 2
			sb.content_margin_bottom = 2
			if on:
				sb.bg_color = col("accent")
		if on:                                                   # dark words on the lit button
			for k in ["font_color", "font_hover_color", "font_pressed_color"]:
				b.add_theme_color_override(k, col("panel"))
		b.queue_redraw()
	paused_lbl.visible = GameClock.paused() and not has_node("StartScreen")   # (START1: under that screen the clock stands still by itself)
	if paused_lbl.visible:
		paused_lbl.reset_size()
		paused_lbl.position = Vector2((get_viewport().get_visible_rect().size.x - paused_lbl.size.x) * 0.5, _under_track())


func _bar_set(id: String, a: String, b := "", a_col := "text", b_col := "good", shown := true) -> void:
	var P: Dictionary = bar_parts[id]
	var btn: Button = bar_items[id]
	var now := [a, b, col(a_col), col(b_col), shown]          # FPS2: (written only when something in it is new: each colour given anew makes the whole bar measure itself again)
	if P.get("was") == now:
		return
	P["was"] = now
	_bar_new = true
	btn.visible = shown
	(P.a as Label).text = a
	(P.a as Label).add_theme_color_override("font_color", col(a_col))
	(P.b as Label).text = b
	(P.b as Label).visible = b != ""
	(P.b as Label).add_theme_color_override("font_color", col(b_col))
	btn.custom_minimum_size = Vector2((P.box as HBoxContainer).get_combined_minimum_size().x + 2.0 * float(TownBar.cfg.pad), 0)

var _bar_new := true                       # something in the bar has changed since it was last fitted
var _bar_for := []


func _bar_update() -> void:
	_bar_ask()
	_bar_people()
	_bar_needs()
	_bar_goods()


func _bar_ask() -> void:
	bar_facts = field.bar_facts(Towns.active)


func _bar_people() -> void:
	var F := bar_facts
	if F.is_empty():                                           # (another town was chosen in between: it is asked anew)
		return
	var tb := Towns.book()
	var many := Towns.ids().size() > 1
	town_btn.visible = bool(tb.placed)
	town_btn.text = "%s  ·  %d" % [str(tb.name) if str(tb.name) != "" else "The town", int(F.level.level)]
	if int(F.level.points) > 0:
		town_btn.text += "  +%d" % int(F.level.points)
	next_btn.visible = many and town_btn.visible
	var f: Dictionary = F.families
	_bar_set("families", str(int(f.total)), str(int(f.free)), "text", "good" if int(f.free) > 0 else "quiet")
	var room := int(F.room.room)
	_bar_set("room", str(room), "", "short" if room <= 0 or not (F.get("homes", {}) as Dictionary).is_empty() else "text")
	var c: Dictionary = F.carriers
	var want := int(c.waiting) > 0
	_bar_set("porters", str(int(c.porters[0])), "/%d" % int(c.porters[1]), "short" if int(c.porters[0]) <= 0 and want else "good", "quiet", bool(c.on))
	_bar_set("mules", str(int(c.mules[0])), "/%d" % int(c.mules[1]), "short" if int(c.mules[0]) <= 0 and want and int(c.mules[1]) > 0 else ("good" if int(c.mules[0]) > 0 else "quiet"), "quiet", bool(c.on))
	var have := {}
	for k in F.boats.list:
		have[str(k.kind)] = k
	for kind in TownBar.cfg.boats:
		if have.has(kind):
			_bar_set(str(kind), str(int(have[kind].free)), "/%d" % int(have[kind].total), "good" if int(have[kind].free) > 0 else "quiet", "quiet")
		else:
			_bar_set(str(kind), "", "", "text", "quiet", false)


func _bar_needs() -> void:
	Approval.ready()
	WhyGo.ready()
	if int(_shares.get("town", -1)) != Towns.active:
		_shares = {"town": Towns.active}
	var told := false
	var ap := int(field.shown_approval().score)
	_bar_set("approval", "%d%%" % ap, "", "short" if ap < int(Approval.cfg.low) else "text")
	for need in cfg.needs:
		if Households.drops(str(need)):                            # HEATHEN1
			_bar_set(str(need), "", "", "text", "quiet", false)
			continue
		var share := _need_share(need)
		var soon := false
		var sure := share                                          # (what the note about a fall goes by: a promise that ends is no fall)
		if str(need) == "food" and share >= 0.0:                   # GOAL1: what lies in the larders counts too; "~" = a part of it is only promised, before the first catch
			var home: Array = field.food_at_home(Towns.active)
			share += float(home[0]) / float(_need_count("food")[1])
			soon = int(home[1]) > 0
			sure = share - float(home[1]) / float(_need_count("food")[1])
		var pct := int(round(share * 100.0))
		var firm := int(round(sure * 100.0))
		var have := int(round(sure * float(_need_count(str(need))[1])))   # (families that have it: a newcomer without it is no fall)
		if share >= 0.0 and int(_shares.get(need, 0)) - firm >= int(WhyGo.cfg.fell_by) and have < int(_shares.get(str(need) + " n", 0)):   # WHY2: food fell from 80% to 0% without a word
			var L := WhyGo.need(field, Towns.active, str(need))
			if not L.is_empty() and not told:                      # (one line at a time: the first of the needs that fell)
				told = true
				toast(str(WhyGo.cfg.words.fell) % [str(HomeFacts.need_name(str(need))), int(_shares[need]), firm, str(L.words)])
		_shares[need] = firm
		_shares[str(need) + " n"] = have
		_bar_set(str(need), "–" if share < 0.0 else "%s%d%%" % ["~" if soon else "", pct], "", "short" if share >= 0.0 and share < float(cfg.low_need) else ("quiet" if soon else "text"))


func _bar_goods() -> void:
	var F := bar_facts
	if F.is_empty():
		return
	if bar_parts.has("goods"):                                # TB1: of how many of the goods families use up some went without on the last day
		var used: Array = field.used_goods(Towns.active)
		var few: int = used.filter(func(g): return bool(g.short)).size()
		_bar_set("goods", str(few) if few > 0 else "", "", "short", "quiet", not used.is_empty())
	var ch := int(F.coin.change)
	_bar_set("coin", TownBar.short(int(F.coin.purse)), TownBar.signed(ch) if ch != 0 else "", "text", "good" if ch > 0 else "short")
	for g in TownBar.cfg.materials:
		var m: Dictionary = F.materials[g]
		_bar_set(str(g), TownBar.short(int(m.spare)), "", "short" if int(m.spare) <= 0 else "text")
	if why_sign == null:                                      # WHY2: the sign over the free plots
		why_sign = WhySign.new()
		why_sign.ui = self
		add_child(why_sign)
		move_child(why_sign, 0)
	why_sign.tell(F.get("homes", {}))
	if light_sign == null:                                    # LH1: the sign over a lighthouse nobody keeps
		light_sign = LightSign.new()
		light_sign.ui = self
		add_child(light_sign)
		move_child(light_sign, 0)
	light_sign.look()
	var ns: int = (F.stuck as Array).size()
	_bar_set("stuck", str(ns), "", "short", "quiet", ns > 0)
	if not is_inside_tree():                                   # (a load is putting this screen away)
		return
	var as_ := [town_btn.text, town_btn.visible, next_btn.visible, get_viewport().get_visible_rect().size]
	if _bar_new or as_ != _bar_for:
		_bar_for = as_
		_bar_new = false
		_bar_fit()


## REV1 (28 Dec 2026): a big town with boats of every kind and thousands in store has more in its bar than the screen is wide, and Map was cut off at the edge: the pictures move closer
## together then, as far as is needed, and after that the name plate gets shorter.
func _bar_fit() -> void:
	var row := town_btn.get_parent() as HBoxContainer
	var sb := (row.get_parent() as Control).get_theme_stylebox("panel")
	var room: float = get_viewport().get_visible_rect().size.x - sb.get_margin(SIDE_LEFT) - sb.get_margin(SIDE_RIGHT)
	var wide := maxf(float(TownBar.cfg.plate_width), ceilf(town_btn.get_theme_font("font").get_string_size(town_btn.text, HORIZONTAL_ALIGNMENT_LEFT, -1, town_btn.get_theme_font_size("font_size")).x
		+ town_btn.get_theme_stylebox("normal").get_minimum_size().x) + 4.0)      # FIT1: "+2" at its end, the points still to give away, was cut off
	town_btn.custom_minimum_size.x = wide
	for gap in range(int(TownBar.cfg.gap), -1, -1):
		for box in [row, row.get_node("Left"), row.get_node("Right")]:
			if (box as Control).get_theme_constant("separation") != gap:
				(box as Control).add_theme_constant_override("separation", gap)
		if row.get_combined_minimum_size().x <= room:
			return
	town_btn.custom_minimum_size.x = maxf(float(TownBar.cfg.plate_least), wide - (row.get_combined_minimum_size().x - room))


## A click on a number: the camera goes to the cause, or the production screen opens.
func _bar_click(id: String) -> void:
	var F := bar_facts
	if F.is_empty():
		return
	var places := []
	var words := ""
	if id == "families" and not (F.families.free_at as Array).is_empty():
		places = F.families.free_at
		words = "A family with no trade lives here."
	elif id in TownBar.cfg.boats and dock_door():               # FIT1
		return
	elif id in TownBar.cfg.boats:
		places = [F.boats.at]
		words = "The town's boats."
	elif id == "stuck":
		for s in F.stuck:
			if s.has("at"):
				places.append(s.at)
		if not places.is_empty():
			var k: int = int(_bar_cycle.get(id, 0)) % places.size()
			var n := 0
			for s in F.stuck:
				if s.has("at"):
					if n == k:
						words = str(s.words)
						var to: Dictionary = s.get("go", WhyGo.entry(field, Towns.active, s.of) if s.has("of") else {})   # WHY2
						if not to.is_empty():
							_bar_cycle[id] = k + 1
							_why_go(to, words)
							return
					n += 1
	elif id in TownBar.cfg.materials or id == "coin" or cfg.production.bar_goods.has(id):
		hover_panel.visible = false
		_hover_id = ""
		production.open((bar_good(id) if cfg.production.bar_goods.has(id) else id))
		return
	if places.is_empty():
		return
	var i: int = int(_bar_cycle.get(id, 0)) % places.size()
	_bar_cycle[id] = i + 1
	_bar_go(places[i], words)


## FIT1: the town's name opens the town's own panel, at the left, where the house cards stand; once more puts it away. The view stays where it is.
func town_door() -> void:
	_hover_off()
	if field.picker.visible and _door != Vector2.INF and field.picker_box.find_child("WellCard", true, false) != null:
		field.close_picker()
		return
	for s in field.services:
		if Towns.is_well(str(s.kind)) and int(s.get("town", 0)) == Towns.active:
			_door_open(s)
			_door = s.at
			return


## FIT1: the boats' numbers open the dock window, on its page Boats: the dock nearest to what one looks at. False = the town has no dock.
func dock_door() -> bool:
	var best = field._dock_of(Towns.active)
	if best == null or not field.is_dock_card(best):
		return false
	_hover_off()
	if field.picker.visible and field.picker_box.has_node("DockCard"):
		field.close_picker()
		return true
	var here := Vector2(field.cam.target.x, field.cam.target.z)
	for s in field.services:
		if field.is_dock_card(s) and int(s.get("town", 0)) == Towns.active and here.distance_to(s.at) < here.distance_to(best.at):
			best = s
	field.dock_tab = "boats"
	_door_open(best)
	return true


func _door_open(s: Dictionary) -> void:
	if field.tool != "select":
		field.set_tool("select")
	field.picked = null
	field.well_tab = 0
	field.note = ""
	field._fill_service_popup(s)


func _hover_off() -> void:
	hover_panel.visible = false
	_hover_id = ""
	_hover_shown = ""


## WHY2: a click on a line that says why: the camera goes to what can mend it, or the right tool is in hand.
func _why_go(to: Dictionary, words: String) -> void:
	hover_panel.visible = false
	_hover_id = ""
	_hover_shown = ""
	if words != "":
		toast(words)
	WhyGo.go(field, to)


## The same for a need of the town's: what holds it back for the most families. [] = nobody goes without, or it is not known.
func why_lines(need: String) -> Array:
	var L := WhyGo.need(field, Towns.active, need)
	if L.is_empty():
		return []
	var out := {"text": str(WhyGo.cfg.family if int(L.n) == 1 else WhyGo.cfg.families) % ([L.words] if int(L.n) == 1 else [int(L.n), L.words]), "kind": "short"}
	if not (L.go as Dictionary).is_empty():
		out["go"] = L.go
	return [out]


func _bar_go(at: Vector2, words: String) -> void:
	if field.jump_to.is_valid():
		field.jump_to.call(at)
	if words != "":
		toast(words)
	hover_panel.visible = false
	_hover_id = ""
	_hover_shown = ""


func bar_lines(id: String) -> Array:
	if id == "food" and bool(TownBar.cfg.get("food_cols", 0)):   # live goods L1b: the short food panel
		var fl: Array = field.food_panel_lines(Towns.active)
		fl.append_array(why_lines(id))                           # WHY2
		if cfg.production.bar_goods.has(id):
			fl.append({"text": str(TownBar.cfg.words.to_production), "kind": "quiet", "open": bar_good(id)})
		if track_key(id) != "":
			fl.append({"text": track_tip(id), "kind": "quiet", "track": id})
		return fl
	if id == "goods":                                       # TB1: everything families use up that is neither food nor firewood
		return [{"text": str(TownBar.cfg.words.goods_head), "kind": "heading"}, {"text": "", "kind": "foods", "foods": field.used_goods(Towns.active), "hint": str(TownBar.cfg.goods_pick)}]
	if id in ["approval"] + Array(cfg.needs):               # these keep their words from before v1.201
		var out := [{"text": detail(id), "kind": "text"}]
		if id == "approval":                                  # WHY2
			var no: Dictionary = bar_facts.get("homes", {})
			if not (no.get("go", {}) as Dictionary).is_empty():
				out.append({"text": WhyGo.button(no.go), "kind": "short", "go": no.go})
			elif field.shown_room() <= 0 and field.shown_waiting() <= 0 and not field.plots.paths.is_empty() and PlotDraw.on():
				out.append({"text": str(WhyGo.cfg.words.draw_plots), "kind": "short", "go": {"do": "plots"}})
		else:
			out.append_array(why_lines(id))
		if id == "fuel":                                      # TB1: how much firewood there is and how much a day takes
			out.append({"text": "", "kind": "foods", "foods": field.used_goods(Towns.active, true), "hint": ""})
		if cfg.production.bar_goods.has(id):
			out.append({"text": str(TownBar.cfg.words.to_production), "kind": "quiet", "open": bar_good(id)})
		if track_key(id) != "":
			out.append({"text": track_tip(id), "kind": "quiet", "track": id})
		return out
	var lines := TownBar.lines(id, bar_facts, _of_town(), str(Towns.book().name))
	if track_key(id) != "":                                  # plan T3
		lines.append({"text": track_tip(id), "kind": "quiet", "track": id})
	return lines


## F1: the food panel's marks follow what is tracked.
func _food_marks() -> void:
	for cell in hover_box.find_children("Food_*", "", true, false):
		var tm := cell.get_node_or_null("Tracked")
		if tm:
			tm.visible = Track.good == str(cell.name).trim_prefix("Food_")


func _bar_fill_hover(id: String) -> void:
	for ch in hover_box.get_children():
		hover_box.remove_child(ch)
		ch.queue_free()
	var w := float(TownBar.cfg.hover_width)
	var n := 0
	for l in bar_lines(id):
		if l.has("of"):                                        # WHY2: only now, as the box opens
			var to_ := WhyGo.entry(field, Towns.active, l.of)
			if not to_.is_empty():
				l["go"] = to_
		var kind := str(l.get("kind", "text"))
		var colour := col(kind if kind in ["good", "short", "quiet", "heading"] else "text")
		if kind == "foods":                                   # live goods L1b: each food's picture and number, two columns, the name on hover
			var grid := GridContainer.new()
			grid.name = "Foods"
			grid.columns = 1 if l.has("hint") else int(TownBar.cfg.food_cols)   # (TB1: a good with its own line beside it takes the whole width)
			grid.add_theme_constant_override("h_separation", 18)
			grid.add_theme_constant_override("v_separation", 6)
			var isz := float(TownBar.cfg.food_icon)
			for g in l.foods:
				var cell := HBoxContainer.new()
				cell.name = "Food_" + str(g.key)
				cell.tooltip_text = str(g.name)
				cell.mouse_filter = Control.MOUSE_FILTER_PASS
				cell.add_theme_constant_override("separation", 8)
				var pic := TextureRect.new()
				pic.texture = icon(Track.icon_of(str(g.key)))
				pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				pic.custom_minimum_size = Vector2(isz, isz)
				pic.tooltip_text = str(g.name)
				cell.add_child(pic)
				var num := style_label(Label.new(), "text")
				num.text = str(int(g.n))
				num.tooltip_text = str(g.name)
				num.mouse_filter = Control.MOUSE_FILTER_PASS
				num.custom_minimum_size = Vector2(44, 0)
				cell.add_child(num)
				if g.has("line"):                                  # TB1: (a picture alone does not tell wine from oil, and luxuries have none yet)
					var called := style_label(Label.new(), "text")
					called.text = str(g.name)
					called.mouse_filter = Control.MOUSE_FILTER_PASS
					called.custom_minimum_size = Vector2(110, 0)
					cell.add_child(called)
				if g.has("line") and int(g.line.needed) > 0:
					var per := style_label(Label.new(), "text")
					per.name = "Needed"
					per.text = str(g.line.text)
					per.add_theme_color_override("font_color", col(str(g.line.kind)))
					per.mouse_filter = Control.MOUSE_FILTER_PASS
					cell.add_child(per)
				var gk := str(g.key)                             # F1: a right-click shows this food on the map
				if Track.can(gk):
					cell.gui_input.connect(func(e: InputEvent):
						if e is InputEventMouseButton and e.pressed and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_RIGHT:
							Track.toggle(gk)
							_track_show()
							_food_marks())
					var tm := ColorRect.new()                      # the tracked one is marked, as on the bar
					tm.name = "Tracked"
					tm.color = col("good")
					tm.mouse_filter = Control.MOUSE_FILTER_IGNORE
					tm.custom_minimum_size = Vector2(4, isz)
					tm.visible = Track.good == gk
					cell.add_child(tm)
				grid.add_child(cell)
			hover_box.add_child(grid)
			if l.has("under"):                                 # TB1: what a day takes of all of them
				var under := style_label(Label.new(), "text")
				under.name = "Needed"
				under.text = str(l.under.text)
				under.add_theme_color_override("font_color", col(str(l.under.kind)))
				hover_box.add_child(under)
			n += 1
			if str(l.get("hint", "-")) == "":
				continue
			var hint := style_label(Label.new(), "quiet")      # F1: say so
			hint.name = "FoodPickHint"
			hint.text = str(l.get("hint", TownBar.cfg.get("food_pick", "Right-click a food to show it on the map.")))
			hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			hint.custom_minimum_size = Vector2(w, 0)
			hover_box.add_child(hint)
			continue
		if l.has("at") or l.has("open") or l.has("go"):
			var b := Button.new()
			style_button(b)
			b.text = str(l.text) + (str(WhyGo.cfg.arrow) if l.has("go") else "")
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			b.custom_minimum_size = Vector2(w, 0)
			b.name = "Line_%d" % n
			b.add_theme_color_override("font_color", colour)
			b.add_theme_color_override("font_hover_color", colour)
			b.tooltip_text = str(TownBar.cfg.words.to_place if l.has("at") else TownBar.cfg.words.to_production)
			if l.has("go"):                                        # WHY2
				var to: Dictionary = l.go
				var said := str(l.text) if l.has("at") else ""
				b.tooltip_text = str(WhyGo.cfg.words.tip)
				b.pressed.connect(func(): _why_go(to, said))
			elif l.has("at"):
				var at: Vector2 = l.at
				var words := str(l.text).strip_edges()
				b.pressed.connect(func(): _bar_go(at, words))
			else:
				var good := str(l.open)
				b.pressed.connect(func():
					hover_panel.visible = false
					_hover_id = ""
					_hover_shown = ""
					production.open(good))
			hover_box.add_child(b)
		else:
			var lb := style_label(Label.new(), kind if kind in ["quiet", "heading"] else "text")
			lb.text = str(l.text)
			lb.add_theme_color_override("font_color", colour)
			lb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			lb.custom_minimum_size = Vector2(w, 0)
			lb.name = "Line_%d" % n
			if l.has("track"):
				lb.set_meta("track", str(l.track))
			hover_box.add_child(lb)
		n += 1
	NewTime.weekly_tree(hover_box)                           # TB1: (a sunrise is a week: said at once, not half a second later)

var _mouse := Vector2(-1, -1)             # where the mouse last was, from its own events


## The hover panel: it opens under the item after a short wait and stays while the mouse is on the item or
## on the panel, so its lines can be clicked.
func _bar_hover(delta: float) -> void:
	if _hover_id == "":
		return
	var b: Button = bar_items[_hover_id]
	var mp := _mouse
	var keep := float(TownBar.cfg.keep)
	var on_item := b.is_visible_in_tree() and b.get_global_rect().grow(2.0).has_point(mp)
	var on_panel := hover_panel.visible and hover_panel.get_global_rect().grow(keep).has_point(mp)
	var between := hover_panel.visible and mp.y <= hover_panel.global_position.y and mp.y >= b.global_position.y and absf(mp.x - (b.global_position.x + b.size.x * 0.5)) < b.size.x * 0.5 + keep
	if not on_item and not on_panel and not between and not hover_pin:
		hover_panel.visible = false
		_hover_id = ""
		_hover_shown = ""
		return
	_hover_t += delta
	if _hover_t < float(cfg.hover_delay) or _hover_shown == _hover_id or bar_facts.is_empty():
		return
	_hover_shown = _hover_id
	_bar_fill_hover(_hover_id)
	hover_panel.visible = true
	hover_panel.reset_size()
	var view := get_viewport().get_visible_rect().size
	var x := clampf(b.global_position.x + b.size.x * 0.5 - hover_panel.size.x * 0.5, 8.0, view.x - hover_panel.size.x - 8.0)
	hover_panel.position = Vector2(x, float(cfg.sizes.bar_height) + 6.0)
	(fits[hover_panel] as FitScroll).scroll_vertical = 0
	_fit_panels()
