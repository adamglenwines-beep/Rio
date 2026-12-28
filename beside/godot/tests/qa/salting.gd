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
			Records.note(tid, "salt", "ship_in", int(QA.arg("salt", "0")) - int(Towns.book(tid).stock.get("salt", 0)))
			Towns.book(tid).stock["salt"] = int(QA.arg("salt", "0"))
	if "--build" in OS.get_cmdline_user_args():
		_build(f)
	var bad := 0
	for d in int(QA.arg("days", "5")):
		var d0 := Coin.rent_days
		var seen := {}
		var trips := {}                                          # way -> the loads seen on it
		while Coin.rent_days == d0:
			f._play_tick(float(Coin.cfg.rent.every_seconds) / float(QA.arg("steps", "240")))
			if "--hours" in OS.get_cmdline_user_args():
				_hours(int(LiveFish.towns.keys()[0]), seen)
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
			print("Salting: day %d town %d: spoiled %s; salt %d, salted fish %d of %d (sold %d, sent away %d), hungry %d, coin %d, families %d; %s" % [int(e.day), tid, str(lost), int(b.stock.get("salt", 0)), int(b.stock.get("salted_fish", 0)),
				int(b.stock.get("salted_fish", 0)) + Salting.room_in(b), int((e.goods.get("salted_fish", {}) as Dictionary).get("by", {}).get("bought", 0)), int((e.goods.get("salted_fish", {}) as Dictionary).get("out", 0)), (T.get("hungry", {}) as Dictionary).size(), int(b.purse), Play.families(tid), str(T.get("salt_note", "no salting house"))])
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
					if f.place_service("salting_house", q) == "":
						print("Salting: built one %d m from the fish stall at %s" % [r, q])
						return


## (--hours) At each hour of the afternoon and at night: who is free, what they carry, and where fish is left over.
func _hours(tid: int, seen: Dictionary) -> void:
	var T: Dictionary = LiveFish.towns[tid]
	var h := floorf(float(T.hour))
	if h < 12.0 or h > 22.0 or seen.has(h):
		return
	seen[h] = true
	var free := []
	var busy := {}
	for g in WhoCarries.of_leftovers(T, ""):
		for id in g.ids:
			if WhoCarries.is_free(T, id, float(T.hour)):
				free.append(id)
			else:
				busy[id] = snappedf(float(T.busy[id]), 0.1)
	var legs := {}
	for ld in T.loads:
		if str(ld.who) != "shopper":
			var k := "%s>%s" % [ld.from, ld.to]
			legs[k] = int(legs.get(k, 0)) + int(ld.n)
	var old := {}
	for k in T.places:
		var n := 0
		for b in T.places[k]:
			n += int(b[0]) if int(b[1]) < int(T.day) and LiveFish.food_of(b) in ["fish", "tuna", "anchovies"] else 0
		if n > 0:
			old[k] = [n, Salting.leftover(T, k)]
	print("Salting:      %.1f: stock %d and %d not there yet; free %s, busy %s; carried now %s; from before today [all, left over] %s" % [T.hour, int(Towns.book(tid).stock.get("salted_fish", 0)), Salting.fresh(T), str(free), str(busy), str(legs), str(old)])
