extends "res://tests/qa/sea_trips.gd"
## UI2 (28 Dec 2026): the new production screen with real clicks: every button and state.
##   godot --path godot --rendering-driver opengl3 --rendering-method gl_compatibility -- --play --plotdraw --askplots --qasave=late --qa=res://tests/qa/production_card.gd
## --out=<dir>: pictures; --look: with the town behind it; --parts=GOODS,...

var P: ProductionUI


func title() -> String:
	return "Production screen"


func parts() -> Array:
	return ["GOODS", "TOWNS", "GRAPH", "WHO", "LIMITS", "AWAY", "STATES", "SAVE"]


func press(nm: String) -> bool:
	return await pt._in_press(nm, P)


func at(nm: String) -> Control:
	return P.find_child(nm, true, false) as Control


func point(nm: String, off := Vector2.ZERO) -> String:
	var c := at(nm)
	if c == null:
		return "nothing called " + nm
	await pt._in_move(Vector2(800, 60))
	await pt._in_move(c.get_global_rect().get_center() + off + Vector2(3, 0))
	await pt._in_move(c.get_global_rect().get_center() + off)
	await _frames(3)
	return texts("HoverBox")


func texts(nm: String) -> String:
	var n := at(nm)
	return "" if n == null else " ".join(n.find_children("*", "Label", true, false).map(func(l): return l.text)) + (str(n.get("text")) if n is Button or n is Label else "")


## The screen, by its button on the tool bar.
func opened() -> void:
	P = f.game_ui.production
	if P.visible:
		return
	await _frames(20)
	await pt._in_click((f.game_ui.tool_buttons["production"] as Control).get_global_rect().get_center())
	await _frames(4)


func pick(key: String) -> void:
	var l := at("Good_" + key)
	if l == null:
		check(false, "a line for " + key)
		return
	(P.list.get_parent() as ScrollContainer).ensure_control_visible(l)
	await _frames(2)
	await press("Good_" + key)


func _GOODS() -> void:
	P = f.game_ui.production
	check(P.list == null, "nothing of it is made before it is opened")
	for t in Towns.ids():
		print("  town ", t, " ", Towns.book(t).name, ": ", Records.keys([t]).size(), " goods, ", (Records.days.get(t, []) as Array).size(), " weeks")
	await opened()
	check(P.visible, "the tool's button opens it")
	check(not f.game_ui.tool_bar.visible, "the tools step aside")
	await _panel("goods_0")
	for key in P.row_of.keys():
		await pick(key)
		check(P.good == key and (P.row_of[key] as ProductionUI.Line).lit, "a click picks " + key)
		var r: Dictionary = P.R
		print("  %s: made %d wanted %d store %d short %d trouble %s | %s | %s | %s | %s" % [key, r.made, r.want, r.store, r.short, r.trouble, texts("State"), texts("Facts"), texts("Limits"), str(P.causes.map(func(c): return c.words)).left(200)])
		var last: Dictionary = ProdFacts.last(P.towns())[0]
		if P.towns().size() == 1 and key != "food" and (last.goods as Dictionary).has(key):
			var e: Dictionary = last.goods[key]
			check(int(r.made) == int(e.made) + int(e["in"]) - int((e.by as Dictionary).get("kept_in", 0)), key + ": made is the record's")
			check(int(r.want) >= int(r.short) / int(ProdFacts.serves(key)), key + ": wanted holds what was missed")
	await _panel("goods_last")
	await press("Sort_az")
	var names := P.list.get_children().map(func(l): return str(l.words).to_lower())
	var sorted := names.duplicate()
	sorted.sort()
	names.erase("all food")
	sorted.erase("all food")
	check(names == sorted, "A to Z: %s" % str(names))
	await press("Sort_level")
	var lv := P.list.get_children().map(func(l): return int(l.r.level))
	check(str(P.list.get_child(0).name) == "Good_food" and range(2, lv.size()).all(func(i): return lv[i] >= lv[i - 1]), "by level: %s" % str(lv))
	var tr: Array = P.list.get_children().filter(func(l): return bool(l.r.trouble))
	if not tr.is_empty():
		(P.list.get_parent() as ScrollContainer).ensure_control_visible(tr[0])
		await _frames(2)
		var said: String = await point(str(tr[0].name), Vector2((tr[0] as Control).size.x * 0.5 - 100.0, 0) * P.get_global_transform().get_scale().x)
		check(said != "", "pointing at the sign says what is wrong: " + said)
	var st: String = await point("Good_fish", Vector2((at("Good_fish") as Control).size.x * 0.5 - 40.0, 0))
	check(st != "", "pointing at what is in store: " + st)
	await press("CardClose")
	check(not P.visible and f.game_ui.tool_bar.visible or not P.visible, "the round button closes it")
	await _frames(3)
	check(f.game_ui.tool_bar.visible, "and the tools are back")


func _TOWNS() -> void:
	await opened()
	var a: int = P.towns()[0]
	await pick("fish")
	for t in Towns.ids():
		if at("Town_%d" % t) == null:
			check(at("MoreTowns") != null, "a town with no room for its name is behind +")
			await press("MoreTowns")
			await _panel("towns_more")
			await press("PickTown_%d" % t)
		else:
			await press("Town_%d" % t)
		check(P.towns() == [t] and P.scope == "town", "a click shows %s" % Towns.book(t).name)
		check(at("Town_%d" % t) != null, "and its name stands in the head")
	check(Towns.active == a, "the top bar stays with its own town")
	await press("Scope_all")
	check(P.towns() == Towns.ids(), "all towns")
	var sum := 0.0
	for t in Towns.ids():
		sum += ProdFacts.rows([t], [P.good])[0].made
	check(absf(sum - float(P.R.made)) < 0.5, "all towns together: %d fish" % int(sum))
	check(at("Limits") == null, "no limits for all towns at once")
	await _panel("towns_all")
	if at("Scope_island") != null:
		await press("Scope_island")
		check(P.towns().all(func(t): return ProductionUI._isle(t) == ProductionUI._isle(Towns.active)), "the towns of this island")
	else:
		print("  (no button for this island: %d towns)" % Towns.ids().size())
	await press("Town_%d" % a)
	f.show_town(Towns.ids()[-1])
	await _frames(40)
	check(P.towns() == [Towns.ids()[-1]], "another town in the top bar: the screen follows")
	f.show_town(a)
	await _frames(40)
	await pt._in_key(KEY_ESCAPE)
	check(not P.visible, "Esc closes it")


func _GRAPH() -> void:
	await opened()
	await pick("fish")
	for i in 4:
		await press("Span_%d" % i)
		var want := mini(int(Records.cfg.spans[i].days), (Records.days[P.towns()[0]] as Array).size())
		check(P.chart.count() == want, "span %d: %d weeks" % [i, want])
		await _panel("graph_%d" % i)
	await press("Span_1")
	await pt._in_move(P.chart.get_global_rect().get_center())
	await _frames(3)
	check(P.chart._over >= 0, "pointing at the graph says what that week was")
	await _panel("graph_day")
	await press("FactSpoiled")
	check(P.view == "spoiled" and P.chart.lines.size() == 1, "what spoiled, alone")
	check((await point("FactSpoiled")) != "", "and in numbers: " + texts("HoverBox"))
	await press("FactStore")
	check(P.view == "store" and P.chart.lines.size() == 1, "what is in store over the weeks")
	await _panel("graph_store")
	await press("FactStore")
	check(P.view == "made", "again: made and wanted")
	check((await point("TheGood")).contains("average"), "pointing at the name: " + texts("HoverBox"))
	await _panel("graph_name")
	for k in ["stone", "coin"]:
		await pick(k)
		await _panel("graph_" + k)
	await pick("stone")
	print("  stone in store: ", await point("FactStore"))
	print("  stone carried: ", await point("FactCarried"))
	await pt._in_key(KEY_ESCAPE)


func _WHO() -> void:
	await opened()
	var went := []
	P.jumped = func(p: Vector2): went.append(p)
	await pick("fish")
	await press("FactMakers")
	check(P.box == "who" and at("Who") != null, "who makes it opens")
	await _panel("who")
	print("  makes: ", texts("Makes"), " | uses: ", texts("Uses"), " | why: ", texts("Why"))
	await pt._in_key(KEY_ESCAPE)
	check(P.box == "" and P.visible, "Esc shuts the box, not the screen")
	await press("FactMakers")
	await press("Makes_0")
	check(went.size() == 1 and not P.visible, "a click on the makers goes to their house")
	for l in 40:                                                  # any good with a reason that has a place
		await opened()
		if l >= P.list.get_child_count():
			break
		await pick(str(P.list.get_child(l).name).trim_prefix("Good_"))
		if P.causes.any(func(c): return not (c.places as Array).is_empty()):
			await press("FactMakers")
			var i := P.causes.map(func(c): return (c.places as Array).is_empty()).find(false)
			await _panel("who_why")
			went.clear()
			await press("Why_%d" % (i + 1))
			check(went.size() == 1 and went[0] == P.causes[i].places[0] and not P.visible, "a click on a cause goes there: %s" % P.causes[i].words)
			break
	P.jumped = Callable()
	P.close()


func _LIMITS() -> void:
	await opened()
	await pick("stone")
	var b := Towns.book(P.towns()[0])
	var was := Limits.limit(b, "stone")
	await press("LimitMore")
	check(Limits.limit(b, "stone") != was and texts("LimitValue").contains(str(Limits.limit(b, "stone"))), "+ : the limit is %s" % texts("LimitValue"))
	print("  pointing at it: ", await point("LimitValue"))
	await _panel("limits")
	await press("CopyLimits")
	check(at("Copy") != null, "copy asks where to")
	await _panel("limits_copy")
	await press("CopyAll")
	check(Towns.ids().all(func(t): return Limits.limit(Towns.book(t), "stone") == Limits.limit(b, "stone")), "every town has it now: " + _toast())
	await press("LimitLess")
	await pick("fibre") if P.row_of.has("fibre") else await pick("clay")
	var kept := Limits.reserve(b, P.good)
	await press("ReserveMore")
	check(Limits.reserve(b, P.good) > 0 and texts("ReserveValue") == str(Limits.reserve(b, P.good)), "the reserve: " + texts("ReserveValue"))
	await press("ReserveLess")
	check(Limits.reserve(b, P.good) == kept, "and back")
	await pt._in_key(KEY_ESCAPE)


func _AWAY() -> void:
	await opened()
	var other: int = Towns.ids()[-1]
	await press("Town_%d" % other)
	await pick("fish")
	await press("OpenChain")
	check(f.game_ui.chain.visible and not P.visible and f.game_ui.chain.good == "fish", "the chain opens")
	await pt._in_press("Back", f.game_ui.chain)
	check(P.visible and P.towns() == [other] and P.good == "fish", "and back, with the same town and good")
	await pick("wood")
	await press("TrackOnMap")
	check(Track.good == "wood" and not P.visible and Towns.active == other, "shown on the map, in the town that was looked at")
	await opened()
	check(texts("TrackOnMap") == "Stop showing", "the button now takes it off")
	await press("TrackOnMap")
	check(Track.good == "" and P.visible, "taken off")
	await pt._in_key(KEY_ESCAPE)
	f.show_town(Towns.ids()[0])


## Every state of the right side, from a week written by hand for one good each.
func _STATES() -> void:
	await opened()
	var t: int = P.towns()[0]
	var e: Dictionary = Records.days[t][-1]
	var kept: Dictionary = e.duplicate(true)
	var put := func(key: String, wanted: int, got: int, made: int, why := [], lost := 0) -> void:
		e.goods[key] = Records._blank()
		e.goods[key].merge({"made": made, "used": got, "lost": lost, "wanted": wanted, "got": got, "by": {"made": made, "bought": got, "spoiled": lost}}, true)
		e.idle = why
		P._sig = ""
		P.good = key
		P.refresh()
	var spot: Vector2 = Towns.book(t).at
	var finder := FixFacts.facts
	for s in [
		["add", "wine", 30, 10, 10, [], 0, "winemaker"], ["lost", "fish", 40, 30, 60, [], 30, "stalls"],
		["input", "bread", 38, 24, 24, [{"key": "bread", "good": "bread", "reason": "no_input", "input": "flour", "n": 2, "at": spot}], 0, "more flour"],
		["boat", "fish", 40, 30, 30, [{"key": "fish", "good": "fish", "reason": "no_hull", "n": 3, "at": spot}], 0, "Order a gozzo"],
		["press", "oil", 12, 0, 0, [{"key": "oil", "good": "oil", "reason": "no_press", "n": 1, "at": spot}], 0, "press"],
		["idle", "pottery", 5, 5, 5, [{"key": "pottery", "good": "pottery", "reason": "no_carrier", "n": 7, "at": spot}], 0, "porters"],
		["nobody", "pottery", 5, 0, 0, [], 0, "potter"], ["bring", "luxuries", 5, 0, 0, [], 0, "boat"], ["fine", "wine", 10, 10, 12, [], 0, ""]]:
		FixFacts.facts = Callable() if s[0] == "press" else finder      # (this week is made up, but the finder of the first cause looks at the real town: in the late save the olive grower has no terrace, and it rightly says so)
		await put.call(s[1], s[2], s[3], s[4], s[5], s[6])
		await _frames(2)
		if s[0] == "add":
			e.makers.append({"key": "wine", "good": "wine", "job": "winemaker", "n": 2, "made": 10, "at": spot, "id": "x"})
			P._sig = ""
			P.refresh()
		print("  ", s[0], ": ", texts("State"))
		check(str(s[7]) == "" and P.fix.is_empty() or str(s[7]) != "" and str(P.fix.get("words", "")).contains(str(s[7])), "%s: the fix is %s" % [s[0], str(P.fix.get("words", "none"))])
		check((at("ShortBy") != null) == (int(s[2]) > int(s[3])), "%s: short by" % s[0])
		await _panel("state_" + str(s[0]))
	FixFacts.facts = finder
	await put.call("bread", 38, 24, 24, [{"key": "bread", "good": "bread", "reason": "no_input", "input": "flour", "n": 2, "at": spot}])
	var went := []
	P.jumped = func(p: Vector2): went.append(p)
	await press("FixIt")
	check(went == [spot] and not P.visible, "a click on what would mend it goes there")
	P.jumped = Callable()
	Records.days[t][-1] = kept
	Records.on = false
	await opened()
	check(texts("Production").contains("switched off") or P.find_children("*", "Label", true, false).any(func(l): return str(l.text).contains("switched off")), "records off: it says so")
	Records.on = true
	var all := Records.days
	Records.days = {}
	await _frames(40)
	P.refresh()
	await _frames(2)
	check(P.list.get_child_count() == 0 and P.chart.empty.contains("not over yet"), "nothing recorded yet: it says so")
	await _panel("state_nothing")
	Records.days = all
	# more towns than there is room for
	await _frames(40)
	var names := {}
	for i in 6:
		var id := Towns.open_book(spot + Vector2(50, 50) * i, "Porto Nuovo %d" % i, true, t)
		names[id] = true
	P._sig = ""
	P.refresh()
	await _frames(3)
	check(at("MoreTowns") != null, "with %d towns some are behind +" % Towns.ids().size())
	await _panel("state_towns")
	var far: int = Towns.ids()[-1]
	await press("MoreTowns")
	await _panel("state_towns_list")
	await press("PickTown_%d" % far)
	check(P.towns() == [far] and at("Town_%d" % far) != null, "a town from the list is shown, and has its name in the head")
	for id in names:
		Towns.books.erase(id)
	P.close()


func _PICTURES() -> void:
	await _secs(float(Coin.cfg.rent.every_seconds) * 0.4)          # (into the day)
	await opened()
	var worst := "fish"
	for l in P.list.get_children():
		if int(l.r.short) > 0 and str(l.r.key) != "food":
			worst = str(l.r.key)
	await pick(worst)
	(P.list.get_parent() as ScrollContainer).scroll_vertical = 0
	await _frames(30)
	await _panel("ui2-production")
	await press("FactMakers")
	await _frames(10)
	await _panel("ui2-who")


func _SAVE() -> void:
	if after.has("made"):
		await opened()
		await pick("stone")
		check(int(P.R.made) == int(after.made) and int(P.R.store) == int(after.store), "loaded: the same numbers")
		check(Limits.limit(Towns.book(P.towns()[0]), "stone") == int(after.limit), "and the same limit")
		return
	await opened()
	await pick("stone")
	await press("LimitMore")
	P.refresh()                                                # (WHY2: in store is what lies there at this moment)
	loading = {"slot": "prodcard", "made": int(P.R.made), "store": int(P.R.store), "limit": Limits.limit(Towns.book(P.towns()[0]), "stone")}
	P.close()
	f.save_game("prodcard")
