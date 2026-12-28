extends "res://tests/qa/furniture_day.gd"
## TB1: "Needed per day" on the top bar of a saved town (--qasave=late --out=<folder>), the real mouse on food, firewood and the goods: what each panel says, that the number is the one of the production screen, and three pictures.


func run(main) -> void:
	m = main
	f = m.field
	Play.ready()
	Play.cfg["autosave"] = false
	m.sun_follows = false
	m._set_time(11.0)
	m.get_viewport().disable_3d = true
	for d in 2:
		_day()
	Growth.speed = "paused"
	m.get_viewport().disable_3d = QA.has("flat")
	var ui = f.game_ui
	ui.update()
	await _frames(20)
	var tid := int(Towns.active)
	for id in ["food", "fuel", "goods"]:
		await _mouse(Vector2(800, 600))
		await _frames(10)
		await _mouse((ui.bar_items[id] as Button).get_global_rect().get_center())
		for i in 200:
			await m.get_tree().process_frame
			if ui.hover_panel.visible and ui._hover_shown == id:
				break
		ok(ui.hover_panel.visible and ui._hover_shown == id, "pointing at %s opens its panel" % id)
		for l in ui.bar_lines(id):
			if l.has("under"):
				_same(tid, "food", int(l.under.needed), str(l.under.text), str(l.under.kind), l.foods)
			elif str(l.kind) == "foods":
				for g in l.foods:
					_same(tid, str(g.key), int(g.line.needed), str(g.line.text), str(g.line.kind), g.n)
		var said: Array = ui.hover_box.find_children("Needed*", "Label", true, false)
		ok(said.size() > 0 and said.all(func(l): return l.text.begins_with(NewTime.weekly(str(TownBar.cfg.words.needed)).trim_suffix("%d"))), "and says it at once in the game's own words: %s" % (said[0].text if said.size() > 0 else ""))
		ok(ui.hover_panel.get_global_rect().end.x <= m.get_viewport().get_visible_rect().size.x and ui.bar_items["town"].is_visible_in_tree(), "all of it is on the screen")
		if DisplayServer.get_name() != "headless":
			await RenderingServer.frame_post_draw
			m.get_viewport().get_texture().get_image().save_jpg(QA.arg("out", "/tmp") + "/tb1-%s.jpg" % id, 0.9)
	var last: Button = ui.map_btn
	ok(last.get_global_rect().end.x <= m.get_viewport().get_visible_rect().size.x, "the bar still fits: its last button ends at %d" % int(last.get_global_rect().end.x))
	print("Furniture: %s" % ("PASS" if fails == 0 else "%d WRONG" % fails))
	m.get_tree().quit(0 if fails == 0 else 1)


func _same(tid: int, key: String, n: int, text: String, kind: String, have) -> void:
	var told := int(f.game_ui.production._one([tid], key, "wanted"))
	ok(n == told or told == 0, "%s: %s (%s); the production screen: %s; there: %s" % [key, text, "red" if kind == "short" else "plain", str(told) if told > 0 else "no record yet", str(have).left(160)])
