extends SceneTree
## IDLE1: who carries and why somebody stands still (scripts/carriers_now.gd), "carriers busy" only when all are out (carry_now.gd _who_may), and what a route has brought (routes.gd brought / lately).
##   godot --headless --path . -s tests/carriers_now_test.gd

var checks := 0
var fails := 0


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("FAIL: ", what)


func town(porters: int, mules: int, carts := 0, kept := []) -> Dictionary:
	var T := LiveFish.blank(0)
	T.hour = 10.0
	T["plan"] = {"carriers": {"porter": porters, "mule": mules, "cart": carts}, "kept": kept, "links": []}
	T["busy"] = {}
	T["loads"] = []
	return T


func wait(good: String, n: int, why: String, groups: Array, at := "store:1") -> Dictionary:
	return {"at": at, "good": good, "n": n, "why": why, "groups": groups, "tos": [], "since": 9.0}


func group(kind: String, ids: Array, room := 2) -> WhoCarries.Crew:
	var g := WhoCarries.Crew.new()
	g.kind = kind
	g.ids = ids
	g.room = room
	return g


## {why: how many stand for it}
func said(A: Array) -> Dictionary:
	var out := {}
	for c in A:
		var k := "out" if c.out else str(c.why)
		out[k] = int(out.get(k, 0)) + 1
	return out


func _init() -> void:
	RealCarry.ready()
	NewTime.on = true
	RealCarry.on = true
	RealCarry.apply()
	Carrying.ready()
	Records.ready()
	Trades.ready()
	LiveFish.ready()
	Routes.ready()
	CarriersNow.ready()
	# 1. everybody has one row, those kept for a building too
	var T := town(3, 2, 1, [["mule", "store:4", 2], ["mule", "land:h1", 1]])
	var A := CarriersNow.roster(T)
	ok(A.size() == 9, "3 porters, 5 mules, 1 cart: %d" % A.size())
	var ids := {}
	for c in A:
		ids[c.id] = true
	ok(ids.size() == A.size(), "each has a name of his own: %s" % str(ids.keys()))
	ok(A.filter(func(c): return c.of == "store:4").size() == 2 and ids.has("m1:h1"), "kept ones say for whom")
	# 2. out, and standing with nothing to do
	T.busy = {"porter:0": 11.0, "m1:h1#oil": 10.5, "porter:1": 9.0}
	T.loads = [{"carrier": "porter:0", "who": "porter", "good": "stone", "n": 2, "arrive": 10.5, "to": "store:1", "from": "in:x"}]
	A = CarriersNow.all(T, [])
	var S := said(A)
	ok(S == {"out": 2, "nothing": 5, "kept": 2} or S.get("out") == 2 and S.get("nothing") == 5 and S.get("kept") == 2, "who is out, who has nothing to fetch, who is kept: %s" % str(S))
	ok(A.filter(func(c): return c.id == "porter:0")[0].ld.good == "stone", "his load")
	# 3. a full load: a heap keeps only so many waiting as could carry it
	var room := CarriersNow.room("porter", "stone")
	T = town(6, 1)
	var g := [group("person", ["porter:0", "porter:1", "porter:2", "porter:3", "porter:4", "porter:5"], room)]
	S = said(CarriersNow.all(T, [wait("stone", room + 1, "load", g)]))
	ok(S.get("load") == 2 and S.get("nothing") == 5, "%d crates keep two porters waiting, the others have nothing to fetch: %s" % [room + 1, S])
	# 4. no way, no room, night
	S = said(CarriersNow.all(T, [wait("stone", 9, "no_way", g)]))
	ok(S.get("no_way") == 6 and S.get("nothing") == 1, "no way there: said of those who might go: %s" % str(S))
	S = said(CarriersNow.all(T, [wait("stone", 4, "full", g)]))
	ok(int(S.get("full", 0)) >= 1 or S.get("full") == 6, "no room: %s" % str(S))
	T.hour = 22.0
	S = said(CarriersNow.all(T, [wait("stone", 9, "load", g)]))
	ok(S == {"night": 7}, "at night it is the night: %s" % str(S))
	# 5. why nobody comes: busy only when all are out
	T = town(1, 2, 0, [["mule", "stall:7", 2]])
	g = [group("mule", ["mule:town:0", "mule:town:1"])]
	T.busy = {"porter:0": 12.0, "mule:town:0": 12.0, "mule:town:1": 12.0}
	ok(CarryNow._who_may(T, g, 10.0) == "kept", "3 of 5 are out, 2 mules are kept for a building: %s" % CarryNow._who_may(T, g, 10.0))
	T.busy["mule:stall:7:0"] = 12.0
	T.busy["mule:stall:7:1"] = 12.0
	ok(CarryNow._who_may(T, g, 10.0) == "busy", "all are out: %s" % CarryNow._who_may(T, g, 10.0))
	T = town(2, 1)
	T.busy = {"mule:town:0": 12.0}
	ok(CarryNow._who_may(T, [group("mule", ["mule:town:0"])], 10.0) == "beasts", "porters are free, but only a mule may take it: %s" % CarryNow._who_may(T, [group("mule", ["mule:town:0"])], 10.0))
	T = town(1, 0, 1)
	T.busy = {"porter:0": 12.0}
	ok(CarryNow._who_may(T, [group("person", ["porter:0"])], 10.0) == "steps", "a cart is free, and steps are in its way: %s" % CarryNow._who_may(T, [group("person", ["porter:0"])], 10.0))
	T = town(1, 1, 0, [["mule", "land:h1", 1]])
	T.busy = {"m1:h1": 12.0}
	ok(CarryNow._who_may(T, [group("mule", ["m1:h1"])], 10.0) == "theirs", "the building has mules of its own: %s" % CarryNow._who_may(T, [group("mule", ["m1:h1"])], 10.0))
	# 6. every reason has its words and its mark
	for w in ["load", "own", "full", "rest", "no_way", "night", "nothing", "kept", "barred", "steps", "beasts", "hour", "stuck", "paused", "loads", "workers"]:
		var R = CarriersNow.cfg.reasons.get(w)
		ok(R != null and str(R.get("words", "")) != "" and str(R.get("mark", "")) != "", "words and mark for " + w)
		ok(R == null or str(R.words).split(" ").size() <= 5, "five words at most for " + w)
	for w in CarryNow.NOBODY:
		ok(str(RealCarry.cfg.waits.words.get(w, "")).contains("%d"), "the map's words for " + w)
	# 7. what a route has brought in the last four weeks (a sunrise is a week)
	var r := {"id": 1}
	Records.today = 10
	ok(Routes.lately(r) == [0, 0], "nothing yet")
	Routes.brought(r, 24)
	Routes.brought(r, 0)
	Records.today = 11
	Routes.brought(r, 6)
	ok(Routes.lately(r) == [3, 30], "three trips, one of them empty: %s" % str(Routes.lately(r)))
	Records.today = 13
	ok(Routes.lately(r) == [3, 30], "four weeks: %s" % str(Routes.lately(r)))
	Records.today = 14
	ok(Routes.lately(r) == [1, 6], "the first week drops out: %s" % str(Routes.lately(r)))
	Routes.brought(r, 1)
	ok((r.log as Array).size() <= 4, "no more is kept than is shown")
	var back = JSON.parse_string(JSON.stringify(r))
	ok(Routes.lately(back) == [2, 7], "the same after saving and loading: %s" % str(Routes.lately(back)))
	print("carriers_now_test: %d checks, %d failed" % [checks, fails])
	quit(1 if fails else 0)
