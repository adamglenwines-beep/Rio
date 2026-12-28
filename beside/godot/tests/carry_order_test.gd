extends SceneTree
## Tests for the mules plan C2 (v1.193): on a day with too little carrying, the shared carriers take
## food for the stalls first, then building materials and building sites, then everything else.
##   godot --headless --path godot -s tests/carry_order_test.gd

const T := preload("res://scripts/trades.gd")
const H := preload("res://scripts/households.gd")

var fails := 0
var checks := 0


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("FAIL: ", what)
	elif OS.get_cmdline_user_args().has("--say"):
		print("ok: ", what)


func lane(x0: float, x1: float) -> Dictionary:
	var pts := []
	var ys := []
	for i in int(absf(x1 - x0)) + 1:
		pts.append(Vector2(x0 + i, 0.0))
		ys.append(0.0)
	return {"pts": pts, "ys": ys}


func house(id: String, x: float, function := "home", floors := 1) -> Dictionary:
	return {"id": id, "at": Vector2(x, 4.0), "y": 0.0, "home_floors": floors, "function": function, "near": {"woods": 5.0}}


func svc(kind: String, x: float) -> Dictionary:
	return {"kind": kind, "at": Vector2(x, -3.0), "y": 0.0}


## What the shared carriers did in a day, class by class: [carried, waited].
func cls(w: Dictionary, k: int) -> Array:
	var B: Dictionary = w.carry.get("by_class", {}).get(k, {})
	return [int(B.get("carried", 0)), int(B.get("waited", 0))]


func _init() -> void:
	T.ready()
	H.ready()
	Carrying.ready()
	var hh = H.new()
	var mw := float(Carrying.cfg.mule_work)
	var pw := float(Carrying.cfg.porter_work)

	# which class a load is in
	ok(Carrying.klass("fish", false, "food") == 1 and Carrying.klass("bread", false, "food") == 1, "food on its way to a stall is first")
	ok(Carrying.klass("stone", true) == 2 and Carrying.klass("wood", true) == 2, "stone and wood for the town's stock are second")
	ok(Carrying.klass("wood", false, "fuel") == 3 and Carrying.klass("pottery", false, "pottery") == 3 and Carrying.klass("fibre", true) == 3, "firewood for the wood store, pottery and fibre are the rest")

	# the rule on the tally itself: a later class leaves alone what an earlier one was measured to need
	var t := Carrying.start(0, 1, 0)
	Carrying.set_order(t, 3, {1: {"cart": 0.0, "mule": mw * 0.75, "porter": 0.0}}, 0.0)
	var rest := Carrying.move(t, 1000, "pottery", 0.0, [], -1.0, [], 3)
	ok(is_equal_approx(float(t.mule), mw * 0.75) and rest > 0, "the rest takes only what food has not kept (%d units; three quarters of the mule is left)" % rest)
	var food := Carrying.move(t, 1000, "fish", 0.0, [], -1.0, [], 1)
	ok(is_equal_approx(float(t.mule), 0.0) and food > 0, "food then has its share, whenever in the day it comes (%d units)" % food)
	t = Carrying.start(4, 0, 0)
	Carrying.set_order(t, 3, {}, pw * 3.0)
	Carrying.move(t, 1000, "pottery", 0.0, [], -1.0, [], 3)
	ok(is_equal_approx(Carrying.left(t), pw * 3.0), "the rest leaves the building sites' work alone")
	Carrying.move(t, 1000, "stone", 0.0, [], -1.0, [], 2)
	ok(Carrying.left(t) < 1.0, "building materials are not held back by it (sites and materials are the same class)")
	t = Carrying.start(4, 0, 0)
	Carrying.set_order(t, 1, {}, 0.0)
	ok(Carrying.move(t, 10, "stone", 0.0, [], -1.0, [], 2) == 0 and Carrying.move(t, 10, "fish", 0.0, [], -1.0, [], 1) == 10, "in the food-only measuring run nothing else is carried")
	t = Carrying.start(4, 0, 0)
	ok(Carrying.move(t, 10, "stone", 0.0, [], -1.0, [], 2) == 10 and not t.has("by_class"), "a tally with no order on it carries as before")

	# a town: woodcutters first in the day and far away (wood for the stock = materials, firewood for the wood
	# store = the rest), one fishing house by a store house, the fish stall far along the lane
	var hs := []
	for i in 10:
		hs.append(house("w%d" % i, 420 + i * 6, "woodcutter", 3))
	hs.append(house("fisher", 20, "fishing", 2))
	for i in 4:
		hs.append(house("b%d" % i, 150 + i * 5))
	var sv := [svc("store_house", 24), svc("fish_stall", 160), svc("wood_store", 400)]
	var base := {"lanes": [lane(0, 900)], "houses": hs, "services": sv, "stock": {}}
	var fish_sold := func(w: Dictionary) -> int:
		var n := 0
		for st in w.stalls:
			if str(st.good) == "fish":
				n += int(st.sold)
		return n
	var free: Dictionary = T.work(base, hh)
	var fish_free: int = fish_sold.call(free)
	var plenty: Dictionary = T.work(base.merged({"carry": {"mules": 60, "queue": {}}}, true), hh)
	ok(int(plenty.carry.waiting) == 0 and not plenty.carry.has("by_class") and fish_sold.call(plenty) == fish_free, "with carrying enough for all, the day is worked out once and nothing is ordered")
	var wood_all := int(plenty.made.get("wood", 0))

	Carrying.cfg.order.on = false
	var old: Dictionary = T.work(base.merged({"carry": {"mules": 1, "queue": {}}}, true), hh)
	Carrying.cfg.order.on = true
	var now: Dictionary = T.work(base.merged({"carry": {"mules": 1, "queue": {}}}, true), hh)
	ok(fish_sold.call(old) < fish_free, "one mule, no order (as before): the wood is first in the day and the fish does not all reach the stall (%d of %d sold)" % [fish_sold.call(old), fish_free])
	ok(fish_sold.call(now) == fish_free and cls(now, 1)[1] == 0, "one mule, in order: all the food is delivered (%d of %d sold; %d units by the shared carriers, none waits)" % [fish_sold.call(now), fish_free, cls(now, 1)[0]])
	ok(cls(now, 2)[0] > 0 and cls(now, 2)[1] > 0, "then building materials, as far as the carrying goes (%d wood carried to the stock, %d waits)" % cls(now, 2))
	ok(cls(now, 3)[1] > 0 and cls(now, 3)[0] <= 8 and cls(now, 3)[0] * 20 < cls(now, 3)[1], "and the rest waits: the shared carriers give it only the scraps too small for one more load of wood (%d firewood carried by them, %d waits; the woodcutters' own hands carried %d)" % [cls(now, 3)[0], cls(now, 3)[1], int(now.carry.goods.wood.own)])
	ok(Carrying.words(now.carry).contains("it went in order"), "the stable's card says the day went in order")

	# three mules: food and all the materials are carried; the sites' work is kept back from the rest
	var mid: Dictionary = T.work(base.merged({"carry": {"mules": 5, "queue": {}}}, true), hh)
	var site := float(Carrying.cfg.site_work) * 6.0
	var mid_s: Dictionary = T.work(base.merged({"carry": {"mules": 5, "queue": {}, "site_want": site}}, true), hh)
	ok(cls(mid, 1)[1] == 0 and cls(mid, 2)[1] == 0 and cls(mid, 3)[1] > 0, "five mules: food and materials all carried, some of the rest waits (%d of %d firewood)" % [cls(mid, 3)[0], cls(mid, 3)[0] + cls(mid, 3)[1]])
	ok(Carrying.left(mid_s.carry) >= site - 0.01 and Carrying.left(mid.carry) < site and cls(mid_s, 3)[0] < cls(mid, 3)[0], "with six houses going up, their work (%d) is left over for them and less of the rest is carried (%d, not %d)" % [int(site), cls(mid_s, 3)[0], cls(mid, 3)[0]])
	ok(int(mid_s.made.get("wood", 0)) == wood_all, "the building materials are not cut for it (%d wood to the stock)" % int(mid_s.made.get("wood", 0)))

	# yesterday's waiting wood does not go before today's food
	var q := {}
	for i in 10:
		q["w%d/wood" % i] = 18
	var late: Dictionary = T.work(base.merged({"carry": {"mules": 1, "queue": q}}, true), hh)
	ok(fish_sold.call(late) == fish_free, "with 180 wood waiting since yesterday, today's food still all arrives (%d of %d sold)" % [fish_sold.call(late), fish_free])

	# a locked mule and a family's own hands are outside the order
	var key := Carrying.key_house("w0")
	var lock: Dictionary = T.work(base.merged({"carry": {"mules": 2, "queue": {}, "locks": {key: 1}}}, true), hh)
	ok(int(lock.carry.lock_did.get(key, 0)) > 0 and fish_sold.call(lock) == fish_free, "a mule locked to a woodcutter still carries that house's wood (%d), and the food still comes first for the roaming one" % int(lock.carry.lock_did.get(key, 0)))

	# switched off: as before
	Carrying.cfg.order.on = false
	var off: Dictionary = T.work(base.merged({"carry": {"mules": 1, "queue": {}}}, true), hh)
	ok(fish_sold.call(off) == fish_sold.call(old) and not off.carry.has("by_class"), "switched off: first come, first carried, as before")
	Carrying.cfg.order.on = true
	print("Carry order tests: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)
