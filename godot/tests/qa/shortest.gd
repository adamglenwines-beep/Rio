extends RefCounted
const QA := preload("res://tests/qa/qa.gd")
## O11: does everybody take the shortest suitable trip? Plays --days= days (2) of a saved town (--qasave=): every load that sets out from a maker's door or a boat is held against the other places it could
## have gone to, by the real way: for the stock each store house, for what is sold a nearer stall that is short of it. Prints "Shortest: ..." and the walking of each good.
var m
var f
var sum := {}                          # good -> {"n": trips, "went": effort walked with it from its maker, "need": to the nearest it could go to, "on": effort from the store houses on to the stalls, "crates"}
var past := []                         # (somebody walked past a stall in need)


func run(m_) -> void:
	m = m_
	f = m.field
	Play.ready()
	Play.cfg["autosave"] = false
	RenderingServer.render_loop_enabled = false
	for i in 6:
		await m.get_tree().process_frame
	var seen := {}
	var far := 0
	for d in int(QA.arg("days", "2")):
		var d0 := Coin.rent_days
		while Coin.rent_days == d0:
			f._play_tick(float(Coin.cfg.rent.every_seconds) / 960.0)
			for tid in LiveFish.towns:
				var T: Dictionary = LiveFish.towns[tid]
				for ld in T.loads:
					var id := "%d:%s:%.3f" % [tid, str(ld.id), float(ld.left)]
					if seen.has(id) or str(ld.who) in ["shopper", "cart"] or (ld.items as Array).is_empty():
						continue
					seen[id] = true
					far += _look(tid, T, ld)
	var all := {"went": 0.0, "on": 0.0}
	for g in sum:
		var S: Dictionary = sum[g]
		all.went += float(S.went)
		all.on += float(S.on)
		print("Shortest: %s: %d trips, %d crates, walked %d (the nearest: %d), on from the store houses %d" % [g, S.n, S.crates, int(S.went), int(S.need), int(S.on)])
	print("Shortest: walked past a stall in need: %d %s" % [past.size(), str(past.slice(0, 6))])
	print("Shortest: %s: %d trips to a place that is not the nearest; walked with goods %d, and on from the store houses %d" % ["PASS" if far == 0 and past.is_empty() else "WRONG", far, int(all.went), int(all.on)])
	m.get_tree().quit()


func _look(tid: int, T: Dictionary, ld: Dictionary) -> int:
	var g := LiveFish.food_of(ld.items[0])
	var S: Dictionary = sum.get_or_add(g, {"n": 0, "went": 0.0, "need": 0.0, "on": 0.0, "crates": 0})
	var from := str(ld.from)
	var to := str(ld.to)
	if from.begins_with("store:") and to.begins_with("stall:"):
		S.on += float(ld.eff)
	if from.begins_with("land:") and to.begins_with("stall:"):
		S.n += 1
		S.crates += int(ld.n)
		S.went += float(ld.eff)
		S.need += float(ld.eff)
	if not from.begins_with("land:") or not to.begins_with("store:"):
		return 0
	var hid := from.substr(5).get_slice("#", 0)
	var L: Dictionary = {}
	for x in T.plan.landings:
		if "land:" + str(x.house) == from:
			L = x
	if L.is_empty() or f.deliver_key(hid, g, tid) != "":
		return 0
	S.n += 1
	S.crates += int(ld.n)
	S.went += float(ld.eff)
	var best := float(ld.eff)
	for i in f.services.size():
		var s: Dictionary = f.services[i]
		if int(s.get("town", 0)) != tid or s.has("site") or not (Trades.cfg.stores.has(str(s.kind)) or not L.has("stock") and f._stall_takes(str(s.kind), g)):
			continue
		var e: float = f._way_eff(L.at, s.at, f.way_effort)
		if Trades.cfg.stores.has(str(s.kind)):
			best = minf(best, e)
		elif e < float(ld.eff) - 1.0 and T.plan.get("places", []).has("stall:%d" % i):
			var short := 0
			if g in GoodsLive.keys():
				short = GoodsLive.want_at(T, "stall:%d" % i, g)
			else:
				short = int(LiveDay.of(T).short().get("stall:%d" % i, 0))
			for b in T.places.get("stall:%d" % i, []):
				short -= int(b[0]) if LiveFish.food_of(b) == g else 0
			for o in T.loads:
				for b in (o.items if str(o.to) == "stall:%d" % i and str(o.who) != "shopper" else []):
					short -= int(b[0]) if LiveFish.food_of(b) == g else 0
			if short > 0:
				past.append([g, "%.1f h" % f.live_hour(), "to the store house %d, the stall %d" % [int(ld.eff), int(e)], "short of %d" % short])
	S.need += best
	return 1 if best < float(ld.eff) - 1.0 else 0
