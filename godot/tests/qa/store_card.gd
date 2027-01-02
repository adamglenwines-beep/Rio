extends "res://tests/qa/dock_card.gd"
## UI4 with SH1 (28 Dec 2026): the store house's card with real clicks: a good's range and "never", allow all and none, picking places in the town (Supplied by, Deliver to), the workers' locks, the warnings,
## Level 2, saving and loading in the middle, the dockhouse's card. YARD (DEMO-STORE): a store yard's card says its size; fish needs a roof there, stone has its range (in a town with a yard).
##   godot --path godot --rendering-driver opengl3 --rendering-method gl_compatibility -- --play --plotdraw --askplots --qasave=late --qa=res://tests/qa/store_card.gd
## --out=<dir>: pictures; --look: with the town behind it; --parts=CARD,...

func title() -> String:
	return "Store card"


func parts() -> Array:
	return ["CARD", "MAP", "SAVE", "DOCKHOUSE", "BOTH", "YARD"]


func box() -> Node:
	return f.picker_box.get_node_or_null("StoreCard")


func _store(kind := "store_house") -> Dictionary:
	for s in f.services:
		if str(s.kind) == kind and int(s.get("town", 0)) == int(Towns.ids()[0]) and not s.has("site"):
			return s
	return {}


## The card, by a click on the building.
func _open(s: Dictionary) -> void:
	await pt._in_look(s.at, 70.0)
	for i in 30:
		if box() != null:
			break
		if f.picker.visible:
			await pt._in_key(KEY_ESCAPE)
			await _secs(3.0)
		await pt._in_click(pt._in_at((s.at as Vector2) + Vector2([0.0, 1.5, -1.5, 0.0, 0.0][i % 5], [0.0, 0.0, 0.0, 1.5, -1.5][i % 5])))
		await _frames(3)
	check(box() != null, "a click on the %s opens its card" % str(s.kind))
	await _frames(3)


func card() -> StoreCard:
	return box() as StoreCard


func _good(g: String) -> Dictionary:
	card()._look()
	return card().good_(g)


func _plan(s: Dictionary) -> Dictionary:
	return LiveFish.towns[int(s.get("town", 0))].plan.stores[StoreFacts.key_of(f, s)]


func _CARD() -> void:
	var s := _store()
	var b := Towns.book(int(s.get("town", 0)))
	await _open(s)
	if box() == null:
		return
	var t0 := Time.get_ticks_usec()
	for i in 20:
		card()._look()
	print("  one look of the open card: %.2f ms" % ((Time.get_ticks_usec() - t0) / 20000.0))
	print("  says: ", card().D.used, "/", card().D.most, " warn ", card().D.warn.map(func(w): return str(w.name, ": ", w.words)), " from ", card().D.from.size(), " to ", card().D.to.size(), " crew ", card().D.crew)
	await _panel("card")
	var view: Rect2 = m.get_viewport().get_visible_rect()
	check(view.encloses((card().get_child(0) as Control).get_global_rect()), "the whole card is on the screen (%s)" % (card().get_child(0) as Control).get_global_rect())
	await press("Good_fish")
	check(at("Side") != null and at("Side").visible and _texts("Side").contains("Fetch below"), "a click on fish opens its box (%s)" % _texts("Side"))
	await _panel("good")
	var was: Dictionary = _good("fish")
	await press("More0")
	await press("Less1")
	var now: Dictionary = _good("fish")
	check(int(now.low) > int(was.low) and int(now.high) < int(was.high), "plus and minus move the range (%s %s > %s %s)" % [was.low, was.high, now.low, now.high])
	check(_plan(s).range.fish == [int(now.low), int(now.high)], "and the plan has it at once")
	var r := at("Range")                                       # the right handle is pulled to 80
	var bar := r as StoreCard.RangeBar
	var g0: Vector2 = r.get_global_rect().position
	var px: Transform2D = m.get_viewport().get_final_transform()   # (the drag is given in the window's own pixels)
	await pt._in_drag(px * (g0 + Vector2(bar._x(now.high), 26)), px * (g0 + Vector2(bar._x(80), 26)))
	await _frames(3)
	check(absi(int(_good("fish").high) - 80) <= 1, "a handle can be pulled (%d)" % int(_good("fish").high))
	await press("Never")
	check(not _good("fish").yes and _plan(s).never.has("fish"), "never store it here")
	await _panel("never")
	await press("Never")
	check(_good("fish").yes, "and again")
	await press("AllowNone")
	check(card().D.goods.all(func(g): return not g.yes), "allow none")
	await press("AllowAll")
	check(card().D.goods.all(func(g): return g.yes), "allow all")
	for k in ["porter", "mule", "cart"]:
		var c: Array = card().D.crew[k]
		await press("Crew_" + k)
		if int(c[2]) > 0:
			await press("CrewMore")
			check(int(card().D.crew[k][0]) == int(c[0]) + 1, "one %s is given to it" % k)
			if k == "porter":
				await _panel("crew")
			await press("CrewLess")
			check(int(card().D.crew[k][0]) == int(c[0]), "and is free again")
		else:
			check((at("CrewMore") as Button).disabled, "no %s is free: the plus is grey" % k)
	var stock := {"stone": int(b.stock.get("stone", 0)), "wood": int(b.stock.get("wood", 0)), "purse": int(b.purse)}
	b.purse = 0
	card()._look()
	check((at("Upgrade") as Button).disabled, "no coin: the upgrade is dark")
	await point("Upgrade")
	check(hint().contains("Coin"), "and says what it needs (%s)" % hint())
	await _panel("upgrade")
	b.purse = maxi(stock.purse, 100)
	Stock.put(b, "stone", maxi(0, 10 - stock.stone), "test")
	Stock.put(b, "wood", maxi(0, 10 - stock.wood), "test")
	card()._look()
	var had := [int(b.purse), int(b.stock.stone), int(b.stock.wood)]
	await press("Upgrade")
	check(int(s.get("level", 1)) == 2 and card().D.most == StoreRules.space("store_house", 2), "Level 2: %d spaces" % card().D.most)
	check([int(b.purse), int(b.stock.stone), int(b.stock.wood)] == [had[0] - 40, had[1] - 8, had[2] - 8], "paid (%s > %s)" % [had, [b.purse, b.stock.stone, b.stock.wood]])
	check(int(card().D.crew.porter[1]) == StoreRules.places_for("store_house", 2), "places for more porters")
	await _panel("level2")
	await pt._in_key(KEY_ESCAPE)
	check(box() == null and not f.has_node("StoreArcs"), "Esc closes it, and nothing is left in the town")


func _MAP() -> void:
	var s := _store()
	var b := Towns.book(int(s.get("town", 0)))
	var nm := StoreFacts.name_of(s)
	for side_ in ["from", "to"]:
		await _open(s)
		await press(side_ + "_add")
		await _frames(8)
		var V = f.deliver_view
		check(V.is_open() and box() == null, "%s: the plus opens the choosing in the town (%d places)" % [side_, V.items.size() - 1])
		await _panel("map_" + side_)
		var can: Array = V.items.filter(func(it): return it.id != "" and str(it.why) == "" and it.get("seen", false))
		check(can.size() >= 2, "there are places to pick (%d)" % can.size())
		for it in can.slice(0, 2):
			await pt._in_click((it.tile as Control).get_global_rect().get_center())
			await _frames(3)
			check(StoreFacts.picks(b, side_, nm).has(it.id), "picked: %s" % it.id)
		check(V.is_open() and V.items.filter(func(it): return it.gold).size() == 2, "two are marked, and it is still open")
		await _panel("map_%s_two" % side_)
		await pt._in_click((can[1].tile as Control).get_global_rect().get_center())
		await _frames(2)
		check(not StoreFacts.picks(b, side_, nm).has(can[1].id), "a second click takes it off")
		await pt._in_press("PickDone", V)
		await _frames(4)
		check(not V.is_open() and box() != null, "Done: the card is back")
		if box() == null:
			continue
		card()._look()
		check(card().D[side_].any(func(p): return p.name == can[0].id and p.picked), "and shows it as picked")
		await press(side_ + "_0")
		await _panel("route_" + side_)
		check(not card().arcs.ends.is_empty(), "its arc is in the town (%s)" % str(card().arcs.ends))
		await press("Off_0")
		check(StoreFacts.picks(b, side_, nm).is_empty(), "taken off on the card")
		await pt._in_key(KEY_ESCAPE)


func _SAVE() -> void:
	var s := _store()
	var b := Towns.book(int(s.get("town", 0)))
	if after.has("name"):
		await _open(s)
		check(int(s.get("level", 1)) == int(after.level), "loaded: its level")
		check(_good("wine").low == 7 and _good("wine").high == 33 and not _good("salt").yes, "loaded: the range and what is not allowed")
		check(int(card().D.crew.porter[0]) == 1, "loaded: its porter")
		check(StoreFacts.picks(b, "from", StoreFacts.name_of(s)).has(after.pick), "loaded: who supplies it")
		await _panel("loaded")
		await pt._in_key(KEY_ESCAPE)
		return
	await _open(s)
	StoreRules.set_range(b, card().D.name, "wine", 1, 33, 100)
	StoreRules.set_range(b, card().D.name, "wine", 0, 7, 100)
	StoreRules.allow(b, card().D.name, "salt", false)
	check(StoreFacts.give(f, s, "porter", 1), "a porter is given")
	var p: Dictionary = StoreFacts.makers(f, int(s.get("town", 0)))[0]
	StoreFacts.pick(f, s, "from", p, true)
	await _secs(60.0)
	f.save_game("storecard")
	loading = {"slot": "storecard", "name": card().D.name, "pick": p.name, "level": int(s.get("level", 1))}


func _DOCKHOUSE() -> void:
	var s := _store("dockhouse")
	if s.is_empty():
		return
	await _open(s)
	await _panel("dockhouse")
	if box() != null:
		print("  dockhouse says: ", card().D.used, "/", card().D.most, " level ", card().D.level, " cost ", card().D.cost, " warn ", card().D.warn.map(func(w): return str(w.name, ": ", w.words)))
	await pt._in_key(KEY_ESCAPE)


## Pictures for the notes (--look).
## UI3 and UI4: the house's card and the store's close each other, whichever comes first, and leave no frame of the old pop-up round them.
func _BOTH() -> void:
	var s := _store()
	var h: Dictionary = {}
	for x in f.plots.houses:
		if h.is_empty() and str(x.kind) != "annex" and x.has("pid") and CarryChoices.places(f, x).any(func(p): return str(p.why) == ""):
			h = x
	var bare := func() -> bool: return f.picker.get_theme_stylebox("panel") is StyleBoxEmpty
	await _open(s)
	f.picked = h.m
	f._fill_picker()
	await _frames(3)
	check(box() == null and f.picker_box.has_node("HomeCard") and f.picker_box.get_child_count() == 1 and bare.call(), "a house's card closes the store's, with no frame round it")
	await _frames(3)
	check(not f.has_node("StoreArcs"), "and nothing of the store's is left in the town")
	f._fill_service_popup(s)
	await _frames(3)
	check(box() != null and not f.picker_box.has_node("HomeCard") and f.picker_box.get_child_count() == 1 and bare.call() and f.picked == null, "the store's card closes the house's")
	f._fill_picker()
	check(box() != null and f.picker.visible, "and stays when the town is worked out again")
	f.close_picker()
	await _frames(2)
	f.deliver_view.open(h)
	await _frames(5)
	check(f.deliver_view.is_open() and f.deliver_view.job.is_empty() and f.deliver_view.items.size() >= 2, "a house's Deliver to asks for one place, after a store's asked for several")
	f.deliver_view.leave()


func _PICTURES() -> void:
	var s := _store()
	var dt := float(Coin.cfg.rent.every_seconds) / 960.0
	for k in int(QA.arg("days", "2.3").to_float() * 960.0):    # (days of play first, so that something lies in the store)
		f._play_tick(dt)
		if k % 240 == 0:
			await _frames(1)
	print("  the store after that: ", LiveDay.of(LiveFish.towns[int(s.get("town", 0))]).have(StoreFacts.key_of(f, s)))
	await _open(s)
	await _secs(30.0)
	await press("Good_" + QA.arg("good", "fibre"))
	await _frames(20)
	await _panel("sh1-card")
	await press("from_add")
	await _frames(40)
	await _panel("sh1-map")
	await pt._in_press("PickDone", f.deliver_view)
	await _open(s)
	await press("Crew_porter")
	await press("CrewMore")
	await _frames(10)
	await _panel("sh1-workers")
	var b := Towns.book(int(s.get("town", 0)))
	b.purse = maxi(int(b.purse), 100)
	for g in ["stone", "wood"]:
		Stock.put(b, g, maxi(0, 10 - int(b.stock.get(g, 0))), "test")
	card()._look()
	await press("Upgrade")
	await _frames(20)
	await _panel("sh1-level2")


## DEMO-STORE: a store yard's card.
func _YARD() -> void:
	var s := _store("store_yard")
	if s.is_empty():
		print("  no store yard in this town: YARD skipped")
		return
	await _open(s)
	if box() == null:
		return
	var lv := _texts("Level")
	check(lv.contains("yard"), "the card says its size (%s), %d spaces" % [lv, int(card().D.most)])
	await _panel("yard")
	await press("Good_fish")
	check(at("Roof") != null and not _texts("Side").contains("Fetch below"), "fish: needs a roof, no range to set (%s)" % _texts("Side"))
	await _panel("yard_fish")
	await press("Good_stone")
	check(at("Roof") == null and _texts("Side").contains("Fetch below"), "stone: its range (%s)" % _texts("Side"))
	check(_plan(s).has("inside") and int(_plan(s).inside) == 0, "the day's plan gives it no roof")
