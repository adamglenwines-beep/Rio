extends SceneTree
## HC1: the hand carts of the dockhouse's men (who_carries.gd of_link, choose; boats_live.gd hand_carts): 5 crates a trip where a cart can go, by hand with 3 where only steps lead there, and where both do whichever
## has all of it there soonest. Then whole days on a quay: nothing is lost when the lanes change, the dockhouse goes, or the game is saved while a cart is out.
##   godot --headless --path . -s tests/hand_cart_test.gd

const Trucks := preload("res://scripts/hand_carts.gd")
const Boats := preload("res://tests/boats_live_test.gd")

var checks := 0
var fails := 0


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("FAIL: ", what)


## The boats' test town, in which a cart may be able to go: `flat`, and how much longer its way is.
class Town extends "res://tests/boats_live_test.gd".Field:
	var flat := true
	var round_by := 1.0
	func _cart_way(_a: Vector2, _b: Vector2) -> bool: return flat
	func _cart_eff(a: Vector2, b: Vector2) -> float: return a.distance_to(b) * round_by


var f: Town


func _init() -> void:
	Trades.ready()
	Records.ready()
	NewTime.ready()
	RealCarry.ready()
	RealCarry.on = true
	RealCarry.apply()
	Routes.ready()
	Voyages.ready()
	TradePost.ready()
	_rule()
	_days()
	_changes()
	_saved()
	_truck()
	print("hand_cart_test: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)


# ---------------------------------------------------------------- who goes, and with how much

func _rule() -> void:
	ok(LiveFish.load_of("handcart") == 5 and LiveFish.load_of("handcart", "stone") == 2 and LiveFish.load_of("person") == 3, "5 crates in a hand cart, 2 stones; 3 by hand")
	var T := LiveFish.blank(1)
	T.plan = {"carriers": {"porter": 0, "mule": 0, "cart": 0}, "links": [], "landings": [], "dock": {"men": 1, "most": 100}}
	var li := func(eff: float, cart = null, more := {}) -> Array:
		var l := {"from": "store:0", "to": "quay:1,1#r1", "goods": ["wine"], "eff": eff, "dock": true}
		if cart != null:
			l["hand_cart"] = cart
		l.merge(more, true)
		return WhoCarries.of_link(T, l, {})
	var who := func(way: Array, n: int, coming := false, t := 10.0) -> String:
		var g := WhoCarries.choose(T, way, n, coming, t)
		return "-" if g == null else "%s %d" % [g.kind, mini(g.room, n)]
	var flat: Array = li.call(60.0, 60.0)
	ok(flat.size() == 1 and who.call(flat, 5) == "handcart 5" and who.call(flat, 9) == "handcart 5", "the same way for both: always with the cart, 5 at once")
	ok(who.call(flat, 2) == "handcart 2" and who.call(flat, 2, true) == "-" and who.call(flat, 3, true) == "handcart 3", "a part load as by hand: 2 only when nothing more comes, and 3 at once: nothing waits longer for a fuller cart")
	var steps: Array = li.call(60.0)
	ok(steps.size() == 1 and who.call(steps, 9) == "person 3", "only steps: by hand, 3")
	var both: Array = li.call(60.0, 100.0)
	ok(who.call(both, 3) == "person 3", "3 crates and steps that are shorter: by hand")
	ok(who.call(both, 5) == "handcart 5", "5 crates: once round with the cart (100 m) is sooner there than down the steps, back and down again (180 m)")
	ok(who.call(both, 6) == "person 3", "6 crates: twice down the steps (180 m) is sooner than twice with the cart (300 m)")
	both = li.call(60.0, 120.0)
	ok(who.call(both, 60) == "person 3", "60 crates: 20 trips down 60 m of steps (2,340 m) against 12 of 120 m (2,760)")
	both = li.call(60.0, 90.0)
	ok(who.call(both, 60) == "handcart 5", "and with the cart when its way is only 90 m: 2,070 m against 2,340")
	ok(who.call(li.call(60.0, 65.0), 3) == "handcart 3", "a way that is a few metres longer counts as the same one: he takes his cart")
	ok(who.call(li.call(100.0, 60.0), 1) == "handcart 1", "where the cart's own way is the shorter one, with the cart")
	T.plan.dock.men = 2
	ok(who.call(li.call(60.0, 100.0), 6) == "person 3", "two men, 6 crates: each once by hand")
	ok(who.call(li.call(60.0, 100.0), 10) == "handcart 5", "two men, 10 crates: each once with the cart")
	T.plan.dock.men = 1
	T.plan.carriers.porter = 1
	T.plan.carriers.mule = 1
	flat = li.call(60.0, 60.0)
	ok(who.call(flat, 3) == "handcart 3" and who.call(flat, 12) == "mule 12", "he goes before the porter, and a full mule before him, as by hand")
	WhoCarries.goes(T, "dock:0", 20.0, 5)
	ok(who.call(flat, 5) == "person 3" and who.call(li.call(60.0, 100.0), 5) == "person 3", "while he is out there is no second one of him")
	ok(who.call(li.call(60.0, 60.0, {"may": {"porter": -1}}), 5) == "mule 5", "whoever goes on foot forbidden (O12): he too")
	T.plan.carriers.porter = 0
	var own: Array = li.call(60.0, 60.0, {"of": "store:0", "given": {"porter": 1}})
	ok(who.call(own, 5) == "person 3", "he is out, and the store house has a porter of its own: that one goes, 3 by hand")
	T.busy.erase("dock:0")
	ok(who.call(own, 5) == "person 3" and who.call(li.call(60.0, 60.0, {"of": "store:0"}), 5) == "handcart 5", "he is back: the store house's own still goes first (SH1), elsewhere he does")
	ok(WhoCarries.counts("handcart", 5, "wine") == 3 and WhoCarries.counts("handcart", 2, "wine") == 2 and WhoCarries.counts("handcart", 2, "stone") == 1 and WhoCarries.counts("mule", 12, "wine") == 12, "a trip with the cart counts for the dockhouse's day as the trip by hand")


# ---------------------------------------------------------------- whole days

func setup(level := 1, porters := 0) -> void:
	f = Town.new()
	f.porters = porters
	f.docks = {0: level, 1: 0}
	f.services = [{"kind": "store", "town": 0, "at": Vector2(20, 0)}, {"kind": "store", "town": 1, "at": Vector2(540, 10)}]
	f.trade_by = {0: {"goods": {}, "stalls": []}, 1: {"goods": {}, "stalls": []}}
	Towns.reset_books()
	Towns.books = {0: {"id": 0, "name": "A", "founded": true, "purse": 500, "stock": {}, "at": Vector2(0, 0)}, 1: {"id": 1, "name": "B", "founded": true, "purse": 100, "stock": {}, "at": Vector2(500, 0)}}
	Routes.reset()
	Voyages.reset()
	LiveFish.reset()
	Records.today = 0
	for t in [0, 1]:
		LiveFish.towns[t] = LiveFish.blank(0)
		LiveFish.set_plan(LiveFish.towns[t], f.live_plan(t))
	Stock.put(Towns.book(0), "wood", 200, "test")
	Routes.add(0, 1, "wood", "leudo", f.docks)
	Routes.list[0].days = Routes.every(Routes.list[0]) - 1      # (it sails tomorrow: what it takes is brought to the quay this afternoon)
	LiveFish.set_plan(LiveFish.towns[0], f.live_plan(0))


func hours(h: float) -> void:
	var T: Dictionary = LiveFish.towns[0]
	var b := Towns.book(0)
	BoatsLive.before(f, 0, T, b)
	StockLive.settle(T, b)
	LiveFish.advance(T, h)
	StockLive.follow(T, b)
	BoatsLive.after(f, 0, T, b)
	var n := int(LiveFish.there(T).get("wood", 0))
	ok(LiveFish.balance(T).ok and n == 200, "%.2f h: every crate is somewhere (%d)" % [h, n])


## The first day from noon on; stops when a cart is out (with: who carries), or in the evening.
func until_out(kind := "handcart") -> float:
	var h := 12.0
	while h < 20.0:
		h += 0.05
		hours(h)
		if LiveFish.towns[0].loads.any(func(ld): return str(ld.who) == kind):
			return h
	return INF


func seen_day(from: float, trips := {}) -> Dictionary:
	var h := from
	while h < 22.0:
		h += 0.05
		hours(h)
		for ld in LiveFish.towns[0].loads:
			trips[int(ld.id)] = [str(ld.who), int(ld.n)]
	return trips


func on_quay() -> int:
	return LiveFish.held(LiveFish.towns[0], str(LiveFish.towns[0].plan.boats[0].key))


func _days() -> void:
	var by := {}
	for flat in [false, true]:
		setup(3)
		f.flat = flat
		LiveFish.set_plan(LiveFish.towns[0], f.live_plan(0))
		var trips := seen_day(12.0)
		by[flat] = [on_quay(), trips.size()]
		ok(not trips.is_empty() and trips.values().all(func(t): return t == (["handcart", 5] if flat else ["person", 3])), "%s: %s" % ["flat" if flat else "steps", trips.values()])
	ok(int(by[true][0]) * 3 == int(by[false][0]) * 5 and by[true][1] == by[false][1], "as many trips in a day, and 5 crates for every 3: %s" % by)
	RealCarry.cfg.handcart.on = false
	setup(3)
	ok(seen_day(12.0).values().all(func(t): return t == ["person", 3]), "turned off in the numbers: by hand")
	RealCarry.cfg.handcart.on = true
	setup(0, 2)
	ok(seen_day(12.0).values().all(func(t): return t[0] != "handcart"), "no dockhouse, no hand cart")


# ---------------------------------------------------------------- something changes while a cart is out

func _changes() -> void:
	# stairs are built on the way
	setup(3)
	var h := until_out()
	var T: Dictionary = LiveFish.towns[0]
	ok(h < 20.0, "a cart is out")
	BoatsLive.hand_carts(f, T)
	ok(str(T.loads[0].who) == "handcart", "nothing has changed: he goes on")
	f.flat = false
	LiveFish.set_plan(T, f.live_plan(0))
	BoatsLive.hand_carts(f, T)
	ok(str(T.loads[0].who) == "person" and int(T.loads[0].n) == 5, "stairs are built: he leaves the cart and carries on by hand, with all he has")
	var trips := seen_day(h)
	ok(trips.size() > 1 and trips.values().slice(1).all(func(t): return t == ["person", 3]), "and from then on 3 at a time: %s" % [trips.values()])
	# on his way back
	setup(3)
	h = until_out()
	T = LiveFish.towns[0]
	while h < 20.0 and (T.get("returns", []) as Array).is_empty():
		h += 0.02
		hours(h)
	ok(str(T.returns[0].who) == "handcart", "he walks back with his empty cart")
	f.flat = false
	BoatsLive.hand_carts(f, T)
	ok(str(T.returns[0].who) == "person", "and by hand when there are steps now")
	# the dockhouse is deleted
	setup(3)
	h = until_out()
	T = LiveFish.towns[0]
	f.docks = {0: 0, 1: 0}
	LiveFish.set_plan(T, f.live_plan(0))
	trips = seen_day(h)
	ok(trips.size() == 1 and on_quay() == 5 and T.loads.is_empty(), "the dockhouse goes while he is out: his 5 crates come to the quay, and no more do (%s, %d)" % [trips.values(), on_quay()])
	# the boat's route is given up
	setup(3)
	h = until_out()
	T = LiveFish.towns[0]
	Routes.remove(int(Routes.list[0].id), Towns.books)
	LiveFish.set_plan(T, f.live_plan(0))
	while h < 30.0:
		h += 0.1
		hours(h)
	ok(T.loads.is_empty(), "the route goes while he is out: nobody is left on the road")


func _saved() -> void:
	setup(3)
	var h := until_out()
	var kept := var_to_str([LiveFish.to_save(), Towns.books, Routes.list])
	var a := seen_day(h)
	var end := on_quay()
	var back: Array = str_to_var(kept)
	LiveFish.from_save(back[0])
	Towns.books = back[1]
	Routes.list.assign(back[2])
	ok(str(LiveFish.towns[0].loads[0].who) == "handcart", "saved with a cart on the road, and it is there again")
	var b := seen_day(h)
	ok(a == b and on_quay() == end, "and the day goes on as if nothing had been saved: %d, %d" % [end, on_quay()])
	LiveFish.reset()
	ok(LiveFish.towns.is_empty(), "a new game knows of no cart")


# ---------------------------------------------------------------- HC2: the sack truck, as it is drawn

func _truck() -> void:
	CartLoads.ready_()
	var C: Dictionary = CartLoads.cfg.truck
	ok(CartLoads.cfg.goods.keys().all(func(g): return C.goods.has(g)), "every good that a cart shows has a load of its own on the sack truck")
	ok([1, 2, 3, 4, 5].map(func(n): return Trucks.how_much("fish", n)) == [1, 1, 2, 3, 3] and Trucks.how_much("stone", 2) == 3, "1 or 2 crates are a small load, 3 a medium one, 4 and 5 a full one; 2 stones a full one")
	var held := Trucks.new()
	root.add_child(held)
	for g in C.goods:
		var high := []
		for lev in [1, 2, 3]:
			var box := AABB()
			var much := 0.0
			for q in Trucks.stack(g, lev):
				if str(q[0].prop) != "sack_truck":
					much += (q[1] as Transform3D).basis.determinant()
				for one in held._made(q[0]):
					for p in ((q[1] as Transform3D) * (one.sit as Transform3D)) * (one.mm as MultiMesh).mesh.get_faces():
						box = AABB(p, Vector3.ZERO) if box == AABB() else box.expand(p)
			high.append(much)
			ok(box.size.x < 0.64 and box.position.y > -0.01 and box.position.z > -0.08 and box.end.y < 1.27 and box.end.z < 0.62, "%s %d stands on the plate, no wider than the truck by much and no higher than its handles by much: %s" % [g, lev, box])
		ok(high[0] <= high[1] and high[1] <= high[2] and high[0] < high[2], "%s: more of it shows more %s" % [g, high])
	# level, up and down hill, and onto a quay that is a little higher: the wheels stand on the ground, the handles are in his hands
	for way in [[0.0, 0.0], [0.16, 0.15], [-0.16, -0.15], [0.0, 0.12], [0.1, -0.05]]:
		for grip in [Vector3(0, 0.985, 0.383), Vector3(0, 0.80, 0.33), Vector3(0, 1.03, 0.40)]:
			held.clear()
			held.push(Transform3D.IDENTITY, way[0], way[1], grip, 3.7, ["fish"], 5)
			var it: Transform3D = held._want[held._plans["truck frame"][0][0]][0]
			var hub: Vector3 = it * Vector3(0, float(C.axle[0]), float(C.axle[1]))
			var ground: float = way[1] + (hub.z - float(C.ahead_m)) * way[0]
			ok(absf(hub.y - ground - float(C.axle[0]) * sqrt(1.0 + way[0] * way[0])) < 0.005, "the wheels stand on the ground (%s, %.3f above it)" % [way, hub.y - ground])
			ok((it * Vector3(0, float(C.grip[0]), float(C.grip[1]))).distance_to(grip) < (0.01 if way[0] >= 0.0 else 0.09), "the handles are in his hands (%s)" % [way])
			ok((it * Vector3(0, 0, 0.23)).y > ground and (it * Vector3(0, 0, 0.0)).y > ground, "its plate is off the ground (%s)" % [way])
	held.free()
