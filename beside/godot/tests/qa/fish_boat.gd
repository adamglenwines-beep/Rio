extends RefCounted
const QA := preload("res://tests/qa/qa.gd")
## Second round on O11 (28 Dec 2026): a boat for fish sailed empty while fish rotted in that town. A saved town plays --days=10 days; for each route of seafood: how much it took each time, and what became
## of the food in the town it sails from. --quay: such routes load at the quay (all the town has over), not at one store house. --route=<good>: a route of that good is made first, from the town that is seen.
var m
var f


func run(main) -> void:
	m = main
	f = m.field
	Play.ready()
	Play.cfg["autosave"] = false
	RenderingServer.render_loop_enabled = false
	for i in 6:
		await m.get_tree().process_frame
	if QA.has("route"):
		var from := int(Towns.active)
		for to in Towns.ids():
			for r in Routes.from_town(from).slice(int(Routes.cfg.most_routes) - 1):
				Routes.remove(int(r.id))
			for boat in (Routes.cfg.boats if int(to) != from else {}):
				var bb: Dictionary = f.boat_book(from)
				bb.get_or_add("boats", {})[boat] = int(bb.get("boats", {}).get(boat, 0)) + 1
				if str(Routes.add(from, int(to), QA.arg("route", "fish"), str(boat), f.docks_by_town(), {}).why) == "":
					break
	var mine: Array = Routes.list.filter(func(r): return (RealCarry.cfg.fish.foods as Array).has(str(r.good)))
	for r in mine:
		if QA.has("quay"):
			r.erase("from_store")
	for tid in Towns.ids():
		f.live_replan(int(tid))
	var loads := {}
	var days := int(QA.arg("days", "10"))
	var fails := 0
	for d in days:
		for i in 480:
			f._play_tick(float(Coin.cfg.rent.every_seconds) / 480.0)
			for r in mine:
				if int(i) == 120:                                    # (four hours before noon: it is at sea)
					(loads.get_or_add(int(r.id), []) as Array).append([int(r.days), int(r.last)])
	for r in mine:
		var took: Array = loads[int(r.id)].filter(func(x): return x[0] == 0).map(func(x): return x[1])
		var hold := RealCarry.hold_for(int(Routes.cfg.boats[r.boat].hold), str(r.good)) if not Routes.is_land(r) else 0
		var s := {}
		for why in ["made", "bought", "salting", "route_out", "ship_out", "spoiled"]:
			s[why] = 0
			for v in Records.series([int(r.from)], str(r.good), why, mini(5, days)).values:
				s[why] += int(v)
		print("Fish boat: route %d of %s, every %d days, hold %d, loads at %s: took %s; the last 5 days in town %d: %s" % [int(r.id), r.good, Routes.every(r), hold, r.get("from_store", "the quay"), str(took), int(r.from), str(s)])
		if not Routes.is_land(r) and str(r.get("from_store", "")) == "" and int(s.spoiled) > hold and took.slice(-2).has(0):
			fails += 1
			print("Fish boat: WRONG: it sails empty while %d rot in 5 days" % int(s.spoiled))
	for tid in Towns.ids():
		var n: Dictionary = f.need_tally([tid], "food")
		print("Fish boat: town %d: food wanted %d got %d; %s" % [int(tid), int(n.wanted), int(n.got), "every crate is somewhere" if LiveFish.balance(LiveFish.towns[int(tid)]).ok else "WRONG: crates lost"])
		fails += 0 if LiveFish.balance(LiveFish.towns[int(tid)]).ok else 1
	print("Fish boat: %s" % ("PASS" if fails == 0 else "%d WRONG" % fails))
	m.get_tree().quit(0 if fails == 0 else 1)
