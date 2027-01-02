extends SceneTree
## TRADE2: a boat sent once (scripts/routes.gd): it sails one time with its load, does not sail again, and the goods add up. A route whose boat it was waits, costs
## nothing meanwhile, and goes on when the trip is over. Run from the repo root:
##   godot --headless --path godot -s tests/one_trip_test.gd

var fails := 0
var checks := 0


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("FAIL: ", what)


## What the game does at each dawn (Field.routes_day): what is at sea lands, trips sent once that are over end, then the routes' day.
func dawn(books: Dictionary, left := {0: {}, 1: {}}) -> Array:
	for r in Routes.list:
		if int(r.get("aboard", 0)) > 0:
			Routes.land(r, books)
	for r in Routes.done_once():
		Routes.remove(int(r.id), books)
	return Routes.day(books, left, {}, {"by_sea": true, "docks": {0: true, 1: true}})


func _init() -> void:
	Routes.ready()
	Routes.reset()
	Haul.ready()
	var C: Dictionary = Routes.cfg
	var docks := {0: true, 1: true}
	var books := {0: {"purse": 1000, "stock": {"stone": 50}}, 1: {"purse": 0, "stock": {}}}
	var keep := int(C.keep.get("stone", 0))
	var hold := RealCarry.hold_for(int(C.boats.leudo.hold), "stone")
	# a stone trip by leudo, sent once: it goes at the next dawn even though a leudo sails only every few days
	var one: Dictionary = Routes.add(0, 1, "stone", "leudo", docks, {"once": true}).route
	ok(Routes.once(one) and Routes.sent(0) == 0, "a trip sent once is made, and is not one of the town's routes")
	ok(Routes.key_of(one).ends_with(" once"), "it is a row of its own on the dock card")
	var went := 0
	var trips := dawn(books)
	for t in trips:
		went += int(t.units)
	ok(trips.size() == 1 and bool(one.get("went", false)), "it sails at the first dawn")
	ok(int(one.get("aboard", 0)) == mini(hold, 50 - keep), "with a full hold, less what the town keeps: %d" % int(one.get("aboard", 0)))
	ok(int(books[0].stock.stone) + int(one.aboard) == 50, "the stone has left the store, none lost on the way: %d + %d" % [int(books[0].stock.stone), int(one.aboard)])
	ok(Routes.done_once().is_empty(), "while its load is at sea the trip is not over")
	for d in 6:
		trips = dawn(books)
		for t in trips:
			went += int(t.units)
	ok(Routes.list.is_empty(), "the next dawn it is over and gone")
	ok(went == mini(hold, 50 - keep), "it went once only: %d carried in 7 days" % went)
	ok(int(books[0].stock.stone) + int(books[1].stock.get("stone", 0)) == 50, "the goods add up: %d here, %d there" % [int(books[0].stock.stone), int(books[1].stock.get("stone", 0))])
	# a town's routes are full: a trip sent once may still go, even one the same as a route
	Routes.reset()
	var reg: Dictionary = Routes.add(0, 1, "stone", "gozzo", docks).route
	ok(Routes.cannot(0, 1, "stone", "gozzo", docks) != "" and Routes.cannot(0, 1, "stone", "gozzo", docks, {"once": true}) == "", "the same load as a route can be sent once")
	# the boat of a regular route sent once: that route waits, costs nothing, and goes on after
	var up := Routes.upkeep(0)
	var lent: Dictionary = Routes.add(0, 1, "stone", "gozzo", docks, {"once": true, "borrow": int(reg.id)}).route
	ok(Routes.lent(reg) and Routes.paused(reg) and Routes.route_upkeep(reg) == 0, "its route waits for the boat and costs nothing")
	ok(Routes.upkeep(0) == up, "one boat, paid once: %d a day" % Routes.upkeep(0))
	books = {0: {"purse": 1000, "stock": {"stone": 30}}, 1: {"purse": 0, "stock": {}}}
	dawn(books)
	ok(bool(lent.get("went", false)) and int(lent.get("aboard", 0)) > 0 and not bool(reg.sails), "the trip sent once sails; the route stays at home")
	var saved: Array = str_to_var(var_to_str(Routes.list))            # a save made with the load at sea
	Routes.list = saved
	ok(Routes.list.size() == 2 and Routes.lent(Routes.list[0]) and int(Routes.list[1].aboard) > 0, "a save made while it is at sea loads with the load aboard")
	dawn(books)
	ok(Routes.list.size() == 1 and not Routes.lent(Routes.list[0]) and bool(Routes.list[0].sails), "the next dawn the trip is over, and the route sails again at once")
	ok(int(books[0].stock.stone) + int(books[1].stock.get("stone", 0)) + int(Routes.list[0].get("aboard", 0)) == 30, "the goods add up after the save: %d, %d, %d aboard" % [int(books[0].stock.stone), int(books[1].stock.get("stone", 0)), int(Routes.list[0].get("aboard", 0))])
	# deleted before it is over: its route has its boat back at once
	var again: Dictionary = Routes.add(0, 1, "stone", "gozzo", docks, {"once": true, "borrow": int(Routes.list[0].id)}).route
	Routes.remove(int(again.id), books)
	ok(Routes.list.size() == 1 and not Routes.lent(Routes.list[0]), "a trip sent once that is deleted gives its route the boat back")
	print("one_trip_test: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)
