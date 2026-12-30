extends RefCounted
## TUNA1 (30 Dec 2026): weeks of a saved town, one line each: what every tartana landed, and of every food what was made, eaten by its makers, sold, salted and what spoiled; the coin, who went hungry. Run it once as it is
## and once with --notunarun, and compare: the same weeks, but for those of the tuna.
##   godot --headless --path godot -- --play --plotdraw --askplots --qasave=late --qa=res://tests/qa/tuna_year.gd [--days=17] [--steps=240] [--notunarun] [--build: a salting house beside the first fish stall] [--salt=200: so much salt to begin with]
const QA := preload("res://tests/qa/qa.gd")


func run(m) -> void:
	var f: PlotField = m.field
	Play.ready()
	Play.cfg["autosave"] = false
	for i in 6:
		await m.get_tree().process_frame
	if QA.arg("salt", "") != "":
		for tid in Towns.ids():
			Records.note(tid, "salt", "ship_in", int(QA.arg("salt", "0")) - int(Towns.book(tid).stock.get("salt", 0)))
			Towns.book(tid).stock["salt"] = int(QA.arg("salt", "0"))
	if "--build" in OS.get_cmdline_user_args():
		preload("res://tests/qa/salting.gd").new()._build(f)
	f.refresh(false)
	print("Tuna: starts at %s (day %d), mode %s" % [RealCarry.season_words(Records.today), Records.today, TunaRun.mode])
	var bad := 0
	for d in int(QA.arg("days", "17")):
		var d0 := Coin.rent_days
		var day := Records.today
		var landed := {}                                        # house -> what its tartanas were to land, seen at noon
		var said := {}
		while Coin.rent_days == d0:
			f._play_tick(float(Coin.cfg.rent.every_seconds) / float(QA.arg("steps", "240")))
			if Coin.rent_days == d0 and landed.is_empty() and f.live_hour() > 12.0:
				for tid in LiveFish.towns:
					for L in LiveFish.towns[tid].plan.landings:
						if str(L.get("good", "")) == "tuna":
							landed[str(L.house)] = int(L.n)
							var boats := int(Trades.fleet_of("fishing", f.households.house_level_of(str(L.house).get_slice("#", 0)), (f.fam_by_house.get(str(L.house).get_slice("#", 0), []) as Array).size()).get("leudo_sail", 0))
							if int(L.n) != boats * maxi(TunaRun.usual(), TunaRun.each(day)):
								bad += 1
								print("Tuna: WRONG: week %d: %d tartanas land %d" % [day, boats, int(L.n)])
					for w in f.trade_by[tid].why:
						if w.reason == "tuna_run":
							said[str(w.words)] = true
		for tid in Towns.ids():
			var T: Dictionary = LiveFish.towns.get(tid, {})
			var e: Dictionary = Records.days[tid][-1]
			if not bool(LiveFish.balance(T).ok) or Records.fault(e) != "":
				bad += 1
				print("Tuna: WRONG: town %d: %s %s" % [tid, str(LiveFish.balance(T)), Records.fault(e)])
			var o := {}
			for g in NewTime.foods():
				if e.goods.has(g):
					var by: Dictionary = (e.goods[g].by as Dictionary).duplicate()
					by["stock"] = int(e.goods[g].get("stock", 0))
					o[g] = by
			var fed := [0, 0, 0]
			for fam in f.fams_by.get(tid, []):
				for i in 3:
					var k: String = ["food", "food2", "food3"][i]
					if fam.needs.has(k) and not bool(fam.needs[k].met):
						fed[i] += 1
			print("TUNAROW ", JSON.stringify({"week": day, "words": RealCarry.season_words(day), "town": int(tid), "each": TunaRun.each(day), "landed": landed, "goods": o, "salt": int(Towns.book(tid).stock.get("salt", 0)), "coin": int(Towns.book(tid).purse),
				"families": Play.families(tid), "without": fed, "note": T.get("salt_note", {}).get("why", {}), "saved": T.get("salt_note", {}).get("saved", {}), "said": said.keys(), "book": TownBook.entries(tid).filter(func(x): return str(x.kind) == "tuna").map(func(x): return "%d %s" % [int(x.week), x.text])}))
	print("Tuna: %s" % ("PASS" if bad == 0 else "FAIL"))
	m.get_tree().quit()
