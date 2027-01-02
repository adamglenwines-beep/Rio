extends RefCounted
## DECO1 (30 Dec 2026): the pictures of the Decorations tab in the Build menu. The tool: scripts/decor_tool.gd. Numbers and words: data/decorations.json.

const Decor := preload("res://scripts/decor.gd")


## The tab, at the end of the Build menu's row.
static func tab(ui: GameUI) -> void:
	var f := ui.field
	var b := ui._button(ui.strip_box, "", "%s\n%s" % [Decor.words("tab"), GameUI.wrap_tip(Decor.words("tab_tip"))], func():
		ui.cards_open = false
		f.set_tool("place" if f.tool == "decor" else "decor")
		ui.update())
	b.name = "Group_decor"
	picture(b, "tab", int(ui.cfg.bar.group_w) - 12)
	b.custom_minimum_size = Vector2(float(ui.cfg.bar.group_w), float(ui.cfg.bar.group_h))
	GameUI.square_style(b, f.tool == "decor", false)


static func picture(b: Button, which: String, wide: int) -> void:
	var file := "res://ui/decor/%s.png" % which
	if ResourceLoader.exists(file):
		b.icon = load(file)
		b.expand_icon = true
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.add_theme_constant_override("icon_max_width", wide)


## One picture for each piece, and the bin.
static func cards(ui: GameUI) -> void:
	var f := ui.field
	var T = f.decor()
	var side := 62.0
	var rows := VBoxContainer.new()                              # more pictures than one row holds
	rows.add_theme_constant_override("separation", 6)
	ui.strip_cards.add_child(rows)
	var row := _row(rows)
	for k: String in Decor.cfg.order:
		if (Decor.cfg.rows as Array).has(k):
			row = _row(rows)
		if (Decor.cfg.gaps as Array).has(k):
			_space(ui, row)
		var b := ui._button(row, "", str(Decor.kind(k).name), T.pick.bind(k))
		b.name = "Decor_" + k
		b.custom_minimum_size = Vector2(side, side)
		picture(b, k, int(side) - 8)
		GameUI.square_style(b, T.kind == k and not T.bin, false)
	_space(ui, row)
	var d := ui._button(row, "", Decor.words("bin"), T.bin_now)
	d.name = "Decor_bin"
	d.custom_minimum_size = Vector2(side * 0.72, side)
	d.icon = load("res://ui/tools/bin.svg")
	d.expand_icon = true
	d.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	d.add_theme_constant_override("icon_max_width", 26)
	GameUI.square_style(d, T.bin, true)
	var K := Decor.kind(T.kind)
	if not T.bin and (K.has("looks") or K.has("cloth")):
		ui._key_hint(["Shift+Wheel"], Decor.words("look"), T.turned.bind(1))   # DEMO-ROTATE: R is the camera's
	elif not T.bin and K.has("turn"):
		ui._key_hint(["Shift+Wheel"], Decor.words("turn"), T.turned.bind(1))
	if not (T.last as Array).is_empty():
		ui._key_hint(["Ctrl+Z"], Decor.words("back"), T.take_back)
	ui._key_hint(["Esc"], Decor.words("done"), func():
		if not T.closes():
			f.set_tool("select")
		ui.update())


static func _row(rows: VBoxContainer) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	rows.add_child(row)
	return row


static func _space(ui: GameUI, row: HBoxContainer) -> void:
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(float(ui.cfg.bar.set_gap), 0)
	row.add_child(gap)
