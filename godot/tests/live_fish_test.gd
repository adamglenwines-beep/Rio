extends SceneTree
## L2 (v1.223): live fish, the rules: every fish counted over 30 days, loads, waiting mules, shoppers, larders,
## spoiling, lanes and buildings changing in the day, a save in the middle of a trip, slow against fast.
##   godot --headless --path . -s tests/live_fish_test.gd

var checks := 0
var fails := 0


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("FAIL: ", what)


## A small town: three fishing houses landing 5, 5 and 6 to a store house; the store serves one stall by a mule;
## ten families shop there.
func plan(store_eff := 120.0, link_eff := 200.0, mules := 1, fam_n := 10) -> Dictionary:
	var shoppers := []
	for i in fam_n:
		shoppers.append({"fam": "h%d/0" % i, "stall": "stall:A", "eff": 60.0 + 10.0 * i})
	return {
		"landings": [
			{"house": "f1", "at": Vector2(0, 0), "n": 5, "own": ["f1/0"], "to": "store:S", "eff": store_eff, "hour": 12.0},
			{"house": "f2", "at": Vector2(5, 0), "n": 5, "own": ["f2/0"], "to": "store:S", "eff": store_eff, "hour": 13.0},
			{"house": "f3", "at": Vector2(9, 0), "n": 6, "own": ["f3/0"], "to": "store:S", "eff": store_eff + 40.0, "hour": 14.5, "salted": 1}],
		"links": [{"from": "store:S", "to": "stall:A", "eff": link_eff, "cart": false}],
		"shoppers": shoppers,
		"carriers": {"mule": mules, "cart": 0, "porter": 0},
		"places": ["store:S", "stall:A"],
	}


func run_days(T: Dictionary, days: int, P: Dictionary, steps := 1) -> void:
	for d in days:
		LiveFish.new_day(T, int(T.day) + 1, P)
		for k in steps:
			LiveFish.advance(T, 24.0 * float(k + 1) / float(steps))


func _init() -> void:
	LiveFish.ready()
	ok(LiveFish.load_of("person") == 3 and LiveFish.load_of("mule") == 8 and LiveFish.load_of("cart") == 20, "loads: a person 3, a mule 8, a cart 20")
	ok(LiveFish.load_of("person", "stone") == 1 and LiveFish.load_of("mule", "stone") == 4 and LiveFish.load_of("cart", "stone") == 10, "stone takes 2 places: 1, 4, 10")
	# one day, watched hour by hour
	var T := LiveFish.blank(0)
	LiveFish.new_day(T, 1, plan())
	ok(int(T.count.start) == 13, "every family starts with a full larder (%d)" % int(T.count.start))
	LiveFish.advance(T, 11.9)
	ok(LiveFish.held(T, "land:f1") == 0 and int(T.count.caught) == 0, "nothing is landed before the boats come home")
	LiveFish.advance(T, 12.05)
	ok(LiveFish.held(T, "land:f1") == 2 and (T.loads as Array).size() == 1 and int(T.loads[0].n) == 3, "the first boat lands 5; person 1 takes 3 and 2 wait (%d left)" % LiveFish.held(T, "land:f1"))
	ok(LiveFish._larder_n(T, "f1/0") == 2, "the fishing family's own share goes straight home")
	LiveFish.advance(T, 13.6)
	var mule_out := (T.loads as Array).any(func(l): return str(l.who) == "mule")
	ok(not mule_out or int(LiveFish.held(T, "store:S")) == 0, "the mule waits for a fuller load while more is coming")
	LiveFish.advance(T, 19.5)
	var b := LiveFish.balance(T)
	ok(bool(b.ok), "after the meal every fish is counted: in %d, out %d (%s)" % [int(b.in), int(b.out), str(b.where)])
	ok(int(T.count.salted) == 1, "the salting works took its share")
	ok((LiveFish.fed(T) as Dictionary).size() >= 3, "families ate fish at the meal (%d)" % (LiveFish.fed(T) as Dictionary).size())
	var ate_from_larder := (LiveFish.fed(T) as Dictionary).has("h9/0")
	ok(ate_from_larder, "a family whose stall was late still ate from its larder")
	# 30 days: every fish, to the last one
	var T30 := LiveFish.blank(0)
	run_days(T30, 30, plan())
	var b30 := LiveFish.balance(T30)
	ok(bool(b30.ok), "30 days: caught %d + start %d = eaten %d + spoiled %d + salted %d + shipped %d + still somewhere %s" % [int(T30.count.caught), int(T30.count.start), int(T30.count.eaten), int(T30.count.spoiled), int(T30.count.salted), int(T30.count.shipped), str(b30.where)])
	ok(int(T30.count.caught) == 30 * 20, "30 days of 20 fish caught (%d)" % int(T30.count.caught))
	# slow against fast: one step a day or 500 frames a day give the same
	var Ta := LiveFish.blank(0)
	var Tb := LiveFish.blank(0)
	run_days(Ta, 5, plan(), 1)
	run_days(Tb, 5, plan(), 500)
	ok(Ta.count == Tb.count and str(LiveFish.where(Ta)) == str(LiveFish.where(Tb)), "slow and fast give the same result (%s / %s)" % [str(Ta.count), str(Tb.count)])
	# no mule: the store holds the fish and the stall gets none
	var Tn := LiveFish.blank(0)
	run_days(Tn, 3, plan(120.0, 200.0, 0))
	ok(int(Tn.count.spoiled) > 0 and LiveFish.held(Tn, "stall:A") == 0, "with no carrier the fish waits in the store and spoils (%d spoiled)" % int(Tn.count.spoiled))
	ok(bool(LiveFish.balance(Tn).ok), "and is still counted")
	# no way from the landing: stuck, with the reason; a lane drawn the same day and it goes
	var Tw := LiveFish.blank(0)
	var pw := plan()
	pw.landings[0].eff = INF
	LiveFish.new_day(Tw, 1, pw)
	LiveFish.advance(Tw, 12.5)
	ok(LiveFish.held(Tw, "land:f1") == 5 and (Tw.stuck as Dictionary).has("land:f1"), "no way: the fish waits where the boat landed, marked stuck")
	LiveFish.set_plan(Tw, plan())
	LiveFish.advance(Tw, 13.0)
	ok(LiveFish.held(Tw, "land:f1") < 5 and not (Tw.stuck as Dictionary).has("land:f1"), "a lane drawn again the same day: it goes")
	# a load on its way when its stall is removed: to the other one, else back
	var Tr := LiveFish.blank(0)
	var pr := plan(120.0, 200.0, 1, 2)
	pr.places = ["store:S", "stall:A", "stall:B"]
	LiveFish.new_day(Tr, 1, pr)
	LiveFish.advance(Tr, 15.0)
	var onway: Array = (Tr.loads as Array).filter(func(l): return str(l.to) == "stall:A")
	var pr2 := pr.duplicate(true)
	pr2.places = ["store:S", "stall:B"]
	pr2.fallback = {"stall:A": "stall:B"}
	LiveFish.set_plan(Tr, pr2)
	LiveFish.advance(Tr, 18.0)
	ok(onway.is_empty() or LiveFish.held(Tr, "stall:B") > 0, "a stall removed while a mule is on its way: the load goes to the other stall")
	ok(bool(LiveFish.balance(Tr).ok), "nothing vanished")
	# a shopper whose home is gone on the way back puts the fish back on the stall; a load from a house that is gone still arrives
	var Th := LiveFish.blank(0)
	var ph := plan(120.0, 200.0, 1, 1)
	LiveFish.new_day(Th, 1, ph)
	LiveFish._put(Th, "stall:A", [[2, 1]])
	Th.count.caught = int(Th.count.caught) + 2                  # (put there by the test)
	LiveFish.advance(Th, 6.0)
	Th.larder["h0/0"] = []
	Th.count.start = int(Th.count.start) - 1                    # (the test emptied the larder by hand)
	LiveFish.advance(Th, 6.09)
	var out_shop: Array = (Th.loads as Array).filter(func(l): return str(l.who) == "shopper")
	var ph2 := ph.duplicate(true)
	ph2.shoppers = []
	LiveFish.set_plan(Th, ph2)
	LiveFish.advance(Th, 8.0)
	ok(not out_shop.is_empty() and LiveFish.held(Th, "stall:A") == 2 and bool(LiveFish.balance(Th).ok), "a shopper whose home went: the fish goes back on the stall (%d there)" % LiveFish.held(Th, "stall:A"))
	# saved in the middle of a trip and loaded: the same afterwards
	var Ts := LiveFish.blank(0)
	LiveFish.new_day(Ts, 1, plan(600.0))
	LiveFish.advance(Ts, 12.1)
	var trips := (Ts.loads as Array).size()
	var saved: Variant = str_to_var(var_to_str(Ts.duplicate(true)))
	LiveFish.advance(Ts, 24.0)
	var Tl: Dictionary = saved
	LiveFish.advance(Tl, 24.0)
	ok(trips > 0 and Ts.count == Tl.count and str(LiveFish.where(Ts)) == str(LiveFish.where(Tl)), "a save in the middle of a trip comes back the same (%d loads on the road) %s %s %s %s" % [trips, str(Ts.count), str(Tl.count), str(LiveFish.where(Ts)), str(LiveFish.where(Tl))])
	# spoiling: fresh until the end of the day after landing
	var Tf := LiveFish.blank(0)
	LiveFish._put(Tf, "store:S", [[4, 1]])
	LiveFish.new_day(Tf, 2, {"places": ["store:S"]})
	ok(LiveFish.held(Tf, "store:S") == 4, "landed yesterday: still fresh today")
	LiveFish.new_day(Tf, 3, {"places": ["store:S"]})
	ok(LiveFish.held(Tf, "store:S") == 0 and int(Tf.count.spoiled) == 4, "after the end of the day after: spoiled")
	print("%d checks, %d failed" % [checks, fails])
	quit(1 if fails else 0)
