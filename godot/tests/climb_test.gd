extends SceneTree
## DEMO-EFFORT3 (3 Jan 2027, Adam: "climbing is slower than going down. Going down costs nothing extra"): water carriers, stall sellers, pickers and shoppers climb as slowly as carriers with
## goods do, and come down at the normal pace; what is in reach of a home has not changed.   godot --headless --path godot -s tests/climb_test.gd
var bad := 0
var n := 0


func ok(c: bool, what: String) -> void:
	n += 1
	if not c:
		bad += 1
		print("  FAIL: ", what)


## The one hillside: 20 m level, 20 m of steps 10 m up, 10 m level, a point every half metre.
func _hill() -> Array:
	var p := PackedVector2Array()
	var ys := PackedFloat32Array()
	for i in 101:
		var s := i * 0.5
		p.append(Vector2(s, 0))
		ys.append(clampf((s - 20.0) * 0.5, 0.0, 10.0))
	return [p, ys]


## How fast he goes at this moment of his trip, metres a second.
func _pace(t: Dictionary, now: float) -> float:
	return absf(float(Movers.where(t, now + 0.5).walked) - float(Movers.where(t, now - 0.5).walked))


func _trip_up(start := 8.0, stay := 0.25) -> Dictionary:
	var H := _hill()
	var t := Movers._trip("people", H[0], start, stay)
	t["ys"] = H[1]
	Movers.climbs(t)
	return t


func _one_hillside() -> void:
	var H := _hill()
	var sp := Movers.speed_of("people")
	var rp: PackedVector2Array = (H[0] as PackedVector2Array).duplicate()
	var rys: PackedFloat32Array = (H[1] as PackedFloat32Array).duplicate()
	rp.reverse()
	rys.reverse()
	var up := Track.effort_of(H[0], H[1])
	var down := Track.effort_of(rp, rys)
	ok(is_equal_approx(sp, float(NewTime.cfg.speed.person)), "errands and carriers share one pace on the level")
	var carrier_up := (NewTime.real_at(10.0 + NewTime.trip_hours(up, "person", 10.0)) - NewTime.real_at(10.0))
	var carrier_down := (NewTime.real_at(10.0 + NewTime.trip_hours(down, "person", 10.0)) - NewTime.real_at(10.0))
	var flat := Movers._trip("people", H[0], 8.0, 0.25)
	ok(absf(Movers.go_of(flat) - 50.0 / sp) < 0.01 and absf(Movers.home_of(flat) - 50.0 / sp) < 0.01, "before the heights are known: its metres, the same both ways")
	var t := _trip_up()
	ok(absf(Movers.go_of(t) - carrier_up) < 0.1, "up the steps he takes as long as a carrier with goods: %.1f s (carrier %.1f)" % [Movers.go_of(t), carrier_up])
	ok(absf(Movers.home_of(t) - carrier_down) < 0.1 and absf(Movers.home_of(t) - 50.0 / sp) < 0.1, "and home down them at the normal pace: %.1f s (carrier %.1f)" % [Movers.home_of(t), carrier_down])
	ok(absf(float(t.end) - float(t.start) - float(t.stay) - Movers.go_of(t) - Movers.home_of(t)) < 0.01, "he is home when both ways and the stay are over")
	var at := float(t.start)
	ok(absf(_pace(t, at + 5.0) - sp) < 0.01, "on the level at the normal pace: %.2f m/s" % _pace(t, at + 5.0))
	var mid := at + 20.0 / sp + (20.0 + 80.0) / sp * 0.5
	ok(absf(float(Movers.where(t, mid).walked) - 30.0) < 0.1 and absf(_pace(t, mid) - sp / 5.0) < 0.01, "half way up the steps at half of their time, slowly: %.2f m/s" % _pace(t, mid))
	var back := float(t.end) - Movers.home_of(t)
	var most := 0.0
	for k in 30:
		most = maxf(most, absf(_pace(t, back + 1.0 + k) - sp))
	ok(most < 0.01, "down at the normal pace all the way (at most %.3f m/s off)" % most)
	ok(bool(Movers.where(t, at + Movers.go_of(t) + 0.5).still) and bool(Movers.where(t, back + 0.5).back), "he stands at the top between the two")
	# the other way round: down to the well in the morning, the climb is on the way home
	var d := Movers._trip("people", rp, 8.0, 0.25)
	d["ys"] = rys
	Movers.climbs(d)
	ok(absf(Movers.go_of(d) - carrier_down) < 0.1 and absf(Movers.home_of(d) - carrier_up) < 0.1, "a well below the house: quick there, slow home (%.1f s, %.1f s)" % [Movers.go_of(d), Movers.home_of(d)])
	# the bucket and the picker's count go by the new times
	t["why"] = "water"
	ok(Movers.carries(t, Movers.where(t, at + Movers.go_of(t) + 1.0), at + Movers.go_of(t) + 1.0)[0] == "water_empty" and Movers.carries(t, Movers.where(t, back + 1.0), back + 1.0)[0] == "water", "the bucket is filled at the well, half way through his stop")
	ok(Gather.count(t, at + Movers.go_of(t) - 1.0, 5) == 0 and Gather.count(t, float(t.end) - 0.5, 5) == 5 and Gather.count(t, float(t.end) + 0.5, 5) == 0, "a picker has nothing on the climb up, and all of it until he is home")


func _the_day() -> void:
	var day_s := float(Coin.cfg.rent.every_seconds)
	var sp := Movers.speed_of("people")
	var t := _trip_up(16.3)
	ok(float(t.end) <= Movers.secs(float(RealCarry.cfg.others.home_by)) + 0.01 and is_equal_approx(float(t.speed), sp), "an afternoon's climb: he sets out earlier, not faster, and is home by %.1f" % float(RealCarry.cfg.others.home_by))
	# only a walk that takes longer than the whole day is hurried: now metres and climb count together
	var p := PackedVector2Array()
	var ys := PackedFloat32Array()
	for i in 401:
		p.append(Vector2(i, 0))
		ys.append(i * 0.2)
	var long := Movers._trip("people", p, 8.0, 0.25)
	ok(is_equal_approx(float(long.speed), sp), "400 m on the level and back: no hurry (%.0f s of %.0f)" % [2.0 * 400.0 / sp, day_s])
	long["ys"] = ys
	Movers.climbs(long)
	ok(float(long.speed) > sp and float(long.end) <= day_s + 0.01 and Movers.go_of(long) > Movers.home_of(long) * 1.5, "with 80 m of climb on it: as much faster as it takes to be home by dawn (%.2f m/s), and still slower up than down" % float(long.speed))
	var again: float = long.end
	Movers.climbs(long)
	ok(is_equal_approx(float(long.end), again), "asked twice it says the same")


func _pickers() -> void:
	var sp := Movers.speed_of("people")
	var was := Gather.done_hour("lemons", 50.0)
	ok(absf(was - (7.8 + 50.0 / sp / 45.0 + 2.5)) < 0.01, "lemon trees on the level: ready when they always were (%.1f h)" % was)
	ok(is_equal_approx(Gather.done_hour("lemons", 50.0, 0.0), was) and is_equal_approx(Gather.done_hour("lemons", 50.0, -20.0), was) and is_equal_approx(Gather.done_hour("lemons", 50.0, 10.0), was), "lemon trees below the house, or 10 m above: ready at the same hour, he leaves earlier for the climb")
	var high := Gather.done_hour("lemons", 50.0, 25.0)
	ok(absf(high - (6.0 + 1.25 * (50.0 + 200.0) / sp / 45.0 + 2.5)) < 0.01 and high > was + 1.0, "25 m above: even from dawn the climb takes longer, so they are ready later (%.1f h, was %.1f)" % [high, was])
	ok(is_equal_approx(Gather.done_hour("lemons", 50.0, 80.0), 15.0), "80 m above: in the afternoon at the latest, so that some still goes to the town that day")
	var hh := Households.new()
	hh.set_lanes([], [])
	for up in [0.0, 10.0, 25.0]:
		var ready := Gather.done_hour("lemons", 50.0, up)
		var T := Movers.day(hh, [], [], 3, [{"home": Vector2(0, 0), "spot": Vector2(50, 0), "good": "lemons", "n": 6, "id": "h1", "ready": ready}])
		var t: Dictionary = T[0]
		var ys := PackedFloat32Array()
		for q: Vector2 in t.path:
			ys.append(q.x / 50.0 * up)
		t["ys"] = ys
		Movers.climbs(t)
		ok(absf(float(t.end) - Movers.secs(ready)) < 0.5 and absf(float(t.stay) - 2.5 * 45.0) < 1.0 and float(t.start) >= 0.0, "%.0f m up: done picking when the lemons lie there, after his whole time at the trees (%.0f s from %.0f)" % [up, float(t.stay), float(t.start)])
		ok(not bool(Movers.where(t, float(t.end) + 1.0).seen), "and he does not walk home with them")


func _shoppers() -> void:
	# a family the day's sum feeds from further off than the reach: it counts as at the reach when it chooses, but walks the whole way
	LiveFish.reset()
	var T := LiveFish.blank(0)
	LiveFish.towns[0] = T
	var S := {"fam": "h1/0", "stall": "stall:1", "eff": 220.0, "eff_walk": 420.0, "eff_home": 90.0, "first": true}
	S["options"] = [{"stall": "stall:1", "eff": 220.0, "eff_walk": 420.0, "eff_home": 90.0, "good": "fish"}]
	var P := {"landings": [], "links": [], "shoppers": [S], "carriers": {"mule": 0, "cart": 0, "porter": 0}, "places": ["stall:1"], "fallback": {}}
	LiveFish.new_day(T, 1, P)
	LiveFish._put(T, "stall:1", [[3, 1, "fish"]])
	LiveDay.forget()
	LiveFish.advance(T, 7.0)
	var ld := {}
	for l in T.loads:
		if str(l.who) == "shopper":
			ld = l
	ok(not ld.is_empty(), "she sets out for the stall")
	if ld.is_empty():
		return
	var sp := float(NewTime.cfg.speed.person)
	var out := NewTime.real_at(float(ld.arrive)) - NewTime.real_at(float(ld.left))
	ok(absf(out - 420.0 / sp) < 0.5, "the climb there takes as long as the whole walk: %.0f s, not the %.0f of the reach" % [out, 220.0 / sp])
	LiveFish.advance(T, float(ld.arrive) + 0.01)
	var home := NewTime.real_at(float(ld.arrive)) - NewTime.real_at(float(ld.left))
	ok(str(ld.leg) == "home" and absf(home - 90.0 / sp) < 0.5, "and the way down home its own, shorter time: %.0f s" % home)
	LiveFish.reset()
	ok(LiveFish.legs({}, "a", "b", 100.0) == [100.0, 100.0], "without the field both legs are what was given")


func _reach() -> void:
	ok(is_equal_approx(Households.effort(Vector2.ZERO, 0.0, Vector2(30, 0), 10.0), 110.0) and is_equal_approx(Households.effort(Vector2(30, 0), 10.0, Vector2.ZERO, 0.0), 110.0), "what is in reach counts as before: 8 for each metre of height, the same up and down")
	ok(float(Households.cfg.needs.water.reach) == 140.0 and float(Households.cfg.needs.food.reach) == 220.0, "and the limits are the same")


func _initialize() -> void:
	Households.ready()
	Coin.ready()
	Gather.ready()
	RealCarry.ready()
	RealCarry.on = true
	RealCarry.apply()
	_one_hillside()
	_the_day()
	_pickers()
	_shoppers()
	_reach()
	print("climb_test: %d checks, %d failed" % [n, bad])
	quit(1 if bad else 0)
