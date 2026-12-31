extends "res://tests/qa/screens.gd"
## START1: the screen a new game begins with, by real clicks: it is there when the game opens, Esc does no harm, each card begins its game, a changed row makes My own, a town is asked about
## before it goes, the choice stands in the Menu, is saved and loaded, and is never carried over.
##   ... -- --play --plotdraw --askplots --startscreen --qa=res://tests/qa/start_screen.gd [--out=<dir>] [--look]

var pt
var bad := 0


func check(cond: bool, what: String) -> void:
	print("  %s: %s" % ["ok" if cond else "FAILED", what])
	bad += 0 if cond else 1


func run(main) -> void:
	m = main
	f = m.field
	out = QA.arg("out")
	if out != "":
		DirAccess.make_dir_recursive_absolute(out)
	pt = m.play("play_test")
	m.get_viewport().disable_3d = not QA.has("look")
	if FileAccess.file_exists("user://start_screen_after.txt"):
		await _after_load()
		return
	await _opening()
	await _cards()
	await _own()


func _scr() -> StartScreen:
	return f.game_ui.get_node_or_null("StartScreen")


func _hit(n: String) -> bool:
	var yes: bool = _scr() != null and await pt._in_press(n, _scr())
	if not yes:
		check(false, "no button %s to click" % n)
	return yes


func _menu(press := "") -> void:
	if not f.game_ui.menu.visible:
		await pt._in_click((f.game_ui.menu_btn as Control).get_global_rect().get_center())
		await _frames(4)
	if press != "":
		await pt._in_press(press)


func _says() -> String:
	return str((f.game_ui.this_game.find_child("ThisGame", true, false) as Label).text)


func _stock() -> Array:
	return [int(Towns.book(0).stock.get("stone", 0)), int(Towns.book(0).stock.get("wood", 0))]


func _opening() -> void:
	await _frames(20)
	check(_scr() != null, "the game opens with the screen")
	var c := Coin.clock
	await _frames(60)
	check(Coin.clock == c, "the clock stands still under it")
	await _panel("start1-open")
	await pt._in_key(KEY_W)
	await pt._in_click(Vector2(200, 700))
	check(_scr() != null, "a key and a click beside it do nothing")
	await pt._in_key(KEY_ESCAPE)
	await _frames(3)
	check(_scr() == null and not GameClock.paused() and _stock() == [8, 12] and GameStart.card_of(GameStart.now) == "normal", "Esc: the game is there, Normal, and runs (%s, %s)" % [Growth.speed, str(_stock())])
	await _menu()
	check(_says() == "Capraia · Normal", "the Menu says '%s'" % _says())
	await _panel("start1-menu")


func _cards() -> void:
	for k in [["hard", "Hard", [4, 6]], ["calm", "Calm", [16, 24]], ["normal", "Normal", [8, 12]]]:
		await _menu("NewGame")
		check(_scr() != null and GameStart.card_of(_scr().what) == "normal", "New game: the screen, always on Normal")
		await _hit("Card_" + str(k[0]))
		if k[0] == "hard":
			await _panel("start1-hard")
		await _hit("Start")
		await _frames(4)
		check(_scr() == null and _box() == null and _stock() == k[2], "%s: begun, with %s in store" % [k[1], str(_stock())])
		await _menu()
		check(_says() == "Capraia · " + str(k[1]), "the Menu says '%s'" % _says())
		await _menu_shut()


func _menu_shut() -> void:
	if f.game_ui.menu.visible:
		await pt._in_click((f.game_ui.menu_btn as Control).get_global_rect().get_center())
		await _frames(3)


func _own() -> void:
	f.place_service("fountain", f.springs()[0])
	await _frames(20)
	await _menu("NewGame")
	await _hit("Change")
	check(_scr().find_child("MyOwn", true, false) == null, "Change opens the rows; nothing is changed yet")
	await _panel("start1-change")
	await _hit("Pick_supplies_double")
	await _hit("Pick_sea_none")                                # (ROUGH1)
	check(GameStart.card_of(_scr().what) == "calm", "double supplies and never a rough sea: that is Calm")
	await _hit("Pick_sea_wait")
	check(_scr().find_child("MyOwn", true, false) != null, "rough days as well: My own")
	await _hit("Pick_wells_any")
	check(_scr().find_child("MyOwn", true, false) != null, "wells anywhere as well: My own")
	await _hit("Pick_faith_none")
	check(_scr().what.faith == "none", "HEATHENS! picked")
	await _panel("start1-own")
	await _hit("Start")
	check(_box() != null and f.services.size() == 1, "there is a town to lose: it asks")
	await _panel("start1-ask")
	await pt._in_key(KEY_ESCAPE)
	await _frames(3)
	check(_box() == null and _scr() != null and f.services.size() == 1 and GameStart.card_of(GameStart.now) == "normal", "Esc: back on the screen, the town stands and its game is as it was")
	await _hit("Start")
	await _answer(1 if SaveGame.spare("") != "" else 0)
	await _frames(6)
	check(_scr() == null and f.services.is_empty() and _stock() == [16, 24] and GameStart.anywhere() and GameStart.heathens(), "begun: My own, %s, wells anywhere, HEATHENS!" % str(_stock()))
	# a well off every spring, with the Build menu and a click
	var at := Vector2(-80, 100)
	await pt._in_look(at, 60.0)
	var why: String = await pt._in_build("fountain")
	check(why == "", "the Build menu: " + why)
	await pt._in_click(pt._in_at(at))
	await _frames(20)
	check(Towns.wells(f.services).size() == 1 and (f.services[0].at as Vector2).distance_to(at) < 3.0, "a well stands off the springs (%s)" % f.note)
	f.set_tool("select")
	await _menu()
	check(_says() == "Capraia · My own", "the Menu says '%s'" % _says())
	await _panel("start1-menu-own")
	await _menu_shut()
	check(SaveGame.save(f, "startown"), "saved")
	GameStart.now = GameStart.usual()
	var w := FileAccess.open("user://start_screen_after.txt", FileAccess.WRITE)
	w.store_string(str(bad))
	w.close()
	f.load_game("startown")


## The scene was built again with the saved town.
func _after_load() -> void:
	bad = int(FileAccess.get_file_as_string("user://start_screen_after.txt"))
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://start_screen_after.txt"))
	await _frames(20)
	check(_scr() == null, "after a load the screen does not come")
	check(GameStart.now == {"supplies": "double", "wells": "any", "faith": "none", "sea": "wait"} and Towns.wells(f.services).size() == 1, "loaded: the choice is back (%s)" % str(GameStart.now))
	f.new_game()
	check(GameStart.card_of(GameStart.now) == "normal" and _stock() == [8, 12], "a new game carries nothing over")
	var had := SaveGame.any()
	if not had:
		SaveGame.save(f, "3")
	StartScreen.open(f.game_ui, true)
	await _panel("start1-saved")
	await _hit("SavedGames")
	check(_scr() == null and f.game_ui.menu.visible and f.game_ui.saves_box.find_children("Load_*", "Button", true, false).size() > 0, "Saved games: the Menu, with what can be loaded")
	if not had:
		DirAccess.remove_absolute(SaveGame.path("3"))
	for s in ["startown"]:
		DirAccess.remove_absolute(SaveGame.path(s))
	print("Start screen: %s" % ("PASS" if bad == 0 else "%d FAILED" % bad))
	m.get_tree().quit(bad)
