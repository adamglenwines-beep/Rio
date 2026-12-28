extends RefCounted
## O15 C++ test: whole days of the real game, picture by picture (start godot with --fixed-fps 30), one word over all that is true of the towns: must be the same with C++ and with the scripts, and with the cheap fixes on and off
const QA := preload("res://tests/qa/qa.gd")
func run(m) -> void:
	var f: PlotField = m.field; var tree: SceneTree = m.get_tree()
	Play.ready(); Play.cfg["autosave"] = false
	PlotField.spread = false; MoversView.on = true
	Growth.speed = "paused"; m.get_viewport().disable_3d = true
	for i in 30: await tree.process_frame
	if QA.has("nosea"): SeaNative.on = false
	print("WORD library %s cheap %s at %s" % [SeaNative.ready(), Cheap.on, Coin.clock])
	Growth.speed = "fastest"; GameClock.owed = 0.0; GameClock._at = 0.0; GameClock._left = -1.0
	var c := HashingContext.new(); c.start(HashingContext.HASH_MD5)
	var n := 0
	for d in int(QA.arg("days", "2")):
		var d0 := Coin.rent_days
		if d == 1:
			for tid in Towns.ids():
				for g in ["stone", "wood", "tiles", "lime"]:
					Stock.put(tid, g, maxi(0, 60 - int(Towns.book(tid).stock.get(g, 0))), "made", "plain" if g == "stone" else null)
				Towns.book(tid).purse = maxi(400, int(Towns.book(tid).purse))
				f.approve_all_upgrades(tid)
		while Coin.rent_days == d0:
			await tree.process_frame
			n += 1
			if n % 10 != 0 and Coin.rent_days == d0: continue
			var all := []
			for tid in LiveFish.towns:
				var T: Dictionary = LiveFish.towns[tid].duplicate()
				for k in ["plan", "changed", "next", "plan_no", "boats_seen", "boats_done", "boat_wish", "half", "shop", "plan_due", "salt_book"]: T.erase(k)
				var ks := T.keys(); ks.sort()
				all.append(ks.map(func(k): return [k, T[k]]))
			for tid in Towns.ids(): all.append([Towns.book(tid).stock, Towns.book(tid).purse])
			all.append(BuildLive.orders); all.append(Routes.list); all.append(Play.homes); all.append(Coin.clock)
			all.append(f.plots.houses.map(func(h): return [h.c, h.kind, h.get("level", 0), h.get("families", 0), h.get("floor_y", 0.0)]))
			c.update(var_to_str(all).to_utf8_buffer())
			if n % 150 == 0: print("WORD step %d %s" % [n, var_to_str(all).md5_text()])
		print("WORD day %d: %s" % [d + 1, ", ".join(Towns.ids().map(func(t): return "%s: %d coin, %d families, %d goods" % [t, int(Towns.book(t).purse), Play.families(int(t)), (Towns.book(t).stock as Dictionary).values().reduce(func(a, b): return a + int(b), 0)]))], " houses ", f.plots.houses.filter(func(h): return h.kind != "annex").size(), " levels ", f.plots.houses.reduce(func(a, h): return a + int(h.get("level", 0)), 0))
	print("WORD IS ", c.finish().hex_encode())
	tree.quit()
