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
			{"house": "f3", "at": Vector2(9, 0), "n": 6, "own": ["f3/0"], "to": "store:S", "eff": store_eff + 40.0, "hour": 14.5}],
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
	RealCarry.ready()                                         # (O11: read before anything asks for it, or Real carrying turns itself on halfway through a day)
	RealCarry.on = false                                      # the older rules: who_carries_test and live_goods_test play with Real carrying
	ok(LiveFish.load_of("person") == 3 and LiveFish.load_of("mule") == 8 and LiveFish.load_of("cart") == 20, "loads: a person 3, a mule 8, a cart 20")
	ok(LiveFish.load_of("person", "stone") == 1 and LiveFish.load_of("mule", "stone") == 4 and LiveFish.load_of("cart", "stone") == 10, "stone takes 2 places: 1, 4, 10")
	# v1.280: the catch goes up aboard the boat while it fishes, then comes ashore whole
	var FH := LiveFish.fishing_hours()
	ok(float(FH.from) < float(FH.to) and float(FH.to) <= float(FH.home), "the boat fishes, then sails home: %s" % FH)
	var TA := LiveFish.blank(0)
	LiveFish.new_day(TA, 1, plan())
	var L3: Dictionary = TA.plan.landings[2]                 # 6 to carry, 1 for its own family: 7 caught
	ok(LiveFish.aboard(L3, float(FH.from)) == 0, "nothing aboard when it reaches its spot")
	var seen_n := {}
	var prev := 0
	var never_down := true
	var hh := float(FH.from)
	while hh <= float(FH.to) + 0.001:
		var a := LiveFish.aboard(L3, hh)
		never_down = never_down and a >= prev
		prev = a
		seen_n[a] = true
		hh += 1.0 / 60.0
	ok(never_down and seen_n.size() == 7, "aboard goes up a fish at a time, 0 to 6 (N4: only what is carried off): %s" % str(seen_n.keys()))
	ok(LiveFish.aboard(L3, float(FH.to) + 0.5) == 6, "the whole catch for the town is aboard on the sail home")
	LiveFish.advance(TA, 14.0)
	ok(LiveFish.aboard(L3, 14.0) == 6 and LiveFish.held(TA, "land:f3") == 0, "still aboard just before it lands")
	LiveFish.advance(TA, 14.5)
	ok(LiveFish.aboard(L3, 14.5) == 0 and LiveFish.held(TA, "land:f3") + LiveFish._sum(TA.loads.filter(func(l): return str(l.from) == "land:f3").map(func(l): return [int(l.n), 0])) == 6, "landed: none aboard, the 6 to carry are ashore")
	ok(LiveFish.aboard({"house": "x#lemons", "n": 5, "park": "house"}, 12.0) == 0, "a food made at a house has no boat")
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
	ok((LiveFish.fed(T) as Dictionary).size() >= 3, "families ate fish at the meal (%d)" % (LiveFish.fed(T) as Dictionary).size())
	var ate_from_larder := (LiveFish.fed(T) as Dictionary).has("h9/0")
	ok(ate_from_larder, "a family whose stall was late still ate from its larder")
	# 30 days: every fish, to the last one
	var T30 := LiveFish.blank(0)
	run_days(T30, 30, plan())
	var b30 := LiveFish.balance(T30)
	ok(bool(b30.ok), "30 days: caught %d + start %d = eaten %d + spoiled %d + salted %d + shipped %d + still somewhere %s" % [int(T30.count.caught), int(T30.count.start), int(T30.count.eaten), int(T30.count.spoiled), int(T30.count.salted), int(T30.count.shipped), str(b30.where)])
	ok(int(T30.count.caught) == 30 * 19, "30 days of 19 fish caught (%d)" % int(T30.count.caught))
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
	# a carrier still out at the turn of the day, and a load on the road then, go on the next day (L6)
	var Tn2 := LiveFish.blank(0)
	var pn := plan(6000.0)                                     # a long walk: 2.5 hours each way
	pn.landings[0].hour = 22.5
	LiveFish.new_day(Tn2, 1, pn)
	LiveFish.advance(Tn2, 24.0)
	var road1 := (Tn2.loads as Array).size()
	LiveFish.new_day(Tn2, 2, pn)
	LiveFish.advance(Tn2, 3.0)
	ok(road1 > 0 and int(LiveFish.held(Tn2, "store:S")) + int(LiveFish.held(Tn2, "stall:A")) > 0, "a load on the road at the turn of the day arrives the next morning")
	LiveFish.advance(Tn2, 24.0)
	ok(LiveFish.held(Tn2, "land:f1") <= 2 and bool(LiveFish.balance(Tn2).ok), "and the carrier, back by then, carries the next day's catch (%d still waiting)" % LiveFish.held(Tn2, "land:f1"))
	# L6: a sensible town against a badly laid out one (a far store house, no mules): it does worse, and shows why
	var good_t := LiveFish.blank(0)
	var bad_t := LiveFish.blank(0)
	run_days(good_t, 10, plan(120.0, 200.0, 1))
	var pb := plan(1500.0, 9000.0, 0)
	pb.carriers.porter = 1
	run_days(bad_t, 10, pb)
	print("L6: 10 days: a sensible town ate %d fish, %d spoiled; a far store house and no mules ate %d, %d spoiled" % [int(good_t.count.eaten), int(good_t.count.spoiled), int(bad_t.count.eaten), int(bad_t.count.spoiled)])
	ok(int(bad_t.count.eaten) < int(good_t.count.eaten) and bool(LiveFish.balance(bad_t).ok), "a badly laid out town feeds fewer families, every fish still counted")
	# L3: the same three fishing houses, anchored, on ramps, and at berths of a dock beside the store house
	var setups := {"anchor": {"row": 0.75, "eff": 300.0}, "ramp": {"row": 0.0, "eff": 220.0}, "berth": {"row": 0.0, "eff": 25.0}}
	var last := {}
	for kind in setups:
		var pk := plan()
		for L in pk.landings:
			L.row = float(setups[kind].row)
			L.eff = float(setups[kind].eff)
		var Tk := LiveFish.blank(0)
		LiveFish.new_day(Tk, 1, pk)
		var t := 11.0
		var seen := 0
		while t < 24.0:
			t += 1.0 / 12.0
			LiveFish.advance(Tk, t)
			var at_store := LiveFish.held(Tk, "store:S")
			for ld in Tk.loads:
				if str(ld.from) == "store:S":
					at_store += int(ld.n)
			if int(Tk.count.caught) > 0 and LiveFish.held(Tk, "land:f1") + LiveFish.held(Tk, "land:f2") + LiveFish.held(Tk, "land:f3") == 0 and (Tk.loads as Array).filter(func(l): return str(l.to) == "store:S").is_empty() and LiveFish.held(Tk, "land:f3") == 0 and int(Tk.count.caught) >= 19:
				last[kind] = t
				break
	print("L3: the hour the last fish reaches the store house: anchored %.2f, ramps %.2f, a dock beside the store %.2f" % [float(last.get("anchor", 99)), float(last.get("ramp", 99)), float(last.get("berth", 99))])
	ok(float(last.get("berth", 99)) < float(last.get("ramp", 99)) and float(last.get("ramp", 99)) < float(last.get("anchor", 99)), "the dock beside the store house is clearly the quickest, anchoring the slowest")
	var pick := LiveFish.pick_parking([{"kind": "anchor", "eff": 300.0, "row": 0.75}, {"kind": "ramp", "eff": 220.0, "row": 0.0}, {"kind": "berth", "eff": 25.0, "row": 0.0}, {"kind": "berth", "eff": INF, "row": 0.0}])
	ok(str(pick.kind) == "berth" and float(pick.eff) == 25.0, "the game picks the quickest spot to the drop-off: the berth")
	ok(str(LiveFish.pick_parking([{"kind": "anchor", "eff": 60.0, "row": 0.75}, {"kind": "ramp", "eff": 3000.0, "row": 0.0}]).kind) == "anchor", "a ramp far from the store loses to anchoring near it")
	# House card run HC5 (decision 12): a family eats what will spoil soonest and keeps the longest lasting as its spare
	var nt_was := NewTime.on
	NewTime.ready()
	NewTime.on = true
	var keep_fish := Keeping.keeps("fish")
	var keep_lemons := Keeping.keeps("lemons")
	ok(keep_lemons < 0 and keep_fish == 1, "with the new time lemons never spoil and fish keeps one sunrise (%d, %d)" % [keep_lemons, keep_fish])
	var TE := LiveFish.blank(10)
	TE.larder["h/0"] = [[1, 10, "lemons"], [1, 10, "fish"]]       # both bought today; the family has eaten fish lately, so its variety wants lemons
	TE["ate_log"] = {"h/0": ["fish", "fish"]}
	ok(LiveFish.soonest_food(TE, "h/0") == "fish", "fresh fish and lemons in the larder: the fish is eaten first, though variety asks for lemons")
	LiveFish.sunrise_meal(TE)
	ok(str(TE.ate_food.get("h/0", "")) == "fish" and LiveFish._larder_n(TE, "h/0") == 1 and LiveFish.food_of(TE.larder["h/0"][0]) == "lemons", "after the meal the lemons are the spare")
	ok(int(TE.count.spoiled) == 0 and TE.fed.has("h/0"), "nothing was thrown away, and the family is fed")
	TE.larder["h/1"] = [[1, 1, "lemons"], [1, 10, "fish"]]
	ok(LiveFish.soonest_food(TE, "h/1") == "fish", "O8: however old the lemons are, the fish goes first")
	TE.larder["h/2"] = [[1, 9, "fish"], [1, 10, "fish"]]
	LiveFish.sunrise_meal(TE)
	ok(int(TE.larder["h/2"][0][1]) == 10, "two crates of one food: the older one is eaten")
	NewTime.on = false
	var TO := LiveFish.blank(10)
	TO.larder["h/0"] = [[1, 9], [1, 10]]
	ok(LiveFish.soonest_food(TO, "h/0") == "fish", "old time: fish is the only food, the oldest first (unchanged)")
	NewTime.on = nt_was
	print("%d checks, %d failed" % [checks, fails])
	quit(1 if fails else 0)
