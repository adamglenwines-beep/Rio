extends SceneTree
## Tests for how long a boat takes to berth, and no fish before that (Y2: scripts/berthing.gd, data/berthing.json). Run from the repo root:
##   godot --headless --path godot -s tests/berthing_test.gd

var fails := 0
var checks := 0


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("FAIL: ", what)


func _init() -> void:
	NewTime.ready()
	NewTime.on = true
	RealCarry.ready()
	RealCarry.on = true
	LiveFish.ready()
	_kinds()
	_hours()
	_town()
	_boats()
	_words()
	print("%d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)


## What Adam asked for, and which place is which.
func _kinds() -> void:
	for q in [["pier", 0.0], ["quay", 9.5], ["ramp", 16.0], ["beach", 20.0], ["buoy", 0.0], ["", 0.0]]:
		ok(is_equal_approx(Berthing.seconds(q[0]), q[1]), "%s takes %s s" % q)
	for q in [["quay:3", "quay"], ["dock@(1, 2)", "pier"], ["pier@(1, 2)", "pier"]]:
		ok(Berthing.kind({"how": "deck", "id": {"how": "deck", "host": q[0]}}) == q[1], "a deck of %s is a %s" % q)
	for k in ["ramp", "beach", "buoy"]:
		ok(Berthing.kind({"how": k}) == k, "a %s is a %s" % [k, k])
	ok(Berthing.kind({}) == "", "no place")
	# a house with several boats: its catch lands in one, when the last of them has berthed
	for q in [[["beach"], 20.0], [["pier", "beach"], 11.0], [["beach", "pier"], 20.0], [["pier", "pier", "beach"], 2.0], [["pier", "pier", "pier", "beach"], 0.0], [[], 0.0]]:
		ok(is_equal_approx(Berthing.wait(q[0], 9.0), q[1]), "boats at %s: %s s" % q)


## The seconds as hours of the island's clock: the same seconds at any hour, also past dusk and past midnight.
func _hours() -> void:
	for h in [6.5, 7.0, 9.0, 10.5, 18.15, 18.2, 23.9, 24.2, 30.9]:
		for k in ["pier", "quay", "ramp", "beach"]:
			var s := Berthing.seconds(k)
			var a := Berthing.ashore(h, s)
			ok(absf(NewTime.real_at(a) - NewTime.real_at(h) - s) < 0.0001, "%s at %.2f: %.1f s later" % [k, h, s])
	ok(Berthing.ashore(9.3, 0.0) == 9.3, "at a pier: the very same hour")


func _plan(kinds: Array) -> Dictionary:
	var P := {"landings": [], "links": [], "places": ["stall"], "shops": {}, "fallback": {}}
	for i in kinds.size():
		var L := {"house": "h%d" % i, "at": Vector2(i, 0), "n": 6, "own": [], "salted": 0, "to": "stall", "park": kinds[i], "row": 0.25, "eff": 40.0, "hour": 9.0 + i * 0.1}
		L["ashore"] = Berthing.ashore(float(L.hour) + 0.25, Berthing.seconds(kinds[i]))
		P.landings.append(L)
	return P


## A town's morning: no fish before its boat has berthed, all of it at once then, and the same whether the day goes in small steps or in one.
func _town() -> void:
	var kinds := ["pier", "quay", "ramp", "beach"]
	var ends := []
	for step in [0.001, 0.05, 0.7, 12.0]:                      # (a faster game takes bigger steps)
		var T := LiveFish.blank(1)
		LiveFish.new_day(T, 1, _plan(kinds))
		if T.plan.is_empty() or T.plan.get("landings", []).is_empty():
			LiveFish.set_plan(T, _plan(kinds))
		var came := {}
		var h := 7.0
		while h < 19.0:
			h += step
			LiveFish.advance(T, h)
			for L in T.plan.landings:
				if bool(L.get("landed", false)) and not came.has(L.house):
					came[L.house] = h
				if h < LiveFish.lands(L) - 0.0001:
					ok(not bool(L.get("landed", false)) and LiveFish.held(T, "land:" + str(L.house)) == 0, "%s: no fish before it has berthed (%.3f)" % [L.park, h])
		ok(came.size() == 4, "all four landed")
		if step < 0.01:
			for i in 4:
				var late := NewTime.real_at(came["h%d" % i]) - NewTime.real_at(9.25 + i * 0.1)
				ok(absf(late - Berthing.seconds(kinds[i])) < 0.1, "%s: ashore %.2f s after it arrived" % [kinds[i], late])
		ends.append([T.count, T.places, T.loads.size()])
		ok(bool(LiveFish.balance(T).ok), "no fish lost or made")
	for e in ends:
		ok(str(e) == str(ends[0]), "the same evening however the day was cut: %s, %s" % [e, ends[0]])
	# a plan made again in the middle of a berthing (a new lane, another berth, a load): not twice, not sooner
	var T := LiveFish.blank(1)
	LiveFish.new_day(T, 1, _plan(["beach"]))
	LiveFish.set_plan(T, _plan(["beach"]))
	LiveFish.advance(T, 9.3)
	ok(LiveFish.held(T, "land:h0") == 0, "ten seconds in: nothing yet")
	var U: Dictionary = str_to_var(var_to_str(T))
	LiveFish.set_plan(U, _plan(["beach"]))
	for X in [T, U]:
		LiveFish.advance(X, 18.0)
		ok(int(X.count.caught) == 6, "saved and loaded in the middle: the catch once, %d" % int(X.count.caught))
	ok(str(T.count) == str(U.count), "and the same evening: %s, %s" % [T.count, U.count])


## The boats' hours (FishTrips): home when the fish is ashore, at its place `berth` seconds sooner, and before that nothing is cut short.
func _boats() -> void:
	BeachHaul.ready()
	for lands: float in [120.0, 150.0, 200.0, 260.0]:
		for metres: float in [40.0, 75.0]:
			for k in ["pier", "quay", "ramp", "beach"]:
				var s := Berthing.seconds(k)
				var slides: bool = k in ["ramp", "beach"]
				var D := FishTrips.day(lands + s, metres, 5, 0, slides, 19.0 if slides else 0.0, s + 3.5 if slides else -1.0, 0.0 if slides else s)
				var was := FishTrips.day(lands, metres, 5, 0, slides, 19.0 if slides else 0.0)
				var says := "%s, %d m, arrives at %d s: %s" % [k, metres, lands, D]
				ok(not D.is_empty() and absf(float(D.home) - lands - s) < 0.001, "home when its fish is ashore; " + says)
				if D.is_empty():
					continue
				ok(absf(float(D.home) - float(D.rests) - float(D.up) - lands + (3.5 if slides else 0.0)) < 0.001, "it arrives at its second; " + says)
				ok(float(D.leave) >= -0.001 and float(D.there) > float(D.leave) and float(D.start) > float(D.there) and float(D.home) > float(D.start), "one after the other; " + says)
				ok(float(D.there) - float(D.leave) > 0.0 and absf(float(D.slide) - float(was.slide)) < (20.0 * 0.2 + 0.001 if slides else 0.001), "the morning as before; " + says)
				var S := FishTrips.sail(D, 720.0, {"drift_turn": 0.1, "out_from": 0.0, "out_to": 0.0, "back_from": 0.0, "back_to": 0.0})
				ok(absf(float(S.back_to) * 720.0 - float(D.home) + float(D.rests)) < 0.001, "it is at its place then; " + says)
				if slides:
					ok(absf(float(S.up_share) * (float(S.back_to) - float(S.back_from)) * 720.0 - s - 3.5) < 0.001, "all its seconds on land; " + says)
					ok(float(BoatRoutes.ramp((lands - 3.6) / 720.0, S).u) == 1.0 and float(BoatRoutes.ramp((lands + 0.5) / 720.0, S).u) < 1.0, "afloat before, on land after; " + says)


func _words() -> void:
	for k in ["dock", "pier", "quay", "slipway", "beach"]:
		var t := Berthing.words(k)
		ok(t != "" and not t.contains("%"), "a line for a %s: %s" % [k, t])
		print("  %s: %s" % [k, t])
	ok(Berthing.words("quay").contains("9.5") and Berthing.words("quay").contains("20"), "the quay's line has the rule's own numbers")
	ok(Berthing.words("market") == "", "none for a market")
