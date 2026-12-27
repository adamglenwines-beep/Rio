extends RefCounted
## O5 (28 Dec 2026): what becomes of every food, day by day: a saved town is played on by the game's own rules, and what the records say of each food carried
## live is laid beside what the day's sum had expected. The count is checked to the last crate, for each food and each day.
##   godot --headless --path godot -- --play --plotdraw --askplots --qasave=late --qa=res://tests/qa/spoiled.gd [--days=4] [--steps=240]
## Ends with "Spoiled: PASS" or "Spoiled: FAIL".
const QA := preload("res://tests/qa/qa.gd")


func run(m) -> void:
	var f: PlotField = m.field
	Play.ready()
	Play.cfg["autosave"] = false
	for i in 6:
		await m.get_tree().process_frame
	var bad := 0
	var checked := 0
	var spoiled := {}                                          # what the records say in all, and what the live count itself says
	var before := {}
	var records := 0
	for tid in LiveFish.towns:
		before[tid] = crates(LiveFish.towns[tid])
	for d in int(QA.arg("days", "4")):
		var d0 := Coin.rent_days
		var sums := {}
		while Coin.rent_days == d0:
			for tid in Towns.ids():
				sums[tid] = (f.trade_by.get(tid, {}) as Dictionary).get("goods", {})
			f._play_tick(float(Coin.cfg.rent.every_seconds) / float(QA.arg("steps", "240")))
		for tid in Towns.ids():
			var e: Dictionary = Records.days[tid][-1]
			var odd := Records.fault(e)
			checked += 1
			if odd != "" or not e.has("live"):
				bad += 1
				print("Spoiled: WRONG: town %d: %s" % [tid, odd if odd != "" else "the day was not taken from the live count"])
			for g in NewTime.foods():
				if not e.goods.has(g):
					continue
				var E: Dictionary = e.goods[g]
				if bool(Trades.cfg.goods[g].get("kept", false)):
					continue
				if (e.get("live", []) as Array).has(g):                 # (a food that no stall sells is carried by nobody: the sum's own number stands)
					records += int(E.by.get("spoiled", 0))
				spoiled[g] = int(spoiled.get(g, 0)) + int(E.by.get("spoiled", 0))
				var S: Dictionary = sums[tid].get(g, {})
				print("Spoiled: day %d town %d %s: %s; the sum had made %d own %d sold %d set aside %d left %d no stall %d in store %d" % [int(e.day), tid, g, str(E.by), int(S.get("caught", 0)), int(S.get("own", 0)), int(S.get("sold", 0)),
					int(S.get("set_aside", 0)), int(S.get("left", 0)), int(S.get("no_stall", 0)), int(S.get("in_store", 0))])
	var live := 0
	for tid in LiveFish.towns:
		live += crates(LiveFish.towns[tid]) - int(before.get(tid, 0))
	print("Spoiled: in all %s = %d; the live count says %d" % [str(spoiled), records, live])
	print("Spoiled: %s (%d days of towns)" % ["PASS" if bad == 0 and records == live and checked > 0 else "FAIL", checked])
	m.get_tree().quit()


## What spoiled since the count by food began (salted fish left out: the records take it from the stock).
func crates(T: Dictionary) -> int:
	var n := 0
	for g in T.get("spoiled_food", {}):
		n += int(T.spoiled_food[g]) if g != "salted_fish" else 0
	return n
