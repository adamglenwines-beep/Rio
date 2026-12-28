extends RefCounted
## K3 (26 Dec 2026): "Deliver to" in the running late town, against the arrows. For every house that brings a food carried live and has a choice of where to:
## the choice is changed, as its card does it; then the arrows from its landing are compared with where its loads really go until the next evening.
##   godot --headless --path godot -- --play --plotdraw --askplots --qasave=late --qa=res://tests/qa/goods_moves.gd [--shots --out=DIR] [--film]
const QA := preload("res://tests/qa/qa.gd")
var m
var f: PlotField
var bad := 0
var good := 0



## O12: this house's goods go there ("" = the nearest).
func _send_to(h: Dictionary, name_at: String) -> void:
	Choices.only(Towns.book(int(h.get("town", 0))), "to", "land:" + PlotField.house_id(h), "", name_at)


func run(m_) -> void:
	m = m_
	f = m.field
	Play.ready()
	Play.cfg["autosave"] = false
	for i in 6:
		await m.get_tree().process_frame
	await _until(float(QA.arg("until", "10")))
	if QA.has("shots"):
		await _shots()
	elif QA.has("others"):
		await _others()
	elif QA.has("film"):
		await _film()
	else:
		await _check()
	print("QA goods_moves: %d right, %d WRONG" % [good, bad])
	m.get_tree().quit()


func _ok(yes: bool, what: String) -> void:
	good += 1 if yes else 0
	bad += 0 if yes else 1
	print("QA goods_moves: %s %s" % ["ok   " if yes else "WRONG", what])


func _until(hour: float, day := -1) -> void:
	m.get_viewport().disable_3d = true
	Growth.speed = "fastest"
	while f.live_hour() < hour or (day >= 0 and Records.today < day):
		await m.get_tree().process_frame
	Growth.speed = "paused"
	for i in 3:
		await m.get_tree().process_frame
	m.get_viewport().disable_3d = false


## The ends of the drawn lines that come from this house's landing: [place key].
## A place of the live rules by where it stands, as the arrows name it.
func _spot(k: String, T: Dictionary) -> String:
	return CarryNow.by_spot(k, f.live_spot(k, T))


func _drawn(hid: String, g: String) -> Array:
	var out := []
	for ln in f.track_view.last.lines:
		var k := str(ln.get("key", ""))
		if k.begins_with("land:" + hid + ("" if g == "fish" else "#" + g) + ">") and not out.has(k.get_slice(">", 1)):
			out.append(k.get_slice(">", 1))
	return out


func _check() -> void:
	var V: TrackView = f.track_view
	for h in f.plots.houses:
		var g := f.live_good_of(str(h.get("use", "home")))
		if g == "" or str(h.get("kind", "")) == "annex" or not h.has("pid"):
			continue
		var opts: Array = CarryChoices.places(f, h).filter(func(p): return str(p.why) == "")
		if opts.size() < 2:
			continue
		var hid := f.house_id(h)
		var T: Dictionary = LiveFish.towns[int(h.get("town", 0))]
		var was := ""
		for L in T.plan.landings:
			if str(L.house) == hid + ("" if g == "fish" else "#" + g):
				was = _spot(str(L.to), T)
		if was == "":
			continue
		var to := ""
		for o in opts:
			_send_to(h, o.name_at)
			if _spot(f.deliver_key(hid, g, int(h.get("town", 0))), T) != was and to == "":
				to = _spot(f.deliver_key(hid, g, int(h.get("town", 0))), T)
		_send_to(h, "")
		if to == "":
			continue
		Track.good = ""
		Track.toggle(g)
		for i in 3:
			await m.get_tree().process_frame
		var before := _drawn(hid, g)
		for o in opts:
			_send_to(h, o.name_at)
			if _spot(f.deliver_key(hid, g, int(h.get("town", 0))), T) == to:
				break
		var t0 := Time.get_ticks_usec()
		f.live_replan(int(h.get("town", 0)))
		await m.get_tree().process_frame                           # (the game is paused: one picture later)
		await m.get_tree().process_frame
		var ms := (Time.get_ticks_usec() - t0) / 1000.0
		var now := _drawn(hid, g)
		var on_way := []                                            # what was under way keeps its arrow
		for ld in T.loads:
			if str(ld.from) == "land:" + hid + ("" if g == "fish" else "#" + g) and not on_way.has(_spot(str(ld.to), T)):
				on_way.append(_spot(str(ld.to), T))
		if before.is_empty():                                        # (nothing of it moved that day: no arrow yet)
			print("QA goods_moves: --    %s of %s: nothing under way today" % [g, hid])
		else:
			_ok(now.has(to) and now.all(func(k): return k == to or on_way.has(k)), "%s of %s: %s before, chosen %s, the arrows two pictures (%.0f ms) later %s, loads under way to %s" % [g, hid, str(before), to, ms, str(now), str(on_way)])
		var day := int(Records.today)
		var went := {}
		var late := 0
		m.get_viewport().disable_3d = true
		Growth.speed = "fastest"
		var stop := int(QA.arg("days", "1"))
		while Records.today < day + stop or f.live_hour() < 20.0:
			await m.get_tree().process_frame
			for ld in LiveFish.towns[int(h.get("town", 0))].loads:
				if str(ld.from) == "land:" + hid + ("" if g == "fish" else "#" + g) and str(ld.who) != "shopper" and not (Records.today == day and on_way.has(_spot(str(ld.to), T))):
					went[_spot(str(ld.to), T)] = true
		Growth.speed = "paused"
		for i in 40:
			await m.get_tree().process_frame
		m.get_viewport().disable_3d = false
		_ok(went.keys() == [to], "%s of %s: until the next evening its loads went to %s" % [g, hid, str(went.keys())])
		_ok(_drawn(hid, g) == [to], "%s of %s: and the arrows then: %s" % [g, hid, str(_drawn(hid, g))])
		_send_to(h, "")
		f.live_replan(int(h.get("town", 0)))
	# all the arrows of all the live foods against all loads of the next day
	for key in NewTime.foods():
		Track.good = ""
		Track.toggle(str(key))
		LiveFish.look_ahead(1e6)
		V.look_now()
		for i in 3:
			await m.get_tree().process_frame
		var lines := {}
		for ln in V.last.lines:
			if ln.has("key"):
				lines["%s|%s" % [str(ln.key), str(ln.get("town", ""))]] = true
		f.set_meta("lines_" + str(key), lines)
	var seen := {}
	var d0 := int(Records.today)
	Track.good = ""
	Growth.speed = "fastest"
	m.get_viewport().disable_3d = true
	while Records.today < d0 + 1 or f.live_hour() < 21.0:
		await m.get_tree().process_frame
		for tid in LiveFish.towns:
			for ld in LiveFish.towns[tid].loads:
				if str(ld.who) != "shopper":
					for b in ld.items:
						(seen.get_or_add(LiveFish.food_of(b), {}) as Dictionary)["%s>%s|%s" % [str(ld.from), str(ld.to), str(tid)]] = true
	Growth.speed = "paused"
	for key in NewTime.foods():
		var lines: Dictionary = f.get_meta("lines_" + str(key))
		var real: Dictionary = seen.get(str(key), {})
		var missing := real.keys().filter(func(k): return not lines.has(k))
		var extra := lines.keys().filter(func(k): return not real.has(k))
		_ok(missing.is_empty() and extra.is_empty(), "%s: %d arrows, %d ways really gone over the next day; ways without an arrow %s, arrows without a load %s" % [key, lines.size(), real.size(), str(missing), str(extra)])


## --others: a store house that is no longer to serve a stall, the chosen place pulled down, and a boat route set up and stopped. The game stays paused.
func _others() -> void:
	var keys := func() -> Array:
		var out := []
		for ln in f.track_view.last.lines:
			out.append(str(ln.get("key", "sea" if ln.has("route") else "?")))
		return out
	var wait := func() -> void:
		for i in 60:
			await m.get_tree().process_frame
	Track.good = ""
	Track.toggle("fish")
	await wait.call()
	var way := ""
	for k in keys.call():
		if str(k).begins_with("store:"):
			way = str(k)
	var si := int(way.get_slice(">", 0).get_slice(":", 1))
	var st := int(way.get_slice(">", 1).get_slice(":", 1))
	print("QA goods_moves: lines %s" % str(keys.call()))
	# (what the card of a store house does: field_screens, the switch beside each stall)
	Choices.set_stop(Towns.book(0), Choices.name_at("store", f.services[si].at), Choices.name_at("stall", f.services[st].at), true)
	f.refresh(false)
	f.live_replan(0)
	await wait.call()
	_ok(not keys.call().has(way) or LiveFish.towns[0].loads.any(func(l): return str(l.from) + ">" + str(l.to) == way), "store %d no longer serves stall %d: %s" % [si, st, str(keys.call())])
	Choices.set_stop(Towns.book(0), Choices.name_at("store", f.services[si].at), Choices.name_at("stall", f.services[st].at), false)
	f.refresh(false)
	f.live_replan(0)
	await wait.call()
	_ok(keys.call().has(way), "and serves it again: %s" % str(keys.call()))
	Routes.remove(int(Routes.from_town(0)[-1].id))                # (four is the most a town may send)
	var r := Routes.add(0, 1, "fish", "gozzo", f.docks_by_town(), {})
	f.track_view.look_now()
	for i in 2:
		await m.get_tree().process_frame
	_ok(str(r.why) == "" and keys.call().has("sea"), "a boat route for fish set up (%s): %s" % [str(r.why), str(keys.call())])
	if str(r.why) == "":
		Routes.remove(int(r.route.id))
	f.track_view.look_now()
	for i in 2:
		await m.get_tree().process_frame
	_ok(not keys.call().has("sea"), "and stopped: %s" % str(keys.call()))
	var hid := QA.arg("house", "83.1,-59.9")
	for k in 1:                                                 # the store house it brings its fish to is pulled down
		var to := str((_drawn(hid, "fish") + [""])[0])
		if not to.begins_with("store:"):
			break
		Choices.only(Towns.book(0), "to", "land:" + hid, "", Choices.name_at("store", f.services[int(to.get_slice(":", 1))].at))
		f.live_replan(0)
		await wait.call()
		_ok(f.deliver_key(hid, "fish", 0) == to and _drawn(hid, "fish").has(to), "chosen by name: %s" % str(_drawn(hid, "fish")))
		print("QA goods_moves: loads under way %s" % str(LiveFish.towns[0].loads.filter(func(l): return str(l.who) != "shopper").map(func(l): return "%s>%s" % [l.from, l.to])))
		var held := {}
		for p in LiveFish.towns[0].places:
			if LiveFish.held(LiveFish.towns[0], p) > 0 and not str(p).begins_with("land"):
				held[str(f.services[int(str(p).get_slice(":", 1))].kind)] = LiveFish.held(LiveFish.towns[0], p)
		print("QA goods_moves: held %s, all counted %s" % [str(held), str(LiveFish.balance(LiveFish.towns[0]).ok)])
		var gone: bool = f.remove_service(f.services[int(to.get_slice(":", 1))].at)
		await wait.call()
		held = {}
		for p in LiveFish.towns[0].places:
			if LiveFish.held(LiveFish.towns[0], p) > 0 and not str(p).begins_with("land"):
				held[str(f.services[int(str(p).get_slice(":", 1))].kind)] = LiveFish.held(LiveFish.towns[0], p)
		print("QA goods_moves: held %s, all counted %s; loads %s" % [str(held), str(LiveFish.balance(LiveFish.towns[0]).ok), str(LiveFish.towns[0].loads.filter(func(l): return str(l.who) != "shopper").map(func(l): return "%s>%s" % [l.from, l.to]))])
		_ok(gone and f.deliver_key(hid, "fish", 0) == "" and _drawn(hid, "fish").size() == 1, "pulled down (%s): now to %s, a %s" % [str(gone), str(_drawn(hid, "fish")), str(f.services[int(str(_drawn(hid, "fish")[0]).get_slice(":", 1))].kind) if not _drawn(hid, "fish").is_empty() else "-"])


func _look(v: PackedStringArray) -> void:
	QA.look(m, Vector3(float(v[0]), maxf(0.0, PlotField.height(float(v[0]), float(v[1]))), float(v[1])), float(v[2]), float(v[3]), float(v[4]))


## --shots --good=fish --near=x,z,yaw,pitch,dist --wide=...: three moments of the gliding arrows, and "Deliver to" of --house changed: before, just after, later.
func _shots() -> void:
	var out := QA.arg("out", "/tmp/goods")
	QA.prep(m, float(QA.arg("light", "10")))
	Track.good = ""
	var g := QA.arg("good", "fish")
	Track.toggle(g)
	for i in 5:
		await m.get_tree().process_frame
	for sv in f.services.size():
		if str(f.services[sv].kind) in ["store_house", "dockhouse"] or Trades.sells(str(f.services[sv].kind)):
			print("QA goods_moves: %s %d at %s" % [f.services[sv].kind, sv, str(f.services[sv].at)])
	for ln in f.track_view.last.lines:
		print("QA goods_moves: line %s, %d now" % [str(ln.get("key", "")), int(ln.get("now", 0))])
	Growth.speed = "slow"
	_look(QA.arg("near").split(","))
	await QA.snap(m, "")
	for i in 40:                                                # (the pause is over: they glide)
		await m.get_tree().process_frame
	for k in 3:
		await QA.snap(m, "%s/moves-%d.png" % [out, k], 1)
		for i in int(QA.arg("apart", "7")):
			await m.get_tree().process_frame
	var hid := QA.arg("house", "83.1,-59.9")
	_look(QA.arg("wide").split(","))
	await QA.snap(m, "%s/to-0.png" % out)
	print("QA goods_moves: before: arrows to %s" % str(_drawn(hid, g)))
	for h in f.plots.houses:
		if f.house_id(h) == hid and str(h.get("kind", "")) != "annex":
			for o in CarryChoices.places(f, h).filter(func(p): return str(p.why) == ""):
				print("QA goods_moves: could go to %s" % str(o))
				_send_to(h, o.name_at)
				if f.deliver_key(hid, g, int(h.get("town", 0))) == QA.arg("to", "stall:1"):
					break
	f.live_replan(0)
	for i in 6:
		await m.get_tree().process_frame
	await QA.snap(m, "%s/to-1.png" % out)
	print("QA goods_moves: just after: arrows to %s" % str(_drawn(hid, g)))
	Growth.speed = "fast"
	var end := f.live_hour() + float(QA.arg("later", "2"))
	m.get_viewport().disable_3d = true
	while f.live_hour() < end:
		await m.get_tree().process_frame
	m.get_viewport().disable_3d = false
	Growth.speed = "slow"
	await QA.snap(m, "%s/to-2.png" % out)
	print("QA goods_moves: later: arrows to %s" % str(_drawn(hid, g)))


## --film --good=fish --near=x,z,yaw,pitch,dist --pictures=96 (with --fixed-fps 12): the camera stands still, the game goes on, and at three quarters it is paused.
func _film() -> void:
	QA.prep(m, float(QA.arg("light", "10")))
	Track.good = ""
	Track.toggle(QA.arg("good", "fish"))
	_look(QA.arg("near").split(","))
	Growth.speed = "slow"
	await QA.snap(m, "")
	var n := int(QA.arg("pictures", "96"))
	for i in n:
		if i % 4 == 0:
			printerr("QA goods_moves: picture %d" % i)           # (at once: a far machine stops a run that says nothing for long)
		if i == n * 3 / 4 and QA.has("pause"):
			Growth.speed = "paused"
		await QA.snap(m, "%s/f%04d.jpg" % [QA.arg("out", "/tmp/goods"), i], 1)
