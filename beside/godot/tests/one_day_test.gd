extends SceneTree
## Tests for one person's day (scripts/one_day.gd; DAY1): who somebody is, what the line says for every kind of walk, and the rows of their day. Run from the repo root:
##   godot --headless --path godot -s tests/one_day_test.gd
## A field and a town of a few words stand in for the game: each line is set against what was put into them. The same against whole days of real towns: tests/qa/one_day.gd; the clicks: tests/qa/one_day_click.gd.

class Boats extends RefCounted:
	var _crews := {}
	var out := {}                              # boat house -> [from, to] in hours: so long it is at sea
	func who_walks(hid: String, a: float, b: float) -> String:
		if not out.has(hid): return ""
		return "others" if NewTime.hour_at(a) < float(out[hid][1]) and NewTime.hour_at(b) > float(out[hid][0]) else "crew"
	func crew(_hid) -> Dictionary: return {}


class Lines extends RefCounted:
	func walking(_h) -> Array: return []


class Field extends RefCounted:
	var fam_by_house := {}
	var plots := {"houses": []}
	var services := []
	var boats := Boats.new()
	var lines := Lines.new()
	func fishing_day(): return boats
	func angling(): return lines
	func house_id(h) -> String: return h.id
	func _carry_place(key: String, _tid) -> String:
		return {"stall:0": "the fish stall", "stall:1": "the cloth stall (placeholder)", "store:2": "the store house", "site:1,1": "a building site", "home:a:1": "home"}.get(key, str(RealCarry.cfg.card.landing) if key.begins_with("land:") else key)


var fails := 0
var checks := 0
var f: Field
var T := {}


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("FAIL: ", what)


func eq(got, want, what: String) -> void:
	ok(got == want, "%s: \"%s\" and not \"%s\"" % [what, str(got), str(want)])


func _initialize() -> void:
	_run.call_deferred()


func _ld(carrier: String, from: String, to: String, left: float, arrive: float, items := [], more := {}) -> Dictionary:
	var ld := {"id": T.loads.size() + 1000 * randi_range(1, 99999), "who": "person", "carrier": carrier, "n": items.size(), "items": items, "from": from, "to": to, "left": left, "arrive": arrive}
	ld.merge(more, true)
	T.loads.append(ld)
	OneDay.note(T, ld)
	return ld


func _done(ld: Dictionary) -> void:
	T.loads = T.loads.filter(func(o): return not is_same(o, ld))


func _says(P: Dictionary, hour: float, first := false) -> String:
	return OneDay.line(f, P, OneDay.now(f, P, hour), first)


func _rows(P: Dictionary, hour: float) -> Array:
	return OneDay.so_far(f, P, hour).map(func(r): return r[1])


func _run() -> void:
	Coin.ready()
	Trades.ready()
	RealCarry.ready()
	Records.ready()
	Towns.on = false
	f = Field.new()
	f.fam_by_house = {"a:1": [{"floor": 1}], "b:2": [{"floor": 2}, {"floor": 0}], "c:3": [{"floor": 0}, {"floor": 1}, {"floor": 2}]}
	T = {"day": 5, "loads": [], "returns": [], "plan": {"landings": [], "places": []}, "plan_no": 1}
	LiveFish.towns = {0: T}
	OneDay.forget()
	var A := HomeFacts.surname("a:1", 1)
	var B0 := HomeFacts.surname("b:2", 0)
	var B2 := HomeFacts.surname("b:2", 2)
	var C0 := HomeFacts.surname("c:3", 0)
	# whose name is it
	for q in [["p1:a:1", "a:1", 0, "family"], ["c2:a:1", "a:1", 0, "child"], ["p1:b:2:1", "b:2", 1, "family"], ["p1:b:2#fuel:1", "b:2", 1, "family"], ["p1:b:2#wood", "b:2", 0, "family"], ["p2:b:2/2", "b:2", 2, "family"],
			["s2:a:1", "a:1", 0, "child"], ["p1:b:2#rod", "b:2", 0, "family"], ["p11:b:2#rod", "b:2", 1, "family"], ["porter:3", "", -1, "porter"], ["porter:store:4", "", -1, "store"], ["dock:0", "", -1, "dock"], ["mason:7", "", -1, "mason"]]:
		var o := OneDay.owner(f, q[0])
		eq([o.hid, o.fam, o.sort], [q[1], q[2], q[3]], "whose name is %s" % q[0])
	eq(OneDay.who(f, OneDay.by_name(f, 0, "p1:a:1", 9.0, 10.0)), "one of the %s family" % A, "a grown-up")
	eq(OneDay.who(f, OneDay.by_name(f, 0, "c2:b:2:1", 9.0, 10.0)), "a child of the %s family" % B2, "a child of the second family: its floor, not its number")
	eq(OneDay.who(f, OneDay.by_name(f, 0, "p2:b:2/0", 9.0, 10.0)), "one of the %s family" % B0, "who shops: the family of that floor")
	eq(OneDay.who(f, OneDay.by_name(f, 0, "porter:3", 9.0, 10.0)), "a porter of the town", "a porter")
	# the shopper
	var P := OneDay.by_name(f, 0, "p2:a:1/1", 9.0, 10.0)
	var ld := _ld("p2:a:1/1", "home:a:1/1", "stall:0", 9.0, 10.0, [], {"who": "shopper", "leg": "out", "good": "fish", "fam": "a:1/1"})
	eq(_says(P, 9.5, true), "One of the %s family, on the way to the fish stall for fish." % A, "out for fish")
	eq(_rows(P, 9.5), [], "nothing is done yet")
	eq(_rows(P, 10.2), [], "nor when the rules have not come to him yet")
	ld.merge({"leg": "home", "from": "stall:0", "to": "home:a:1/1", "left": 10.0, "arrive": 11.0, "items": [[1, 5, "fish"]], "n": 1}, true)
	eq(_says(P, 10.5), "Going home with fish.", "and home with it")
	_done(ld)
	eq(_says(P, 11.5), "At home.", "at home")
	eq(_rows(P, 11.5), ["Bought fish at the fish stall."], "one row")
	ld = _ld("p2:a:1/1", "stall:0", "home:a:1/1", 12.5, 13.0, [], {"who": "shopper", "leg": "home", "good": "fish", "fam": "a:1/1"})
	eq(_says(P, 12.7), "Going home without fish.", "nothing left for him")
	_done(ld)
	eq(_rows(P, 13.5), ["Bought fish at the fish stall.", "Went to the fish stall and came home without fish."], "said as it was")
	eq(_says(P, 23.0), "At home.", "by night")
	# with a load, and back
	P = OneDay.by_name(f, 0, "p1:b:2", 9.0, 9.5)
	ld = _ld("p1:b:2", "store:2", "stall:1", 9.0, 9.5, [[1, 5, "lemons"], [2, 5, "fish"], [1, 4, "lemons"]])
	var both := "%s and %s" % [OneDay.good_name("lemons"), OneDay.good_name("fish")]
	eq(_says(P, 9.2, true), "One of the %s family, carrying %s to the cloth stall." % [B0, both], "with a load; nothing of the builder's words")
	_done(ld)
	T.returns = [{"who": "person", "carrier": "p1:b:2", "from": "stall:1", "to": "store:2", "left": 9.5, "arrive": 10.0, "n": 0}]
	eq(_says(P, 9.7), "Going back to the store house with empty hands.", "the way back")
	P["last_at"] = "store:2"
	T.returns = []
	eq(_says(P, 10.5), "At the store house.", "waiting there")
	eq(_says(P, 22.0), "At home.", "and at home by night")
	for k in 2:
		_done(_ld("p1:b:2", "store:2", "stall:1", 11.0 + k, 11.5 + k, [[1, 5, "lemons"], [1, 5, "fish"]]))
	eq(_rows(P, 14.0), ["Carried %s to the cloth stall, three times." % both], "the same again is one row")
	eq(OneDay.so_far(f, P, 14.0)[0][0], 9.0, "with the hour of the first")
	ld = _ld("p1:b:2", "store:2", "home:b:2", 15.0, 15.5, [[1, 5, "lemons"]])
	eq(_says(P, 15.2), "Going home with %s." % OneDay.good_name("lemons"), "home with something")
	_done(ld)
	eq(_rows(P, 16.0)[-1], "Carried %s home." % OneDay.good_name("lemons"), "and its row")
	# a round
	P = OneDay.by_name(f, 0, "porter:1", 9.0, 9.5)
	var path := [["store:2", 0.0], ["stall:0", 0.5], ["stall:1", 1.0]]
	var r1 := _ld("porter:1", "store:2", "stall:0", 9.0, 9.5, [[1, 5, "fish"]], {"round": 7, "leg": 0, "set": 9.0, "path": path})
	var r2 := _ld("porter:1", "store:2", "stall:1", 9.0, 10.0, [[1, 5, "lemons"]], {"round": 7, "leg": 1, "set": 9.0, "path": path})
	ok(_says(P, 9.2, true).begins_with("A porter of the town, carrying fish and"), "a round: all he has with him: " + _says(P, 9.2, true))
	_done(r1)
	_done(r2)
	eq(_rows(P, 11.0), ["Carried %s to the fish stall and the cloth stall." % ("fish and " + OneDay.good_name("lemons"))], "a round is one row")
	eq(_says(P, 12.0), "Done for the day.", "a porter of whom nothing is known: no house, no place")
	# whose boat is out
	f.boats.out = {"a:1": [6.0, 9.0]}
	var crew := OneDay.by_name(f, 0, "p1:a:1", 10.0, 10.5)
	var other := OneDay.by_name(f, 0, "p1:a:1", 7.0, 7.5)
	eq([crew.crew, other.crew], ["crew", "others"], "two people go by one name in a house with a boat")
	ok(not OneDay.same(crew, other), "and they are not taken for one")
	ld = _ld("p1:a:1", "store:2", "stall:0", 7.0, 7.5, [[1, 5, "fish"]])
	ok(OneDay.now(f, crew, 7.2).leg.is_empty(), "the one of the boat does not carry while at sea")
	_done(ld)
	eq([_rows(other, 8.0), _rows(crew, 8.0)], [["Carried fish to the fish stall."], []], "each has their own day")
	f.boats.out = {}
	# a man with a rod: his fish lies at the shore, not at a boat
	P = OneDay.by_name(f, 0, "p1:b:2#rod", 9.0, 9.5)
	ld = _ld("p1:b:2#rod", "land:b:2#rod", "stall:0", 9.0, 9.5, [[1, 6, "fish"]])
	_done(ld)
	T.returns = [{"who": "person", "carrier": "p1:b:2#rod", "from": "stall:0", "to": "land:b:2#rod", "left": 9.5, "arrive": 10.0, "n": 0}]
	eq(_says(P, 9.7), "Going back to the shore with empty hands.", "back to where he fishes")
	T.returns = []
	# the walks of a house
	f.plots.houses = [{"id": "c:3", "m": Vector2(5, 5), "town": 0}, {"id": "b:2", "m": Vector2(50, 5), "town": 0}]
	f.services = [{"kind": "fish_stall", "at": Vector2(30, 5)}]
	for q in [["water", "", "somebody from the house of the %s family and two others" % C0, ["On the way to the well.", "At the well.", "Going home with water.", "At home."], "Fetched water from the well."],
			["gather", "lemons", "", ["On the way to pick %s." % OneDay.good_name("lemons"), "Picking %s." % OneDay.good_name("lemons"), "Going home with %s." % OneDay.good_name("lemons"), "At home."], "Picked %s." % OneDay.good_name("lemons")],
			["gather", "salt", "", ["On the way to gather salt.", "Gathering salt.", "Going home with salt.", "At home."], "Gathered salt."],
			["", "", "one of the %s family" % C0, ["On the way to the fish stall.", "At the fish stall.", "Going home from the fish stall.", "At home."], "Stood at the fish stall."]]:
		var t := {"path": PackedVector2Array([Vector2(5, 5), Vector2(29, 5)]), "cum": PackedFloat32Array([0.0, 24.0]), "ys": PackedFloat32Array([1.0, 1.0]), "len": 24.0, "start": 100.0, "stay": 20.0, "end": 100.0 + 48.0 / 0.7 + 20.0, "speed": 0.7, "kind": "people"}
		if q[0] != "": t["why"] = q[0]
		if q[1] != "": t["good"] = q[1]
		P = OneDay.by_walk(f, t)
		if q[2] != "": eq(OneDay.who(f, P), q[2], "who walks (%s)" % q[0])
		var k := 0
		for at in [110.0, 144.0, 170.0, 200.0]:
			Coin.clock = at
			eq(_says(P, 9.0), q[3][k], "the walk (%s) at %.0f s" % [q[0], at])
			eq(_rows(P, 9.0), [q[4]] if k == 3 else [], "and its row")
			k += 1
	# the next day, the days worked out ahead, and mules
	P = OneDay.by_name(f, 0, "p1:b:2", 9.0, 9.5)
	LiveFish._said = []
	OneDay.note(T, {"who": "person", "carrier": "p1:b:2", "left": 16.0})
	LiveFish._said = null
	OneDay.note(T, {"who": "mule", "carrier": "mule:1", "left": 16.0})
	ok(OneDay.log_[0].of["p1:b:2"].size() == 4 and not OneDay.log_[0].of.has("mule:1"), "nothing is written down of a day worked out ahead, nor of a mule")
	T.day = 6
	eq(_rows(P, 8.0), [], "a new day begins empty")
	ok(OneDay.lives(f, P), "they live here")
	f.fam_by_house.erase("b:2")
	ok(not OneDay.lives(f, P), "and when the house is gone, not any more")
	ok(OneDay.lives(f, OneDay.by_name(f, 0, "porter:1", 9.0, 9.5)), "a porter has no house to lose")
	# every word there is, filled in
	for k in OneDay.cfg.now:
		var s: String = OneDay._say(str(OneDay.cfg.now[k]), {"{place}": "x", "{goods}": "y", "{good}": "z", "pick": "fish"})
		ok(not s.contains("{"), "no gap left in " + s)
	print("One day tests: %d checks, %d failed" % [checks, fails])
	quit(1 if fails else 0)
