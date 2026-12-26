extends RefCounted
## K3 (26 Dec 2026): "Deliver to" in the running late town, against the arrows. For every house that brings a food carried live and has a choice of where to:
## the choice is changed, as its card does it; then the arrows from its landing are compared with where its loads really go until the next evening.
##   godot --headless --path godot -- --play --plotdraw --askplots --qasave=late --qa=res://tests/qa/goods_moves.gd [--shots --out=DIR] [--film]
const QA := preload("res://tests/qa/qa.gd")
var m
var f: PlotField
var bad := 0
var good := 0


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
		var opts: Array = f.deliver_options(h)
		if opts.size() < 2:
			continue
		var hid := f.house_id(h)
		var T: Dictionary = LiveFish.towns[int(h.get("town", 0))]
		var was := ""
		for L in T.plan.landings:
			if str(L.house) == hid + ("" if g == "fish" else "#" + g):
				was = str(L.to)
		if was == "":
			continue
		var to := ""
		for o in opts:
			LiveFish.deliver[hid] = o.at
			if f.deliver_key(hid, g) != was and to == "":
				to = f.deliver_key(hid, g)
		LiveFish.deliver.erase(hid)
		if to == "":
			continue
		Track.good = ""
		Track.toggle(g)
		for i in 3:
			await m.get_tree().process_frame
		var before := _drawn(hid, g)
		for o in opts:
			LiveFish.deliver[hid] = o.at
			if f.deliver_key(hid, g) == to:
				break
		var t0 := Time.get_ticks_usec()
		f.live_replan(int(h.get("town", 0)))
		await m.get_tree().process_frame                           # (the game is paused: one picture later)
		await m.get_tree().process_frame
		var ms := (Time.get_ticks_usec() - t0) / 1000.0
		var now := _drawn(hid, g)
		var on_way := []                                            # what was under way keeps its arrow
		for ld in T.loads:
			if str(ld.from) == "land:" + hid + ("" if g == "fish" else "#" + g) and not on_way.has(str(ld.to)):
				on_way.append(str(ld.to))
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
				if str(ld.from) == "land:" + hid + ("" if g == "fish" else "#" + g) and str(ld.who) != "shopper" and not (Records.today == day and on_way.has(str(ld.to))):
					went[str(ld.to)] = true
		Growth.speed = "paused"
		for i in 40:
			await m.get_tree().process_frame
		m.get_viewport().disable_3d = false
		_ok(went.keys() == [to], "%s of %s: until the next evening its loads went to %s" % [g, hid, str(went.keys())])
		_ok(_drawn(hid, g) == [to], "%s of %s: and the arrows then: %s" % [g, hid, str(_drawn(hid, g))])
		LiveFish.deliver.erase(hid)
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


func _look(v: PackedStringArray) -> void:
	QA.look(m, Vector3(float(v[0]), maxf(0.0, PlotField.height(float(v[0]), float(v[1]))), float(v[1])), float(v[2]), float(v[3]), float(v[4]))


## --shots --good=fish --near=x,z,yaw,pitch,dist --wide=...: three moments of the gliding arrows, and "Deliver to" of --house changed: before, just after, later.
func _shots() -> void:
	var out := QA.arg("out", "/tmp/goods")
	QA.prep(m, float(QA.arg("light", "10")))
	Track.good = ""
	Track.toggle(QA.arg("good", "fish"))
	for i in 5:
		await m.get_tree().process_frame
	for sv in f.services.size():
		if str(f.services[sv].kind) in ["store_house", "dockhouse", "fish_stall"]:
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
	print("QA goods_moves: before: arrows to %s" % str(_drawn(hid, "fish")))
	for h in f.plots.houses:
		if f.house_id(h) == hid and str(h.get("kind", "")) != "annex":
			for o in f.deliver_options(h):
				LiveFish.deliver[hid] = o.at
				if f.deliver_key(hid) == QA.arg("to", "stall:1"):
					break
	f.live_replan(0)
	for i in 6:
		await m.get_tree().process_frame
	await QA.snap(m, "%s/to-1.png" % out)
	print("QA goods_moves: just after: arrows to %s" % str(_drawn(hid, "fish")))
	Growth.speed = "fast"
	var end := f.live_hour() + float(QA.arg("later", "2"))
	m.get_viewport().disable_3d = true
	while f.live_hour() < end:
		await m.get_tree().process_frame
	m.get_viewport().disable_3d = false
	Growth.speed = "slow"
	await QA.snap(m, "%s/to-2.png" % out)
	print("QA goods_moves: later: arrows to %s" % str(_drawn(hid, "fish")))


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
		if i == n * 3 / 4 and QA.has("pause"):
			Growth.speed = "paused"
		await QA.snap(m, "%s/f%04d.jpg" % [QA.arg("out", "/tmp/goods"), i], 1)
