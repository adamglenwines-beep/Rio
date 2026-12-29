extends SceneTree
## Tests for B2 (v1.187): a stall on a piazzetta is a market of its own: its own caps, its own reach.
##   godot --headless --path godot -s tests/piazzetta_market_test.gd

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


func house(id: String, x: float, function := "home") -> Dictionary:
	return {"id": id, "at": Vector2(x, 4.0), "y": 0.0, "home_floors": 1, "function": function, "near": {"lemons": 5.0}}


func svc(kind: String, x: float) -> Dictionary:
	return {"kind": kind, "at": Vector2(x, -3.0), "y": 0.0}


func piazzetta(x: float) -> Dictionary:
	return {"kind": "piazzetta", "at": Vector2(x, -5.0), "y": 0.0,
		"piazza_poly": PackedVector2Array([Vector2(x - 7, -9), Vector2(x + 7, -9), Vector2(x + 7, -1), Vector2(x - 7, -1)])}


## A long town: the main piazza's lemon stall at x 30 with a grower and `near` homes by it; `far` homes
## round x `fx`, with a grower of their own. `pz` = a piazzetta there, `stall` = a lemon stall on it.
func town(near: int, far: int, fx: float, pz: bool, stall: bool) -> Dictionary:
	var hs := [house("grower", 10, "lemon_grower"), house("grower2", fx - 14, "lemon_grower")]
	for i in near:
		hs.append(house("n%d" % i, 20 + i * 6))
	for i in far:
		hs.append(house("f%d" % i, fx - 6 + i * 6))
	var sv := [svc("lemon_stall", 30)]
	if pz:
		sv.append(piazzetta(fx))
	if stall:
		sv.append(svc("lemon_stall", fx))
	return {"lanes": [lane(0, fx + 60)], "houses": hs, "services": sv}


func fed(w: Dictionary, prefix: String) -> int:
	var n := 0
	for k in w.supplied.get("food", {}):
		if str(k).begins_with(prefix):
			n += 1
	return n


func _init() -> void:
	T.ready()
	H.ready()
	Market.ready()
	Towns.ready()
	var hh = H.new()
	var reach := float(H.cfg.needs.food.reach)
	var fx := 30.0 + reach * 3.0                              # well out of reach of the main piazza's stall
	var key := Towns._rkey(Vector2(fx, -5.0))

	# where a stall may stand, and which market it is
	var t0 := town(4, 4, fx, true, true)
	ok(Towns.market_of(Vector2(fx, -3.0), t0.services) == key and Towns.market_of(Vector2(30, -3), t0.services) == "", "a stall on a piazzetta is that piazzetta's market; one elsewhere is the main piazza's")
	var with_well: Array = [{"kind": str(Towns.cfg.well), "at": Vector2(30, -20), "y": 0.0}] + t0.services
	ok(Towns.stall_check("lemon_stall", Vector2(fx, -5.0), with_well, 1.0) == "", "a stall may stand on a piazzetta paving: " + Towns.stall_check("lemon_stall", Vector2(fx, -5.0), with_well, 1.0))
	ok(Towns.stall_check("lemon_stall", Vector2(fx + 6.6, -5.0), with_well, 1.0) != "", "but not at its very edge")
	ok(Towns.stall_check("lemon_stall", Vector2(fx + 30.0, -5.0), with_well, 1.0) != "", "nor off the paving")
	ok(Towns.town_at(Vector2(fx, -5.0), with_well) == 2, "the piazzetta is found as the paving under it")

	# 1. no stall out there: the far homes are out of reach
	var w: Dictionary = T.work(town(4, 4, fx, true, false), hh)
	print("far homes fed with no stall: ", fed(w, "f"), "; near: ", fed(w, "n"), " reach ", reach)
	ok(fed(w, "n") == 4 and fed(w, "f") == 0, "with no stall near them the 4 far homes get no lemons (%d did); the 4 near ones do (%d)" % [fed(w, "f"), fed(w, "n")])

	# 2. a stall on the piazzetta feeds them
	var t2 := town(4, 4, fx, true, true)
	w = T.work(t2, hh)
	ok(fed(w, "f") == 4 and fed(w, "n") == 4, "a stall on a piazzetta near them feeds the 4 far homes (%d) and the near ones still eat (%d)" % [fed(w, "f"), fed(w, "n")])
	ok(str(w.stalls[1].market) == key and str(w.stalls[0].market) == "", "the day's work knows each stall's market")
	ok(int(w.market_sold.get(key + "|lemons", 0)) == 4 and int(w.market_sold.get("|lemons", 0)) == 4, "each market's sales are counted apart (4 and 4)")

	# 3. the piazzetta's own cap holds only the piazzetta
	t2["caps_at"] = {key: {"lemons": 1}}
	w = T.work(t2, hh)
	ok(fed(w, "f") == 1 and fed(w, "n") == 4, "a cap of 1 on the piazzetta: 1 far home fed (%d), all 4 near ones (%d)" % [fed(w, "f"), fed(w, "n")])
	var capped := false
	for y in w.why:
		capped = capped or str(y.reason) == "capped"
	ok(capped and int(w.goods.lemons.get("capped", 0)) > 0, "and the Production screen says lemons are held by a cap")

	# 4. the main piazza's cap holds only the main piazza
	t2.erase("caps_at")
	t2["caps"] = {"lemons": 0}
	w = T.work(t2, hh)
	ok(fed(w, "f") == 4 and fed(w, "n") == 0, "lemons not sold on the main piazza: the piazzetta still feeds its 4 (%d), the near homes get none (%d)" % [fed(w, "f"), fed(w, "n")])

	# 5. a store house between two markets: a full market is passed over, the other gets the rest
	var t5 := town(6, 6, 30.0 + reach * 0.9, true, true)
	t5.services.append(svc("store_house", 30.0 + reach * 0.45))
	w = T.work(t5, hh)
	var both := int(w.stalls[0].get("from_store", 0)) > 0 and int(w.stalls[1].get("from_store", 0)) > 0
	var key5 := Towns._rkey(Vector2(30.0 + reach * 0.9, -5.0))
	t5["caps_at"] = {key5: {"lemons": 2}}
	var w5: Dictionary = T.work(t5, hh)
	if both:
		ok(int(w5.stalls[1].get("from_store", 0)) <= 2 and int(w5.stalls[0].get("from_store", 0)) >= int(w.stalls[0].get("from_store", 0)), "a store sends the capped piazzetta no more than its cap (%d) and the main stall the rest (%d, was %d)" % [int(w5.stalls[1].get("from_store", 0)), int(w5.stalls[0].get("from_store", 0)), int(w.stalls[0].get("from_store", 0))])
	else:
		print("note: the store did not reach both stalls (%d, %d): store check skipped" % [int(w.stalls[0].get("from_store", 0)), int(w.stalls[1].get("from_store", 0))])

	# 6. the caps are kept per market, and switched off they are all ignored
	var book := {}
	Market.change(Market.holder(book, key), "lemons", 1)
	ok(Market.cap(Market.holder(book, key), "lemons") == int(Market.cfg.first) and Market.cap(book, "lemons") == -1, "a piazzetta's cap does not set the main piazza's")
	ok(Market.at_all(book).has(key) and int(Market.at_all(book)[key].lemons) == int(Market.cfg.first), "the town's day is given every piazzetta's caps")
	Market.on = false
	ok(Market.at_all(book).is_empty(), "switched off: none")
	Market.on = true
	print("Piazzetta market tests: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)
