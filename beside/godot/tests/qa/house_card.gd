extends "res://tests/qa/sea_trips.gd"
## UI3 (28 Dec 2026): the new house card with real clicks: every trade, level and state.
##   godot --path godot --rendering-driver opengl3 --rendering-method gl_compatibility -- --play --plotdraw --askplots --qasave=late --qa=res://tests/qa/house_card.gd
## --out=<dir>: pictures; --look: with the town behind it; --parts=OPEN,...

func title() -> String:
	return "House card"


func parts() -> Array:
	return ["OPEN", "ALL", "TALL", "NEEDS", "UPGRADE", "WORK", "GOES", "FAMILY", "STATES", "SAVE"]


func card() -> HomeCard:
	return f.picker_box.get_node_or_null("HomeCard") as HomeCard


func at(nm: String) -> Control:
	return f.picker_box.find_child(nm, true, false) as Control


func press(nm: String) -> bool:
	return await pt._in_press(nm, f.picker_box)


func point(nm: String) -> String:
	await pt._in_move(Vector2(1500, 500))
	await wait(0.6)
	for go in 2:
		var c := at(nm)
		if c == null:
			return "nothing called " + nm
		var p := c.get_global_rect().get_center()
		await pt._in_move(p + Vector2(3, 0))
		await pt._in_move(p)
	var t := Time.get_ticks_msec()
	while card() != null and card().side == null and Time.get_ticks_msec() - t < 1500:
		await _frames(1)
	await _frames(2)
	return texts("Side")


func wait(s: float) -> void:
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < s * 1000.0:
		await _frames(1)


func texts(nm: String) -> String:
	var n := at(nm)
	return "" if n == null else " ".join(n.find_children("*", "Label", true, false).filter(func(l): return l.is_visible_in_tree()).map(func(l): return l.text)) + (str(n.get("text")) if n is Button or n is Label else "")


func places(h: Dictionary) -> int:
	return CarryChoices.places(f, h).filter(func(p): return str(p.why) == "").size()


func houses(which: Callable) -> Array:
	return f.plots.houses.filter(func(h): return str(h.kind) != "annex" and h.has("pid") and which.call(h, f.house_id(h)))


func show(h: Dictionary) -> HomeCard:
	f.picked = h.m
	f._fill_picker()
	await _frames(3)
	return card()


## Everything of the card on the screen, and no words cut off.
func fits() -> String:
	var view: Rect2 = m.get_viewport().get_visible_rect()
	var out_ := PackedStringArray()
	if absf(card().card.size.x - float(SideCard.S().width)) > 1.0:
		out_.append("%d wide" % int(card().card.size.x))
	var tn := at("CardTown") as Label
	if tn.get_theme_font("font").get_string_size(tn.text, HORIZONTAL_ALIGNMENT_LEFT, -1, tn.get_theme_font_size("font_size")).x > tn.size.x + 1.0:
		out_.append("the town's name is cut off")
	for n in card().find_children("*", "Control", true, false):
		var c := n as Control
		if not c.is_visible_in_tree() or c.name == "Arcs" or c.size.x <= 0.0:
			continue
		if not view.grow(1.0).encloses(c.get_global_rect()):
			out_.append("%s off the screen %s" % [c.name, c.get_global_rect()])
		if c is Label and not (c as Label).clip_text and (c as Label).text_overrun_behavior == TextServer.OVERRUN_NO_TRIMMING and c.get_minimum_size().x > c.size.x + 0.5:
			out_.append("'%s' cut off" % (c as Label).text)
	return "; ".join(out_.slice(0, 4))


func _OPEN() -> void:
	var h: Dictionary = houses(func(h, id): return str(h.get("use", "")) == "fishing" and not (f.fam_by_house.get(id, []) as Array).is_empty())[0]
	f.show_town(int(h.town), true)
	f.cam.target = Vector3(h.c.x, f.height(h.c.x, h.c.y), h.c.y)
	await _frames(20)
	var at_ := Vector3(h.c.x, f.lane_y_at(h.m) + float(h.floors) * 3.0, h.c.y)
	await pt._in_click(f.cam.unproject_position(at_))
	await _frames(6)
	check(card() != null and f.picker.visible, "a click on a house opens its card")
	if card() == null:
		await show(h)
	var h0: Dictionary = card().h
	print("  ", texts("Card"))
	check(fits() == "", "it fits on the screen: " + fits())
	check(card().find_child("Shot", true, false) != null, "with a picture of the house")
	await _frames(3)
	var r: Rect2 = card().card.get_global_rect()
	var mid: Vector2 = f.cam.unproject_position(f.popup_at)
	check(mid.x > r.end.x, "the house stands clear of the card (%s, card to %s)" % [mid, r.end.x])
	await _panel("open")
	await pt._in_key(KEY_ESCAPE)
	await _frames(3)
	check(not f.picker.visible and card() == null, "Esc closes it, and nothing of it is left")
	await show(h0)
	await press("CardClose")
	check(card() == null, "so does the cross")


## Every work and every level the town has: the card opens, fits, and every box of it opens.
func _ALL() -> void:
	var seen := {}
	var boxes := 0
	for h in f.plots.houses:
		if str(h.kind) == "annex" or not h.has("pid"):
			continue
		var id: String = f.house_id(h)
		var k := "%s %d" % [h.get("use", "home"), f.households.house_level_of(id)]
		if seen.has(k):
			continue
		var c := await show(h)
		seen[k] = c.card.size.y
		var bad := fits()
		check(bad == "", "%s: %s" % [k, bad])
		var fams: Array = f.fam_by_house.get(id, [])
		check(c.find_children("Family_*", "", true, false).size() == fams.size(), k + ": a line for each family")
		var names := {}
		for l in c.find_children("Surname", "", true, false):
			names[l.text] = true
		check(names.size() == fams.size(), k + ": each with a name of its own")
		for l in c.find_children("Doing", "", true, false):
			check(l.text != "", k + ": and what it is doing")
		var want: int = 0 if fams.is_empty() else (fams[0].needs as Dictionary).size()
		var have := c.find_children("Need_*", "", true, false).size()
		check(want == have, "%s: %d needs, %d pictures" % [k, want, have])
		for p in c._points.keys():
			c.open_side(p, true)
			await _frames(2)
			boxes += 1
			check(c.side != null and c.side.find_children("*", "Label", true, false).size() > 0, "%s: the box %s says something" % [k, p])
			bad = fits()
			check(bad == "", "%s, box %s: %s" % [k, p, bad])
		c.close_side()
		await _panel("all_" + k.replace(" ", "_"))
	print("  %d kinds of house, %d boxes: %s" % [seen.size(), boxes, seen])


## O16: the tallest cards: four families that ask for everything, in a level 3, 4 and 5 house; the furniture want and the furniture maker.
func _TALL() -> void:
	for lv in [3, 4, 5]:
		var H := houses(func(_h, id): return f.households.house_level_of(id) == lv)
		H.sort_custom(func(a, b): return (f.fam_by_house.get(f.house_id(a), []) as Array).size() > (f.fam_by_house.get(f.house_id(b), []) as Array).size())
		if H.is_empty():
			print("  no house of level ", lv)
			continue
		var id: String = f.house_id(H[0])
		var was: Array = f.fam_by_house.get(id, [])
		var four := []
		for i in 4:
			var fam: Dictionary = (was[0] as Dictionary).duplicate(true)
			fam["floor"] = i
			four.append(fam)
		f.fam_by_house[id] = four
		var c := await show(H[0])
		print("  level %d, four families, %d needs: %d high%s" % [lv, (four[0].needs as Dictionary).size(), int(c.card.size.y), ", tight" if c._tight else ""])
		check((four[0].needs as Dictionary).has("furniture"), "level %d asks for furniture" % lv)
		check(fits() == "" and c.card.get_global_rect().position.y >= 50.0, "level %d with four families fits under the top bar: %s" % [lv, fits()])
		var said := await point("Need_furniture")
		print("  furniture: ", said)
		check(at("LessRent") != null and said.contains("1 coin less rent") and (at("NeededFor") != null) == (lv < 5), "what furniture is for")
		if lv < 5:
			said = await point("UpgradeHouse")
			check(at("Cost_furniture") != null or bool(four[0].needs.furniture.met), "furniture among what the upgrade needs: " + said)
		await _panel("tall_%d" % lv)
		f.fam_by_house[id] = was
	var M := houses(func(h, _id): return str(h.get("use", "")) == "furniture_maker")
	if M.is_empty():
		M = houses(func(h, id): return Uses.can(h, "furniture_maker") == "" and str(h.get("use", "home")) == "home" and not (f.fam_by_house.get(id, []) as Array).is_empty())
		var fp: Vector2 = M[0].m
		await show(M[0])
		await press("Work")
		await press("Fn_furniture_maker")
		M = [Uses.house_near(f.plots.houses, fp)]
	await _secs(float(Coin.cfg.rent.every_seconds) * 1.1)
	var mt := int(M[0].town)
	var low := Trades._rests("all", "furniture", 1, 1, [0, 0, 0, 0, 5], {"at": M[0].m, "id": f.house_id(M[0])})      # (what the rules say when the timber is low, laid on this house)
	f.trade_by[mt]["why"] = [low]
	var c := await show(Uses.house_near(f.plots.houses, M[0].m))
	check(str(c.h.get("use", "")) == "furniture_maker", "a furniture maker's house: " + texts("CardTitle"))
	var said := await point("Work")
	print("  maker: ", said)
	check(said.contains("Waiting: the town's timber is low (5)"), "it says that the town's timber is low")
	await _panel("furniture_maker")


func _NEEDS() -> void:
	var h: Dictionary = houses(func(_h, id): return f.households.house_level_of(id) >= 2 and not (f.fam_by_house.get(id, []) as Array).is_empty())[0]
	var c := await show(h)
	var fam: Dictionary = c.fams[0].duplicate(true)
	for need in fam.needs:
		var said := await point("Need_" + str(need))
		check(c.side != null and str(c.side_id) == "need_" + str(need), "pointing at %s opens its box" % need)
		print("  %s (%s): %s" % [need, at("Need_" + str(need)).get_meta(&"state"), said])
		var ok := bool(fam.needs[need].met)
		check(ok == (str(at("Need_" + str(need)).get_meta(&"state")) != "not"), "%s: its ring is what the game says" % need)
		var P := HomeFacts.place(f, h, str(need))
		if not P.is_empty() and str(need) in ["fuel", "water", "chapel", "church", "faith"] and int(P.metres) >= 0:
			check(said.contains("%d m" % int(P.metres)), "%s: how far (%d m)" % [need, int(P.metres)])
			check(not c.places.is_empty(), "%s: with an arc to it" % need)
	await _panel("need")
	await pt._in_move(Vector2(1500, 500))
	await wait(1.0)
	check(c.side == null, "away from the card the box closes")
	# from the line to the box, over other lines: it stays, and its buttons can be used
	await point("Work")
	if c.side == null:
		check(false, "the box of the work opens")
		return
	var g: Rect2 = c.side.get_global_rect()
	await pt._in_move(g.position + Vector2(30, g.size.y - 20))
	await wait(0.8)
	check(c.side != null and c.side_id == "work", "the mouse may go into the box")


## Houses that are ready to go up, in towns that have all it costs.
func _make_ready() -> void:
	Upgrades.auto = false
	Upgrades.auto_levels = {}
	for d in 6:
		for t in Towns.ids():
			Towns.book(t).purse = 9000
			for k in ["stone", "wood", "lime", "tiles", "slate"]:
				Towns.book(t).stock[k] = 900
		if not houses(func(_h, id): return Upgrades.ready.has(id) and not BuildingWorks.has(id)).is_empty():
			return
		await _secs(float(Coin.cfg.rent.every_seconds))


func _UPGRADE() -> void:
	await _make_ready()
	var ready := houses(func(_h, id): return Upgrades.ready.has(id) and not BuildingWorks.has(id))
	print("  ready now: ", ready.size())
	# one that is ready and can be paid
	var done := false
	for h in ready:
		var c := await show(h)
		var b := Towns.book(c.tid)
		for k in c.F.upgrade.costs:
			if str(k.key) == "coin":
				b.purse = maxi(int(b.purse), int(k.need) + 50)
			elif str(k.key) != "boat":
				b.stock[str(k.key)] = maxi(int(b.stock.get(str(k.key), 0)), int(k.need) + 5)
		await wait(0.7)
		if bool(c.F.upgrade.blocked):
			continue
		check(bool(at("UpgradeHouse").get_meta(&"ready")), "the bar is green once the town has it all (seen by itself)")
		var said := await point("UpgradeHouse")
		print("  ", said)
		check(said.contains("Need Have") and at("Side").find_children("Cost_*", "", true, false).size() == c.F.upgrade.costs.size() + (c.F.upgrade.fleet as Array).filter(func(x): return str(x.key) != "free").size(), "Need and Have, a line for each cost")
		await _panel("upgrade_ready")
		var id := c.id
		var lv := int(c.F.level)
		await press("UpgradeHouse")
		await _frames(20)
		check(BuildingWorks.has(id) or f.households.house_level_of(id) > lv, "a click starts it (%s)" % _toast())
		check(card() != null and card().id == id, "the card stays")
		if BuildingWorks.has(id):
			check(at("BeingBuilt") != null, "and shows that it is being built up: " + texts("BeingBuilt"))
			said = await point("BeingBuilt")
			print("  works: ", said)
			await _panel("works")
			if at("CallOff") != null:
				await press("CallOff")
				await _frames(20)
				check(not BuildingWorks.has(id), "Call it off")
		done = true
		break
	check(done, "a ready house was found")
	# one that is not
	for h in houses(func(_h, id): return not Upgrades.ready.has(id) and not BuildingWorks.has(id) and not (f.fam_by_house.get(id, []) as Array).is_empty()):
		var c := await show(h)
		if bool(c.F.upgrade.at_top):
			continue
		check(not bool(at("UpgradeHouse").get_meta(&"ready")), "not ready: the bar is dark")
		var said := await point("UpgradeHouse")
		print("  ", said)
		var bad: Array = at("Side").find_children("Cost_*", "", true, false).filter(func(x): return not bool(x.get_meta(&"ok")))
		check(not bad.is_empty() or at("NotLooked") != null, "its box says what is missing (%s)" % ", ".join(PackedStringArray(bad.map(func(x): return str(x.name)))))
		await _panel("upgrade_not")
		var auto := Upgrades.auto_levels.duplicate()
		var lvl := str(int(c.F.level))
		var was := auto.has(lvl)
		await press("UpgradeHouse")                                 # (keeps the box open)
		await press("AutoLevel")
		await _frames(10)
		check(Upgrades.auto_levels.has(lvl) != was and bool(at("AutoLevel").get_meta(&"on")) != was, "every house of this level by itself: ticked by a click")
		await press("AutoLevel")
		await _frames(10)
		check(Upgrades.auto_levels.has(lvl) == was, "and back")
		var all := Upgrades.auto
		await press("AutoUpgrade")
		await _frames(10)
		check(Upgrades.auto != all, "every house by itself")
		await press("AutoUpgrade")
		await _frames(10)
		check(Upgrades.auto == all, "and back")
		break


func _WORK() -> void:
	var h: Dictionary = houses(func(h, id): return str(h.get("use", "home")) == "home" and not (f.fam_by_house.get(id, []) as Array).is_empty())[0]
	var c := await show(h)
	var fp := (h.m as Vector2)
	var n := 0
	for u in f.function_list():
		var use := str(u)
		await show(Uses.house_near(f.plots.houses, fp))
		c = card()
		if c.side_id != "pick":
			await press("Work")
		check(c.side_id == "pick" and at("Fn_" + use) != null, "the list of works has " + use)
		if at("Fn_" + use) == null:
			continue
		var why := Uses.can(c.h, use)
		check((at("Fn_" + use) as Button).disabled == (why != ""), use + ": dim when it cannot be")
		await pt._in_move((at("Fn_" + use) as Control).get_global_rect().get_center() + Vector2(2, 0))
		await pt._in_move((at("Fn_" + use) as Control).get_global_rect().get_center())
		await _frames(3)
		if why != "":
			check(texts("Tell").contains(why), "%s: and says why (%s)" % [use, texts("Tell")])
			continue
		if n == 0:
			await _panel("works_list")
		await press("Fn_" + use)
		await _frames(6)
		check(str(Uses.house_near(f.plots.houses, fp).get("use", "home")) == use, "a click makes it " + use)
		check(card() != null and str(card().h.get("use", "home")) == use, "and the card is the new one: " + texts("CardTitle"))
		n += 1
	print("  %d works chosen by a click" % n)
	f.choose_function("home")
	await _frames(10)


func _GOES() -> void:
	for use in ["fishing", "lemon_grower", "quarry"]:
		var L := houses(func(h, id): return str(h.get("use", "")) == use and places(h) > 0 and not (f.fam_by_house.get(id, []) as Array).is_empty())
		if L.is_empty():
			print("  no ", use, " with a choice")
			continue
		var c := await show(L[0])
		await point("Work")
		print("  %s: %s" % [use, texts("Side")])
		await _panel("work_" + use)
		if not c.outline.is_empty():
			check(c.places.size() >= 1, "with an arc to where it goes now")
		check(await press("DeliverTo"), use + ": Deliver to")
		await _frames(5)
		var V: DeliverView = f.deliver_view
		check(V.is_open() and not f.picker.visible and card() == null, "opens the choosing on the map, and the card is away")
		var one: String = str(CarryChoices.places(f, L[0]).filter(func(p): return str(p.why) == "")[0].name_at)
		await _panel("deliver_" + use)
		V.choose(one)
		await _frames(3)
		check(CarryChoices.chosen(f, L[0]) == one, "a place is chosen")
		c = await show(L[0])
		await point("Work")
		check(str(at("DeliverTo").get_meta(&"to")) == one and not texts("DeliverTo").contains(DeliverView.W("nearest")), "and the card shows it: " + texts("DeliverTo"))
		await press("DeliverTo")
		await _frames(3)
		V.choose("")
		await _frames(3)
		V.leave()
		c = await show(L[0])
		await point("Work")
		check(CarryChoices.chosen(f, L[0]) == "" and texts("DeliverTo").contains(DeliverView.W("nearest")), "and the nearest again")
		c.close_side()
	var M := houses(func(h, _id): return Trades.cfg.trades.has(str(h.get("use", ""))) and f.town_mules(int(h.town)) > 0)
	if M.is_empty():
		check(false, "a maker in a town with mules")
		return
	var c := await show(M[0])
	await point("Work")
	var was := texts("MuleHere")
	check(await press("MuleMore"), "a mule more")
	await _frames(5)
	check(int(texts("MuleHere")) == int(was) + 1 and int(Carrying.locks(Towns.book(c.tid)).get(Carrying.key_house(c.id), 0)) == int(was) + 1, "is locked to the house (%s)" % texts("MuleHere"))
	await press("MuleLess")
	await _frames(5)
	check(texts("MuleHere") == was, "and free again")


func _FAMILY() -> void:
	var H := houses(func(_h, id): return (f.fam_by_house.get(id, []) as Array).size() >= 2)
	var c := await show(H[0])
	for i in c.fams.size():
		var said := await point("Family_%d" % i)
		print("  ", texts("Family_%d" % i), ": ", said)
		check(said.contains("Adults 2") and at("Person_0") != null, "family %d: who they are and where they work" % i)
	await _panel("family")
	var said := await point("HousePicture")
	print("  house: ", said)
	for w in ["Walk_work", "Walk_piazza", "Walk_well", "HouseNotes"]:
		check(at(w) != null, "the picture's box has " + w)
	# what all of them do over a day
	var doing := {}
	for k in 12:
		await _secs(float(Coin.cfg.rent.every_seconds) / 12.0)
		for h in f.plots.houses:
			var id: String = f.house_id(h)
			var fams := HomeFacts.families(f, id)
			for i in fams.size():
				var d := str(HomeFacts.doing(f, h, fams[i], i).say)
				doing[d] = int(doing.get(d, 0)) + 1
	print("  doing over a day: ", doing)
	check(doing.size() >= 6, "the families do different things")


## States the town is not in, laid over the game's own (HouseFacts.stage), and a house nobody lives in.
func _STATES() -> void:
	var h: Dictionary = houses(func(_h, id): return f.households.house_level_of(id) == 1 and not (f.fam_by_house.get(id, []) as Array).is_empty() and not BuildingWorks.has(id))[0]
	HouseFacts.stage = {"level": 5, "top": 5, "at_top_words": ""}
	var c := await show(h)
	check(at("TopLevel") != null, "top level")
	check((await point("TopLevel")).length() > 10, "and why: " + texts("Side"))
	HouseFacts.stage = {"works": {"rows": [{"name": "stone", "came": 2, "need": 4}, {"name": "roof tiles", "came": 2, "need": 2}], "hours_left": 14, "words": "", "supplied": false, "level": 2}}
	await show(h)
	check(at("BeingBuilt") != null, "waiting for goods: " + texts("BeingBuilt"))
	await point("BeingBuilt")
	check(at("Came_stone") != null and not bool(at("Came_stone").get_meta(&"ok")) and bool(at("Came_roof tiles").get_meta(&"ok")), "what has come: " + texts("Side"))
	await _panel("works_wait")
	HouseFacts.stage = {}
	var id: String = f.house_id(h)
	var was = f.fam_by_house[id]
	f.fam_by_house.erase(id)
	await show(h)
	check(at("Nobody") != null and fits() == "", "nobody lives there: " + texts("Card"))
	check((await point("HousePicture")).length() > 20, "its box still tells about the house")
	await _panel("empty")
	f.fam_by_house[id] = was
	# a good shown on the map
	var L := houses(func(x, i): return str(x.get("use", "")) == "fishing" and not (f.fam_by_house.get(i, []) as Array).is_empty())
	c = await show(L[0])
	print("  track words: ", f.track_trip_words(L[0].m, "house"))
	# two towns, one after the other
	for t in Towns.ids():
		var H := houses(func(x, _i): return int(x.get("town", 0)) == int(t))
		if not H.is_empty():
			await show(H[0])
			check(texts("CardTown") == str(Towns.book(int(t)).name), "town %s: %s" % [t, texts("CardTown")])
	f.close_picker()


func _SAVE() -> void:
	if after.has("id"):
		var h: Dictionary = houses(func(_h, id): return id == str(after.id))[0]
		var c := await show(h)
		var names := c.find_children("Surname", "", true, false).map(func(l): return l.text)
		check(str(names) == str(after.names), "loaded: the same families (%s)" % str(names))
		check(CarryChoices.chosen(f, h) == str(after.to), "and where its goods go")
		f.close_picker()
		return
	var h: Dictionary = houses(func(x, id): return str(x.get("use", "")) == "fishing" and places(x) > 0 and not (f.fam_by_house.get(id, []) as Array).is_empty())[0]
	var c := await show(h)
	var to := str(CarryChoices.places(f, h).filter(func(p): return str(p.why) == "")[0].name_at)
	CarryChoices.send(f, h, to)
	var names := c.find_children("Surname", "", true, false).map(func(l): return l.text)
	f.save_game("housecard")
	loading = {"slot": "housecard", "id": c.id, "names": names, "to": to}


func _PICTURES() -> void:
	await _make_ready()
	await _secs(float(Coin.cfg.rent.every_seconds) * 0.3)
	var ids := {}
	for h in houses(func(h, id): return str(h.get("use", "")) == "fishing" and f.households.house_level_of(id) == 2):
		ids[f.house_id(h)] = h
	var A: Dictionary = ids.values()[0] if not ids.is_empty() else houses(func(_h, id): return f.households.house_level_of(id) == 2)[0]
	var B: Dictionary = houses(func(_h, id): return Upgrades.ready.has(id))[0]
	var D: Dictionary = houses(func(_h, id): return f.households.house_level_of(id) >= 4)[0]
	for t in [[A, "UpgradeHouse", "not-ready"], [B, "UpgradeHouse", "ready"], [A, "Need_water", "need"], [A, "Work", "work"], [A, "Family_0", "family"], [D, "UpgradeHouse", "late"], [A, "pick", "works"]]:
		var h: Dictionary = t[0]
		f.cam.target = Vector3(h.c.x, f.height(h.c.x, h.c.y), h.c.y)
		await _frames(3)
		await show(h)
		await _frames(3)
		if t[1] == "pick":
			card().open_side("pick", true)
		else:
			card().open_side({"UpgradeHouse": "up", "Need_water": "need_water", "Work": "work", "Family_0": "family_0"}[t[1]] if at(str(t[1])) != null else "house", true)
		await _frames(4)
		await _panel("ui3-" + str(t[2]))
