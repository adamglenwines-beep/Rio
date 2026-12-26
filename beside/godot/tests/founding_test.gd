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
	ok(int(F.wants(site).stone) == int(C.stone) and int(F.wants(site).coin) == int(C.coin), "it wants all its stone and coin")
	# no lane: nothing moves however much there is
	var d := F.deliver(site, 100, 1000, false)
	ok(int(d.stone) == 0 and int(d.coin) == 0 and int(site.stone) == 0, "no lane: nothing is carried")
	# a lane: a day's load at most
	d = F.deliver(site, 100, 1000, true)
	ok(int(d.stone) == int(C.stone_per_day) and int(d.coin) == int(C.coin_per_day), "with a lane a day's load is carried")
	# a poor old town: only what it has
	var s2 := F.new_site()
	d = F.deliver(s2, 1, 3, true)
	ok(int(d.stone) == 1 and int(d.coin) == 3, "carriers bring only what the old town has")
	# it never takes more than it wants, and finishes
	var days := 0
	while not F.done(site) and days < 50:
		d = F.deliver(site, 100, 1000, true)
		days += 1
	ok(F.done(site), "the site is finished in the end")
	ok(int(site.stone) == int(C.stone) and int(site.coin) == int(C.coin), "and holds exactly what it asked for")
	ok(days + 1 == maxi(int(ceil(float(C.stone) / float(C.stone_per_day))), int(ceil(float(C.coin) / float(C.coin_per_day)))), "in the days the loads need")
	d = F.deliver(site, 100, 1000, true)
	ok(int(d.stone) == 0 and int(d.coin) == 0, "a finished site takes nothing more")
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
	F.found(nb, 99)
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
