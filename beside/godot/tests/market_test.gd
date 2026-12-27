extends SceneTree
## Tests for A1 (scripts/market.gd, and the cap in Trades.work): a market's daily selling cap per good.
##   godot --headless --path godot -s tests/market_test.gd

const T := preload("res://scripts/trades.gd")
const H := preload("res://scripts/households.gd")
const R := preload("res://scripts/routes.gd")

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
	return {"id": id, "at": Vector2(x, 4.0), "y": 0.0, "home_floors": floors, "function": function, "near": {"lemons": 5.0}}


func svc(kind: String, x: float) -> Dictionary:
	return {"kind": kind, "at": Vector2(x, -3.0), "y": 0.0}


## Town B: one lemon grower family, a lemon stall, `homes` plain homes, and a store house if asked.
func town_b(homes: int, store: bool) -> Dictionary:
	var hs := [house("grower", 10, "lemon_grower")]
	for i in homes:
		hs.append(house("h%d" % i, 20 + i * 6))
	var sv := [svc("lemon_stall", 30)]
	if store:
		sv.append(svc("store_house", 16))
	return {"lanes": [lane(0, 200)], "houses": hs, "services": sv}


func _init() -> void:
	T.ready()
	H.ready()
	Market.ready()
	R.ready()
	var hh = H.new()
	var feeds := int(T.cfg.trades.lemon_grower.feeds)
	ok(feeds >= 5, "the test needs a grower to make at least 5 lemons (it makes %d)" % feeds)
	var spare := feeds - 1                                  # the family eats one share itself

	# the settings: no entry = no limit; + gives `first`; - from no limit gives 0; clear takes it away
	var book := {}
	ok(Market.cap(book, "lemons") == -1 and Market.words(book, "lemons") == "no limit", "no entry: no limit")
	ok(Market.change(book, "lemons", 1) == int(Market.cfg.first), "a first click on + gives %d" % int(Market.cfg.first))
	ok(Market.change(book, "lemons", -1) == int(Market.cfg.first) - 1, "then - takes one off")
	Market.clear(book, "lemons")
	ok(Market.cap(book, "lemons") == -1, "clearing it gives no limit again")
	ok(Market.change(book, "lemons", -1) == 0 and Market.words(book, "lemons") == "not sold", "- from no limit gives 0: not sold")
	ok(Market.change(book, "lemons", -1) == 0, "a cap never goes below 0")
	for i in 300:
		Market.change(book, "lemons", 1)
	ok(Market.cap(book, "lemons") == int(Market.cfg.most), "nor above the most (%d)" % int(Market.cfg.most))
	ok(Market.goods().has("lemons") and Market.goods().has("fish") and Market.stall_of("lemons") == "lemon_stall", "every good with a stall can be capped")
	ok(Market.room({}, "lemons", 50) > 1000 and Market.room({"lemons": 2}, "lemons", 1) == 1 and Market.room({"lemons": 2}, "lemons", 5) == 0, "room under a cap")

	# 1. blank: sold as before
	var town := town_b(8, false)
	var w: Dictionary = T.work(town, hh)
	var before := int(w.goods.lemons.sold)
	ok(before == mini(spare, 7), "no cap: the stall sells its lemons to the homes in reach (%d sold; one home is the seller's too)" % before)
	town["caps"] = {}
	w = T.work(town, hh)
	ok(int(w.goods.lemons.sold) == before and int(w.goods.lemons.get("capped", 0)) == 0, "an empty list of caps changes nothing")
	town["caps"] = {"fish": 0}
	w = T.work(town, hh)
	ok(int(w.goods.lemons.sold) == before, "a cap on another good changes nothing for lemons")

	# 2. a cap of 2: no more than 2 sold; the rest is left for the boats
	town["caps"] = {"lemons": 2}
	w = T.work(town, hh)
	ok(int(w.goods.lemons.sold) == 2, "capped at 2: 2 sold (%d)" % int(w.goods.lemons.sold))
	ok(int(w.goods.lemons.left) == spare - 2, "the other %d are left unsold (%d)" % [spare - 2, int(w.goods.lemons.left)])
	ok(w.supplied.food.has("grower/0"), "the grower family still eats its own lemons")
	ok(w.why.any(func(y): return str(y.reason) == "capped" and bool(y.soft) and int(y.n) == spare - 2), "the Production screen is told why, as the player's own choice")

	# 3. zero: not sold at all
	town["caps"] = {"lemons": 0}
	w = T.work(town, hh)
	ok(int(w.goods.lemons.sold) == 0 and int(w.goods.lemons.left) == spare, "a cap of 0: none sold, all %d left" % spare)
	var bought := 0
	for k in w.had.lemons:
		bought += 0 if str(k).begins_with("grower/") else 1
	ok(bought == 0, "no home got lemons")

	# 4. with a store house: what is over the cap stays in the store
	town = town_b(8, true)
	town["caps"] = {"lemons": 2}
	w = T.work(town, hh)
	ok(int(w.goods.lemons.sold) == 2, "with a store house: 2 sold")
	ok(int(w.stalls[0].stock) == 2, "only 2 were carried on to the stall (%d)" % int(w.stalls[0].stock))
	ok(int(w.goods.lemons.in_store) == spare - 2 and int(w.stores[0].left.get("lemons", 0)) == spare - 2, "the other %d wait in the store house (%s)" % [spare - 2, w.stores[0].left])
	ok(not w.why.any(func(y): return str(y.reason) == "no_carrier"), "and nobody is told a carrier is missing")
	town["caps"] = {"lemons": 0}
	w = T.work(town, hh)
	ok(int(w.stalls[0].stock) == 0 and int(w.stores[0].left.get("lemons", 0)) == spare, "a cap of 0: everything stays in the store")

	# 5. the unsold lemons leave on a boat route to town A
	town["caps"] = {"lemons": 2}
	w = T.work(town, hh)
	R.reset()
	var docks := {0: true, 1: true}
	var made: Dictionary = R.add(1, 0, "lemons", "gozzo", docks)
	ok(made.has("id") or made.get("why", "") == "", "a lemon route from town B (1) to town A (0): %s" % made)
	var books := {0: {"id": 0, "stock": {}, "purse": 0}, 1: {"id": 1, "stock": {}, "purse": 0}}
	var G: Dictionary = w.goods.lemons
	var left := {1: {"lemons": int(G.left) + int(G.no_stall) + int(G.in_store)}}
	var sent := 0
	for d in 12:
		for t in R.day(books, left):
			sent += int(t.units)
	ok(sent > 0 and int(books[0].get("brought", {}).get("lemons", 0)) > 0, "the boat carried the held lemons to town A (%d over 12 days)" % sent)
	var uncapped: Dictionary = T.work(town_b(8, true), hh)
	var GU: Dictionary = uncapped.goods.lemons
	ok(int(GU.left) + int(GU.no_stall) + int(GU.in_store) < int(left[1].lemons), "more is left for the boat than with no cap (%d against %d)" % [int(left[1].lemons), int(GU.left) + int(GU.no_stall) + int(GU.in_store)])

	# 6. a kept good (salted fish) under a cap: sold from the stock up to the cap, the rest stays in the stock
	var st := town_b(8, false)
	st.services = [svc("salted_fish_stall", 30)]
	st.houses.remove_at(0)
	st["stock"] = {"salted_fish": 40}
	w = T.work(st, hh)
	var free := int(w.goods.salted_fish.sold)
	st["caps"] = {"salted_fish": 1}
	w = T.work(st, hh)
	ok(free > 1 and int(w.goods.salted_fish.sold) == 1 and int(w.used.get("salted_fish", 0)) == 1, "salted fish: %d sold with no cap, 1 with a cap of 1, and only 1 leaves the stock" % free)

	# 7. switched off: caps are ignored
	Market.on = false
	ok(Market.of({"caps": {"lemons": 0}}).is_empty() and Market.cap({"caps": {"lemons": 0}}, "lemons") == -1, "switched off: no caps")
	Market.on = true
	print("Market tests: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)
