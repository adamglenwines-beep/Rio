extends SceneTree
## W1: a quay, pier or breakwall begun before its materials are in: how they are shared out (HarbourSite). Run from the repo root:
##   godot --headless --path godot -s tests/harbour_site_test.gd

var fails := 0
var checks := 0


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("FAIL: ", what)


## One day of a town, as the game does it: what comes is taken off the stock.
func a_day(sites: Array, stock: Dictionary, houses := {}, time := INF, keeps := {}, names := []) -> Array:
	var left_time := [time]
	var carry := func(_s: Dictionary, _g: String, n: int) -> int:
		n = mini(n, int(minf(left_time[0], 1e6)))
		left_time[0] -= n
		return n
	var got := HarbourSite.day(sites, stock, HarbourSite.spare(stock, houses, keeps), carry, names, HarbourSite.kept(houses, keeps))
	for i in sites.size():
		for g in got[i]:
			sites[i][g] = int(sites[i][g]) + int(got[i][g])
			stock[g] = int(stock[g]) - int(got[i][g])
	return got


## Which houses a site leaves its stone for: those that were to move up and could not be paid.
func _houses_wait() -> void:
	Upgrades.ready_cfg()
	Upgrades.reset()
	Upgrades.auto = false
	var look := func(ready: Array, pays := false) -> void:     # one look at the families: these houses are ready; can their town pay?
		Upgrades.begin()
		for h in ready:
			if Upgrades.may(h, 2):
				Upgrades.waiting.erase(h)
				if not pays:
					Upgrades.wait_for(h, 2, {"stone": 2})
		Upgrades.end()
	look.call(["a", "b"])
	ok(Upgrades.waiting.is_empty(), "by hand: a house that is only ready holds nothing back")
	Upgrades.approve("a")
	look.call(["a", "b"])
	ok(Upgrades.waiting.keys() == ["a"] and int(Upgrades.waiting.a.cost.stone) == 2, "one that was clicked and could not be paid does")
	look.call(["a", "b"])
	ok(Upgrades.waiting.keys() == ["a"], "and goes on doing so the next day, though the click is used up")
	ok(int(Upgrades.ready.a.n) == 1, "asking who waits does not count a house as ready once more")
	Upgrades.begin()
	Upgrades.end(false)
	ok(Upgrades.waiting.keys() == ["a"], "a save being loaded: nobody was asked, the list stays")
	Upgrades.approve("a")
	look.call(["a", "b"], true)
	ok(Upgrades.waiting.is_empty(), "until it is paid")
	Upgrades.approve("a")
	look.call(["a"])
	look.call(["b"])
	ok(Upgrades.waiting.is_empty(), "or is no longer ready")
	Upgrades.auto = true
	look.call(["a", "b"])
	ok(Upgrades.waiting.keys() == ["a", "b"], "by themselves: every ready house the town cannot pay")
	Upgrades.auto = false
	look.call(["a", "b"])
	ok(Upgrades.waiting.is_empty(), "switched back to by hand: only a click counts")
	# what the town keeps for them, and who may go up
	Upgrades.wait_for("a", 3, {"stone": 6, "wood": 2, "lime": 1}, 10)
	Upgrades.wait_for("b", 2, {"stone": 2, "wood": 1}, 4)
	var ids := Upgrades.waiting.keys()
	ok(Upgrades.holds(ids, {"stone": 3, "lime": 1}, 20) == {"stone": 8, "wood": 3}, "what both lack of stone and wood is kept for them")
	ok(Upgrades.holds(ids, {"stone": 3, "lime": 0}, 20) == {"stone": 2, "wood": 1}, "a house without its lime could not use the stone yet: none is kept for it")
	ok(Upgrades.holds(ids, {"stone": 3, "lime": 1}, 5) == {"stone": 2, "wood": 1} and Upgrades.holds(ids, {"stone": 3, "lime": 1}, 0) == {"stone": 0, "wood": 0}, "nor for one whose builders cannot be paid")
	ok(Upgrades.holds(ids, {"stone": 3, "lime": 1}, 12) == {"stone": 6, "wood": 2}, "the coin is counted once: the first first")
	ok(Upgrades.payable(ids, {"stone": 7, "wood": 9, "lime": 1}, 20) == ["a"], "one after the other: the first can be paid, then too little is left for the second")
	ok(Upgrades.payable(ids, {"stone": 5, "wood": 9, "lime": 1}, 20) == ["b"] and Upgrades.payable(ids, {"stone": 8, "wood": 3, "lime": 1}, 14) == ["a", "b"], "the second while the first still waits, or both")
	ok(Upgrades.payable(ids, {"stone": 8, "wood": 3, "lime": 1}, 3).is_empty(), "nobody without coin")
	Upgrades.reset()


func _init() -> void:
	HarbourSite.ready()
	Quay.ready()
	Breakwall.ready()
	Piers.ready()
	Households.ready()
	Coin.ready()
	var A := int(HarbourSite.cfg.a_day)
	# short or not
	ok(HarbourSite.short({"stone": 45, "wood": 0, "coin": 9}, {"stone": 45}).is_empty(), "enough in store: nothing is short")
	ok(HarbourSite.short({"stone": 46, "wood": 0}, {"stone": 45}) == {"stone": [46, 45]}, "one stone too few is short")
	ok(HarbourSite.short({"stone": 1, "wood": 0, "coin": 999}, {"stone": 1}).is_empty(), "coin is not a material: it is never short here")
	ok(HarbourSite.short_words({"stone": 120, "wood": 0, "coin": 40}, {"stone": 45}, "Porto Vecchio") == "Needs 120 stone, Porto Vecchio has 45. You can start it: the rest is carried here as the town gets it.", "the tool's words")
	ok(HarbourSite.short_words({"stone": 9, "wood": 14}, {"stone": 3, "wood": 5}, "Cala").begins_with("Needs 9 stone and 14 wood, Cala has 3 stone and 5 wood."), "the tool's words with two materials")
	ok(HarbourSite.short_words({"stone": 9}, {"stone": 9}, "Cala") == "", "nothing to say with enough")
	# begun
	var s := HarbourSite.begin({"stone": 100, "coin": 30, "wood": 0})
	ok(HarbourSite.wants(s) == {"stone": 100} and not HarbourSite.done(s) and int(s.coin) == 30, "begun: it wants all its stone; its coin is paid")
	ok(HarbourSite.is_one({"kind": "quay", "site": s}) and not Founding.is_site({"kind": "quay", "site": s}), "it is a site, and not a new town's")
	ok(not HarbourSite.is_one({"kind": "fountain", "site": Founding.new_site()}) and Founding.is_site({"kind": "fountain", "site": Founding.new_site()}), "a new town's site is not one of these")
	# houses first
	ok(HarbourSite.spare({"stone": 30, "wood": 4}, {"stone": 12, "wood": 9}) == {"stone": 18, "wood": 0}, "it can spare what the houses do not wait for")
	ok(HarbourSite.spare({"stone": 30}, {"stone": 12}, {"stone": 20}).stone == 10, "and leaves what the player lets the town keep")
	var stock := {"stone": 10, "wood": 0}
	a_day([s], stock, {"stone": 12})
	ok(int(s.stone) == 0 and int(stock.stone) == 10 and str(s.why) == "houses", "the houses want more than there is: nothing comes, and it says why")
	a_day([s], stock, {"stone": 4})
	ok(int(s.stone) == 6 and int(stock.stone) == 4 and str(s.why) == "", "what is left over comes")
	a_day([s], {"stone": 0, "wood": 50})
	ok(str(s.why) == "no_stock" and HarbourSite.why_words(s, "Cala") == "there is no stone in Cala.", "no stone in the town")
	a_day([s], {"stone": 8, "wood": 0}, {"stone": 4}, INF, {"stone": 10})
	ok(str(s.why) == "keeps" and int(s.stone) == 6 and HarbourSite.why_words(s, "Cala") == "Cala keeps 10 stone in store, as you asked.", "the player's own reserve holds it back, and the card says so: " + HarbourSite.why_words(s, "Cala"))
	a_day([s], {"stone": 8, "wood": 0}, {"stone": 14}, INF, {"stone": 10})
	ok(str(s.why) == "houses", "the houses want more than that: then it is they")
	a_day([s], {"stone": 50, "wood": 0}, {}, 0.0)
	ok(str(s.why) == "carry" and int(s.stone) == 6, "nobody has time to carry")
	a_day([s], {"stone": 50, "wood": 0}, {}, 7.0)
	ok(int(s.stone) == 13, "only what they have time for")
	# a day's load, and the sum
	stock = {"stone": 1000, "wood": 0}
	var days := 0
	while not HarbourSite.done(s) and days < 99:
		var was := int(s.stone)
		a_day([s], stock)
		ok(int(s.stone) - was <= A, "never more than a day's load")
		days += 1
	ok(days == ceili(87.0 / A) and int(s.stone) == 100 and int(stock.stone) == 1000 - 87, "it takes what it costs and no more (%d days)" % days)
	ok(HarbourSite.share(s) == 1.0 and HarbourSite.step(s) == int(HarbourSite.cfg.steps), "then it is whole")
	# several: the first begun first
	var a := HarbourSite.begin({"stone": 8})
	var b := HarbourSite.begin({"stone": 30})
	var c := HarbourSite.begin({"stone": 5, "wood": 6})
	stock = {"stone": 10, "wood": 3}
	a_day([a, b, c], stock)
	ok(int(a.stone) == 8 and int(b.stone) == 2 and int(c.stone) == 0 and int(c.wood) == 3, "the first begun is served first, and one may still get another material")
	ok(HarbourSite.done(a) and int(stock.stone) == 0, "the first is finished")
	stock = {"stone": 100, "wood": 0}
	a_day([b, c], stock)
	ok(int(b.stone) - 2 + int(c.stone) == A, "a day's load is the town's, not each site's")
	stock = {"stone": 3, "wood": 0}
	b = HarbourSite.begin({"stone": 30})
	c = HarbourSite.begin({"stone": 5})
	a_day([b, c], stock, {}, INF, {}, ["quay", "pier"])
	ok(str(c.why) == "first" and HarbourSite.why_words(c, "Cala") == "what there was went to the quay begun before it.", "the second says that the first had it")
	a = HarbourSite.begin({"stone": 3})                      # (the day the first is finished, and one between that got nothing)
	b = HarbourSite.begin({"stone": 30})
	c = HarbourSite.begin({"stone": 5})
	a_day([a, b, c], {"stone": 3, "wood": 0}, {}, INF, {}, ["quay", "pier", "breakwall"])
	ok(HarbourSite.done(a) and HarbourSite.why_words(c, "Cala") == "what there was went to the quay begun before it.", "the third names who had it, not who stands before it: " + HarbourSite.why_words(c, "Cala"))
	a_day([b, c], {"stone": 5, "wood": 0}, {}, INF, {}, ["pier", "breakwall"])
	ok(HarbourSite.why_words(c, "Cala") == "what there was went to the pier begun before it.", "and the next day whoever had it then")
	a = HarbourSite.begin({"stone": 2})
	b = HarbourSite.begin({"stone": 2})
	a_day([a, b, c], {"stone": 4, "wood": 0}, {}, INF, {}, ["quay", "pier", "breakwall"])
	ok(HarbourSite.why_words(c, "Cala") == "what there was went to the quay and the pier begun before it.", "or both")
	_houses_wait()
	# two materials: the one that lags counts
	var p := HarbourSite.begin(Piers.cost(5, true))
	ok(int(p.price.wood) == 14 and int(p.price.stone) == 9, "a pier of 5 lengths")
	stock = {"stone": 0, "wood": 50}
	a_day([p], stock)
	ok(int(p.wood) == 14 and HarbourSite.share(p) == 0.0 and HarbourSite.heap(p) == {"wood": 14}, "all its wood and no stone: nothing stands, the timber waits")
	stock.stone = 5
	a_day([p], stock)
	ok(HarbourSite.step(p) == 5 and int(HarbourSite.heap(p).wood) == 7, "with half its stone half of it stands (%s)" % str(HarbourSite.heap(p)))
	stock.stone = 50
	a_day([p], stock)
	ok(HarbourSite.done(p) and int(p.wood) == 14 and int(p.stone) == 9 and HarbourSite.heap(p).is_empty(), "both in: done, and nothing is left lying")
	# taking away: the usual share of what was put in
	b = HarbourSite.begin({"stone": 100, "coin": 31})
	b.stone = 41
	ok(HarbourSite.back(b, 0.5) == {"wood": 0, "stone": 20, "coin": 15}, "half of what was put in comes back")
	# the card
	var t := HarbourSite.card(b, "quay", "Cala")
	ok(t.contains("41% done") and t.contains("Stone: 41 of 100 brought, 59 still to come.") and t.contains("31 coin is paid") and t.contains("first load comes"), "the card: " + t)
	a_day([b], {"stone": 12, "wood": 0})
	ok(HarbourSite.card(b, "quay", "Cala").contains("Yesterday 12 stone came."), "the card says what came yesterday")
	a_day([b], {"stone": 0, "wood": 0})
	ok(HarbourSite.card(b, "quay", "Cala").contains("Nothing came yesterday:\nthere is no stone in Cala."), "and why nothing did")
	# a save and a load in the middle
	var back = str_to_var(var_to_str(SaveGame._clean(b)))
	ok(back == b, "a save keeps it")
	a_day([back], {"stone": 1000, "wood": 0})
	a_day([b], {"stone": 1000, "wood": 0})
	ok(back == b, "and it goes on as it would have")
	# how much of each stands
	var line := HarbourSite.cut_line([Vector2(0, 0), Vector2(10, 0), Vector2(10, 10)], 0.75)
	ok(line == [Vector2(0, 0), Vector2(10, 0), Vector2(10, 5)], "three quarters of a breakwall")
	var q := {"kind": "quay", "poly": [Vector2(0, 0), Vector2(20, 0), Vector2(20, 5), Vector2(12, 9), Vector2(0, 5)], "pts": [Vector2(0, 0), Vector2(20, 0)], "turns": []}
	var was := 0.0
	for k in range(1, 11):
		var cut := HarbourSite.cut_quay(q, k * 0.1)
		var size := Quay.size(PackedVector2Array(cut.poly))
		ok(size > was + 5.0, "each tenth of a quay is more paving (%.1f after %.1f)" % [size, was])
		was = size
		ok((cut.poly as Array).all(func(v): return (v as Vector2).x <= k * 2.0 + 0.05), "and none of it lies further out")
		var far := HarbourSite.cut_quay(q, k * 0.1, true)
		ok((far.poly as Array).all(func(v): return (v as Vector2).x >= 20.0 - k * 2.0 - 0.05), "from the other end too")
	ok(is_equal_approx(was, Quay.size(PackedVector2Array(q.poly))), "the last is the whole")
	print("%d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)
