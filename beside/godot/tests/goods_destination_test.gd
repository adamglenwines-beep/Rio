extends SceneTree
## K3 (26 Dec 2026): do the arrows tell the truth? The arrows of the foods come from LiveFish.flows. Here a town plays days by the carriers' rules, the
## place its goods are to be taken to is changed on the way ("Deliver to"), and what the arrows said is compared with every load really sent afterwards:
## chosen anew by day with loads under way, two makers to two places, the place pulled down, no way there, a market that takes no more, goods off a boat route.
##   godot --headless --path . -s tests/goods_destination_test.gd

var checks := 0
var fails := 0


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("FAIL: ", what)


## Two fishing houses and a lemon grower, two store houses, two stalls that sell both goods, twelve families.
func plan() -> Dictionary:
	var shoppers := []
	for i in 12:
		var st := "stall:3" if i % 2 == 0 else "stall:4"
		shoppers.append({"fam": "h%d/0" % i, "stall": st, "eff": 60.0 + 5.0 * i, "first": true, "options": [{"stall": st, "eff": 60.0 + 5.0 * i, "good": "fish"}, {"stall": st, "eff": 60.0 + 5.0 * i, "good": "lemons"}]})
	return {
		"landings": [
			{"house": "f1", "at": Vector2(0, 0), "n": 8, "own": [], "to": "store:1", "eff": 120.0, "hour": 9.0},
			{"house": "f2", "at": Vector2(5, 0), "n": 6, "own": [], "to": "store:1", "eff": 140.0, "hour": 10.0},
			{"house": "g1#lemons", "at": Vector2(9, 0), "n": 6, "own": [], "to": "store:1", "eff": 90.0, "hour": 8.0, "good": "lemons", "park": "house"}],
		"links": [
			{"from": "store:1", "to": "stall:3", "eff": 100.0, "cart": false, "goods": ["fish"]}, {"from": "store:1", "to": "stall:4", "eff": 130.0, "cart": false, "goods": ["fish"]},
			{"from": "store:1", "to": "stall:3", "eff": 100.0, "cart": false, "goods": ["lemons"]}, {"from": "store:1", "to": "stall:4", "eff": 130.0, "cart": false, "goods": ["lemons"]},
			{"from": "store:2", "to": "stall:3", "eff": 80.0, "cart": false, "goods": ["fish"]}, {"from": "store:2", "to": "stall:3", "eff": 80.0, "cart": false, "goods": ["lemons"]}],
		"shoppers": shoppers,
		"carriers": {"mule": 0, "cart": 0, "porter": 3},
		"places": ["store:1", "store:2", "stall:3", "stall:4"],
		"fallback": {"store:2": "store:1"},
	}


func arrows(tid := 0) -> Dictionary:
	LiveFish.look_ahead(1e6)
	return arrows_now(tid)


func arrows_now(tid := 0) -> Dictionary:
	var out := {}
	for f in LiveFish.flows(tid):
		out["%s>%s|%s" % [f.from, f.to, f.good]] = int(f.now)
	return out


## Plays on to `hour`, half a minute at a time, and writes down every load that set out: {"from>to|good": crates}.
func play(T: Dictionary, hour: float, seen: Dictionary) -> void:
	var h := float(T.hour)
	while h < hour - 0.0001:
		h = minf(hour, h + 0.01)
		LiveFish.advance(T, h)
		for ld in T.loads:
			if str(ld.who) == "shopper" or ld.has("_seen"):
				continue
			ld["_seen"] = true
			for b in ld.items:
				var k := "%s>%s|%s" % [str(ld.from), str(ld.to), LiveFish.food_of(b)]
				seen[k] = int(seen.get(k, 0)) + int(b[0])


func whole_day(T: Dictionary, P: Dictionary) -> Dictionary:
	var seen := {}
	LiveFish.new_day(T, int(T.day) + 1, P)
	play(T, float(Coin.cfg.day.dawn_hour) + 24.0, seen)
	return seen


## Plays on until a load is on its way from f1 to `to` (or, gone: until none is).
func until_way(T: Dictionary, to: String, seen: Dictionary, gone := false) -> void:
	var on_it := func() -> bool: return T.loads.any(func(l): return str(l.from) == "land:f1" and str(l.to) == to and str(l.who) != "shopper")
	while float(T.hour) < 26.0 and on_it.call() == gone:
		play(T, float(T.hour) + 0.02, seen)


func same(a: Dictionary, b: Dictionary) -> bool:
	return a.size() == b.size() and a.keys().all(func(k): return b.has(k))


func town(P: Dictionary) -> Dictionary:
	LiveFish.reset()
	var T := LiveFish.blank(0)
	LiveFish.towns[0] = T
	whole_day(T, P)
	whole_day(T, P)
	LiveFish.new_day(T, int(T.day) + 1, P)
	return T


func counted(T: Dictionary, when: String) -> void:
	var b := LiveFish.balance(T)
	ok(bool(b.ok), "%s: every crate counted (%s)" % [when, str(b)])


func _init() -> void:
	LiveFish.ready()
	RealCarry.ready()
	NewTime.ready()
	Trades.ready()
	Coin.ready()
	RealCarry.apply()
	NewTime.on = true
	ok(RealCarry.on and NewTime.on and LiveFish.on(), "real carrying, new time and live goods are on, as in the game")
	ok(NewTime.all_live(), "every food is carried live")
	var away := "land:f1>store:%d|fish"

	# 1. chosen anew at noon, with a load under way
	var P := plan()
	var T := town(P)
	var seen := {}
	until_way(T, "store:1", seen)
	ok(arrows().has(away % 1) and not arrows().has(away % 2), "before: the arrow goes to the first store house: %s" % str(arrows().keys()))
	ok(int(arrows()[away % 1]) > 0, "and goods are on it just now")
	var P2 := plan()
	P2.landings[0].to = "store:2"
	P2.landings[0].eff = 60.0
	LiveFish.set_plan(T, P2)
	var quick := arrows_now()                                  # (at once, before the day ahead is worked out)
	ok(quick.has(away % 2) and int(quick[away % 2]) == 0, "changed: the new arrow is there at once, idle as yet: %s" % str(quick))
	ok(int(quick.get(away % 1, 0)) > 0, "and the old one stays while the load that had set out is on it")
	var full := arrows()
	ok(full.has("store:2>stall:3|fish"), "the way on from the new store house has its arrow too: %s" % str(full.keys()))
	seen = {}
	for ld in T.loads:
		ld["_seen"] = true
	var under := 0
	for ld in T.loads:
		if str(ld.from) == "land:f1":
			under += int(ld.n)
			ok(str(ld.to) == "store:1", "the load under way goes on to where it set out for")
	var had1 := LiveFish.held_food(T, "store:1", "fish") + LiveFish.held_food(T, "stall:3", "fish")
	until_way(T, "store:1", seen, true)
	for k in 30:                                               # (and until a load for the new place has set out)
		if not seen.has(away % 2):
			play(T, float(T.hour) + 0.1, seen)
	ok(seen.has(away % 2) and not seen.has(away % 1), "every load after that goes to the new place: %s" % str(seen))
	ok(under > 0 and had1 >= 0 and not arrows().has(away % 1), "once the last load is there the old arrow is gone: %s" % str(arrows().keys()))
	play(T, float(Coin.cfg.day.dawn_hour) + 24.0, seen)
	for d in 3:                                                # the next days: what the arrows say at dawn is what goes on that day and the next
		LiveFish.new_day(T, int(T.day) + 1, P2)
		var said := arrows()
		var went := {}
		play(T, float(Coin.cfg.day.dawn_hour) + 24.0, went)
		LiveFish.new_day(T, int(T.day) + 1, P2)
		play(T, float(Coin.cfg.day.dawn_hour) + 24.0, went)
		ok(same(said, went), "days %d after: the arrows %s, the loads %s" % [d + 1, str(said.keys()), str(went.keys())])
	counted(T, "after the change")

	# 2. two destinations: f1 to the second store house, f2 to the first, the lemons straight to a stall
	P = plan()
	P.landings[0].to = "store:2"
	P.landings[2].to = "stall:4"
	T = town(P)
	var a := arrows()
	ok(a.has(away % 2) and a.has("land:f2>store:1|fish") and a.has("land:g1#lemons>stall:4|lemons") and not a.has("land:f2>store:2|fish"), "each maker its own arrow: %s" % str(a.keys()))
	var w := {}
	play(T, float(Coin.cfg.day.dawn_hour) + 24.0, w)
	w.merge(whole_day(T, P))
	ok(same(a, w), "two destinations: arrows %s, loads %s" % [str(a.keys()), str(w.keys())])

	# 3. the destination is pulled down while a load is on its way to it
	P = plan()
	P.landings[0].to = "store:2"
	P.landings[0].eff = 300.0
	T = town(P)
	until_way(T, "store:2", {})
	ok(T.loads.any(func(l): return str(l.to) == "store:2"), "a load is on its way to the second store house")
	var P3 := plan()                                            # (what live_plan makes of it: the choice names a spot where nothing stands, so the nearest)
	P3.places.erase("store:2")
	P3.links = P3.links.filter(func(l): return str(l.from) != "store:2")
	LiveFish.set_plan(T, P3)
	ok(arrows().has(away % 1), "pulled down: the arrow goes to the store house that is left")
	seen = {}
	for ld in T.loads:
		ld["_seen"] = true
	until_way(T, "store:2", seen, true)
	play(T, float(T.hour) + 6.0, seen)
	ok(not arrows().keys().any(func(k): return "store:2" in str(k)) and not seen.keys().any(func(k): return "store:2" in str(k)), "and nothing goes to the old place, nor an arrow: %s" % str(arrows().keys()))
	counted(T, "pulled down with a load on its way")

	# 4. no way to walk there
	P = plan()
	P.landings[0].eff = INF
	T = town(P)
	play(T, 12.0, {})
	ok(not arrows().keys().any(func(k): return str(k).begins_with("land:f1")), "no way: no arrow: %s" % str(arrows().keys()))
	ok(T.stuck.has("land:f1") and LiveFish.held(T, "land:f1") >= 8, "the catch lies where it landed, and says why: %s" % str(T.stuck))

	# 5. a market that is to sell only so many: no more is taken to it, and at nothing at all its arrow goes
	P = plan()
	P["caps"] = {"stall:4|fish": {"market": "", "good": "fish", "most": 2}}
	T = town(P)
	w = whole_day(T, P)
	ok(int(w.get("store:1>stall:4|fish", 0)) <= 2, "no more than the market may sell in a day (%s)" % str(w))
	P["caps"]["stall:4|fish"].most = 0
	LiveFish.new_day(T, int(T.day) + 1, P)
	ok(not arrows().has("store:1>stall:4|fish") and arrows().has("store:1>stall:3|fish"), "nothing may be sold there: no arrow there: %s" % str(arrows().keys()))
	ok(not whole_day(T, P).has("store:1>stall:4|fish"), "and no load")

	# 6. a boat route landed lemons: the town's porters take them on
	P = plan()
	P.landings.append({"house": "boat:0>store:2#lemons", "at": Vector2(20, 0), "n": 9, "own": [], "to": "store:2", "eff": 70.0, "hour": 5.5, "good": "lemons", "park": "quay", "crew": "porters"})
	T = town(P)
	ok(arrows().has("land:boat:0>store:2#lemons>store:2|lemons"), "goods off a boat have their arrow from the quay: %s" % str(arrows().keys()))
	seen = {}
	play(T, 20.0, seen)
	ok(int(seen.get("land:boat:0>store:2#lemons>store:2|lemons", 0)) == 9, "all nine are carried to the store house: %s" % str(seen))
	ok(T.busy.keys().any(func(k): return str(k).begins_with("porter:")) and not T.busy.keys().any(func(k): return "boat:" in str(k)), "by the town's porters")
	counted(T, "goods off a boat")

	# 7. looking ahead changes nothing in the town itself
	P = plan()
	T = town(P)
	play(T, 9.5, {})
	var before := var_to_str([T.places, T.loads, T.busy, T.larder, T.count])
	var no := LiveFish.plans
	LiveFish._ahead = {}
	arrows()
	ok(var_to_str([T.places, T.loads, T.busy, T.larder, T.count]) == before and LiveFish.plans == no, "looking ahead leaves the town as it was")
	LiveFish.reset()
	print("goods_destination_test: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)
