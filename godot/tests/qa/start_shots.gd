extends "res://tests/qa/dock_found.gd"
## START1 (30 Dec 2026): the pictures: the dock card's New town page with all that founding takes, the well's card in the Build menu, and the top bar of a new town on its first day.
##   ... -- --play --plotdraw --askplots --qasave=late --qa=res://tests/qa/start_shots.gd --out=<dir> --look

func title() -> String:
	return "First store pictures"


func parts() -> Array:
	return ["CARD", "SITE", "DAYONE"]


func _CARD() -> void:
	var a: int = Towns.ids()[0]
	m.get_viewport().disable_3d = true
	ready_town(a)
	Towns.book(a).stock["stone"] = 40
	Towns.book(a).stock["wood"] = 30
	Towns.book(a).purse = 180
	spare(a, 4)
	for i in 3:                                              # (the slope there wants 4 stone more: 54 spaces, and a gozzo has 24)
		Boatyard.add(f.boat_book(a), "gozzo")
	await _to_page(a)
	print("  ", says(), " ", f.fleet_plan)
	check(int(f.fleet_plan.need.stone) >= 16 and int(f.fleet_plan.need.wood) == 12 and at("Enough") != null, "16 stone and 12 wood are asked for, and three gozzi carry it all")
	await _shot("start1-card")
	await pt._in_key(KEY_ESCAPE)
	f.fleet_plan = {}


func _DAYONE() -> void:
	f.new_game()
	await _frames(20)
	check(Towns.book(0).stock == Founding.store(), "a new game: in store %s" % Towns.book(0).stock)
	await pt._in_look(Vector2(66, -66), 60.0)
	var why: String = await pt._in_build("fountain")
	check(why == "", "the Build menu: " + why)
	await pt._in_click(pt._in_at(Vector2(66, -66)))
	await _frames(20)
	check(Towns.wells(f.services).size() == 1, "the first well stands (%s)" % f.note)
	f.plots.add_path([Vector2(72, -58), Vector2(86, -58), Vector2(93, -46)], false)
	f.refresh()
	f.set_tool("select")
	await _frames(60)
	await _shot("start1-dayone")
	m.get_viewport().disable_3d = false
	# the well's card in the Build menu, for a second town
	await pt._in_look(Vector2(66, -66), 60.0)
	why = await pt._in_build("fountain")
	print("  the well's price now: %s" % Coin.price("fountain"))
	await _frames(20)
	await _shot("start1-well")


## The new town's site on the old town's own island, half full: its heap, its stack of timber and its card.
func _SITE() -> void:
	m.get_viewport().disable_3d = true
	f.new_game()
	await _frames(20)
	f.place_service("fountain", Vector2(66, -66))
	Towns.book(0).purse = 200
	var why := "no spring"
	for sp in f.springs():
		if Towns.wells(f.services).all(func(w): return (f.services[int(w)].at as Vector2).distance_to(sp) > 150.0):
			for k in 9:                                           # (on the spring or a few metres beside it)
				why = f.place_service("fountain", sp + (Vector2.ZERO if k == 0 else Vector2.from_angle(TAU * k / 8.0) * 5.0))
				if why == "":
					break
			if why == "" and not f.town_sites().is_empty():
				break
	check(not f.town_sites().is_empty(), "a site for a new town: %s" % why)
	if f.town_sites().is_empty():
		return
	var s: Dictionary = f.town_sites().values()[0]
	s.site.stone = 12
	s.site.wood = 12
	s.site.coin = 25
	f.refresh(false)
	await pt._in_look(s.at, 26.0)
	m.sun_follows = false
	m._set_time(14.0)
	await pt._in_click(pt._in_at(s.at))
	await _frames(10)
	print("  it wants %s" % Founding.list_words(Founding.wants(s.site)))
	await _shot("start1-site")
