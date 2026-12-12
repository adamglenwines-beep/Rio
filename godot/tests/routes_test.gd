extends SceneTree
## Tests for the player's boat routes (scripts/routes.gd, J4). Run from the repo root:
##   godot --headless --path godot -s tests/routes_test.gd

const R := preload("res://scripts/routes.gd")
var fails := 0
var checks := 0


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("FAIL: ", what)


func _init() -> void:
	R.ready()
	R.reset()
	var C: Dictionary = R.cfg
	var docks := {0: true, 1: true}
	var books := {0: {"purse": 100, "stock": {"stone": 30}}, 1: {"purse": 0, "stock": {}}, 2: {"purse": 0, "stock": {}}}
	# setting up
	ok(R.cannot(0, 0, "fish", "gozzo", docks) != "", "a route needs two towns")
	ok(R.cannot(0, 2, "fish", "gozzo", docks) != "", "the receiving town needs a dock")
	ok(R.cannot(2, 0, "fish", "gozzo", docks) != "", "the sending town needs a dock")
	ok(R.cannot(0, 1, "gold", "gozzo", docks) != "" and R.cannot(0, 1, "fish", "raft", docks) != "", "unknown goods and boats are refused")
	var made: Dictionary = R.add(0, 1, "fish", "gozzo", docks)
	ok(str(made.why) == "" and R.list.size() == 1, "a fish route by gozzo is set up")
	ok(R.cannot(0, 1, "fish", "tartana", docks) != "", "one route per good between two towns")
	ok(R.upkeep(0) == int(C.boats.gozzo.upkeep) and R.upkeep(1) == 0, "the sending town pays the boat")
	# a day good: what was left unsold is put by, carried, and arrives as 'brought'
	var hold := int(C.boats.gozzo.hold)
	var trips: Array = R.day(books, {0: {"fish": 5}, 1: {}})
	if int(C.boats.gozzo.days) == 1:
		ok(trips.size() == 1 and int(trips[0].units) == 5, "the gozzo carries the 5 fish left unsold")
		ok(int(books[1].get("brought", {}).get("fish", 0)) == 5, "they arrive for the other town's stall")
		ok(not books[0].has("brought") or int(books[0].brought.get("fish", 0)) == 0, "nothing comes back to the sender")
	trips = R.day(books, {0: {"fish": 500}, 1: {}})
	ok(int(trips[0].units) == hold, "a boat carries no more than its hold")
	R.used(books[1])
	ok((books[1].brought as Dictionary).is_empty(), "the town's day clears what was brought")
	trips = R.day(books, {0: {"fish": 0}, 1: {}})
	ok(trips.is_empty() and int(R.list[0].last) == 0, "nothing left unsold, nothing carried")
	# two routes share a town's leftovers in order
	R.add(0, 1, "wine", "gozzo", docks)
	var third: Dictionary = R.add(0, 1, "stone", "leudo", docks)
	ok(str(third.why) == "", "a stone route by leudo is set up")
	# stored goods: after the leudo's trip time, down to what the town keeps
	var days := int(C.boats.leudo.days)
	var carried := 0
	for d in days:
		for t in R.day(books, {0: {}, 1: {}}):
			if str(t.good) == "stone":
				carried += int(t.units)
		if d < days - 1:
			ok(carried == 0, "the leudo is still under way on day %d" % (d + 1))
	ok(carried == mini(int(C.boats.leudo.hold), 30 - int(C.keep.stone)), "the leudo carries stone down to what the town keeps (%d)" % carried)
	ok(int(books[0].stock.stone) == 30 - carried and int(books[1].stock.get("stone", 0)) == carried, "stone leaves one stock and enters the other")
	# coin
	R.remove(int(R.list[0].id))
	ok(R.list.size() == 2, "a route can be taken away")
	R.add(0, 1, "coin", "gozzo", docks)
	R.day(books, {})
	var sent := mini(int(C.boats.gozzo.hold), 100 - int(C.keep.coin))
	if int(C.boats.gozzo.days) == 1:
		ok(int(books[0].purse) == 100 - sent and int(books[1].purse) == sent, "coin moves purse to purse, down to what the town keeps")
	# limits and tidying
	R.reset()
	for i in int(C.most_routes):
		R.add(0, 1, (C.goods as Dictionary).keys()[i], "gozzo", docks)
	ok(R.cannot(0, 1, (C.goods as Dictionary).keys()[int(C.most_routes)], "gozzo", docks) != "", "a town sends only so many routes")
	R.drop_town(1)
	ok(R.list.is_empty(), "routes of a town that is gone are dropped")
	var one: Dictionary = R.add(0, 1, "fish", "tartana", docks).route
	ok(R.words(one, {0: "Porto Vecchio", 1: "Cala"}).contains("Porto Vecchio to Cala") and R.words(one, {}).contains("fish"), "a route reads in plain words")
	# a town that is not in the books is skipped, not crashed on
	ok(R.day({0: books[0]}, {0: {"fish": 3}}).is_empty(), "a route to a town with no book carries nothing")
	print("Route tests: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)
