extends RefCounted
## LIGHT2, step 2 (30 Dec 2026): what the real map of light costs or saves on his PC, and the longest picture while a map is made. A measuring tool only; nothing is kept.
## (days -24; called by pc_test.gd)   godot --path godot -- --play --plotdraw --askplots --qasave=late --qa=res://tests/qa/shade_map_time.gd [--short] [--views=usual,close] [--shot=x.jpg]
## A High as it is. M the map at rest: read by everything, no dark corners, fill and bounce on the sea only. W the same while the points are worked out anew without a pause (in play that is so for part of the time, as the sun moves).
## Then: how long each picture took while the map was switched on for the first time, step by step, beside as many pictures without it.
const QA := preload("res://tests/qa/qa.gd")
const WAYS := {"A": "High as it is", "M": "the map at rest", "W": "the map being worked out"}
var main
var tree: SceneTree
var rid: RID
var map
var short := false
var began := 0
var faults := 0
var way := "A"


func run(m) -> void:
	main = m
	tree = m.get_tree()
	began = Time.get_ticks_msec()
	short = QA.has("short")
	if not short:
		tree.create_timer(QA.arg("most", "720").to_float(), true, false, true).timeout.connect(func():
			print("PC test: map: STOPPED: it took too long; what is printed so far may still be read")
			tree.quit())
	var vp: Viewport = m.get_viewport()
	rid = vp.get_viewport_rid()
	Play.cfg["autosave"] = false
	Growth.speed = "paused"
	PlotField.spread = true
	MoversView.on = true
	vp.disable_3d = short
	for i in 60: await tree.process_frame
	while not m.field._steps.is_empty(): await tree.process_frame
	var Q: Object = load("res://scripts/quality.gd")
	Q.call("ready")
	Q.call("set_level", "high", false)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	RenderingServer.viewport_set_measure_render_time(rid, true)
	map = m.get_node_or_null("ShadeMap")
	if map == null or not map.can():
		_fault("this version has no map of light")
		tree.quit()
		return
	if m.field.game_ui: m.field.game_ui.hidden = true
	for u in m.get_children() + m.field.get_children():
		if (u is CanvasLayer or u is CanvasItem) and u.visible: u.visible = false
	print("PC test: map: %s, %s, Godot %s, window %s, smoothing %d, dark corners %s" % [RenderingServer.get_video_adapter_name(), OS.get_processor_name(), Engine.get_version_info().string,
		str(tree.root.size), [0, 2, 4, 8][vp.msaa_3d], "on" if Q.call("corners") else "OFF: NOT AS EXPECTED"])
	var big: int = Towns.ids()[0]
	for t in Towns.ids():
		if Play.families(int(t)) > Play.families(big): big = int(t)
	var well: Vector2 = Towns.book(big).at
	var spot := Vector3(well.x, maxf(0.0, m.cam.ground_h(well.x, well.y)), well.y)
	_view("usual", spot)
	Coin.clock = float(Coin.cfg.rent.every_seconds) * 0.42         # about ten in the morning
	Growth.speed = "slow"
	await _measure(0.0 if short else 6.0, 60)
	vp.disable_3d = false
	await _making()
	var tables := []
	var rounds := int(QA.arg("rounds", "1" if short else "4"))
	for v in QA.arg("views", "usual,close").split(","):
		_view(v, spot)
		Growth.speed = "slow"
		await _measure(0.0 if short else 4.0, 30 if short else 60)
		Growth.speed = "paused"
		for i in 40: await tree.process_frame
		Engine.time_scale = 0.0
		RoofTiles.pump(-1.0)
		for i in 60: await tree.process_frame
		await _proof(v)
		tables += await _turns(v, "a pause", rounds, 0.0 if short else 1.5)
		Engine.time_scale = 1.0
		Growth.speed = "slow"
		tables += await _turns(v, "played at 1x", rounds, 0.0 if short else 3.0)
		Growth.speed = "paused"
	for l in tables: print(l)
	if tables.is_empty(): _fault("nothing was measured")
	print("PC test: map: %s" % ("everything was as expected: the numbers count" if faults == 0 else "%d THINGS WERE NOT AS EXPECTED (see above): THE NUMBERS DO NOT COUNT" % faults))
	print("PC test: map: done after %d s" % ((Time.get_ticks_msec() - began) / 1000))
	Engine.time_scale = 1.0
	tree.quit()


func _view(v: String, spot: Vector3) -> void:
	var dist: float = {"usual": 60.0, "close": 22.0, "high": 120.0}[v]
	main.cam.set_view({"target": spot, "yaw": 75.0 if v != "close" else _clear_side(spot, dist), "pitch": -36.0, "dist": dist, "fov": 45.0})


## The map is switched on in play, for the first time: how long did each picture take? Beside it: the same game just before, for ten seconds.
func _making() -> void:
	var base := []
	var t := Time.get_ticks_usec()
	var t0 := t
	while base.size() < 4 or not short and t - t0 < 10000000:
		await tree.process_frame
		var t2 := Time.get_ticks_usec()
		base.append((t2 - t) / 1000.0)
		t = t2
	print("PC test: map: MAKING before: %s" % _long(base))
	for again in 1 if short else 2:
		var by := {}
		var order := []
		t0 = Time.get_ticks_usec()
		t = t0
		map.switch(true)
		var last: String = "switch"
		while (map.step != "ready" or map.weight < 1.0 or by.get("ready", []).size() < (3 if short else 200)) and Time.get_ticks_usec() - t0 < (900 if short else 400) * 1000000:
			await tree.process_frame
			var t2 := Time.get_ticks_usec()
			if not by.has(last): by[last] = []; order.append(last)
			by[last].append((t2 - t) / 1000.0)
			t = t2
			last = map.step
		if map.step != "ready": _fault("no map after %d s: step %s, %s" % [(t - t0) / 1000000, map.step, map.why])
		for k in order: print("PC test: map: MAKING %s, step %-6s: %s" % ["the first time" if again == 0 else "again", k, _long(by[k])])
		print("PC test: map: MAKING box %s, %s points, %.1f MB on the card, %d materials, %d shaders, there after %.1f s" % [str(map.box.size), str(map._n), (map._n.x * map._n.y * map._n.z * 48 + map._hm.x * map._hm.y * 12) / 1048576.0,
			map._mats.size(), map._copies.size(), (t - t0) / 1.0e6])
		if again == 0 and not short:
			map.switch(false)
			for i in 60: await tree.process_frame


static func _long(L: Array) -> String:
	var s := L.duplicate()
	s.sort()
	s.reverse()
	return "%4d pictures, usual %.1f ms, the longest %s" % [s.size(), _mid(L), ", ".join(s.slice(0, 5).map(func(x): return "%.0f" % x))]


func _go(w: String) -> void:
	if (w == "A") != map._aside: map.aside(w == "A")
	way = w
	map._sun_done = map._sun_way()
	map._stale = false


## W: the points anew, without a pause.
func _keep_on() -> void:
	if way == "W" and map._jobs.is_empty(): map._plan_all(1)
	elif way == "M":
		map._jobs = []
		map._again = 0.0
		map._sun_done = map._sun_way()
		map._stale = false


func _proof(v: String) -> void:
	var a := await _photo("A")
	var b := await _photo("M")
	RenderingServer.global_shader_parameter_set(&"sm_map", map._none)
	var c := await _photo("M")
	RenderingServer.global_shader_parameter_set(&"sm_map", map._pic)
	var a2 := await _photo("A")
	print("PC test: map: PROOF %s | the map changes %.0f %% of the picture; without what it holds %.0f %%; as it was, again: %.2f %%" % [v, _other(a, b), _other(b, c), _other(a, a2)])
	if _other(b, c) < 5.0: _fault("the map is hardly read")
	if _other(a, a2) > 1.0: _fault("the old picture did not come back")
	var shot := QA.arg("shot")
	if shot != "":
		a.save_jpg(shot.replace(".jpg", "-%s-old.jpg" % v), 0.88)
		b.save_jpg(shot.replace(".jpg", "-%s-new.jpg" % v), 0.88)


func _photo(w: String) -> Image:
	_go(w)
	for i in 4: await tree.process_frame
	await RenderingServer.frame_post_draw
	var im: Image = main.get_viewport().get_texture().get_image()
	im.convert(Image.FORMAT_RGB8)
	return im


## A M W A, then W M A ... Each round counts against its own A.
func _turns(v: String, how: String, rounds: int, secs: float) -> Array:
	var card := {"A": [], "M": [], "W": []}
	var pic := {"A": [], "M": [], "W": []}
	var gain := {"M": [], "W": []}
	var noise := 0.0
	for r in rounds:
		var got := {}
		var twice := []
		for w in ["A"] + (["M", "W"] if r % 2 == 0 else ["W", "M"]) + ["A"]:
			_go(w)
			var g := await _measure(secs, 1 if short else 12)
			if w == "A": twice.append(g)
			else: got[w] = g
		got["A"] = [(twice[0][0] + twice[1][0]) * 0.5, (twice[0][1] + twice[1][1]) * 0.5]
		noise = maxf(noise, absf(twice[0][1] - twice[1][1]))
		for w in got:
			card[w].append(got[w][1]); pic[w].append(got[w][0])
			if w != "A": gain[w].append(got[w][1] - got["A"][1])
		print("PC test: map: %s, %s, round %d | the card, ms: %s | the whole picture, ms: %s" % [v, how, r + 1, ", ".join(card.keys().map(func(w): return "%s %.1f" % [w, got[w][1]])), ", ".join(card.keys().map(func(w): return "%s %.1f" % [w, got[w][0]]))])
	_go("M")
	var out := []
	for w in card:
		out.append("PC test: map: TABLE %-6s %-12s | %s %-26s | the card %5.1f ms%s | the whole picture %5.1f ms" % [v, how, w, WAYS[w], _mid(card[w]),
			"" if w == "A" else " (%+.1f against A; the rounds: %+.1f to %+.1f)" % [_mid(gain[w]), gain[w].min(), gain[w].max()], _mid(pic[w])])
	out.append("PC test: map: TABLE %-6s %-12s | A against A differs by up to %.1f | IN SHORT: with the map High is %s" % [v, how, noise,
		"%.1f ms FASTER" % -_mid(gain["M"]) if gain["M"].max() < -noise else "%.1f ms SLOWER" % _mid(gain["M"]) if gain["M"].min() > noise else "NOT CLEARLY FASTER (%+.1f)" % _mid(gain["M"])])
	return out


func _fault(what: String) -> void:
	faults += 1
	print("PC test: map: NOT AS EXPECTED: " + what)


func _measure(secs: float, least: int) -> Array:
	for i in (3 if short else 5): await tree.process_frame
	var t0 := Time.get_ticks_usec()
	while not short and Time.get_ticks_usec() - t0 < (250000 if Growth.speed == "paused" else 700000): await tree.process_frame
	var all := []
	var gpu := []
	t0 = Time.get_ticks_usec()
	var t := t0
	while all.size() < least or Time.get_ticks_usec() - t0 < secs * 1.0e6:
		_keep_on()
		await tree.process_frame
		var t2 := Time.get_ticks_usec()
		all.append((t2 - t) / 1000.0)
		t = t2
		gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
	return [_mid(all), _mid(gpu)]


static func _other(a: Image, b: Image, least := 2) -> float:
	var x := a.get_data()
	var y := b.get_data()
	var n := 0
	var all := 0
	for i in range(0, x.size() - 2, 21):
		all += 1
		if absi(x[i] - y[i]) > least or absi(x[i + 1] - y[i + 1]) > least or absi(x[i + 2] - y[i + 2]) > least: n += 1
	return 100.0 * n / maxi(1, all)


static func _mid(L: Array) -> float:
	var s := L.duplicate()
	s.sort()
	return (s[(s.size() - 1) / 2] + s[s.size() / 2]) * 0.5


static func _at(h: Dictionary) -> Vector2:
	return h.m if h.has("m") else ((h.a as Vector2) + h.b) * 0.5


func _clear_side(spot: Vector3, dist: float) -> float:
	var at := []
	for h in main.field.plots.houses: at.append(_at(h))
	var best := 75.0
	var most := -1.0
	for k in 8:
		main.cam.set_view({"target": spot, "yaw": 75.0 + 45.0 * k, "pitch": -36.0, "dist": dist, "fov": 45.0})
		var eye := Vector2(main.cam.global_position.x, main.cam.global_position.z)
		var room := 1.0e6
		for h in at: room = minf(room, h.distance_to(Geometry2D.get_closest_point_to_segment(h, eye, Vector2(spot.x, spot.z))))
		if room > most + 0.01: most = room; best = 75.0 + 45.0 * k
	return best
