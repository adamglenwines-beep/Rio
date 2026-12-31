extends "res://tests/qa/terrace_crops.gd"
## K7, step 4 (26 Dec 2026): what a new player reads on the bare map: the goal card, a house's list of functions, and the tool's own words when a wall
## needs more stone than the town has. Pictures with the panels, in a plain window. Lines begin with "Crops".
##   --play --plotdraw --askplots --qa=res://tests/qa/bare_map.gd --do=words --out=DIR [--nopics]

func _do_words() -> void:
	var T := await _make_town()
	Towns.book(0).stock["stone"] = 6
	f.refresh()
	f.finish_steps()
	print("Crops: the goal card says: %s" % f.terraces_next())
	check(f.terraces_next().contains("Terraces (key I)") or f.services.size() < 2 or (f.trade.get("boats", {}) as Dictionary).is_empty(), "it leads to the terraces once the first things stand")
	for k in ["fish_stall", "wood_store"]:
		check(_put(k), "a place for the %s" % k)
	f.picked = T.near[3].m
	print("Crops: a fishing family: '%s'" % f.choose_function("fishing"))
	f.refresh()
	f.finish_steps()
	print("Crops: the goal card says: %s" % f.terraces_next())
	check(f.terraces_next() == TerraceTool.say("next_wall"), "with water, a fish stall and a boat the goal card leads to the terraces")
	await _tool("use")
	await _cam(T.near[0].m, 60, -70, 60)
	await P._in_click(P._in_at(T.near[0].m))
	await _frames(6)
	await _whole("words-house")
	f.close_picker()
	# ---- a wall that needs more stone than the town has
	var K: int = Terraces.snap(spot).K
	await _cam(spot, 60, -70, 80)
	await _crop("Lemons")
	var on_it := Terraces.snap(spot, K)
	var d := Terraces.Draft.new(on_it.at, Callable(), K)
	await P._in_click(P._in_at(d.along(0, 0.5).get("at", on_it.at)))
	var long := d.along(0, 34.0)
	await P._in_move(P._in_at(long.get("at", on_it.at)))
	print("Crops: the tool says: %s" % f.note)
	check(f.note.contains("You can start it"), "more stone than there is: it says that it can be begun (N17)")
	await _whole("words-tool")
	# ---- a short wall with too little flat ground for a family: the card and the house say so (not that nothing grows here)
	await P._in_key(KEY_ESCAPE)
	await P._in_key(KEY_ESCAPE)
	var small := false
	for x in range(-50, 51, 5):
		for z in range(-50, 51, 5):
			var s7 := Terraces.snap(T.near[0].m + Vector2(x, z))
			if small or s7.is_empty():
				continue
			var P7 := Terraces.Draft.new(s7.at, Terraces.town_stop(f, s7.at, 40.0), s7.K).along(0, 7.0)
			if P7.ok:
				small = Terraces.lack(Terraces.add(P7, {"crop": "lemons"})) == "small"
				if not small:
					Terraces.remove(Terraces.walls[-1].id)
	check(small, "a wall of 7 m can be too small for a family")
	f.terraces()._changed("")
	f.refresh()
	f.finish_steps()
	if small:
		print("Crops: the goal card says: %s" % f.terraces_next())
		check(f.terraces_next().contains("too small"), "the goal card says that it is too small")
		var no := Uses.can(Uses.house_near(f.plots.houses, T.near[0].m), "lemon_grower")
		check(no.contains("too small"), "and so does a house near it (%s)" % no)
		await _tool("use")
		await _cam(T.near[0].m, 60, -70, 60)
		await P._in_click(P._in_at(T.near[0].m))
		await _frames(6)
		await _whole("words-small")
		f.close_picker()
		f.terraces().pull_down(Terraces.walls[0])
	Towns.book(0).stock["stone"] = 6
	await _cam(spot, 60, -70, 80)
	await _crop("Lemons")
	await P._in_click(P._in_at(d.along(0, 0.5).get("at", on_it.at)))
	await P._in_move(P._in_at(d.along(0, 18.0).get("at", on_it.at)))
	await P._in_click(P._in_at(d.along(0, 18.0).get("at", on_it.at)))
	await P._in_press("Terrace_build")
	check(Terraces.walls.size() == 1, "a shorter one is built (%s)" % f.terraces().said)
	check(f.terraces_next().contains("is being built"), "N17: the goal card says that it is being built (%s)" % f.terraces_next())
	f.terraces().done_now()
	await P._in_key(KEY_ESCAPE)
	f.refresh()
	f.finish_steps()
	print("Crops: the goal card says: %s" % f.terraces_next())
	check(f.terraces_next().contains("16 sunrises"), "GROW1: the goal card says how long the lemon trees still grow")
	load("res://tests/qa/qa.gd").grown(f)
	check(f.terraces_next().contains("lemon grower"), "then it leads to the grower")
	f.terrace_view.all_now()
	check(m._own_icons.size() == 1, "his terrace has an icon on the map (%d)" % m._own_icons.size())
	# ---- a grower, and the town stands on his terrace
	f.picked = T.near[0].m
	check(f.choose_function("lemon_grower") == "" and not Trades.no_ground("lemon_grower", f.picked_house().near), "a house near it becomes a lemon grower's")
	Terraces.measure(Terraces.walls[0], func(_p) -> String: return "house")
	f.terraces()._changed("")
	check(f.terraces_next().contains("the town stands on"), "built over: the goal card says it (%s)" % f.terraces_next())
	await _tool("use")
	await _cam(T.near[0].m, 60, -70, 60)
	await P._in_click(P._in_at(T.near[0].m))
	await _frames(6)
	await _whole("words-over")
	print("Crops: %d not right" % bad)


## The whole window with its panels.
func _whole(name: String) -> void:
	if QA.has("nopics"):                                       # (without a window no picture is ever drawn, and waiting for one never ends)
		return
	_quick(false)
	await _frames(8)
	await RenderingServer.frame_post_draw
	m.get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [QA.arg("out", "/tmp"), name], 0.9)
	_quick(true)
