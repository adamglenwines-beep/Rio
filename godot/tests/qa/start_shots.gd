extends "res://tests/qa/dock_found.gd"
## START1 (30 Dec 2026): the pictures: the dock card's New town page with all that founding takes, the well's card in the Build menu, and the top bar of a new town on its first day.
##   ... -- --play --plotdraw --askplots --qasave=late --qa=res://tests/qa/start_shots.gd --out=<dir> --look

func title() -> String:
	return "First store pictures"


func parts() -> Array:
	return ["CARD", "DAYONE"]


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
