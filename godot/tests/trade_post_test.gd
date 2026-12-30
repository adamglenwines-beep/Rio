extends SceneTree
## Tests for the off-map trade post (scripts/trade_post.gd, J6). Run from the repo root:
##   godot --headless --path godot -s tests/trade_post_test.gd

const TP := preload("res://scripts/trade_post.gd")
var fails := 0
var checks := 0


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("FAIL: ", what)


func _init() -> void:
	TP.ready()
	var C: Dictionary = TP.cfg
	var book := {"purse": 0, "stock": {"stone": 20, "wood": 3}}
	var post: Dictionary = TP.of(book)
	ok(book.has("post") and post.export.is_empty() and post.import.is_empty(), "a town's post starts with nothing set")
	# what can be traded
	ok(TP.can_export("wine") and TP.can_export("fish") and TP.can_export("lemons"), "wine, fish and lemons can be exported")
	ok(TP.can_import("fibre") and not TP.can_export("fibre"), "fibre can only be imported")
	ok(not TP.can_import("fish") and TP.can_import("wine"), "wine can be imported since TRADE1, fish cannot")
	ok(TP.stored("stone") and not TP.stored("wine"), "stone is a stored good, wine a day good")
	# settings
	ok(TP.toggle_export(post, "wine") and post.export.has("wine"), "export of wine switched on")
	ok(not TP.toggle_export(post, "fibre") and not post.export.has("fibre"), "a good with no selling price cannot be exported")
	ok(TP.change_import(post, "fibre", 2) == 2 * int(C.import_step), "two clicks ask for two steps of fibre")
	ok(TP.change_import(post, "fibre", 99) == int(C.import_most), "an import is held to the most allowed")
	ok(TP.change_import(post, "fibre", -99) == 0 and not post.import.has("fibre"), "and can be taken back to nothing")
	ok(TP.change_import(post, "fish", 1) == 0, "a good with no buying price cannot be imported")
	# the days between calls
	var every := int(C.ship.every_days)
	var called := false
	for d in every:
		called = TP.day(post, {"wine": 3, "fish": 4})
		if d < every - 1:
			ok(not called, "no ship on day %d" % (d + 1))
	ok(called, "the ship calls on day %d" % every)
	ok(int(post.waiting.get("wine", 0)) == 3 * every, "the unsold wine of each day waits for the ship")
	ok(not post.waiting.has("fish"), "fish is not exported, so none is put by")
	for d in 200:
		TP.day(post, {"wine": 9})
	ok(int(post.waiting.wine) == int(C.waiting_most), "only so much waits; the rest spoils")
	post.waiting.wine = 6
	# a visit: sells
	TP.toggle_export(post, "stone")
	var r: Dictionary = TP.visit(book)
	ok(int(r.sold.get("wine", 0)) == 6 and int(post.waiting.wine) == 0, "the ship buys the wine that waited")
	ok(int(r.sold.get("stone", 0)) == 20 - TradePost.keeps("stone") and int(book.stock.stone) == TradePost.keeps("stone"), "it buys stone down to what the town keeps")
	ok(int(r.earned) == int(floor(6 * float(C.goods.wine.sell) + (20 - TradePost.keeps("stone")) * float(C.goods.stone.sell) + 0.0001)), "the coin earned is units times price, in whole coin (K1: a price may be part of a coin)")
	ok(int(book.purse) == int(r.earned), "the coin goes into that town's purse")
	ok(int(post.days) == 0, "the count of days starts again")
	# a visit: buys while the purse lasts
	TP.toggle_export(post, "stone")
	TP.toggle_export(post, "wine")
	book.purse = 7
	TP.change_import(post, "fibre", 2)
	r = TP.visit(book)
	ok(int(r.bought.get("fibre", 0)) == 7 / int(C.goods.fibre.buy), "imports stop when the purse is empty")
	ok(int(book.stock.get("fibre", 0)) == int(r.bought.fibre) and int(book.purse) == 7 - int(r.spent), "bought goods go to the stock and the coin leaves the purse")
	book.purse = 1000
	TP.change_import(post, "fibre", 99)
	TP.change_import(post, "wood", 99)
	r = TP.visit(book)
	var total := 0
	for g in r.bought:
		total += int(r.bought[g])
	ok(total == mini(int(C.ship.hold), 2 * int(C.import_most)), "the ship brings no more than its hold")
	ok(int(r.bought.get("fibre", 0)) == int(C.import_most), "imports are bought in the listed order")
	# nothing set: nothing happens
	var quiet := {"purse": 50, "stock": {"stone": 30}}
	r = TP.visit(quiet)
	ok(int(quiet.purse) == 50 and int(quiet.stock.stone) == 30 and r.sold.is_empty() and r.bought.is_empty(), "a post with nothing set changes nothing")
	# two towns stay apart
	var other := {"purse": 0, "stock": {}}
	TP.toggle_export(TP.of(other), "wine")
	ok(not TP.of(quiet).export.has("wine"), "one town's settings are not another's")
	# the ship's day
	ok(str(TP.ship_at(0.0).state) == "away" and str(TP.ship_at(0.99).state) == "away", "the ship is away at dawn and dusk")
	var mid_in := (float(C.ship.sail.in_from) + float(C.ship.sail.in_to)) * 0.5
	ok(str(TP.ship_at(mid_in).state) == "in" and absf(float(TP.ship_at(mid_in).t) - 0.5) < 0.01, "half way through the morning leg it is half way in")
	ok(str(TP.ship_at((float(C.ship.sail.in_to) + float(C.ship.sail.out_from)) * 0.5).state) == "docked", "it lies at the dock at midday")
	ok(str(TP.ship_at((float(C.ship.sail.out_from) + float(C.ship.sail.out_to)) * 0.5).state) == "out", "and sails away in the afternoon")
	ok(TP.words({"sold": {"wine": 6}, "bought": {}, "earned": 30, "spent": 0}).contains("6 wine") , "the message names what was sold")
	print("Trade post tests: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)
