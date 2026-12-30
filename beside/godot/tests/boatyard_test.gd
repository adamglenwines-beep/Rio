extends SceneTree
## S3: boats are built, not free. Run: godot --headless --path godot --script tests/boatyard_test.gd

var passed := 0
var failed := 0


func check(what: String, ok: bool) -> void:
	if ok:
		passed += 1
	else:
		failed += 1
		print("  FAIL ", what)


func _init() -> void:
	load("res://scripts/trades.gd").fleet_off = true   # F2 (v1.212): these checks hold the rule before it (a gozzo for every fishing family); the new rule has tests/fleet_test.gd
	Boatyard.ready()
	Boatyard.on = true
	var G: Dictionary = Boatyard.cfg.build.gozzo
	var b := {"stock": {"wood": int(G.wood) * 2}, "purse": int(G.coin) * 2}
	Boatyard.fleet(b, true)
	check("the first town starts with the boats in the data", Boatyard.owned(b, "gozzo") == int(Boatyard.cfg.start.gozzo))
	var other := {}
	check("another town starts with none", Boatyard.owned(other, "gozzo") == 0)

	var used := {"gozzo": int(Boatyard.cfg.start.gozzo)}
	check("all in use: none free, and it says why", Boatyard.spare(b, "gozzo", used) == 0 and Boatyard.cannot_take(b, "gozzo", used) != "")
	check("one fewer in use: one free", Boatyard.cannot_take(b, "gozzo", {"gozzo": int(used.gozzo) - 1}) == "")
	check("a kind the town has none of", Boatyard.cannot_take(b, "leudo", {}).contains("no leudo"))

	check("no boatyard: no order", Boatyard.order(b, "gozzo", 0) != "" and Boatyard.orders(b).is_empty())
	check("an order is taken with a yard", Boatyard.order(b, "gozzo", 1) == "")
	check("and paid for at once", int(b.stock.wood) == int(G.wood) and int(b.purse) == int(G.coin))
	check("the boat is not there yet", Boatyard.owned(b, "gozzo") == int(Boatyard.cfg.start.gozzo))
	for i in int(G.days) - 1:
		check("still building on day %d" % (i + 1), Boatyard.day(b, 1).is_empty())
	var out: Array = Boatyard.day(b, 1)
	check("launched after its days of work", out == ["gozzo"] and Boatyard.owned(b, "gozzo") == int(Boatyard.cfg.start.gozzo) + 1 and Boatyard.orders(b).is_empty())

	Boatyard.order(b, "gozzo", 1)
	for i in 10:
		Boatyard.day(b, 0)
	check("no boatwright: no work is done however long it waits", Boatyard.orders(b).size() == 1 and int(Boatyard.orders(b)[0].left) == int(G.days))
	check("too little wood: refused, nothing paid", Boatyard.order(b, "gozzo", 1).contains("wood") and int(b.purse) == 0 and Boatyard.orders(b).size() == 1)
	var rich := {"stock": {"wood": 1000}, "purse": 0}
	check("too little coin: refused", Boatyard.order(rich, "gozzo", 1).contains("coin") and int(rich.stock.wood) == 1000)
	rich.purse = 10000
	for i in int(Boatyard.cfg.queue_most):
		Boatyard.order(rich, "gozzo", 1)
	check("the queue has a limit", Boatyard.order(rich, "gozzo", 1) != "" and Boatyard.orders(rich).size() == int(Boatyard.cfg.queue_most))
	var before := Boatyard.owned(rich, "gozzo")
	for i in int(G.days):
		Boatyard.day(rich, 1)
	check("one yard builds one boat at a time", Boatyard.owned(rich, "gozzo") == before + 1)
	for i in int(G.days):
		Boatyard.day(rich, 2)
	check("two yards build two at a time", Boatyard.owned(rich, "gozzo") == before + 3)

	var home := {}
	Boatyard.fleet(home, true)
	Boatyard.add(home, "leudo")
	var newtown := {}
	Boatyard.sail_away(home, "leudo")
	Boatyard.found(newtown, "leudo")
	check("a founding boat leaves its home town", Boatyard.owned(home, "leudo") == 0)
	check("and belongs to the new town, with the settlers' own boats", Boatyard.owned(newtown, "leudo") == 1 and Boatyard.owned(newtown, "gozzo") == int(Boatyard.cfg.found_with.gozzo))

	Boatyard.on = false
	check("boats free: nothing is ever refused", Boatyard.cannot_take({}, "leudo", {"leudo": 5}) == "")
	Boatyard.on = true

	# fishing families need a gozzo each (trades.gd, town.hulls)
	var hh := Households.new()
	Trades.ready()
	var pts := []
	var ys := []
	for i in 200:
		pts.append(Vector2(i, 0.0))
		ys.append(0.0)
	var fisher := {"id": "f", "at": Vector2(10, 4.0), "y": 0.0, "home_floors": 3, "function": "fishing", "shore": 5.0}
	var town := {"lanes": [{"pts": pts, "ys": ys}], "houses": [fisher], "services": [], "hulls": {"gozzo": 2}}
	var w: Dictionary = Trades.work(town, hh)
	var F: Dictionary = Trades.cfg.trades.fishing
	check("three fisher families, two gozzi: nobody idle, one fishes from the shore (N1)", int(w.idle.get("fishing", 0)) == 0 and int(w.rods.get("f", {}).get("n", 0)) == 1)
	var said := false
	for r in w.why:
		if str(r.reason) == "no_hull":
			said = true
	check("and the reasons say: no boat", said)
	town.erase("hulls")
	w = Trades.work(town, hh)
	check("with boats free all three fish", int(w.idle.get("fishing", 0)) == 0)

	print("boatyard_test: %d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)
