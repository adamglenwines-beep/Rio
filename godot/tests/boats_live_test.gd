extends SceneTree
## O11 step 7: boats and roads (scripts/boats_live.gd): what a boat takes lies on the quay first, what it lands lies there until it is fetched. Two towns play 40 days with routes both ways, a route by
## land, the trading ship, a founding boat; routes are given up with a load at sea, quays move and go, a save is made with boats under way. No crate and no coin is lost, doubled or paid twice.
##   godot --headless --path . -s tests/boats_live_test.gd

var checks := 0
var fails := 0


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("FAIL: ", what)


class SomePlots:
	var houses := []


## As much of the game as the boats ask for.
class Field:
	var services := []
	var plots := SomePlots.new()
	var trade_by := {}
	var water := "open"
	var porters := 5
	var sailed := 0
	var quay := {0: Vector2(100, 40), 1: Vector2(500, 40)}
	var docks := {0: 1, 1: 0}
	var note := ""
	var game_ui = null
	var made := {}                                             # town -> {good: made a day}
	func boat_book(t: int) -> Dictionary: return Towns.book(t)
	func haul_spot(t: int) -> Vector2: return quay[t]
	func docks_by_town() -> Dictionary: return docks
	func town_calm(_t: int) -> String: return water
	func founding_sails(_v: Dictionary) -> void: sailed += 1
	func town_has_carts(_t: int) -> bool: return false
	func _cart_way(_a: Vector2, _b: Vector2) -> bool: return false
	func has_trade_post(t: int) -> bool: return t == 0
	func town_sites() -> Dictionary: return {}
	func house_id(h: Dictionary) -> String: return h.id
	func route_end(t: int, _s := "") -> Vector2: return quay[t]
	func land_way_between(a: int, b: int, _c := "", _d := "") -> Dictionary: return {"effort": (quay[a] as Vector2).distance_to(quay[b]) * 3.0, "cart": INF}
	func live_spot(k: String, T: Dictionary):
		return services[int(k.get_slice(":", 1))].at if k.begins_with("store:") else (T.plan.heap_at if k == "heap" else BoatsLive._spot(k))
	func _route_landed_at_once(r: Dictionary) -> void:
		Routes.land(r, Towns.books)
	func plans_ahead() -> bool:
		return false
	func live_plan(t: int) -> Dictionary:
		var T: Dictionary = LiveFish.towns[t]
		var P := {"landings": [], "links": [], "shoppers": [], "carriers": {"mule": 1 if porters > 0 else 0, "cart": 0, "porter": porters}, "places": [], "fallback": {}, "buys": {}}
		var at_key := {}
		var stores := []
		for i in services.size():
			if int(services[i].town) == t:
				var k := "%s:%d" % ["store" if services[i].kind == "store" else "stall", i]
				P.places.append(k)
				at_key[k] = services[i].at
				if services[i].kind == "store":
					stores.append([k, services[i].at])
		for h in plots.houses:
			if int(h.town) == t:
				for g in ["fish"]:
					for i in services.size():
						if services[i].kind == "fish_stall" and int(services[i].town) == t:
							P.shoppers.append({"fam": h.id + "/0", "stall": "stall:%d" % i, "eff": 60.0, "first": true, "options": [{"stall": "stall:%d" % i, "eff": 60.0, "good": "fish"}]})
		var way := func(a, b): return (a as Vector2).distance_to(b)
		StockLive.plan(T, trade_by[t], P, Towns.book(t).stock, {}, at_key, stores, [], quay[t], quay[t] + Vector2(0, 80), way, func(_h, _g): return "", func(n): return n)
		BoatsLive.plan(self, t, trade_by[t], P, stores, way)
		return P


var f := Field.new()
var made := {}                                                 # good -> crates that came into the world
var eaten := 0


func setup() -> void:
	f = Field.new()
	made = {}
	f.services = [{"kind": "store", "town": 0, "at": Vector2(20, 0)}, {"kind": "store", "town": 0, "at": Vector2(60, 20)}, {"kind": "store", "town": 1, "at": Vector2(540, 10)},
		{"kind": "fish_stall", "town": 1, "at": Vector2(520, 60)}, {"kind": "wine_stall", "town": 1, "at": Vector2(560, 60)}]
	for i in 8:
		f.plots.houses.append({"id": "h%d" % i, "town": 1, "m": Vector2(530 + i, 90), "families": 1})
	f.trade_by = {0: {"goods": {"wine": {"left": 6}, "fish": {"left": 9}}, "stalls": []},
		1: {"goods": {}, "stalls": [{"service": 1, "good": "fish", "staffed": true, "seller": "h1"}, {"service": 2, "good": "wine", "staffed": true, "seller": "h2"}]}}
	Towns.reset_books()
	Towns.books = {0: {"id": 0, "name": "A", "founded": true, "purse": 500, "stock": {}, "at": Vector2(0, 0)}, 1: {"id": 1, "name": "B", "founded": true, "purse": 100, "stock": {}, "at": Vector2(500, 0)}}
	Routes.reset()
	Voyages.reset()
	LiveFish.reset()
	Records.today = 0
	for t in [0, 1]:
		LiveFish.towns[t] = LiveFish.blank(0)
		LiveFish.set_plan(LiveFish.towns[t], f.live_plan(t))


func give(t: int, good: String, n: int) -> void:
	made[good] = int(made.get(good, 0)) + n
	if StockLive.has(good):
		Stock.put(Towns.book(t), good, n, "test")
	else:
		var T: Dictionary = LiveFish.towns[t]
		LiveFish._put(T, "store:1", [[n, int(T.day), good]])
		T.count.start = int(T.count.start) + n


func hours(t: int, h: float) -> void:
	var T: Dictionary = LiveFish.towns[t]
	var b := Towns.book(t)
	BoatsLive.before(f, t, T, b)
	StockLive.settle(T, b)
	LiveFish.advance(T, h)
	StockLive.follow(T, b)
	BoatsLive.after(f, t, T, b)
	var lies := StockLive.in_stores(T)
	ok(StockLive.goods().all(func(g): return int(lies.get(g, 0)) == int(b.stock.get(g, 0))) and LiveFish.balance(T).ok, "day %d, %.1f h, town %d: the number is what lies in the store houses, and every crate is somewhere (%s)" % [int(T.day), h, t, LiveFish.balance(T)])


## Everything of a good that is anywhere.
func all_of(good: String) -> int:
	var n := 0
	for t in LiveFish.towns:
		var T: Dictionary = LiveFish.towns[t]
		n += int(LiveFish.there(T).get(good, 0))
		for ld in T.loads:
			if str(ld.who) == "shopper":
				for b in ld.items:
					n += int(b[0]) if LiveFish.food_of(b) == good else 0
		if not StockLive._ready_for(T):
			n += int(Towns.book(t).stock.get(good, 0))
	for r in Routes.list:
		n += int(r.get("aboard", 0)) if str(r.good) == good else 0
	for v in Voyages.list:
		n += int(v.cargo.get(good, 0)) if not v.has("loading") else 0
	return n


func dawn(day: int, opts := {}) -> void:
	for t in [0, 1]:
		hours(t, 31.0)
		var T: Dictionary = LiveFish.towns[t]
		if t == 0:
			var post := TradePost.of(Towns.book(0))
			post.days = 0 if post.has("called") else mini(int(post.days) + 1, 1)
			post.erase("called")
		BoatsLive.dawn(T)
		LiveFish.new_day(T, day, f.live_plan(t))
		hours(t, 7.0)
	for r in Routes.list:
		BoatsLive.ashore(f, r)
	for r in Routes.done_once():                               # TRADE2: as Field.routes_day and end_route
		BoatsLive.turn_back(f, r)
		Routes.remove(int(r.id), Towns.books)
	var o := {"by_sea": true, "live": {0: true, 1: true}, "docks": f.docks}
	o.merge(opts, true)
	for t in [0, 1]:
		Routes.used(Towns.book(t))
	Routes.day(Towns.books, {0: {}, 1: {}}, {}, o)
	for r in Routes.list:
		r["go"] = {"out_from": 0.1, "ashore": 0.3, "late": 0.01 * int(r.id)}
	BoatsLive.today(f)


func day_on(to := 31.0, from := 7.0) -> void:
	var h := from
	while h < to:
		h = minf(to, h + 0.5)
		for r in Routes.list:
			if int(r.get("aboard", 0)) > 0 and h >= Coin.hour(float(r.go.ashore)):
				BoatsLive.ashore(f, r)
		for t in [0, 1]:
			hours(t, h)


func _init() -> void:
	for C in [Trades, Records, NewTime, RealCarry, LiveFish, Carrying, Origins, Routes, TradePost, Voyages, Outposts, SeaSpeed, Haul, Calm]:
		C.ready()
	NewTime.on = true
	RealCarry.on = true
	RealCarry.apply()
	Routes.berths = {}
	_one_boat()
	_forty_days()
	_hungry()
	_voyage()
	_fleet()
	_dockhouse()
	_twice()
	_share()
	_would_rot()
	_over_the_limit()
	_sent_once()
	print("boats_live_test: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)


## One boat of stone, step by step.
func _one_boat() -> void:
	setup()
	give(0, "stone", 100)
	Routes.add(0, 1, "stone", "tartana", f.docks)
	Towns.book(0).stone_from = {"grey": 100}
	var full := RealCarry.hold_for(int(Routes.cfg.boats.tartana.hold), "stone")
	var r: Dictionary = Routes.list[0]
	dawn(1)
	var key := "quay:100,40#r%d" % int(r.id)
	day_on(7.5)
	var A: Dictionary = LiveFish.towns[0]
	var lay := LiveFish.held(A, key)
	ok(int(r.get("aboard", 0)) == 0 and A.loads.size() + lay > 0, "in the morning carriers bring stone to the quay; nothing is aboard before the boat casts off (%d lie there, %d under way, %s)" % [lay, A.loads.size(), r])
	day_on(9.0, 7.5)
	ok(not r.has("loading") and int(r.aboard) > 0 and int(r.aboard) <= full, "it casts off at its hour with what lies there: %d" % int(r.aboard))
	var first := int(r.aboard)
	day_on(12.0, 9.0)
	ok(LiveFish.held(LiveFish.towns[1], "quay:500,40") + LiveFish.towns[1].loads.reduce(func(n, l): return n + int(l.n), 0) + int(Towns.book(1).stock.get("stone", 0)) == first, "the other town has them on its quay, on the road, or in its store house")
	ok(int(Towns.book(0).stock.stone) == 100 - first - LiveFish.held(A, key), "what is on the quay is no longer in the stock")
	ok(int(StockLive.outside(A).get("stone", 0)) == LiveFish.held(A, key) + StockLive._coming(A, key, "stone"), "but the town's limits count it")
	day_on(31.0, 12.0)
	ok(int(Towns.book(1).stock.get("stone", 0)) == first and int((Towns.book(1).get("stone_from", {}) as Dictionary).get("grey", 0)) == first, "by the evening all of it is in the store house, and it is still that quarry's (%s)" % str(Towns.book(1).get("stone_from")))
	ok(LiveFish.held(A, key) == full, "the next load lies on the quay the evening before: %d" % LiveFish.held(A, key))
	dawn(2)
	day_on(9.0)
	ok(int(r.aboard) == full and int(r.short) == 0, "and the boat leaves full: %d" % int(r.aboard))
	ok(int(Towns.book(0).stock.get("stone", 0)) >= 6, "the town keeps what routes.json says it keeps")
	# given up with a load at sea
	BoatsLive.turn_back(f, r)
	Routes.remove(int(r.id), Towns.books)
	day_on(31.0, 9.0)
	ok(int(Towns.book(0).stock.stone) == 100 - first and all_of("stone") == 100, "a route given up: what was at sea and on the quay is carried home: %d" % int(Towns.book(0).stock.stone))
	# a town whose beach is all it has
	Play.homes = {"h0": 8}
	Play.home_town = {"h0": 1}
	f.docks = {0: 1}
	Routes.add(0, 1, "stone", "gozzo", f.docks)
	for d in 3:
		dawn(3 + d)
		day_on()
	ok(int(Routes.list[0].last) == int(Haul.cfg.beach_most), "to a beach go %d a day" % int(Routes.list[0].last))


func _forty_days() -> void:
	setup()
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	give(0, "stone", 60)
	give(0, "wood", 40)
	give(0, "clay", 10)
	Routes.add(0, 1, "stone", "gozzo", f.docks)
	Routes.add(0, 1, "wine", "gozzo", f.docks)
	Routes.add(0, 1, "fish", "gozzo", f.docks)
	Routes.add(1, 0, "wood", "gozzo", f.docks)
	Routes.list[1]["every"] = 2
	Routes.add(0, 1, "clay", "gozzo", f.docks, {"land": true, "land_effort": 900.0})
	var post := TradePost.of(Towns.book(0))
	post.export = {"stone": true, "wine": true}
	post.import = {"salt": 10}
	var coin0 := int(Towns.book(0).purse) + int(Towns.book(1).purse)
	var earned := 0
	var landed := 0
	var ships := 0
	for d in 40:
		dawn(1 + d)
		give(0, "wine", 6)
		give(0, "fish", 9)
		give(0, "stone", 3)
		give(1, "wood", 4)
		if d == 12:                                               # a route given up in the forenoon, with its load aboard
			day_on(9.5)
			var r: Dictionary = Routes.list[0]
			BoatsLive.turn_back(f, r)
			Routes.remove(int(r.id), Towns.books)
			day_on(31.0, 9.5)
		elif d == 15:
			Routes.add(0, 1, "stone", "tartana", f.docks)
			day_on()
		elif d == 20:                                             # the quay of A is taken away and there is another
			day_on(14.0)
			f.quay[0] = Vector2(140, 60)
			for t in [0, 1]:
				LiveFish.set_plan(LiveFish.towns[t], f.live_plan(t))
			day_on(31.0, 14.0)
			ok(not (LiveFish.towns[0].places as Dictionary).keys().any(func(k): return str(k).begins_with("quay:100,40")), "nothing is left on a quay that is no more")
		elif d == 25:                                             # B has no quay any more
			f.docks = {0: 1}
			day_on()
		elif d == 30:                                             # a save with boats at sea and loads on the road
			f.docks = {0: 1, 1: 0}
			day_on(9.0)
			LiveFish.from_save(str_to_var(var_to_str(LiveFish.to_save())))
			Routes.list = str_to_var(var_to_str(Routes.list))
			Towns.books = str_to_var(var_to_str(Towns.books))
			post = TradePost.of(Towns.book(0))
			day_on(31.0, 9.0)
		else:
			day_on()
		var last: Dictionary = post.last
		if post.has("called"):
			ships += 1
			earned += int(last.earned) - int(last.spent)
			for g in last.sold:
				made[g] = int(made.get(g, 0)) - int(last.sold[g])
			for g in last.bought:
				made[g] = int(made.get(g, 0)) + int(last.bought[g])
		for g in ["stone", "wood", "clay", "salt", "wine"]:
			ok(all_of(g) == int(made.get(g, 0)), "day %d: %s: %d in the world, %d are there" % [d, g, int(made.get(g, 0)), all_of(g)])
		ok(int(Towns.book(0).purse) + int(Towns.book(1).purse) == coin0 + earned, "day %d: every coin is accounted for" % d)
	ok(ships >= 18, "the trading ship called %d times and bought for coin: %d" % [ships, earned])
	ok(LiveFish.held(LiveFish.towns[1], "stall:4") > 20, "wine came to the other town's stall: %d" % LiveFish.held(LiveFish.towns[1], "stall:4"))
	ok(int(Towns.book(1).stock.get("clay", 0)) > 0, "clay came by land: %d" % int(Towns.book(1).stock.get("clay", 0)))
	ok(int(Towns.book(0).stock.get("salt", 0)) > 50, "the ship's salt was fetched from the quay: %d" % int(Towns.book(0).stock.get("salt", 0)))
	ok(int(Towns.book(1).stock.get("stone", 0)) > 20, "stone came to the other town: %d" % int(Towns.book(1).stock.get("stone", 0)))


## A town that lives on what boats bring, with no carrier: the families fetch their food from the quay.
func _hungry() -> void:
	setup()
	f.services.remove_at(3)                                     # and it has no fish stall
	f.trade_by[1].stalls = []
	LiveFish.set_plan(LiveFish.towns[1], f.live_plan(1))
	for d in 6:
		dawn(1 + d)
		day_on(10.0)
		BoatsLive.land(f, 1, "fish", 8, "route_in")
		day_on(12.0, 10.0)
		ok(LiveFish.held(LiveFish.towns[1], "quay:500,40") <= 16, "fish on the quay")
		day_on(31.0, 12.0)
	dawn(8)
	ok((LiveFish.towns[1].fed as Dictionary).size() == 8, "all eight families eat, off the quay: %d" % (LiveFish.towns[1].fed as Dictionary).size())


func _voyage() -> void:
	setup()
	give(0, "stone", 30)
	give(0, "wood", 12)
	dawn(1)
	day_on(8.0)
	var got := Voyages.sail(0, Towns.book(0), "tartana", {"stone": 8, "wood": 3, "coin": 50}, 0, 0, Vector2(100, 40), Vector2(900, 0), Vector2(900, 50))
	ok(str(got.why) == "", "a founding boat is ordered: " + str(got.why))
	var v: Dictionary = got.voyage
	BoatsLive.order(f, 0, v)
	ok(int(Towns.book(0).stock.stone) == 22 and int(Towns.book(0).purse) == 450, "it is paid at once, and its stone is put aside")
	Stock.take(Towns.book(0), "stone", 22, "test")              # (somebody builds with all the rest)
	Voyages.go(5.0)
	ok(float(v.gone) == 0.0, "it does not sail before it is loaded")
	var h := 8.0
	while v.has("loading") and h < 18.0:
		h += 0.5
		hours(0, h)
		Voyages.go(5.0)
	ok(not v.has("loading") and h > 8.5, "carriers have brought its load by %.1f h; then it sails" % h)
	ok(f.sailed == 1, "and the game says so once")
	Voyages.go(5.0)
	ok(float(v.gone) > 0.0 and int(Towns.book(0).stock.stone) == 0 and int(Towns.book(0).stock.wood) == 9, "no crate was paid twice")


## UI6: three boats that sail together: none before all have their load; one called off in the middle gives everything back once; saved and loaded in the middle nothing changes.
func _fleet() -> void:
	setup()
	give(0, "stone", 40)
	give(0, "wood", 20)
	dawn(1)
	day_on(8.0)
	Towns.book(0).boats = {"gozzo": 0, "tartana": 0}
	var S := Voyages.share_out({"tartana": 1, "gozzo": 2}, {"stone": 20, "coin": 60, "wood": 12, "food": 6}, 3)
	ok(S.left.values().all(func(n): return int(n) == 0) and S.parts.size() == 3, "three boats carry it all: %s" % [S])
	var fleet := []
	for p in S.parts:
		var r := Voyages.sail(0, Towns.book(0), p.boat, p.cargo, int(p.settlers), 9, Vector2(100, 40), Vector2(900, 0), Vector2(900, 50))
		ok(str(r.why) == "", "ordered: " + str(r.why))
		r.voyage["fleet"] = int(fleet[0].id) if not fleet.is_empty() else int(r.voyage.id)
		fleet.append(r.voyage)
	BoatsLive.order(f, 0, fleet)
	ok(int(Towns.book(0).stock.stone) == 20 and int(Towns.book(0).stock.wood) == 8, "their stone and timber are put aside once")
	ok(all_of("stone") == 40 and all_of("wood") == 20, "and are all there (%d, %d)" % [all_of("stone"), all_of("wood")])
	var h := 8.0
	var half := false
	while h < 9.0:
		h += 0.1
		hours(0, h)
		Voyages.go(1.0)
		half = half or (fleet.any(func(v): return not v.has("loading")) and fleet.any(func(v): return v.has("loading")))
		ok(all_of("stone") == 40 and all_of("wood") == 20, "%.1f h: nothing lost, nothing doubled (%d, %d)" % [h, all_of("stone"), all_of("wood")])
	# saved and loaded, as the file does it
	var kept := [str_to_var(var_to_str(Voyages.list)), str_to_var(var_to_str(LiveFish.towns)), str_to_var(var_to_str(Towns.books))]
	Voyages.list = kept[0]
	LiveFish.towns = kept[1]
	Towns.books = kept[2]
	hours(0, h + 0.1)
	ok(all_of("stone") == 40 and all_of("wood") == 20, "loaded in the middle: the same (%d, %d)" % [all_of("stone"), all_of("wood")])
	var v: Dictionary = Voyages.list[1]
	ok(Voyages.waits(v), "they wait")
	var purse := int(Towns.book(0).purse)
	var why := FoundFleet.call_off(f, v)
	ok(why == "" and Voyages.list.size() == 2 and int(Towns.book(0).boats[v.boat]) == 1 and int(Towns.book(0).purse) == purse + Voyages.coin_needed(v.cargo), "one is called off: its boat and coin are back " + why)
	ok(all_of("stone") == 40 and all_of("wood") == 20, "and its crates (%d, %d)" % [all_of("stone"), all_of("wood")])
	while Voyages.list.any(func(x): return x.has("loading")) and h < 18.0:
		h += 0.5
		hours(0, h)
		Voyages.go(1.0)
		ok(all_of("stone") == 40 and all_of("wood") == 20, "%.1f h: still all there (%d, %d)" % [h, all_of("stone"), all_of("wood")])
	ok(h < 18.0 and f.sailed == 1, "the other two are loaded by %.1f h and sail, once (%d)" % [h, f.sailed])
	print("  one ready before the others: ", half)
	hours(0, 30.0)
	dawn(2)
	hours(0, 20.0)
	ok(int(Towns.book(0).stock.stone) == 40 - Voyages.list.reduce(func(n, x): return n + int(x.cargo.get("stone", 0)), 0), "a day later the stone called off lies in the store houses again (%d)" % int(Towns.book(0).stock.stone))


## The dockhouse's own men: so many units a day as haul.json says its crane lifts, more in calm water, and nothing beside the carriers' rules.
func _dockhouse() -> void:
	var lifts := []
	for c in [[0, "open"], [1, "open"], [3, "open"], [5, "open"], [1, "calm"], [5, "half"]]:
		setup()
		f.porters = 0                                             # (nobody else carries in this town)
		f.docks = {0: c[0], 1: 0}
		f.water = c[1]
		LiveFish.set_plan(LiveFish.towns[0], f.live_plan(0))
		give(0, "wood", 200)
		Routes.add(0, 1, "wood", "leudo", f.docks)
		dawn(1)
		day_on()
		var r: Dictionary = Routes.list[0]
		var key: String = LiveFish.towns[0].plan.boats[0].key
		var one := int(r.last) + LiveFish.held(LiveFish.towns[0], key)
		dawn(2)
		day_on()
		ok(all_of("wood") == 200, "level %d: nothing lost" % c[0])
		lifts.append(one)
		ok(int(LiveFish.towns[0].plan.get("dock", {}).get("men", 0)) == [0, 1, 1, 2, 1, 2][lifts.size() - 1], "level %d in %s water: %s" % [c[0], c[1], LiveFish.towns[0].plan.get("dock", {})])
	ok(lifts[0] == 0 and lifts[1] >= 4 and lifts[1] <= 6 and lifts[2] >= 12 and lifts[2] <= 14 and lifts[3] >= 24 and lifts[3] <= 26, "a bare dock carries nothing by itself, a dockhouse of level 1, 3 and 5 about 4, 12 and 24 a day: %s" % [lifts])
	ok(lifts[4] >= 8 and lifts[4] <= 10, "in calm water twice as much: %s" % [lifts])
	setup()                                                      # with the town's people beside them: they go first
	give(0, "wood", 200)
	Routes.add(0, 1, "wood", "leudo", f.docks)
	dawn(1)
	day_on()
	ok(int(LiveFish.towns[0].get("dock_used", 0)) >= 4, "the man of the dockhouse carries first, beside the town's own: %d" % int(LiveFish.towns[0].get("dock_used", 0)))


## A plan may be made several times before one is kept (v1.487: the ways are found over several pictures) and changes nothing until it is.
func _twice() -> void:
	setup()
	give(0, "stone", 60)
	give(0, "wood", 60)
	give(0, "wine", 9)
	Routes.add(0, 1, "stone", "tartana", f.docks)
	Routes.add(0, 1, "wood", "gozzo", f.docks)
	TradePost.of(Towns.book(0)).export = {"wood": true}
	dawn(1)
	give(0, "wine", 9)
	day_on(20.0)
	var T: Dictionary = LiveFish.towns[0]
	T.loads.append({"id": 900, "who": "person", "carrier": "porter:0", "n": 3, "items": [[3, 1, "stone"]], "from": "store:0", "to": T.plan.boats[0].key, "left": 20.0, "arrive": 20.3, "eff": 100.0})
	T.loads.push_front({"id": 901, "who": "person", "carrier": "porter:1", "n": 3, "items": [[3, 1, "stone"]], "from": "quay:100,40", "to": "store:0", "left": 20.0, "arrive": 20.3, "eff": 100.0})
	T.loads.push_front({"id": 902, "who": "person", "carrier": "porter:2", "n": 3, "items": [[3, 1, "wood"]], "from": "quay:100,40", "to": T.plan.boats[1].key, "left": 20.0, "arrive": 20.3, "eff": 100.0})
	T.count.start = int(T.count.start) + 9
	var sent := int(Routes.list[0].last)
	Routes.remove(int(Routes.list[0].id), Towns.books)           # its pile, and what is on the way to it, go back
	TradePost.of(Towns.book(0)).export = {}
	f.quay[0] = Vector2(140, 60)                                 # and the quay is another one
	var was := var_to_str(T)
	var one: Dictionary = f.live_plan(0)
	var two: Dictionary = f.live_plan(0)
	ok(var_to_str(T) == was, "planning changes nothing in the town")
	ok(var_to_str(one) == var_to_str(two), "the second plan is the first")
	var A: Dictionary = T.duplicate(true)
	LiveFish.set_plan(A, one)
	var B: Dictionary = T.duplicate(true)
	for i in 3:
		f.live_plan(0)
	LiveFish.set_plan(B, f.live_plan(0))
	ok(var_to_str(A) == var_to_str(B), "planned once or five times: the same town")
	LiveFish.set_plan(B, f.live_plan(0))
	ok(var_to_str(A.places) == var_to_str(B.places) and var_to_str(A.loads) == var_to_str(B.loads) and str(A.get("came_by", {})) == str(B.get("came_by", {})), "kept twice: no crate moves again")
	ok(LiveFish.balance(A).ok and not (A.places as Dictionary).keys().any(func(k): return str(k).begins_with("quay:100,40") and LiveFish.held(A, k) > 0), "all of it lies on the new quay")
	LiveFish.set_plan(T, one)
	day_on(31.0, 20.0)
	dawn(2)
	day_on(20.0)
	ok(int(Towns.book(0).stock.get("stone", 0)) == 66 - sent, "the given-up route's stone is home the next day, that on the way too: %d" % int(Towns.book(0).stock.get("stone", 0)))


## Salted fish has a stall in the town: the trading ship leaves the stall its part (trades.json stall_share), so that some of it is on sale even in the days before she calls.
func _share() -> void:
	for with_stall in [true, false]:
		setup()
		if with_stall:
			f.services.append({"kind": "salt_stall", "town": 0, "at": Vector2(60, 40)})
			var nth: int = f.services.filter(func(s): return int(s.get("town", 0)) == 0).size() - 1
			f.trade_by[0]["stalls"] = [{"service": nth, "good": "salted_fish", "staffed": true, "seller": ""}]
		TradePost.of(Towns.book(0)).export = {"salted_fish": true}
		dawn(1)
		give(0, "salted_fish", 20)
		var took := 0
		for d in range(2, 5):
			day_on()
			dawn(d)
			took = maxi(took, int((TradePost.of(Towns.book(0)).last as Dictionary).get("sold", {}).get("salted_fish", 0)))
		ok(took == (10 if with_stall else 20), "of 20 salted fish the ship takes %d (%s)" % [took, "a stall sells it" if with_stall else "no stall"])


## Second round on O11 (28 Dec 2026): a boat for fish sailed empty while fish rotted in that town. 30 fish are landed a day at 11 and 8 of them are bought; the day's sum says so many are left over (`says`).
## The boat takes what would rot, fresh, on the evening before it sails; the families' part is left to them.
func _would_rot() -> void:
	for c in [[0, 1, ""], [0, 2, ""], [30, 2, ""], [0, 1, "picked"]]:
		setup()
		f.trade_by[0]["goods"] = {"fish": {"left": c[0]}}
		Routes.add(0, 1, "fish", "gozzo", f.docks, {"every": c[1]} if c[2] == "" else {"every": c[1], "from_store": "(60.0, 20.0)"})
		var r: Dictionary = Routes.list[0]
		var T: Dictionary = LiveFish.towns[0]
		var loads := []
		var short := 0
		for d in range(1, 13):
			dawn(d)
			day_on(9.0)
			if int(r.days) == 0 and d > 4:
				loads.append(int(r.last))
			T = LiveFish.towns[0]
			day_on(11.0, 9.0)
			made["fish"] = int(made.get("fish", 0)) + 30
			LiveFish._put(T, "store:1", [[30, d]])
			T.count.start = int(T.count.start) + 30
			LiveDay.touched(T)
			day_on(13.0, 11.0)
			var got := LiveFish._take(T.places["store:1"], 8, "fish")   # what the families buy
			short += 8 - LiveFish._sum(got)
			T.count.eaten = int(T.count.eaten) + LiveFish._sum(got)
			LiveFish._tell(T, "bought", got)
			day_on(31.0, 13.0)
			LiveFish.close_day(T)
		var rot := int(T.get("spoiled_food", {}).get("fish", 0))
		print("a boat every %d days, the sum says %d are left over %s: loads %s, spoiled %d, short %d" % [c[1], c[0], c[2], loads, rot, short])
		ok(not loads.is_empty() and loads.min() >= 20, "it never sails empty while fish rot: %s" % str(loads))
		ok(short == 0, "and the families find theirs (%d short)" % short)


## Stone that a camp cut before the town set its limit lies on the quay and still comes in: the stock then goes over the limit, and the records name it on the day it comes in. The camp itself cuts none.
func _over_the_limit() -> void:
	setup()
	give(0, "stone", 36)
	dawn(1)
	BoatsLive.land(f, 0, "stone", 46, "outpost", {"grey": 46})
	var A: Dictionary = LiveFish.towns[0]
	var b := Towns.book(0)
	b["limits"] = {"stone": 60}
	Outposts.ready()
	var o := Outposts.blank(0, "stone")
	var cut := func() -> int: return int(Outposts.day(o, b, 100.0, 5, func(g, n, parts): BoatsLive.land(f, 0, g, n, "outpost", parts), int(StockLive.outside(A).get("stone", 0))).made)
	ok(cut.call() == 0, "36 in the stock and 46 on the quay, limit 60: the camp's boat stays in")
	for d in 4:
		day_on()
		dawn(2 + d)
		ok(cut.call() == 0, "nor does it go while they are carried in")
	ok(int(b.stock.stone) == 82 and int(StockLive.outside(A).get("stone", 0)) == 0, "all 82 are in the stock, over the limit, none lost: %d" % int(b.stock.stone))
	Stock.take(b, "stone", 23, "test")
	ok(int(b.stock.stone) == 59 and cut.call() == 1, "with room for one again it cuts one, not more")


## TRADE2: the boat of a regular route is sent once with stone, a save is made while it is at sea, it lands, and its route goes on. No crate lost or doubled.
func _sent_once() -> void:
	setup()
	give(0, "stone", 100)
	var reg: Dictionary = Routes.add(0, 1, "stone", "tartana", f.docks).route
	var one: Dictionary = Routes.add(0, 1, "stone", "tartana", f.docks, {"once": true, "borrow": int(reg.id)}).route
	ok(Routes.once(one) and Routes.lent(reg) and Routes.paused(reg), "sent once: the regular route's boat is lent to it, and that route waits")
	dawn(1)
	ok(bool(one.get("went", false)) and bool(one.get("loading", false)) and not bool(reg.get("sails", false)), "at dawn the boat sent once loads; its route stays at home")
	day_on(9.0)
	var first := int(one.get("aboard", 0))
	ok(first > 0, "it casts off with stone: %d" % first)
	LiveFish.from_save(str_to_var(var_to_str(LiveFish.to_save())))   # a save made with it at sea
	Routes.list = str_to_var(var_to_str(Routes.list))
	Towns.books = str_to_var(var_to_str(Towns.books))
	ok(Routes.list.size() == 2 and Routes.once(Routes.list[1]) and Routes.lent(Routes.list[0]), "loaded again: still the trip sent once, and the route that waits for it")
	day_on(31.0, 9.0)
	ok(int(Towns.book(1).stock.get("stone", 0)) == first and all_of("stone") == 100, "its load is in the other town's store house, no more and no less: %d, all %d" % [int(Towns.book(1).stock.get("stone", 0)), all_of("stone")])
	dawn(2)
	ok(Routes.list.size() == 1 and not Routes.lent(Routes.list[0]) and not Routes.once(Routes.list[0]), "the next dawn the trip is over, and the route has its boat again")
	day_on()
	ok(bool(Routes.list[0].get("sails", false)) and all_of("stone") == 100, "and it sails as before (all %d)" % all_of("stone"))
	ok(int(Towns.book(1).stock.get("stone", 0)) > first, "its load comes too: %d" % int(Towns.book(1).stock.get("stone", 0)))
