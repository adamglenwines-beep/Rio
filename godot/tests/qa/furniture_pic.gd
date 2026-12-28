extends "res://tests/qa/furniture_day.gd"
## O16: pictures of the furniture maker in a saved town (--qasave=late --shot=<file without .jpg>): the menu of functions with its square, a maker's house with nothing outside while a family fetches a piece, and the house card
## of a family that has none yet.


func run(main) -> void:
	m = main
	f = m.field
	Play.ready()
	Play.cfg["autosave"] = false
	m.sun_follows = false
	m._set_time(12.5)
	m.get_viewport().disable_3d = true                         # (the picture is only on while one is taken)
	MoversView.on = true
	await _frames(10)
	var tid := int(Towns.active)
	var live: Array = f.plots.houses.filter(func(h): return h.kind != "annex" and int(h.get("town", 0)) == tid and str(h.get("use", "home")) == "home" and int(Play.homes.get(Play.plot_id(h), 0)) > 0 and int(h.get("level", 1)) <= 2)
	f.set_tool("use")
	f.game_ui.update()
	var M = f.game_ui.function_menu
	var maker = null
	for h0 in live:
		QA.look(m, f._g3(h0.m, 0.0), 200.0, -55.0, 45.0)
		await _frames(4)
		await _click(m.cam.unproject_position(f._g3(h0.m, 3.0)))
		var h = f.picked_house()
		if h == null or h.m != h0.m:
			continue
		f.game_ui.update()
		await _frames(3)
		await _mouse(M.squares["furniture_maker"].get_global_rect().get_center())
		await _frames(30)
		await _keep("menu")
		await _click(M.squares["furniture_maker"].get_global_rect().get_center())
		maker = f.picked_house()
		break
	f.set_tool("")
	m.get_viewport().disable_3d = true
	for d in 2:
		_day()
	# a family that wants a piece and has none
	var T: Dictionary = LiveFish.towns[tid]
	for h in f.plots.houses:
		if h.kind == "annex" or int(h.get("town", 0)) != tid or int(h.get("level", 1)) != 3 or (T.pieces.get("furniture", {}) as Dictionary).keys().any(func(k): return str(k).begins_with(f.house_id(h) + "/")):
			continue
		QA.look(m, f._g3(h.m, 0.0), 200.0, -50.0, 45.0)
		await _frames(6)
		await _click(m.cam.unproject_position(f._g3(h.m, 6.0)))
		await _frames(20)
		if f.picked_house() == null or f.picked_house().m != h.m:
			continue
		await _keep("card")
		break
	# noon at the maker's: somebody carries one home
	m.get_viewport().disable_3d = true
	for i in 3000:
		f._play_tick(float(Coin.cfg.rent.every_seconds) / 1500.0)
		if T.loads.any(func(ld): return ld.has("piece") and str(ld.leg) == "home"):
			break
	print("Furniture: on the way home with one: ", T.loads.filter(func(ld): return ld.has("piece") and str(ld.leg) == "home").size())
	await _frames(20)
	if m.get_node_or_null("UI"):
		m.get_node("UI").visible = false
	for y in [20.0, 110.0, 200.0, 290.0]:
		QA.look(m, f._g3(maker.m, 1.5), y, -28.0, 26.0)
		await _keep("maker%d" % int(y))
	m.get_tree().quit()


func _keep(name: String) -> void:
	if DisplayServer.get_name() == "headless":
		print("Furniture: would take ", name)
		return
	m.get_viewport().disable_3d = false
	var im: Image = await QA.snap(m, "")
	m.get_viewport().disable_3d = true
	im.save_jpg("%s-%s.jpg" % [QA.arg("shot", "/tmp/furniture"), name], 0.9)
	print("Furniture: picture ", name)
