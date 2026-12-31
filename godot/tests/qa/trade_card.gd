extends "res://tests/qa/dock_card.gd"
## TRADE1: the trading post's card with real clicks: wine asked for and no longer sold, sold and no longer asked for, the hold and the purse, no part of it off the screen; the Production screen and the need's reason say "the ship".
##   godot --path godot -- --play --plotdraw --askplots --qasave=late --qa=res://tests/qa/trade_card.gd [--out=<dir>] [--old: only the picture, in an older version]

func title() -> String:
	return "Trade card"


func parts() -> Array:
	return ["CARD"]


func box() -> Node:
	return f.picker_box.get_node_or_null("TradeCard")


func _CARD() -> void:
	var s := {}
	for x in f.services:
		if str(x.kind) == "trade_post" and not x.has("site"):
			s = x
	if s.is_empty():
		check(false, "the town has a trading post")
		return
	var tid := int(s.get("town", 0))
	var post := TradePost.of(Towns.book(tid))
	Towns.book(tid).purse = 100
	await pt._in_look(s.at, 70.0)
	for i in 12:
		if f.picker.visible:
			break
		await pt._in_click(pt._in_at((s.at as Vector2) + Vector2([0.0, 1.5, -1.5, 0.0, 0.0][i % 5], [0.0, 0.0, 0.0, 1.5, -1.5][i % 5])))
		await _frames(3)
	await _secs(1.0)
	if QA.has("old"):
		m.get_viewport().disable_3d = QA.has("bare")           # (the clicks go without the town behind them, the picture with it)
		await QA.snap(m, QA.arg("out", ".").path_join("trade-old.png"))
		return
	check(box() != null, "a click on the trading post opens its card")
	if box() == null:
		return
	var card = box()
	var view: Rect2 = m.get_viewport().get_visible_rect()
	check(view.encloses((card.get_child(0) as Control).get_global_rect()), "the whole card is on the screen (%s)" % (card.get_child(0) as Control).get_global_rect())
	var had := int(post.get("ship", -1))
	post["ship"] = 2                                           # SHIP1: these clicks need the ship that brings all
	post.export["wine"] = true
	card._look()
	await _frames(2)
	for i in 4:
		await press("ImportMore_wine")
	check(int(post.import.get("wine", 0)) == 20 and not post.export.has("wine"), "four clicks on + ask for 20 wine, and it is not sold any more")
	await press("ImportLess_wine")
	check(int(post.import.get("wine", 0)) == 15, "- takes five off")
	await press("Export_wine")
	check(post.export.has("wine") and not post.import.has("wine"), "a click on the price it brings sells it, and none is asked for")
	for g in ["wine", "wine", "wine", "wine", "oil", "lemons", "lemons"]:
		await press("ImportMore_" + g)
	card._look()
	check(int(card.D.cost) <= int(card.D.purse) and int(card.D.n) <= int(card.D.hold), "what comes costs %d of %d and fills %d of %d" % [card.D.cost, card.D.purse, card.D.n, card.D.hold])
	var t0 := Time.get_ticks_usec()
	for i in 20:
		card._look()
	print("  one look of the open card: %.2f ms" % ((Time.get_ticks_usec() - t0) / 20000.0))
	await _secs(1.0)
	if QA.has("bare"):
		await _frames(5)
	if QA.arg("out") != "":
		m.get_viewport().disable_3d = QA.has("bare")           # (the clicks go without the town behind them, the picture with it)
		await QA.snap(m, QA.arg("out", ".").path_join("trade-new.png"))
	# SHIP1: a small town's card: grey what no ship brings yet, with the ship that would
	check(had >= 0, "the town's ship is known: %s" % str(TradePost.ship_of(post).boat))
	post["ship"] = 0
	card._look()
	await _secs(0.5)
	for g in TradePost.cfg.import_order:
		var later: Node = card.find_child("Later_" + g, true, false)
		check((later != null) == (TradePost.ship_with(g) > 0) and (card.find_child("ImportMore_" + g, true, false) == null) == (later != null), "gozzo: %s is %s" % [g, "grey" if later != null else "for sale"])
	check(view.encloses((card.get_child(0) as Control).get_global_rect()), "the small town's card is on the screen")
	check(int(card.D.n) == 0 or card.D.goods.all(func(o): return int(o.brings) == 0 or bool(o.comes)), "nothing comes that this ship does not carry")
	if QA.arg("out") != "":
		await QA.snap(m, QA.arg("out", ".").path_join("trade-small.png"))
	post["ship"] = had
