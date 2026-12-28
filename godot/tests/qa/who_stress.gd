extends RefCounted
## O6 with O12, the fresh reviewer: a town that goes on at full speed while everything happens to it that a player can do: pills clicked at random (Control too), "Deliver to" set and taken back, a store house's stalls
## switched, stalls, store houses and lanes deleted, saved and opened again in the middle of rounds. After every picture: no crate lost or doubled, nobody in two places, nobody on his way for ever, no goods laid at a
## stall that does not sell them, a chosen place gets the goods. (That nobody who is forbidden sets off: choices_play.gd.)
##   godot --headless --path godot -- --play --plotdraw --askplots --qasave=late --qa=res://tests/qa/who_stress.gd [--days=6] [--seed=1] [--calm: nothing is done to it]
const QA := preload("res://tests/qa/qa.gd")
var m
var f: PlotField
var bad := {}
var rng := RandomNumberGenerator.new()
var did := []
var rounds := 0
var was_bal := {}


func _bad(kind: String, what: String) -> void:
	bad[kind] = int(bad.get(kind, 0)) + 1
	if int(bad[kind]) <= 4:
		print("QA who_stress: FAIL %s: %s | day %d hour %.2f | last done: %s" % [kind, what, Records.today, f.live_hour(), str(did.slice(-3))])


func run(m_) -> void:
	m = m_
	f = m.field
	Play.ready()
	Play.cfg["autosave"] = false
	m.get_viewport().disable_3d = true
	rng.seed = int(QA.arg("seed", "1"))
	for i in 20:
		await m.get_tree().process_frame
	var last := int(Records.today) + int(QA.arg("days", "6"))
	var next := 30
	var n := 0
	var day := -1
	Growth.speed = "fastest"
	while Records.today < last:
		await m.get_tree().process_frame
		n += 1
		if int(Records.today) != day:
			day = int(Records.today)
			print("QA who_stress: day %d, %d done, %d rounds, faults %s" % [day, did.size(), rounds, str(bad)])
		_look()
		next -= 1
		if next <= 0 and not QA.has("calm"):
			next = rng.randi_range(15, 60)
			await _do()
	Growth.speed = "paused"
	print("QA who_stress: fed: ", _fed())
	print("QA who_stress: done: %d pictures, %d things done, %d rounds seen, last %s: %d faults %s" % [n, did.size(), rounds, str(did.slice(-3)), bad.values().reduce(func(a, b): return a + b, 0), str(bad)])
	m.get_tree().quit(1 if not bad.is_empty() else 0)


func _fed() -> String:
	var out := []
	for t in LiveFish.towns:
		out.append("town %d: %s waits %d" % [t, str(LiveFish.towns[t].count), CarryNow.waits_of(t).reduce(func(a, w): return a + int(w.n), 0)])
	return "; ".join(out)


func _look() -> void:
	for t in LiveFish.towns:
		var T: Dictionary = LiveFish.towns[t]
		var h := float(T.hour)
		var B := LiveFish.balance(T)
		var off := int(B.in) - int(B.out)
		if off != int(was_bal.get(t, 0)):
			_bad("count", "town %d: %d in, %d out (%s)" % [t, B.in, B.out, str(T.count)])
		was_bal[t] = off
		var who := {}
		for ld in T.loads:
			var c := str(ld.carrier)
			if int(ld.n) != LiveFish._sum(ld.items) and str(ld.who) != "shopper":
				_bad("n", str(ld))
			if who.has(c) and (not ld.has("round") or int(who[c].get("round", -1)) != int(ld.round)):
				_bad("twice", "%s: %s and %s" % [c, str(who[c]).left(300), str(ld).left(300)])
			who[c] = ld
			if float(ld.arrive) < h - 1.0 and not T.has("half"):
				_bad("late", "arrive %.2f now %.2f: %s" % [ld.arrive, h, str(ld).left(300)])
			if float(ld.arrive) > h + 30.0:
				_bad("far", str(ld).left(300))
			if ld.has("round"):
				rounds = maxi(rounds, int(ld.round))
		for r in T.get("returns", []):
			if who.has(str(r.carrier)) and str(r.who) != "shopper":
				_bad("twice", "walks home and carries: %s %s" % [str(r), str(who[str(r.carrier)]).left(300)])
		for k in T.places:                                       # nothing lies where nobody sells it
			if str(k).begins_with("stall:"):
				var i := int(str(k).get_slice(":", 1))
				if str(k).ends_with("gone"):
					continue
				if i >= f.services.size():
					_bad("no such stall", str(k))
					continue
				for b in T.places[k]:
					if int(b[0]) > 0 and not f._stall_takes(str(f.services[i].kind), LiveFish.food_of(b)):
						_bad("wrong stall", "%s of %s at %s (%s)" % [b[0], LiveFish.food_of(b), k, f.services[i].kind])
			elif str(k).begins_with("store:") and not str(k).ends_with("gone"):
				var i := int(str(k).get_slice(":", 1))
				if i >= f.services.size() or not Trades.cfg.get("stores", {}).has(str(f.services[i].kind)):
					_bad("no store", str(k))
		if not T.loads.is_empty():                              # the card of somebody on the road can be read
			var ld: Dictionary = T.loads[rng.randi() % T.loads.size()]
			if ld.has("round"):
				ld = Rounds.seen(T.loads.filter(func(o): return int(o.get("round", -1)) == int(ld.round)), h)
			if f.carrier_lines({"ld": ld, "tid": t, "carrier": str(ld.carrier), "back": false}).size() < 3:
				_bad("card", str(ld).left(300))


func _any(a: Array):
	return null if a.is_empty() else a[rng.randi() % a.size()]


func _do() -> void:
	var t: int = _any(LiveFish.towns.keys())
	var W := CarryChoices.ways(f, t)
	var g = _any(W.keys())
	var what := rng.randi() % (100 if not QA.has("soft") else 78)
	if what < 45 and g != null:
		var k = _any(W[g].keys())
		var kind: String = Choices.KINDS[rng.randi() % 3]
		var all := rng.randf() < 0.3
		CarryChoices.click(f, t, g, k, kind, all)
		did.append("pill %s %s %s%s" % [g, k, kind, " all" if all else ""])
	elif what < 52 and g != null:
		CarryChoices.back(f, t, g, _any(W[g].keys()), rng.randf() < 0.5)
		did.append("back " + str(g))
	elif what < 68:
		var h = _any(f.plots.houses.filter(func(x): return int(x.get("town", 0)) == t and x.has("pid") and str(x.get("kind", "")) != "annex" and f.live_good_of(str(x.get("use", "home"))) != ""))
		if h != null:
			var P = _any(CarryChoices.places(f, h).filter(func(p): return str(p.why) == ""))
			var to: String = str(P.name_at) if P != null and rng.randf() < 0.8 else ""
			var was := CarryChoices.goes_to(f, h)                    # ("" = nothing of his is carried today)
			CarryChoices.send(f, h, to)
			did.append("send %s to %s" % [h.use, to])
			if to != "" and was != "" and CarryChoices.goes_to(f, h) != to:
				_bad("send", "%s %s goes to %s" % [h.use, to, CarryChoices.goes_to(f, h)])
	elif what < 72:
		var st = _any(f.services.filter(func(s): return int(s.get("town", 0)) == t and Trades.cfg.get("stores", {}).has(str(s.kind)) and not s.has("site")))
		var sl = _any(f.services.filter(func(s): return int(s.get("town", 0)) == t and Trades.sells(str(s.kind))))
		if st != null and sl != null:
			var a := Choices.name_at("store", st.at)
			var b := Choices.name_at("stall", sl.at)
			Choices.set_stop(Towns.book(t), a, b, not Choices.stops(Towns.book(t), a, b))
			f.refresh(false)
			f.live_replan(t)
			did.append("switch " + b)
	elif what < 78:
		SaveGame.save(f, "stress")
		SaveGame.settle()
		var kept := var_to_str(Choices.of(Towns.book(t)))
		SaveGame.load_into_statics("stress")
		if var_to_str(Choices.of(Towns.book(t))) != kept:
			_bad("save", "choices differ")
		did.append("saved and loaded")
	elif what < 88:
		var i = _any(range(f.services.size()).filter(func(j): return int(f.services[j].get("town", 0)) == t and (Trades.sells(str(f.services[j].kind)) or str(f.services[j].kind) in ["bench", "store_house"]) and f.services.filter(func(s): return str(s.kind) == str(f.services[j].kind) and int(s.get("town", 0)) == t).size() > 1))
		if i != null:
			var s: Dictionary = f.services[i]
			did.append("delete %s number %d" % [s.kind, i])
			f.remove_service(s.at, s)
	elif what < 93:
		var i: int = rng.randi() % maxi(1, f.plots.paths.size())
		if i >= 0:
			did.append("lane deleted")
			f.plots.remove_path(i)
			f.refresh()
	else:
		var i = _any(range(f.services.size()).filter(func(j): return str(f.services[j].kind) in ["mule_stable", "small_mule_stable", "cart_shed"]))
		if i != null and rng.randf() < 0.3:
			var s: Dictionary = f.services[i]
			did.append("delete " + str(s.kind))
			f.remove_service(s.at, s)
