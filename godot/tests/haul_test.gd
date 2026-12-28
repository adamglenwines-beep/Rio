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
	Haul.docks_on = false                                       # X1's dock rules have their own test (docks_test.gd)
	var H: Dictionary = Haul.cfg
	var hold := int(R.cfg.boats.tartana.hold)
	# 1. loading: a dock takes the whole hold, a beach small loads (who carries it there is the live carriers' business: boats_live_test.gd)
	var beach := int(H.beach_most)
	ok(Haul.side(hold, "stone", true) == hold and Haul.side(hold, "stone", false) == beach, "a dock loads the whole hold, a beached boat %d a day" % beach)
	ok(Haul.through(hold, "stone", true, true) == hold and Haul.through(hold, "stone", true, false) == beach and Haul.through(hold, "stone", false, true) == beach, "the slower end counts")
	Haul.on = false
	ok(Haul.side(hold, "stone", false) == hold, "'Boat loading free': the whole hold, as before")
	Haul.on = true
	# 3. the route rules use it
	R.reset()
	var docks := {0: true, 1: true}
	var books := {0: {"id": 0, "purse": 50, "stock": {"stone": 100}}, 1: {"id": 1, "purse": 0, "stock": {}}, 2: {"id": 2, "purse": 0, "stock": {}}}
	R.add(0, 1, "stone", "tartana", docks)
	var trips: Array = R.day(books, {0: {}, 1: {}, 2: {}}, {}, {"docks": docks})
	ok(int(trips[0].units) == hold and int(R.list[0].short) == 0 and int(books[1].stock.stone) == hold and int(books[0].stock.stone) == 100 - hold, "between two docks the whole hold (%d) goes" % hold)
	# a town with no dock at the far end
	R.reset()
	ok(R.cannot(0, 2, "stone", "gozzo", docks) == "" and R.cannot(2, 0, "stone", "gozzo", docks) == "", "A3: a gozzo can be sent to a town with no dock, and from one")
	ok(R.cannot(0, 2, "stone", "tartana", docks) != "", "A3: a tartana cannot")
	R.add(0, 2, "stone", "gozzo", docks)
	books[0].stock.stone = 100
	trips = R.day(books, {0: {}, 1: {}, 2: {}}, {}, {"docks": docks})
	ok(int(trips[0].units) == beach, "it lands only %d a day there: porters wade out to the beached boat" % int(trips[0].units))
	# 4. a route by land
	R.reset()
	ok(R.cannot(0, 1, "stone", "gozzo", {}, {"land": true, "land_effort": INF}) != "", "no land route across the sea")
	ok(R.cannot(0, 1, "coin", "gozzo", {}, {"land": true, "land_effort": 300.0}) != "", "coin does not go by land")
	var made: Dictionary = R.add(0, 1, "stone", "gozzo", {}, {"land": true, "land_effort": 400.0})
	ok(made.why == "" and R.is_land(made.route) and R.route_upkeep(made.route) == 0, "a land route needs no dock and costs nothing a day")
	books[0].stock.stone = 100
	books[1].stock = {}
	trips = R.day(books, {0: {}, 1: {}}, {}, {"docks": {}})
	ok(int(trips[0].units) == mini(int(H.land_free_most), 100 - int(R.cfg.keep.stone)) and int(books[1].stock.stone) == int(trips[0].units), "by land at most %d a day where no live carriers take it" % int(H.land_free_most))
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
