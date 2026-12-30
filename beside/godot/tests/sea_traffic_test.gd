extends SceneTree
## E3: boats keep out of each other's way (scripts/sea_traffic.gd). godot --headless --path godot -s tests/sea_traffic_test.gd
var bad := 0
var n := 0


func ok(c: bool, what: String) -> void:
	n += 1
	if not c:
		bad += 1
		print("  FAIL: ", what)


func _boat(key: String, way: PackedVector2Array, from: float, to: float, more := {}) -> Dictionary:
	var b := {"key": key, "ln": 7.1, "bm": 2.2, "home": way[0], "way": way, "out": [from, to], "back": [0.6, 0.8], "sides": [4.0, 8.0, 0.0], "lates": [0.0, 0.02, 0.04]}
	b.merge(more, true)
	return b


func _worst(t: SeaTraffic) -> float:
	var most := 0.0
	for k in t.chosen:
		for leg in t.chosen[k]:
			most = maxf(most, float(t.chosen[k][leg][2]))
	return most


func _init() -> void:
	SeaTraffic.ready()
	var line := PackedVector2Array([Vector2(0, 0), Vector2(300, 0)])
	var other := PackedVector2Array([Vector2(300, 0), Vector2(0, 0)])
	# 1. a way to the right
	var w := SeaTraffic.beside(line, 4.0)
	ok(w[0] == line[0] and w[-1] == line[1], "a way to the side starts and ends where the course does")
	ok(SeaTraffic.spot(w, SeaTraffic.lengths(w), 150.0).distance_to(Vector2(150, 4)) < 0.5, "to the right of a boat that sails to the east is the south (+z), by 4 m")
	ok(SeaTraffic.beside(other, 4.0).has(SeaTraffic.beside(other, 4.0)[1]) and SeaTraffic.spot(SeaTraffic.beside(other, 4.0), SeaTraffic.lengths(SeaTraffic.beside(other, 4.0)), 150.0).y < -3.0, "and to the north for one that comes the other way")
	ok(absf(SeaTraffic.spot(SeaTraffic.beside(line, 4.0, 30.0, 30.0), PackedFloat32Array([0, 30, 300]), 15.0).y) < 0.01, "the first metres, off the berth, stay as they are")
	ok(SeaTraffic.beside(line, 4.0, 0.0, 0.0, func(p: Vector2) -> bool: return p.y < 1.0) == line, "no water to that side: the course stays")
	var rock := SeaTraffic.beside(line, 8.0, 0.0, 0.0, func(p: Vector2) -> bool: return p.distance_to(Vector2(150, 8)) > 12.0)
	var near := INF
	for i in 300:
		var q := SeaTraffic.spot(rock, SeaTraffic.lengths(rock), i)
		if q.y > 0.6:
			near = minf(near, q.distance_to(Vector2(150, 8)))
	ok(near > 10.0, "a boat at the side of its course keeps clear of a rock there (%.1f m)" % near)
	var bent := PackedVector2Array([Vector2(0, 0), Vector2(100, 0), Vector2(100, 100)])
	ok(SeaTraffic.beside(bent, 4.0, 0.0, 0.0, func(_p: Vector2) -> bool: return false) == bent, "a bent course in narrow water stays as it is, corners and all")
	# 2. two boats that meet
	var a := _boat("a", line, 0.1, 0.3)
	var b := _boat("b", other, 0.1, 0.3)
	var before := SeaTraffic.new([a, b])
	before._tracks = [before._track(a, {}), before._track(b, {})]
	ok(before._meets(0, "out", before._tracks[0]) > 0.5, "two boats on one line meet (so there is something to mend)")
	var t := SeaTraffic.new([a, b])
	ok(t.work(10000.0), "the work comes to an end")
	ok(_worst(t) <= SeaTraffic.ENOUGH, "each to the right: they pass each other")
	# 3. the same facts give the same ways, in one go or a little at a time
	var u := SeaTraffic.new([a.duplicate(true), b.duplicate(true)])
	var steps := 1
	var end := Time.get_ticks_msec() + 60000                   # (part of the work is done on another core: on a busy machine it needs its turn first, as between two pictures of the game)
	while not u.work(0.01) and Time.get_ticks_msec() < end:
		steps += 1
		OS.delay_usec(200)
	ok(str(u.chosen) == str(t.chosen) and steps > 2, "worked out in %d small steps: the same ways" % steps)
	# 4. narrow water: no side, so one waits
	var none := func(_p: Vector2) -> bool: return false
	var c := _boat("c", line, 0.1, 0.3, {"back": [], "ln": 7.1})
	var d := _boat("d", PackedVector2Array([Vector2(150, -100), Vector2(150, 100)]), 0.1, 0.3, {"back": []})
	var v := SeaTraffic.new([c, d], none)
	v.work(10000.0)
	ok(_worst(v) <= SeaTraffic.ENOUGH and float(v.chosen.d.out[1]) > 0.0, "two ways cross in narrow water: the second boat casts off a little later")
	# 5. a fishing boat's hours at sea stay as the catch is counted
	var e := _boat("e", line, 0.0, 0.2, {"trims": true, "lates": [0.05]})
	var s := SeaTraffic.new([e])
	var out: Array = s._leg(e, "out", line, 0.05)
	var back: Array = s._leg(e, "back", line, 0.05)
	ok(int(out[0]) == int(ceil(0.05 * s._n)) and int(out[0]) + (out[1] as PackedVector2Array).size() - 1 == int(0.2 * s._n), "a fishing boat that waits is at its fishing as early as ever")
	ok(int(back[0]) == int(ceil(0.6 * s._n)) and int(back[0]) + (back[1] as PackedVector2Array).size() - 1 <= int(0.75 * s._n), "and leaves it as late as ever, home a little sooner")
	# 6. two that block each other's berth: the first must be home before the other
	var g := _boat("g", PackedVector2Array([Vector2(0, 0), Vector2(280, 0), Vector2(300, 0)]), 0.1, 0.3, {"sides": [0.0]})
	var h := _boat("h", PackedVector2Array([Vector2(0, 60), Vector2(270, 60), Vector2(285, 0)]), 0.1, 0.3, {"sides": [0.0]})
	var x := SeaTraffic.new([g, h], none)
	x.work(10000.0)
	ok(_worst(x) <= 40.0 and x._finished, "it ends, and keeps the best it found, even where nothing helps")
	# 7. N34: a boat that left yesterday and sails home today; the others see it, and it is not there any more when it is home
	var night := {"key": "voyage:x1", "ln": 7.1, "bm": 2.2, "home": line[0], "way": line, "back": [0.0, 0.1], "span_back": [0.5, 1.0], "seen": false, "sides_back": [0.0]}
	var i := _boat("i", line, 0.02, 0.2)
	var y := SeaTraffic.new([night, i])
	ok(y.work(10000.0), "a boat with only a way home is worked out too")
	var T: Dictionary = y._tracks[0]
	ok((T.at[0] as Vector2).distance_to(Vector2(150, 0)) < 2.0 and T.there[int(0.05 * y._n)] == 1 and T.there[int(0.5 * y._n)] == 0, "at dawn it is half way home, and gone from the sea when it is there")
	ok(float(y.chosen.i.out[2]) <= SeaTraffic.ENOUGH and _worst(y) <= SeaTraffic.ENOUGH, "a boat that leaves the port meanwhile gives way")
	night = night.duplicate(true)
	night["back"] = [0.05, 0.2]
	night.erase("span_back")
	var y2 := SeaTraffic.new([night])
	y2.work(10000.0)
	ok(y2._tracks[0].at[0] == line[1] and y2._tracks[0].there[0] == 1, "before it turns for home it is at the other end")
	# 8. one more boat when the others have their ways: it looks for a side of its own, today and for its way tomorrow
	var z := SeaTraffic.new([_boat("k", line, 0.1, 0.3, {"sides": [0.0], "lates": [0.0]})])
	z.work(10000.0)
	var one := {"key": "voyage:x2", "ln": 7.1, "bm": 2.2, "home": line[0], "way": line, "out": [0.1, 0.3], "seen": false, "sides_out": [0.0, 4.0], "sides_back": [0.0, 4.0]}
	var then := one.duplicate(true)
	then.erase("out")
	then["back"] = [0.1, 0.3]
	var got := z.place([[one, then]])
	ok(got == {"which": 0, "out": 4.0, "back": 4.0}, "beside a boat that leaves at the same moment, and clear of the one it will meet tomorrow (%s)" % str(got))
	var narrow := SeaTraffic.new([_boat("k", line, 0.1, 0.3, {"sides": [0.0], "lates": [0.0]})], func(_p: Vector2) -> bool: return false)
	narrow.work(10000.0)
	var soon := {"key": "voyage:x3", "ln": 7.1, "bm": 2.2, "home": line[0], "way": line, "out": [0.1, 0.3], "seen": false, "sides_out": [0.0]}
	var later := soon.duplicate(true)
	later["out"] = [0.13, 0.3]
	later["waits"] = 0.03
	ok(int(narrow.place([[soon, {}], [later, {}]]).which) == 1 and narrow._tracks[1].there[int(0.115 * narrow._n)] == 1, "where there is no room to the side it casts off a little later, and lies ready until then")
	# 8. LD1: a day like one before: the answer of then, without looking for it again
	var again := SeaTraffic.new([a.duplicate(true), b.duplicate(true)])
	again.take(bytes_to_var(var_to_bytes(t.answer())))
	ok(again.work(10000.0) and again.looks == 0, "a day like one before: nobody looks for his way again")
	ok(again.answer() == t.answer() and ["a", "b"].all(func(k): return again.way_of(a if k == "a" else b, float(again.chosen[k].out[0])) == t.way_of(a if k == "a" else b, float(t.chosen[k].out[0]))), "the very same ways and hours")
	ok(again._tracks[0].at == t._tracks[0].at and again._tracks[1].dir == t._tracks[1].dir, "and where each boat is through the day, for one that is sent off later")
	var more := SeaTraffic.new([a, b, _boat("e", line, 0.5, 0.55)])
	more.take(t.answer())
	ok(more.work(10000.0) and more.chosen.e.out[0] == 4.0, "a boat that was not there then keeps to its usual side until its turn comes")
	# 8b. BOAT1: after a load: a little in each picture, never more than one way (there and back) or one leg, and the same answer as in one go
	var fleet := []
	for k in 12:
		fleet.append(_boat("f%d" % k, line if k % 2 == 0 else other, 0.1 + 0.01 * k, 0.4 + 0.01 * k))
	var whole := SeaTraffic.new(fleet.duplicate(true))
	whole.work(100000.0)
	var bits := SeaTraffic.new(fleet.duplicate(true))
	var most := 0
	var pictures := 0
	var ended := false
	while not ended and pictures < 100000:
		var was := bits.looks
		var legs := bits._legs.size()
		ended = bits.work(0.0)
		most = maxi(most, maxi(bits.looks - was, bits._legs.size() - legs))
		pictures += 1
		OS.delay_usec(50)
	ok(ended and most <= 2 and pictures > 24, "looked for in slices: one way at most in a picture (%d; %d pictures)" % [most, pictures])
	ok(bits.answer() == whole.answer() and bits.looks == whole.looks, "and the answer is the one of the work in one go")
	var laid := SeaTraffic.new(fleet.duplicate(true))
	laid.take(whole.answer())
	var laid_whole := SeaTraffic.new(fleet.duplicate(true))
	laid_whole.take(whole.answer())
	laid_whole.work(100000.0)
	most = 0
	pictures = 0
	ended = false
	while not ended and pictures < 1000:
		var legs := laid._legs.size()
		ended = laid.work(0.0)
		most = maxi(most, laid._legs.size() - legs)
		pictures += 1
	ok(ended and most <= 1 and range(12).all(func(k): return laid._tracks[k].at == laid_whole._tracks[k].at and laid._tracks[k].dir == laid_whole._tracks[k].dir), "kept ways: written down a leg in a picture, the same places")
	var first := SeaTraffic.new([_boat("p", line, 0.1, 0.4), _boat("q", line, 0.1, 0.4), _boat("r", line, 0.1, 0.4), _boat("s", other, 0.1, 0.4), _boat("t", line, 0.5, 0.55), _boat("u", line, 0.1, 0.4, {"sides": [0.0, 4.0]})])
	first.take({}, true)
	ok([first.chosen.p.out[0], first.chosen.q.out[0], first.chosen.r.out[0]] == [4.0, 8.0, 0.0], "nothing known yet: three boats on one course start on three sides of it")
	ok(first.chosen.t.out[0] == 4.0 and first.chosen.u.out[0] == 0.0, "one that sails at another time keeps to its usual side, and so does a fishing boat")
	# 9. the numbers
	for l in (SeaTraffic.cfg.late as Array) + (SeaTraffic.cfg.wait as Array):
		ok(float(l) >= 0.0 and float(l) <= 0.1, "nobody waits longer than a tenth of a day")
	print("Sea traffic tests: %d checks, %d failed" % [n, bad])
	quit(1 if bad else 0)
