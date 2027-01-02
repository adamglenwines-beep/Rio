class_name GameUI
extends "res://scripts/ui/ui_menu.gd"
## The game's screen (island-run-plan.md, U1). Layout and colours: data/ui.json.
## Input and drawing only: it asks PlotField for what to show and calls its functions; no game
## rule lives here.
## The top bar, the Menu and what they share stand in scripts/ui/ (see ui_base.gd).

const DecorBar := preload("res://scripts/decor_bar.gd")
var carrier_list: CarrierList           # IDLE1: everybody who carries, while Logistics is open
var clock_text := Callable()            # supplied by main.gd: the hour as words
var tool_bar: PanelContainer
var tool_buttons := {}
var strip: PanelContainer               # the row above the tool bar: what goes with the chosen tool
var strip_box: HBoxContainer
var strip_hint: Label
var function_menu: FunctionMenu         # O17: the house functions, small squares
var _strip_for := ""
var strip_cards: HBoxContainer          # F3: the cards of the open Build group, above the slim row
var build_group := ""                   # F3: which Build group is chosen ("" = none yet)
var cards_open := false                 # F3: its cards are showing (they close once one is picked)
var goal_card: PanelContainer
var goal_head: Label
var goal_body: Label
var goal_rows: GoalRows                  # GOAL1: what to do next, what is missing
var toast_panel: PanelContainer
var toast_label: Label
var _toast_t := 0.0
var _tick := 0.0
var _big := false                       # UI1: a big card (the dock's) is open
var _popup_was = null                   # FIT1: what the pop-up was about (field.popup_at): another one begins at its top
var chain: ChainUI                      # v1.170: the resource chain screen


func _ready() -> void:
	ready()
	preload("res://scripts/sign_font.gd").ready()
	name = "GameUI"
	layer = 2
	_top_bar()
	_goal_card()
	_tool_bar()
	_hover()
	_toast()
	production = ProductionUI.new()                        # P2
	production.field = field
	add_child(production)
	ProdFacts.held = _held_now                             # WHY2
	FixFacts.grows = _fix_grows                             # GROW1
	FixFacts.facts = _fix_facts                             # FOOD1: "To fix it" asks the finder of the first cause
	chain = ChainUI.new()                                  # v1.170: the resource chain screen
	chain.field = field
	add_child(chain)
	production.chain = chain
	chain.back = func(g: String): production.open(g, true)
	if PlotField.land == "island":
		var fv := FertilityView.new()                           # O13: what grows where
		fv.setup(field)
		add_child(fv)
		move_child(fv, 0)
	book.setup(self)                                        # BOOK1
	add_child(book)
	hint = HintView.new()                                   # HELP1
	hint.ui = self
	add_child(hint)
	move_child(hint, 0)                                     # (under every card and button)
	add_child(hint.ring)
	update()


func _goal_card() -> void:
	goal_card = PanelContainer.new()
	goal_card.name = "GoalCard"
	goal_card.offset_left = 12
	goal_card.offset_top = float(cfg.sizes.bar_height) + 10
	goal_card.custom_minimum_size = Vector2(float(cfg.sizes.card_width), 0)
	goal_card.add_theme_stylebox_override("panel", panel_style())
	add_child(goal_card)
	var box := VBoxContainer.new()
	goal_card.add_child(box)
	goal_head = style_label(Label.new(), "heading")
	box.add_child(goal_head)
	goal_body = style_label(Label.new(), "text")
	box.add_child(goal_body)
	goal_rows = GoalRows.new()
	goal_rows.ui = self
	box.add_child(goal_rows)
	for l in [goal_head, goal_body]:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(float(cfg.sizes.card_width) - 20, 0)


## Pick a tool, by its button or its key; the chosen one again puts it away.
func tool_press(id: String) -> void:
	if locked(id):                                             # DEMO-TOOM1
		return
	if id == "production":                                 # P2: the production screen opens over the game
		if production.visible or chain.visible:
			production.close()
			chain.visible = false
		else:
			production.open()
	elif id == "boxes":
		field.set_view("houses" if field.view == "boxes" else "boxes")
	elif id == "place" and (field.tool == "decor" or field.tool == "gaps"):   # DECO1, DEMO-ICONS1: tabs of the Build menu
		field.set_tool("select")
	elif id == "draw" and field.tool == "draw":             # DEMO-ICONS1: Roads again puts the road down, a cart road too
		field.set_cart_mode(false)
		field.set_tool("select")
	elif id == "draw" or id == "cart":                      # carts plan D1: two road tools; the chosen one again = back to looking
		var cart: bool = id == "cart"
		var again: bool = field.tool == "draw" and field.cart_mode == cart
		field.set_cart_mode(cart and not again)
		field.set_tool("select" if again else "draw")
	else:
		field.set_tool("select" if field.tool == id else id)   # issue 2: the chosen tool again = back to looking
	update()


## B1: the tool whose letter this is, if its button is showing (the approve brush also without one: with Draw plots on it has only its key). True when a tool took the key.
func tool_key(code: int) -> bool:
	if not visible:
		return false
	for t in cfg.tools:
		if (tool_buttons.has(t.id) and ((tool_buttons[t.id] as Control).visible or str(t.id) == "approve") or t.has("in") and inner_shown(str(t.id))) and OS.find_keycode_from_string(str(t.key)) == code:
			if locked(str(t.id)):                                  # DEMO-TOOM1: not before the first water supply (the key is still taken)
				return true
			tool_press(str(t.id))
			return true
	return false


## DEMO-TOOM1: is there a water supply yet, a well or a cistern that stands (not only marked out)? Until then most tools are greyed out.
func water_ready() -> bool:
	if field == null:
		return true
	for s in field.services:
		if not s.has("site") and (Towns.is_well(str(s.kind)) or str(s.kind) == "cistern"):
			return true
	return false


## DEMO-TOOM1: a tool (ui.json tools id) or, with group, a Build tab (build_groups id, or "decor", "gaps") that is greyed out now.
func locked(id: String, group := false) -> bool:
	var w: Dictionary = cfg.get("water_first", {})
	if w.is_empty() or (w.groups if group else w.bar as Array).has(id):
		return false
	return not water_ready()


## DEMO-TOOM1: the grey look of a button that cannot be picked yet, with the words why; false puts it back as it was.
func grey(b: Button, on: bool) -> void:
	var w: Dictionary = cfg.get("water_first", {})
	if on:
		if not b.has_meta(&"tip_was"):
			b.set_meta(&"tip_was", b.tooltip_text)
		b.tooltip_text = str(w.get("tip", ""))
		b.modulate = Color(1, 1, 1, float(w.get("dim", 0.35)))
	elif b.has_meta(&"tip_was"):
		b.tooltip_text = str(b.get_meta(&"tip_was"))
		b.remove_meta(&"tip_was")
		b.modulate = Color.WHITE
	b.disabled = on


## DEMO-ICONS1: a tool with no button on the bar can be picked by its key where its choice would show in its row.
func inner_shown(id: String) -> bool:
	if id == "cart":
		return CartRoads.on and field.land == "island"
	return true


## B5: a quiet hint: small key caps (they can be clicked too) and what they do.
func _key_hint(keys: Array, word: String, action: Callable, row: HBoxContainer = strip_box) -> void:
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", 5)
	row.add_child(box)
	for k in keys:
		var b := _button(box, str(k), word, action)
		b.add_theme_font_size_override("font_size", int(cfg.sizes.quiet))
		for state in ["normal", "hover", "pressed", "disabled", "focus"]:
			var sb := b.get_theme_stylebox(state) as StyleBoxFlat
			sb.content_margin_left = 7
			sb.content_margin_right = 7
			sb.content_margin_top = 2
			sb.content_margin_bottom = 2
			sb.border_color = col("quiet", 0.6)
			sb.set_border_width_all(1)
	var l := style_label(Label.new(), "quiet")
	l.text = word
	box.add_child(l)


## D3: the row of the Quay tool: its next stretch straight or curved (the one in hand is lit), and the keys of drawing. (BW1: the Breakwall tool's too.)
func _quay_row() -> void:
	var wall: bool = field.wall_drawing()
	if wall:
		Breakwall.ready()
	var T: Dictionary = Quay.cfg.words
	for c: bool in [false, true]:
		var b := _button(strip_cards, str(T.curved_button if c else T.straight_button), str((Breakwall.cfg.words if wall else T)["curved" if c else "straight"]), func(): field.quays().bend(c))
		b.name = "Quay_curved" if c else "Quay_straight"
		style_button(b, field.quays().curved == c)
	_key_hint(["V"], str(T.swap), func(): field.quays().bend(not field.quays().curved), strip_cards)
	_key_hint(["Enter", "Right-click"], "Finish", field.wall_finish if wall else field.quays().finish, strip_cards)
	_key_hint(["Backspace"], "Undo point", field.wall_undo if wall else field.quays().undo, strip_cards)
	_key_hint(["Esc"], "Give up", field.quays().again, strip_cards)


## B4: a tall card: the picture, the name, and what it costs as small badges along the bottom.
func _tall_card(k: String, s: Dictionary, action: Callable) -> Button:
	var C: Dictionary = cfg.bar
	var short := Coin.cannot_afford(k)
	var nm := (s.name as String).capitalize()
	var b := _button(strip_cards, "", "%s\n%s\n%s%s" % [nm, Coin.price(k), wrap_tip(("Serves %s. Click, then click a house." if PressYard.as_use(k) != "" else "Serves %s. Click, then click the ground.") % Households.serves(k)) + berth_tip(k), ("\n" + wrap_tip(short)) if short != "" else ""], action)
	b.custom_minimum_size = Vector2(float(C.card_w), float(C.card_h))
	set_icon(b, str(cfg.icons.cards.get(k, "")), int(C.card_pic), true)
	field.place_help.on_card(b, k)                              # PL1: right-click: look at the town's
	square_style(b, false, false)
	if k == field.place_kind:
		for state in ["normal", "hover", "pressed"]:
			var sb := b.get_theme_stylebox(state) as StyleBoxFlat
			sb.border_color = col("accent")
			sb.set_border_width_all(2)
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 4
	v.offset_right = -4
	v.offset_top = float(C.card_pic) * 0.75 + 5.0
	v.offset_bottom = -5
	v.add_theme_constant_override("separation", 0)
	b.add_child(v)
	var l := style_label(Label.new(), "text")
	l.text = nm
	l.add_theme_font_size_override("font_size", int(C.card_text))
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.size_flags_vertical = Control.SIZE_EXPAND_FILL
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(l)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 3)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(row)
	var held: Dictionary = Towns.book().stock
	var nt := Founding.by_well(k)                            # N37c: a new town's well: what its site wants
	var site := Founding.needs()                               # (START1: with the new town's first store)
	var bits := [["stone", int(site.stone), int(held.get("stone", 0))], ["wood", int(site.wood), int(held.get("wood", 0))], ["coin", int(site.coin), int(Towns.book().purse)]] if nt else [["coin", Coin.cost(k), int(Towns.book().purse)], ["stone", Coin.cost_stone(k), int(held.get("stone", 0))], ["lime", Coin.cost_lime(k), int(held.get("lime", 0))]]
	if not nt and not Coin.price(k).begins_with("%d coin" % Coin.cost(k)) or not nt and Coin.cost(k) + Coin.cost_stone(k) + Coin.cost_lime(k) <= 0:   # a price in words ("free: founds a new town", a pier by its length)
		bits = []
		var w := style_label(Label.new(), "quiet")
		w.text = str(C.by_length) if (Coin.cfg.get("price_words", {}) as Dictionary).has(k) else str(C.free)
		w.add_theme_font_size_override("font_size", int(C.card_text) - 1)
		w.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(w)
	for x in bits:
		if int(x[1]) <= 0 and not (x[0] == "coin" and Coin.cost_stone(k) + Coin.cost_lime(k) <= 0):
			continue
		var pic := TextureRect.new()
		pic.texture = icon(str(x[0]))
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pic.custom_minimum_size = Vector2.ONE * float(C.badge)
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(pic)
		var n := style_label(Label.new(), "text")
		n.text = str(int(x[1]))
		n.add_theme_font_size_override("font_size", int(C.card_text))
		n.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if int(x[1]) > int(x[2]):
			n.add_theme_color_override("font_color", col("problem"))
		row.add_child(n)
	return b


func _tool_bar() -> void:
	tool_bar = PanelContainer.new()
	tool_bar.name = "ToolBar"
	tool_bar.anchor_left = 0.5
	tool_bar.anchor_right = 0.5
	tool_bar.anchor_top = 1.0
	tool_bar.anchor_bottom = 1.0
	tool_bar.offset_bottom = -10
	tool_bar.grow_horizontal = Control.GROW_DIRECTION_BOTH
	tool_bar.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var tb_style := panel_style()
	tb_style.set_content_margin_all(float(cfg.bar.pad))
	tool_bar.add_theme_stylebox_override("panel", tb_style)
	add_child(tool_bar)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", int(cfg.bar.gap))
	tool_bar.add_child(row)
	for t in cfg.tools:
		if str(t.id) == "edit" and not PlotEdit.on():        # plan G1: its off switch
			continue
		if t.has("in"):                                        # DEMO-ICONS1: a choice inside another tool's row (Cart road in Roads, Fill a gap in Build)
			continue
		var draws: bool = str(t.id) == "zone"                  # plot drawing: shown only with the switch on
		var b := _button(row, "", "%s (%s)\n%s" % [str(t.name), str(t.key), wrap_tip(str(t.tip))], tool_press.bind(str(t.id)))
		b.icon = load(str(t.icon))                             # B2: a square button with only its picture; the words are in its tip
		b.expand_icon = true
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.add_theme_constant_override("icon_max_width", int(cfg.bar.tool_icon))
		b.custom_minimum_size = Vector2.ONE * float(cfg.bar.tool)
		b.name = "Tool_" + str(t.id)
		if draws:
			b.visible = PlotDraw.on()
		elif str(t.id) == "approve":                           # the red hammer on the plot does this with Draw plots on
			b.visible = not PlotDraw.on()
		tool_buttons[t.id] = b
	strip = PanelContainer.new()
	strip.name = "ToolStrip"
	strip.anchor_left = 0.5
	strip.anchor_right = 0.5
	strip.anchor_top = 1.0
	strip.anchor_bottom = 1.0
	strip.offset_bottom = -10.0 - float(cfg.bar.tool) - 2.0 * float(cfg.bar.pad)   # B3: the row sits right on the tool bar
	strip.grow_horizontal = Control.GROW_DIRECTION_BOTH
	strip.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var st_style := panel_style()
	st_style.corner_radius_bottom_left = 0
	st_style.corner_radius_bottom_right = 0
	st_style.set_content_margin_all(6)
	strip.add_theme_stylebox_override("panel", st_style)
	add_child(strip)
	var sv := VBoxContainer.new()
	strip.add_child(sv)
	strip_cards = HBoxContainer.new()                        # F3: only the open group's cards
	strip_cards.add_theme_constant_override("separation", 8)
	strip_cards.alignment = BoxContainer.ALIGNMENT_CENTER
	strip_cards.visible = false
	sv.add_child(strip_cards)
	strip_box = HBoxContainer.new()
	strip_box.add_theme_constant_override("separation", 8)
	strip_box.alignment = BoxContainer.ALIGNMENT_CENTER
	sv.add_child(strip_box)
	strip_hint = style_label(Label.new(), "quiet")
	strip_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	strip_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	strip_hint.custom_minimum_size = Vector2(620, 0)
	sv.add_child(strip_hint)
	function_menu = FunctionMenu.new()                         # O17
	function_menu.setup(self)
	sv.add_child(function_menu)
	sv.move_child(strip_hint, 0)                               # FIT1: the help stands over the buttons: a line more of it moves none of them. The row touches the tool bar (B3)
	# the bar fades in (data: fade_in)
	for p in [tool_bar, strip]:
		p.modulate.a = 0.0
		create_tween().tween_property(p, "modulate:a", 1.0, float(cfg.fade_in))


func _hover() -> void:
	hover_panel = PanelContainer.new()
	hover_panel.name = "HoverPanel"
	hover_panel.visible = false
	add_child(hover_panel)
	# T1: lines, some of them to click
	hover_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	var solid := panel_style(true)                            # it lies over the goal card: nothing shows through
	solid.bg_color.a = 0.97
	hover_panel.add_theme_stylebox_override("panel", solid)
	hover_box = VBoxContainer.new()
	hover_box.add_theme_constant_override("separation", 2)
	fits[hover_panel] = FitScroll.between(hover_panel, hover_box)   # FIT1: "Cannot go on" can be a long list


func _toast() -> void:
	toast_panel = PanelContainer.new()
	toast_panel.name = "Toast"
	toast_panel.anchor_left = 0.5
	toast_panel.anchor_right = 0.5
	toast_panel.anchor_top = 1.0
	toast_panel.anchor_bottom = 1.0
	toast_panel.offset_bottom = -196
	toast_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	toast_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	toast_panel.add_theme_stylebox_override("panel", panel_style(true))
	toast_panel.visible = false
	toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(toast_panel)
	toast_label = style_label(Label.new(), "heading")
	toast_panel.add_child(toast_label)


## A short message in the middle of the screen, under the top bar, for a few seconds.
func toast(text: String) -> void:
	if toast_label == null:
		return
	LastActs.did("the game said: " + text)                          # FR1
	toast_label.text = text
	_toast_size()
	toast_panel.visible = true
	_toast_t = float(cfg.toast_seconds)


## FIT1: a long message is broken into lines instead of running off both sides of the screen.
func _toast_size() -> void:
	var f := toast_label.get_theme_font("font")
	var size := toast_label.get_theme_font_size("font_size")
	var wide := f.get_multiline_string_size(toast_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x + 2.0
	var most := float(cfg.toast_width)
	toast_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if wide > most else TextServer.AUTOWRAP_OFF
	toast_label.custom_minimum_size.x = most if wide > most else 0.0
	toast_label.size.x = minf(wide, most)                     # (so that it knows at once how many lines it takes)


## A3 (v1.342): a new game: the windows about the old town close, and its last message goes.
func new_town() -> void:
	goal_rows.asked = {}
	hint.forget()                                              # HELP1
	production.close()
	chain.visible = false
	book.forget()
	build_group = ""
	cards_open = false
	toast_panel.visible = false
	_toast_t = 0.0
	_bar_cycle = {}
	bar_facts = {}
	_shares = {}
	if why_sign != null:
		why_sign.tell({})


## The share of families with a need met, or -1 with no families.
func _need_share(need: String) -> float:
	var n := _need_count(need)
	return float(n[0]) / float(n[1]) if int(n[1]) > 0 else -1.0


## [families with it, families who want it] for a top-bar need (it may count several needs).
func _need_count(need: String) -> Array:
	var out := [0, 0]
	for k in cfg.need_groups.get(need, [need]):
		var n: Array = field.shown().get("needs", {}).get(k, [0, 0])
		out[0] += int(n[0])
		out[1] += int(n[1])
	return out


## " of Porto Vecchio" once there is more than one town.
func _of_town() -> String:
	return (" of " + str(Towns.book().name)) if Towns.books.size() > 1 and str(Towns.book().name) != "" else ""


## What a hover panel says of the town's approval and of its four needs (the other items: TownBar.lines).
func detail(id: String) -> String:
	Coin.ready()
	Households.ready()
	if id == "approval":                                    # G6
		return "%s%s\n\n%s" % [Approval.lines(field.shown_approval(), Play.families(Towns.active if Towns.books.size() > 1 else -1)).replace("Approval:", "Approval%s:" % _of_town()), "", field.arrivals_line()]
	var n := _need_count(id)
	var t2 := "%s\n%d of %d families have it in reach." % [str(cfg.need_names[id]), int(n[0]), int(n[1])]
	t2 += "\n" + (str(GameStart.cfg.wells_any.hint) if id == "water" and GameStart.anywhere() else str(cfg.need_help[id]))
	if id == "food":
		t2 += "\n" + field.fish_lines().strip_edges()
		if field.other_food_lines() != "":
			t2 += "\n" + field.other_food_lines()
	if id == "fuel" and field.wood_lines() != "":
		t2 += "\n" + field.wood_lines()
	return t2


## Bring every number and word up to date. Cheap; called after each change and twice a second.
func update() -> void:
	var _fz := Time.get_ticks_usec()                         # O4: a named part of the freeze log
	_update()
	FreezeLog.part("the bars and panels", _fz)


func _update() -> void:
	if field == null or tool_bar == null:
		return
	visible = not hidden
	if field.old_panel:
		field.old_panel.visible = (test_open and test_window == null)   # overnight 6: in the game its switches live in the Test tools window
	Coin.ready()
	if marks_btn:
		marks_btn.text = str(Upgrades.cfg.words.menu) % str(Upgrades.cfg.words.shown if Upgrades.show_marks else Upgrades.cfg.words.hidden)
	if hints_btn:                                              # HELP1
		hints_btn.text = str(Hints.cfg.menu.on if Hints.on else Hints.cfg.menu.off)
		hints_again.visible = Hints.on and not Hints.done.is_empty()
	if movers_btn:
		movers_btn.text = "People and carts: %s" % ("on" if MoversView.on else "off")
		movers_row.visible = MoversView.on
		movers_lbl.text = "people %.1f m a second" % Movers.speed_of("people")
	_bar_update()
	_words_update()


## FPS2: the same, when nobody is waiting for it (the rules have gone on, something has been drawn again): a part in each picture, as twice a second. With a tool in the hand or a window
## open it is all done at once, as before.
func update_soon() -> void:
	if not _calm() or not visible or hidden or not field.soon():
		update.call_deferred()
		return
	_more_parts = not _parts_left.is_empty()
	if not _more_parts:
		_parts_left = _all_parts()


func _calm() -> bool:
	return not (tool_bar == null or production != null and production.visible or chain != null and chain.visible or field.tool != "select")


func _all_parts() -> Array:
	_more_parts = false
	_tick = 0.0
	return [_bar_ask, _bar_people, _bar_needs, _bar_goods, _words_clock, _words_tools, _fill_goal]


## The same without asking whether something is open: a tool has just been taken in hand (tool stops).
func update_parts() -> void:
	_parts_left = _all_parts()


## FPS2: twice a second the bar and the other words are brought up to date, a part in each picture, so that no picture gets long (_parts_left).
func _words_update() -> void:
	_words_clock()
	_words_tools()
	_fill_goal()


func _words_clock() -> void:
	if clock_text.is_valid():
		clock_lbl.text = str(clock_text.call())
		tuna_pic.visible = TunaRun.each(Records.today) > 0       # TUNA1
		if tuna_pic.visible:
			tuna_pic.tooltip_text = TunaRun.words("tip", Records.today)
		var sea_ := RoughSea.seen(field.day_phase()) if field != null and field.land == "island" else ""   # ROUGH1
		rough_pic.visible = sea_ != ""
		if sea_ != "":
			rough_pic.tooltip_text = str(RoughSea.cfg.words[sea_])
	coming.tell()                                            # COMING1
	NewTime.weekly_tree(self)                                # T4: a sunrise is a week: the words follow
	if production != null and production.visible:
		production.refresh()
	if chain != null and chain.visible:
		chain.refresh()
	speed_show()


func _words_tools() -> void:
	reach_btn.text = "Reach view: %s" % field.reach_view
	for id in tool_buttons:
		_tool_style(id)
	if tool_buttons.has("zone"):                              # plot drawing: the plot button with the switch on
		(tool_buttons.zone as Control).visible = PlotDraw.on()
	if tool_buttons.has("approve"):
		(tool_buttons.approve as Control).visible = not PlotDraw.on()
	_fill_strip()


func _tool_style(id: String) -> void:
	var chosen: bool = (id == "production" and production.visible) or (id == "boxes" and field.view == "boxes") or (id == field.tool) or (id == "place" and (field.tool == "decor" or field.tool == "gaps")) or (id == "draw" and field.tool == "delete") or (id == "use" and field.tool == "paint")
	var lock := locked(id)                                     # DEMO-TOOM1
	if lock != (tool_buttons[id] as Button).disabled:
		grey(tool_buttons[id], lock)
	var as_ := [chosen, col("accent"), col("raised"), col("text")]
	if tool_buttons[id].get_meta(&"styled", []) != as_:        # FPS2: (only when it looks otherwise than it does)
		tool_buttons[id].set_meta(&"styled", as_)
		square_style(tool_buttons[id], chosen, true)
	if id == "terrace":                                    # K7
		tool_buttons[id].visible = TerraceTool.on()


func _fill_goal() -> void:
	var goals: Array = Coin.goals_of()
	var whose := (str(Towns.book().name) + ": ") if Towns.books.size() > 1 else ""
	if Coin.goal >= goals.size():                              # GOAL2: the town's next level; at the highest only the town's name
		GoalBox.ready()
		var here := str(Towns.book().name)
		var next := "" if GoalBox.at_top() else Towns.level_name(int(Towns.book().get("level", 1)) + 1)
		if next != "":
			goal_head.text = str(GoalBox.cfg.level.next_of) % [here, next] if whose != "" else str(GoalBox.cfg.level.next) % next
		else:
			goal_head.text = here if here != "" else Towns.level_name(99)
		goal_body.text = ""
	else:
		var g: Dictionary = goals[Coin.goal]
		var st := Coin.goal_state(g, field.shown_fams())
		goal_head.text = "%sgoal %d of %d" % [whose, Coin.goal + 1, goals.size()] if whose != "" else "Goal %d of %d" % [Coin.goal + 1, goals.size()]
		var t := str(g.name)
		for p in st.parts:
			t += "\n%s %d of %d %s" % ["✓" if p.done else "·", int(p.have), int(p.want), str(p.text)]
		if int(g.get("reward", 0)) > 0:
			t += "\nReward: %d coin" % int(g.reward)
		goal_body.text = t
	goal_body.visible = goal_body.text != ""
	goal_rows.tell()


## IDLE1: the list of everybody who carries; it is there while Logistics is open.
func carriers_here() -> CarrierList:
	if carrier_list == null:
		carrier_list = CarrierList.add(self)
	return carrier_list


## The row above the tool bar: the buttons and the hint that go with the chosen tool.
func _fill_strip() -> void:
	var t: String = field.tool
	var key := t + "|" + field.edit_key() + "|" + field.zd_ui_key() + "|" + field.quays().ui_key() + "|" + field.ramps().ui_key() + field.stairs().ui_key() + field.gaps().ui_key() + field.own_plots().ui_key() + field.decor().ui_key() + "|" + field.terraces().ui_key() + "|" + field.brush_use + "|" + field.place_kind + str(PlaceRules.picked(field.place_kind)) + "|" + str(field.brush_add) + "|" + str(Coin.purse) + "|" + str(Trades.stock.get("stone", 0)) + "|" + str(Trades.stock.get("wood", 0)) + "|" + build_group + "|" + str(cards_open) + "|" + str(water_ready())
	if key != _strip_for:
		_strip_for = key
		for c in strip_cards.get_children():
			strip_cards.remove_child(c)
			c.queue_free()
		for c in strip_box.get_children():
			strip_box.remove_child(c)
			c.queue_free()
		if t == "draw" or t == "delete":
			if t == "draw":                                      # B5: quiet key hints in place of big buttons
				_key_hint(["Enter", "Right-click"], "Finish", field.finish_path)
				_key_hint(["Backspace"], "Undo point", field.undo_point)
				_key_hint(["Esc"], "Give up", field.cancel_path)
			if t == "draw" and inner_shown("cart"):              # DEMO-ICONS1: Cart road is a choice inside Roads
				var ct: Dictionary = _tool_cfg("cart")
				var cb := _button(strip_box, str(ct.name), "%s (%s)\n%s" % [str(ct.name), str(ct.key), wrap_tip(str(ct.tip))], func():
					field.set_cart_mode(not field.cart_mode)
					_strip_for = ""
					update())
				cb.name = "Tool_cart"
				cb.icon = load(str(ct.icon))
				cb.expand_icon = true
				cb.add_theme_constant_override("icon_max_width", 26)
				style_button(cb, field.cart_mode)
			var del := _button(strip_box, "Delete a path", "Then click a lane, a placed thing or a terrace wall to delete it (half its cost comes back).", func():
				field.set_tool("draw" if field.tool == "delete" else "delete")
				update())
			del.name = "DeletePath"
			style_button(del, t == "delete")
		elif t == "suggest":                                   # P1: asking for plots along one side of a stretch
			var sl := style_label(Label.new(), "text")
			sl.name = "Suggest_tip"
			sl.text = str(Suggest.cfg.words.tip)
			sl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			sl.custom_minimum_size = Vector2(420, 0)
			strip_box.add_child(sl)
			_button(strip_box, str(Suggest.cfg.words.clear), str(Suggest.cfg.words.clear_tip), func():
				field.ask_clear()
				update()).name = "Suggest_clear"
			_button(strip_box, "Change plots", "Back to changing the plots by hand.", func():
				field.set_tool("edit")
				update()).name = "Suggest_back"
		elif t == "logistics":                                 # R1: ways for carts; for now one thing to do
			var R: Dictionary = RampTool.words()
			var rb := _button(strip_box, str(R.name), wrap_tip(str(R.tip)), func():
				field.stairs().pick(false)
				field.ramps().pick(not field.ramps().on))
			rb.name = "Logistics_ramp"
			rb.icon = load("res://ui/tools/ramp.svg")
			rb.expand_icon = true
			rb.add_theme_constant_override("icon_max_width", 26)
			rb.custom_minimum_size = Vector2(190, 0)
			style_button(rb, field.ramps().on)
			var St := field.stairs().Own                          # N5: stairs he places himself
			var ob := _button(strip_box, St.words("name"), wrap_tip(St.words("tip")), func():
				field.ramps().on = false
				field.stairs().pick(not field.stairs().on))
			ob.name = "Logistics_stairs"
			ob.icon = load("res://ui/tools/stairs.svg")
			ob.expand_icon = true
			ob.add_theme_constant_override("icon_max_width", 26)
			ob.custom_minimum_size = Vector2(110, 0)
			style_button(ob, field.stairs().on)
			CarriersNow.ready()                                   # IDLE1: who carries, and why somebody stands
			var cw: Dictionary = CarriersNow.cfg.words
			var cb := _button(strip_box, str(cw.button), wrap_tip(str(cw.tip)), func():
				carriers_here().wanted = not carriers_here().wanted
				_strip_for = ""
				update())
			cb.name = "Logistics_carriers"
			cb.icon = icon("mules")
			cb.expand_icon = true
			cb.add_theme_constant_override("icon_max_width", 26)
			cb.custom_minimum_size = Vector2(150, 0)
			style_button(cb, carriers_here().wanted)
			_key_hint(["Esc"], "Done", func():
				field.set_tool("select")
				update())
		elif t == "terrace":                                   # K7: what the wall is planted with, and the keys of drawing it
			for kind in Terraces.cfg.crops.order:
				var C := Terraces.crop_of(str(kind))
				var cb := _button(strip_box, str(C.name), wrap_tip(TerraceTool.tip(str(kind))), func():
					field.terraces().choose(str(kind))
					update())
				cb.name = "Terrace_" + str(C.name)
				cb.icon = load(str(C.icon))
				cb.expand_icon = true
				cb.add_theme_constant_override("icon_max_width", 26)
				cb.custom_minimum_size = Vector2(112, 0)
				style_button(cb, field.terraces().crop == str(kind) and not field.terraces().reshape)
			var sb := _button(strip_box, SaltTool.say("button"), wrap_tip("%s\n%s" % [SaltTool.say("tip"), Coin.price(SaltPans.KIND)]), func():      # O14
				field.terraces().choose("salt")
				update())
			sb.name = "Terrace_Salt"
			sb.icon = load(Fertility.icon("salt"))
			sb.expand_icon = true
			sb.add_theme_constant_override("icon_max_width", 26)
			sb.custom_minimum_size = Vector2(124, 0)
			style_button(sb, field.terraces().crop == "salt")
			if field.fertility_view != null:                    # O13: where things grow, without building anything
				var S13: Dictionary = Fertility.cfg.say
				var fb := _button(strip_box, str(S13.button), wrap_tip(str(S13.button_tip)), field.fertility_view.toggle)
				fb.name = "Terrace_Fertility"
				fb.icon = load(str(Fertility.cfg.icons.button))
				fb.expand_icon = true
				fb.add_theme_constant_override("icon_max_width", 26)
				fb.custom_minimum_size = Vector2(124, 0)
				style_button(fb, field.fertility_view.layer)
			var hb := _button(strip_box, TerraceTool.say("height"), wrap_tip(TerraceTool.say("height_tip")), func():      # TH1
				field.terraces().reshape_now(not field.terraces().reshape)
				update())
			hb.name = "Terrace_Height"
			hb.icon = load("res://ui/tools/height.svg")
			hb.expand_icon = true
			hb.add_theme_constant_override("icon_max_width", 26)
			hb.custom_minimum_size = Vector2(112, 0)
			style_button(hb, field.terraces().reshape)
			var tdel := _button(strip_box, TerraceTool.say("delete"), wrap_tip(TerraceTool.say("delete_tip")), func():      # DEMO-TERR2
				field.set_tool("delete")
				update())
			tdel.name = "Terrace_Delete"
			tdel.icon = load("res://ui/tools/bin.svg")
			tdel.expand_icon = true
			tdel.add_theme_constant_override("icon_max_width", 26)
			tdel.custom_minimum_size = Vector2(112, 0)
			if field.terraces().plans.up:                       # TH1: the round buttons are over the wall itself
				_key_hint(["Enter", "Right-click"], "Build", field.terraces().finish)
				if field.terraces().plans.old.is_empty():
					_key_hint(["Backspace"], "Change its length", field.terraces().undo)
				_key_hint(["Esc"], "Drop it", field.terraces().again)
			elif field.terraces().drawing():
				_key_hint(["Enter", "Right-click"], "Choose its height", field.terraces().finish)
				_key_hint(["Backspace"], "Take the start back", field.terraces().undo)
				_key_hint(["Esc"], "Give up", field.terraces().again)
			else:
				if not (field.salts().built if field.terraces().crop == "salt" else field.terraces().built).is_empty():
					_key_hint(["Ctrl+Z"], "Take the last one back" if field.terraces().crop == "salt" else "Take the last wall back", field.terraces().take_back)
				_key_hint(["Esc"], "Done", func():
					field.set_tool("select")
					update())
		elif t == "zone":                                      # plot drawing: undo, redo and snapping (the round buttons are by the shape)
			field.singles().buttons(strip_box)                    # PLOT1: several houses, or one (in this row: a second one would cover the round buttons by the shape)
			var zu := _button(strip_box, "Undo (Ctrl+Z)", "Step back one change: a point, a shape, a house approved or deleted.", func():
				field.zd_undo()
				update())
			zu.name = "Zone_undo"
			zu.disabled = PlotDraw.undo.is_empty()
			var zr := _button(strip_box, "Redo (Ctrl+Y)", "Do again what Undo took back.", func():
				field.zd_redo()
				update())
			zr.name = "Zone_redo"
			zr.disabled = PlotDraw.redo.is_empty()
			_button(strip_box, "Snapping: %s (X)" % ("on" if PlotDraw.snap_on else "off"), "Points snap to lane edges, piazza edges and house corners. X switches it off and on, even while drawing.", func():
				field.zd_snap_toggle()
				update()).name = "Zone_snap"
		elif t == "edit":                                      # plan G1: the buttons that fit the pick
			if Suggest.asked() and not PlotDraw.on():          # P1: plots are suggested only when asked (plot drawing: hidden with Draw plots on)
				_button(strip_box, str(Suggest.cfg.words.button), str(Suggest.cfg.words.tip), func():
					field.set_tool("suggest")
					update()).name = "Suggest_plots"
				_button(strip_box, str(Suggest.cfg.words.clear), str(Suggest.cfg.words.clear_tip), func():
					field.ask_clear()
					update()).name = "Suggest_clear"
			var mine: int = field.edit_picked().size()
			var lab := style_label(Label.new(), "text")
			lab.name = "Edit_count"
			lab.text = (PlotEdit.plots_n(mine) + " picked") if mine > 0 else ("Bare ground picked" if PlotEdit.picked_bare != "" else "No plot picked")
			strip_box.add_child(lab)
			if mine > 1:
				var why: String = field.edit_merge_why()
				var mb := _button(strip_box, "Merge into 1", "Join the picked plots into one plot." if why == "" else PlotEdit.say("refused", "", {"why": why}), func():
					field.edit_merge()
					update())
				mb.name = "Edit_merge"
				mb.disabled = why != ""
				for g2 in [["Edit_fewer", "Fewer plots", -1], ["Edit_more", "More plots", 1]]:
					var step := int(g2[2])
					var gwhy: String = field.edit_recut_why(step)
					var gb := _button(strip_box, str(g2[1]), PlotEdit.say("recut_tip", PlotEdit.plots_n(mine + step)) if gwhy == "" else PlotEdit.say("refused", "", {"why": gwhy}), func():
						field.edit_recut(step)
						update())
					gb.name = str(g2[0])
					gb.disabled = gwhy != ""
			if mine > 0:
				_button(strip_box, "Delete", "Remove the picked plots. The ground stays bare until you ask for plots there again.", func():
					field.edit_delete()
					update()).name = "Edit_delete"
			if PlotEdit.picked_bare != "":
				_button(strip_box, "Suggest plots here again", "Let the game suggest plots on this bare ground again.", func():
					field.edit_restore()
					update()).name = "Edit_restore"
			var ub := _button(strip_box, "Undo", "Step back one change, as far as what the game first suggested. An approval is not undone.", func():
				field.edit_undo()
				update())
			ub.name = "Edit_undo"
			ub.disabled = PlotEdit.undo.is_empty()
			if mine > 0:
				_button(strip_box, "Approve", "Approve the picked plots in the shape they have now. Approved plots are fixed for good.", func():
					field.edit_approve()
					update()).name = "Edit_approve"
		elif t == "approve":
			_button(strip_box, "Brush: approves" if field.brush_add else "Brush: takes back", "What the brush does: approve plots, or take approval back. Shift does the opposite while held.", func():
				field.brush_btn.pressed.emit()
				update())
		elif t == "use" or t == "paint":                       # one house at a time, or a brush for many (A4)
			pass                                               # O17: function_menu below, made once and kept
		elif t == "place" or t == "decor" or t == "gaps":      # F3: one slim row of groups; a group's cards open above it (DEMO-ICONS1: Fill a gap is a tab too)
			Households.ready()
			for g in build_groups():
				var gb := _button(strip_box, str(g.name), "%s: %s" % [str(g.name), ", ".join(PackedStringArray((g.kinds as Array).map(func(k): return str(Households.cfg.services[k].name))))], func():
					cards_open = not (cards_open and build_group == str(g.id)) or field.tool == "decor" or field.tool == "gaps"
					if field.tool == "decor" or field.tool == "gaps":   # DECO1, DEMO-ICONS1
						field.set_tool("place")
					build_group = str(g.id)
					update())
				gb.name = "Group_" + str(g.id)
				gb.text = ""                                       # B3: a tab with only its picture
				set_icon(gb, str(g.icon), int(cfg.bar.group_w) - 12)
				gb.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
				gb.custom_minimum_size = Vector2(float(cfg.bar.group_w), float(cfg.bar.group_h))
				gb.tooltip_text = "%s\n%s" % [str(g.name), wrap_tip(gb.tooltip_text.get_slice(": ", 1))]
				square_style(gb, build_group == str(g.id) and t == "place", false)
				if locked(str(g.id), true):                        # DEMO-TOOM1
					grey(gb, true)
				if cards_open and build_group == str(g.id) and t == "place":
					for k in g.kinds:
						var s: Dictionary = Households.cfg.services[k]
						var take := func():
							field.place_kind = k
							field.set_tool("place")
							cards_open = false                        # the strip shrinks out of the way for placing
							update()
						if (g.gaps as Array).has(k) and strip_cards.get_child_count() > 0:   # B4: a small space between a group's sets
							var gap := Control.new()
							gap.custom_minimum_size = Vector2(float(cfg.bar.set_gap), 0)
							strip_cards.add_child(gap)
						_tall_card(k, s, take).name = "Card_" + k
			if not cards_open and (field.quays().drawing() and Quay.on() or field.wall_drawing()):
				_quay_row()
			DecorBar.tab(self)                                       # DECO1
			_gaps_tab(t)                                             # DEMO-ICONS1: next to Decorations
			for tab in ["decor", "gaps"]:                            # DEMO-TOOM1
				var tb := strip_box.get_node_or_null("Group_decor" if tab == "decor" else "Tool_gaps") as Button
				if tb != null and locked(tab, true):
					grey(tb, true)
			if t == "decor":
				DecorBar.cards(self)
			elif t == "gaps":                                        # N14, N15: the choosing is done beside the gap itself
				if not field.gaps().last.is_empty():
					_key_hint(["Ctrl+Z"], "Take the last one back", field.gaps().take_back)
				_key_hint(["Esc"], "Done", func():
					field.set_tool("select")
					update())
			elif not cards_open:                                     # YARD1, PL1
				field.own_plots().buttons(strip_cards)
				field.place_help.level_row(strip_cards)
	strip_cards.visible = strip_cards.get_child_count() > 0
	strip_hint.text = field.tool_hint().replace(" Enter, a double-click or a right-click finishes; Esc gives it up.", "")   # B5: the key hints say it
	strip_box.visible = strip_box.get_child_count() > 0
	function_menu.refresh()                                    # O17
	if function_menu.visible:
		strip_hint.text = function_menu.hint()
	strip_hint.custom_minimum_size.x = 0.0 if function_menu.visible else 620.0
	strip_hint.visible = t != "decor" or strip_hint.text != ""      # DECO1
	strip_cards.add_theme_constant_override("separation", 4 if t == "decor" else 8)


## DEMO-ICONS1: the tool's line in ui.json "tools".
func _tool_cfg(id: String) -> Dictionary:
	for t in cfg.tools:
		if str(t.id) == id:
			return t
	return {}


## DEMO-ICONS1: Fill a gap as a tab of the Build row, beside Decorations: its picture, its words on hovering.
func _gaps_tab(t: String) -> void:
	var gt := _tool_cfg("gaps")
	var b := _button(strip_box, "", "%s (%s)\n%s" % [str(gt.name), str(gt.key), wrap_tip(str(gt.tip))], func():
		cards_open = false
		field.set_tool("place" if field.tool == "gaps" else "gaps")
		update())
	b.name = "Tool_gaps"
	b.icon = load(str(gt.icon))
	b.expand_icon = true
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.add_theme_constant_override("icon_max_width", int(cfg.bar.group_w) - 24)
	b.custom_minimum_size = Vector2(float(cfg.bar.group_w), float(cfg.bar.group_h))
	square_style(b, t == "gaps", true)


## O17: how much higher than one row the strip stands while the house functions are open: the house card keeps clear of it too.
func menu_extra() -> float:
	if function_menu == null or not function_menu.visible:
		return 0.0
	return maxf(0.0, 8.0 - strip.offset_bottom + strip.get_combined_minimum_size().y - HouseCard.bottom_reserve())


## The Build groups (F3; data: ui.json build_groups), each with the placeable things of this
## game that belong to it, in the group's own order. A thing no group names goes to the group
## marked "rest". Groups with nothing in them are left out.
func build_groups() -> Array:
	var order: Array = field.service_order()
	var named := {}
	for g in cfg.build_groups:
		for k in g.kinds:
			named[k] = true
	var out := []
	for g in cfg.build_groups:
		var kinds := []
		for k in g.kinds:                                      # B4: in the group's own order, so its sets stay together
			if order.has(k):
				kinds.append(k)
		if bool(g.get("rest", false)):
			for k in order:
				if not named.has(k):
					kinds.append(k)
		if not kinds.is_empty():
			out.append({"id": str(g.id), "name": str(g.name_heathens if g.has("name_heathens") and GameStart.heathens() else g.name), "kinds": kinds, "icon": str(g.get("icon", "")), "gaps": g.get("gaps", [])})
	return out


func _process(delta: float) -> void:
	var _fz := Time.get_ticks_usec()                         # O4: a named part of the freeze log
	_each_picture(delta)
	FreezeLog.part("the bars and panels", _fz)


func _each_picture(delta: float) -> void:
	if not visible or field == null:
		return
	if field.tool == "zone" or zone_layer != null:             # plot drawing: the round buttons follow the shape and the pointer
		zone_buttons_place()
	_tick += delta
	if not _parts_left.is_empty():
		(_parts_left.pop_front() as Callable).call()
		if _parts_left.is_empty() and _more_parts:              # (asked for once more while it was being done)
			_parts_left = _all_parts()
	if _tick > 0.5:
		_tick = 0.0
		if not _calm():
			_parts_left = []
			update()
		else:
			visible = not hidden
			_parts_left = _all_parts()
		_track_key_show()                                       # X4: the lines come and go with the day
		if paused_lbl != null:
			paused_lbl.position.y = _under_track()
	if Track.version != _track_seen:                         # plan T3
		_track_show()
	if map_tip and field.map_icon_query.is_valid():           # overnight 5: hover a map icon for its name
		var mp := get_viewport().get_mouse_position()
		var nm: String = field.map_icon_query.call(mp)
		map_tip.visible = nm != ""
		if nm != "":
			map_tip.text = nm
			map_tip.position = mp + Vector2(16, 12)
	if _toast_t > 0.0:
		if strip and strip.visible:                      # sit just above the strip, however tall it is
			toast_panel.offset_bottom = strip.position.y - get_viewport().get_visible_rect().size.y - 10.0
		if _big:
			_toast_clear()
		else:
			_toast_aside()
		toast_panel.offset_top = toast_panel.offset_bottom       # (no higher than its words)
		_toast_t -= delta
		if _toast_t <= 0.0:
			toast_panel.visible = false
	# hover panels appear after a short wait, under the item, kept on screen
	_bar_hover(delta)
	_place_popup()
	_fit_panels()
	if goal_card != null:                                  # G8: the goal card steps aside while a pop-up lies over it
		goal_card.visible = goal_rows.any() and not covered(goal_card)
	var map = field.get_parent().get("sea_map_panel")          # O12: so does the small sea map (its buttons under a card took no click)
	if map is Control:
		map.visible = not _big and not covered(map)


## FIT1: no panel that drops from the top reaches under the tool bar. The row over the tool bar steps aside while the Menu is open, as it lies in its place.
func _fit_panels() -> void:
	strip.visible = not _big and not menu.visible and not graphics_page_open()
	for p: Control in fits:
		if p.is_visible_in_tree():
			(fits[p] as FitScroll).fit(foot(p) - p.global_position.y - p.get_theme_stylebox("panel").get_minimum_size().y)
			if p.anchor_left > 0.5:                              # (it hangs from the right edge, and stays there)
				p.offset_left = p.offset_right
				p.offset_bottom = p.offset_top
			else:
				p.reset_size()


## FIT1: how far down a panel may reach: to the tool bar or the row over it, if it stands over them; else nearly to the foot of the screen.
func foot(p: Control) -> float:
	var r := p.get_global_rect()
	var y := get_viewport().get_visible_rect().size.y - 8.0
	for b: Control in [tool_bar, strip]:
		if b.visible and r.position.x < b.global_position.x + b.size.x and r.end.x > b.global_position.x:
			y = minf(y, b.global_position.y - 6.0)
	return y


## FIT1: does an open panel lie over this? The things that stand on the screen all the time step aside for it.
func covered(c: Control) -> bool:
	var r := c.get_global_rect()
	for p in _panels() + [strip]:
		if p != null and (p as Control).is_visible_in_tree() and (p as Control).get_global_rect().intersects(r):
			return true
	return false


func _panels() -> Array:
	return [field.picker, menu, credits, graphics_page, map_panel, production, chain, test_window, book.page(), carrier_list]


## FIT1: the wheel (or a pinch) over a panel is the panel's and never the camera's (orbit_camera.gd asks). What a list has no use for ends here, too: over the panel's head or its edge
## it moves the panel's list, if there is only one.
func takes_wheel(e: InputEvent) -> bool:
	var vp := get_viewport()
	var over := vp.gui_get_hovered_control()
	if over == null and e is InputEventMouse:                  # (a card opened, or was made anew, under a mouse that lies still)
		for p in _panels() + [hover_panel, goal_card, tool_bar, strip]:
			if p != null and (p as Control).is_visible_in_tree() and (p as Control).get_global_rect().has_point((e as InputEventMouse).position):
				over = p
	var panel: Control = null
	var in_list := false
	var c: Node = over
	while c is Control:
		in_list = in_list or c is ScrollContainer and (c as ScrollContainer).get_v_scroll_bar().visible
		if c is PanelContainer or c is Panel or c is ScrollContainer or (c.mouse_filter == Control.MOUSE_FILTER_STOP and c.get_global_rect().encloses(vp.get_visible_rect())):
			panel = c
		c = c.get_parent()
	if panel == null:
		return false
	var b := e as InputEventMouseButton
	if b != null and not in_list:
		var lists := panel.find_children("*", "ScrollContainer", true, false).filter(func(s): return s.is_visible_in_tree() and s.get_v_scroll_bar().visible)
		if lists.size() == 1:
			var bar: VScrollBar = lists[0].get_v_scroll_bar()
			bar.value += bar.page / 8.0 * maxf(b.factor, 1.0) * (1.0 if b.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1.0)
	return true


## UI1: a big card covers the foot of the screen: the tools, their line of words and the small sea map step aside while it is open.
func _big_card(open_: bool) -> void:
	if open_ == _big:
		return
	_big = open_
	tool_bar.visible = not open_
	strip.visible = not open_
	if open_:                                                  # a message stands between the top bar and the card meanwhile (FIX1: it stood in the card's blue head, over its title and its pages' names)
		toast_panel.offset_bottom = float(cfg.big_card.toast) - get_viewport().get_visible_rect().size.y
	else:
		toast_panel.offset_bottom = -196
		_toast_beside(0.0)


## FIX1: a long message over a big card moves to the left, clear of the clock and the speed buttons.
func _toast_clear() -> void:
	var over := 0.0
	if clock_plate != null and clock_plate.is_visible_in_tree():
		over = (get_viewport().get_visible_rect().size.x + toast_panel.get_combined_minimum_size().x) * 0.5 + 8.0 - clock_plate.get_global_rect().position.x
	_toast_beside(-maxf(over, 0.0))


## FIT1: a message stands beside an open card and not on it, where there is room.
func _toast_aside() -> void:
	var p: Control = field.picker
	if p == null or not p.visible:
		_toast_beside(0.0)
		return
	var card := p.get_global_rect().grow(8.0)
	var wide := get_viewport().get_visible_rect().size.x
	var size := toast_panel.get_combined_minimum_size()
	if not card.intersects(Rect2(Vector2((wide - size.x) * 0.5, toast_panel.global_position.y), size)):
		_toast_beside(0.0)
	elif card.end.x + size.x <= wide - 8.0:
		_toast_beside(card.end.x + (size.x - wide) * 0.5)
	elif card.position.x - size.x >= 8.0:
		_toast_beside(card.position.x - (size.x + wide) * 0.5)


func _toast_beside(x: float) -> void:
	toast_panel.offset_left = x
	toast_panel.offset_right = x


## The pop-up for the clicked house or building stands beside it: to its right if there is
## room, else to its left, always on screen and never over the thing itself.
func _place_popup() -> void:
	var p: PanelContainer = field.picker
	_big_card(production.visible or (p != null and p.visible and field.picker_box.has_node("DockCard")))   # (UI2: the production screen too)
	if p != null and not p.visible and p.has_meta("slid_for"):
		p.remove_meta("slid_for")
	if p == null or not p.visible or field.cam == null or field.popup_at == null:
		_door = Vector2.INF
		return
	var fit := field.picker_fit as FitScroll                 # FIT1: (the cards with a size of their own fit already)
	if field.popup_at != _popup_was:
		_popup_was = field.popup_at
		fit.scroll_vertical = 0
	var view := get_viewport().get_visible_rect().size
	if field.picker_box.has_node("DockCard") or field.picker_box.has_node("StoreCard") or field.picker_box.has_node("TradeCard") or field.picker_box.has_node("HomeCard"):
		fit.fit(INF)
	if field.picker_box.has_node("DockCard"):                # UI1: a big card stands in the middle, under the top bar
		p.reset_size()
		p.position = Vector2((view.x - p.size.x) * 0.5, minf(float(cfg.big_card.top), view.y - p.size.y - 4.0)).round()
		return
	if field.picker_box.has_node("StoreCard") or field.picker_box.has_node("TradeCard"):               # UI4: at the right, under the clock; the view slides across once when the store stands behind it
		p.reset_size()
		p.position = Vector2(view.x - p.size.x - 12.0, minf(under_clock() + 6.0, view.y - p.size.y - 4.0)).round()
		var to_left: float = field.cam.unproject_position(field.popup_at).x - (p.position.x - 60.0)
		if str(p.get_meta("slid_for", "")) != "store" and field.cam.get("target") != null:
			p.set_meta("slid_for", "store")
			if to_left > 0.0:
				var r: Vector3 = field.cam.global_transform.basis.x
				var per: float = absf(field.cam.unproject_position(field.popup_at + r).x - field.cam.unproject_position(field.popup_at).x)
				var stood: Vector3 = field.cam.target
				field.cam.target += Vector3(r.x, 0.0, r.z).normalized() * to_left / maxf(per, 0.5)
				_slid = [stood, field.cam.target]
		return
	var at: Vector3 = field.popup_at
	var mid: Vector2 = field.cam.unproject_position(at)
	if field.picker_box.has_node("HomeCard"):                # UI3: the house card stands at the left; the view moves aside once when it lies over the house
		var SC: Dictionary = SideCard.S()
		p.reset_size()
		p.position = Vector2(float(SC.left), maxf(4.0, minf(float(SC.top), view.y - p.size.y - 4.0))).round()
		if str(p.get_meta("slid_for", "")) != field._card_for and field.cam.get("target") != null:
			p.set_meta("slid_for", field._card_for)
			var e: Vector2 = field.cam.unproject_position(at + field.cam.global_transform.basis.x * float(field.popup_half))
			var wide := maxf(absf(e.x - mid.x), 24.0)
			var over := p.position.x + p.size.x + 24.0 - (mid.x - wide)
			if over > 0.0:
				var right: Vector3 = field.cam.global_transform.basis.x
				var stood: Vector3 = field.cam.target
				field.cam.target -= Vector3(right.x, 0.0, right.z).normalized() * over * float(field.popup_half) / wide
				_slid = [stood, field.cam.target]
		return
	var pad: float = p.get_theme_stylebox("panel").get_minimum_size().y
	if _door.is_equal_approx(Vector2(at.x, at.z)):           # FIT1: opened from the top bar: at the left, wherever the well stands
		var SD: Dictionary = SideCard.S()
		p.position = Vector2(float(SD.left), float(SD.top))
		p.reset_size()
		fit.fit(foot(p) - float(SD.top) - pad)
		p.reset_size()
		return
	_door = Vector2.INF
	var half := 60.0                                       # how wide the thing is on screen, roughly
	var edge: Vector2 = field.cam.unproject_position(at + field.cam.global_transform.basis.x * float(field.popup_half))
	half = maxf(absf(edge.x - mid.x), 24.0)
	p.reset_size()
	var top := float(cfg.sizes.bar_height) + 8.0
	var bottom := view.y - 150.0 - menu_extra()
	var x := mid.x + half + 16.0
	if x + p.size.x > view.x - 8.0:
		x = mid.x - half - 16.0 - p.size.x
	x = clampf(x, 8.0, view.x - p.size.x - 8.0)
	if clock_plate and x + p.size.x > clock_plate.position.x - 4.0:   # U1: never over the clock and the speed buttons
		top = under_clock() + 6.0
	fit.fit(maxf(bottom, strip.global_position.y - 6.0 if strip.visible else 0.0) - top - pad)      # FIT1: what is longer than the room over the tools' row scrolls
	p.reset_size()
	var y := clampf(mid.y - p.size.y * 0.5, top, maxf(top, bottom - p.size.y))
	p.position = Vector2(x, y)


## O12: the view slid across for a wide card that is closed now: back to where it stood, if he has not moved it since.
func slide_back() -> void:
	if not _slid.is_empty() and field.cam != null and (field.cam.target as Vector3).is_equal_approx(_slid[1]):
		field.cam.target = _slid[0]
	_slid = []

var _more_parts := false
var _parts_left := []                      # FPS2: the parts of the bar and the words that are still to be brought up to date, one in each picture
var _slid := []                           # O12: [where the view stood before it slid for a card, where it slid to]


## Check the screen as it stands: is every visible part inside the window, and is any text cut
## off? Prints one line per fault and a summary. (--uicheck)
func check(root: Node) -> int:
	var view := get_viewport().get_visible_rect()
	var faults := 0
	var seen := 0
	var stack: Array = [root]
	while stack.size() > 0:
		var n: Node = stack.pop_back()
		var c := n as Control
		if c != null and not c.is_visible_in_tree():
			continue
		for ch in n.get_children():
			stack.append(ch)
		if c == null or c.size.x <= 0.0:
			continue
		if c.get_parent() is ScrollContainer or (c.get_parent() and c.get_parent().get_parent() is ScrollContainer):
			continue                                        # inside a scrolling list: may be taller than it
		seen += 1
		var r := c.get_global_rect()
		if r.position.x < -0.5 or r.position.y < -0.5 or r.end.x > view.size.x + 0.5 or r.end.y > view.size.y + 0.5:
			if _in_scroll(c):
				continue
			faults += 1
			print("UI check: off the screen: ", c.get_path(), " ", r)
		var l := c as Label
		if l != null and (l.get_minimum_size().x > l.size.x + 0.5 or l.get_minimum_size().y > l.size.y + 0.5):
			faults += 1
			print("UI check: text cut off: ", l.get_path(), " '", l.text.left(40), "'")
		var b := c as Button
		if b != null and b.get_minimum_size().x > b.size.x + 0.5:
			faults += 1
			print("UI check: button text cut off: ", b.get_path(), " '", b.text.left(40), "'")
	print("UI check at %d x %d: %d parts looked at, %d faults" % [int(view.size.x), int(view.size.y), seen, faults])
	return faults


func _in_scroll(c: Node) -> bool:
	var p := c.get_parent()
	while p != null:
		if p is ScrollContainer:
			return true
		p = p.get_parent()
	return false


func _input(e: InputEvent) -> void:
	if e is InputEventMouse:
		_mouse = (e as InputEventMouse).position

# ---------------------------------------------------------------- plot drawing: the round buttons by a zone
## Beside the shape being drawn: undo the last point, drop the drawing, and the big tick. Beside a picked zone
## (D3): the big hammer and bin for every planned house, more, fewer and rotate for this zone; on each planned
## house a small hammer and bin. They keep their size on the screen; the small ones hide when zoomed far out.
var zone_layer: Control
var _zone_for := ""
var _zone_group := {}                    # name -> [Button, offset from the group's spot]
var _zone_each := []                     # [{"pid", "hammer": Button, "bin": Button}]
var _zone_icons := {}


func _zone_icon(n: String) -> Texture2D:
	if not _zone_icons.has(n):
		_zone_icons[n] = load("res://ui/plot_draw/%s.svg" % n)
	return _zone_icons[n]


func _round(nm: String, icon: String, size: float, col: Color, tip: String, action: Callable) -> Button:
	var b := Button.new()
	b.name = nm
	b.icon = _zone_icon(icon)
	b.expand_icon = true
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.custom_minimum_size = Vector2(size, size)
	b.size = Vector2(size, size)
	b.focus_mode = Control.FOCUS_NONE
	b.tooltip_text = tip
	for st in ["normal", "hover", "pressed", "disabled"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = col.lightened(0.15) if st == "hover" else (Color(col, 0.45) if st == "disabled" else col)
		sb.set_corner_radius_all(int(size * 0.5))
		sb.set_border_width_all(2)
		sb.border_color = Color.WHITE
		sb.set_content_margin_all(size * 0.2)
		sb.shadow_color = Color(0, 0, 0, 0.35)
		sb.shadow_size = 3
		b.add_theme_stylebox_override(st, sb)
	b.pressed.connect(action)
	zone_layer.add_child(b)
	return b


func zone_buttons_place() -> void:
	if field == null:
		return
	if zone_layer == null:
		zone_layer = Control.new()
		zone_layer.name = "ZoneButtons"
		zone_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
		zone_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(zone_layer)
		move_child(zone_layer, 0)
	var spot: Dictionary = field.zd_button_spot()
	var key: String = str(field.zd_ui_key()) + "|" + str(spot.get("what", ""))
	if key != _zone_for:
		_zone_for = key
		for c in zone_layer.get_children():
			zone_layer.remove_child(c)
			c.queue_free()
		_zone_group = {}
		_zone_each = []
		_zone_build(str(spot.get("what", "")))
	var clay := Color(0.72, 0.27, 0.16)
	if spot.has("at"):
		var takes: bool = str(spot.what) != "draw" or field.zd_spot_settled()   # A9: a click just after they moved is meant for the ground
		for nm in _zone_group:
			var b: Button = _zone_group[nm][0]
			b.mouse_filter = Control.MOUSE_FILTER_STOP if takes else Control.MOUSE_FILTER_IGNORE
			b.position = (spot.at as Vector2) + (_zone_group[nm][1] as Vector2) - b.size * 0.5
			b.visible = true
	else:
		for nm in _zone_group:
			(_zone_group[nm][0] as Button).visible = false
	if goal_rows != null and goal_rows.by_hammer != null:      # GOAL1: what the homes take, over the hammer (under it lie the strip and the messages)
		var pill := goal_rows.by_hammer
		pill.visible = spot.has("at") and str(spot.what) == "zone"
		if pill.visible:
			pill.position = ((spot.at as Vector2) + Vector2(-pill.size.x * 0.5 - 30.0, -float(GoalBox.cfg.pill_up) - pill.size.y * 0.5)).round()
	for e in _zone_each:
		var w: Dictionary = field.zd_house_spot(str(e.pid))
		var show: bool = not w.is_empty()
		(e.hammer as Button).visible = show
		(e.bin as Button).visible = show
		if show:
			(e.hammer as Button).position = (w.at as Vector2) + Vector2(0, -15) - (e.hammer as Button).size * 0.5
			(e.bin as Button).position = (w.at as Vector2) + Vector2(0, 15) - (e.bin as Button).size * 0.5
	if clay == Color.BLACK:
		pass


func _zone_build(what: String) -> void:
	var clay := Color(0.72, 0.27, 0.16)
	var dark := Color(0.17, 0.13, 0.09)
	if what == "draw":
		var d := PlotDraw.drawing
		var u := _round("Zone_back", "undo", 44, dark, PlotDraw.say("undo_pt"), func():
			field.zd_right(true)
			update())
		_zone_group["Zone_back"] = [u, Vector2(-34, -25)]
		var bn := _round("Zone_drop", "bin", 44, dark, PlotDraw.say("drop"), func():
			field.zd_escape()
			update())
		_zone_group["Zone_drop"] = [bn, Vector2(-34, 25)]
		var tk := _round("Zone_tick", "tick", 60, clay, PlotDraw.say("tick"), func():
			field.zd_finish()
			update())
		tk.disabled = d.size() < int(PlotDraw.cfg.min_points)
		_zone_group["Zone_tick"] = [tk, Vector2(32, 0)]
	elif what == "zone":
		_zone_build_zone(clay, dark)


## D3: the big hammer and bin (every planned house in every zone), more, fewer and rotate (this zone), and
## on each planned house a small hammer with a small bin under it.
func _zone_build_zone(clay: Color, dark: Color) -> void:
	var rot := _round("Zone_rotate", "rotate", 44, dark, PlotDraw.say("rotate"), func():
		field.zd_rotate()
		update())
	rot.disabled = not field.zd_can_rotate()
	_zone_group["Zone_rotate"] = [rot, Vector2(-100, -25)]
	var bin := _round("Zone_bin_all", "bin", 60, dark, PlotDraw.say("bin_all"), func():
		field.zd_bin_all()
		update())
	_zone_group["Zone_bin_all"] = [bin, Vector2(-100, 30)]
	var ham := _round("Zone_hammer_all", "hammer", 60, clay, PlotDraw.say("hammer_all"), func():
		field.zd_approve_all()
		update())
	_zone_group["Zone_hammer_all"] = [ham, Vector2(-30, 0)]
	for g in [] if field.singles().one(PlotDraw.picked) else [      # (PLOT1: one plot, one house)
			["Zone_plus", "plus", 1, Vector2(38, -25), "more_n"], ["Zone_minus", "minus", -1, Vector2(38, 25), "fewer_n"]]:
		var step := int(g[2])
		var tip := PlotDraw.say(str(g[4]))
		var b := _round(str(g[0]), str(g[1]), 44, dark, tip, func():
			field.zd_more(step)
			update())
		b.mouse_entered.connect(func():                            # A8 (v1.345): whether it can be done is worked out when pointed at, not at every tick
			var why: String = field.zd_more_why(step)
			b.disabled = why != ""
			b.tooltip_text = tip + ("" if why == "" else " (" + why + ")"), CONNECT_ONE_SHOT)
		_zone_group[str(g[0])] = [b, g[3]]
	for h in field._zd_list(-1):
		var pid := str(h.pid)
		var hb := _round("ZH_hammer_" + pid.replace(":", "_"), "hammer", 26, clay, PlotDraw.say("hammer_one"), func():
			field.zd_approve_one(pid)
			update())
		var bb := _round("ZH_bin_" + pid.replace(":", "_"), "bin", 26, dark, PlotDraw.say("bin_one"), func():
			field.zd_bin_one(pid)
			update())
		hb.visible = false
		bb.visible = false
		_zone_each.append({"pid": pid, "hammer": hb, "bin": bb})


## WHY2: what a town has at this moment, by the names of the Production screen: the stock, the purse, and (NUM1) the foods and the firewood that lie in its stores and on its stalls; "*live" = those are known.
func _held_now(tid: int) -> Dictionary:
	var b: Dictionary = Towns.book(tid) if Towns.on else {"stock": Trades.stock, "purse": Coin.purse}
	var out: Dictionary = (b.stock as Dictionary).duplicate()
	out["coin"] = int(b.purse)
	out["*live"] = LiveFish.on() and LiveFish.towns.has(tid)
	if out["*live"]:
		var there := LiveFish.there(LiveFish.towns[tid])
		for g in there:
			if not Records.is_stored(str(g)):
				out[g] = int(there[g])
	var all := 0
	for g in out:
		all += int(out[g]) if Records.is_food(str(g)) else 0
	out["food"] = all
	return out


## FOOD1: what the finder of the first cause looks at in this town, for "To fix it" of the production screen.


func _fix_grows(tid: int, g: String) -> Dictionary:             # GROW1
	return WhyGo.grows(field, tid, g) if is_instance_valid(field) else {}


func _fix_facts(tid: int) -> Dictionary:
	return WhyFacts.of(field, tid) if is_instance_valid(field) else {}
