extends SceneTree
## T0/T3 (roofs and shadows run): test towns run through the live fish rules alone (scripts/live_fish.gd), 30 days each,
## with the new time off and on. Claude's picks for the layouts (effort = metres along lanes + 8 x metres climbed;
## every family within the food reach of 220):
##  small: 20 families (4 fishing houses of one family), a stall by the harbour, no store house;
##  big:   60 families (12 fishing houses), 2 store houses, 3 stalls up to 150 effort from them, 2 mules, 1 cart, 2 porters;
##  hilly: 30 families (6 fishing houses), a store house at the harbour, a stall 12 m up the hill (steps), 1 mule, 2 porters;
##  each also with piers 60 m longer (60 more effort from where boats land), and the badly laid out town (a far store
##  house, no mules, one porter).
## Run: godot --headless --path godot --script tools/t_towns.gd [-- --newtime]

func _town(kind: String, pier_extra: float) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(kind)
	var P := {"landings": [], "links": [], "shoppers": [], "carriers": {}, "places": []}
	var fishing := 0
	var stalls := []
	match kind:
		"small":
			fishing = 4
			stalls = ["stall:0"]
			P.places = ["stall:0"]
			for i in fishing:
				P.landings.append({"house": "f%d" % i, "at": Vector2.ZERO, "n": 4, "own": ["f%d/0" % i], "to": "stall:0", "eff": 40.0 + pier_extra + rng.randf_range(0, 30), "hour": 0.0})
			P.carriers = {"porter": 0}
		"big":
			fishing = 12
			stalls = ["stall:0", "stall:1", "stall:2"]
			P.places = ["store:0", "store:1"] + stalls
			for i in fishing:
				P.landings.append({"house": "f%d" % i, "at": Vector2.ZERO, "n": 4, "own": ["f%d/0" % i], "to": "store:%d" % (i % 2), "eff": 60.0 + pier_extra + rng.randf_range(0, 60), "hour": 0.0})
			P.links = [{"from": "store:0", "to": "stall:0", "eff": 70.0, "cart": true}, {"from": "store:0", "to": "stall:1", "eff": 150.0, "cart": false},
				{"from": "store:1", "to": "stall:2", "eff": 110.0, "cart": true}]
			P.carriers = {"mule": 2, "cart": 1, "porter": 2}
		"hilly":
			fishing = 6
			stalls = ["stall:0"]
			P.places = ["store:0", "stall:0"]
			for i in fishing:
				P.landings.append({"house": "f%d" % i, "at": Vector2.ZERO, "n": 4, "own": ["f%d/0" % i], "to": "store:0", "eff": 30.0 + pier_extra + rng.randf_range(0, 20), "hour": 0.0})
			P.links = [{"from": "store:0", "to": "stall:0", "eff": 80.0 + 12.0 * 8.0, "cart": false}]
			P.carriers = {"mule": 1, "porter": 2}
		"bad":
			fishing = 5
			stalls = ["stall:0"]
			P.places = ["store:0", "stall:0"]
			for i in fishing:
				P.landings.append({"house": "f%d" % i, "at": Vector2.ZERO, "n": 4, "own": ["f%d/0" % i], "to": "store:0", "eff": 380.0 + pier_extra + rng.randf_range(0, 40), "hour": 0.0})
			P.links = [{"from": "store:0", "to": "stall:0", "eff": 320.0, "cart": false}]
			P.carriers = {"porter": 1}
	if kind == "mixed":                                        # T5: 30 families, three foods: fish, bread and lemons, a stall each
		P.places = ["stall:0", "stall:1", "stall:2"]
		for i in 2:
			P.landings.append({"house": "f%d" % i, "at": Vector2.ZERO, "n": 4, "own": ["f%d/0" % i], "to": "stall:0", "eff": 50.0 + pier_extra, "hour": 0.0})
		P.landings.append({"house": "baker#bread", "at": Vector2.ZERO, "n": 11, "own": [], "to": "stall:1", "eff": 40.0, "hour": 7.5, "good": "bread"})
		P.landings.append({"house": "grower#lemons", "at": Vector2.ZERO, "n": 9, "own": [], "to": "stall:2", "eff": 120.0, "hour": 9.5, "good": "lemons"})
		P.carriers = {"porter": 0}
		for i in 28:
			P.shoppers.append({"fam": "h%d/0" % i, "stall": "stall:0", "eff": 60.0, "first": true,
				"options": [{"stall": "stall:0", "eff": rng.randf_range(40.0, 160.0), "good": "fish"}, {"stall": "stall:1", "eff": rng.randf_range(40.0, 160.0), "good": "bread"},
					{"stall": "stall:2", "eff": rng.randf_range(40.0, 160.0), "good": "lemons"}]})
		return P
	var fam_total := 0
	for L in P.landings:
		fam_total += int(L.n)
	for i in fam_total:
		var st: String = stalls[i % stalls.size()]
		if kind == "big":                                      # each stall's shoppers match what reaches it: 12, 12 and 24
			st = "stall:0" if i < 12 else ("stall:1" if i < 24 else "stall:2")
		P.shoppers.append({"fam": "h%d/0" % i, "stall": st, "eff": rng.randf_range(30.0, 200.0), "first": true})
	return P


func _run(kind: String, pier_extra: float) -> Dictionary:
	var P := _town(kind, pier_extra)
	LiveFish.ready()
	Coin.ready()
	var h_from := float(NewTime.cfg.landing.from) if NewTime.on else float(LiveFish.cfg.home_from)
	var h_to := float(NewTime.cfg.landing.to) if NewTime.on else float(LiveFish.cfg.home_to)
	for i in P.landings.size():
		if not P.landings[i].has("good"):
			P.landings[i].hour = h_from + (h_to - h_from) * float(i) / maxf(1.0, P.landings.size() - 1.0)
	if RealCarry.on:                                          # RC4: the town's mules are given to its store houses, one each in turn; the rest is the porters'
		var stores: Array = P.places.filter(func(p): return str(p).begins_with("store"))
		var given := {}
		for i in (int(P.carriers.get("mule", 0)) if not stores.is_empty() else 0):
			var st: String = stores[i % stores.size()]
			given[st] = int(given.get(st, 0)) + 1
		for li in P.links:
			li["mules"] = int(given.get(str(li.from), 0))
			li["goods"] = ["fish"]
	var T := LiveFish.blank(1)
	var fams: int = P.shoppers.size() + P.landings.size()
	var r := {"fed": 0, "spare": 0, "hungry": 0, "spoiled": 0, "first_stall": [], "most_loads": 0, "trips": {}, "days": 30, "families": fams}
	var dawn := float(Coin.cfg.day.dawn_hour)
	var t0 := Time.get_ticks_usec()
	for d in range(1, 32):
		LiveFish.new_day(T, d, P)
		if NewTime.on and d > 1:                                   # the meal at this sunrise: counts for the day before
			r.fed += (T.fed as Dictionary).size()
			r.spare += (T.get("spare", {}) as Dictionary).size()
			r.hungry += (T.get("hungry", {}) as Dictionary).size()
			if "--why" in OS.get_cmdline_user_args() and kind == "hilly" and pier_extra == 0.0 and d < 8:
				var sp: Array = (T.get("spare", {}) as Dictionary).keys()
				print("  day ", d, " spare ", sp.size(), " e.g. ", sp.slice(0, 4), " larders ", T.larder.get(sp[0] if not sp.is_empty() else "", []), " shoppers out ", (T.loads as Array).filter(func(l): return str(l.who) == "shopper").size())
		if d == 31:
			break
		var first := -1.0
		var h := dawn
		while h < dawn + 24.0:
			h += 1.0 / 12.0
			LiveFish.advance(T, h)
			r.most_loads = maxi(int(r.most_loads), (T.loads as Array).size())
			for ld in T.loads:
				var c := str(ld.carrier).get_slice(":", 0)
				var key := "%s:%d" % [ld.carrier, int(ld.id)]
				if not r.trips.has(key):
					r.trips[key] = c
			if first < 0.0:
				for st in P.places:
					if str(st).begins_with("stall") and LiveFish.held(T, str(st)) > 0:
						first = h
		if first >= 0.0:
			r.first_stall.append(fposmod(first, 24.0))
		if not NewTime.on:
			r.fed += (T.fed as Dictionary).size()
			r.hungry += fams - (T.fed as Dictionary).size()
	r.spoiled = int(T.count.spoiled)
	if kind == "mixed":
		var kinds := {}
		for f in T.get("ate_log", {}):
			var lg: Array = T.ate_log[f]
			var u := {}
			for g in lg:
				u[g] = true
			kinds[u.size()] = int(kinds.get(u.size(), 0)) + 1
		for f in ["h0/0", "h1/0", "h5/0", "h9/0"]:
			print("   ", f, " ate ", T.ate_log.get(f, []), " larder ", T.larder.get(f, []))
		print("  mixed: families by how many kinds they ate over their last 3 sunrises: ", kinds)
	if "--why" in OS.get_cmdline_user_args():
		print("  ", kind, " spoiled at ", T.get("spoiled_at", {}), "; held now ", LiveFish.where(T))
	r.balance = LiveFish.balance(T).ok
	r.ms_day = (Time.get_ticks_usec() - t0) / 30000.0
	var per := {}
	for k in r.trips:
		per[r.trips[k]] = int(per.get(r.trips[k], 0)) + 1
	var carriers := {"p1": P.landings.size(), "p2": P.shoppers.size(), "mule": int(P.carriers.get("mule", 0)), "cart": int(P.carriers.get("cart", 0)), "porter": int(P.carriers.get("porter", 0))}
	var tpc := {}
	for c in per:
		tpc[c] = snappedf(float(per[c]) / 30.0 / maxf(1.0, float(carriers.get(c, 1))), 0.01)
	r.trips_per_carrier = tpc
	return r


func _init():
	RealCarry.apply()                                         # Real carrying as its data and flags say (--norealcarry: the towns as they were)
	if "--newtime" in OS.get_cmdline_user_args():
		NewTime.on = true
	print("| town | families | fed (of family-days) | eating the spare | hungry | spoiled | first crate on a stall | trips a carrier a day | most loads out | ms a day | every crate counted |")
	print("|---|---|---|---|---|---|---|---|---|---|---|")
	for kind in ["small", "big", "hilly", "bad"] + (["mixed"] if NewTime.all_live() else []):
		for extra in ([0.0, 60.0] if kind != "bad" else [0.0]):
			var r := _run(kind, extra)
			var fs: Array = r.first_stall
			var avg := 0.0
			for x in fs:
				avg += float(x)
			avg = avg / maxf(1.0, fs.size())
			print("| %s%s | %d | %d of %d | %d | %d | %d | %s | %s | %d | %.2f | %s |" % [kind, " (+60 m piers)" if extra > 0.0 else "", int(r.families), int(r.fed), int(r.families) * 30,
				int(r.spare), int(r.hungry), int(r.spoiled), ("%02d:%02d" % [int(avg), int(fmod(avg, 1.0) * 60.0)]) if not fs.is_empty() else "never", str(r.trips_per_carrier), int(r.most_loads), float(r.ms_day), "yes" if r.balance else "NO"])
	quit()
