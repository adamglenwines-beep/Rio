extends SceneTree
## O7 (28 Dec 2026): the salting house takes the leftover fish, crate by crate (scripts/salting.gd).
##   godot --headless --path godot -s tests/salting_test.gd

var checks := 0
var fails := 0


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("FAIL: ", what)


## One boat, eight families at one stall, a salting house `far` metres from the stall.
func plan(n := 12, far := 100.0, more := {}) -> Dictionary:
	var shoppers := []
	for i in 8:
		shoppers.append({"fam": "h%d/0" % i, "stall": "stall:1", "eff": 60.0 + 5.0 * i, "options": [{"stall": "stall:1", "eff": 60.0 + 5.0 * i, "good": "fish"}]})
	var P := {
		"landings": [{"house": "f1", "at": Vector2(0, 0), "n": n, "own": ["f1/0"], "to": "stall:1", "eff": 40.0, "hour": 9.0}],
		"links": [{"from": "store:0", "to": "stall:1", "eff": 80.0, "cart": false, "goods": ["fish"]}],
		"shoppers": shoppers, "carriers": {"mule": 0, "cart": 0, "porter": 4}, "places": ["store:0", "stall:1", "salt:3"], "stock_at": "store:0",
		"salting": {"houses": [{"key": "salt:3", "at": "a", "ways": {"stall:1": far, "store:0": far, "land:f1": far + 40.0}, "store": "store:0", "eff": 60.0}]}}
	P.merge(more, true)
	return P


func town(P: Dictionary, salt := 50, stock := 0, at := {}) -> Dictionary:
	Records.reset()
	LiveFish.reset()
	var T := LiveFish.blank(4)
	LiveFish.towns[0] = T
	LiveFish.new_day(T, 5, P)
	for k in at:
		LiveFish._put(T, k, at[k])
		for b in at[k]:
			T.count.start += int(b[0])
	T["book"] = {"stock": {"salt": salt, "salted_fish": stock}, "limits": {}, "reserves": {}}
	return T


func go(T: Dictionary, hour: float, step := 0.0) -> void:
	var B: Dictionary = T.book
	var h := float(T.hour) if step > 0.0 else hour
	while true:
		h = minf(hour, h + step)
		StockLive.settle(T, B)                                  # (O11 step 4: as the field does it: the stock counts what lies in the store houses)
		Salting.tell(T, B)
		LiveFish.advance(T, h)
		StockLive.follow(T, B)
		Salting.take(T, 0, B)
		if h >= hour:
			return


## Every family has `n` in its larder (the first `none` nothing).
func fill(T: Dictionary, n: int, none := 0) -> void:
	for f in 8:
		var k := "h%d/0" % f
		var m := 0 if f < none else n
		T.count.start += m - LiveFish._larder_n(T, k)
		T.larder[k] = [[m, 5]] if m > 0 else []


func to_salt(T: Dictionary) -> int:
	return Salting.inside(T)


func _init() -> void:
	Trades.ready()
	Records.ready()
	NewTime.ready()
	RealCarry.ready()
	GameUI.ready()
	RealCarry.on = true
	NewTime.on = true
	RealCarry.apply()
	Records.on = true
	var L: Dictionary = Works.cfg.works.salting_house.takes_live if not Salting.rule().is_empty() else {}
	ok(int(L.each_salt) == 2 and int(L.most) == 20, "1 salt for 2 fish, 20 a day")

	# yesterday's fish lies on the stall; nothing goes before the hour, then it is carried, salted at 22:00 and brought in the morning
	var T := town(plan(0), 50, 0, {"stall:1": [[9, 4]]})
	fill(T, 2)
	go(T, 14.9)
	ok(LiveFish.held(T, "stall:1") == 9 and to_salt(T) == 0, "before three in the afternoon nobody touches it")
	go(T, 15.1)
	ok(to_salt(T) == 9 and LiveFish.held(T, "stall:1") == 0 and (T.loads as Array).size() == 3, "at three three porters set out with 3 each: %s" % str(T.loads.map(func(l): return l.n)))
	ok((T.loads as Array).all(func(l): return l.from == "stall:1" and l.to == "salt:3" and l.who == "person"), "from the stall to the salting house")
	go(T, 21.9)
	ok(LiveFish.held_food(T, "salt:3", "fish") == 9 and T.book.stock.salt == 50, "it lies there as fish until the hour at which fish spoils")
	go(T, 22.1)
	ok(LiveFish.held_food(T, "salt:3", "salted_fish") == 9 and int(T.count.spoiled) == 0, "then it is salted fish, and nothing has spoiled")
	ok(int(T.book.stock.salt) == 45, "9 fish take 5 salt: %d left" % int(T.book.stock.salt))
	ok(int(T.book.stock.salted_fish) == 0, "it is not in the stock while it lies in the salting house")
	ok(int(T.book.works_last.salting_house.note.saved.a) == 9 and int(T.book.works_last.salting_house.made.salted_fish) == 9, "the card knows: saved 9")
	ok(LiveFish.balance(T).ok, "every crate is counted: %s" % str(LiveFish.balance(T)))
	LiveFish.new_day(T, 6, plan(0))
	ok(LiveFish.there(T).salted_fish == 9 and int(Salting.less(T, LiveFish.there(T)).salted_fish) == 0, "what is still there is not on any stall")
	go(T, 6.05)
	ok(Salting.fresh(T) == 9 and (T.loads as Array).any(func(l): return l.from == "salt:3" and l.to == "store:0"), "in the morning porters take it to the store house")
	go(T, 9.0)
	ok(int(T.book.stock.salted_fish) == 9 and Salting.fresh(T) == 0 and LiveFish.held_food(T, "store:0", "salted_fish") == 9, "and there it is the town's stock (step 4: crates in the store house): %s" % str(T.book.stock))
	ok(LiveFish.balance(T).ok, "still every crate: %s" % str(LiveFish.balance(T)))

	# families first
	T = town(plan(0), 50, 0, {"stall:1": [[9, 4]]})
	fill(T, 0)
	go(T, 22.1)
	ok(int(T.book.works_last.salting_house.note.saved.a) == 1 and int(T.count.spoiled) == 0, "eight hungry families take eight, the ninth is salted: %s" % str(T.salt_note))
	T = town(plan(0), 50, 0, {"stall:1": [[2, 4]]})
	fill(T, 2)
	T.waiting["stall:1"] = 1
	T.waiting["stall:1|fish"] = 1
	go(T, 15.1)
	ok(LiveFish.held(T, "stall:1") == 1 and to_salt(T) == 1, "the one somebody has set out for stays")
	T = town(plan(0), 50, 0, {"store:0": [[5, 4]]})             # too few carriers until now: it is still in the store house, and families are hungry
	fill(T, 2, 2)
	T.hour = 15.2
	ok(int(Salting.leftover(T, "store:0").fish) == 3, "in a store house what two hungry families can still buy at its stall is left for them: %s" % str(Salting.leftover(T, "store:0")))
	T.hour = 17.5
	ok(int(Salting.leftover(T, "store:0").fish) == 5, "but not when it could no longer be there by dusk")

	# today's fish is not leftover
	T = town(plan(12), 50)
	fill(T, 2)
	go(T, 22.1)
	ok(LiveFish.held(T, "stall:1") == 12 and int(T.salt_note.fish) == 0, "what landed today stays for tomorrow")

	# the limits: a day's most, salt, room in the stock, distance, hands
	var many := {"carriers": {"mule": 1, "cart": 0, "porter": 12}}
	T = town(plan(0, 60.0, many), 50, 0, {"stall:1": [[27, 4]]})
	fill(T, 2)
	go(T, 22.1)
	ok(int(T.salt_note.fish) == 20 and T.salt_note.why == {"busy": 7} and int(T.count.spoiled) == 7, "20 in a day, 7 spoil: %s" % str(T.salt_note))
	T = town(plan(0, 60.0, many), 10, 0, {"stall:1": [[27, 4]]})
	fill(T, 2)
	go(T, 22.1)
	ok(int(T.salt_note.fish) == 20 and T.salt_note.why == {"busy": 7}, "TUNA1: with just the salt it needs for its 20: the house was full, not without salt: %s" % str(T.salt_note))
	T = town(plan(0, 60.0, many), 3, 0, {"stall:1": [[9, 4]]})
	fill(T, 2)
	go(T, 15.1)
	ok(to_salt(T) == 6, "salt for 6: no more than 6 set out")
	go(T, 22.1)
	ok(int(T.salt_note.fish) == 6 and T.salt_note.why == {"salt": 3} and int(T.book.stock.salt) == 0, "no salt: 3 spoil: %s" % str(T.salt_note))
	T = town(plan(0, 60.0, many), 50, int(Works.cfg.works.salting_house.keep_most) - 4, {"stall:1": [[9, 4]]})
	fill(T, 2)
	go(T, 22.1)
	ok(int(T.salt_note.fish) == 4 and T.salt_note.why == {"full": 5}, "room for 4 of the most the town keeps: %s" % str(T.salt_note))
	T = town(plan(0, 60.0, many), 50, int(Works.cfg.works.salting_house.keep_most) - 4, {"stall:1": [[9, 4]]})
	T.book.limits["salted_fish"] = 0
	fill(T, 2)
	go(T, 22.1)
	ok(int(T.salt_note.fish) == 0 and T.salt_note.why == {"full": 9}, "the player's own limit of 0: nothing is salted")
	T = town(plan(0, 300.0), 50, 0, {"stall:1": [[9, 4]]})
	fill(T, 2)
	go(T, 22.1)
	ok(int(T.salt_note.fish) == 0 and T.salt_note.why == {"far": 9} and int(T.count.spoiled) == 9, "too far for a porter: he does not set out: %s" % str(T.salt_note))
	T = town(plan(0, 300.0, many), 50, 0, {"stall:1": [[15, 4]]})
	fill(T, 2)
	go(T, 22.1)
	ok(int(T.salt_note.fish) == 12 and T.salt_note.why == {"hands": 3}, "a mule is there in time: 12 saved: %s" % str(T.salt_note))
	T = town(plan(0, 200.0, {"carriers": {"mule": 0, "cart": 0, "porter": 2}}), 50, 0, {"stall:1": [[9, 4]]})
	fill(T, 2)
	go(T, 22.1)
	ok(int(T.salt_note.fish) == 6 and T.salt_note.why == {"hands": 3}, "two porters, a long way: too few: %s" % str(T.salt_note))

	T = town(plan(0, 60.0, {"carriers": {"mule": 0, "cart": 0, "porter": 0}}), 50, 0, {"stall:1": [[9, 4]]})
	T.plan.salting["sellers"] = {"stall:1": "h0"}
	fill(T, 2)
	go(T, 22.1)
	ok(int(T.salt_note.fish) == 8 and T.salt_note.why == {"hands": 1} and T.busy.has("s1:h0") and T.busy.has("s2:h0"), "no porters at all: an adult and a child of the stall's family go twice, 8: %s" % str(T.salt_note))
	T = town(plan(0, 60.0, {"carriers": {"mule": 0, "cart": 0, "porter": 0}}), 50, 0, {"land:f1": [[4, 4]]})
	T.plan.landings[0].eff = INF
	fill(T, 2)
	go(T, 22.1)
	ok(int(T.salt_note.fish) == 4 and T.busy.has("p1:f1"), "what lies at the boat, with no way to the stall: the fishers take it: %s" % str(T.salt_note))

	# two houses: the nearest first, then the other; anchovies and tuna too, shellfish and lemons not
	var two := plan(0, 60.0, many)
	two.salting.houses.append({"key": "salt:4", "at": "b", "ways": {"stall:1": 90.0}, "store": "", "eff": INF})
	two.places.append("salt:4")
	T = town(two, 50, 0, {"stall:1": [[14, 4], [6, 4, "anchovies"], [5, 4, "tuna"], [4, 4, "shellfish"], [3, 4, "lemons"]]})
	fill(T, 2)
	go(T, 22.1)
	ok(int(T.salt_note.saved.a) == 20 and int(T.salt_note.saved.b) == 5, "the nearest takes 20, the other the rest: %s" % str(T.salt_note))
	ok(int(T.count.spoiled) == 4 and LiveFish.held_food(T, "stall:1", "lemons") == 3, "shellfish spoils, lemons lie there still")
	ok(int(T.book.stock.salted_fish) == 5, "with no store house in reach it is the town's from the salting house")
	ok(int(T.told.anchovies.salting) == 6 and int(T.told.tuna.salting) == 5 and int(T.told.fish.salting) == 14, "the records know each food")
	ok(LiveFish.balance(T).ok, "every crate: %s" % str(LiveFish.balance(T)))
	LiveFish.place_gone(3, 4)                                   # one is pulled down in the night
	ok(LiveFish.held(T, "salt:3") == 20 and T.plan.salting.houses.size() == 1 and T.plan.salting.houses[0].key == "salt:3", "a salting house is taken away: the other has its goods, under its new number")
	T = town(plan(0), 50, 0, {"stall:1": [[9, 4]]})
	fill(T, 2)
	go(T, 15.1)
	LiveFish.place_gone(3)
	go(T, 22.1)
	ok(to_salt(T) == 0 and LiveFish.balance(T).ok and LiveFish.held(T, "stall:1") == 0 and int(T.count.spoiled) == 9 - LiveFish._sum(T.loads.map(func(l): return [l.n])), "the only one gone while they are on their way: back to the stall, and lost: %s" % str(T.count))

	# off, or no real carrying: nobody carries any
	Works.on = false
	T = town(plan(0), 50, 0, {"stall:1": [[9, 4]]})
	fill(T, 2)
	go(T, 22.1)
	ok(int(T.count.spoiled) == 9 and not T.has("salt_note"), "works switched off: it spoils")
	Works.on = true

	# thirty days: a slow game and a fast one give the same, and a save in the middle of the way changes nothing
	var ends := []
	for step in [0.0, 0.11, 0.7]:
		T = town(plan(14), 200)
		for d in range(5, 35):
			if d > 5:
				LiveFish.new_day(T, d, plan(14 + d % 5))
			go(T, 15.6, step)
			if step == 0.7 and d == 12:
				var B: Dictionary = T.book
				LiveFish.from_save(str_to_var(var_to_str(LiveFish.to_save())))
				T = LiveFish.towns[0]
				ok(T.book.stock == B.stock, "saved in the middle of the way")
			go(T, 30.0, step)
			T.book.stock.salted_fish = maxi(0, int(T.book.stock.salted_fish) - 5)
		StockLive.settle(T, T.book)                            # (step 4: the last night's salt and what was taken by hand leave the store house too)
		ends.append([T.count, T.book.stock])
		ok(LiveFish.balance(T).ok, "thirty days, every crate: %s" % str(LiveFish.balance(T)))
	ok(ends[0] == ends[1] and ends[0] == ends[2], "slow and fast: the same: %s" % str(ends))
	ok(int(ends[0][0].salted) > 100, "and it was worth it: %s" % str(ends[0][0]))

	# the day ahead (the arrows on the map) shows both ways
	T = town(plan(0), 50, 0, {"stall:1": [[9, 4]]})
	fill(T, 2)
	Salting.tell(T, T.book)
	while not (LiveFish._ahead.get(0, {}) as Dictionary).has("flows"):
		LiveFish.look_ahead(50.0)
	var seen := LiveFish.flows(0).map(func(f): return "%s>%s %s" % [f.from, f.to, f.good])
	ok(seen.has("stall:1>salt:3 fish") and seen.has("salt:3>store:0 salted_fish"), "arrows: %s" % str(seen))
	ok(LiveFish.held(T, "stall:1") == 9 and int(T.book.stock.salt) == 50, "and nothing has moved for it")

	# the card
	var B := {"stock": {"salt": 0, "salted_fish": 100}, "works_last": {"salting_house": {"note": {"saved": {"a": 9}, "why": {"far": 4}}}}}
	var C := Salting.card(B, "a")
	ok(C.map(func(l): return l.words) == ["Saved 9 last night", "4 spoiled: too far to carry", "100 in town: enough", "No salt: comes by ship"], "the card: %s" % str(C.map(func(l): return l.words)))
	print("Salting tests: %d checks, %d failed" % [checks, fails])
	quit(1 if fails else 0)
