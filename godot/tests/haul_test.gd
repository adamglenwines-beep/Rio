extends SceneTree
## C3: land and sea joined up. A boat is only as fast as the carriers at both ends; a dock speeds
## loading; a route can go by land; a long or rough haul is cheaper by sea, a short hop by land.
##   godot --headless --path godot --script res://tests/haul_test.gd

const R := preload("res://scripts/routes.gd")
var checks := 0
var failed := 0


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		failed += 1
		print("FAILED: ", what)


func _initialize() -> void:
	R.ready()
	Haul.ready()
	Carrying.ready()
	Haul.on = true
	Carrying.on = true
	var H: Dictionary = Haul.cfg
	var hold := int(R.cfg.boats.tartana.hold)
	# 1. loading at a dock: any carrier; the load is what the carriers at BOTH ends can take
	ok(Haul.side(hold, "stone", {}, true) == hold, "carrying free: a dock loads the whole hold")
	ok(Haul.side(hold, "fish", {}, false) == int(H.beach_most), "carrying free, no dock: a beached boat loads %d a day" % int(H.beach_most))
	var rich := Carrying.start(0, 3)
	ok(Haul.side(hold, "stone", rich, true) == hold and float(rich.mule) < 3.0 * float(Carrying.cfg.mule_work), "three mules load %d stone at a dock and their work is used" % hold)
	var poor := Carrying.start(1, 0)
	var few := Haul.side(hold, "stone", poor, true)
	ok(few > 0 and few < hold and int(poor.waiting) == hold - few, "one porter family loads only %d of %d; the rest waits" % [few, hold])
	var a := Carrying.start(0, 3)
	var b := Carrying.start(1, 0)
	var got := Haul.through(hold, "stone", a, true, b, true)
	ok(got == few, "plenty of mules at the sending end, one porter at the far end: only %d get through (as fast as the slower end)" % got)
	# 2. no dock: only porters, small loads
	var mules_only := Carrying.start(0, 6)
	ok(Haul.side(hold, "fish", mules_only, false) == 0, "a beached boat cannot be loaded by mules")
	var porters := Carrying.start(6, 0)
	var beach := Haul.side(hold, "fish", porters, false)
	ok(beach > 0 and beach <= int(H.beach_most), "six porter families load %d fish on a beach (at most %d)" % [beach, int(H.beach_most)])
	porters = Carrying.start(6, 0)
	ok(Haul.side(hold, "fish", porters, true) > beach, "the same porters at a dock load more (%d): a dock speeds loading" % Haul.side(hold, "fish", Carrying.start(6, 0), true))
	Haul.on = false
	ok(Haul.side(hold, "stone", Carrying.start(0, 0), false) == hold, "'Boat loading free': the whole hold, as before")
	Haul.on = true
	# X1: heavy goods need a dock; a dockhouse makes loading lighter work
	ok(Haul.heavy("stone") and Haul.heavy("wood") and not Haul.heavy("fish"), "stone and wood are heavy goods, fish is not")
	var strong := Carrying.start(6, 0)
	ok(Haul.side(hold, "stone", strong, false) == 0 and int(strong.waiting) == hold, "no stone is loaded onto a beached boat, however many porters; it waits")
	ok(Haul.side(hold, "stone", {}, false) == 0, "nor with carrying free")
	ok(Haul.through(hold, "stone", Carrying.start(0, 3), true, Carrying.start(6, 0), false) == 0, "stone is not loaded at a dock for a town where it could not be landed")
	Haul.cfg.heavy.on = false
	ok(Haul.side(hold, "stone", {}, false) == int(H.beach_most) and not Haul.heavy("stone"), "'Heavy goods need a dock' off: stone loads at a beach as before")
	Haul.cfg.heavy.on = true
	ok(Haul.cranes(0) == 0 and Haul.cranes(1) > 0 and Haul.cranes(5) > Haul.cranes(1) and Haul.cranes(9) == Haul.cranes(5) and Haul.dock_factor(5) < Haul.dock_factor(1) and Haul.dock_factor(0) == 1.0, "a dockhouse has cranes, more with each level")
	var plain := Haul.side(hold, "stone", Carrying.start(1, 0), true)
	var housed := Haul.side(hold, "stone", Carrying.start(1, 0), true, 1)
	var grand := Haul.side(hold, "stone", Carrying.start(1, 0), true, 5)
	ok(plain < housed and housed < grand, "one porter family loads %d stone at a bare dock, %d with a dockhouse, %d with one of level 5" % [plain, housed, grand])
	ok(Haul.side(hold, "fish", Carrying.start(6, 0), false, 5) == beach, "a dockhouse does nothing for a beached boat")
	var slow := Haul.through(hold, "stone", Carrying.start(0, 3), true, Carrying.start(1, 0), true)
	var quick := Haul.through(hold, "stone", Carrying.start(0, 3), true, Carrying.start(1, 0), true, 0, 3)
	ok(quick > slow, "a dockhouse at the receiving end lets more through (%d, was %d)" % [quick, slow])
	ok(float(Haul.by_sea(hold, 1400.0, hold, true, true, 5, 5).hours) < float(Haul.by_sea(hold, 1400.0, hold, true, true).hours), "and the comparison counts less loading time")
	Haul.cfg.dockhouse.on = false
	ok(Haul.side(hold, "stone", Carrying.start(1, 0), true, 5) == plain, "'Dockhouse speeds loading' off: as a bare dock")
	Haul.cfg.dockhouse.on = true
	# 3. the route rules use it
	R.reset()
	var docks := {0: true, 1: true}
	var books := {0: {"id": 0, "purse": 50, "stock": {"stone": 100}}, 1: {"id": 1, "purse": 0, "stock": {}}, 2: {"id": 2, "purse": 0, "stock": {}}}
	R.add(0, 1, "stone", "tartana", docks)
	var trips: Array = R.day(books, {0: {}, 1: {}, 2: {}}, {}, {"carry": {0: Carrying.start(1, 0), 1: Carrying.start(0, 3)}, "docks": docks})
	ok(trips.size() == 1 and int(trips[0].units) == few and int(books[1].stock.stone) == few and int(books[0].stock.stone) == 100 - few, "a stone route with one porter at the sending dock carries %d; the rest stays in the stock" % few)
	ok(int(R.list[0].short) == mini(hold, 100 - int(R.cfg.keep.stone)) - few, "and the route remembers what stayed behind (%d)" % int(R.list[0].short))
	trips = R.day(books, {0: {}, 1: {}, 2: {}}, {}, {"carry": {0: Carrying.start(0, 3), 1: Carrying.start(0, 3)}, "docks": docks})
	ok(int(trips[0].units) == hold and int(R.list[0].short) == 0, "with mules at both ends the whole hold (%d) goes" % hold)
	trips = R.day(books, {0: {}, 1: {}, 2: {}}, {}, {})
	ok(int(trips[0].units) == hold, "a day worked out without tallies (old callers) loads the whole hold")
	# a town with no dock at the far end
	R.reset()
	ok(R.cannot(0, 2, "fish", "tartana", docks) == "" and R.cannot(2, 0, "fish", "tartana", docks) != "", "a boat can be sent to a town with no dock, not from one")
	ok(R.cannot(0, 2, "stone", "tartana", docks).contains("too heavy") and R.cannot(0, 1, "stone", "tartana", docks) == "", "but not with stone: both towns need a dock for that")
	R.add(0, 2, "clay", "tartana", docks)
	books[0].stock["clay"] = 100
	trips = R.day(books, {0: {}, 1: {}, 2: {}}, {}, {"carry": {0: Carrying.start(0, 3), 2: Carrying.start(6, 0)}, "docks": docks})
	ok(int(trips[0].units) == beach, "it lands only %d a day there: porters wade out to the beached boat" % int(trips[0].units))
	# 4. a route by land
	R.reset()
	ok(R.cannot(0, 1, "stone", "gozzo", {}, {"land": true, "land_effort": INF}) != "", "no land route across the sea")
	ok(R.cannot(0, 1, "coin", "gozzo", {}, {"land": true, "land_effort": 300.0}) != "", "coin does not go by land")
	var made: Dictionary = R.add(0, 1, "stone", "gozzo", {}, {"land": true, "land_effort": 400.0})
	ok(made.why == "" and R.is_land(made.route) and R.route_upkeep(made.route) == 0, "a land route needs no dock and costs nothing a day")
	books[0].stock.stone = 100
	books[1].stock = {}
	var t0 := Carrying.start(0, 3)
	trips = R.day(books, {0: {}, 1: {}}, {}, {"carry": {0: t0, 1: {}}, "docks": {}})
	var by_mule := int(trips[0].units)
	ok(by_mule > 0 and int(books[1].stock.stone) == by_mule, "three mules take %d stone a day over 400 effort" % by_mule)
	R.list[0].effort = 4000.0
	books[0].stock.stone = 100
	trips = R.day(books, {0: {}, 1: {}}, {}, {"carry": {0: Carrying.start(0, 3), 1: {}}, "docks": {}})
	ok(trips.is_empty() or int(trips[0].units) < by_mule / 3, "over 4000 effort they take far fewer (%d)" % (0 if trips.is_empty() else int(trips[0].units)))
	# 5. over open ground: a hill costs more than the flat; the sea stops it
	var flat := func(_x: float, _z: float) -> float: return 2.0
	var hill := func(x: float, _z: float) -> float: return 2.0 + 200.0 * maxf(0.0, 1.0 - absf(x - 500.0) / 500.0)
	var bay := func(x: float, _z: float) -> float: return -3.0 if x > 400.0 and x < 600.0 else 2.0
	var e_flat := Haul.land_effort(Vector2(0, 0), Vector2(1000, 0), flat)
	var e_hill := Haul.land_effort(Vector2(0, 0), Vector2(1000, 0), hill)
	ok(absf(e_flat - 1000.0 * float(H.rough)) < 1.0 and e_hill > e_flat * 1.5, "1000 m of open ground costs %d effort flat, %d over a 200 m hill" % [roundi(e_flat), roundi(e_hill)])
	ok(is_inf(Haul.land_effort(Vector2(0, 0), Vector2(1000, 0), bay)), "a channel right across: no way by land")
	var cove := func(x: float, z: float) -> float: return -3.0 if x > 400.0 and x < 600.0 and z > -300.0 else 2.0
	var e_cove := Haul.land_effort(Vector2(0, 0), Vector2(1000, 0), cove)
	ok(not is_inf(e_cove) and e_cove > e_flat * 1.2, "a cove in the way: the walk goes round it (%d effort against %d straight)" % [roundi(e_cove), roundi(e_flat)])
	# 6. the comparison: long or rough is cheaper by sea, a short hop by land
	var far_land := Haul.by_land(hold, "stone", e_hill, true)
	var far_sea := Haul.by_sea(hold, 1400.0, hold, true, true)
	ok(Haul.cheaper(far_land, far_sea) == "sea" and float(far_land.cost) > 5.0 * float(far_sea.cost), "%d stone over the hill: %s" % [hold, Haul.words(far_land, far_sea)])
	var hop_land := Haul.by_land(4, "stone", 150.0 * float(H.rough), true)
	var hop_sea := Haul.by_sea(4, 200.0, hold, true, true)
	ok(Haul.cheaper(hop_land, hop_sea) == "land", "4 stone 150 m along the shore: %s" % Haul.words(hop_land, hop_sea))
	ok(Haul.words(Haul.by_land(hold, "stone", INF, true), far_sea).begins_with("By land: no way"), "across the sea the land line says there is no way")
	var no_mules := Haul.by_land(hold, "stone", e_hill, false)
	ok(int(no_mules.trips) > int(far_land.trips) and str(no_mules.who) == "porter", "with no mule stable the trips are porters' (%d against %d by mule)" % [int(no_mules.trips), int(far_land.trips)])
	ok(float(Haul.by_sea(hold, 1400.0, hold, false, false).hours) > float(far_sea.hours), "with no docks the sea trip takes longer (loading on a beach)")
	print(Haul.words(far_land, far_sea))
	print(Haul.words(hop_land, hop_sea))
	print("Haul tests: %d checks, %d failed" % [checks, failed])
	quit(1 if failed > 0 else 0)
