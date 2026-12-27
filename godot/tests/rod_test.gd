extends SceneTree
## N1 (28 Dec 2026): a fishing family without a boat fishes from the shore with a rod: it feeds itself and one other family, its fish are counted as all others, none lost and none twice,
## also when it gets a boat, or loses it, in the middle of a day; and the man himself: his hands on the rod, no arm longer than it is.
##   godot --headless --path godot -s tests/rod_test.gd

var fails := 0
var checks := 0


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("FAIL: ", what)


func town_of(families: int, boats: int, stall := true) -> Dictionary:
	var pts := []
	var ys := []
	for i in 300:
		pts.append(Vector2(i, 0.0))
		ys.append(0.0)
	var t := {"lanes": [{"pts": pts, "ys": ys}], "houses": [{"id": "f", "at": Vector2(10, 4), "y": 0.0, "home_floors": families, "level": families, "function": "fishing", "shore": 5.0}],
		"services": [{"kind": "fish_stall", "at": Vector2(30, -3), "y": 0.0}] if stall else [], "hulls": {"gozzo": boats}}
	for i in 12:
		t.houses.append({"id": "h%d" % i, "at": Vector2(30 + i * 2, 4), "y": 0.0, "home_floors": 1, "function": "home"})
	return t


func trips(w: Dictionary) -> int:
	var n := 0
	for tr in w.trips:
		n += int(tr.n)
	return n


func landing(hid: String, n: int, own: Array, rod := false, hour := 9.5) -> Dictionary:
	var L := {"house": hid + (Angling.MARK if rod else ""), "at": Vector2(5, 0), "n": n, "own": own, "salted": 0, "to": "stall:1", "park": "shore" if rod else "ramp", "row": 0.0, "eff": 60.0, "hour": hour}
	if rod:
		L.merge({"crew": "rod", "men": [{"at": Vector2(5, 0), "dir": Vector2(1, 0), "y": 0.5, "walk": 40.0}]})
	return L


func plan(landings: Array, shops := 2) -> Dictionary:
	var S := []
	for i in shops:
		S.append({"fam": "h%d/0" % i, "stall": "stall:1", "eff": 50.0 + i * 5.0, "first": true})
	return {"landings": landings, "links": [], "shoppers": S, "carriers": {"mule": 0, "cart": 0, "porter": 2}, "places": ["stall:1"], "fallback": {}}


func _initialize() -> void:
	Trades.ready()
	Coin.ready()
	var hh := Households.new()
	# --- the day's sum
	var feeds := int(Trades.cfg.trades.fishing.rod.feeds)
	ok(feeds == 1, "one other family (Adam)")
	var w: Dictionary = Trades.work(town_of(1, 0), hh)
	ok(trips(w) == 1 and int(w.goods.fish.caught) == 2 and w.boats.is_empty(), "no boat: 2 caught, 1 carried to the stall, no boat at sea (%d, %d)" % [int(w.goods.fish.caught), trips(w)])
	ok(int(w.idle.get("fishing", 0)) == 0, "and the family is not idle")
	ok((w.supplied.food as Dictionary).has("f/0") and (w.supplied.food as Dictionary).size() == 2, "it feeds itself and one other family (%d)" % (w.supplied.food as Dictionary).size())
	ok(w.why.any(func(q): return str(q.reason) == "no_hull" and bool(q.get("soft", false))), "the town's list says that it has no boat, as something it could do better")
	var wb: Dictionary = Trades.work(town_of(1, 1), hh)
	ok(trips(wb) == 5 and not wb.has("rods") and int(wb.boats.f) == 1, "with a boat it rows again: 5 to the stall")
	var w2: Dictionary = Trades.work(town_of(2, 1), hh)
	ok(trips(w2) == 6 and int(w2.boats.f) == 1 and int(w2.rods.f.n) == 1, "two families, one boat: 5 and 1 (%d)" % trips(w2))
	var ws: Dictionary = Trades.work(town_of(2, 0), hh)
	ok(trips(ws) == 2 and int(ws.rods.f.n) == 2, "two families, no boat: 1 and 1")
	Trades.rod_off = true
	var wo: Dictionary = Trades.work(town_of(1, 0), hh)
	ok(trips(wo) == 0 and int(wo.idle.fishing) == 1, "--norod: idle, as before")
	Trades.rod_off = false
	# --- the live fish, 20 days
	for real in [false, true]:
		NewTime.ready()
		RealCarry.ready()
		NewTime.on = real
		RealCarry.on = real
		var T := LiveFish.blank(0)
		var carried := 0
		for d in 20:
			LiveFish.new_day(T, d + 1, plan([landing("f", 1, ["f/0"], true)], 1))
			var t := 6.0
			var out := false
			while t < 30.0:
				t += 0.05
				LiveFish.advance(T, minf(t, 30.0 if real else 24.0))
				for ld in T.loads:
					if str(ld.from) == "land:f#rod" and not out:
						out = true
						carried += int(ld.n)
						ok(str(ld.who) == "person" and str(ld.carrier) == "p1:f#rod", "he carries it himself") if d == 0 else null
		var b := LiveFish.balance(T)
		ok(bool(b.ok), "20 days with a rod%s: every fish counted: in %d, out %d (%s)" % [" (real carrying)" if real else "", int(b.in), int(b.out), str(b.where)])
		ok(int(T.count.caught) == 40 and carried == 20, "2 a day, 1 of them carried (%d, %d)" % [int(T.count.caught), carried])
	# --- a boat comes in the middle of the day, and goes again
	for case in [["before its fish is ashore", 8.0, 6], ["after it", 11.0, 2]]:
		var T := LiveFish.blank(0)
		LiveFish.new_day(T, 1, plan([landing("f", 1, ["f/0"], true)]))
		LiveFish.advance(T, case[1])
		LiveFish.set_plan(T, plan([landing("f", 5, ["f/0"])]))
		LiveFish.advance(T, 29.0)
		ok(int(T.count.caught) == int(case[2]) and bool(LiveFish.balance(T).ok), "a boat %s: %d caught that day, not both (%d)" % [case[0], case[2], int(T.count.caught)])
		LiveFish.new_day(T, 2, plan([landing("f", 5, ["f/0"])]))
		LiveFish.advance(T, 11.0)
		LiveFish.set_plan(T, plan([landing("f", 1, ["f/0"], true)]))
		LiveFish.advance(T, 29.0)
		ok(int(T.count.caught) == int(case[2]) + 6 and bool(LiveFish.balance(T).ok), "the boat is gone after it landed: no second catch with the rod (%d)" % int(T.count.caught))
		ok(LiveFish.held(T, "land:f") == 0, "and nothing is left lying where the boat was")
	var Tw := LiveFish.blank(0)                                # what waits at the shore goes with the boat's landing
	var far := landing("f", 4, ["f/0"], true)
	far.eff = INF
	LiveFish.new_day(Tw, 1, plan([far]))
	LiveFish.advance(Tw, 10.0)
	ok(LiveFish.held(Tw, "land:f#rod") == 4, "no way to the stall: his fish waits beside him")
	LiveFish.set_plan(Tw, plan([landing("f", 5, ["f/0"])]))
	LiveFish.advance(Tw, 29.0)
	ok(LiveFish.held(Tw, "land:f#rod") == 0 and LiveFish.held(Tw, "land:f") == 0 and int(Tw.count.caught) == 5 and bool(LiveFish.balance(Tw).ok), "then it goes with the house's other landing, once")
	var Tm := LiveFish.blank(0)                                # two families, one boat, a second boat at noon
	LiveFish.new_day(Tm, 1, plan([landing("f", 5, ["f/0"]), landing("f", 1, ["f/1"], true)]))
	LiveFish.advance(Tm, 12.0)
	LiveFish.set_plan(Tm, plan([landing("f", 10, ["f/0", "f/1"])]))
	LiveFish.advance(Tm, 29.0)
	ok(int(Tm.count.caught) == 8 and bool(LiveFish.balance(Tm).ok), "two families, a second boat at noon: 6 and 2, no more that day (%d)" % int(Tm.count.caught))
	for at_hour in [8.0, 9.6, 12.0]:                           # saved and loaded: before he lands it, while he carries it, and after
		var Ts := LiveFish.blank(0)
		LiveFish.new_day(Ts, 1, plan([landing("f", 1, ["f/0"], true)]))
		LiveFish.advance(Ts, at_hour)
		var was_all := LiveFish.towns
		LiveFish.towns = {0: Ts}
		var saved = str_to_var(var_to_str(LiveFish.to_save()))
		LiveFish.towns = {}
		LiveFish.from_save(saved)
		var Tl: Dictionary = LiveFish.towns.values()[0]
		LiveFish.set_plan(Tl, plan([landing("f", 1, ["f/0"], true)]))
		LiveFish.advance(Tl, 29.0)
		ok(int(Tl.count.caught) == 2 and bool(LiveFish.balance(Tl).ok), "saved and loaded at %.1f: 2 that day, all counted (%d)" % [at_hour, int(Tl.count.caught)])
		LiveFish.towns = was_all
	# --- his day
	var L := landing("f", 1, ["f/0"], true)
	var H := Angling.hours(L, 0)
	ok(H.leaves >= float(Coin.cfg.day.dawn_hour) and H.there < 9.0 and H.until > 12.0, "out after dawn, there before the boats come home: %s" % str(H))
	var states := []
	var TD := LiveFish.blank(0)
	LiveFish.new_day(TD, 1, plan([L]))
	var t := 6.0
	while t < 20.0:
		LiveFish.advance(TD, t)
		var s := str(Angling.now(TD, TD.plan.landings[0], 0, t).does)
		if states.is_empty() or states[-1] != s:
			states.append(s)
		t += 0.02
	ok(states == ["home", "out", "fishing", "carrying", "fishing", "back", "home"], "his day in order: %s" % str(states))
	ok(LiveFish.aboard(L, 9.0) == 0, "no number over the sea for him: his fish is there when it is landed")
	ok(Angling.looks("p1:f#rod").look == Angling.looks("p1:f#rod").look and Angling.looks("p1:f").is_empty(), "the same clothes on the way; everybody else as before")
	# --- how he moves
	TossShow.ready()
	RodPose.make(TossShow.way(true))
	var J: Dictionary = RodPose.cfg.figure.joints
	var worst := 0.0
	var apart := 0.0
	var step := 0.0
	var last := Vector3.INF
	for id in ["idle", "cast", "catch"]:
		var K: Array = RodPose.cfg.poses[id]
		last = Vector3.INF
		for i in 80:
			var p := RodPose._between(K, float(K[-1].t) * i / 79.0)
			var M := RodPose._pose(p)
			for side in 2:
				var el := RodPose._joint(J, 18 + side)
				var wr := RodPose._joint(J, 20 + side)
				worst = maxf(worst, ((M.bones[13 + side] as Transform3D) * el).distance_to((M.bones[18 + side] as Transform3D) * el))
				worst = maxf(worst, ((M.bones[18 + side] as Transform3D) * wr).distance_to((M.bones[20 + side] as Transform3D) * wr))
				var fist: Vector3 = (M.bones[20 + side] as Transform3D) * (wr + (RodPose._fist["mid%d" % (20 + side)] as Vector3))
				if side == 1 or float(p.left) > 0.99:
					apart = maxf(apart, Geometry3D.get_closest_point_to_segment_uncapped(fist, M.has.butt, (M.has.butt as Vector3) + M.has.dir).distance_to(fist))
			if last != Vector3.INF:
				step = maxf(step, last.angle_to(M.has.dir))
			last = M.has.dir
	ok(worst < 0.002, "his arms hold together at elbow and wrist (%.4f m)" % worst)
	ok(apart < 0.03, "both fists stay on the rod (%.3f m)" % apart)
	ok(step < 0.25, "the rod does not jump (%.3f)" % step)
	ok(RodPose.bones.get_height() == RodPose.rows.size() + 1, "a row for each pose, and his bones at rest above them")
	print("%d checks, %d failed" % [checks, fails])
	quit(1 if fails else 0)
