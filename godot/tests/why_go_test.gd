extends SceneTree
## WHY2 (30 Dec 2026): how the first cause is said on the screen (scripts/cards/why_go.gd, data/why.json): every cause the finder can name has a plain short line, a click that this game knows, and says nothing it is not sure of.
##   godot --headless --path godot -s tests/why_go_test.gd
var n := 0
var fails := 0


## Just so much of the game as a line looks at.
class Town extends RefCounted:
	var services := []
	var plots := {"houses": []}
	var post := false                                          # TRADE1
	func has_trade_post(_tid: int) -> bool:
		return post
	func service_order() -> Array:
		return ["fountain", "cistern", "fish_stall", "wood_store", "shrine", "store_house", "olive_press", "lime_kiln", "mill", "bread_stall", "dock"]


func ok(yes: bool, what: String) -> void:
	print("Why go: %s %s" % ["ok:  " if yes else "WRONG:", what])
	n += 1
	fails += 0 if yes else 1


func say(f, cause: String, good := "", need := "", at = null, sure := true) -> Dictionary:
	return WhyGo.line(f, 0, {"cause": cause, "sure": sure, "good": good, "chain": [good], "at": at}, need)


func _init() -> void:
	Households.ready()
	Trades.ready()
	Uses.ready()
	Records.ready()
	FirstCause.ready()
	CardKit.ready()
	WhyGo.ready()
	NewTime.ready()
	Works.ready()
	var f := Town.new()
	var causes: Dictionary = WhyGo.cfg.causes
	ok(FirstCause.cfg.causes.keys().all(func(k): return causes.has(k)) and causes.size() == (FirstCause.cfg.causes as Dictionary).size() + 1 and causes.has("buy_it"), "every cause of the finder has its words, and no other (but buy_it, TRADE1): %d" % causes.size())
	var long := causes.keys().filter(func(k): return str(causes[k].words).split(" ").size() > 8 or str(causes[k].words).length() > 40)
	ok(long.is_empty(), "each fits on the card's small line: %s" % str(long))
	var odd := causes.keys().filter(func(k): return not str(causes[k].get("go", "")) in ["", "at", "place", "work", "good", "food", "coin", "lane", "well", "market", "dock", "trade"])
	ok(odd.is_empty(), "each click is one the game knows: %s" % str(odd))
	var gone := causes.keys().filter(func(k): return causes[k].has("place") and not Households.cfg.services.has(causes[k].place))
	ok(gone.is_empty() and (WhyGo.cfg.food_trades as Array).all(func(t): return Trades.cfg.trades.has(t)), "every building and work it names exists: %s" % str(gone))
	var open := []
	for k in causes:
		for need_good in [["fuel", "fuel"], ["food", "fish"], ["food2", "food"], ["faith", ""]]:
			var L := say(f, str(k), need_good[1], need_good[0], Vector2.ZERO)
			if str(L.get("words", "")).contains("{") or str(L.get("words", "")).contains("  ") or str(L.get("words", "")).contains(" 's"):
				open.append([k, need_good, L.words])
	ok(open.is_empty(), "no line is left with a gap in it: %s" % str(open))
	ok(say(f, "no_stall", "fuel", "fuel").words == "No wood store yet" and say(f, "no_stall", "fuel", "fuel").go == {"do": "place", "kind": "wood_store", "at": null}, "no wood store: %s" % str(say(f, "no_stall", "fuel", "fuel")))
	ok(say(f, "no_maker", "fuel", "fuel").words == "No woodcutter family yet" and say(f, "no_maker", "fuel", "fuel").go.use == "woodcutter", "nobody cuts wood: %s" % str(say(f, "no_maker", "fuel", "fuel")))
	ok(say(f, "no_maker", "fish", "food").words == "No fishing family yet" and WhyGo.button({"do": "work", "use": "quarry"}) == "Choose a quarry family", "families go by the names of the Functions menu")
	ok(say(f, "served", "", "food").words == "Bought: eaten at sunrise" and (say(f, "served", "", "food").go as Dictionary).is_empty(), "bought and not eaten yet: nothing to click")
	ok(say(f, "no_maker", "flour", "food").words == "No mill yet" and say(f, "no_maker", "flour", "food").go.kind == "mill", "the baker has no flour, and nobody mills: %s" % str(say(f, "no_maker", "flour", "food")))
	f.services = [{"kind": "fish_stall", "at": Vector2(5, 5), "town": 0}]
	ok(say(f, "no_seller", "fish", "food", Vector2(5, 5)).words == "Nobody sells at the fish stall" and say(f, "no_seller", "fish", "food", Vector2(5, 5)).go == {"do": "at", "at": Vector2(5, 5)}, "a stall nobody keeps: %s" % str(say(f, "no_seller", "fish", "food", Vector2(5, 5))))
	ok(say(f, "no_stall", "fuel", "fuel", null, false).is_empty() and WhyGo.line(f, 0, {}, "fuel").is_empty(), "not sure: it says nothing")
	ok(WhyGo.lacking({"stone": 1, "wood": 2}, {"wood": 2}) == ["stone"] and WhyGo.names(["stone", "wood"], {"stone": 1, "wood": 2}, {"wood": 1}) == "1 stone and 1 wood", "what is missing for a home: %s" % WhyGo.names(["stone", "wood"], {"stone": 1, "wood": 2}, {"wood": 1}))
	ok(WhyGo.lacking({"lime": 1}, {}, 15, 5) == ["coin", "lime"] and WhyGo.names(["coin", "lime"]) == "coin and lime", "and for a bigger house")
	ok(WhyGo.material(f, 0, "lime") == {"do": "place", "kind": "lime_kiln", "at": null}, "no lime: a kiln")
	f.plots.houses = [{"use": "quarry", "kind": "house", "town": 0, "m": Vector2(1, 2)}]
	ok(WhyGo.material(f, 0, "stone") == {"do": "at", "at": Vector2(1, 2)} and WhyGo.material(f, 1, "stone").do == "work", "no stone: the quarry family of this town, or a new one")
	# TRADE1: nobody makes it and no home is free for it, but the ship sells it
	TradePost.ready()
	Towns.ready()
	Towns.reset_books()
	Towns.books = {0: {"id": 0, "purse": 10, "stock": {}}}
	f.plots.houses = []
	ok(say(f, "no_maker", "wine", "osteria").go.do == "work", "no trading post: a winemaker is what is missing")
	f.post = true
	ok(say(f, "no_maker", "wine", "osteria") == {"cause": "buy_it", "words": "Buy wine from the ship", "go": {"do": "trade", "tid": 0}} or str(say(f, "no_maker", "wine", "osteria").words) == "Buy wine from the ship", "a trading post and no home for a winemaker: %s" % str(say(f, "no_maker", "wine", "osteria")))
	ok(say(f, "no_maker", "fish", "food").go.do == "work", "the ship sells no fish")
	TradePost.of(Towns.book(0)).import["wine"] = 5
	ok(say(f, "no_maker", "wine", "osteria").go.do == "work", "asked for already: a winemaker again")
	f.post = false
	# the list at the top
	var S := TownBar.stuck([{"words": "a", "at": Vector2.ONE, "reason": "no_workers"}, {"words": "a", "at": Vector2.ZERO}, {"words": "b", "go": {"do": "good", "good": "stone"}}, {"words": "c", "soft": true}])
	ok(S.size() == 2 and S[0].has("of") and S[1].go.good == "stone", "the list keeps what each line is about, each line once")
	ok(WhyGo.entry(f, 0, {"reason": "out_of_reach", "good": "wood", "id": "1,1", "at": Vector2.ONE}) == {"do": "place", "kind": "wood_store", "at": Vector2.ONE}, "nothing takes the woodcutter's wood: a wood store in hand")
	f.services.append({"kind": "wood_store", "at": Vector2(50, 50), "town": 0})
	ok(WhyGo.entry(f, 0, {"reason": "out_of_reach", "good": "wood", "id": "1,1", "at": Vector2.ONE}).do == "at", "one stands, but too far: the camera goes to the woodcutter")
	ok(str(Trades.cfg.goods.wood.place) == str(Households.cfg.services.wood_store.name), "the list calls the wood store what the Build menu calls it")
	print("why_go_test: %d checks, %d failed" % [n, fails])
	quit(0 if fails == 0 else 1)
