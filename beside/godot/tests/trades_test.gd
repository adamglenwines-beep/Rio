extends SceneTree
## Tests for the trade rules (scripts/trades.gd): fishing and the fish stall. Run from the repo root:
##   godot --headless --path godot -s tests/trades_test.gd

const T := preload("res://scripts/trades.gd")
const H := preload("res://scripts/households.gd")
var fails := 0
var checks := 0


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("FAIL: ", what)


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


func fam(list: Array, id: String, floor := 0) -> Dictionary:
	for f in list:
		if f.house == id and f.floor == floor:
			return f
	return {}


func _init() -> void:
	load("res://scripts/trades.gd").quiet_own_off = true   # F1 (v1.211): these checks hold the numbers of the rule before it (a fishing family's own food comes out of its catch); the new rule has tests/quiet_own_test.gd
	T.ready()
	H.ready()
	var F: Dictionary = T.cfg.trades.fishing
	var feeds := int(F.feeds)
	var food_reach := float(H.cfg.needs.food.reach)
	var hh = H.new()

	# 1. who may fish: only near the shore
	ok(T.can("fishing", float(F.shore_within) - 1.0) == "", "a house near the shore can fish")
	ok(T.can("fishing", float(F.shore_within) + 1.0) != "", "a house far from the shore cannot")
	ok(T.can("fishing", INF) != "", "no sea, no fishing")
	ok(T.can("home", INF) == "", "any house can be a plain home")

	# 2. a fishing family eats its own catch, with no stall anywhere
	var town := {"lanes": [lane(0, 900)], "houses": [house("fish", 10, "fishing"), house("a", 20)], "services": []}
	var w: Dictionary = T.work(town, hh)
	ok(w.fed.has("fish/0") and not w.fed.has("a/0"), "the fishing family is fed by its own catch; the neighbour is not (nothing is sold house to house)")
	ok(w.caught == feeds and w.no_stall == feeds - 1, "the rest of the catch has nowhere to go")
	ok(int(w.boats.fish) == 1 and w.jobs.fish == str(F.job), "one boat, and the job shows")

	# 3. a stall with no seller sells nothing
	town.houses = [house("fish", 10, "fishing")]
	town.services = [svc("fish_stall", 30)]
	town.houses.append(house("f2", 14, "fishing"))
	w = T.work(town, hh)
	ok(w.stalls.size() == 1 and w.stalls[0].seller == "" and w.stalls[0].stock == 2 * (feeds - 1), "fish reaches the stall, but nobody is there to sell it")
	ok(w.sold == 0, "no seller, no sales")

	# 4. a plain home in reach staffs the stall; then it sells, nearest first, until the fish runs out
	town.houses = [house("fish", 10, "fishing")]
	for i in feeds + 1:
		town.houses.append(house("h%d" % i, 30 + i * 8))
	w = T.work(town, hh)
	ok(w.stalls[0].seller == "h0", "the nearest plain home gives the seller")
	ok(w.jobs.get("h0", "") == str(T.cfg.stalls.fish_stall.job), "that house's job is market seller")
	ok(w.sold == feeds - 1 and w.left == 0, "one fishing family feeds %d: itself and %d more" % [feeds, feeds - 1])
	var fed_far: bool = w.fed.has("h%d/0" % feeds) or w.fed.has("h%d/0" % (feeds - 1))
	ok(not fed_far, "the furthest families go without when the fish runs out")
	ok(w.fed.has("h0/0") and w.fed.has("h1/0"), "the nearest are served first")

	# 5. each family floor in a fishing house is another fisher and another boat
	town.houses[0] = house("fish", 10, "fishing", 2)
	w = T.work(town, hh)
	ok(int(w.boats.fish) == 2 and w.caught == 2 * feeds, "two family floors: two boats, twice the catch")
	ok(w.fed.has("fish/0") and w.fed.has("fish/1"), "both fishing families eat their own catch")
	ok(w.sold == mini(feeds + 1, 2 * (feeds - 1)), "and now there is enough for the whole lane")

	# 6. reach is strict: a family beyond food reach of the stall is not fed, whatever the stock
	town.houses = [house("fish", 10, "fishing", 2), house("seller", 30), house("far", 30 + int(food_reach) + 40)]
	w = T.work(town, hh)
	ok(w.fed.has("seller/0") and not w.fed.has("far/0"), "nobody walks across the map for fish")
	ok(w.left > 0, "the fish they could not reach is left over")

	# 7. carrying reach: a fishing house too far from any stall sells nothing
	town.houses = [house("fish", 30 + int(float(F.carry_reach)) + 60, "fishing"), house("seller", 30), house("b", 40)]
	w = T.work(town, hh)
	ok(w.carried == 0 and w.no_stall == feeds - 1 and not w.fed.has("b/0"), "the catch is not carried further than carrying reach")

	# 8. a seller comes only from a house with no function, and one house staffs one stall
	town.houses = [house("fish", 10, "fishing"), house("f2", 20, "fishing")]
	w = T.work(town, hh)
	ok(w.stalls[0].seller == "", "a fishing house does not staff the stall")
	town.houses.append(house("plain", 36))
	town.services.append(svc("fish_stall", 44))
	w = T.work(town, hh)
	var sellers := 0
	for st in w.stalls:
		if st.seller != "":
			sellers += 1
	ok(sellers == 1, "one plain home staffs one stall, not two")

	# 9. the households see it: food is met by supply, not by a stall merely standing near
	town = {"lanes": [lane(0, 900)], "houses": [house("fish", 10, "fishing"), house("h0", 30), house("h1", 38)],
		"services": [svc("fish_stall", 30), svc("fountain", 20), svc("shrine", 24), svc("wood_store", 28)]}
	w = T.work(town, hh)
	town["supply"] = {"food": w.fed}
	var fams: Array = hh.evaluate(town)
	ok(fam(fams, "fish").needs.food.met and fam(fams, "h0").needs.food.met and fam(fams, "h1").needs.food.met, "fishers, seller and neighbour all have food")
	town.houses = [house("h0", 30), house("h1", 38)]
	w = T.work(town, hh)
	town["supply"] = {"food": w.fed}
	fams = hh.evaluate(town)
	ok(not fam(fams, "h0").needs.food.met, "a stall with no fish feeds nobody, though it stands in reach")
	town.erase("supply")
	fams = hh.evaluate(town)
	ok(fam(fams, "h0").needs.food.met, "without the supply rules a stall in reach still counts (the old test towns)")

	# 10. colours: every fishing house is a red, each a little different; plain homes are pale
	var reds := 0
	var differ := {}
	for s in 40:
		var c: Color = T.colour("fishing", s).tint
		if c.r > c.g * 1.4 and c.r > c.b * 1.4:
			reds += 1
		differ[c.to_html()] = true
		var p: Color = T.colour("home", s).tint
	ok(reds == 40, "all fishing houses are red")
	ok(differ.size() > 30, "and of differing shades")
	ok(T.colour("shop", 3).is_empty(), "a function without a colour of its own leaves the palette alone")
	# V1: neighbours differ, and every trade has a colour of its own
	var same := 0
	for sd in 200:
		var first: Dictionary = T.colour("fishing", sd)
		if int(T.colour("fishing", sd + 1000, int(first.shade)).shade) == int(first.shade):
			same += 1
	ok(same == 0, "a house never takes the shade of its neighbour of the same trade (%d of 200 did)" % same)
	ok(int(T.colour("fishing", 5, -1).shade) == int(T.colour("fishing", 5).shade), "with no neighbour the shade is the house's own, as before")
	var keys := {}
	var close := []
	for fn in T.cfg.trades:
		if fn == "about":
			continue
		if not T.cfg.colours.has(fn):
			close.append("%s has no colour" % fn)
			continue
		var kc: Color = T.key_colour(fn)
		for other in keys:
			var oc: Color = keys[other]
			if Vector3(kc.r - oc.r, kc.g - oc.g, kc.b - oc.b).length() < 0.12:
				close.append("%s and %s" % [fn, other])
		keys[fn] = kc
	ok(close.is_empty(), "every trade has a wall colour, and no two trades' colours are near enough to confuse: %s" % str(close))
	ok(T.key_colour("no_such_trade") == Color(0.6, 0.6, 0.6), "a function with no colour gets grey in the key")

	# A1: woodcutters, the wood store, quarry families
	var W: Dictionary = T.cfg.trades.woodcutter
	var Q: Dictionary = T.cfg.trades.quarry
	ok(T.can("woodcutter", INF, {"woods": float(W.near_within) - 1.0}) == "", "a house near the woods can be a woodcutter's")
	ok(T.can("woodcutter", INF, {"woods": float(W.near_within) + 1.0}) != "", "a house far from the woods cannot")
	ok(T.can("woodcutter", 5.0, {}) != "", "no woods on the ground, no woodcutter")
	ok(T.can("quarry", INF, {"stone": float(Q.near_within) - 1.0}) == "" and T.can("quarry", INF, {"stone": float(Q.near_within) + 1.0}) != "", "a quarry family only near a stone spot")
	ok(T.can("fishing", float(F.shore_within) - 1.0, {}) == "", "fishing does not ask for woods or stone")
	ok(T.supplies("woodcutter", {"woods": 0.0}) == int(W.feeds), "a woodcutter in the woods warms the full number")
	ok(T.supplies("woodcutter", {"woods": float(W.near_within)}) == int(W.least), "at the far limit it warms the least")
	var mid := T.supplies("woodcutter", {"woods": (float(W.full_within) + float(W.near_within)) * 0.5})
	ok(mid < int(W.feeds) and mid > int(W.least), "half way it is in between")
	var wc := house("wc", 10, "woodcutter")
	wc["near"] = {"woods": 0.0}
	var town2 := {"lanes": [lane(0, 900)], "houses": [wc, house("a", 20), house("b", 30)], "services": []}
	var w2: Dictionary = T.work(town2, hh)
	ok(w2.supplied.fuel.has("wc/0") and not w2.supplied.fuel.has("a/0"), "with no wood store only the woodcutter is warm")
	ok(int(w2.goods.wood.no_stall) == int(W.feeds) - 1, "the rest of its wood has nowhere to go")
	town2.services = [svc("wood_store", 15)]
	w2 = T.work(town2, hh)
	ok(w2.supplied.fuel.has("a/0") and w2.supplied.fuel.has("b/0"), "with a wood store the neighbours are warm, and it needs no seller")
	ok(int(w2.goods.wood.sold) == 2 and int(w2.goods.wood.left) == int(W.feeds) - 3, "the store holds what was not taken")
	ok(not w2.fed.has("a/0"), "wood is not food")
	var many := [wc]
	for i in int(W.feeds) + 3:
		many.append(house("n%d" % i, 20 + i * 2))
	w2 = T.work({"lanes": [lane(0, 900)], "houses": many, "services": [svc("wood_store", 15)]}, hh)
	ok((w2.supplied.fuel as Dictionary).size() == int(W.feeds), "one woodcutter family warms no more than its number")
	var far_wc := house("wc", 10, "woodcutter")
	far_wc["near"] = {"woods": float(W.near_within)}
	w2 = T.work({"lanes": [lane(0, 900)], "houses": [far_wc] + many.slice(1), "services": [svc("wood_store", 15)]}, hh)
	ok((w2.supplied.fuel as Dictionary).size() == int(W.least), "a woodcutter far from the woods warms fewer")
	# a town with fish and wood side by side: the two do not mix
	var both := {"lanes": [lane(0, 900)], "houses": [house("fish", 10, "fishing"), wc, house("a", 20), house("b", 24)], "services": [svc("fish_stall", 15), svc("wood_store", 18)]}
	w2 = T.work(both, hh)
	ok(w2.fed.has("fish/0") and w2.fed.has("wc/0") and w2.supplied.fuel.has("fish/0"), "the fisher buys wood and the woodcutter buys fish")
	ok(w2.caught == feeds and int(w2.goods.wood.caught) == int(W.feeds), "fish and wood are counted apart")
	# quarry
	var q := house("q", 10, "quarry", 2)
	w2 = T.work({"lanes": [lane(0, 900)], "houses": [q, house("a", 20)], "services": []}, hh)
	ok(int(w2.made.get("stone", 0)) == 2 * int(Q.yield), "each quarry family cuts its stone")
	ok(w2.jobs.get("q", "") == str(Q.job), "the quarry house shows its job")
	T.reset()
	T.day(w2)
	T.day(w2)
	ok(int(T.stock.get("stone", 0)) == mini(4 * int(Q.yield), int(T.cfg.stores.loose_stone)), "stone adds up in the town's stock day by day (up to the loose heap)")
	T.reset()
	ok(T.stock.is_empty(), "a new game starts with no stone")
	ok(T.colour("woodcutter", 3).has("tint") and T.colour("quarry", 3).has("tint"), "both new trades have wall colours")
	# A2: the store house
	var SR := float(T.cfg.stores.store_house.supply_reach)
	var fisher := house("fish", 10, "fishing")
	var base := [fisher, house("a", 20), house("b", 24), house("c", 28), house("d", 32)]
	var no_store: Dictionary = T.work({"lanes": [lane(0, 900)], "houses": base, "services": [svc("fish_stall", 15)]}, hh)
	ok((no_store.stores as Array).is_empty() and int(no_store.stalls[0].stock) == feeds - 1, "with no store the catch goes straight to the stall, as before")
	var with_store: Dictionary = T.work({"lanes": [lane(0, 900)], "houses": base, "services": [svc("fish_stall", 15), svc("store_house", 12)]}, hh)
	ok(int(with_store.stores[0].stock.get("fish", 0)) == feeds - 1, "with a store in reach the catch goes to the store")
	ok(int(with_store.stalls[0].stock) == feeds - 1 and int(with_store.stalls[0].get("from_store", 0)) == feeds - 1, "the store passes it on to the stall")
	ok((with_store.fed as Dictionary).size() == (no_store.fed as Dictionary).size(), "the same families are fed either way")
	# K3: what a store has left, and what a boat route landed in it
	ok(int(with_store.stores[0].left.get("fish", 0)) == int(with_store.stalls[0].stock) - int(with_store.stalls[0].sold), "the store's leftover is what its stall did not sell of its fish")
	var landed := svc("store_house", 12)
	var wk3: Dictionary = T.work({"lanes": [lane(0, 900)], "houses": [house("a", 20), house("b", 24), house("c", 28)], "services": [svc("fish_stall", 15), landed], "brought_store": {str(landed.at): {"fish": 2}}}, hh)
	ok(int(wk3.stores[0].stock.get("fish", 0)) == 2 and int(wk3.stalls[0].get("from_store", 0)) == 2, "fish a boat landed in the store house goes on to its stall")
	ok((wk3.fed as Dictionary).size() == int(wk3.stalls[0].sold) and int(wk3.stalls[0].sold) >= 1, "and families buy it there")
	# the player switches a stall off
	var store_off := svc("store_house", 12)
	store_off["off"] = [Vector2(15, -3.0)]
	var w3: Dictionary = T.work({"lanes": [lane(0, 900)], "houses": base, "services": [svc("fish_stall", 15), store_off]}, hh)
	ok(int(w3.stalls[0].stock) == 0 and int(w3.goods.fish.in_store) == feeds - 1, "a stall switched off gets nothing; the fish stays in the store")
	ok((w3.fed as Dictionary).size() == 1, "then only the fisher eats")
	# two stalls: shared evenly, or all to the one chosen
	var two := [svc("fish_stall", 15), svc("fish_stall", 40), svc("store_house", 12)]
	w3 = T.work({"lanes": [lane(0, 900)], "houses": base, "services": two}, hh)
	ok(int(w3.stalls[0].stock) + int(w3.stalls[1].stock) == feeds - 1 and absi(int(w3.stalls[0].stock) - int(w3.stalls[1].stock)) <= 1, "two stalls share the store's fish evenly")
	var pick := svc("store_house", 12)
	pick["off"] = [Vector2(15, -3.0)]
	w3 = T.work({"lanes": [lane(0, 900)], "houses": base, "services": [svc("fish_stall", 15), svc("fish_stall", 40), pick]}, hh)
	ok(int(w3.stalls[0].stock) == 0 and int(w3.stalls[1].stock) == feeds - 1, "with one switched off the other gets it all")
	# a stall beyond the store's reach is not offered
	w3 = T.work({"lanes": [lane(0, 900)], "houses": base, "services": [svc("fish_stall", 15 + SR + 40.0), svc("store_house", 12)]}, hh)
	ok((w3.stores[0].links as Array).is_empty() and int(w3.goods.fish.in_store) == feeds - 1, "a stall out of the store's reach is not supplied")
	# a store carries wood too, to the wood store
	w3 = T.work({"lanes": [lane(0, 900)], "houses": [wc, house("a", 20)], "services": [svc("wood_store", 18), svc("store_house", 12)]}, hh)
	ok(int(w3.stores[0].stock.get("wood", 0)) == int(W.feeds) - 1 and w3.supplied.fuel.has("a/0"), "wood goes through the store house to the wood store")
	# stone: only a heap without a store
	var qw: Dictionary = T.work({"lanes": [lane(0, 900)], "houses": [house("q", 10, "quarry", 2)], "services": []}, hh)
	T.reset()
	for i in 10:
		T.day(qw)
	ok(int(T.stock.stone) == int(T.cfg.stores.loose_stone), "with no store house only a heap of stone is kept")
	qw = T.work({"lanes": [lane(0, 900)], "houses": [house("q", 10, "quarry", 2)], "services": [svc("store_house", 12)]}, hh)
	T.reset()
	for i in 10:
		T.day(qw)
	ok(int(T.stock.stone) == 10 * 2 * int(Q.yield), "with a store house all the stone is kept")
	T.reset()
	# B1: no dock, the catch is carried by hand
	var nd := int(F.feeds_no_dock)
	ok(nd < feeds, "a beached boat lands less than one at a dock")
	ok(T.supplies("fishing", {"landing": false}) == nd and T.supplies("fishing", {"landing": true}) == feeds, "a fishing family near a dock or slipway lands its whole catch")
	ok(T.supplies("fishing", {}) == feeds, "where the game does not ask about landings nothing changes")
	var beached := house("fish", 10, "fishing")
	beached["near"] = {"landing": false}
	var w4: Dictionary = T.work({"lanes": [lane(0, 900)], "houses": [beached, house("a", 20), house("b", 24), house("c", 28), house("d", 32)], "services": [svc("fish_stall", 15)]}, hh)
	ok(int(w4.caught) == nd and (w4.fed as Dictionary).size() == nd, "with no dock one family fewer is fed")
	beached["near"] = {"landing": true}
	w4 = T.work({"lanes": [lane(0, 900)], "houses": [beached, house("a", 20), house("b", 24), house("c", 28), house("d", 32)], "services": [svc("fish_stall", 15)]}, hh)
	ok((w4.fed as Dictionary).size() == feeds, "with a dock all are fed again")
	# a dockhouse works as a store house
	w4 = T.work({"lanes": [lane(0, 900)], "houses": [beached, house("a", 20)], "services": [svc("fish_stall", 15), svc("dockhouse", 12)]}, hh)
	ok((w4.stores as Array).size() == 1 and int(w4.stores[0].stock.get("fish", 0)) == feeds - 1, "a dockhouse takes the catch like a store house")
	# G1: shellfish, a second food
	var S: Dictionary = T.cfg.trades.shellfish
	var sfeeds := int(S.feeds)
	ok(T.can("shellfish", 10.0, {"shellfish": 5.0}) == "", "a house by the shore and by the beds can gather shellfish")
	ok(T.can("shellfish", 10.0, {}) != "" and T.can("shellfish", 10.0, {"shellfish": float(S.near_within) + 1.0}) != "", "not without shellfish beds near")
	ok(T.can("shellfish", float(S.shore_within) + 1.0, {"shellfish": 5.0}) != "", "and not far from the shore")
	ok(str(T.cfg.goods.shellfish.need) == "food" and str(T.cfg.stalls.shellfish_stall.good) == "shellfish", "shellfish is a food with its own stall")
	var tw := {"lanes": [lane(0, 900)], "houses": [house("sh", 10, "shellfish"), house("a", 20), house("b", 28), house("c", 36), house("d", 44), house("e", 52)], "services": [svc("shellfish_stall", 30)]}
	var ws: Dictionary = T.work(tw, hh)
	ok(ws.fed.has("sh/0") and ws.jobs.sh == str(S.job) and not ws.boats.has("sh"), "a shellfish family feeds itself and has no boat")
	ok(int(ws.goods.shellfish.caught) == sfeeds and int(ws.goods.shellfish.sold) == sfeeds - 1, "its stall, staffed from a plain home, sells the rest (%d)" % int(ws.goods.shellfish.sold))
	ok(ws.fed.size() == sfeeds and int(ws.caught) == 0, "that feeds %d families, and none of it counts as fish" % sfeeds)
	ok(str(ws.fed.get("b/0", "")) == str(T.cfg.goods.shellfish.from), "the panel says where the food came from")
	# a fish stall does not sell shellfish and the other way round
	tw.services = [svc("fish_stall", 30)]
	ws = T.work(tw, hh)
	ok(ws.fed.size() == 1 and int(ws.goods.shellfish.no_stall) == sfeeds - 1, "a fish stall takes no shellfish")
	# both foods: the hungry are served first, then what is left gives a second food
	tw.houses = [house("sh", 10, "shellfish"), house("fi", 14, "fishing"), house("a", 20), house("b", 28), house("c", 36), house("d", 44), house("e", 52), house("f", 60), house("g", 68), house("h", 76)]
	tw.services = [svc("shellfish_stall", 30), svc("fish_stall", 40)]
	ws = T.work(tw, hh)
	var with_both := 0
	for fk in ws.had.fish:
		if ws.had.shellfish.has(fk):
			with_both += 1
	ok(ws.fed.size() == mini(10, 2 + (sfeeds - 1) + (feeds - 1)), "with both stalls every family that can be reached is fed (%d of 10)" % ws.fed.size())
	ok(int(ws.goods.fish.sold) + int(ws.goods.shellfish.sold) == (sfeeds - 1) + (feeds - 1), "everything carried is sold: nothing is held back while someone could eat it")
	ok(with_both == 0 and ws.had.fish.size() + ws.had.shellfish.size() == 2 + (sfeeds - 1) + (feeds - 1), "while food is short nobody has two foods (%d families had both)" % with_both)
	# plenty of both: families get both foods
	tw.houses = [house("sh", 10, "shellfish"), house("s2", 12, "shellfish"), house("fi", 14, "fishing"), house("f2", 16, "fishing"), house("a", 20), house("b", 28), house("c", 36)]
	ws = T.work(tw, hh)
	ok(ws.had.fish.has("c/0") and ws.had.shellfish.has("c/0"), "with plenty of both, a family has fish and shellfish the same day")
	# G2: lemons, a third food, from growers near the lemon terraces
	var L: Dictionary = T.cfg.trades.lemon_grower
	ok(T.can("lemon_grower", INF, {"lemons": 5.0}) == "" and T.can("lemon_grower", INF, {}) != "", "a lemon grower needs lemon terraces, not the sea")
	ok(T.can("lemon_grower", INF, {"lemons": float(L.near_within) + 1.0}) != "", "and must live near them")
	ok(T.supplies("lemon_grower", {"lemons": float(L.full_within)}) == int(L.feeds) and T.supplies("lemon_grower", {"lemons": float(L.near_within)}) == int(L.least), "a grower far from the terraces brings less (%d down to %d)" % [int(L.feeds), int(L.least)])
	var lemon_house := house("le", 10, "lemon_grower")
	lemon_house["near"] = {"lemons": 0.0}
	var tl := {"lanes": [lane(0, 900)], "houses": [lemon_house, house("a", 20), house("b", 28), house("c", 36)], "services": [svc("lemon_stall", 30)]}
	var wl: Dictionary = T.work(tl, hh)
	ok(int(wl.goods.lemons.caught) == int(L.feeds) and wl.had.lemons.has("le/0"), "the grower keeps its own lemons")
	ok(int(wl.goods.lemons.sold) == 3 and str(wl.fed.get("c/0", "")) == str(T.cfg.goods.lemons.from), "lemons reach the lemon stall and are sold there")
	ok(int(wl.goods.lemons.left) == int(L.feeds) - 4 and wl.jobs.le == str(L.job), "what nobody wanted is left on the stall")
	tl.services = [svc("fish_stall", 30), svc("shellfish_stall", 34)]
	wl = T.work(tl, hh)
	ok(int(wl.goods.lemons.sold) == 0 and int(wl.goods.lemons.no_stall) == int(L.feeds) - 1, "no other stall sells lemons")
	var foods := 0
	for g in T.cfg.goods:
		if g != "about" and str(T.cfg.goods[g].need) == "food":
			foods += 1
	ok(foods == 7, "there are seven foods now: fish, shellfish, lemons, bread (S1), salted fish (S4), tuna (F2), anchovies (F4)")
	# G3: wine, from the winemaker's cellar to the osteria
	var V: Dictionary = T.cfg.trades.winemaker
	ok(T.can("winemaker", INF, {"vines": 5.0}) == "" and T.can("winemaker", INF, {}) != "" and T.can("winemaker", INF, {"vines": float(V.near_within) + 1.0}) != "", "a winemaker must live near the vine terraces")
	ok(str(T.cfg.goods.wine.need) == "osteria" and H.cfg.needs.has("osteria") and str(T.cfg.stalls.osteria.good) == "wine", "wine is not a food: it meets the osteria need, at the osteria")
	var wine_house := house("wm", 10, "winemaker")
	wine_house["near"] = {"vines": 0.0}
	var tv := {"lanes": [lane(0, 900)], "houses": [wine_house, house("a", 20), house("b", 28), house("c", 36)], "services": [svc("osteria", 30)]}
	var wv: Dictionary = T.work(tv, hh)
	ok(int(wv.goods.wine.caught) == int(V.feeds) and wv.supplied.osteria.has("wm/0") and wv.jobs.wm == str(V.job), "the winemaker has wine from its own cellar")
	ok(int(wv.goods.wine.sold) == 3 and wv.supplied.osteria.has("c/0") and not wv.fed.has("c/0"), "wine flows to the osteria and is served there; it feeds nobody")
	var keeper := ""
	for st in wv.stalls:
		if str(st.kind) == "osteria":
			keeper = str(st.seller)
	ok(keeper != "" and wv.jobs[keeper] == str(T.cfg.stalls.osteria.job), "a plain home gives the innkeeper")
	tv.services = [svc("fish_stall", 30)]
	wv = T.work(tv, hh)
	ok(int(wv.goods.wine.sold) == 0 and wv.supplied.osteria.size() == 1, "with no osteria only the winemaker drinks")
	var town_v := {"lanes": [lane(0, 900)], "houses": [wine_house, house("a", 20)], "services": [svc("osteria", 30)]}
	wv = T.work(town_v, hh)
	town_v["supply"] = {"osteria": wv.supplied.osteria}
	ok(hh.evaluate(town_v).size() == 2, "households still add up with the new need about")
	# G4: the placeholder clothing chain: fibre -> workshop -> clothing stall
	var PL: Dictionary = T.cfg.placeholders
	var marked := true
	for k in PL.trades:
		marked = marked and bool(T.cfg.trades[k].get("placeholder", false)) and str(T.cfg.trades[k].name).contains("placeholder")
	for k in PL.stalls:
		marked = marked and bool(T.cfg.stalls[k].get("placeholder", false))
	ok(marked and bool(T.cfg.goods.clothing.get("placeholder", false)), "every part of the clothing chain is marked placeholder in data")
	var CW: Dictionary = T.cfg.trades.clothing_workshop
	var FG: Dictionary = T.cfg.trades.fibre_gatherer
	ok(T.can("fibre_gatherer", INF, {"fibre": 5.0}) == "" and T.can("fibre_gatherer", INF, {}) != "", "fibre is gathered only near the fibre field")
	ok(T.can("clothing_workshop", INF, {}) == "", "a workshop can be anywhere in town")
	var fg := house("fg", 10, "fibre_gatherer")
	fg["near"] = {"fibre": 0.0}
	var tk := {"lanes": [lane(0, 900)], "houses": [fg, house("ws", 14, "clothing_workshop"), house("a", 20), house("b", 28), house("c", 36)], "services": [svc("clothing_stall", 30)], "stock": {}}
	var wk: Dictionary = T.work(tk, hh)
	ok(int(wk.made.get("fibre", 0)) == int(FG.yield) and int(wk.goods.clothing.caught) == 0 and int(wk.idle.get("clothing_workshop", 0)) == 1, "with no fibre in stock the workshop stands idle while the gatherer gathers")
	T.reset()
	Towns.reset_books()
	T.day(wk)
	ok(int(T.stock.get("fibre", 0)) == int(FG.yield), "the day's fibre goes into the town's stock")
	tk.stock = T.stock
	wk = T.work(tk, hh)
	ok(int(wk.goods.clothing.caught) == int(CW.feeds) and int(wk.used.fibre) == int(CW.uses.each) and not wk.idle.has("clothing_workshop"), "with fibre the workshop makes clothing for %d and uses %d fibre" % [int(CW.feeds), int(CW.uses.each)])
	ok(wk.supplied.clothing.has("ws/0") and wk.supplied.clothing.has("c/0") and int(wk.goods.clothing.sold) == 4, "clothing reaches the clothing stall and is sold there")
	T.day(wk)
	ok(int(T.stock.fibre) == mini(int(T.cfg.stores.loose_stone), 2 * int(FG.yield) - int(CW.uses.each)), "the stock goes down by what was used and up by what was gathered (%d)" % int(T.stock.fibre))
	tk.houses = [house("ws", 14, "clothing_workshop", 2), house("a", 20)]
	tk.stock = {"fibre": 1}
	wk = T.work(tk, hh)
	ok(int(wk.goods.clothing.caught) == int(CW.feeds) and int(wk.idle.clothing_workshop) == 1 and int(wk.goods.clothing.makers) == 2, "one fibre keeps one of two workshop families working")
	T.reset()
	# M3: clay -> potter -> pottery stall, with roof tiles as a by-product
	var PT: Dictionary = T.cfg.trades.potter
	var CD: Dictionary = T.cfg.trades.clay_digger
	ok(T.can("clay_digger", INF, {"clay": 5.0}) == "" and T.can("clay_digger", INF, {}) != "", "clay is dug only near a clay bank")
	ok(T.can("potter", INF, {}) == "", "a potter can be anywhere in town")
	var cd := house("cd", 10, "clay_digger")
	cd["near"] = {"clay": 0.0}
	var pk := {"lanes": [lane(0, 900)], "houses": [cd, house("po", 14, "potter"), house("a", 20), house("b", 28), house("c", 36)], "services": [svc("pottery_stall", 30)], "stock": {}}
	Towns.reset_books()
	var pw: Dictionary = T.work(pk, hh)
	ok(int(pw.made.get("clay", 0)) == int(CD.yield) and int(pw.goods.pottery.caught) == 0 and int(pw.idle.get("potter", 0)) == 1 and int(pw.made.get("tiles", 0)) == 0, "with no clay in stock the potter stands idle and makes no tiles while the digger digs")
	T.day(pw)
	ok(int(T.stock.get("clay", 0)) == int(CD.yield), "the day's clay goes into the town's stock")
	pk.stock = T.stock
	pw = T.work(pk, hh)
	ok(int(pw.goods.pottery.caught) == int(PT.feeds) and int(pw.used.clay) == int(PT.uses.each), "with clay the potter makes pottery for %d and uses %d clay" % [int(PT.feeds), int(PT.uses.each)])
	ok(pw.supplied.pottery.has("po/0") and pw.supplied.pottery.has("c/0") and int(pw.goods.pottery.sold) == 4, "pottery reaches the pottery stall and is sold there")
	ok(int(pw.made.get("tiles", 0)) == int(PT.also.each), "each working potter family adds %d roof tiles to the stock" % int(PT.also.each))
	T.day(pw)
	ok(int(T.stock.get("tiles", 0)) == int(PT.also.each), "the tiles are in the town's stock the next day")
	pk.stock = {"clay": 5, "tiles": 0}
	pk["limits"] = {"tiles": 0}
	pw = T.work(pk, hh)
	ok(int(pw.made.get("tiles", 0)) == 0 and int(pw.goods.pottery.caught) == int(PT.feeds), "a limit of 0 on tiles stops the tiles, not the pots")
	var HH3: Dictionary = Households.cfg.levels["3"]
	ok(not (HH3.needs as Array).has("pottery") and (Households.cfg.needs.pottery.from as Array).has("pottery_stall"), "pottery is met at a pottery stall; no level asks for it until level 4 (S5)")
	# S5: plain cloth is the town's fibre, sold from the stock; one unit serves several families
	var per_c := int(T.cfg.goods.fibre.serves)
	var tcl := {"lanes": [lane(0, 900)], "houses": [house("a", 20), house("b", 28), house("c", 36)], "services": [svc("cloth_stall", 30)], "stock": {"fibre": 5}}
	var wcl: Dictionary = T.work(tcl, hh)
	ok(wcl.supplied.cloth.size() == 3 and int(wcl.used.fibre) == 1, "three families get plain cloth and it uses one fibre (one serves %d)" % per_c)
	tcl["reserves"] = {"fibre": 5}
	wcl = T.work(tcl, hh)
	ok(wcl.supplied.cloth.size() == 3, "a reserve of fibre holds it back from the workshops, not from the cloth stall")
	tcl.stock = {"fibre": 0}
	wcl = T.work(tcl, hh)
	ok(wcl.supplied.cloth.size() == 0, "with no fibre in the stock nobody gets cloth")
	ok(str(T.cfg.goods.fibre.need) == "cloth" and (Households.cfg.levels["2"].needs as Array).has("cloth"), "level-2 families ask for plain cloth")
	# S2: olive oil: an olive grower works only if its town has an olive press
	var OG: Dictionary = T.cfg.trades.olive_grower
	ok(T.can("olive_grower", INF, {"olives": 5.0}) == "" and T.can("olive_grower", INF, {}) != "", "an olive grower must live near the olive terraces")
	var og := house("og", 10, "olive_grower")
	og["near"] = {"olives": 0.0}
	var to := {"lanes": [lane(0, 900)], "houses": [og, house("a", 20), house("b", 28), house("c", 36)], "services": [svc("oil_stall", 30)]}
	T.cfg.press_on = true
	var wo: Dictionary = T.work(to, hh)
	ok(int(wo.goods.oil.caught) == 0 and int(wo.goods.oil.sold) == 0 and int(wo.idle.get("olive_grower", 0)) == 1, "with no olive press the grower is idle and no oil is made")
	var said_press := false
	for why_press in wo.why:
		if str(why_press.reason) == "no_press":
			said_press = true
	ok(said_press, "and the reasons say there is no olive press")
	to.houses = [og, house("a", 20), house("b", 28), house("c", 36), house("p", 50, "olive_press")]   # O2: the press is a house
	wo = T.work(to, hh)
	ok(int(wo.goods.oil.caught) == int(OG.feeds) and int(wo.goods.oil.sold) > 0, "with a press the oil is made and reaches the stall")
	ok(str(wo.jobs.get("p", "")) != "" and str(wo.jobs.get("a", "")) != str(wo.jobs.p), "the family of the press house works it: %s" % str(wo.jobs.get("p", "")))
	var empty_press := house("p", 50, "olive_press", 0)
	to.houses = [og, house("a", 20), house("b", 28), house("c", 36), empty_press]
	wo = T.work(to, hh)
	ok(int(wo.goods.oil.caught) == 0, "a press nobody lives in presses nothing")
	var og_big := house("og", 10, "olive_grower", int(OG.press.each) + 1)
	og_big["near"] = {"olives": 0.0}
	to.houses = [og_big, house("a", 20), house("b", 28), house("p", 50, "olive_press")]
	wo = T.work(to, hh)
	ok(int(wo.idle.get("olive_grower", 0)) == 1 and int(wo.goods.oil.caught) == int(OG.press.each) * int(OG.feeds), "one press serves only press.each families; the rest stand idle")
	T.cfg.press_on = false
	to.houses = [og_big, house("a", 20), house("b", 28)]
	wo = T.work(to, hh)
	ok(int(wo.goods.oil.caught) > 0, "with the press rule switched off growers need no press")
	T.cfg.press_on = true
	ok(str(T.cfg.goods.oil.need) == "oil" and (Households.cfg.needs.oil.from as Array).has("oil_stall"), "oil is its own need, met at an oil stall")
	# S4: salted fish keeps: it is sold from the town's stock and what is not sold stays there
	var share_was: float = float(T.cfg.goods.salted_fish.stall_share)
	T.cfg.goods.salted_fish.stall_share = 1.0
	var ts := {"lanes": [lane(0, 900)], "houses": [house("a", 20), house("b", 28), house("c", 36)], "services": [svc("salted_fish_stall", 30)], "stock": {"salted_fish": 10}}
	var wsf: Dictionary = T.work(ts, hh)
	var sf_sold := int(wsf.goods.salted_fish.sold)
	ok(sf_sold == 3 and wsf.supplied.food.size() == 3, "salted fish from the stock feeds the three families in reach")
	ok(int(wsf.used.get("salted_fish", 0)) == sf_sold and int(wsf.goods.salted_fish.left) == 0 and int(wsf.goods.salted_fish.kept_back) == 10 - sf_sold, "only what was sold leaves the stock; nothing counts as left over")
	ts.services = []
	wsf = T.work(ts, hh)
	ok(int(wsf.used.get("salted_fish", 0)) == 0 and int(wsf.goods.salted_fish.sold) == 0, "with no salted fish stall none is used")
	ts.services = [svc("salted_fish_stall", 30)]
	ts.stock = {"salted_fish": 1}
	wsf = T.work(ts, hh)
	ok(int(wsf.goods.salted_fish.sold) == 1 and int(wsf.used.salted_fish) == 1, "one in the stock: one family has it")
	T.cfg.goods.salted_fish.stall_share = 0.5
	ts.stock = {"salted_fish": 4}
	wsf = T.work(ts, hh)
	ok(int(wsf.goods.salted_fish.sold) == 2 and int(wsf.used.salted_fish) == 2, "with a stall share of a half only half the stock is put out; the rest waits for the ship")
	T.cfg.goods.salted_fish.stall_share = share_was
	var fa := house("fa", 10, "fishing", 3)
	fa["shore"] = 5.0
	var tsa := {"lanes": [lane(0, 900)], "houses": [fa, house("a", 20), house("b", 28)], "services": [svc("fish_stall", 30)], "set_aside": {"fish": 2}}
	var wa: Dictionary = T.work(tsa, hh)
	var caught_a := int(wa.goods.fish.caught)
	ok(int(wa.goods.fish.set_aside) == 2, "the salting house's share is set aside from the catch (one share a family, no more than it wants)")
	tsa.erase("set_aside")
	var wb2: Dictionary = T.work(tsa, hh)
	ok(int(wb2.goods.fish.get("set_aside", 0)) == 0 and int(wb2.goods.fish.carried) == int(wa.goods.fish.carried) + 2 and int(wb2.goods.fish.caught) == caught_a, "with nothing wanted the whole catch goes to the stalls")
	T.reset()
	print("Trade tests: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)
