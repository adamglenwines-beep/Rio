extends "res://tests/qa/stops.gd"
## How long does the picture stand still when the player opens something (29 Dec 2026, "tool stops")? Every tool with its second level, every kind of card with its tabs and side panels, the production screen, the Map, the Menu,
## the book, saving, another town: each is opened as a click does it, and the pictures after it are timed. Three rounds: the first opening, the next one, and one after the town has changed. The island is not drawn: the scripts' share only.
##   godot --headless --path godot -- --play --plotdraw --askplots --seachart --qasave=late --qa=res://tests/qa/tool_stops.gd [--least=30] [--only=tool,house] [--rounds=3] [--parts]
## Lines "Open: name | click / longest picture after it" for each round, in ms of the game's own computing time; only what is over --least once. --parts: what each long one was made of.

var rows := {}                  # name -> [[click, longest after] for each round]
var order := []
var turn := 0


func frames(n: int) -> void:
	for i in n:
		await m.get_tree().process_frame


## Do something and look at the pictures after it.
func step(what: String, act: Callable) -> void:
	var only := QA.arg("only")
	if only != "" and not Array(only.split(",")).any(func(o: String) -> bool: return what.begins_with(o)):
		return
	await frames(2)
	FreezeLog.fine_parts = {}
	var c := cpu()
	act.call()
	var click := cpu() - c
	var parts := FreezeLog.fine_parts
	FreezeLog.fine_parts = {}
	c = cpu()
	var most := 0.0
	var made := {}
	for i in 40:
		await m.get_tree().process_frame
		var d := cpu() - c
		c = cpu()
		if d > most:
			most = d
			made = FreezeLog.fine_parts
		FreezeLog.fine_parts = {}
		if i >= 7 and f._steps.is_empty():
			break
	if not rows.has(what):
		rows[what] = []
		order.append(what)
	while rows[what].size() < turn:
		rows[what].append([0.0, 0.0])
	rows[what].append([click, most])
	if QA.has("parts") and maxf(click, most) > float(QA.arg("least", "30")):
		print("Open parts: %s, round %d: click %.0f %s, after %.0f %s" % [what, turn + 1, click, made_of(parts), most, made_of(made)])


## Press the buttons under `root` whose names begin with one of these, each once.
func press(what: String, root: Node, names: Array, most := 99) -> void:
	var seen := {}
	while seen.size() < most:
		var b: BaseButton = null
		if not is_instance_valid(root):
			return
		for q in root.find_children("*", "BaseButton", true, false):
			if not seen.has(str(q.name)) and q.is_visible_in_tree() and not q.disabled and names.any(func(n: String) -> bool: return str(q.name).begins_with(n)):
				b = q
				break
		if b == null:
			return
		var nm := str(b.name)
		seen[nm] = true
		await step(what + " " + nm, func() -> void:
			b = root.find_child(nm, true, false) as BaseButton if is_instance_valid(root) else null      # (the card may have been made again meanwhile)
			if b != null: b.pressed.emit())


func all() -> void:
	var U: GameUI = f.game_ui
	for t in U.cfg.tools:
		var id := str(t.id)
		if not U.tool_buttons.has(id) or id == "production":
			continue
		await step("tool " + id, U.tool_press.bind(id))
		match id:
			"terrace": await press("tool terrace", U.strip_box, ["Terrace_"])
			"zone": await press("tool zone", U.strip_box, ["Zone_snap"])
			"logistics": await press("tool logistics", U.strip_box, ["Logistics_"])
			"place":
				await press("tool place", U.strip_box, ["Group_"])
				for k in f.service_order():
					await step("tool place kind " + str(k), func() -> void:
						f.place_kind = str(k)
						f.set_tool("place")
						U.update())
			"draw": await press("tool draw", U.strip_box, ["DeletePath"], 1)
		await step("tool " + id + " away", func() -> void:
			if id == "boxes":
				U.tool_press(id)
			else:
				f.set_tool("select")
				f.set_cart_mode(false)
				U.update())
	await step("tool use", func() -> void: f.set_tool("use"))
	await step("tool use away", func() -> void: f.set_tool("select"))
	await step("production", U.production.open.bind())
	await press("production", U.production, ["Town_", "Scope", "Sort", "Span_", "FactMakers", "FactSpoiled", "FactStore", "FixIt"])
	for g in ["food", "fish", "bread", "wine", "coin", "stone", "wood"]:
		await step("production good " + g, U.production.open.bind(g))
	await step("production chain", func() -> void:
		var b := U.production.find_child("OpenChain", true, false)
		if b != null: b.pressed.emit())
	await press("chain", U.chain, ["Span", "Town", "Scope"], 5)
	await step("production away", func() -> void:
		U.production.close()
		U.chain.visible = false)
	var had := {}
	for h in f.plots.houses:
		var u := str(h.get("use", "home"))
		had[u] = int(had.get(u, 0)) + 1
		if had[u] > int(QA.arg("each", "2")):
			continue
		await step("house %s %d" % [u, had[u]], func() -> void:
			f.picked = h.m
			f._fill_picker())
		if had[u] == 1:
			await press("house %s" % u, f.picker_box, ["HousePicture", "Work", "Family_0", "Need_", "Next_", "Tab"])
		await step("house away", f.close_picker)
	had = {}
	for s in f.services:
		var u := str(s.kind) + (" site" if s.has("site") else "")
		had[u] = int(had.get(u, 0)) + 1
		if had[u] > int(QA.arg("each", "2")):
			continue
		await step("card %s %d" % [u, had[u]], f._fill_service_popup.bind(s))
		if had[u] == 1:
			await press("card %s" % u, f.picker_box, ["Tab", "DockTab_", "Warnings", "Good_fish", "from_0", "from_add", "to_0", "to_add", "Crew_", "Fleet_", "Route_1", "Route_2", "RouteNew"])
		await step("card away", f.close_picker)
	await step("menu", func() -> void: U.menu_btn.pressed.emit())
	await press("menu", U.menu, ["GraphicsButton", "CreditsButton"])
	await step("menu graphics away", func() -> void: U.graphics_page.visible = false)
	await step("menu test tools", U.set_test.bind(true))
	await step("menu test tools away", U.set_test.bind(false))
	await step("menu away", func() -> void: U.menu.visible = false)
	await step("map", func() -> void: U.map_btn.pressed.emit())
	await press("map", U.map_panel, ["Layer_"])
	await press("map back", U.map_panel, ["Layer_"])
	for g in ["Track_food", "Track_fish", "Track_wood"]:
		await press("map", U.map_panel, [g], 1)
	await step("map track away", func() -> void: Track.stop())
	await step("map away", func() -> void: U.map_panel.visible = false)
	await step("book", func() -> void: (U.find_child("TownBookButton", true, false) as BaseButton).pressed.emit())
	await step("book away", func() -> void: (U.find_child("TownBookButton", true, false) as BaseButton).pressed.emit())
	for id in U.bar_items:
		if id == "town": continue
		await step("bar hover " + str(id), func() -> void:
			U._hover_id = str(id)
			U._bar_fill_hover(str(id)))
	U.hover_panel.visible = false
	U._hover_id = ""
	for i in Towns.ids().size():
		await step("town next %d" % (i + 1), func() -> void: f.show_town(Towns.next_active(), true))
	for d in [600.0, 1100.0, 60.0]:
		await step("camera %d m" % int(d), func() -> void: m.cam.set_view({"target": Vector3(m.cam.target.x, 0, m.cam.target.z), "yaw": 75.0, "pitch": -36.0, "dist": d, "fov": 45.0}))
	await step("save", f.save_game.bind("toolstops"))


func run(m_) -> void:
	m = m_
	f = m.field
	m.get_viewport().disable_3d = true
	PlotField.spread = true
	MoversView.on = true
	Play.ready()
	Play.cfg["autosave"] = false
	Growth.speed = "paused"
	FreezeLog.ready()
	FreezeLog.on = true
	FreezeLog.fine_on = true
	Engine.max_fps = 60
	await quiet()
	await frames(int(QA.arg("wait", "300")))
	print("Open: %d houses, %d towns, day %d" % [f.plots.houses.size(), Towns.ids().size(), int(Records.today)])
	for r in int(QA.arg("rounds", "3")):
		turn = r
		if r == 2:
			var t: Array = []
			for h in f.plots.houses:
				if str(h.get("use", "home")) == "home":
					t.append(h)
			if not t.is_empty():
				f.picked = t[0].m
				f.choose_function("fishing")
				f.close_picker()
			await quiet()
			await frames(120)
		await all()
	var least := float(QA.arg("least", "30"))
	for k in order:
		if rows[k].any(func(p: Array) -> bool: return maxf(p[0], p[1]) >= least):
			print("Open: %-38s | %s" % [k, " | ".join(rows[k].map(func(p: Array) -> String: return "%5.0f /%5.0f" % p))])
	print("Open: done, %d things" % order.size())
	m.get_tree().quit()
