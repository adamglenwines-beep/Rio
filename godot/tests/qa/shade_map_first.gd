extends RefCounted
## LIGHT2 (30 Dec 2026): does switching the map of light on stop the game, the very first time, from the disk, and again? A measuring tool only; nothing is kept.
## (days -31; called by pc_test.gd)   godot --path godot -- --play --plotdraw --askplots --qasave=late --qa=res://tests/qa/shade_map_first.gd [--bare] [--asbefore] [--rounds=first,disk,again] [--most=1000]
## first: copies of the shaders that this machine has never seen (a number of no weight in them is another each time). disk: thrown away and made again; now they lie on the disk, as when the game is opened the next day.
## --asbefore: every copy is used the moment it is made, as in v1.578.
## again: switched off and on. For each: how long every picture took, step by step, beside ten seconds without it. --bare: for a machine without a graphics card: only an empty corner of the sky is painted, so what stops shows.
const QA := preload("res://tests/qa/qa.gd")
const LIMIT := 100.0
var m
var tree: SceneTree
var map
var worst := {}
var faults := 0


func run(m_) -> void:
	m = m_
	tree = m.get_tree()
	var began := Time.get_ticks_msec()
	tree.create_timer(QA.arg("most", "1000").to_float(), true, false, true).timeout.connect(func():
		print("PC test: first: STOPPED: it took too long; what is printed so far may still be read")
		tree.quit())
	var vp: Viewport = m.get_viewport()
	Play.cfg["autosave"] = false
	Growth.speed = "paused"
	PlotField.spread = true
	MoversView.on = true
	if QA.has("bare"):
		vp.disable_3d = true
		var small := SubViewport.new()
		small.size = Vector2i(32, 32)
		small.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		var c := Camera3D.new()
		small.add_child(c)
		m.add_child(small)
		c.global_position = Vector3(0, 900, 0)
		c.rotation.x = PI * 0.5
		c.far = 20.0
	for i in 60: await tree.process_frame
	while not m.field._steps.is_empty(): await tree.process_frame
	Quality.ready()
	Quality.set_level("high", false)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 60 if QA.has("bare") else 0
	map = m.get_node("ShadeMap")
	if not map.can():
		print("PC test: first: NOT AS EXPECTED: this machine has no map of light")
		tree.quit()
		return
	var big: int = Towns.ids()[0]
	for t in Towns.ids():
		if Play.families(int(t)) > Play.families(big): big = int(t)
	var w: Vector2 = Towns.book(big).at
	m.cam.set_view({"target": Vector3(w.x, maxf(0.0, m.cam.ground_h(w.x, w.y)), w.y), "yaw": 75.0, "pitch": -36.0, "dist": 60.0, "fov": 45.0})
	Coin.clock = float(Coin.cfg.rent.every_seconds) * 0.42          # about ten in the morning
	Growth.speed = "slow"
	print("PC test: first: %s, %s, window %s, processors %d, helpers of Godot %s, smoothing %d" % [RenderingServer.get_video_adapter_name(), OS.get_processor_name(), str(tree.root.size), OS.get_processor_count(), str(ProjectSettings.get_setting("threading/worker_pool/max_threads")), [0, 2, 4, 8][vp.msaa_3d]])
	await _watch("before", "-", func(n: int, s: float) -> bool: return s > 6.0)
	await _watch("before", "without", func(n: int, s: float) -> bool: return s > 10.0)
	if QA.has("asbefore"):
		map.cfg.ahead.merge({"apart": [0.0, 0.0], "words": [0.0, 0.0], "programs": [0.0, 0.0]}, true)
	ShadeMap.salt = 1 + int(Time.get_unix_time_from_system()) % 4000
	for r in QA.arg("rounds", "first,disk,again").split(","):
		if r == "disk": ShadeMap._copies.clear()
		var draws := _draws()
		var t0 := Time.get_ticks_msec()
		await _on(r)
		print("PC test: first: ROUND %-6s | ready after %.0f s | %d copies, %.2f times as slow as the data say | the card's programs made while a picture waited: %d | the longest picture %.0f ms (without the map: %.0f) | %s" % [r, (Time.get_ticks_msec() - t0) / 1000.0,
			ShadeMap._copies.size(), map._slow, _draws() - draws, worst[r], worst.before, "NOTHING OVER %d ms" % LIMIT if worst[r] <= LIMIT else "STOPS NO LONGER THAN WITHOUT IT" if worst[r] <= worst.before * 1.1 else "THERE ARE STOPS"])
		map.switch(false)
		await _watch("off", "after " + r, func(n: int, s: float) -> bool: return n >= 60)
	ShadeMap.salt = 0
	print("PC test: first: done after %d s: %s" % [(Time.get_ticks_msec() - began) / 1000, "the numbers count" if faults == 0 else "%d things NOT AS EXPECTED: the numbers do not count" % faults])
	tree.quit()


func _draws() -> int:
	return RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_DRAW)


## Pictures until `done(how many, seconds)`; one line for them.
func _watch(round_: String, what: String, done: Callable) -> void:
	var L := []
	var t0 := Time.get_ticks_usec()
	var t := t0
	while not done.call(L.size(), (t - t0) / 1.0e6):
		await tree.process_frame
		var t2 := Time.get_ticks_usec()
		L.append((t2 - t) / 1000.0)
		t = t2
	if what != "-": _say(round_, what, L)


func _on(r: String) -> void:
	var by := {}
	var order := []
	var t0 := Time.get_ticks_usec()
	var t := t0
	var at := "switch"
	var ready_for := 0
	var d := _draws()
	var mats := 0
	var twins := 0
	map.switch(true)
	while ready_for < 100 and Time.get_ticks_usec() - t0 < (900 if QA.has("bare") else 400) * 1000000:
		await tree.process_frame
		var t2 := Time.get_ticks_usec()
		if not by.has(at): by[at] = []; order.append(at)
		by[at].append((t2 - t) / 1000.0)
		if _draws() > d:                                             # (which one was not ready?)
			print("PC test: first: %-6s a picture of %.0f ms waited for %d programs at '%s'; just given out: %s" % [r, (t2 - t) / 1000.0, _draws() - d, at,
				map._mats.values().slice(mats).map(func(x): return (x[0].get_ref().shader.resource_path as String).get_file() if x[0].get_ref() != null else "?") + map._twins.keys().slice(twins).map(func(x): return str(ShadeMap._parts(x)))])
			d = _draws()
		mats = map._mats.size()
		twins = map._twins.size()
		t = t2
		ready_for += 1 if map.step == "ready" else 0
		at = ("ahead" if map._hold else "given out") if map.step == "paint" else "box %d" % map._stage if map.step == "box" else map.step
	for k in order: _say(r, k, by[k])
	if map.step != "ready":
		faults += 1
		print("PC test: first: NOT AS EXPECTED: no map: step %s, %d copies still to be made, %s" % [map.step, ShadeMap._pot.size(), map.why])


func _say(r: String, what: String, L: Array) -> void:
	var s := L.duplicate()
	s.sort()
	s.reverse()
	worst[r] = maxf(worst.get(r, 0.0), s[0])
	print("PC test: first: %-6s %-9s: %4d pictures, usual %.1f ms, over %d ms: %d, the longest %s" % [r, what, s.size(), s[s.size() / 2], LIMIT, L.filter(func(x): return x > LIMIT).size(), ", ".join(s.slice(0, 6).map(func(x): return "%.0f" % x))])
