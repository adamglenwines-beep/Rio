extends "res://tests/qa/terrace_crops.gd"
## K7, step 4 (26 Dec 2026): what a new player reads on the bare map: the goal card, a house's list of functions, and the tool's own words when a wall
## is too long for a town without a store house. Pictures with the panels, in a plain window. Lines begin with "Crops".
##   --play --plotdraw --askplots --qa=res://tests/qa/bare_map.gd --do=words --out=DIR

func _do_words() -> void:
	var T := await _make_town()
	Towns.book(0).stock["stone"] = 6
	f.refresh()
	f.finish_steps()
	print("Crops: the goal card says: %s" % f.how_to_play())
	check(f.how_to_play().contains("Terraces (key I)") or f.services.size() < 2 or (f.trade.get("boats", {}) as Dictionary).is_empty(), "it leads to the terraces once the first things stand")
	for k in ["fish_stall", "wood_store"]:
		check(_put(k), "a place for the %s" % k)
	f.picked = T.near[3].m
	print("Crops: a fishing family: '%s'" % f.choose_function("fishing"))
	f.refresh()
	f.finish_steps()
	print("Crops: the goal card says: %s" % f.how_to_play())
	check(f.how_to_play() == TerraceTool.say("next_wall"), "with water, a fish stall and a boat the goal card leads to the terraces")
	await _tool("use")
	await _cam(T.near[0].m, 60, -70, 60)
	await P._in_click(P._in_at(T.near[0].m))
	await _frames(6)
	await _whole("words-house")
	f.close_picker()
	# ---- a wall longer than the heap of stone allows
	var K: int = Terraces.snap(spot).K
	await _cam(spot, 60, -70, 80)
	await _crop("Lemons")
	var on_it := Terraces.snap(spot, K)
	var d := Terraces.Draft.new(on_it.at, Callable(), K)
	await P._in_click(P._in_at(d.along(0, 0.5).get("at", on_it.at)))
	var long := d.along(0, 34.0)
	await P._in_move(P._in_at(long.get("at", on_it.at)))
	print("Crops: the tool says: %s" % f.note)
	check(f.note.contains("store house"), "too long for the heap: it says so")
	await _whole("words-tool")
	await P._in_move(P._in_at(d.along(0, 18.0).get("at", on_it.at)))
	await P._in_click(P._in_at(d.along(0, 18.0).get("at", on_it.at)))
	check(Terraces.walls.size() == 1, "a shorter one is built (%s)" % f.terraces().said)
	await P._in_key(KEY_ESCAPE)
	f.refresh()
	f.finish_steps()
	print("Crops: the goal card says: %s" % f.how_to_play())
	check(f.how_to_play().contains("lemon grower"), "then it leads to the grower")
	f.terrace_view.all_now()
	check(m._own_icons.size() == 1, "his terrace has an icon on the map (%d)" % m._own_icons.size())
	print("Crops: %d not right" % bad)


## The whole window with its panels.
func _whole(name: String) -> void:
	_quick(false)
	await _frames(8)
	await RenderingServer.frame_post_draw
	m.get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [QA.arg("out", "/tmp"), name], 0.9)
	_quick(true)
