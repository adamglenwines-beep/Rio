extends SceneTree
## N34, N36: boats sail at a real speed, and what they bring is there when they are (scripts/sea_speed.gd, routes.gd). Run from the repo root:
##   godot --headless --path godot -s tests/sea_speed_test.gd

var checks := 0
var failed := 0


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		failed += 1
		print("FAILED: ", what)


func _init() -> void:
	SeaSpeed.ready()
	Coin.ready()
	var S := SeaSpeed.cfg
	# one table, faster than a walker, slower than his words "real speed" would forgive
	ok(SeaSpeed.pace("gozzo") == 2.5 and SeaSpeed.pace("tartana") == 3.2 and SeaSpeed.pace("leudo") == 4.0, "gozzo 2.5, tartana 3.2, leudo 4.0 metres a second")
	for k in Voyages.cfg.get("boats", {"gozzo": 0, "tartana": 0, "leudo": 0}):
		ok((S.metres_a_second as Dictionary).has(k), "every kind of boat has a speed: %s" % k)
	# under way it really goes that fast, however long the day is
	for m in [120.0, 387.0, 746.0]:
		for k in ["gozzo", "tartana", "leudo"]:
			var secs := SeaSpeed.seconds(k, m)
			var g := SeaSpeed.gather(secs)
			var mid: float = (FishTrips.gone(0.5 + 0.5 / secs, g) - FishTrips.gone(0.5 - 0.5 / secs, g)) * m
			ok(absf(mid - SeaSpeed.pace(k)) < 0.05, "a %s on %d m goes %.2f m/s in the middle of its way (%.2f)" % [k, int(m), SeaSpeed.pace(k), mid])
			ok(FishTrips.gone(1.0 / secs, g) * m < 0.3, "and it does not start with a jerk")
	# a route boat's day
	for day_s in [210.0, 720.0]:
		for m in [60.0, 300.0, 387.0, 746.0, 952.0, 1400.0]:
			for k in ["gozzo", "tartana", "leudo"]:
				for late in [0.0, 0.054]:
					var R := SeaSpeed.route_day(k, m, day_s, late)
					var w := "%s, %d m, a day of %d s, %.3f late" % [k, int(m), int(day_s), late]
					ok(R.out_from >= 0.0 and R.out_from < R.out_to and R.out_to < R.back_from and R.back_from < R.back_to, "out, there, home, in that order: " + w)
					ok(float(R.back_to) + late < 1.0, "home before the next dawn: " + w)
					ok(absf((float(R.back_to) - float(R.back_from)) - (float(R.out_to) - float(R.out_from))) < 0.0001, "as long home as out: " + w)
	var near := SeaSpeed.route_day("gozzo", 387.0, 720.0)
	ok(absf((float(near.out_to) - float(near.out_from)) * 720.0 - SeaSpeed.seconds("gozzo", 387.0)) < 0.01 and near.out_from == S.route.leave and near.back_to == S.route.home, "a near town: it leaves and is home at the usual hours")
	var far := SeaSpeed.route_day("gozzo", 746.0, 720.0)
	ok(absf((float(far.out_to) - float(far.out_from)) * 720.0 - SeaSpeed.seconds("gozzo", 746.0)) < 0.01 and far.out_from < near.out_from and far.back_to > near.back_to, "a far one: at the same speed, so it leaves earlier and is home later")
	# words
	Coin.cfg.rent.every_seconds = 720.0
	Coin.cfg.day.dawn_hour = 6.0
	Coin.cfg.day.dusk_hour = 18.0
	Coin.cfg.day.night_from = 0.75
	ok(SeaSpeed.there(0.0, 360.0) == "today, about 14:00", "'today, about 14:00' (%s)" % SeaSpeed.there(0.0, 360.0))
	ok(SeaSpeed.there(500.0, 100.0) == "tonight, about 22:00", "after dusk it is tonight (%s)" % SeaSpeed.there(500.0, 100.0))
	ok(SeaSpeed.there(700.0, 110.0) == "tomorrow, about 8:00", "past dawn it is tomorrow (%s)" % SeaSpeed.there(700.0, 110.0))
	ok(SeaSpeed.there(0.0, 720.0 * 2.0 + 45.0).begins_with("in 2 days"), "a very long way in days")
	# what a town keeps, and coin, is at sea until the boat is there
	Routes.ready()
	Routes.reset()
	Routes.berths = {}
	var docks := {0: 0, 1: 0}
	for g in ["wood", "coin"]:
		var A := {"id": 0, "purse": 100, "stock": {"wood": 30}}
		var B := {"id": 1, "purse": 5, "stock": {}}
		var books := {0: A, 1: B}
		var r: Dictionary = Routes.add(0, 1, g, "gozzo", docks).route
		ok(not bool(r.sails), "a new route's boat sails from the next dawn on")
		var trips := Routes.day(books, {}, {}, {"by_sea": true})
		var held := func(K: Dictionary) -> int: return int(K.purse) if g == "coin" else int(K.stock.get("wood", 0))
		var n := int(r.last)
		ok(trips.size() == 1 and n > 0 and bool(r.sails) and int(r.aboard) == n, "%d %s are aboard" % [n, g])
		ok(held.call(A) == (100 if g == "coin" else 30) - n and held.call(B) == (5 if g == "coin" else 0), "they have left the one town and are not yet in the other")
		ok(Routes.land(r, books) == n and held.call(B) == n + (5 if g == "coin" else 0) and Routes.land(r, books) == 0, "there once, when the boat is there")
		Routes.day(books, {}, {}, {"by_sea": true})
		var have: int = held.call(A) + int(r.aboard)
		Routes.remove(int(r.id), books)
		ok(held.call(A) == have, "a route taken away in the middle of a trip: its load comes back")
	print("Sea speed tests: %d checks, %d failed" % [checks, failed])
	quit(1 if failed > 0 else 0)
