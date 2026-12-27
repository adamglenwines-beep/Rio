extends SceneTree
## M1: stone remembers where it came from, through stores, boats and building sites.
##   godot --headless --path godot --script res://tests/origins_test.gd

const T := preload("res://scripts/trades.gd")
const H := preload("res://scripts/households.gd")
const R := preload("res://scripts/routes.gd")
const V := preload("res://scripts/voyages.gd")
const F := preload("res://scripts/founding.gd")
var checks := 0
var failed := 0


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		failed += 1
		print("FAILED: ", what)


func _initialize() -> void:
	Origins.ready()
	Origins.on = true
	T.ready()
	R.ready()
	Haul.ready()
	Haul.on = false
	var S: Dictionary = Origins.cfg
	# 1. the kinds are data
	for k in ["capraia", "giannutri", "palmaria", "portoro", "slate", "plain"]:
		ok(S.kinds.has(k) and S.kinds[k].has("name") and (S.kinds[k].colour as Array).size() == 3, "the kind '%s' has a name and a colour" % k)
	ok(bool(S.kinds.portoro.get("rare", false)) and bool(S.kinds.slate.get("roof", false)), "Portoro is rare; slate can roof a house")
	ok(Origins.of_island("capraia") == "capraia" and Origins.of_island("giannutri") == "giannutri" and Origins.of_island("palmaria") == "palmaria" and Origins.of_island("atlantis") == "plain", "each island has its own stone")
	var isles := {}
	for n in ["capraia", "giannutri", "palmaria"]:
		var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/islands/%s.json" % n))
		for r in d.resources:
			if r.has("origin"):
				isles[str(r.origin)] = n
				ok(str(r.kind) == "stone" and S.kinds.has(str(r.origin)), "%s's spot '%s' is a stone spot of a known kind" % [n, str(r.name)])
	ok(isles.get("portoro", "") == "palmaria" and isles.has("slate") and isles.size() == 2, "Portoro is quarried on Palmaria; one island has a slate quarry (%s)" % str(isles.get("slate", "none")))
	# 2. a heap: shares, odd pieces, settling
	var h := {"capraia": 30, "portoro": 10}
	var got := Origins.take(h, 8)
	ok(got == {"capraia": 6, "portoro": 2} and h == {"capraia": 24, "portoro": 8}, "8 taken from 30 dark + 10 Portoro: 6 and 2")
	got = Origins.take(h, 1)
	ok(got == {"capraia": 1}, "an odd piece comes off the biggest heap")
	got = Origins.take({"slate": 3}, 10)
	ok(Origins.total(got) == 3, "no more can be taken than there is")
	var m := {"capraia": 5}
	Origins.settle(m, 9, "giannutri")
	ok(m == {"capraia": 5, "giannutri": 4}, "stone nobody accounted for is the town's own")
	Origins.settle(m, 3, "giannutri")
	ok(Origins.total(m) == 3, "stone that went unaccounted is taken off by share")
	ok(Origins.main({"capraia": 4, "portoro": 5}) == "portoro" and Origins.main({}) == "", "the main origin of a heap")
	ok(Origins.roofing({"slate": 7, "capraia": 9}) == 7, "7 pieces can roof")
	ok(Origins.words({"capraia": 40, "portoro": 3}) == "40 Capraia dark stone, 3 Portoro", "in words: %s" % Origins.words({"capraia": 40, "portoro": 3}))
	# 3. the quarry: the island's rock, a special spot, a rare kind
	ok(Origins.quarried("", "capraia", 0) == "capraia" and Origins.quarried("slate", "giannutri", 0) == "slate", "ordinary rock is the island's; a slate spot gives slate")
	var port := 0
	for i in 40:
		port += 1 if Origins.quarried("portoro", "palmaria", i) == "portoro" else 0
	ok(port == 40 / int(S.rare_every) and Origins.quarried("portoro", "palmaria", 0) == "palmaria", "at the Portoro quarry one piece in %d is Portoro (%d of 40), the rest Palmaria grey" % [int(S.rare_every), port])
	# 4. through a store house and the town's stock
	Coin.reset()
	var b := Towns.book()
	b["stone_origin"] = "capraia"
	var hh = H.new()
	var pts := []
	var ys := []
	for i in 200:
		pts.append(Vector2(i, 0.0))
		ys.append(0.0)
	var town := {"lanes": [{"pts": pts, "ys": ys}], "houses": [{"id": "q", "at": Vector2(10, 4), "y": 0.0, "home_floors": 3, "function": "quarry"}],
		"services": [{"kind": "store_house", "at": Vector2(20, -3), "y": 0.0}], "stock": b.stock}
	var w: Dictionary = T.work(town, hh)
	T.day(w, int(b.id))
	Origins.settle_book(b)
	var q3 := 3 * int(T.cfg.trades.quarry.yield)
	ok(int(b.stock.stone) == q3 and Origins.heap(b) == {"capraia": q3}, "a day's stone goes through the store house into the stock as Capraia dark stone (%d)" % q3)
	Origins.gain(b, "portoro", 4)
	b.stock["stone"] = int(b.stock.stone) + 4
	ok(Origins.total(Origins.heap(b)) == int(b.stock.stone), "the heap adds up to the stock (%d)" % int(b.stock.stone))
	# 5. a placed building is of the stone most of its stone was
	b.purse = 1000
	b.stock["stone"] = 20
	b["stone_from"] = {"capraia": 2, "slate": 18}
	var need := Coin.cost_stone("chapel")
	ok(need > 0 and Coin.pay("chapel") and Coin.last_stone == "slate" and Origins.total(Origins.heap(b)) == 20 - need and int(b.stock.stone) == 20 - need, "a chapel paid from 18 slate + 2 dark is a slate chapel; %d pieces are gone from both counts" % need)
	ok(Coin.pay("fish_stall") and Coin.last_stone == "", "a building that takes no stone has none")
	# 6. by boat route: the load keeps its mix
	R.reset()
	var a2 := {"id": 0, "purse": 50, "stock": {"stone": 46}, "stone_from": {"capraia": 30, "portoro": 16}, "stone_origin": "capraia"}
	var b2 := {"id": 1, "purse": 0, "stock": {"stone": 5}, "stone_origin": "giannutri"}
	R.add(0, 1, "stone", "tartana", {0: true, 1: true})
	var hold := int(R.cfg.boats.tartana.hold)
	var trips: Array = R.day({0: a2, 1: b2}, {0: {}, 1: {}})
	var sent := int(trips[0].units)
	ok(sent == hold and Origins.total(R.list[0].stone_from) == sent and int(R.list[0].stone_from.get("portoro", 0)) > 0, "a boat's %d stone is a mix (%s)" % [sent, Origins.words(R.list[0].stone_from)])
	ok(Origins.total(Origins.heap(a2)) == int(a2.stock.stone) and Origins.total(Origins.heap(b2)) == int(b2.stock.stone), "both towns' heaps add up after the trip")
	ok(int(b2.stone_from.get("giannutri", 0)) == 5 and int(b2.stone_from.get("portoro", 0)) == int(R.list[0].stone_from.portoro) and int(b2.stone_from.get("capraia", 0)) == int(R.list[0].stone_from.capraia), "the receiving town has its own 5 limestone and what the boat brought (%s)" % Origins.words(b2.stone_from))
	# 7. by founding boat, to a building site, and the rest into the new town
	V.ready()
	V.reset()
	var fb := {"id": 0, "purse": 500, "stock": {"stone": 40, "wood": 10}, "stone_from": {"capraia": 30, "slate": 10}, "stone_origin": "capraia", "food": 0}
	var made: Dictionary = V.sail(0, fb, "leudo", {"stone": 8, "wood": 2, "coin": 50, "food": 6}, 2, 3, Vector2(0, 0), Vector2(300, 0), Vector2(310, 0))
	ok(made.why == "" and Origins.total(made.voyage.stone_from) == 8 and Origins.total(Origins.heap(fb)) == 32, "8 stone aboard a founding boat (%s); 32 left at home" % Origins.words(made.voyage.get("stone_from", {})))
	var site := F.new_site()
	var nb := {"id": 1, "purse": 0, "stock": {}, "stone_origin": "giannutri", "food": 0}
	var landed := []
	for d in 10:
		landed += V.day()
	var unl: Dictionary = V.unload(landed[0], site, {"stone": 6, "coin": 50}, nb)
	ok(int(unl.stone) == 6 and Origins.total(Origins.heap(site)) == 6 and int(site.stone) == 6, "the building site gets 6 and knows what they are (%s)" % Origins.words(Origins.heap(site)))
	ok(int(nb.stock.stone) == 2 and Origins.total(Origins.heap(nb)) == 2, "the other 2 go into the new town's stock with their origin (%s)" % Origins.words(Origins.heap(nb)))
	var all := Origins.heap(site).duplicate()
	Origins.pour(Origins.heap(nb), all)
	ok(all == made.voyage.stone_from, "nothing changed on the way")
	# 8. an outpost's stone is of its own quarry
	Outposts.ready()
	var o := Outposts.blank(0, "stone")
	o["island"] = "palmaria"
	o["origin"] = "portoro"
	var ob := {"id": 0, "purse": 100, "stock": {}, "stone_origin": "capraia"}
	var r := Outposts.day(o, ob, 200.0, 5)
	ok(int(r.made) > 0 and Origins.total(Origins.heap(ob)) == int(ob.stock.stone) and int(ob.stone_from.get("palmaria", 0)) > 0 and not ob.stone_from.has("capraia"), "a camp at the Portoro quarry brings home %s" % Origins.words(Origins.heap(ob)))
	for d in 6:
		Outposts.day(o, ob, 200.0, 5)
	ok(int(ob.stone_from.get("portoro", 0)) == int(ob.stock.stone) / int(S.rare_every), "after a week one piece in %d of its stone is Portoro (%s)" % [int(S.rare_every), Origins.words(Origins.heap(ob))])
	# 9. switched off: nothing is tracked, nothing breaks
	Origins.on = false
	var c2 := {"id": 0, "purse": 50, "stock": {"stone": 46}}
	ok(Origins.spend(c2, 5).is_empty() and not c2.has("stone_from"), "'Stone origins: off': no heap is kept")
	Origins.on = true
	# 10. M2: what a building shows
	var dark := Origins.tint("capraia", 1.0)
	var pale := Origins.tint("giannutri", 1.0)
	ok(dark.r < 0.7 and pale.r > 1.2 and Origins.tint("plain", 1.0).is_equal_approx(Color(1, 1, 1)) and Origins.tint("capraia", 0.0).is_equal_approx(Color(1, 1, 1)), "Capraia stone darkens a wall, Giannutri limestone lightens it, plain stone and a mix of 0 change nothing")
	var gg := Origins.colour("gorgona")                         # N43 (Adam, 27 Dec 2026: "looks unnatural"): grey with a breath of green
	ok(gg.g > gg.r and gg.g > gg.b and gg.g < maxf(gg.r, gg.b) * 1.07, "Gorgona's stone is grey, a little greener than grey and no more (%.3f %.3f %.3f)" % [gg.r, gg.g, gg.b])
	var tb := {"id": 0, "stock": {"stone": 10}, "stone_from": {"capraia": 10}}
	ok(Origins.roof_for(tb) == "tile", "a town with no slate roofs in tiles")
	tb.stone_from = {"capraia": 9, "slate": 1}
	ok(Origins.roof_for(tb) == "slate", "a town holding slate roofs in slate")
	Origins.on = false
	ok(Origins.roof_for(tb) == "tile", "with stone origins off, tiles everywhere")
	Origins.on = true
	# X2: Portoro as a luxury stone: the grand church, and the town's own count
	Towns.reset_books()
	var lb: Dictionary = Towns.book()
	lb.purse = 1000
	lb.stock["stone"] = 40
	lb["stone_from"] = {"capraia": 38, "portoro": 2}
	var lux_need := Origins.luxury_for("church")
	ok(lux_need == 3 and Origins.luxury_for("church_rustic") == 0 and Origins.luxury_for("chapel") == 0, "three pieces of the grand church's stone must be Portoro; the rustic church and the chapel ask for none")
	ok(Origins.luxury_held(lb) == 2, "the town knows how much Portoro it holds")
	ok(Coin.cannot_afford("church").contains("Portoro") and Coin.price("church").contains("(3 Portoro)"), "with two pieces the church is refused, and the price says what it takes")
	ok(Coin.cannot_afford("church_rustic") == "", "the rustic church is not held up")
	lb.stone_from = {"capraia": 35, "portoro": 5}
	ok(Coin.cannot_afford("church") == "" and Coin.pay("church"), "with five pieces it can be built")
	ok(int(lb.stock.stone) == 40 - Coin.cost_stone("church") and Origins.luxury_held(lb) == 2 and Origins.total(Origins.heap(lb)) == int(lb.stock.stone), "its price in stone is unchanged, three of the Portoro went into it, and the heap still adds up")
	ok(Origins.take_of(lb, "portoro", 9) == 2 and Origins.luxury_held(lb) == 0, "taking more Portoro than there is takes what there is")
	Origins.cfg.luxury.on = false
	lb.stock["stone"] = 40
	lb.stone_from = {"capraia": 40}
	ok(Origins.luxury_for("church") == 0 and Coin.cannot_afford("church") == "" and not Coin.price("church").contains("Portoro"), "'Portoro for the fountain and church' off: the church asks for none")
	Origins.cfg.luxury.on = true
	Towns.reset_books()
	print("Origin tests: %d checks, %d failed" % [checks, failed])
	quit(1 if failed > 0 else 0)
