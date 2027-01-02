class_name GameUI
extends CanvasLayer
## The game's screen (island-run-plan.md, U1). Layout and colours: data/ui.json.
## Input and drawing only: it asks PlotField for what to show and calls its functions; no game
## rule lives here.

static var cfg := {}
const DecorBar := preload("res://scripts/decor_bar.gd")
var field: PlotField
var carrier_list: CarrierList           # IDLE1: everybody who carries, while Logistics is open
var why_sign: WhySign                   # WHY2: over the free plots, while no home can be built
var light_sign: LightSign               # LH1
var _shares := {}                       # WHY2: need -> how many percent had it half a second ago
var version_text := ""
var clock_text := Callable()            # supplied by main.gd: the hour as words
var test_tools := Callable()            # supplied by main.gd: (on) shows or hides its test switches
var test_open := false
var hidden := false                     # pictures without the screen (--shots without --ui)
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
var hint: HintView                       # HELP1: where it is done, once, when he has not got on
var hints_btn: Button                    # HELP1: Menu, hints on/off
var hints_again: Button
var menu: PanelContainer
var saves_box: VBoxContainer
var marks_btn: Button                        # N6: Menu, the signs over houses that are ready
var movers_btn: Button                       # follow-on D: Menu, Movers on/off
var movers_row: HBoxContainer                # v1.277: how fast they walk
var movers_lbl: Label
var map_btn: Button                          # overnight 5: Map layers
var test_window: PanelContainer              # overnight 6: the Test tools, one window with tabs
var test_tabs: TabContainer
var test_filter: LineEdit
var map_panel: PanelContainer
var map_tip: Label                 # v1.141: the save and load buttons in the menu
var menu_btn: Button
var picture_btn: Button              # Menu, Graphics
var graphics_page: GraphicsPage      # GS1
var this_game: HBoxContainer              # START1: the Menu's line on how this game was begun
var speed_btns := {}                     # U1: the speed buttons in the top bar, by their names in data/play.json arrivals.speeds
var paused_lbl: Label
var reach_btn: Button
var test_btn: Button
var toast_panel: PanelContainer
var fault_btn: Button                    # FR1
var toast_label: Label
var _toast_t := 0.0
var clock_lbl: Label
var town_btn: Button                    # F1: which town the bar shows; FIT1: a click opens its panel
var next_btn: Button                    # FIT1: the next town
var _tick := 0.0
var _big := false                       # UI1: a big card (the dock's) is open
var credits: PanelContainer             # N12: who plays what, beside the Menu
var fits := {}                          # FIT1: panel -> its FitScroll: it never reaches under the tool bar
var _popup_was = null                   # FIT1: what the pop-up was about (field.popup_at): another one begins at its top
var _door := Vector2.INF                # FIT1: where the well stands whose panel was opened by the town's name
var production: ProductionUI            # P2: the production screen
var chain: ChainUI                      # v1.170: the resource chain screen
var book := TownBookView.new()          # BOOK1: the town's book, and its button beside the date


static var icon_list := {}

## The picture called `name` (data/icons.json, top_bar or build_cards), or null when there is none.
static func icon(name: String) -> Texture2D:
	ready()
	if icon_list.is_empty():
		var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/icons.json"))
		for set_name in ["top_bar", "build_cards"]:
			for k in d[set_name]:
				icon_list[k] = str(d[set_name][k].file)
	if not icon_list.has(name) or not ResourceLoader.exists(icon_list[name]):
		return null
	return preload("res://scripts/pictures_ahead.gd").have(icon_list[name])


## Put a picture on a button: beside the text (top = false) or above it (a card).
static func set_icon(b: Button, name: String, width: int, top := false) -> void:
	var t := icon(name)
	if t == null:
		return
	b.icon = t
	b.expand_icon = true
	b.add_theme_constant_override("icon_max_width", width)
	if top:
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP


static func ready() -> void:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/ui.json"))


static func col(name: String, alpha := 1.0) -> Color:
	ready()
	var c: Array = cfg.colours[name]
	return Color(c[0], c[1], c[2], alpha)


## How strongly two colours differ, by the usual rule (1 = the same, 21 = black on white).
static func contrast(a: Color, b: Color) -> float:
	var lum := func(c: Color) -> float:
		var f := func(v: float) -> float:
			return v / 12.92 if v <= 0.03928 else pow((v + 0.055) / 1.055, 2.4)
		return 0.2126 * f.call(c.r) + 0.7152 * f.call(c.g) + 0.0722 * f.call(c.b)
	var la: float = lum.call(a)
	var lb: float = lum.call(b)
	return (maxf(la, lb) + 0.05) / (minf(la, lb) + 0.05)


static func panel_style(border := false) -> StyleBoxFlat:
	ready()
	var sb := StyleBoxFlat.new()
	sb.bg_color = col("panel", float(cfg.colours.panel_alpha))
	sb.set_corner_radius_all(5)
	sb.set_content_margin_all(10)
	if border:
		sb.border_color = col("accent")
		sb.set_border_width_all(1)
	return sb


static func style_label(l: Label, kind := "text") -> Label:
	ready()
	l.begin_bulk_theme_override()                              # (tool stops: one change of looks, not one after the other: each has the words set again)
	l.add_theme_color_override("font_color", col(kind if kind != "big" else "heading"))
	l.add_theme_font_size_override("font_size", int(cfg.sizes[kind if cfg.sizes.has(kind) else "text"]))
	l.end_bulk_theme_override()
	return l


static func style_button(b: Button, chosen := false) -> Button:
	ready()
	b.begin_bulk_theme_override()
	for state in ["normal", "hover", "pressed", "disabled", "focus"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = col("raised_hover" if state == "hover" or state == "pressed" else "raised")
		sb.set_corner_radius_all(4)
		sb.content_margin_left = 12
		sb.content_margin_right = 12
		sb.content_margin_top = 6
		sb.content_margin_bottom = 6
		if chosen:
			sb.border_color = col("accent")
			sb.set_border_width_all(2)
		b.add_theme_stylebox_override(state, sb)
	b.add_theme_color_override("font_color", col("text"))
	b.add_theme_color_override("font_hover_color", col("text"))
	b.add_theme_color_override("font_pressed_color", col("heading"))
	b.add_theme_color_override("font_disabled_color", col("quiet"))
	b.add_theme_font_size_override("font_size", int(cfg.sizes.text))
	b.end_bulk_theme_override()
	b.focus_mode = Control.FOCUS_NONE
	return b


func _button(parent: Control, text: String, tip: String, action: Callable) -> Button:
	var b := style_button(Button.new())
	b.text = text
	b.tooltip_text = tip
	b.pressed.connect(action)
	parent.add_child(b)
	return b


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


func _top_bar() -> void:
	var bar := PanelContainer.new()
	bar.name = "TopBar"
	bar.anchor_right = 1.0
	bar.custom_minimum_size = Vector2(0, float(cfg.sizes.bar_height))
	var sb := panel_style()
	sb.set_corner_radius_all(0)
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	bar.add_theme_stylebox_override("panel", sb)
	add_child(bar)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	bar.add_child(row)
	TownBar.ready()
	_bar_row(row)                                           # plan T1 (v1.201): pictures with numbers, the name plate in the middle
	_clock_plate()
	# overnight 5: the Map layers panel drops from the top right, like the menu
	MapLayers.ready()
	map_panel = PanelContainer.new()
	map_panel.name = "MapLayers"
	map_panel.anchor_left = 1.0
	map_panel.anchor_right = 1.0
	map_panel.offset_top = under_clock() + 6
	map_panel.offset_right = -12
	map_panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	map_panel.add_theme_stylebox_override("panel", panel_style())
	map_panel.visible = false
	add_child(map_panel)
	var lb := VBoxContainer.new()
	fits[map_panel] = FitScroll.between(map_panel, lb)       # FIT1
	var lh := style_label(Label.new(), "heading")
	lh.text = "Map layers"
	lb.add_child(lh)
	for key in MapLayers.cfg.layers:
		var cb := CheckBox.new()
		cb.text = str(MapLayers.cfg.names.get(key, key))
		cb.button_pressed = MapLayers.ticked(str(key))
		cb.focus_mode = Control.FOCUS_NONE
		cb.name = "Layer_" + str(key)
		var k: String = str(key)
		cb.toggled.connect(func(v: bool): MapLayers.set_layer(k, v))
		lb.add_child(cb)
	if MapLayers.cfg.has("clean"):                           # v1.282: the clean view
		var cc := CheckBox.new()
		cc.text = str(MapLayers.cfg.clean.name)
		cc.tooltip_text = str(MapLayers.cfg.clean.tip)
		cc.button_pressed = MapLayers.clean_on()
		cc.focus_mode = Control.FOCUS_NONE
		cc.name = "Layer_clean"
		cc.toggled.connect(func(v: bool): MapLayers.set_clean(v))
		lb.add_child(cc)
	if Track.on():                                           # plan T3: pick a good to show on the map
		var tl := style_label(Label.new(), "heading")
		tl.text = str(Track.cfg.words.layer)
		lb.add_child(tl)
		track_pick = HFlowContainer.new()
		track_pick.name = "TrackPick"
		track_pick.custom_minimum_size.x = 260
		lb.add_child(track_pick)
	var ln := style_label(Label.new(), "quiet")
	ln.text = str(MapLayers.cfg.note) % int(MapLayers.cfg.icons_from)
	ln.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ln.custom_minimum_size.x = 260
	lb.add_child(ln)
	map_tip = style_label(Label.new(), "text")                # the name of the map icon under the mouse
	map_tip.name = "MapTip"
	map_tip.visible = false
	map_tip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(map_tip)
	# the menu drops from the top right
	menu = PanelContainer.new()
	menu.name = "Menu"
	menu.anchor_left = 1.0
	menu.anchor_right = 1.0
	menu.offset_top = under_clock() + 6
	menu.offset_right = -12
	menu.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	menu.add_theme_stylebox_override("panel", panel_style())
	menu.visible = false
	add_child(menu)
	GameStart.ready()
	var mb := VBoxContainer.new()
	fits[menu] = FitScroll.between(menu, mb)                 # FIT1
	var first := _two(mb)                                    # (two to a row, so that the whole menu, the keys too, fits over the tool bar)
	_button(first, "New game", "Choose a land and how to begin. Nothing is lost before you press Start.", func():   # START1: which land, and Calm, Normal or Hard, are chosen on a screen of its own
		menu.visible = false
		StartScreen.open(self)).name = "NewGame"
	this_game = HBoxContainer.new()                          # START1: what this game was begun with
	this_game.name = "ThisGameRow"
	this_game.add_theme_constant_override("separation", 8)
	this_game.tooltip_text = str(GameStart.cfg.words.menu_tip)
	mb.add_child(this_game)
	# T1: Test tools lives in the Menu
	test_btn = _button(first, "Test tools", "The switches and ready-made layouts used for testing looks: ground, layouts, palettes, time of day.", func():
		menu.visible = false
		set_test(not test_open))
	test_btn.name = "TestTools"
	var vl := style_label(Label.new(), "quiet")
	vl.text = version_text
	vl.name = "VersionFull"
	mb.add_child(vl)
	var looks := _two(mb)
	movers_btn = _button(looks, "", "The people, mules and carts on the lanes: the trips the rules work out, drawn. Off = nobody to be seen; the town runs the same.", func():
		MoversView.on = not MoversView.on
		update())
	movers_row = HBoxContainer.new()                       # v1.277: shown while the movers are on
	movers_row.name = "MoversPace"
	looks.add_child(movers_row)
	var pace_step := func(by: int) -> void:
		Movers.step_pace(by)
		if field.movers:
			field.movers.dirty = true
		update()
	_button(movers_row, "Slower", "They walk slower. Only how they look: the town runs the same.", pace_step.bind(-1)).name = "MoversSlower"
	movers_lbl = style_label(Label.new(), "quiet")
	movers_lbl.name = "MoversSpeed"
	movers_row.add_child(movers_lbl)
	_button(movers_row, "Faster", "They walk faster. Only how they look: the town runs the same.", pace_step.bind(1)).name = "MoversFaster"
	Upgrades.ready_cfg()
	marks_btn = _button(looks, "", str(Upgrades.cfg.words.menu_tip), func():      # N6
		Upgrades.show_marks = not Upgrades.show_marks
		update())
	marks_btn.name = "UpgradeMarks"
	Hints.ready()                                          # HELP1
	var hint_row := _two(mb)
	hints_btn = _button(hint_row, "", str(Hints.cfg.menu.tip), func():
		Hints.switch_to(not Hints.on)
		update())
	hints_btn.name = "Hints"
	hints_again = _button(hint_row, str(Hints.cfg.menu.again), str(Hints.cfg.menu.again_tip), func():
		Hints.again()
		hint.forget()
		update())
	hints_again.name = "HintsAgain"
	saves_box = VBoxContainer.new()                        # v1.141: save and load
	mb.add_child(saves_box)
	var more := _two(mb)
	fault_btn = _button(more, "", str(FaultReport.menu_tip()), func():   # FR1
		menu.visible = false
		field.get_parent().get_node("FaultReport").pack())
	fault_btn.name = "FaultReports"
	fault_btn.icon = load(str(FaultReport.cfg.icon))
	fault_btn.add_theme_constant_override("icon_max_width", 22)
	reach_btn = _button(more, "", "Shows over each house which needs have a supplier in reach of its door.", func():
		field.reach_btn.pressed.emit()
		update())
	if Quality.can():                                       # GS1: the graphics settings, on a page of their own
		Quality.ready()
		graphics_page = GraphicsPage.new()
		picture_btn = _button(more, "", str(Quality.cfg.words.menu_tip), graphics_page.open)
		picture_btn.name = "GraphicsButton"
		add_child(graphics_page)
		graphics_page.setup(self)
	_music_row(mb)
	var help := style_label(Label.new(), "quiet")
	help.text = str(cfg.help)
	mb.add_child(help)


## FIT1: a row of the Menu; its buttons share its width.
func _two(mb: Control) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.child_entered_tree.connect(func(c: Node) -> void:
		if c is Button:
			(c as Button).size_flags_horizontal = Control.SIZE_EXPAND_FILL)
	mb.add_child(row)
	return row


## A row of the Menu for something that is heard: its picture, the volume, on or off. `what` has volume, on, set_volume and set_on. Named MusicRow, MusicVolume, MusicOn (and PlaceRow ...).
func _sound_row(mb: Control, id: String, words: String, picture: Callable, what: Node) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.name = id + "Row"
	mb.add_child(row)
	var note := Control.new()
	note.custom_minimum_size = Vector2(24, 24)
	note.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	note.tooltip_text = words
	note.draw.connect(picture.bind(note))
	row.add_child(note)
	var vol := HSlider.new()
	vol.name = id + "Volume"
	vol.max_value = 1.0
	vol.step = 0.05
	vol.value = what.volume
	vol.custom_minimum_size.x = 260
	vol.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	vol.focus_mode = Control.FOCUS_NONE
	vol.scrollable = false                                   # FIT1: (the wheel moves the menu, not the sound)
	vol.tooltip_text = words + " volume"
	vol.value_changed.connect(what.set_volume)
	row.add_child(vol)
	var sw := CheckButton.new()
	sw.name = id + "On"
	sw.button_pressed = what.on
	sw.focus_mode = Control.FOCUS_NONE
	sw.tooltip_text = words + " on or off"
	sw.toggled.connect(what.set_on)
	row.add_child(sw)
	return row


## N12: the Menu's music row, in pictures: a note, the volume, on or off, and © for who plays what.
func _music_row(mb: Control) -> void:
	var music := Music.new()
	add_child(music)
	var row := _sound_row(mb, "Music", "Music", func(note: Control) -> void:      # two joined notes, drawn: not every font has the sign
		var c := col("heading")
		note.draw_circle(Vector2(6, 19), 4.0, c)
		note.draw_circle(Vector2(18, 17), 4.0, c)
		note.draw_line(Vector2(9, 19), Vector2(9, 5), c, 2.0)
		note.draw_line(Vector2(21, 17), Vector2(21, 3), c, 2.0)
		note.draw_line(Vector2(8, 6), Vector2(22, 4), c, 4.0), music)
	var screen := MusicScreen.new()                          # DEMO-MUSIC1: the name at the bottom left, Skip, Remove, the list
	add_child(screen)
	screen.setup(self, music, row.get_node("MusicOn"), row)
	place_sounds = PlacePlayer.new()                         # SOUND1
	place_sounds.setup(field, music)
	add_child(place_sounds)
	_sound_row(mb, "Place", "Sound of the place", func(note: Control) -> void:    # a wave running up, and one behind it
		var c := col("heading")
		for k in 3:
			var y := 7.0 + k * 6.0
			var pts := PackedVector2Array()
			for i in 13:
				pts.append(Vector2(1.0 + i * 1.85, y - sin(i / 12.0 * TAU * 1.5) * 2.6))
			note.draw_polyline(pts, c, 2.0, true), place_sounds)
	credits = _credits_panel()
	var panel := credits
	_button(row, "©", "Credits: whose music, pictures and code.", func():
		panel.visible = not panel.visible
		if panel.visible:
			panel.move_to_front()                              # over the goal card
			panel.offset_right = menu.offset_right - menu.size.x - 8).name = "CreditsButton"
	menu.visibility_changed.connect(func() -> void:
		if not menu.visible:
			panel.visible = false)


const HEARD := {"game": 5, "built": 4, "painting": 3, "music": 2, "sound": 1}      # these first


## The game's own credits: the entries of data/credits.json that are in the game, beside the Menu.
func _credits_panel() -> PanelContainer:
	var panel := PanelContainer.new()
	panel.name = "Credits"
	panel.anchor_left = 1.0
	panel.anchor_right = 1.0
	panel.offset_top = under_clock() + 6
	panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	panel.add_theme_stylebox_override("panel", panel_style(true))
	panel.visible = false
	add_child(panel)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(430, 460)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 10)
	scroll.add_child(list)
	var all: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/credits.json")).entries
	all.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(HEARD.get(str(a.kind), 0)) > int(HEARD.get(str(b.kind), 0)))
	for e in all:
		if not bool(e.in_game):
			continue
		var lines := PackedStringArray([str(e.what)])
		for k in ["who", "work", "licence", "notice", "url", "note"]:
			if e.has(k):
				lines.append(str(e[k]))
		var l := style_label(Label.new(), "quiet")
		l.text = "\n".join(lines)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		list.add_child(l)
	return panel


## v1.141: the save and load buttons in the menu, worked out afresh each time it opens. N28: the autosave and ten slots, each with what is in it.
func open_menu() -> void:
	update()                                                # HELP1: ("Show them all again" is there as soon as one has gone, in a pause too)
	menu.visible = true
	(fits[menu] as FitScroll).scroll_vertical = 0
	fault_btn.text = FaultReport.menu_words()
	StartScreen.summary(this_game)                           # START1
	_fill_saves()


func _fill_saves() -> void:
	for c in saves_box.get_children():
		saves_box.remove_child(c)
		c.queue_free()
	var W: Dictionary = cfg.saves
	var head := style_label(Label.new(), "quiet")
	head.text = str(W.head)
	saves_box.add_child(head)
	var grid := GridContainer.new()
	grid.name = "Slots"
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 24)
	saves_box.add_child(grid)
	var order: Array = ["auto", ""]                          # the autosave in a line of its own, then 1 to 5 on the left and 6 to 10 on the right
	for k in 5:
		order.append_array([str(k + 1), str(k + 6)])
	for slot: String in order:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		grid.add_child(row)
		if slot == "":
			continue
		var inside := SaveGame.inside(slot)
		var full := inside != ""
		var nm := style_label(Label.new(), "text")
		nm.text = SaveGame.slot_name(slot)
		nm.custom_minimum_size.x = float(W.name_width)
		row.add_child(nm)
		var what := style_label(Label.new(), "quiet")
		what.name = "Inside_" + slot
		what.text = inside if full else str(W.auto_empty if slot == "auto" else W.empty)
		what.tooltip_text = what.text
		what.mouse_filter = Control.MOUSE_FILTER_PASS
		what.clip_text = true
		what.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		what.custom_minimum_size.x = float(W.inside_width)
		row.add_child(what)
		if slot != "auto":
			_button(row, str(W.save), str(W.save_over) if full else str(W.save_tip), func():
				menu.visible = false
				field.save_game(slot)).name = "Save_" + slot
		if full:
			_button(row, str(W.load), str(W.load_tip), func():
				menu.visible = false
				ask_load(slot)).name = "Load_" + slot


## N32: New game and loading a save ask first, for the game as it is would be lost: save it first, go on without, or cancel. Not while there is
## nothing yet to lose.
func leave_for_new(go: Callable) -> void:
	_ask_leave(str(cfg.ask.new_title), str(cfg.ask.new_then), "", go)


func ask_load(slot: String) -> void:
	_ask_leave(str(cfg.ask.load_title) % SaveGame.slot_name(slot), str(cfg.ask.load_then), slot, func(): field.load_game(slot))


func _ask_leave(title: String, then: String, slot: String, go: Callable) -> void:
	if field.services.is_empty() and Plots.saved.is_empty() and Play.families() == 0:
		go.call()
		return
	var A: Dictionary = cfg.ask
	var to := SaveGame.spare(slot)
	var answers := []
	if to != "":
		answers.append({"words": str(A.save_first) % SaveGame.slot_name(to), "tip": str(A.save_over) % SaveGame.inside(to) if SaveGame.inside(to) != "" else str(A.save_empty)})
	answers.append_array([{"words": A.leave, "tip": A.leave_tip}, {"words": A.cancel}])
	AskBox.open(self, title, str(A.lost) % then + (" " + str(A.full) if to == "" else ""), answers, func(n: int):
		if to == "":
			n += 1
		if n == 0:
			field.save_game(to)
			SaveGame.settle()                                     # (this town is about to go: only when it is written down)
			if SaveGame.failed:
				field._save_said(SaveGame.done())
				return
		if n <= 1:
			go.call())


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


## Long words broken into lines for a tip (Godot's own tips never wrap).
static func wrap_tip(t: String) -> String:
	var out := PackedStringArray()
	for para in t.split("\n"):
		var line := ""
		for w in para.split(" "):
			if line != "" and line.length() + w.length() + 1 > int(cfg.bar.wrap):
				out.append(line)
				line = w
			else:
				line = w if line == "" else line + " " + w
		out.append(line)
	return "\n".join(out)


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


## A square picture button's look: a thin frame, lit when chosen. tint: colour a line picture (the models' pictures keep theirs).
static func square_style(b: Button, chosen: bool, tint: bool) -> void:
	for state in ["normal", "hover", "pressed", "disabled", "focus"]:
		var sb := StyleBoxFlat.new()
		var over: bool = state == "hover" or state == "pressed"
		sb.bg_color = col("accent") if chosen else col("raised_hover" if over else "raised")
		sb.border_color = col("accent", 1.0 if chosen or over else 0.45)
		sb.set_border_width_all(1)
		sb.set_corner_radius_all(6)
		sb.set_content_margin_all(4)
		b.add_theme_stylebox_override(state, sb)
	if tint:
		var c := col("panel") if chosen else col("text")
		for n in ["icon_normal_color", "icon_hover_color", "icon_pressed_color", "icon_hover_pressed_color"]:
			b.add_theme_color_override(n, c)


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


## A trade's tip; Y2 (26 Dec 2026): for a fishing family with the line on where its boat lies.
static func use_tip(use: String) -> String:
	var t := str(Uses.cfg.uses[use].get("tip", ""))
	return t + (" " + Berthing.words("beach") if use == "fishing" else "")


## Y2 (26 Dec 2026): what a dock, a pier, a quay or a slipway means for a fishing boat, as a line of its own in its tip.
static func berth_tip(k: String) -> String:
	var t := Berthing.words(k)
	return "\n" + wrap_tip(t) if t != "" else ""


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


## Show or hide the test switches: the old right-hand panel and main.gd's rows of buttons.
func set_test(on: bool) -> void:
	test_open = on
	if test_btn:
		style_button(test_btn, on)
	if test_window != null:                                   # overnight 6: one window; nothing else spread over the game
		test_window.visible = on and not hidden
		if field and field.old_panel:
			field.old_panel.visible = false
		if test_tools.is_valid():
			test_tools.call(false)
		return
	if field and field.old_panel:
		field.old_panel.visible = on
	if test_tools.is_valid():
		test_tools.call(on and not hidden)


## Overnight 6: gather every test switch (the row across the top, the time strip, the old right-hand
## panel) into one window with tabs and a filter. The controls are moved, not copied, so each keeps
## what it does. `exclude`: the game's own tools (they are on the bottom bar).
func build_test_window(sources: Array, exclude: Array) -> void:
	var T: Dictionary = cfg.get("test_window", {})
	test_window = PanelContainer.new()
	test_window.name = "TestToolsWindow"
	test_window.set_anchors_preset(Control.PRESET_CENTER)
	var sz := Vector2(float(T.get("size", [860, 560])[0]), float(T.get("size", [860, 560])[1]))
	test_window.custom_minimum_size = sz
	test_window.offset_left = -sz.x * 0.5
	test_window.offset_top = -sz.y * 0.5
	test_window.offset_right = sz.x * 0.5
	test_window.offset_bottom = sz.y * 0.5
	test_window.add_theme_stylebox_override("panel", panel_style())
	test_window.visible = false
	add_child(test_window)
	var v := VBoxContainer.new()
	test_window.add_child(v)
	var top := HBoxContainer.new()
	v.add_child(top)
	var title := style_label(Label.new(), "heading")
	title.text = "Test tools"
	top.add_child(title)
	test_filter = LineEdit.new()
	test_filter.placeholder_text = "Filter: type part of a switch's name"
	test_filter.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	test_filter.name = "TestFilter"
	top.add_child(test_filter)
	_button(top, "Close", "Close the test tools (they stay as they are).", func(): set_test(false))
	test_tabs = TabContainer.new()
	test_tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	test_tabs.name = "TestTabs"
	v.add_child(test_tabs)
	var pages := {}
	for tab in T.get("tabs", ["Look", "Sea", "Rules", "Time", "Debug"]):
		var sc := ScrollContainer.new()
		sc.name = str(tab)
		sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		test_tabs.add_child(sc)
		var flow := HFlowContainer.new()
		flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sc.add_child(flow)
		pages[str(tab)] = flow
	var found := []
	for src in sources:
		var todo: Array = [src]
		while not todo.is_empty():
			var nd: Node = todo.pop_front()
			if nd is BaseButton or nd is Range:
				if not exclude.has(nd):
					found.append(nd)
				continue
			if nd is Label and str(nd.name) == "TimeLabel":
				found.append(nd)
				continue
			todo.append_array(nd.get_children())
	for c in found:
		var tab := _test_tab(c, T)
		if c is Slider:
			c.scrollable = false                              # FIT1: (the wheel moves the page)
		(c as Node).get_parent().remove_child(c)
		(pages[tab] as Node).add_child(c)
	test_filter.text_changed.connect(func(t: String):
		var q := t.strip_edges().to_lower()
		for tab2 in pages:
			for c2 in (pages[tab2] as Node).get_children():
				var tx := str(c2.get("text") if c2.get("text") != null else "") + " " + str(c2.get("tooltip_text") if c2.get("tooltip_text") != null else "")
				(c2 as Control).visible = q == "" or tx.to_lower().contains(q))


## Overnight 6: which tab a test switch goes on, by words in its name and tip (ui.json test_window).
func _test_tab(c: Node, T: Dictionary) -> String:
	if c is Range or str(c.name) == "TimeLabel":
		return "Time"
	var tx := (str(c.get("text")) + " " + str(c.get("tooltip_text"))).to_lower()
	var name := str(c.get("text")).to_lower()
	for tab in ["Time", "Sea", "Look", "Rules"]:
		for w in (T.get("words", {}) as Dictionary).get(tab, []):
			if name.contains(str(w)):
				return tab
	for tab in ["Sea", "Look", "Rules"]:
		for w in (T.get("words", {}) as Dictionary).get(tab, []):
			if tx.contains(str(w)):
				return tab
	return "Debug"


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


func graphics_page_open() -> bool:
	return graphics_page != null and graphics_page.visible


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


## Plan T3: the good a bar item stands for when it is tracked on the map ("" = it cannot be).
## The good a picture on the bar stands for. RC5: with Real carrying the generic food picture is all food (it was fish).
static func bar_good(id: String) -> String:
	return "food" if id == "food" and RealCarry.on else str(cfg.production.bar_goods.get(id, id))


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


## How far down the clock's plate reaches: what drops from the top right opens under it.
static func under_clock() -> float:
	return float(cfg.sizes.bar_height) + float(cfg.speed.plate)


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


func _input(e: InputEvent) -> void:
	if e is InputEventMouse:
		_mouse = (e as InputEventMouse).position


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


# ---------------------------------------------------------------- plot drawing: the round buttons by a zone
## Beside the shape being drawn: undo the last point, drop the drawing, and the big tick. Beside a picked zone
## (D3): the big hammer and bin for every planned house, more, fewer and rotate for this zone; on each planned
## house a small hammer and bin. They keep their size on the screen; the small ones hide when zoomed far out.
var zone_layer: Control
var _zone_for := ""
var _zone_group := {}                    # name -> [Button, offset from the group's spot]
var _zone_each := []                     # [{"pid", "hammer": Button, "bin": Button}]
var _zone_icons := {}
var place_sounds: PlacePlayer = null      # SOUND1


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
