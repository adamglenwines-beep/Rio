extends SceneTree
## P4: making stops at the limit; inputs are kept at the reserve.
##   godot --headless --path godot --script res://tests/limits_test.gd

const T := preload("res://scripts/trades.gd")
const H := preload("res://scripts/households.gd")
var checks := 0
var failed := 0


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		failed += 1
		print("FAILED: ", what)


func lane(x0: float, x1: float) -> Dictionary:
	var pts := []
	var ys := []
	for i in int(absf(x1 - x0)) + 1:
		pts.append(Vector2(x0 + i, 0.0))
		ys.append(0.0)
	return {"pts": pts, "ys": ys}


func house(id: String, x: float, function := "home", floors := 1) -> Dictionary:
	return {"id": id, "at": Vector2(x, 4.0), "y": 0.0, "home_floors": floors, "function": function}


func svc(kind: String, x: float) -> Dictionary:
	return {"kind": kind, "at": Vector2(x, -3.0), "y": 0.0}


func _initialize() -> void:
	T.ready()
	H.ready()
	Limits.ready()
	Records.ready()
	Limits.on = true
	Records.on = true
	var hh = H.new()
	var Q := int(T.cfg.trades.quarry.yield)
	# 1. the settings: + gives the first limit, then steps; - below the least takes it away
	Coin.reset()
	var b := Towns.book()
	ok(Limits.limit(b, "stone") == -1 and Limits.limit_words(b, "stone") == "no limit", "a town starts with no limit")
	ok(Limits.change_limit(b, "stone", -1) == -1, "minus with no limit leaves none")
	# N16: lime has a number of its own to begin with, and it is the kilns' too
	var kb := {"stock": {"stone": 90, "wood": 90, "lime": 19}}
	ok(Limits.limit_words(kb, "lime") == "20" and int(Lime.burn(kb.stock, 1, Limits.of(kb).limits).made) == 0, "N16: with nothing set the kilns stop at 20 lime, and the screen says so")
	ok(Limits.change_limit(kb, "lime", 1) == 30 and int(Lime.burn(kb.stock, 1, Limits.of(kb).limits).made) == 3, "N16: + gives 30, and they burn again")
	for i in 4:
		Limits.change_limit(kb, "lime", -1)
	kb.stock.lime = 0
	ok(Limits.limit_words(kb, "lime") == "0" and int(Lime.burn(kb.stock, 1, Limits.of(kb).limits).made) == 0, "N16: down to 0 and no lower: no lime is made")
	ok(Limits.change_limit(b, "stone", 1) == int(Limits.cfg.first), "the first plus gives %d" % int(Limits.cfg.first))
	ok(Limits.change_limit(b, "stone", 1) == int(Limits.cfg.first) + int(Limits.cfg.step), "then up by %d" % int(Limits.cfg.step))
	for i in 60:
		Limits.change_limit(b, "stone", 1)
	ok(Limits.limit(b, "stone") == int(Limits.cfg.most), "never above the most (%d)" % int(Limits.cfg.most))
	for i in 80:
		Limits.change_limit(b, "stone", -1)
	ok(Limits.limit(b, "stone") == -1 and not b.limits.has("stone"), "down past the least the limit is taken away")
	ok(Limits.can_limit("stone") and Limits.can_limit("wood") and not Limits.can_limit("fish") and not Limits.can_limit("coin"), "stored goods can have a limit; fish and coin cannot")
	ok(Limits.can_reserve("fibre") and not Limits.can_reserve("stone"), "only a workshop's input can have a reserve")
	ok(Limits.change_reserve(b, "stone", 1) == 0, "so stone gets none")
	ok(Limits.change_reserve(b, "fibre", 2) == 2 * int(Limits.cfg.reserve_step) and Limits.change_reserve(b, "fibre", -5) == 0 and not b.reserves.has("fibre"), "a reserve steps up and down, never below nothing")
	# 2. making stops at the limit: three quarry families, a store house, a limit of 40
	b.limits = {"stone": 40}
	b.stock = {"stone": 40 - Q - 1}
	var town := {"lanes": [lane(0, 900)], "houses": [house("q1", 10, "quarry", 2), house("q2", 30, "quarry", 1)], "services": [svc("store_house", 20)], "stock": b.stock,
		"limits": Limits.of(b).limits, "reserves": Limits.of(b).reserves}
	var w: Dictionary = T.work(town, hh)
	ok(int(w.made.stone) == Q + 1, "with room for %d only %d is made (three families could make %d)" % [Q + 1, int(w.made.stone), 3 * Q])
	var why := []
	for x in w.why:
		if str(x.reason) == "store_full":
			why.append(x)
	ok(not why.is_empty() and str(why[0].words).contains("at its limit (40)"), "and the reason says so: %s" % str(why[0].words if not why.is_empty() else ""))
	var highest := 0
	var made_at_limit := 0
	for d in range(1, 31):                                    # thirty days: the stock climbs to the limit and stays
		town.stock = b.stock
		w = T.work(town, hh)
		if int(b.stock.stone) >= 40:
			made_at_limit += int(w.made.get("stone", 0))
		T.day(w, 0)
		highest = maxi(highest, int(b.stock.stone))
		var e := Records.close(0, d, b.stock, 0, w)
		ok(Records.fault(e) == "", "day %d adds up (%s)" % [d, Records.fault(e)])
	ok(highest == 40 and int(b.stock.stone) == 40, "the stock stops at the limit (highest %d)" % highest)
	ok(made_at_limit == 0, "at the limit nothing more is made")
	ok(Records.latest_idle_for([0], "stone").size() >= 1 and str(Records.latest_idle_for([0], "stone")[0].reason) == "store_full", "the stoppage is in the records, under stone")
	b.stock.stone = 30                                       # the player builds: the stock falls, making starts again
	town.stock = b.stock
	w = T.work(town, hh)
	ok(int(w.made.stone) == 3 * Q, "below the limit everyone works again (%d)" % int(w.made.stone))
	b.limits = {}
	town.limits = Limits.of(b).limits
	b.stock.stone = 400
	town.stock = b.stock
	ok(int(T.work(town, hh).made.stone) == 3 * Q, "with no limit they make whatever the stock holds")
	# 3. woodcutters at their wood limit still supply the hearths
	Records.reset()
	b.limits = {"wood": 10}
	b.stock = {"wood": 10}
	var wc := house("wc", 10, "woodcutter")
	wc["near"] = {"woods": 0.0}
	town = {"lanes": [lane(0, 900)], "houses": [wc, house("a", 20)], "services": [svc("wood_store", 15), svc("store_house", 25)], "stock": b.stock, "limits": Limits.of(b).limits, "reserves": {}}
	w = T.work(town, hh)
	ok(int(w.made.get("wood", 0)) == 0 and int(w.goods.wood.caught) > 0, "wood at its limit: none added to the stock, firewood still cut (%d)" % int(w.goods.wood.caught))
	# 4. inputs are kept at the reserve: two workshop families, fibre 6, reserve 5
	Records.reset()
	var each := int(T.cfg.trades.clothing_workshop.uses.each)
	b.limits = {}
	b.reserves = {"fibre": 5}
	b.stock = {"fibre": 5 + each}
	town = {"lanes": [lane(0, 900)], "houses": [house("ws", 14, "clothing_workshop", 2), house("a", 20), house("c", 28)], "services": [svc("clothing_stall", 30), svc("store_house", 40)], "stock": b.stock,
		"limits": {}, "reserves": Limits.of(b).reserves}
	w = T.work(town, hh)
	ok(int(w.used.get("fibre", 0)) == each and int(w.idle.get("clothing_workshop", 0)) == 1, "only the fibre above the reserve is used: one family works, one waits")
	var said := ""
	for x in w.why:
		if str(x.reason) == "no_input":
			said = str(x.words)
	ok(said.contains("keeps a reserve of 5 fibre"), "the reason names the reserve: %s" % said)
	var lowest := 999
	for d in range(1, 11):
		town.stock = b.stock
		w = T.work(town, hh)
		T.day(w, 0)
		lowest = mini(lowest, int(b.stock.fibre))
	ok(lowest == 5 and int(b.stock.fibre) == 5, "ten days on the fibre still stands at the reserve (lowest %d)" % lowest)
	b.reserves = {}
	town.reserves = Limits.of(b).reserves
	town.stock = b.stock
	w = T.work(town, hh)
	ok(int(w.used.get("fibre", 0)) == 2 * each, "with no reserve both families work")
	# 5. an outpost keeps to the home town's limit
	Outposts.ready()
	var kind := str(Outposts.cfg.kinds.keys()[0] if Outposts.cfg.kinds.keys()[0] != "about" else Outposts.cfg.kinds.keys()[1])
	var good := str(Outposts.cfg.kinds[kind].good)
	var o := Outposts.blank(0, kind)
	var book := {"id": 0, "purse": 100, "stock": {good: 38}, "limits": {good: 40}}
	var r := Outposts.day(o, book, 100.0, 5)
	ok(str(r.why) == "" and int(book.stock[good]) == 40 and int(r.made) == 2, "an outpost brings only what the limit leaves room for (%d)" % int(r.made))
	var purse := int(book.purse)
	r = Outposts.day(o, book, 100.0, 5)
	ok(str(r.why).contains("at its limit") and int(r.made) == 0 and int(book.purse) == purse, "at the limit the boat stays in and costs nothing: %s" % str(r.why))
	# 5b. LIM1: furniture has a limit of 20 in every town where the player has set none
	var fb := {"id": 3}
	ok(Limits.limit(fb, "furniture") == 20 and int(Limits.of(fb).limits.furniture) == 20 and Limits.limit_words(fb, "furniture") == "20" and not fb.has("limits"), "a town without a number of its own stops at 20 furniture, and nothing is written into its book")
	ok(Limits.change_limit(fb, "furniture", 1) == 30 and Limits.limit(fb, "furniture") == 30, "+ gives 30")
	Limits.change_limit(fb, "furniture", -2)
	ok(Limits.limit(fb, "furniture") == 10, "- gives 10")
	Limits.change_limit(fb, "furniture", -1)
	fb = str_to_var(var_to_str(fb))
	ok(Limits.limit(fb, "furniture") == -1 and Limits.room(Limits.of(fb).limits, "furniture", 500) > 1000 and Limits.limit_words(fb, "furniture").begins_with("auto"), "once more takes it off, and it stays off when the town is saved and loaded: %s" % Limits.limit_words(fb, "furniture"))
	ok(Limits.change_limit(fb, "furniture", 1) == 10, "and + sets one again")
	ok(int(Limits.of({"id": 4, "limits": {"stone": 40}}).limits.furniture) == 20 and int(Limits.of({"id": 4, "limits": {"stone": 40}}).limits.stone) == 40, "beside the player's own on another good")
	# 6. copy to other towns
	var a := {"id": 0, "limits": {"stone": 60, "wood": 30}, "reserves": {"fibre": 10}}
	var c1 := {"id": 1, "limits": {"stone": 10}}
	var c2 := {"id": 2}
	ok(Limits.copy(a, [a, c1, c2]) == 2, "copying changes the two other towns")
	ok(Limits.limit(c1, "stone") == 60 and Limits.limit(c2, "wood") == 30 and Limits.reserve(c2, "fibre") == 10, "they have the same limits and reserves")
	c1.limits.stone = 99
	ok(Limits.limit(a, "stone") == 60, "and each town's settings are its own afterwards")
	# 7. the switch: off = every setting is ignored
	Limits.on = false
	ok(Limits.limit(a, "stone") == -1 and Limits.reserve(a, "fibre") == 0 and Limits.of(a).limits.is_empty() and Limits.limit({}, "furniture") == -1, "off: no limit, no reserve")
	r = Outposts.day(o, book, 100.0, 5)
	ok(int(r.made) > 0, "off: the outpost works whatever the stock")
	Limits.on = true
	# 8. the screen: the row for this town's settings, and the buttons
	Coin.reset()
	var home := Towns.open_book(Vector2(0, 0), "First", true)
	var other := Towns.open_book(Vector2(900, 0), "Second", true, home)
	Records.reset()
	Records.close(home, 1, {"stone": 5, "fibre": 3}, 0)
	Towns.active = home
	var ui := ProductionUI.new()
	root.add_child(ui)
	ui.build()
	ui.open("stone")
	var press := func(nm: String) -> bool:
		var but := ui.find_child(nm, true, false) as Button
		if but != null:
			but.pressed.emit()
		return but != null
	ok(ui.limits_row != null and ui.limits_row.get_node("LimitValue").text == "no limit", "stone has a limit row that starts at no limit")
	ok(press.call("LimitMore") and Limits.limit(Towns.book(home), "stone") == int(Limits.cfg.first) and ui.limits_row.get_node("LimitValue").text == str(int(Limits.cfg.first)), "pressing + sets the town's limit and shows it")
	ok(press.call("CopyLimits") and press.call("CopyAll"), "with two towns there is a copy button")
	ok(Limits.limit(Towns.book(other), "stone") == int(Limits.cfg.first), "it gives the other town the same limit")
	ui.open("fibre")
	ok(ui.limits_row.has_node("ReserveValue") and ui.limits_row.has_node("LimitValue"), "fibre has both a limit and a reserve")
	ok(press.call("ReserveMore") and Limits.reserve(Towns.book(home), "fibre") == int(Limits.cfg.reserve_step), "and + sets the reserve")
	ui.open("coin")
	ok(ui.limits_row == null, "coin has neither")
	Records.reset()
	print("Limits tests: %d checks, %d failed" % [checks, failed])
	quit(1 if failed > 0 else 0)
