extends "res://tests/qa/stories.gd"
## Part N, batch 1 (Adam's feedback on v1.455): the screens and words, played with the real mouse and keys. The picture of the town is off (a frame
## then takes milliseconds), the panels are not. Needs a window (xvfb-run is enough):
##   godot --path godot --rendering-driver opengl3 --rendering-method gl_compatibility -- --play --plotdraw --askplots --qa=res://tests/qa/screens.gd --parts=N6,N16
## --out=<dir>: a picture of each panel. N6 and N16 want a town with families: --qasave=<slot>.

var out := ""


func run(main) -> void:
	m = main
	f = m.field
	out = QA.arg("out")
	if out != "":
		DirAccess.make_dir_recursive_absolute(out)
	m.get_viewport().disable_3d = true
	Play.ready()
	var want := QA.arg("parts").split(",", false)
	after = loading
	loading = {}
	var bad := int(after.get("bad", 0))
	for part in ["N6", "N16", "N42", "N33", "N37c", "N32", "N28"]:
		if not want.is_empty() and not part in want or after.has("part") and part != str(after.part):
			continue
		fails = PackedStringArray(after.get("fails", []))
		await call("_" + part)
		if not loading.is_empty():                               # a saved game is being loaded: this script starts again, at this part
			loading.merge({"part": part, "bad": bad, "fails": fails})
			return
		after = {}
		bad += 0 if fails.is_empty() else 1
		print("Screens %s: %s" % [part, "passed" if fails.is_empty() else "FAILED: " + "; ".join(fails)])
	print("Screens: done, %d failed" % bad)
	m.get_tree().quit(0 if bad == 0 else 1)


func _panel(tag: String) -> void:
	if out == "":
		return
	await _frames(3)
	await RenderingServer.frame_post_draw
	m.get_viewport().get_texture().get_image().save_png(out.path_join(tag + ".png"))


func _hold(code: Key, down: bool) -> void:
	var ev := InputEventKey.new()
	ev.keycode = code
	ev.physical_keycode = code
	ev.pressed = down
	Input.parse_input_event(ev)
	await _frames(3)


func _ready_list() -> Array:
	return f.plots.houses.filter(func(h): return h.kind != "annex" and Upgrades.ready.has(f.house_id(h)))


func _click_house(h: Dictionary) -> void:
	await m.play("play_test")._in_click(m.get_viewport().get_camera_3d().unproject_position(Vector3(h.m.x, float(h.get("floor_y", 0.0)) + 2.5, h.m.y)))
	await _frames(3)


func _N6() -> void:
	f.set_tool("select")
	Upgrades.auto = false
	Upgrades.show_marks = false
	Upgrades.auto_levels = {}
	for t in Towns.ids():
		Towns.book(t).purse = 9000
		for k in ["stone", "wood", "lime", "tiles", "slate"]:
			Towns.book(t).stock[k] = 900
	f.refresh(false)
	for d in 6:
		if _ready_list().size() >= 3:
			break
		await _days(1)
	var list := _ready_list()
	check(list.size() >= 3, "a town with three ready houses (%d)" % list.size())
	if list.size() < 3:
		return
	print("  ready: %d; trades %s" % [list.size(), str(list.slice(0, 8).map(func(h): return h.get("use", "home")))])
	check(not f._ready_marks.visible, "the marks are hidden")
	var h: Dictionary = list[0]
	await _short(list.slice(0, 3))
	await m.play("play_test")._in_look(h.m, 60.0)
	await _hold(KEY_SHIFT, true)
	check(f._ready_marks.visible, "Shift held: they show")
	await _hold(KEY_SHIFT, false)
	check(not f._ready_marks.visible, "let go: hidden")
	# a plain click opens the card, Shift and a click upgrades
	await _click_house(h)
	check(f.picker.visible and not BuildingWorks.has(f.house_id(h)), "a plain click opens the card and upgrades nothing")
	await m.play("play_test")._in_key(KEY_ESCAPE)
	await _hold(KEY_SHIFT, true)
	await _click_house(h)
	await _hold(KEY_SHIFT, false)
	f.finish_steps()
	check(not Upgrades.ready.has(f.house_id(h)) and not f.picker.visible, "Shift and a click upgrades it at once, no card (%s)" % str(f.note))
	# by its mark
	list = _ready_list()
	h = list[0]
	await m.play("play_test")._in_look(h.m, 60.0)
	var mark: Node3D = f._ready_marks.get_children().filter(func(l): return str(l.get_meta("house")) == f.house_id(h))[0]
	await _hold(KEY_SHIFT, true)
	await m.play("play_test")._in_click(m.get_viewport().get_camera_3d().unproject_position(mark.global_position))
	await _hold(KEY_SHIFT, false)
	f.finish_steps()
	check(not Upgrades.ready.has(f.house_id(h)), "the same by a click on its mark (%s)" % str(f.note))
	# the brush: Shift stays "take back"
	f.set_tool("approve")
	await _hold(KEY_SHIFT, true)
	check(not f._ready_marks.visible, "with the brush in hand Shift shows no marks")
	await _hold(KEY_SHIFT, false)
	f.set_tool("select")
	# the switch in the Menu
	await m.play("play_test")._in_click((f.game_ui.menu_btn as Control).get_global_rect().get_center())
	await m.play("play_test")._in_press("UpgradeMarks")
	check(Upgrades.show_marks and f._ready_marks.visible, "the Menu's switch shows them")
	await _panel("n6-menu")
	await m.play("play_test")._in_press("UpgradeMarks")
	check(not f._ready_marks.visible, "and hides them")
	await m.play("play_test")._in_click((f.game_ui.menu_btn as Control).get_global_rect().get_center())
	# the two boxes
	for d in 8:
		if not _ready_list().is_empty():
			break
		await _days(1)
	list = _ready_list()
	h = list[0]
	var lvl: int = int(Upgrades.ready[f.house_id(h)].level) - 1
	await m.play("play_test")._in_look(h.m, 60.0)
	await _click_house(h)
	await _panel("n6-card")
	(f.picker_box.get_node("HomeCard") as HomeCard).open_side("up", true)   # UI3: the two boxes stand beside the card, under what the upgrade takes
	var auto: Node = f.picker_box.find_child("AutoLevel", true, false)
	check(auto != null and str(auto.find_children("*", "Label", true, false)[0].text) == str(CardKit.say("house.auto_level")) % lvl, "the box names the level of this house")
	await m.play("play_test")._in_press("AutoLevel", f.picker_box)
	f.finish_steps()
	var left := _ready_list().filter(func(o): return int(Upgrades.ready[f.house_id(o)].level) == lvl + 1).size()
	check(Upgrades.auto_levels.has(str(lvl)) and not Upgrades.auto and left == 0, "ticked: every ready Lvl %d house moves up (%d left)" % [lvl, left])
	await _panel("n6-card-ticked")
	await m.play("play_test")._in_key(KEY_ESCAPE)


## N6: a town that cannot pay: Shift and a click only says why, as the card does. Nothing is promised, the house stays ready.
func _short(houses: Array) -> void:
	var was := {}
	for t in Towns.ids():
		was[t] = Towns.book(t).stock.duplicate()
		Towns.book(t).stock["lime"] = 0
		Towns.book(t).stock["stone"] = 1
	var n := _ready_list().size()
	for h in houses:
		var id: String = f.house_id(h)
		var b := Towns.book(int(h.get("town", 0)))
		var before := str([b.stock, b.purse, f.bar_promised(int(h.get("town", 0))), Upgrades.waiting])
		await m.play("play_test")._in_look(h.m, 60.0)
		await _hold(KEY_SHIFT, true)
		await _click_house(h)
		await _hold(KEY_SHIFT, false)
		check(str(f.note).contains("needs") and str(f.note).contains("the town has"), "short of goods: it says why (%s)" % str(f.note))
		check(Upgrades.ready.has(id) and not BuildingWorks.has(id) and _ready_list().size() == n, "short of goods: the house stays ready")
		check(f._ready_marks.get_children().any(func(l): return str(l.get_meta("house")) == id), "short of goods: it keeps its mark")
		check(str([b.stock, b.purse, f.bar_promised(int(h.get("town", 0))), Upgrades.waiting]) == before, "short of goods: stock, coin and the top bar stay as they are")
	print("  short of goods, Shift and a click: ", f.note)
	# the same for "Upgrade every ready house" at the well (a town where no quay, pier or breakwall is being built)
	for t in Towns.ids().filter(func(q): return not f.has_site(q)):
		var r: int = f.ready_houses(t).size()
		var moved: int = f.approve_all_upgrades(t)
		check(moved == 0 and f.ready_houses(t).size() == r and f.bar_promised(t).values().all(func(v): return int(v) == 0), "all at once, short of goods: still ready, nothing promised (%d moved, %d of %d ready, %s)" % [moved, f.ready_houses(t).size(), r, str(f.bar_promised(t))])
	for t in was:
		Towns.book(t).stock = was[t]
	f.refresh(false)
	check(_ready_list().size() == n, "goods again: as many ready as before")


## A lime kiln by a click in the Build menu's way, its card, - and +, and the Production screen says the same.
func _N16() -> void:
	f.set_tool("select")
	var kilns: Array = f.services.filter(func(s): return str(s.kind) == "lime_kiln")
	check(not kilns.is_empty(), "the town has a lime kiln")
	if kilns.is_empty():
		return
	var k: Dictionary = kilns[0]
	var b := Towns.book(f.owner_town(k.at))
	b.get_or_add("limits", {}).erase("lime")
	await m.play("play_test")._in_look(k.at, 45.0)
	await m.play("play_test")._in_click(m.play("play_test")._in_at(k.at))
	await _frames(3)
	var box: Control = f.picker_box
	check(f.picker.visible and box.find_child("LimeLimit", true, false) != null, "the kiln's card has the limit")
	await _panel("n16-card")
	check((box.find_child("LimitValue", true, false) as Label).text == "20", "it begins at 20")
	await m.play("play_test")._in_press("LimeMore", box)
	await m.play("play_test")._in_press("LimeMore", box)
	await m.play("play_test")._in_press("LimeLess", box)
	check(Limits.limit(b, "lime") == 30 and (box.find_child("LimitValue", true, false) as Label).text == "30", "+ + - gives 30 (%d)" % Limits.limit(b, "lime"))
	await m.play("play_test")._in_key(KEY_ESCAPE)
	# the line about yesterday names no limit of its own
	b.stock["lime"] = 500
	f.lime_day(f.owner_town(k.at))
	await m.play("play_test")._in_click(m.play("play_test")._in_at(k.at))
	await _frames(3)
	await m.play("play_test")._in_press("LimeMore", box)
	var words := " ".join(f.picker.find_children("*", "Label", true, false).map(func(l): return str(l.text)))
	print("  the card: ", words.replace("\n", " / "))
	check(words.contains("stood idle: the town held enough lime.") and not words.contains("stops at"), "one number for the limit on the card")
	await _panel("n16-idle")
	await m.play("play_test")._in_press("LimeLess", box)
	await m.play("play_test")._in_key(KEY_ESCAPE)
	Towns.active = int(b.id) if b.has("id") else Towns.active
	f.show_town(f.owner_town(k.at))
	f.game_ui.production.open("lime")
	await _frames(4)
	var v := f.game_ui.production.find_child("LimitValue", true, false) as Label
	check(v != null and v.text == "30", "the Production screen says 30 too")
	f.game_ui.production.visible = false


func _box() -> AskBox:
	return f.game_ui.get_node_or_null("AskBox")


func _answer(i: int) -> void:
	await m.play("play_test")._in_press("Answer%d" % i, _box())


func _card(s: Dictionary) -> void:
	await m.play("play_test")._in_look(s.at, 45.0)
	await m.play("play_test")._in_click(m.play("play_test")._in_at(s.at))
	await _frames(3)


## "Delete" with one question before what is dear, none before the rest.
func _N32() -> void:
	await _town([SHORE])
	f.place_service("store_house", _beside(0, 45.0, 1.0, 5.0))
	var store: Dictionary = f.services[-1]
	f.place_service("wood_store", _beside(0, 25.0, 1.0, 4.0))
	var stall: Dictionary = f.services[-1]
	f.finish_steps()
	check(str(store.kind) == "store_house" and str(stall.kind) == "wood_store", "a store house and a wood store stand (%s)" % str(f.note))
	await _card(store)
	check(f.picker.visible, "the store house's card opens")
	await _panel("n32-card")
	await m.play("play_test")._in_press("DeleteThis", f.picker_box)
	check(_box() != null and f.services.has(store), "Delete asks first")
	await _panel("n32-delete")
	await m.play("play_test")._in_key(KEY_ESCAPE)
	check(_box() == null and f.services.has(store) and f.picker.visible, "Esc: nothing is deleted, the card is still there")
	await m.play("play_test")._in_press("DeleteThis", f.picker_box)
	await m.play("play_test")._in_key(KEY_L)
	check(f.tool == "select", "no key goes past the question")
	await _answer(1)
	check(_box() == null and f.services.has(store), "Keep it: it stands")
	await m.play("play_test")._in_press("DeleteThis", f.picker_box)
	await _answer(0)
	f.finish_steps()
	check(not f.services.has(store) and not f.picker.visible, "Delete: it is gone, and its card")
	await _card(stall)
	await m.play("play_test")._in_press("DeleteThis", f.picker_box)
	f.finish_steps()
	check(_box() == null and not f.services.has(stall), "a wood store goes without a question")
	# the well of a town with a road: it can go only when nothing stands; with the Delete tool the question comes too
	await _tool("draw")
	await m.play("play_test")._in_press("DeletePath")
	await m.play("play_test")._in_look(WELL, 45.0)
	await m.play("play_test")._in_click(m.play("play_test")._in_at(WELL))
	await _frames(3)
	check(_box() != null and f.services.size() == 1, "the Delete tool asks before the well (%s)" % str(f.note))
	if _box() != null:
		await _answer(1)
	check(f.services.size() == 1, "and keeps it")
	f.set_tool("select")


## Ten slots, and the question before loading and before a new game.
func _N28() -> void:
	var menu := func():
		await m.play("play_test")._in_click((f.game_ui.menu_btn as Control).get_global_rect().get_center())
		await _frames(4)
	if after.get("at", "") == "loaded":
		check(Towns.ids().size() == 1 and int(Towns.book(0).purse) == 1111, "Slot 7 is loaded: its town is back (%d coin)" % int(Towns.book(0).purse))
		check(SaveGame.inside("1") != "" and str(SaveGame.read("1")).contains("2222"), "and the town that was there is in Slot 1")
		f.finish_steps()
		await _frames(20)
		await menu.call()
		await m.play("play_test")._in_press("NewGame")
		await m.play("play_test")._in_press("Start", f.game_ui.get_node("StartScreen"))   # START1: chosen on a screen of its own; only Start asks
		check(_box() != null and (_box().find_child("Answer0", true, false) as Button).text.contains("Slot 2"), "New game asks, and would save to Slot 2, the next empty one")
		await _panel("n32-new")
		await _answer(1)
		await _frames(4)
		check(f.services.is_empty() and SaveGame.inside("2") == "", "go on without saving: a new game, and nothing was saved")
		await menu.call()
		await m.play("play_test")._in_press("NewGame")
		await m.play("play_test")._in_press("Start", f.game_ui.get_node("StartScreen"))
		check(_box() == null and f.game_ui.get_node_or_null("StartScreen") == null, "with nothing to lose nothing is asked")
		for n in 10:
			DirAccess.remove_absolute(SaveGame.path(str(n + 1)))
		return
	for n in 10:
		if FileAccess.file_exists(SaveGame.path(str(n + 1))):
			check(false, "this part needs a save folder with no saves in slots 1 to 10")
			return
	await _town([SHORE])
	Towns.book(0).purse = 1111
	await menu.call()
	check(f.game_ui.saves_box.find_children("Save_*", "Button", true, false).size() == 10, "ten slots")
	await m.play("play_test")._in_press("Save_7")
	check(SaveGame.inside("7").contains("Porto Vecchio, "), "Slot 7 holds the game: '%s'" % SaveGame.inside("7"))
	Towns.book(0).purse = 2222
	var t0 := Time.get_ticks_usec()
	f.game_ui._fill_saves()
	print("  the list of saves takes %.1f ms" % ((Time.get_ticks_usec() - t0) / 1000.0))
	await menu.call()
	await _panel("n28-menu")
	await m.play("play_test")._in_press("Load_7")
	check(_box() != null and (_box().find_child("Answer0", true, false) as Button).text.contains("Slot 1"), "loading Slot 7 asks, and would save to Slot 1, never over what is loaded")
	await _panel("n32-load")
	await m.play("play_test")._in_key(KEY_ESCAPE)
	check(_box() == null and int(Towns.book(0).purse) == 2222, "Esc: still the same game")
	await menu.call()
	await m.play("play_test")._in_press("Load_7")
	loading = {"at": "loaded"}
	_box().answer(0)                                           # (not by a click: the scene goes while the click is still on its way)


## Tab and Shift+Tab: only islands that are charted.
func _N33() -> void:
	await _town([SHORE])
	Chart.seen = {}
	Chart.see(str(Island.sea.get("home", "")))
	var home: int = Island.index_of(str(Island.sea.get("home", "")))
	m.cam.isle_now = home
	await m.play("play_test")._in_key(KEY_TAB)
	check(m.cam.isle_now == home, "one charted island: Tab stays there")
	var others := range(Island.isles.size()).filter(func(i): return i != home)
	var far: int = others[-1]
	Chart.see(str(Island.isles[far].name))
	await m.play("play_test")._in_key(KEY_TAB)
	check(m.cam.isle_now == far, "Tab goes to the other charted one")
	await _hold(KEY_SHIFT, true)
	var went := []
	for k in 2:
		for pressed in [true, false]:
			var ev := InputEventKey.new()
			ev.keycode = KEY_TAB
			ev.shift_pressed = true
			ev.pressed = pressed
			Input.parse_input_event(ev)
			await _frames(2)
		went.append(m.cam.isle_now)
	await _hold(KEY_SHIFT, false)
	check(went == [home, far], "Shift+Tab too: %s" % str(went))


## The goal card counts the town it names (wants a save with two towns).
func _N42() -> void:
	f.set_tool("select")
	var ids: Array = Towns.ids()
	check(ids.size() >= 2, "a game with two towns")
	var sum := [0, 0]
	for t in ids:
		f.show_town(t)
		f.game_ui.update()
		await _frames(2)
		var mine: Array = f.plots_of(t)
		sum[0] += int(mine[0])
		sum[1] += int(mine[1])
		check(int(mine[1]) == f.plots.houses.filter(func(h): return h.kind != "annex" and int(h.get("town", 0)) == t and int(Play.homes.get(f.house_id(h), 0)) > 0).size(), "%s: the houses with a family are its own" % str(Towns.book(t).name))
		check(f.plots_line().begins_with("%d plot" % int(mine[0])), "the card of %s: '%s'" % [str(Towns.book(t).name), f.plots_line()])
		print("  %s: %s" % [str(f.game_ui.goal_head.text), f.how_to_play()])
	check(sum[1] == Play.homes.size(), "all towns together are all houses (%d of %d)" % [sum[1], Play.homes.size()])


## The card of a second well, and the words for the spot under the mouse.
func _N37c() -> void:
	await _town([SHORE])
	await m.play("play_test")._in_look(WELL, 60.0)
	var why: String = await m.play("play_test")._in_build("fountain")
	check(why == "", "the Build menu: " + why)
	check(Coin.price("fountain").begins_with(Founding.price_words() + ": a new town") and not Coin.price("fountain").contains("free"), "the price: '%s'" % Coin.price("fountain"))
	await _panel("n37c-card")
	# every spring of the island: what the words say is what the site then wants
	var said := {}
	for i in Island.isles:
		Chart.see(str(i.name))
	for sp in f.springs():
		if (sp as Vector2).distance_to(WELL) < 60.0:
			continue
		await m.play("play_test")._in_look(sp, 60.0)
		await m.play("play_test")._in_move(m.play("play_test")._in_at(sp))
		await _frames(2)
		if not f._ghost.is_empty() and f.well_spot:
			said[str(f.note)] = f.level_cost(f.dry_at)
			check(str(f.note).contains("%d stone" % int(Founding.needs(f.level_cost(f.dry_at)).stone)) and str(f.note).contains("%d wood" % int(Founding.needs().wood)) and str(f.note).contains("50 coin"), "'%s' (levelling %d)" % [str(f.note), f.level_cost(f.dry_at)])
	for t in said.keys().slice(0, 6):
		print("  %s" % t)
	check(not said.is_empty(), "a spring for a second town was found")
	await _panel("n37c-spot")
	f.set_tool("select")
