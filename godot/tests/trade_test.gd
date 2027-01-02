extends "res://tests/boats_live_test.gd"
## TRADE1: what a town cannot make yet, it can buy (scripts/trade_post.gd, boats_live.gd). The prices leave no way to earn by buying and selling round in a circle; a good is bought or sold, never both; whole coin; the ship
## brings no more than is missing after what lies here and what the makers here can make; what it lands goes by way of a store house to the stall, straight to the stall while no store has room, and stays on the quay else;
## no crate is lost, in the middle of a trip and after saving; a town that asks for nothing gets nothing.
##   godot --headless --path . -s tests/trade_test.gd


func _init() -> void:
	for C in [Trades, Records, NewTime, RealCarry, LiveFish, Carrying, Origins, Routes, TradePost, Voyages, Outposts, SeaSpeed, Haul, Calm, Households, StoreRules]:
		C.ready()
	Towns.ready()
	NewTime.on = true
	RealCarry.on = true
	_prices()
	_one_way()
	_basket()
	_quay()
	_ships()
	print("Trade tests: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)


func _prices() -> void:
	var G: Dictionary = TradePost.cfg.goods
	for g in G:
		if G[g].has("buy"):
			ok(float(G[g].buy) == floorf(float(G[g].buy)) and int(G[g].buy) >= 1, "%s is bought for whole coin" % g)
			ok((TradePost.cfg.import_order as Array).has(g), "%s has a price, so it can be asked for" % g)
			if G[g].has("sell"):
				ok(float(G[g].buy) > float(G[g].sell), "%s: buying it (%s) costs more than selling it brings (%s): nothing to earn in a circle, in one town or by way of another" % [g, str(G[g].buy), str(G[g].sell)])
	for g in TradePost.cfg.import_order:
		ok(G[g].has("buy"), "%s in the list has a price" % g)
	for g in ["lemons", "wine", "oil", "pottery", "clothing", "furniture"]:
		ok(TradePost.can_import(g) and float(G[g].buy) >= 2.5 * float(G[g].sell), "%s can be bought, at about three times its price here" % g)


func _one_way() -> void:
	var book := {"id": 0, "purse": 100, "stock": {}}
	var post := TradePost.of(book)
	TradePost.toggle_export(post, "wine")
	post.waiting["wine"] = 7
	TradePost.change_import(post, "wine", 2)
	ok(post.import.has("wine") and not post.export.has("wine") and not post.waiting.has("wine"), "wine asked for is no longer sold")
	TradePost.toggle_export(post, "wine")
	ok(post.export.has("wine") and not post.import.has("wine"), "wine sold is no longer asked for")


func _basket() -> void:
	var post := TradePost.blank()
	post.import = {"wine": 10, "grain": 5, "oil": 30}
	ok(TradePost.basket(post, 1000) == {"grain": 5, "wine": 10, "oil": 25}, "in the order of the list, up to the hold")
	ok(TradePost.basket(post, 1000, {"wine": 4, "oil": 99}) == {"grain": 5, "wine": 6}, "less what is not needed")
	ok(TradePost.basket(post, 13) == {"grain": 5, "wine": 2}, "whole coin only, never more than the purse holds: %s" % str(TradePost.basket(post, 13)))
	ok(TradePost.basket(TradePost.blank(), 1000).is_empty(), "nothing asked for, nothing bought")
	var book := {"id": 0, "purse": 13, "stock": {}, "post": post}
	var got := {}
	var r := TradePost.visit(book, {}, func(g, n): got[g] = n)
	ok(got == {"grain": 5, "wine": 2} and int(book.purse) == 2 and int(r.spent) == 11 and (r.no_coin as Dictionary) == {"wine": 8, "oil": 25}, "the visit does the same, and says what the purse did not reach for: %s" % str(r))
	# what lies here and what is made here
	setup()
	var P := TradePost.of(Towns.book(0))
	P.import = {"wine": 20, "grain": 10}
	ok(BoatsLive.not_needed(0, {}) == {"wine": 0}, "an empty town needs all of it")
	give(0, "wine", 6)
	var works := {"makers": [{"good": "wine", "stored": false, "n": 1, "made": 2, "can": 7}]}
	ok(int(BoatsLive.not_needed(0, {}).wine) == 6, "what lies in the town is not bought again")
	works["buys"] = {"wine": [[20.0, 1, "a", 9], [25.0, 2, "a", 9], [20.0, 1, "b", 3]]}
	ok(20 - int(BoatsLive.not_needed(0, works).wine) == (12 - 7) * int(TradePost.cfg.ship.every_days) - 6, "twelve want it, the makers here can make seven: the ship brings only what they fall short by, less the six that lie here: %s" % str(BoatsLive.not_needed(0, works)))
	works.makers[0].can = 12
	works.makers[0].made = 0
	ok(int(BoatsLive.not_needed(0, works).wine) == 20, "they can make enough, also when they rest today: the ship brings none")
	BoatsLive.land(f, 0, "grain", 4, "ship_in")
	ok(int(BoatsLive.not_needed(0, {}).get("grain", 0)) == 0, "grain, salt and stone come as asked, as before")


## The osteria stands further from the quay than the store house (or nearer), with four families that ask for wine. Two calls of the ship.
func _quay() -> void:
	for how in ["store", "near", "full", "no store"]:
		setup()
		f.services = [{"kind": "store", "town": 0, "at": Vector2(60, 40)}, {"kind": "store", "town": 1, "at": Vector2(540, 10)}, {"kind": "osteria", "town": 0, "at": Vector2(80, 40) if how == "near" else Vector2(10, 40)}]
		if how == "no store":
			f.services[0].kind = "nothing"
		for i in 4:
			f.plots.houses.append({"id": "a%d" % i, "town": 0, "m": Vector2(12 + i, 60), "families": 1})
		f.trade_by[0] = {"goods": {"wine": {"left": 0}}, "makers": [], "stalls": [{"service": 1, "good": "wine", "staffed": true, "seller": "a0"}]}
		var b := Towns.book(0)
		TradePost.change_import(TradePost.of(b), "wine", 2)
		var T: Dictionary = LiveFish.towns[0]
		LiveFish.set_plan(T, _plan(how))
		var ways := {}
		var saved := false
		BoatsLive.land(f, 0, "wine", 10, "ship_in")
		var purse := int(b.purse)
		for i in range(250, 1051):
			var h := i / 50.0
			LiveFish.advance(T, h)
			BoatsLive.after(f, 0, T, b)
			for ld in T.loads:
				if str(ld.who) != "shopper" and LiveFish._sum(ld.items) > 0:
					ways["%s>%s" % [str(ld.from).get_slice(":", 0), str(ld.to).get_slice(":", 0)]] = true
			ok(LiveFish.balance(T).ok, "%s, %.1f h: every crate is somewhere" % [how, h])
			if not saved and T.loads.any(func(ld): return str(ld.get("from", "")).begins_with("quay:")):   # saved and loaded in the middle of a trip from the quay
				saved = true
				var plan: Dictionary = T.plan
				T = str_to_var(var_to_str(T))
				LiveFish.towns[0] = T
				LiveFish.set_plan(T, plan)
		var stall := LiveFish.held_food(T, "stall:2", "wine")
		var drunk := (T.get("bought", {}).get("wine", {}) as Dictionary).size()
		ok(saved, "%s: there was a trip from the quay to save in" % how)
		ok(drunk == 4, "%s: the four families that ask for wine have it (%d); ways %s" % [how, drunk, str(ways.keys())])
		match how:
			"store":
				ok(ways.has("quay>store") and ways.has("store>stall") and not ways.has("quay>stall"), "from the quay to the store house, and from there to the osteria: %s" % str(ways.keys()))
			"near":
				ok(ways.has("quay>stall") and ways.has("quay>store"), "an osteria nearer than the store house gets what it needs first, the rest goes to the store: %s" % str(ways.keys()))
			"full":
				ok(ways.has("quay>stall") and not ways.has("quay>store"), "no store has room: straight to the osteria, as much as a day: %s" % str(ways.keys()))
				ok(LiveFish.held_food(T, BoatsLive.key_at(f.quay[0]), "wine") > 0, "and the rest waits on the quay")
			"no store":
				ok(ways.has("quay>stall"), "a town without a store house: straight to the osteria")
		ok(int(T.told.get("wine", {}).get("ship_in", 0)) == 10 and not (b.get("landed", {}) as Dictionary).has("wine"), "%s: written down as bought from the ship" % how)
		ok(int(b.purse) == purse, "carrying costs nothing (%d on the stall)" % stall)


func _plan(how: String) -> Dictionary:
	var P := {"landings": [], "links": [], "shoppers": [], "carriers": {"mule": 1, "cart": 0, "porter": 5}, "places": ["store:0", "stall:2"] if how != "no store" else ["stall:2"], "fallback": {},
		"buys": {"wine": range(4).map(func(i): return [20.0, "a%d" % i, 1, ["stall:2"]])}}
	var way := func(a, b): return (a as Vector2).distance_to(b)
	var stores := [["store:0", f.services[0].at]] if how != "no store" else []
	if how != "no store":
		P.links.append({"from": "store:0", "to": "stall:2", "eff": way.call(f.services[0].at, f.services[2].at), "goods": ["wine"], "cart": false})
	if how == "full":
		P["stores"] = {"store:0": {"most": 0, "range": {}, "never": {}, "first": {}, "goods": {}}}
	StockLive.plan(LiveFish.towns[0], f.trade_by[0], P, Towns.book(0).stock, {}, {}, stores, [], f.quay[0], f.quay[0] + Vector2(0, 80), way, func(_h, _g): return "", func(n): return n)
	BoatsLive.plan(f, 0, f.trade_by[0], P, stores, way)
	return P


## SHIP1: a town of 5, one of 15 and one of 45 families each get their own ship and list; too little water keeps the bigger one away; a ship that has called stays until the town has clearly shrunk.
func _ships() -> void:
	var K: Array = TradePost.cfg.ships.kinds
	var seen := {}
	for k in K:
		for g in k.goods:
			ok(TradePost.can_import(g) and not seen.has(g), "%s comes with one ship and can be bought" % g)
			seen[g] = true
	for g in TradePost.cfg.import_order:
		ok(seen.has(g), "%s comes with some ship" % g)
	var want := {5: "gozzo", 15: "tartana", 45: "leudo"}
	for n in want:
		var book := {"id": 0, "purse": 100000, "stock": {}}
		var post := TradePost.of(book)
		post["ship"] = TradePost.ship_for(n, 99.0)
		ok(str(TradePost.ship_of(post).boat) == want[n], "%d families: a %s calls" % [n, want[n]])
		for g in TradePost.cfg.import_order:
			post.import = {g: 5}
			ok(TradePost.basket(post, 100000).has(g) == (TradePost.ship_with(g) <= int(post.ship)), "%d families: %s comes only with its ship" % [n, g])
	ok(TradePost.ship_for(45, Routes.depth_need("tartana")) == 1 and TradePost.ship_for(45, 0.0) == 0, "no deep berth, no big ship")
	ok(TradePost.ship_for(9, 99.0, 1) == 1 and TradePost.ship_for(8, 99.0, 1) == 0 and TradePost.ship_for(11, 99.0, 0) == 0, "a ship that called stays above three quarters")
	ok(TradePost.ship_for(30, 99.0, 2) == 2 and TradePost.ship_for(29, 99.0, 2) == 1, "and so does the biggest")
	ok(TradePost.brings({}, "luxuries"), "a post nobody has looked at yet has the biggest ship")
