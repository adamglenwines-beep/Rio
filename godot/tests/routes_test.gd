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
	Haul.on = false
	ok(R.cannot(0, 2, "fish", "gozzo", docks) != "", "boat loading free: the receiving town needs a dock, as before C3")
	Haul.on = true
	ok(R.cannot(0, 2, "fish", "gozzo", docks) == "", "C3: a boat can go to a town with no dock (it is beached there)")
	ok(R.cannot(2, 0, "fish", "gozzo", docks) == "", "A3: a town with no dock may send by gozzo from its beach")
	ok(R.cannot(0, 2, "fish", "tartana", docks).contains("only a gozzo") and R.cannot(2, 0, "fish", "leudo", docks).contains("only a gozzo"), "A3: a tartana or a leudo needs a dock at both ends")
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
	# K3: store to store, at a frequency the player sets
	R.reset()
	var kb := {0: {"purse": 100, "stock": {}}, 1: {"purse": 0, "stock": {}}}
	var k1: Dictionary = R.add(0, 1, "fish", "gozzo", docks, {"from_store": "(1, 2)", "to_store": "(8, 9)", "every": 3}).route
	ok(k1.has("from_store") and k1.has("to_store") and R.every(k1) == 3, "a route from one store house to another, every 3 days")
	ok(R.cannot(0, 1, "fish", "gozzo", docks, {"from_store": "(1, 2)", "to_store": "(8, 9)"}) != "", "the same store-to-store route is refused twice")
	ok(R.cannot(0, 1, "fish", "gozzo", docks, {"from_store": "(5, 5)"}) == "", "another store of the same town may send the same good")
	ok(R.route_upkeep(k1) == maxi(1, int(ceil(float(int(C.boats.gozzo.upkeep) * int(C.boats.gozzo.days)) / 3.0))), "a boat that sails less often costs less a day")
	var kl := {0: {"fish": 9}, 1: {}}
	var ks := {0: {"(1, 2)": {"fish": 2}, "(5, 5)": {"fish": 7}}}
	var kt: Array = R.day(kb, kl, ks)
	ok(kt.is_empty() and int(k1.waiting) == 2, "day 1: it puts by only what ITS store has left (2 of the town's 9), and does not sail")
	kt = R.day(kb, kl, ks)
	ok(kt.is_empty() and int(k1.waiting) == 4, "day 2: 2 more wait, still in port")
	kt = R.day(kb, kl, ks)
	ok(kt.size() == 1 and int(kt[0].units) == 6, "day 3: it sails with the 6 put by")
	ok(int(kb[1].get("brought_store", {}).get("(8, 9)", {}).get("fish", 0)) == 6 and int(kb[1].get("brought", {}).get("fish", 0)) == 0, "the load lands in the receiving store house, not on the stalls")
	R.change_every(k1, -5)
	ok(R.every(k1) == int(C.boats.gozzo.days), "it cannot sail more often than the boat's own trip time")
	R.change_every(k1, 99)
	ok(R.every(k1) == int(C.every_most), "nor less often than every_most")
	R.used(kb[1])
	ok((kb[1].brought_store as Dictionary).is_empty(), "the next day clears what the store was brought")
	var k2: Dictionary = R.add(0, 1, "stone", "gozzo", docks, {"every": 2}).route
	ok(R.every(k2) == 2 and not k2.has("from_store"), "an old-style route (quay to stock) still works, with a frequency")
	# UI1: a second boat on a route, and a route that is paused
	R.reset()
	var ub := {0: {"purse": 50, "stock": {"stone": 90}}, 1: {"purse": 0, "stock": {}}}
	var u1: Dictionary = R.add(0, 1, "stone", "gozzo", docks, {}).route
	ok(R.cannot(0, 1, "stone", "gozzo", docks, {}) != "" and R.cannot(0, 1, "stone", "gozzo", docks, {"more": true}) == "", "a second route of the same kind only as one boat more")
	R.add(0, 1, "stone", "gozzo", docks, {"more": true})
	ok(R.list.size() == 2 and R.sent(0) == 1 and R.key_of(R.list[0]) == R.key_of(R.list[1]), "two boats are one route")
	for i in int(C.most_routes) - 1:
		R.add(0, 1, ["fish", "wood", "wine", "oil", "clay", "lime"][i], "gozzo", docks, {})
	ok(R.sent(0) == int(C.most_routes) and R.cannot(0, 1, "coin", "gozzo", docks, {}) != "" and R.cannot(0, 1, "stone", "gozzo", docks, {"more": true}) == "", "the most routes counts routes, not boats")
	R.list.resize(1)
	R.pause(u1, true)
	for i in 3:
		R.day(ub, {0: {}, 1: {}})
	ok(int(ub[0].stock.stone) == 90 and int(ub[0].purse) == 50 and R.route_upkeep(u1) == 0 and R.paused(u1), "a paused route takes nothing and costs nothing")
	R.pause(u1, false)
	for i in 3:
		R.day(ub, {0: {}, 1: {}})
	ok(int(ub[0].stock.stone) < 90 and int(ub[1].stock.get("stone", 0)) > 0 and R.route_upkeep(u1) > 0, "and sails again when it goes on")
	# the K3 switch off: a store route runs like an old one
	R.reset()
	C["store_routes"] = false
	var kb2 := {0: {"purse": 0, "stock": {}}, 1: {"purse": 0, "stock": {}}}
	var k3r: Dictionary = R.add(0, 1, "fish", "gozzo", docks, {"from_store": "(1, 2)", "to_store": "(8, 9)", "every": 5}).route
	ok(R.every(k3r) == int(C.boats.gozzo.days), "switched off: the boat sails as often as it can")
	for i in int(C.boats.gozzo.days):
		R.day(kb2, {0: {"fish": 4}, 1: {}}, {0: {"(1, 2)": {"fish": 1}}})
	ok(int(kb2[1].get("brought", {}).get("fish", 0)) >= 4 and (kb2[1].get("brought_store", {}) as Dictionary).is_empty(), "switched off: it takes the town's leftovers and lands them on the stalls")
	C["store_routes"] = true
	print("Route tests: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)
