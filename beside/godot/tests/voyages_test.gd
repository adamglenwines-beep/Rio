extends SceneTree
## Tests for founding by boat (scripts/voyages.gd, J3). Run from the repo root:
##   godot --headless --path godot -s tests/voyages_test.gd

const V := preload("res://scripts/voyages.gd")
var fails := 0
var checks := 0


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("FAIL: ", what)


func _init() -> void:
	V.ready()
	V.reset()
	var C: Dictionary = V.cfg
	ok(int(C.boats.gozzo.hold) < int(C.boats.tartana.hold) and int(C.boats.tartana.hold) <= int(C.boats.leudo.hold), "the gozzo is small, the tartana and leudo bigger")
	# units
	ok(V.units({"stone": 4, "wood": 2}) == 6, "stone and wood take a unit each")
	ok(V.units({"coin": 500}) == 0 and V.units({"coin": 50, "stone": 4}) == V.units({"stone": 4}), "N30: coin takes no room")
	ok(V.units({"food": int(C.cargo.food.per_unit) * 2 + 1}) == 3, "food is carried several to a unit, rounded up")
	ok(V.cannot("gozzo", {"stone": int(C.boats.gozzo.hold), "coin": 90}, 0, {"purse": 100, "stock": {"stone": 90}}, 0) == "" and V.words("gozzo", {"stone": 4, "coin": 50}, 0).contains("50 coin"), "N30: a full gozzo takes the coin along too, and says so")
	ok(V.units({}) == 0 and V.units({"stone": 0}) == 0, "nothing aboard takes no room")
	# what stops a loading
	var book := {"purse": 100, "stock": {"stone": 10, "wood": 4}}
	ok(V.cannot("raft", {}, 0, book, 0) != "", "an unknown boat is refused")
	ok(V.cannot("gozzo", {"stone": int(C.boats.gozzo.hold) + 1}, 0, book, 0) != "", "more than the hold is refused")
	ok(V.cannot("gozzo", {"gold": 1}, 0, book, 0) != "", "unknown cargo is refused")
	ok(V.cannot("gozzo", {}, int(C.boats.gozzo.seats) + 1, book, 9) != "", "more settlers than seats is refused")
	ok(V.cannot("tartana", {}, 2, book, 1) != "", "settlers must be families with no job")
	ok(V.cannot("leudo", {"stone": 11}, 0, book, 0) != "", "more stone than the town has is refused")
	ok(V.cannot("leudo", {"coin": 101}, 0, book, 0) != "", "more coin than the purse is refused")
	ok(V.cannot("leudo", {"coin": 95, "food": 6}, 0, book, 0) != "", "food is paid for from the purse too")
	ok(V.cannot("tartana", {"stone": 8, "coin": 50, "food": 6}, 2, book, 3) == "", "a fair load is accepted")
	# sailing takes the load out of the town
	var a := Vector2(0, 0)
	var b := Vector2(450.0, 0)
	var r: Dictionary = V.sail(0, book, "tartana", {"stone": 6, "wood": 2, "coin": 50, "food": 6}, 2, 3, a, b, b + Vector2(10, 0))
	ok(str(r.why) == "" and V.list.size() == 1, "the tartana sails")
	ok(int(book.stock.stone) == 4 and int(book.stock.wood) == 2, "its stone and wood left the town's stock")
	ok(int(book.purse) == 100 - 50 - 6 * int(C.cargo.food.price), "the coin carried and the food bought left the purse")
	var secs := float(r.voyage.secs)
	ok(absf(secs - SeaSpeed.seconds("tartana", 450.0)) < 0.01 and secs > 450.0 / SeaSpeed.pace("tartana"), "N34: its way takes as long as its length by its speed (%.0f s for 450 m)" % secs)
	var bad: Dictionary = V.sail(0, book, "tartana", {"stone": 8}, 0, 0, a, b, b)
	ok(str(bad.why) != "" and V.list.size() == 1 and int(book.stock.stone) == 4, "a refused loading takes nothing")
	# under way
	ok(absf(float(V.at(r.voyage).t)) < 0.001, "when it casts off it is at the start")
	var half := float(V.at(r.voyage, secs * 0.5).t)
	ok(half >= 0.5 and half < 0.55, "after half its time it is a little more than half way: it loses its way at the end (N35; %.3f)" % half)
	ok(float(V.at(r.voyage, secs - 0.001).t) > 0.999 and float(V.at(r.voyage, secs - 1.0).t) < 1.0, "and there at the very second it always was")
	ok((V.at(r.voyage, secs * 0.5).heading as Vector2).distance_to(Vector2(1, 0)) < 0.001, "it heads for the landing")
	ok(not V.go(secs - 1.0) and V.landed().is_empty() and V.list.size() == 1, "a second before its time it has not landed")
	ok(V.go(1.0), "then it is there")
	var landed: Array = V.landed()
	ok(landed.size() == 1 and V.list.is_empty(), "and lands at that moment, whatever the hour")
	# landing: stone and coin to the site up to what it wants, the rest to the new town
	var site := {"stone": 0, "coin": 0}
	var nb := {"purse": 0, "stock": {}}
	var got: Dictionary = V.unload(landed[0], site, {"stone": 4, "coin": 50}, nb)
	ok(int(got.stone) == 4 and int(site.stone) == 4, "the site takes the stone it wants")
	ok(int(nb.stock.stone) == 2, "the stone over goes into the new town's stock")
	ok(int(got.coin) == 50 and int(site.coin) == 50 and int(nb.purse) == 0, "the coin goes to the site")
	ok(int(nb.stock.wood) == 2, "the wood goes into the new town's stock")
	ok(int(nb.boat_food) == 6 and int(nb.boat_settlers) == 2, "the food and the settlers are counted for the new town")
	ok(V.words("tartana", {"stone": 8, "coin": 50}, 2).contains("8 stone") and V.words("gozzo", {}, 0).contains("nothing aboard"), "a load reads in plain words")
	print("Voyage tests: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)
