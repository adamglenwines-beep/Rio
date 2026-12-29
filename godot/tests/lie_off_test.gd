extends SceneTree
## LH1: boats that wait for daylight (scripts/lie_off.gd) and who keeps the light (scripts/lighthouse.gd). Rules only. Run from the repo root:
##   godot --headless --path godot -s tests/lie_off_test.gd

var fails := 0
var checks := 0


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("FAIL: ", what)


## A field with only what the rules ask of it.
class Fld:
	var land := "island"
	var services := []
	var trade_by := {}
	var boats_node = null
	var plots := {"houses": []}
	var none := []                       # houses with a family without a trade
	var wrights := {}
	func jobless_homes(_t: int) -> Array: return none
	func boatwrights(_t: int) -> Dictionary: return wrights
	func house_id(h: Dictionary) -> String: return str(h.id)
	func boat_ways(): return self
	func may() -> Callable: return func(_p: Vector2) -> bool: return true
	func _ships() -> Array: return []
	func _route_course(r: Dictionary) -> PackedVector2Array: return r.course


func _init() -> void:
	LieOff.ready()
	Coin.ready()
	SeaSpeed.ready()
	var f := Fld.new()
	var day := float(Coin.cfg.rent.every_seconds)
	var dusk := float(Coin.cfg.day.night_from)
	# ---- why it waits
	ok(LieOff.opens(f, 0, 0.5) == 0.5 and LieOff.opens(f, 0, dusk) == dusk, "by day it comes in at once")
	ok(LieOff.opens(f, 0, dusk + 0.01) == 1.0 and LieOff.opens(f, 0, 0.99) == 1.0 and LieOff.opens(f, 0, 3.95) == 4.0, "after dusk it waits for the next dawn")
	ok(LieOff.opens(f, 0, 1.0) == 1.0 and LieOff.opens(f, 0, 1.3) == 1.3, "at dawn, and on another morning, nothing holds it")
	f.land = "valley"
	ok(LieOff.opens(f, 0, 0.95) == 0.95, "only on the island")
	f.land = "island"
	# a second reason: rough water until 0.3 of the next day. It waits until both are over.
	var sea := func(t: float) -> float: return 1.3 if t < 1.3 else t
	ok(_both(f, 0.95, sea) == 1.3 and _both(f, 0.2, sea) == 1.3 and _both(f, 1.5, sea) == 1.5, "two reasons: it waits for the later one")
	ok(_both(f, 0.5, func(t: float) -> float: return 0.93 if t < 0.93 else t) == 1.0, "one over in the dark: then it waits for daylight as well")
	# ---- who keeps the light
	Play.homes = {}
	f.services = [{"kind": "lighthouse", "at": Vector2(0, 0), "town": 0}]
	Lighthouse.look(f, 0.0, true)
	ok(not Lighthouse.lit(0), "nobody free: it stays dark")
	f.plots.houses = [{"kind": "plot", "id": "a", "m": Vector2(50, 0)}, {"kind": "plot", "id": "b", "m": Vector2(20, 0)}, {"kind": "plot", "id": "c", "m": Vector2(80, 0)}]
	var ids: Array = f.plots.houses.map(func(h): return Play.plot_id(h))
	f.none = ids.duplicate()
	Lighthouse.look(f, 1.0, true)
	ok(Lighthouse.lit(0) and f.services[0].keeper == ids[1], "the nearest free family keeps it")
	f.none = [ids[0], ids[2]]
	Lighthouse.look(f, 2.0)
	ok(Lighthouse.lit(0) and f.services[0].keeper == ids[1], "(looked at every few seconds only)")
	Lighthouse.look(f, 8.0)
	ok(Lighthouse.lit(0) and f.services[0].keeper == ids[0], "that family gets a trade: somebody else comes")
	f.none = ids.duplicate()
	Lighthouse.look(f, 9.0, true)
	ok(f.services[0].keeper == ids[0], "and stays, though a nearer one is free again")
	f.wrights = {ids[0]: true}
	f.trade_by = {0: {"stalls": [{"seller": "b"}]}}
	Lighthouse.look(f, 10.0, true)
	ok(f.services[0].keeper == ids[2], "not a boatbuilder and not a seller")
	f.services.append({"kind": "salt", "at": Vector2.ZERO, "town": 0, "outpost": {"home": 0, "workers": 2}})
	Lighthouse.look(f, 11.0, true)
	ok(not Lighthouse.lit(0) and not f.services[0].has("keeper"), "all who are free are at an outpost: it goes out")
	f.services = [{"kind": "lighthouse", "at": Vector2(0, 0), "town": 0, "site": {}}]
	f.wrights = {}
	Lighthouse.look(f, 12.0, true)
	ok(not Lighthouse.lit(0), "not before it is built")
	f.services = [{"kind": "lighthouse", "at": Vector2(0, 0), "town": 0}]
	Lighthouse.look(f, 13.0, true)
	ok(LieOff.opens(f, 0, 0.95) == 0.95 and LieOff.opens(f, 1, 0.95) == 1.0 and LieOff.opens(f, -1, 0.95) == 1.0, "a lit one lets its own town's boats in at any hour, and nobody else's")
	f.services = []
	Lighthouse.look(f, 14.0, true)
	# ---- where it waits
	var course := PackedVector2Array([Vector2(0, 0), Vector2(8, 0), Vector2(40, 5), Vector2(120, 10), Vector2(900, 60)])
	var may := func(p: Vector2) -> bool: return p.distance_to(Vector2(75, 28)) > 6.0          # a rock
	var deep := func(p: Vector2) -> float: return p.x * 0.2
	var other := PackedVector2Array([Vector2(0, -8), Vector2(300, -14)])
	var had := []
	for boat in ["gozzo", "tartana", "leudo", "gozzo", "tartana", "gozzo"]:
		var L := LieOff._look(course, boat, [other], had, may, deep, 7.0)
		ok(not L.is_empty(), "there is room for a %s (%d lie there)" % [boat, had.size()])
		if L.is_empty():
			continue
		var p: Vector2 = L.at
		var half: float = Mooring.size_of(boat).x * 0.5
		ok(deep.call(p) >= float(LieOff.cfg.spot.water[boat]), "deep enough")
		ok(p.distance_to(Vector2(75, 28)) > 6.0 + half, "clear of the rock")
		ok(not LieOff._near(other, p, half + 7.0) and not LieOff._near(course, p, half), "clear of the courses")
		ok(had.all(func(o): return (o[0] as Vector2).distance_to(p) > half + float(o[1]) * 0.5 + 5.0), "clear of the others")
		ok((L.way as PackedVector2Array)[0] == p and (L.way as PackedVector2Array)[-1] == course[-1] and (L.way_in as PackedVector2Array)[0] == course[0] and (L.way_in as PackedVector2Array)[-1] == p, "its two ways begin and end where they should")
		had.append([p, half * 2.0])
	ok(LieOff._look(course, "leudo", [], [], func(_p): return false, deep, 7.0).is_empty(), "no room at all: none, and it comes in as before")
	_routes_days(f)
	RealCarry.apply()                                          # (the long day the game is played with)
	_routes_days(f)
	day = float(Coin.cfg.rent.every_seconds)
	dusk = float(Coin.cfg.day.night_from)
	# the light goes on while it lies there: it comes in at once, also past midnight of the game's day
	var r2 := {"id": 1, "boat": "gozzo", "from": 0, "to": 1, "sails": true, "course": course, "go": {"out_from": 0.05, "out_to": 0.4, "back_from": 0.5, "back_to": 0.93, "turns": 0.4, "late": 0.0, "lies": _away("gozzo", course)}}
	Routes.list = [r2]
	LieOff.look(f, 0.9 * day)
	ok(not r2.go.lies.has("in"), "dark: it is not let in")
	f.services = [{"kind": "lighthouse", "at": Vector2(0, 0), "town": 0}]
	Lighthouse.look(f, 0.95 * day, true)
	LieOff.look(f, 0.95 * day)
	ok(r2.go.lies.has("in") and absf(float(r2.go.lies["in"][0]) - 0.95) < 0.0001 and LieOff.doing(r2.go, 0.96) == "in", "lit: in it comes")
	LieOff.dawn(f)
	ok(r2.go.has("in") == (0.95 + float(_away("gozzo", course).takes) / day > 1.0), "and is still on that way at sunrise, if it was")
	f.services = []
	Lighthouse.look(f, 0.0, true)
	Routes.list = []
	# ---- boats that were sent off
	var L3 := _away("tartana", course)
	var rs := SeaSpeed.seconds("tartana", SeaLanes.length(L3.way))
	L3["reach"] = rs
	L3["go"] = rs + 60.0
	var v := {"id": 1, "boat": "tartana", "secs": rs + 60.0 + float(L3.takes), "gone": 0.0, "a": course[-1], "b": course[0], "path": _turned(L3.way), "lies": L3}
	ok((Voyages.at(v, 0.0).at as Vector2).distance_to(course[-1]) < 0.01, "a founding boat starts where it always did")
	ok((Voyages.at(v, rs - 0.01).at as Vector2).distance_to(L3.at) < 0.5 and (Voyages.at(v, rs + 30.0).at as Vector2) == L3.at and Voyages.at(v, rs + 30.0).off == "lies", "lies off,")
	ok((Voyages.at(v, rs + 60.01).at as Vector2).distance_to(L3.at) < 0.5 and (Voyages.at(v, float(v.secs) - 0.01).at as Vector2).distance_to(course[0]) < 0.6, "and comes in from there")
	var before: Vector2 = Voyages.at(v, 0.0).at
	var jump := 0.0
	for i in int(v.secs * 10.0):
		var q: Vector2 = Voyages.at(v, i * 0.1).at
		jump = maxf(jump, q.distance_to(before))
		before = q
	ok(jump < SeaSpeed.pace("tartana") * 0.16, "it never jumps (at most %.2f m in a tenth of a second)" % jump)
	var leg := SeaSpeed.seconds("gozzo", SeaLanes.length(course))
	var L4 := _away("gozzo", course)
	L4["reach"] = leg + float(SeaSpeed.cfg.explore.turn) + leg * 0.9
	L4["go"] = float(L4.reach) + 40.0
	var t := {"id": 2, "isle": "x", "from": 0, "boat": "gozzo", "secs": leg, "gone": 0.0, "a": course[0], "b": course[-1], "path": course, "lies": L4}
	ok(absf(Chart.whole(t) - float(L4.go) - float(L4.takes)) < 0.001, "an explorer is home when it has come in")
	before = Chart.at(t, 0.0).at
	jump = 0.0
	for i in int(Chart.whole(t) * 10.0):
		var q: Vector2 = Chart.at(t, i * 0.1).at
		jump = maxf(jump, q.distance_to(before))
		before = q
	ok(jump < SeaSpeed.pace("gozzo") * 0.16 and before.distance_to(course[0]) < 0.6, "it never jumps either (%.2f m), and ends at its berth" % jump)
	# ---- the trading ship comes by day: it never has to wait
	TradePost.ready()
	ok(float(TradePost.cfg.ship.sail.in_to) < minf(float(_json("coin").day.night_from), float(_json("real_carry").day.night_from)), "the trading ship ties up before dusk")
	print("lie_off_test: %d checks, %d failed" % [checks, fails])
	quit(1 if fails else 0)


## A route's boat, over many days, near and far.
func _routes_days(f) -> void:
	var day := float(Coin.cfg.rent.every_seconds)
	var dusk := float(Coin.cfg.day.night_from)
	seed(7)
	var waited := 0
	for boat in ["gozzo", "tartana", "leudo"]:
		for metres in [300.0, 900.0, 1500.0, 2100.0, 2600.0, 3000.0, 4000.0]:
			var r := {"id": 1, "boat": boat, "from": 0, "to": 1, "sails": true, "course": PackedVector2Array([Vector2(0, 0), Vector2(8, 0), Vector2(metres, 0)])}
			Routes.list = [r]
			var plain := SeaSpeed.route_day(boat, metres, day)
			for d in 6:
				var first := LieOff.ready_from(r.get("go", {}))
				var was: Dictionary = r.get("go", {})
				r["go"] = SeaSpeed.route_day(boat, metres, day, 0.0, first)
				r.go["late"] = 0.0
				if was.has("in"):
					r.go["in"] = was["in"]
				ok(int(r.go.get("every", 1)) == int(plain.get("every", 1)), "%s over %d m sails as often as before" % [boat, metres])
				ok(float(r.go.out_from) >= first and float(r.go.out_to) > float(r.go.out_from) and float(r.go.back_from) >= float(r.go.out_to) and float(r.go.back_to) <= 1.0, "its day still holds together (%s, %d m, day %d: %s)" % [boat, metres, d, str(r.go)])
				if float(r.go.back_to) > dusk:
					r.go["lies"] = _away(boat, r.course)        # (plan_route asks the ground for its place: there is none here)
					waited += 1
					ok(LieOff.doing(r.go, 0.2) == ("in" if r.go.has("in") and 0.2 < float(r.go["in"]["in"][1]) else "") and LieOff.doing(r.go, 0.999) == "off" and LieOff.lies(r.go, 0.999), "it lies off at the end of the day")
					ok(LieOff.home_at(r.go, 0.9) > 1.0, "and is home tomorrow")
				LieOff.dawn(f)
				if float(r.go.back_to) > dusk:
					ok(not r.go.has("lies") and float(r.go["in"]["in"][0]) == 0.0 and LieOff.doing(r.go, 0.0) == "in" and LieOff.ready_from(r.go) < 0.35, "at dawn it comes in (%s: %d m, ready at %.2f, %s)" % [boat, metres, LieOff.ready_from(r.go), str(r.go.get("in", {}).get("in"))])
	ok(waited > 6, "(%d nights at anchor were looked at)" % waited)


func _json(n: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string("res://data/%s.json" % n))


## LieOff.opens with a second reason beside the first.
func _both(f, when: float, other: Callable) -> float:
	var t := when
	for again in 8:
		var was := t
		t = maxf(LieOff.dark(f, 0, t), other.call(t))
		if t == was:
			break
	return t


func _away(boat: String, course: PackedVector2Array) -> Dictionary:
	return LieOff._look(course, boat, [], [], func(_p): return true, func(_p): return 20.0, 3.0)


func _turned(w: PackedVector2Array) -> PackedVector2Array:
	var o := w.duplicate()
	o.reverse()
	return o
