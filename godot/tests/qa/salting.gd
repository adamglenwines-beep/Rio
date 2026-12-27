extends RefCounted
## O7 (28 Dec 2026): what the salting houses of a saved town save, day by day: how many fish each saved, what spoiled all the same and why, salt and salted fish in the stock; and that no crate is lost.
##   godot --headless --path godot -- --play --plotdraw --askplots --qasave=late --qa=res://tests/qa/salting.gd [--days=5] [--steps=240] [--salt=40: so much salt to begin with] [--build: one is built beside the first fish stall]
const QA := preload("res://tests/qa/qa.gd")


func run(m) -> void:
	var f: PlotField = m.field
	Play.ready()
	Play.cfg["autosave"] = false
	for i in 6:
		await m.get_tree().process_frame
	if QA.arg("salt", "") != "":
		for tid in Towns.ids():
			Towns.book(tid).stock["salt"] = int(QA.arg("salt", "0"))
	if "--build" in OS.get_cmdline_user_args():
		_build(f)
	var bad := 0
	for d in int(QA.arg("days", "5")):
		var d0 := Coin.rent_days
		var trips := {}                                          # way -> the loads seen on it
		while Coin.rent_days == d0:
			f._play_tick(float(Coin.cfg.rent.every_seconds) / float(QA.arg("steps", "240")))
			for tid in LiveFish.towns:
				for ld in LiveFish.towns[tid].loads:
					if str(ld.from).begins_with("salt:") or str(ld.to).begins_with("salt:"):
						(trips.get_or_add("%s>%s" % [ld.from, ld.to], {}) as Dictionary)["%d" % int(ld.id)] = "%s %d" % [ld.who, ld.n]
		for tid in Towns.ids():
			var T: Dictionary = LiveFish.towns.get(tid, {})
			var e: Dictionary = Records.days[tid][-1]
			var b := Towns.book(tid)
			if not bool(LiveFish.balance(T).ok) or Records.fault(e) != "":
				bad += 1
				print("Salting: WRONG: town %d: %s %s" % [tid, str(LiveFish.balance(T)), Records.fault(e)])
			var lost := {}
			for g in ["fish", "anchovies", "tuna", "shellfish"]:
				if e.goods.has(g):
					lost[g] = int(e.goods[g].by.get("spoiled", 0))
			print("Salting: day %d town %d: spoiled %s; salt %d, salted fish %d (sold %d), coin %d, families %d; %s" % [int(e.day), tid, str(lost), int(b.stock.get("salt", 0)), int(b.stock.get("salted_fish", 0)),
				int((e.goods.get("salted_fish", {}) as Dictionary).get("by", {}).get("bought", 0)), int(b.purse), Play.families(tid), str(T.get("salt_note", "no salting house"))])
			for H in Salting.houses(T):
				var ways := []
				for k in H.ways:
					ways.append("%s %d m" % [f._live_place_words(k) if not str(k).begins_with("land:") else str(k), int(H.ways[k])])
				if d == 0:
					print("Salting:    %s: to %s %d m; from %s" % [H.key, H.store, int(H.eff) if not is_inf(H.eff) else -1, ", ".join(ways)])
				print("Salting:    %s: %s" % [H.key, " | ".join(Salting.card(b, H.at).map(func(l): return l.words))])
		for w in trips:
			print("Salting:    %s: %s" % [w, str(trips[w].values())])
	print("Salting: %s" % ("PASS" if bad == 0 else "FAIL"))
	m.get_tree().quit()


func _build(f) -> void:
	var tid := int(Towns.active)
	for s in f.services:
		if str(s.kind) == "fish_stall" and int(s.get("town", 0)) == tid:
			for r in range(8, 60, 3):
				for a in 16:
					var q: Vector2 = s.at + Vector2.from_angle(TAU * a / 16.0) * r
					f.place_tool = "salting_house"
					if f.place_service(q) == "":
						print("Salting: built one %d m from the fish stall at %s" % [r, q])
						return
