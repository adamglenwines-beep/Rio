extends SceneTree
## Tests for the carts plan D3 (v1.196): land routes between towns use the roads and the carts.
##   godot --headless --path godot -s tests/land_roads_test.gd

const H := preload("res://scripts/households.gd")
const R := preload("res://scripts/routes.gd")
var checks := 0
var failed := 0


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		failed += 1
		print("FAIL: ", what)
	elif OS.get_cmdline_user_args().has("--say"):
		print("ok: ", what)


## A lane through the given corners [x, z, height], with a point every metre.
func lane(corners: Array, cart := false) -> Dictionary:
	var pts := []
	var ys := []
	for c in corners.size() - 1:
		var a := Vector2(corners[c][0], corners[c][1])
		var b := Vector2(corners[c + 1][0], corners[c + 1][1])
		var n := int(a.distance_to(b))
		for i in range(0 if c == 0 else 1, n + 1):
			pts.append(a.lerp(b, float(i) / float(n)))
			ys.append(lerpf(float(corners[c][2]), float(corners[c + 1][2]), float(i) / float(n)))
	return {"pts": pts, "ys": ys, "cart": cart}


func net(lanes: Array) -> Households:
	var hh := H.new()
	hh.set_lanes(lanes)
	return hh


func _initialize() -> void:
	H.ready()
	R.ready()
	Carrying.ready()
	Haul.ready()
	Carrying.on = true
	Carrying.cfg.order.on = false
	var flat := func(_x: float, _z: float) -> float: return 2.0
	var a := Vector2(0, 0)
	var b := Vector2(300, 0)
	# 1. no road: open ground, as before
	var bare := Haul.land_way(a, b, flat, net([]))
	var old := Haul.land_effort(a, b, flat)
	ok(is_equal_approx(float(bare.effort), old) and is_inf(float(bare.cart)) and is_inf(float(bare.road)), "with no lane the way is the open ground's, as before (%d effort for 300 m), and no cart can go" % roundi(old))
	# 2. a cart road all the way
	var road := Haul.land_way(a, b, flat, net([lane([[0, 0, 2], [300, 0, 2]], true)]))
	ok(float(road.effort) < 310.0 and float(road.effort) >= 300.0, "a road all the way: its metres are not rough going (%d effort against %d)" % [roundi(float(road.effort)), roundi(old)])
	ok(not is_inf(float(road.cart)) and float(road.cart) < 310.0, "and a cart can go all the way")
	# 3. a plain lane that happens to have no steps carries carts too
	var plain := Haul.land_way(a, b, flat, net([lane([[0, 0, 2], [300, 0, 2]])]))
	ok(not is_inf(float(plain.cart)), "a plain lane with no steps carries a cart too")
	# 4. the road broken by 20 m of open ground: no cart; the way uses the road and crosses the gap as rough going
	var broken := Haul.land_way(a, b, flat, net([lane([[0, 0, 2], [140, 0, 2]], true), lane([[160, 0, 2], [300, 0, 2]], true)]))
	ok(is_inf(float(broken.cart)) and is_inf(float(broken.road)), "the road broken by 20 m of open ground: no cart gets through")
	ok(float(broken.effort) > float(road.effort) and float(broken.effort) < old * 0.75, "the broken road still helps the walk: %d effort (road %d, open ground %d)" % [roundi(float(broken.effort)), roundi(float(road.effort)), roundi(old)])
	# 5. a lane with a flight of steps in it: mules, no cart
	var hill := func(x: float, _z: float) -> float: return 2.0 + clampf((150.0 - x) / 20.0, 0.0, 1.0) * 14.0
	var stepped := [lane([[0, 0, 16], [130, 0, 16], [150, 0, 2], [300, 0, 2]])]
	# N5: the same rules on another road map: the breaks between roads are that map's own, not those of the one before
	var changing := net([lane([[0, 50, 2], [300, 50, 2]]), lane([[0, 0, 2], [140, 0, 2]], true), lane([[160, 0, 2], [300, 0, 2]], true)])
	Haul.land_way(a, b, flat, changing)
	var fewer := [lane([[0, 0, 2], [140, 0, 2]], true), lane([[160, 0, 2], [300, 0, 2]], true)]
	changing.set_lanes(fewer, [])
	var again := Haul.land_way(a, b, flat, changing)
	ok(not again.is_empty() and absf(float(again.get("effort", -1.0)) - float(broken.effort)) < 0.01, "after a change of the roads the way is that of the new ones")
	var st := Haul.land_way(a, b, hill, net(stepped))
	ok(is_inf(float(st.cart)) and not is_inf(float(st.road)), "a lane with a flight of steps: it joins the two ends (%d effort) but no cart can take it" % roundi(float(st.road)))
	# 6. a changeover at a store house at the foot of the steps
	var hh5 := net(stepped)
	var store := Vector2(152, 3)
	var via := [{"name": "store house 1", "first": Haul.land_way(a, store, hill, hh5), "then": Haul.land_way(store, b, hill, hh5)}]
	var ch := Haul.with_change(st, via)
	ok(ch.has("legs") and is_inf(float(ch.legs[0].cart)) and not is_inf(float(ch.legs[1].cart)), "with a store house at the foot of the steps the load changes over there: down the steps by mule, on by cart")
	ok(not Haul.with_change(road, via).has("legs"), "no changeover where a cart can go all the way")
	var far := [{"name": "x", "first": Haul.land_way(a, Vector2(152, 600), hill, hh5), "then": {"effort": 900.0, "cart": 900.0, "road": 900.0, "open": 900.0}}]
	ok(not Haul.with_change(st, far).has("legs"), "nor by a store house far out of the way")
	# 7. the day's carrying: carts first along the road, mules when it is broken
	var t := Carrying.start(0, 3, 1)
	var got := Haul.overland(10, "stone", t, old, road)
	ok(got == 10 and int(t.goods.stone.cart) == 10, "10 stone along the road with a cart: all 10 by cart (%s)" % str(t.goods.stone))
	var t2 := Carrying.start(0, 3, 1)
	var got2 := Haul.overland(10, "stone", t2, old, broken)
	ok(int(t2.goods.stone.cart) == 0 and int(t2.goods.stone.mule) == got2 and got2 > 0, "the same with the road broken: none by cart, %d by mule" % got2)
	var t3 := Carrying.start(0, 3, 0)
	Haul.overland(10, "stone", t3, old, road)
	ok(int(t3.goods.stone.cart) == 0 and int(t3.goods.stone.mule) > 0, "a town with no cart sends it by mule along the road")
	var t4 := Carrying.start(0, 6, 1)
	var got4 := Haul.overland(6, "stone", t4, 0.0, ch)
	ok(got4 == 6 and int(t4.goods.stone.cart) == 6 and int(t4.goods.stone.mule) == 6, "the changeover: 6 stone by mule to the store house and the same 6 on by cart (%s)" % str(t4.goods.stone))
	var t5 := Carrying.start(0, 3, 1)
	var before := Carrying.start(0, 3, 1)
	Haul.overland(10, "stone", t5, old, broken)
	Haul.overland(10, "stone", before, old)
	ok(float(t5.mule) > float(before.mule), "the broken road costs the mules less work than open ground did")
	# 8. the panel's line
	var L0 := Haul.by_land(12, "stone", old, true)
	var L1 := Haul.by_land(12, "stone", old, true, road, true)
	ok(str(L1.who) == "cart" and int(L1.trips) < int(L0.trips) and float(L1.cost) < float(L0.cost), "12 stone: before the road %d mule trips, %.1f carrier-hours; along it %d cart trips, %.1f" % [int(L0.trips), float(L0.cost), int(L1.trips), float(L1.cost)])
	var L2 := Haul.by_land(12, "stone", old, true, broken, true)
	ok(str(L2.who) == "mule" and float(L2.cost) < float(L0.cost) and float(L2.cost) > float(L1.cost), "with the road broken it is mule trips again (%.1f carrier-hours)" % float(L2.cost))
	var L3 := Haul.by_land(12, "stone", old, false, road, false)
	ok(str(L3.who) == "porter", "a town with no cart and no mules: porters")
	var sea := Haul.by_sea(12, 400.0, 12, true, true)
	var words := Haul.words(L1, sea)
	ok(words.contains("cart trip"), "the line says cart trips: %s" % words)
	var L4 := Haul.by_land(12, "stone", 0.0, true, ch, true)
	ok(Haul.words(L4, sea).contains("mule trips to store house 1, then") and Haul.words(L4, sea).contains("cart trip"), "and a changeover: %s" % Haul.words(L4, sea))
	# 9. a route's day, and an old route with no way found for it
	R.list = []
	var made: Dictionary = R.add(0, 1, "stone", "gozzo", {}, {"land": true, "land_effort": old})
	var books := {0: {"id": 0, "purse": 0, "stock": {"stone": 40}}, 1: {"id": 1, "purse": 0, "stock": {}}}
	var keep := int(R.cfg.keep.get("stone", 0))
	var tally := Carrying.start(0, 3, 1)
	var trips := R.day(books, {0: {}, 1: {}}, {}, {"carry": {0: tally, 1: {}}, "ways": {int(made.route.id): road}})
	ok(trips.size() == 1 and int(made.route.by.cart) == int(trips[0].units) and int(trips[0].units) > 0, "a stone route along the road: %d stone, all by cart" % (int(trips[0].units) if trips.size() == 1 else 0))
	ok(int(books[1].stock.get("stone", 0)) == int(trips[0].units) and int(books[0].stock.stone) == 40 - int(trips[0].units) and int(books[0].stock.stone) >= keep, "it left the sender's stock and reached the other town's")
	var tally_b := Carrying.start(0, 3, 1)
	var books_b := {0: {"id": 0, "purse": 0, "stock": {"stone": 40}}, 1: {"id": 1, "purse": 0, "stock": {}}}
	var trips_b := R.day(books_b, {0: {}, 1: {}}, {}, {"carry": {0: tally_b, 1: {}}})
	ok(int(made.route.by.cart) == 0 and trips_b.size() == 1 and int(trips_b[0].units) < int(trips[0].units), "the same route with no way given (an old save's): over its old effort, by mule, %d stone" % (int(trips_b[0].units) if trips_b.size() == 1 else 0))
	# 10. the switch
	Haul.roads_on = false
	var t6 := Carrying.start(0, 3, 1)
	Haul.overland(10, "stone", t6, old, road)
	ok(int(t6.goods.stone.cart) == 0 and str(Haul.by_land(12, "stone", old, true, road, true).who) == "mule", "switched off: mules over open ground, as before")
	Haul.roads_on = true
	print("Land roads tests: %d checks, %d failed" % [checks, failed])
	quit(1 if failed > 0 else 0)
