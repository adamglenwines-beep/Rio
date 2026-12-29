extends RefCounted
## FOOD1 (29 Dec 2026): what the families of a saved town eat over some days: what was made, eaten, sold and what spoiled, who goes hungry, who has 2 or 3 kinds of food and a delicacy (the families that make
## food apart from the others), and how many families there are at each level. --old: with the rule of before, to compare.
##   godot --headless --path godot -- --play --plotdraw --askplots --qasave=late --qa=res://tests/qa/food_days.gd [--days=8] [--steps=240] [--old]
const QA := preload("res://tests/qa/qa.gd")
var f: PlotField


func run(m) -> void:
	f = m.field
	Play.ready()
	Play.cfg["autosave"] = false
	OwnFood.on = not OS.get_cmdline_user_args().has("--old")
	for i in 6:
		await m.get_tree().process_frame
	f.refresh(false)
	told("day 0")
	var step := float(Coin.cfg.rent.every_seconds) / float(QA.arg("steps", "240"))
	var sum := {}
	var parts := {}
	var ticks := PackedInt64Array()                             # (what the days cost the processor, a tick at a time)
	var each := {}                                              # "town reason" -> [each day]
	for d in int(QA.arg("days", "8")):
		var d0 := Coin.rent_days
		while Coin.rent_days == d0:
			FreezeLog._parts.clear()
			var t0 := Time.get_ticks_usec()
			f._play_tick(step)
			ticks.append(Time.get_ticks_usec() - t0)
			for k in FreezeLog._parts:
				parts[k] = int(parts.get(k, 0)) + int(FreezeLog._parts[k])
			if QA.arg("heavy", "") != "" and ticks[-1] > 30000:    # --heavy=1: which ticks are the dear ones, and the parts of the game they went to
				var P := FreezeLog._parts.keys().filter(func(k): return int(FreezeLog._parts[k]) > 8000).map(func(k): return "%s %d" % [k, int(FreezeLog._parts[k]) / 1000])
				print("Food tick: day %d, %.0f ms: %s" % [d, ticks[-1] / 1000.0, ", ".join(PackedStringArray(P))])
		for tid in Towns.ids():
			var days: Array = Records.days.get(tid, [])
			for g in (days[-1].goods if not days.is_empty() else {}):
				if NewTime.foods().has(g):
					for k in days[-1].goods[g].by:
						var key := "%d %s" % [tid, k]
						sum[key] = float(sum.get(key, 0.0)) + float(days[-1].goods[g].by[k])
						var a: Array = each.get_or_add(key, [])
						a.resize(d + 1)
						a[d] = int(a[d] if a[d] != null else 0) + int(days[-1].goods[g].by[k])
						if k in ["spoiled", "bought", "made"]:
							var b: Array = each.get_or_add("%d %s %s" % [tid, k, g], [])
							b.resize(d + 1)
							b[d] = int(days[-1].goods[g].by[k])
		told("day %d" % (d + 1))
	print("Food parts, ms in all: ", ", ".join(PackedStringArray(parts.keys().filter(func(k): return parts[k] > 20000).map(func(k): return "%s %d" % [k, parts[k] / 1000]))))
	ticks.sort()
	var ms := 0.0
	for t in ticks:
		ms += t / 1000.0
	print("Food ticks: %d of them, %.0f ms in all, half below %.2f ms, 99 of 100 below %.2f, the longest %.1f" % [ticks.size(), ms, ticks[ticks.size() / 2] / 1000.0, ticks[ticks.size() * 99 / 100] / 1000.0, ticks[-1] / 1000.0])
	for tid in Towns.ids():
		var T: Dictionary = LiveFish.towns.get(tid, {})
		for S in T.get("plan", {}).get("shoppers", []):
			if S.has("own") and int(S.own.kinds) == 3:
				var ate := {}
				for g in T.ate_log[S.fam]:
					ate[g] = true
				if ate.size() < 3:
					print("Food without a third kind, town %d: %s makes %s, can buy %s, ate %s, has %s" % [tid, S.fam, S.own.goods, S.options.map(func(o): return o.good), T.ate_log[S.fam], T.larder[S.fam]])
	var keys := sum.keys()
	keys.sort()
	print("Food all days (%s): %s" % ["new" if OwnFood.on else "old", ", ".join(PackedStringArray(keys.map(func(k): return "%s %d" % [k, sum[k]])))])
	for k in keys + each.keys().filter(func(q): return not sum.has(q)):
		print("Food each day (%s): %s: %s" % ["new" if OwnFood.on else "old", k, str(each[k])])
	m.get_tree().quit()


func told(when: String) -> void:
	for tid in Towns.ids():
		var T: Dictionary = LiveFish.towns.get(tid, {})
		var own := {}
		for L in T.get("plan", {}).get("landings", []):
			if NewTime.foods().has(str(L.get("good", "fish"))):
				for q in (L.get("own", []) as Array) + (L.get("gave", []) as Array):
					own[q] = true
		var levels := {}
		var n := {}
		for fam in f.fams_by.get(tid, []):
			levels[int(fam.level)] = int(levels.get(int(fam.level), 0)) + 1
			for need in ["food", "food2", "food3", "delicacy"]:
				if fam.needs.has(need):
					var k: String = ("makers " if own.has("%s/%d" % [fam.house, fam.floor]) else "others ") + need
					var a: Array = n.get_or_add(k, [0, 0])
					a[0] += 1 if bool(fam.needs[need].met) else 0
					a[1] += 1
		var ks := n.keys()
		ks.sort()
		var lv := levels.keys()
		lv.sort()
		print("Food %s %s, town %d: levels %s; %s; hungry %d, on the last crate %d; lying %s" % ["new" if OwnFood.on else "old", when, tid, " ".join(PackedStringArray(lv.map(func(l): return "%d:%d" % [l, levels[l]]))),
			", ".join(PackedStringArray(ks.map(func(k): return "%s %d of %d" % [k, n[k][0], n[k][1]]))), (T.get("hungry", {}) as Dictionary).size(), (T.get("spare", {}) as Dictionary).size(), str(LiveFish.there(T))])
