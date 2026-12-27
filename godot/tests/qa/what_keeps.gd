extends RefCounted
## O8, O9 (28 Dec 2026): a saved town played on by the game's own rules, a day a line: coin, families, levels, who went hungry, what lies of each good, what spoiled, and which makers rest.
## The live count is checked to the last crate, and how long its longest list of crates is.
##   godot --headless --path godot -- --play --plotdraw --askplots --qasave=late --qa=res://tests/qa/what_keeps.gd [--days=10] [--steps=240]
const QA := preload("res://tests/qa/qa.gd")
const GOODS := ["fish", "anchovies", "tuna", "shellfish", "lemons", "bread", "salted_fish", "wine", "oil", "pottery", "clothing", "wood"]


func run(m) -> void:
	var f: PlotField = m.field
	Play.ready()
	Play.cfg["autosave"] = false
	for i in 6:
		await m.get_tree().process_frame
	var slow := 0
	var total := 0
	var bad := 0
	for d in int(QA.arg("days", "10")):
		var d0 := Coin.rent_days
		while Coin.rent_days == d0:
			var t0 := Time.get_ticks_usec()
			f._play_tick(float(Coin.cfg.rent.every_seconds) / float(QA.arg("steps", "240")))
			var took := Time.get_ticks_usec() - t0
			slow = maxi(slow, took)
			total += took
			if took > 2000000:
				print("Keeps:    a slow step on day %d: %d ms" % [d, took / 1000])
		for tid in Towns.ids():
			var b := Towns.book(tid)
			var e: Dictionary = Records.days[tid][-1]
			var w: Dictionary = f.trade_by.get(tid, {})
			var T: Dictionary = LiveFish.towns.get(tid, {})
			var lv := {}
			for h in f.plots.houses:
				if int(h.get("town", 0)) == tid and h.has("pid"):
					var l := f.households.house_level_of(PlotField.house_id(h))
					lv[l] = int(lv.get(l, 0)) + 1
			var keys: Array = lv.keys()
			keys.sort()
			var longest := 0
			var batches := 0
			for k in T.get("places", {}):
				longest = maxi(longest, (T.places[k] as Array).size())
				batches += (T.places[k] as Array).size()
			if not T.is_empty() and not bool(LiveFish.balance(T).ok):
				bad += 1
				print("Keeps: WRONG: the live count of town %d does not add up: %s" % [tid, str(LiveFish.balance(T))])
			if Records.fault(e) != "":
				bad += 1
				print("Keeps: WRONG: %s" % Records.fault(e))
			print("Keeps: day %d town %d: coin %d, level %d, families %d, houses by level %s, hungry %d, crates in %d heaps, longest list %d" % [int(e.day), tid, int(b.purse), int(b.get("level", 1)), Play.families(tid),
				", ".join(keys.map(func(k): return "%d:%d" % [k, lv[k]])), (T.get("hungry", {}) as Dictionary).size(), batches, longest])
			var there: Dictionary = LiveFish.there(T) if not T.is_empty() else {}
			var carried := Keeping.carried(b)
			var parts := PackedStringArray()
			for g in GOODS:
				var E: Dictionary = e.goods.get(Records.day_key(g) if not Records.is_stored(g) else g, {})
				if E.is_empty() or (int(E.made) + int(E.used) + int(E.lost) + int(E.get("in", 0)) == 0 and int(there.get(g, 0)) == 0):
					continue
				parts.append("%s made %d used %d out %d lost %d%s, lies %d" % [g, int(E.made), int(E.used), int(E.by.get("route_out", 0)), int(E.by.get("spoiled", 0)), " in stock %d" % int(E.stock) if Records.is_stored(g) else "", int(there.get(g, 0)) if there.has(g) or g in NewTime.foods() else int(carried.get(g, 0))])
			print("Keeps:    " + "; ".join(parts))
			var rests := {}
			for y in w.get("why", []):
				if str(y.reason) == "enough":
					rests[str(y.good)] = int(rests.get(str(y.good), 0)) + int(y.n)
			if not rests.is_empty():
				print("Keeps:    rest: %s; %s" % [str(rests), str(f._trade_input(tid, f.households_town(), []).get("rest", {}))])
	var ms := 0.0                                              # how long the live day takes: a copy of each town, played through a day three times
	var tr := 0.0
	for k in 3:
		for tid in LiveFish.towns:
			var C: Dictionary = LiveFish.towns[tid].duplicate(true)
			var plan: Dictionary = f.live_plan(tid)
			var t1 := Time.get_ticks_usec()
			LiveFish.new_day(C, int(C.day) + 1, plan)
			LiveFish.advance(C, float(Coin.cfg.day.dawn_hour) + 24.0)
			ms += (Time.get_ticks_usec() - t1) / 3000.0
			var town: Dictionary = f.households_town()
			var svs: Array = town.services.filter(func(s): return int(s.get("town", 0)) == tid)
			t1 = Time.get_ticks_usec()
			Trades.work(f._trade_input(tid, town, svs), f.households)
			tr += (Time.get_ticks_usec() - t1) / 3000.0
	print("Keeps: a live day of all towns %.1f ms, their trades %.1f ms; night work used %d times, work ahead %d" % [ms, tr, f.night_hits, f.ahead_hits])
	print("Keeps: %s; the longest step %.0f ms, all steps %.0f s" % ["PASS" if bad == 0 else "FAIL", slow / 1000.0, total / 1000000.0])
	m.get_tree().quit()
