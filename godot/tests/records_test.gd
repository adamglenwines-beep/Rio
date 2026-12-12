extends SceneTree
## P1: the production records add up against the stock.   godot --headless --path godot --script res://tests/records_test.gd

var checks := 0
var failed := 0

func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		failed += 1
		print("FAILED: ", what)


func _init() -> void:
	Records.ready()
	Trades.ready()
	Routes.ready()
	var was_on := Records.on
	Records.on = true
	Records.reset()
	# 1. keys and names
	ok(Records.day_key("fish") == "fish", "fish is kept under its own name")
	ok(Records.day_key("wood") == "fuel", "the woodcutters' day good is kept as fuel (wood is the stored good)")
	ok(Records.is_stored("stone") and Records.is_stored("wood") and Records.is_stored("coin") and not Records.is_stored("fish"), "stone, wood and coin are stored; fish is a day good")
	ok(Records.name_of("fuel") == "firewood", "fuel reads as firewood")
	for r in Records.cfg.reasons:
		ok(Records.SIDES.has(str(Records.cfg.reasons[r].side)), "reason %s has a known side" % r)
	# 2. a made-up town, 40 days of made-up flows: every entry adds up, with nothing unexplained
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var stock := {"stone": 10, "wood": 4}
	var purse := 50
	Records.begin(0, stock, purse)
	var sum := {"made": 0, "used": 0, "in": 0, "out": 0, "lost": 0}
	for d in range(1, 41):
		var made := rng.randi_range(0, 6)
		stock.stone += made
		Records.note(0, "stone", "made", made)
		var over := maxi(0, int(stock.stone) - 30)
		stock.stone -= over
		Records.note(0, "stone", "heap_full", over)
		var spend := mini(int(stock.stone), rng.randi_range(0, 5))
		stock.stone -= spend
		Records.note(0, "stone", "building", spend)
		var sent := mini(int(stock.stone), rng.randi_range(0, 2))
		stock.stone -= sent
		Records.note(0, "stone", "route_out", sent)
		var got := rng.randi_range(0, 2)
		stock.wood += got
		Records.note(0, "wood", "ship_in", got)
		purse += 9
		Records.note(0, "coin", "rent", 9)
		purse -= 4
		Records.note(0, "coin", "upkeep", 4)
		sum.made += made
		sum.used += spend
		sum.out += sent
		sum.lost += over
		var e := Records.close(0, d, stock, purse)
		ok(Records.fault(e) == "", "day %d adds up (%s)" % [d, Records.fault(e)])
		ok(int(e.goods.stone.stock) == int(stock.stone), "day %d: the entry's stone is the stock's" % d)
	var all: Array = Records.series([0], "stone", "made", 400).values
	var t := 0.0
	for v in all:
		t += v
	ok(all.size() == 40 and int(t) == int(sum.made), "the made column over 40 days is what was made (%d of %d)" % [int(t), int(sum.made)])
	for f in ["used", "out", "lost"]:
		t = 0.0
		for v in Records.series([0], "stone", f, 400).values:
			t += v
		ok(int(t) == int(sum[f]), "the %s column adds up (%d of %d)" % [f, int(t), int(sum[f])])
	var first: Dictionary = Records.days[0][0].goods.stone
	ok(int(first.start) == 10, "the first day starts from the stock the town began with")
	ok(int(first.start) + int(sum.made) - int(sum.used) - int(sum.out) - int(sum.lost) == int(stock.stone), "start + made - used - sent - lost over the whole run = the stock now")
	ok(Records.series([0], "stone", "stock", 7).values.size() == 7 and Records.series([0], "stone", "stock", 7).first == 34, "a week's span gives the last 7 days")
	ok(int(Records.series([0], "coin", "stock", 1).values[0]) == purse, "coin is recorded too")
	# 3. a change nobody noted shows as "other", and the fault check says so
	stock.stone += 5
	var odd := Records.close(0, 41, stock, purse)
	ok(int(odd.goods.stone.by.get("other_in", 0)) == 5, "5 stone from nowhere are kept as other")
	ok(Records.fault(odd) != "", "and the entry is reported as not accounted for")
	ok(int(odd.goods.stone.start) + int(odd.goods.stone.made) + int(odd.goods.stone["in"]) - int(odd.goods.stone.used) - int(odd.goods.stone.out) - int(odd.goods.stone.lost) == int(odd.goods.stone.stock), "it still adds up to the stock")
	# 4. day goods from a day's work: made + brought = used + sent + lost
	var work := {"goods": {"fish": {"caught": 20, "own": 4, "carried": 16, "no_stall": 0, "sold": 11, "left": 7, "in_store": 0, "brought": 2},
		"wood": {"caught": 10, "own": 1, "sold": 6, "left": 0, "no_stall": 3, "in_store": 0}},
		"why": [{"good": "fish", "reason": "no_workers", "n": 3, "words": "The fish stall has no seller", "at": Vector2(1, 2), "id": "service 0"}]}
	var e2 := Records.close(0, 42, stock, purse, work, [{"good": "stone", "reason": "no_carrier", "n": 1, "words": "1 home going up slowly", "at": Vector2.ZERO, "id": "sites"}], {"fish": 5})
	ok(Records.fault(e2) == "", "the day goods add up (%s)" % Records.fault(e2))
	ok(int(e2.goods.fish.made) == 20 and int(e2.goods.fish["in"]) == 2 and int(e2.goods.fish.used) == 15 and int(e2.goods.fish.out) == 5 and int(e2.goods.fish.lost) == 2, "fish: 20 made, 2 brought, 15 used, 5 shipped, 2 lost")
	ok(e2.goods.has("fuel") and not e2.goods.has("clothing"), "firewood is under fuel; goods with nothing going on are left out")
	ok(int(e2.goods.fuel.lost) == 3, "firewood nobody could fetch is lost")
	ok(e2.idle.size() == 2, "the idle list has the trades' reasons and the others'")
	ok(Records.latest_idle([0]).size() == 2 and int(Records.latest_idle([0])[0].town) == 0, "the latest idle list names the town")
	ok(Records.idle_words(e2.idle[0]) == "The fish stall has no seller", "an idle maker reads in plain words")
	ok(Records.idle_words({"who": "2 fishing families", "reason": "no_boat"}) == "2 fishing families: no boat", "and without its own words, from the reason")
	ok(int(Records.latest_by([0], "fish").get("bought", 0)) == 11, "the latest breakdown says who used it")
	# 5. two towns add up in a series; keys are listed stored goods first
	Records.begin(1, {"stone": 3}, 5)
	Records.note(1, "stone", "made", 4)
	Records.close(1, 42, {"stone": 7}, 5)
	ok(int(Records.series([0, 1], "stone", "stock", 1).values[0]) == int(stock.stone) + 7, "two towns' stock adds up")
	ok(int(Records.series([1], "stone", "made", 1).values[0]) == 4, "one town's own line")
	var ks := Records.keys([0, 1])
	ok(ks.find("stone") < ks.find("fish") and ks.has("coin") and ks.has("fuel"), "keys: stored goods first")
	# 6. old days are forgotten; idle lists sooner
	var keep := int(Records.cfg.keep_days)
	Records.cfg.keep_days = 10
	for d in range(43, 60):
		Records.close(0, d, stock, purse, work)
	ok(Records.days[0].size() == 10, "only keep_days entries are kept")
	ok(not Records.days[0][0].has("idle") and Records.days[0][-1].has("idle"), "idle lists are kept for the latest days only")
	Records.cfg.keep_days = keep
	# 7. the switch: off = nothing is written
	Records.on = false
	Records.note(0, "stone", "made", 99)
	ok(Records.close(0, 60, stock, purse).is_empty() and Records.days[0].size() == 10, "off: no entry")
	Records.on = true
	var e3 := Records.close(0, 61, stock, purse)
	ok(int(e3.goods.stone.made) == 0, "off: the note was not kept")
	Records.drop(1)
	ok(not Records.days.has(1), "a town that is gone is forgotten")
	# 8. the rules note what they change: a building bought, a rent day, a route, the trade ship
	Coin.reset()
	var b := Towns.book()
	b.stock = {"stone": 40, "wood": 10}
	b.purse = 500
	Records.begin(int(b.id), b.stock, int(b.purse))
	ok(Coin.pay("fountain"), "a fountain is paid for")
	Coin.rent_day([])
	Trades.day({"made": {"stone": 4}, "used": {}, "stores": [1]}, int(b.id))
	var e4 := Records.close(int(b.id), 1, b.stock, int(b.purse))
	ok(Records.fault(e4) == "", "bought building + rent day + quarry: accounted for (%s)" % Records.fault(e4))
	ok(int(e4.goods.coin.by.get("building", 0)) == Coin.cost("fountain"), "the coin entry names the building's price")
	ok(int(e4.goods.stone.made) == 4, "the quarry's stone is in the made column")
	Trades.day({"made": {"stone": 100}, "used": {}, "stores": []}, int(b.id))
	var e5 := Records.close(int(b.id), 2, b.stock, int(b.purse))
	ok(Records.fault(e5) == "" and int(e5.goods.stone.lost) > 0, "stone over the loose heap is recorded as lost (%d)" % int(e5.goods.stone.lost))
	Records.reset()
	Records.on = was_on
	print("Records tests: %d checks, %d failed" % [checks, failed])
	quit(1 if failed > 0 else 0)
