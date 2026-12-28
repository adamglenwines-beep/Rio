extends SceneTree
## C2: carts go only along lanes with no steps. A cart route is blocked by steps and opened by a ramp.
##   godot --headless --path godot --script res://tests/carts_test.gd

const T := preload("res://scripts/trades.gd")
const H := preload("res://scripts/households.gd")
var checks := 0
var failed := 0


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		failed += 1
		print("FAILED: ", what)


## A lane through the given corners [x, z, height], with a point every metre.
func lane(corners: Array) -> Dictionary:
	var pts := []
	var ys := []
	for c in corners.size() - 1:
		var a := Vector2(corners[c][0], corners[c][1])
		var b := Vector2(corners[c + 1][0], corners[c + 1][1])
		var n := int(a.distance_to(b))
		for i in range(0 if c == 0 else 1, n + 1):
			pts.append(a.lerp(b, float(i) / float(n)))
			ys.append(lerpf(float(corners[c][2]), float(corners[c + 1][2]), float(i) / float(n)))
	return {"pts": pts, "ys": ys}


func _initialize() -> void:
	T.ready()
	H.ready()
	Carrying.ready()
	Carrying.on = true
	var C: Dictionary = Carrying.cfg
	var hh = H.new()
	var Q := int(T.cfg.trades.quarry.yield)
	var grade := float(C.cart_grade)
	# the sums
	ok(float(C.cart_work) > float(C.mule_work), "a cart does more than a mule (%d against %d)" % [int(C.cart_work), int(C.mule_work)])
	var t := Carrying.start(0, 1, 1)
	Carrying.move(t, 1, "stone", 0.0, [], 0.0)
	ok(float(t.cart) < float(C.cart_work) and float(t.mule) == float(C.mule_work) and int(t.by_cart) == 1, "with a way open the cart goes before the mule")
	t = Carrying.start(0, 1, 1)
	Carrying.move(t, 1, "stone", 0.0, [], INF)
	ok(float(t.cart) == float(C.cart_work) and float(t.mule) < float(C.mule_work) and int(t.cart_blocked) == 1 and int(t.by_cart) == 0, "with steps in the way the cart stands and the mule goes")
	t = Carrying.start(0, 0, 1)
	ok(Carrying.move(t, 5, "stone", 0.0, [], INF) == 0 and int(t.waiting) == 5, "and with no mule or porter the goods wait")
	ok(Carrying.cart_factor(float(C.easy_effort) * 3.0) < Carrying.mule_factor(float(C.easy_effort) * 3.0), "a long haul costs a cart least of all")
	# a quarry at the bottom of a steep lane (30 cm a metre: steps), its store house at the top
	var steep := lane([[0, 0, 0.0], [100, 0, 30.0]])
	var hs := [{"id": "q", "at": Vector2(2, 4), "y": 0.6, "home_floors": 6, "function": "quarry"}]
	var sv := [{"kind": "store_house", "at": Vector2(98, -3), "y": 29.4}]
	ok(30.0 / 100.0 > grade, "the lane is steeper than a cart can take (%d cm a metre; carts take %d)" % [30, roundi(grade * 100.0)])
	hh.set_lanes([steep])
	var open_map := hh.effort_map(["store_house"], sv)
	var cart_map := hh.effort_map(["store_house"], sv, grade)
	ok(not is_inf(open_map[0]) and is_inf(cart_map[0]), "on foot the store can be reached from the bottom; by cart it cannot")
	var town := {"lanes": [steep], "houses": hs, "services": sv, "stock": {}, "carry": {"mules": 0, "carts": 1, "queue": {}}}
	var w: Dictionary = T.work(town, hh)
	var by_hand := int(w.made.get("stone", 0))
	ok(by_hand < 6 * Q and int(w.carry.by_cart) == 0 and int(w.carry.cart_blocked) == 6 * Q - by_hand, "BLOCKED BY STEPS: the cart carries nothing; %d of %d stone arrive by the quarrymen's own hands, %d wait" % [by_hand, 6 * Q, 6 * Q - by_hand])
	ok(w.why.any(func(y): return str(y.reason) == "no_carrier"), "the quarry shows 'waiting for a carrier'")
	ok(Carrying.words(w.carry).contains("Steps closed the way"), "and the cart shed's words say steps closed the way")
	# a ramp: a second, longer lane that climbs gently (never over 15 cm a metre) round to the same place
	var ramp := lane([[0, 0, 0.0], [0, 100, 10.0], [100, 100, 20.0], [100, 0, 30.0]])
	hh.set_lanes([steep, ramp])
	cart_map = hh.effort_map(["store_house"], sv, grade)
	ok(not is_inf(cart_map[0]), "with the ramp drawn a cart can reach the store")
	ok(cart_map[0] > open_map[0], "its way is longer than the steps (%d against %d effort)" % [roundi(cart_map[0]), roundi(open_map[0])])
	town.lanes = [steep, ramp]
	w = T.work(town, hh)
	ok(int(w.made.get("stone", 0)) == 6 * Q and int(w.carry.by_cart) == 6 * Q - by_hand and int(w.carry.cart_blocked) == 0 and int(w.carry.waiting) == 0, "OPENED BY A RAMP: all %d stone arrive, %d of them by cart, nothing waits" % [6 * Q, int(w.carry.by_cart)])
	ok(not w.why.any(func(y): return str(y.reason) == "no_carrier"), "and nothing shows 'waiting for a carrier'")
	# without a cart nothing changes: the ramp alone does not carry
	w = T.work(town.merged({"carry": {"mules": 0, "carts": 0, "queue": {}}}, true), hh)
	ok(int(w.made.get("stone", 0)) == by_hand, "the ramp alone carries nothing: without the cart %d arrive as before" % by_hand)
	# store to stall by cart: a store at the top, a fish stall and fishers below the steps
	var steep2 := lane([[0, 0, 0.0], [40, 0, 12.0]])
	var ramp2 := lane([[0, 0, 0.0], [0, 60, 4.0], [40, 60, 8.0], [40, 0, 12.0]])
	var fh := [{"id": "f", "at": Vector2(38, 4), "y": 11.4, "home_floors": 5, "function": "fishing"}, {"id": "a", "at": Vector2(4, 4), "y": 1.2, "home_floors": 1, "function": "home"},
		{"id": "b", "at": Vector2(8, 4), "y": 2.4, "home_floors": 3, "function": "clothing_workshop"}]
	var fs := [{"kind": "store_house", "at": Vector2(39, -3), "y": 11.7}, {"kind": "fish_stall", "at": Vector2(3, -3), "y": 0.9}]
	Carrying.cfg.porter_work = 0.0                             # no porters, to see the cart alone
	w = T.work({"lanes": [steep2], "houses": fh, "services": fs, "carry": {"mules": 0, "carts": 1, "queue": {}}}, hh)
	var passed_steps := int(w.stores[0].passed.get("fish", 0))
	w = T.work({"lanes": [steep2, ramp2], "houses": fh, "services": fs, "carry": {"mules": 0, "carts": 1, "queue": {}}}, hh)
	ok(passed_steps == 0 and int(w.stores[0].passed.get("fish", 0)) > 0 and int(w.carry.by_cart) > 0, "store to stall: nothing passes down the steps by cart, %d pass by the ramp" % int(w.stores[0].passed.get("fish", 0)))
	# one step in a level street does not stop a cart; a flight of steps does
	var one_step := lane([[0, 0, 0.0], [20, 0, 0.0], [21, 0, 0.3], [40, 0, 0.3]])
	hh.set_lanes([one_step])
	var far_end := [{"kind": "store_house", "at": Vector2(39, -3), "y": 0.3}]
	ok(not is_inf(hh.effort_map(["store_house"], far_end, grade)[0]), "one 30 cm step in a level street: the cart gets through (its slope is taken over %d m)" % int(H.cfg.effort.cart_span))
	var flight := lane([[0, 0, 0.0], [20, 0, 0.0], [26, 0, 1.8], [40, 0, 1.8]])
	hh.set_lanes([flight])
	far_end[0].y = 1.8
	ok(is_inf(hh.effort_map(["store_house"], far_end, grade)[0]) and not is_inf(hh.effort_map(["store_house"], far_end)[0]), "a 6 m flight of steps: the cart does not")
	print("Cart tests: %d checks, %d failed" % [checks, failed])
	quit(1 if failed > 0 else 0)
