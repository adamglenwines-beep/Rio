extends SceneTree
## C1: carrying on land. Queues form when there are too few carriers and clear as carriers are added.
##   godot --headless --path godot --script res://tests/carrying_test.gd

const T := preload("res://scripts/trades.gd")
const H := preload("res://scripts/households.gd")
var checks := 0
var failed := 0


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		failed += 1
		print("FAILED: ", what)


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


func queued(w: Dictionary) -> int:
	var n := 0
	for k in w.carry.queue:
		n += int(w.carry.queue[k])
	return n


func _initialize() -> void:
	load("res://scripts/trades.gd").quiet_own_off = true   # F1 (v1.211): these checks hold the numbers of the rule before it (a fishing family's own food comes out of its catch); the new rule has tests/quiet_own_test.gd
	T.ready()
	H.ready()
	Carrying.ready()
	Records.ready()
	Carrying.on = true
	var C: Dictionary = Carrying.cfg
	var hh = H.new()
	var Q := int(T.cfg.trades.quarry.yield)
	var E := float(C.easy_effort)
	# 1. the sums
	ok(Carrying.factor(E * 0.5) == 1.0 and is_equal_approx(Carrying.factor(E * 3.0), 3.0), "a short haul counts 1, three times the easy distance counts 3")
	ok(Carrying.mule_factor(E * 3.0) < Carrying.factor(E * 3.0) and Carrying.mule_factor(E) == 1.0, "a long haul is easier for a mule")
	ok(float(C.mule_work) >= 3.0 * float(C.porter_work), "a mule does several porters' work (%d against %d)" % [int(C.mule_work), int(C.porter_work)])
	var t := Carrying.start(1, 0)
	var n := Carrying.move(t, 100, "stone", 0.0)
	ok(n == int(floor(float(C.porter_work) / Carrying.weight("stone"))) and int(t.waiting) == 100 - n, "one porter carries %d stone a day; the rest waits" % n)
	t = Carrying.start(0, 1)
	var nm := Carrying.move(t, 100, "stone", 0.0)
	ok(nm >= 3 * n, "one mule carries %d" % nm)
	t = Carrying.start(1, 1)
	Carrying.move(t, 1, "stone", 0.0)
	ok(float(t.porter) == float(C.porter_work) and float(t.mule) < float(C.mule_work), "mules are used before porters")
	var own := [float(C.own_work)]
	t = Carrying.start(1, 0)
	Carrying.move(t, 1, "stone", 0.0, own)
	ok(float(own[0]) < float(C.own_work) and float(t.porter) == float(C.porter_work), "a maker's own hands are used first of all")
	ok(Carrying.site_speed(Carrying.start(0, 0), 2, 0.35) == 0.35 and Carrying.site_speed(Carrying.start(0, 1), 2, 0.35) == 1.0 and Carrying.site_speed({}, 2, 0.35) == 1.0, "houses go up slowly with no carriers, at full speed with a mule, and at full speed when carrying is free")
	t = Carrying.start(0, 0)
	ok(Carrying.site_units(t, 10, "stone") == int(C.site_least), "a founding site always gets its least (%d) a day" % int(C.site_least))
	# 2. a quarry far from its store house: its own hands are not enough, a queue forms
	Coin.reset()
	var far := E * 4.0
	var hs := [house("q", 10, "quarry", 3)]
	var sv := [svc("store_house", 10 + far)]
	var base := {"lanes": [lane(0, 900)], "houses": hs, "services": sv, "stock": {}}
	var free: Dictionary = T.work(base, hh)
	ok(int(free.made.stone) == 3 * Q and not free.has("carry"), "carrying free: all %d stone arrives and there is no tally" % (3 * Q))
	var town: Dictionary = base.merged({"carry": {"mules": 0, "queue": {}}})
	var w: Dictionary = T.work(town, hh)
	var made0 := int(w.made.get("stone", 0))
	ok(made0 < 3 * Q and queued(w) == 3 * Q - made0, "no porters: only %d of %d stone arrives, %d waits at the quarry" % [made0, 3 * Q, queued(w)])
	ok(w.why.any(func(y): return str(y.reason) == "no_carrier" and str(y.good) == "stone" and str(y.id) == "q" and str(y.words).contains("waiting for a carrier")), "and the reason says 'waiting for a carrier' at the quarry's house")
	ok(int(w.carry.porters) == 0 and int(w.carry.waiting) == queued(w) and float(w.carry.want) > float(w.carry.used), "the tally: no porters, more wanted than done")
	# the queue is carried over: day 2 has more to move, and it is held to queue_days of making
	var q := (w.carry.queue as Dictionary).duplicate()
	var most := Carrying.queue_most(3 * Q)
	for d in 6:
		w = T.work(base.merged({"carry": {"mules": 0, "queue": q}}), hh)
		q = (w.carry.queue as Dictionary).duplicate()
	ok(queued(w) == most, "after a week the heap at the quarry is at its most (%d = %d days' making)" % [most, int(C.queue_days)])
	# 3. the queue clears as carriers are added: porters, then a mule stable
	var with_porters: Array = hs + [house("p1", 14), house("p2", 18)]
	w = T.work({"lanes": [lane(0, 900)], "houses": with_porters, "services": sv, "stock": {}, "carry": {"mules": 0, "queue": q}}, hh)
	ok(int(w.carry.porters) == 2 and int(w.made.stone) > made0, "two porter families: %d stone arrives (was %d)" % [int(w.made.stone), made0])
	var q_p := queued(w)
	w = T.work(base.merged({"carry": {"mules": Carrying.mules(1), "queue": q}}), hh)
	ok(int(w.made.stone) == 3 * Q + most and queued(w) == 0, "a mule stable (%d mules): the day's %d stone and the %d that waited all arrive, nothing waits" % [Carrying.mules(1), 3 * Q, most])
	ok(not w.why.any(func(y): return str(y.reason) == "no_carrier"), "and no 'waiting for a carrier' is left")
	ok(q_p >= 0 and float(w.carry.used) > 0.0, "the tally counts the work done")
	# 4. a seller is not a porter
	w = T.work({"lanes": [lane(0, 900)], "houses": [house("f", 10, "fishing", 1), house("a", 14)], "services": [svc("fish_stall", 12)], "carry": {"mules": 0, "queue": {}}}, hh)
	ok(int(w.carry.porters) == 0 and str(w.stalls[0].seller) == "a", "the family that sells at the stall does not carry")
	ok(int(w.goods.fish.carried) == int(T.cfg.trades.fishing.feeds) - 1 or int(w.goods.fish.carried) == int(T.cfg.trades.fishing.feeds_no_dock) - 1, "a fisher next to the stall carries its own catch (%d)" % int(w.goods.fish.carried))
	# 5. food cannot wait: a fisher far from the stall, with no porter, wastes what it cannot carry
	var reach := float(T.cfg.trades.fishing.carry_reach)
	var fh := [house("f", 10, "fishing", 3), house("a", 10 + reach - 40)]
	var fs := [svc("fish_stall", 10 + reach - 36)]
	free = T.work({"lanes": [lane(0, 900)], "houses": fh, "services": fs}, hh)
	w = T.work({"lanes": [lane(0, 900)], "houses": fh, "services": fs, "carry": {"mules": 0, "queue": {}}}, hh)
	ok(int(w.goods.fish.carried) == int(free.goods.fish.carried), "a fisher family's own hands carry its catch as far as the stall's reach")
	var own_was := float(C.own_work)
	C.own_work = 2.0                                           # weaker hands, to see the waste
	w = T.work({"lanes": [lane(0, 900)], "houses": fh, "services": fs, "carry": {"mules": 0, "queue": {}}}, hh)
	ok(int(w.goods.fish.carried) < int(free.goods.fish.carried) and int(w.goods.fish.no_stall) == int(free.goods.fish.carried) - int(w.goods.fish.carried), "far from the stall: %d of %d carried, the rest wasted" % [int(w.goods.fish.carried), int(free.goods.fish.carried)])
	ok((w.carry.queue as Dictionary).is_empty(), "fish does not queue")
	ok(w.why.any(func(y): return str(y.reason) == "no_carrier" and str(y.good) == "fish"), "and fish shows 'waiting for a carrier'")
	w = T.work({"lanes": [lane(0, 900)], "houses": fh, "services": fs, "carry": {"mules": Carrying.mules(1), "queue": {}}}, hh)
	ok(int(w.goods.fish.carried) == int(free.goods.fish.carried) and int(w.goods.fish.no_stall) == 0, "with a mule stable all of it is carried")
	C.own_work = own_was
	# 6. store to stall: a store house passes on only what carriers can take
	var sh := [house("f", 10, "fishing", 4), house("a", 300), house("b", 304), house("c", 308)]
	var ss := [svc("store_house", 14), svc("fish_stall", 14 + 300)]
	free = T.work({"lanes": [lane(0, 900)], "houses": sh, "services": ss}, hh)
	w = T.work({"lanes": [lane(0, 900)], "houses": sh, "services": ss, "carry": {"mules": 0, "queue": {}}}, hh)
	var passed_free := int(free.stores[0].passed.get("fish", 0))
	var passed := int(w.stores[0].passed.get("fish", 0))
	ok(passed_free > 0 and passed < passed_free, "store to a far stall: %d passed on with two porters (free: %d)" % [passed, passed_free])
	ok(int(w.stores[0].left.get("fish", 0)) >= passed_free - passed and int(w.goods.fish.in_store) == passed_free - passed, "what is not passed on stays in the store (%d)" % int(w.goods.fish.in_store))
	ok(w.why.any(func(y): return str(y.reason) == "no_carrier" and str(y.id).begins_with("service")), "and the store shows 'waiting for a carrier'")
	var fish_sum := int(w.goods.fish.own) + int(w.goods.fish.sold) + int(w.goods.fish.left) + int(w.goods.fish.no_stall) + int(w.goods.fish.in_store)
	ok(fish_sum == int(w.goods.fish.caught), "every fish is accounted for (%d of %d)" % [fish_sum, int(w.goods.fish.caught)])
	# 7. the day writes the queue into the town's book; the stock gets only what arrived
	Coin.reset()
	var b := Towns.book()
	w = T.work(town, hh)
	T.day(w, int(b.id))
	ok(int(b.stock.get("stone", 0)) == mini(made0, int(T.cfg.stores.loose_stone)) or int(b.stock.get("stone", 0)) == made0, "the stock gains what arrived (%d)" % int(b.stock.get("stone", 0)))
	ok((b.get("carry_queue", {}) as Dictionary).get("q/stone", 0) == 3 * Q - made0, "the book keeps what waits")
	# 8. a limit and a queue together: nothing over the limit arrives, the heap stays
	b.limits = {"stone": 2}
	w = T.work(base.merged({"stock": {"stone": 2}, "limits": {"stone": 2}, "carry": {"mules": 6, "queue": {"q/stone": 4}}}, true), hh)
	ok(int(w.made.get("stone", 0)) == 0 and queued(w) == 4, "at the town's limit the waiting stone stays where it is")
	print("Carrying tests: %d checks, %d failed" % [checks, failed])
	quit(1 if failed > 0 else 0)
