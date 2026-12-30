extends SceneTree
## Tests for founding a second town (Founding, T2). Run from the repo root:
##   godot --headless --path godot -s tests/founding_test.gd

const F := preload("res://scripts/founding.gd")
const T := preload("res://scripts/towns.gd")
const P := preload("res://scripts/play.gd")
var fails := 0
var checks := 0


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("FAIL: ", what)


func _init() -> void:
	var C: Dictionary = F.cfg()
	T.reset_books()
	var site := F.new_site()
	ok(not F.done(site), "a new site is not done")
	var S := F.store()
	ok(F.wants(site) == {"stone": int(C.stone) + int(S.stone), "wood": int(S.wood), "coin": int(C.coin)} and F.wants(site) == F.needs(), "it wants all its stone and coin, and the new town's first store (START1): %s" % F.needs())
	# no lane: nothing moves however much there is
	var d := F.deliver(site, 100, 100, 1000, false)
	ok(int(d.stone) == 0 and int(d.wood) == 0 and int(d.coin) == 0 and int(site.stone) == 0, "no lane: nothing is carried")
	# a lane: a day's load at most
	d = F.deliver(site, 100, 100, 1000, true)
	ok(int(d.stone) == int(C.stone_per_day) and int(d.wood) == int(C.wood_per_day) and int(d.coin) == int(C.coin_per_day), "with a lane a day's load is carried")
	# a poor old town: only what it has
	var s2 := F.new_site()
	d = F.deliver(s2, 1, 0, 3, true)
	ok(int(d.stone) == 1 and int(d.wood) == 0 and int(d.coin) == 3, "carriers bring only what the old town has")
	ok(F.lacking(s2, {"stone": 2}, 5) == ["wood"] and F.lacking(s2, {"stone": 2, "wood": 1}, 5).is_empty(), "a town with no wood: the site waits for it, and says so")
	ok(F.lacking({"stone": 99, "wood": 4, "coin": 99, "coming": {"wood": int(S.wood) - 4}}, {}, 0).is_empty(), "what is on its way there is not lacking")
	# it never takes more than it wants, and finishes
	var days := 0
	while not F.done(site) and days < 50:
		d = F.deliver(site, 100, 100, 1000, true)
		days += 1
	ok(F.done(site), "the site is finished in the end")
	ok(F.GOODS.all(func(g): return int(site[g]) == int(F.needs()[g])), "and holds exactly what it asked for")
	ok(days + 1 == F.GOODS.map(func(g): return ceili(float(F.needs()[g]) / float(C[g + "_per_day"]))).max(), "in the days the loads need (%d)" % (days + 1))
	d = F.deliver(site, 100, 100, 1000, true)
	ok(int(d.stone) == 0 and int(d.wood) == 0 and int(d.coin) == 0, "a finished site takes nothing more")
	# a site is not a town yet: no piazza, no stalls, nobody belongs to it
	var services := [{"kind": "fountain", "at": Vector2(0, 0)}, {"kind": "fountain", "at": Vector2(200, 0), "site": F.new_site()}]
	ok(T.wells(services).size() == 1, "a site does not count as a well")
	ok(T.town_of(Vector2(190, 0), services) == 0, "a house by the site still belongs to the old town")
	ok(T.stall_check("fish_stall", Vector2(204, 0), services, 1.0) != "", "no stall on a site")
	services[1].erase("site")
	ok(T.wells(services).size() == 2 and T.town_of(Vector2(190, 0), services) == 1, "founded: it is a town and the house is its own")
	ok(T.stall_check("fish_stall", Vector2(205, 0), services, 1.0) == "", "founded: a stall may stand in its piazza")
	# settlers
	ok(F.settlers(0) == 0 and F.settlers(1) == 1 and F.settlers(99) == int(C.settlers), "settlers: the jobless, up to the limit")
	T.open_book(Vector2(0, 0), "Old", true)
	var nb: Dictionary = T.book(T.open_book(Vector2(200, 0), "New", false, 0))
	ok(not bool(nb.founded) and int(nb.id) != 0 and int(nb.from) == 0, "a later well gets its own book, not founded yet, and remembers who founds it")
	ok((nb.stock as Dictionary).is_empty(), "START1: nothing lies in its stock before it is founded")
	Origins.heap(site)["capraia"] = int(site.stone)
	F.found(nb, 99, site)
	ok(int(nb.stock.stone) == int(S.stone) and int(nb.stock.wood) == int(S.wood), "START1: the store that was brought is its own stock on the first day: %s" % nb.stock)
	ok(Origins.heap(nb) == {"capraia": int(S.stone)} and Origins.total(Origins.heap(site)) == int(C.stone), "START1: with the origin it had, and the rest is the well's: %s, %s" % [Origins.heap(nb), Origins.heap(site)])
	var bare: Dictionary = T.book(T.open_book(Vector2(400, 0), "Bare", false, 0))
	F.found(bare, 0)
	ok((bare.stock as Dictionary).is_empty(), "START1: a town nobody sent a store has none")
	ok(F.price_words() == "%d stone + %d wood + %d coin" % [int(C.stone) + int(S.stone), int(S.wood), int(C.coin)] and F.price_words(6).contains("(6 of it to level the slope)"), "START1: its price: %s; %s%s" % [F.price_words(), F.price_words(6), F.store_words()])
	ok(F.list_words({"coin": 5, "stone": 1, "wood": 2}) == "1 stone, 2 wood and 5 coin" and F.list_words({"wood": 3}) == "3 wood" and F.list_words({}) == "", "a list in words")
	# START1: the first town has it from the start; the trading ship leaves it
	Trades.reset()
	ok(T.book(0).stock == S and (T.book(1).stock as Dictionary).is_empty(), "START1: a new game: the first town begins with %s" % T.book(0).stock)
	TradePost.ready()
	ok(TradePost.keeps("stone") >= int(S.stone) and TradePost.keeps("wood") >= int(S.wood), "START1: the trading ship never takes the first store")
	ok(F.store_homes() == mini(int(S.stone), int(S.wood) / 2), "START1: it pays for %d homes after the free ones" % F.store_homes())
	var was: Dictionary = C.store
	C.store = {"stone": 0, "wood": 0}
	ok(F.needs() == {"stone": int(C.stone), "wood": 0, "coin": int(C.coin)} and F.price_words() == "%d stone + %d coin" % [int(C.stone), int(C.coin)] and F.store_words() == "" and F.store_homes() == 0, "START1: a store of nothing: all as before")
	C.store = was
	ok(int(nb.due) == int(C.settlers) and int(nb.food) == int(C.food_family_days) and bool(nb.founded), "founded: settlers are due and food is brought")
	ok(int(nb.purse) == int(C.start_purse), "the new town starts with its own small purse")
	var homes := {"a": 2, "b": 1}
	ok(F.move(nb, homes, "b", "x") and not homes.has("b") and int(homes.x) == 1, "a family moves: its old house empties, the new one fills")
	ok(F.move(nb, homes, "a", "x") and int(homes.a) == 1 and int(homes.x) == 2, "a second family moves")
	ok(not F.move(nb, homes, "nobody", "x"), "nobody moves from an empty house")
	var total := 0
	for id in homes:
		total += int(homes[id])
	ok(total == 3, "moving loses nobody")
	while int(nb.due) > 0:
		homes["a"] = int(homes.get("a", 0)) + 1
		F.move(nb, homes, "a", "x")
	ok(not F.move(nb, homes, "x", "a"), "when all the settlers have moved nobody else does")
	ok(int(nb.moved) == int(C.settlers), "the count of those who moved is kept")
	# the food they brought
	var f0 := int(nb.food)
	ok(F.eat(nb, 2) == 2 and int(nb.food) == f0 - 2, "the stock feeds the hungry")
	ok(F.eat(nb, 1000) == f0 - 2 and int(nb.food) == 0, "until it runs out")
	ok(F.eat(nb, 3) == 0, "then it feeds nobody")
	# settling: plots by a site take nobody; a founded town's plots fill from its own well
	P.reset()
	var plots := []
	for i in 3:
		var m := Vector2(10.0 + i * 8.0, 0)
		plots.append({"kind": "house", "m": m, "c": m + Vector2(0, 4), "poly": [m + Vector2(-3, 0), m + Vector2(3, 0), m + Vector2(3, 8), m + Vector2(-3, 8)], "floors": 3, "seed": i + 1, "key": "a%d" % i})
	for i in 3:
		var m := Vector2(190.0 + i * 8.0, 0)
		plots.append({"kind": "house", "m": m, "c": m + Vector2(0, 4), "poly": [m + Vector2(-3, 0), m + Vector2(3, 0), m + Vector2(3, 8), m + Vector2(-3, 8)], "floors": 3, "seed": i + 11, "key": "b%d" % i})
	for h in plots:
		P.approved.append(h.c)
		P.approved_town.append(1 if (h.m as Vector2).x > 100.0 else 0)
	P.blocked = func(h: Dictionary) -> bool: return (h.m as Vector2).x > 100.0
	var r := P.settle(plots, Vector2.ZERO, Callable(), 8)
	var far := 0
	for h in r.houses:
		if (h.m as Vector2).x > 100.0:
			far += 1
	ok(far == 0, "nobody settles by a site that is not founded")
	ok(P.waiting == 2, "those with no place wait")
	P.blocked = Callable()
	P.origins = {1: Vector2(200, 0)}
	r = P.settle(plots, Vector2.ZERO, Callable(), 0)
	far = 0
	for h in r.houses:
		if (h.m as Vector2).x > 100.0:
			far += 1
	ok(far == 0 and P.waiting == 2, "F1: the old town's waiting families do not take the new town's plots")
	r = P.settle(plots, Vector2.ZERO, Callable(), {1: 2})
	far = 0
	for h in r.houses:
		if (h.m as Vector2).x > 100.0:
			far += int(h.families)
	ok(far == 2 and int(P.waiting_by.get(1, 0)) == 0, "once founded its plots take the families who come to it")
	P.origins = {}
	P.reset()
	print("Founding tests: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)
