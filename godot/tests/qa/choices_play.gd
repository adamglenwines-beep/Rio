extends RefCounted
## O12: the player's choices in the running late town, by the numbers: every state of a pill changes who sets off, a chosen place gets the goods, a chosen building may go, and all of it can be put back; saved and
## loaded; the other towns are not touched. (No picture and no mouse: those are tested with the map's own view.)
##   godot --headless --path godot -- --play --plotdraw --askplots --qasave=late --qa=res://tests/qa/choices_play.gd
const QA := preload("res://tests/qa/qa.gd")
var m
var f: PlotField
var bad := 0


func _ok(c: bool, what: String) -> void:
	bad += 0 if c else 1
	print("QA choices_play: %s %s" % ["ok  " if c else "FAIL", what])


func run(m_) -> void:
	m = m_
	f = m.field
	Play.ready()
	Play.cfg["autosave"] = false
	for i in 6:
		await m.get_tree().process_frame
	var tid := 0
	for t in LiveFish.towns:                                    # the town with a mule and the most ways
		if f.town_mules(t) > 0 and (LiveFish.towns[t].plan.links as Array).size() > (LiveFish.towns[tid].plan.links as Array).size() or f.town_mules(tid) == 0:
			tid = t
	var other := {}
	for t in LiveFish.towns:
		if t != tid:
			other[t] = var_to_str(LiveFish.towns[t].plan).hash()
	for t in LiveFish.towns:                                    # (the plan in the save is an older one)
		f.live_replan(t)
	var W := CarryChoices.ways(f, tid)
	print("QA choices_play: town %d, mules %d, carts %s, ways %s" % [tid, f.town_mules(tid), f.town_has_carts(tid), str(W.keys().map(func(g): return "%s %d" % [g, W[g].size()]))])
	var words := var_to_str(f.live_plan(tid)).hash()
	# 1. each kind forbidden for every way of every good, a day each: it is not seen on any of them (what was under way before goes on)
	for kind in ["porter", "mule"] if not QA.has("quick") else []:   # (--quick: without the three days)
		var shook := 0
		for g in W:
			for k in W[g]:
				Choices.set_may(Towns.book(tid), g, k, kind, -1 if not Choices.is_last(Choices.may(Towns.book(tid), g, k), kind, W[g][k].can) else 0)
		f.live_replan(tid)
		var seen: Dictionary = await _day(tid)
		_ok(int(seen.get("wrong", 0)) == 0 and int(seen.get("set", 0)) > 0, "%s forbidden: a day's trips: %s" % [kind, str(seen)])
		for g in W:
			Choices.clear_may(Towns.book(tid), g)
		f.live_replan(tid)
	_ok(not Choices.any(Towns.book(tid)), "put back: nothing left in the book")
	var seen: Dictionary = await _day(tid) if not QA.has("quick") else {"porter": 1, "mule": 1}
	_ok(seen.has("porter") and seen.has("mule"), "and everybody carries again: %s" % str(seen))
	# 2. one click after the other
	var g: String = W.keys()[0]
	var k: String = W[g].keys()[0]
	var a := [CarryChoices.click(f, tid, g, k, "porter").state, CarryChoices.click(f, tid, g, k, "porter").state, CarryChoices.click(f, tid, g, k, "porter").state]
	_ok(a == [1, -1, 0] and not Choices.any(Towns.book(tid)), "three clicks: prefer, forbid, allow: %s" % str(a))
	CarryChoices.click(f, tid, g, k, "mule", true)
	_ok((Choices.of(Towns.book(tid)).who[g] as Dictionary).size() == W[g].size(), "Control: every way of %s (%d)" % [g, W[g].size()])
	CarryChoices.back(f, tid, g, k, true)
	_ok(var_to_str(f.live_plan(tid)).length() > 0 and not Choices.any(Towns.book(tid)), "Control and right: all back")
	# 3. Deliver to: every choice of every house
	var n := 0
	var chosen := []
	for h in f.plots.houses:
		if int(h.get("town", 0)) != tid or str(h.get("kind", "")) == "annex" or not h.has("pid") or CarryChoices.goes_to(f, h) == "":
			continue
		var was := CarryChoices.goes_to(f, h)
		for P in CarryChoices.places(f, h):
			if str(P.why) != "":
				continue
			CarryChoices.send(f, h, P.name_at)
			n += 1
			if CarryChoices.goes_to(f, h) != str(P.name_at):
				_ok(false, "%s of %s: chosen %s, goes to %s" % [h.use, f.house_id(h), P.name_at, CarryChoices.goes_to(f, h)])
			elif str(P.name_at) != was:
				chosen = [h, P, was]
		CarryChoices.send(f, h, "")
		_ok(CarryChoices.goes_to(f, h) == was, "%s %s: the nearest again: %s" % [h.use, f.house_id(h), was])
	_ok(n > 0, "%d choices tried" % n)
	# 4. saved and loaded, then the chosen building is taken away
	if not chosen.is_empty():
		CarryChoices.send(f, chosen[0], chosen[1].name_at)
		var hid: String = f.house_id(chosen[0])
		SaveGame.save(f, "choices")
		var kept: String = var_to_str(Choices.of(Towns.book(tid)))
		CarryChoices.send(f, chosen[0], "")
		SaveGame.settle()
		SaveGame.load_into_statics("choices")
		var h: Dictionary = chosen[0]
		_ok(var_to_str(Choices.of(Towns.book(tid))) == kept, "saved and loaded: the same choices")
		f.live_replan(tid)
		_ok(CarryChoices.chosen(f, h) == str(chosen[1].name_at) and CarryChoices.goes_to(f, h) == str(chosen[1].name_at), "and they hold: %s" % str(chosen[1].name_at))
		var i := -1
		for j in f.services.size():
			if (f.services[j].at as Vector2).distance_to(chosen[1].at) < 0.1:
				i = j
		f._place_gone(i)
		f.services.remove_at(i)
		f.refresh(false)
		for j in 30:
			await m.get_tree().process_frame
		f.live_replan(tid)
		_ok(CarryChoices.chosen(f, h) == "" and CarryChoices.goes_to(f, h) != str(chosen[1].name_at) and CarryChoices.goes_to(f, h) != "", "the chosen building is gone: the nearest again: %s" % CarryChoices.goes_to(f, h))
	for t in other:
		_ok(not Choices.any(Towns.book(t)), "town %d: untouched" % t)
	print("QA choices_play: %d faults" % bad)
	m.get_tree().quit(1 if bad > 0 else 0)


## A day of the town's own hours: who set off meanwhile, by kind (only on ways that have a pill).
func _day(tid: int) -> Dictionary:
	var out := {}
	var had := {}
	for ld in LiveFish.towns[tid].loads:
		had[int(ld.id)] = true
	var day := int(Records.today)
	Growth.speed = "fastest"
	while Records.today < day + 1 or f.live_hour() < 18.0:
		await m.get_tree().process_frame
		for ld in LiveFish.towns[tid].loads:
			if had.has(int(ld.id)) or str(ld.who) == "shopper":
				continue
			had[int(ld.id)] = true
			var k := WhoCarries.icon(str(ld.who))
			out[k] = int(out.get(k, 0)) + 1
			var T: Dictionary = LiveFish.towns[tid]
			var a = f.live_spot(str(ld.from), T)
			var b = f.live_spot(str(ld.to), T)
			if a == null or b == null or str(ld.from).ends_with("#rod"):
				continue
			var may := Choices.may(Towns.book(tid), LiveFish.food_of(ld.items[0]), "%s>%s" % [CarryNow.by_spot(str(ld.from), a), CarryNow.by_spot(str(ld.to), b)])
			if not may.is_empty():
				out["set"] = int(out.get("set", 0)) + 1              # trips on ways where he has set something
				if int(may.get(k, 0)) < 0:
					out["wrong"] = int(out.get("wrong", 0)) + 1
					print("QA choices_play: wrong: %s %s>%s %s %s left %.2f now %.2f" % [ld.carrier, ld.from, ld.to, LiveFish.food_of(ld.items[0]), str(may), ld.left, T.hour])
	Growth.speed = "paused"
	return out
