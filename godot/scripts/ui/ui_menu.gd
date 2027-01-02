@abstract
extends "res://scripts/ui/ui_bar.gd"
## The screen: the Menu (ARCH2, out of game_ui.gd). New game, saves, sound and music, credits, the map layers, and the Test tools window.
## Part of GameUI: see ui_base.gd.

var test_tools := Callable()            # supplied by main.gd: (on) shows or hides its test switches
var test_open := false
var hidden := false                     # pictures without the screen (--shots without --ui)
var hints_btn: Button                    # HELP1: Menu, hints on/off
var hints_again: Button
var saves_box: VBoxContainer
var marks_btn: Button                        # N6: Menu, the signs over houses that are ready
var movers_btn: Button                       # follow-on D: Menu, Movers on/off
var movers_row: HBoxContainer                # v1.277: how fast they walk
var movers_lbl: Label
var test_window: PanelContainer              # overnight 6: the Test tools, one window with tabs
var test_tabs: TabContainer
var test_filter: LineEdit
var map_tip: Label                 # v1.141: the save and load buttons in the menu
var picture_btn: Button              # Menu, Graphics
var graphics_page: GraphicsPage      # GS1
var this_game: HBoxContainer              # START1: the Menu's line on how this game was begun
var reach_btn: Button
var test_btn: Button
var fault_btn: Button                    # FR1
var credits: PanelContainer             # N12: who plays what, beside the Menu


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


func graphics_page_open() -> bool:
	return graphics_page != null and graphics_page.visible

var place_sounds: PlacePlayer = null      # SOUND1
