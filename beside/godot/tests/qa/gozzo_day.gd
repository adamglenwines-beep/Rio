extends "res://tests/qa/fishing_day.gd"
## H1: pictures, a film and timings of the fishing boats of a late save as the day goes by itself (the game's own loop), PC renderer:
##   godot --path godot --rendering-method forward_plus ... --fixed-fps 15 -- --play --plotdraw --askplots --qasave=late --qa=res://tests/qa/gozzo_day.gd --out=/tmp/x
## New boats first: it writes down in --out/views.json where it stood. Then the same again with --oldgozzo: the same places and (but for the boats under
## way, which then row at other times) the same seconds. --only=row,fish,land,moored,beach,night. --film: a boat rowing out, a picture for each frame, --secs=12.
## --newtown: without a save, 18 boats of nobody at a dock (a third of the memory), for --film, --cost and --only=night.
## --cost: the frame with all boats out, new and old taking turns (--turns=5 --frames=5): time, work of the processor, draw calls, triangles, memory.

const ROW := "fish:95.7,-20.9:0"
const DECK := "fish:520.1,100.3:0"
const BEACH := "fish:87.6,-58.0:0"
var _out := ""
var _views := {}


func run(m_) -> void:
	m = m_
	f = m.field
	Play.ready()
	Play.cfg["autosave"] = false
	_out = QA.arg("out", "/tmp/gozzo_day")
	QA.prep(m, 10.0)
	for i in 6:
		await m.get_tree().process_frame
	if QA.has("newtown"):                                       # no save: gozzo.gd's cove with a dock and 18 boats (a third of the memory): for --film and --only=night
		var g = load("res://tests/qa/gozzo.gd").new()
		g.m = m
		g.f = f
		f.set_meta("qa_fleet", g)
		g._harbour(18)
		f.fishing_day().look()
		for b in _boats():
			var D: Dictionary = b.get_meta("trip", {})
			print("QA day: %s %s%s leaves %.0f, home %.0f" % [b.get_meta("place"), str(f.moorings().spot(str(b.get_meta("place"))).get("how")), " by night" if b.has_meta("night") else "", D.get("leave", -1.0), D.get("home", -1.0)])
	if QA.has("cost"):
		await _cost()
	elif QA.has("film"):
		await _film()
	else:
		await _all()
	print("QA day: done")
	m.get_tree().quit()


func _boat(key: String) -> Node3D:
	for b in _boats():
		if str(b.get_meta("place", "")) == key:
			return b
	return null


## Play on to this second of the day, without drawing the 3D picture. From the dawn before it, if it is over already.
func _to(t: float) -> void:
	m.get_viewport().disable_3d = true
	Growth.speed = "slow"
	Engine.time_scale = 4.0
	if Coin.clock > t:
		Coin.clock = float(Coin.cfg.rent.every_seconds) - 0.5
		var d := Records.today
		while Records.today == d:
			await m.get_tree().process_frame
	while Coin.clock < t - 1.0:
		await m.get_tree().process_frame
	Engine.time_scale = 1.0
	while Coin.clock < t:
		await m.get_tree().process_frame
	Growth.speed = "paused"
	m.get_viewport().disable_3d = false


func _all() -> void:
	var file := _out.trim_suffix("-old") + "/views.json"
	var old := not GozzoNew.on()
	if FileAccess.file_exists(file):
		_views = JSON.parse_string(FileAccess.get_file_as_string(file))
	var trip := func(k: String) -> Dictionary: return _boat(k).get_meta("trip")
	f.fishing_day().look()
	var only := QA.arg("only", "row,fish,land,moored,beach,night").split(",")
	if "row" in only:
		var t: float = lerpf(trip.call(ROW).leave, trip.call(ROW).there, 0.55) if not old else _nearest(ROW, _views["row-side"].boat)
		await _to(t)
		await _take("row-side", ROW, 80.0, -20.0, 9.5)
		await _take("row-40m", ROW, 120.0, -35.0, 40.0)
		await _take("row-150m", ROW, 120.0, -42.0, 150.0)
	if "fish" in only:
		await _to(lerpf(trip.call(ROW).there, trip.call(ROW).start, 0.5) if not old else float(_views["fish-side"].t))
		await _take("fish-side", ROW, 110.0, -24.0, 9.0)
		await _take("fish-40m", ROW, 120.0, -35.0, 40.0)
	if "land" in only:
		await _to(float(trip.call(DECK).home) + 5.0 if not old else float(_views["land-a"].t))
		if f.movers != null:
			for g in f.movers.guests:
				if g.get("crew", "") != "":
					print("QA day: ashore: %s of %s at %s" % [g.kind, g.crew, str(g.w)])
		await _take("land-a", DECK, 125.0, -30.0, 16.0)
		await _take("land-b", DECK, 215.0, -38.0, 16.0)
	if "beach" in only:
		await _to(float(trip.call(BEACH).home) + 50.0 if not old else float(_views["beach-side"].t))
		await _take("beach-side", BEACH, 60.0, -30.0, 10.0)
	if "moored" in only:
		await _to(float(trip.call(DECK).home) + 40.0 if not old else float(_views["moored-side"].t))
		await _take("moored-side", DECK, 150.0, -34.0, 9.0)
		await _take("moored-40m", DECK, 125.0, -35.0, 40.0)
	if "night" in only:
		if not QA.has("newtown"):
			await _anchovies()
		var nb: Array = _boats().filter(func(b): return b.has_meta("night"))
		if nb.is_empty():
			print("QA day: no night boat")
			return
		var k := str(nb[0].get_meta("place"))
		f.fishing_day().look()
		var t2: float = lerpf(float(nb[0].get_meta("trip").leave), float(nb[0].get_meta("trip").there), 0.6) if not old else _nearest(k, _views["night-side"].boat)
		m._set_time(21.5)
		await _to(t2)
		await _take("night-side", k, 60.0, -24.0, 9.0)
		await _take("night-40m", k, 120.0, -35.0, 40.0)


## The second of the day, on its way out, at which a boat of before H1 is nearest to this place.
func _nearest(key: String, at: Array) -> float:
	var b := _boat(key)
	var was := Coin.clock
	var best := INF
	var out := 0.0
	var day := float(Coin.cfg.rent.every_seconds)
	var from := 0.0 if not b.has_meta("night") else day * 0.8
	for i in 800:
		Coin.clock = from + i * 0.2
		f._sail_boats()
		var d := Vector2(b.position.x, b.position.z).distance_to(Vector2(at[0], at[1]))
		if d < best:
			best = d
			out = Coin.clock
	Coin.clock = was
	print("QA day: the old boat passes at %.1f m, at %.1f s" % [best, out])
	return out


func _take(name: String, key: String, yaw: float, pitch: float, dist: float) -> void:
	var b := _boat(key)
	if b == null:
		print("QA day: no boat ", key)
		return
	var at := b.position
	var turn := rad_to_deg(b.transform.basis.get_euler().y)
	var clock := Coin.clock
	if _views.has(name) and not GozzoNew.on():                     # where the new one was looked at from
		var V: Dictionary = _views[name]
		turn = float(V.turn)
		if not (name.begins_with("fish") or name.begins_with("row") or name.begins_with("night")):   # (at sea the camera stands by the boat: the old one had other ways)
			at = Vector3(V.boat[0], 0.0, V.boat[1])
	else:
		_views[name] = {"boat": [at.x, at.z], "turn": turn, "t": clock}
		DirAccess.make_dir_recursive_absolute(_out)
		FileAccess.open(_out + "/views.json", FileAccess.WRITE).store_string(JSON.stringify(_views))
	QA.look(m, Vector3(at.x, 0.4, at.z), turn + yaw, pitch, dist, 45.0)
	var t0 := Time.get_ticks_msec()
	if DisplayServer.get_name() != "headless" and not FileAccess.file_exists("%s/%s.png" % [_out, name]):   # (one there already is kept; without a window: only where and when)
		await QA.snap(m, "%s/%s.png" % [_out, name], 7)
	print("QA day: %s: %s at %s, %.1f s of the day, %d ms" % [name, key, str(b.position.snapped(Vector3(0.1, 0.1, 0.1))), clock, Time.get_ticks_msec() - t0])


## A boat rowing out: the camera goes along beside it.
func _film() -> void:
	var key := QA.arg("boat", DECK)
	var b := _boat(key)
	f.fishing_day().look()
	f.boat_ways().look(true)                                    # (a boat may leave a little later, out of another's way)
	var leaves := float(f.boat_hours(b, f.fish_hours()).out_from) * float(Coin.cfg.rent.every_seconds)
	var n := int(float(QA.arg("secs", "12")) * 15.0)
	var from := leaves + float(QA.arg("after", "9"))
	QA.look(m, Vector3(b.position.x, 0.6, b.position.z), 0.0, -24.0, 14.0, 45.0)
	await _to(from)
	b = _boat(key)
	var yaw := rad_to_deg(b.transform.basis.get_euler().y)
	Growth.speed = "slow"
	for i in n + 6:
		var at := b.position
		QA.look(m, Vector3(at.x, 0.6, at.z), yaw + float(QA.arg("yaw", "118")) - 30.0 * i / n, -24.0, 13.0, 45.0)
		await m.get_tree().process_frame
		if DisplayServer.get_name() == "headless":                  # (without a window: where it is, and what is near it)
			if i % 30 == 0:
				var all := _boats() + f.moored_node.get_children()
				print("QA day: film %d: %s heading %.0f, others: %s" % [i, str(b.position.snapped(Vector3.ONE)), rad_to_deg(b.transform.basis.get_euler().y), ", ".join(all.filter(func(o): return o != b and o.position.distance_to(b.position) < 22.0).map(func(o): return "%s %s" % [o.get_meta("place", o.name), str((o.position - b.position).snapped(Vector3.ONE))]))])
			continue
		await RenderingServer.frame_post_draw
		if i >= 6:
			DirAccess.make_dir_recursive_absolute(_out)
			m.get_viewport().get_texture().get_image().save_jpg("%s/f%04d.jpg" % [_out, i - 6], 0.95)
	print("QA day: %d pictures, from %.1f to %.1f s of the day, %s" % [n, from, Coin.clock, str(b.position)])


static func _work() -> float:                                    # seconds of processor this game has used so far, all its threads
	var s := FileAccess.open("/proc/self/stat", FileAccess.READ).get_line().get_slice(") ", 1).split(" ")
	return (float(s[11]) + float(s[12])) / 100.0


func _cost() -> void:
	var t := {}
	await _to(95.0)
	var mid := Vector3.ZERO
	var near := _boats().filter(func(b): return b.position.x < 300.0)
	for b in near:
		mid += Vector3(b.position.x, 0.0, b.position.z) / near.size()
	for turn in int(QA.arg("turns", "5")):
		for new in ([false, true] if turn % 2 == 0 else [true, false]):
			StoneRun.set_on("gozzo", new)
			m._stone_switched("gozzo")
			if f.has_meta("qa_fleet"):
				f.get_meta("qa_fleet")._draw_fleet()
			await m.get_tree().process_frame
			for v in [["usual", 150.0], ["near", 45.0]]:
				QA.look(m, mid, 120.0, -42.0, v[1])
				for k in 3:
					await m.get_tree().process_frame
				var fr := []
				var w0 := _work()
				var n := int(QA.arg("frames", "5"))
				for k in n:
					Coin.clock += 0.02
					var t0 := Time.get_ticks_usec()
					await RenderingServer.frame_post_draw
					await m.get_tree().process_frame
					fr.append((Time.get_ticks_usec() - t0) / 1000.0)
				fr.sort()
				var key := "%s %s" % [v[0], "new" if new else "old"]
				(t.get_or_add(key + " frame ms", []) as Array).append(fr[n / 2])
				(t.get_or_add(key + " work ms", []) as Array).append((_work() - w0) * 1000.0 / n)
				if turn < 2:
					print("QA cost %s: %d boats, %d at sea; %d draw calls, %d triangles, graphics memory %.1f MB (pictures %.1f, meshes %.1f), objects %d" % [key, _boats().size(), _boats().filter(func(b): return Vector2(b.position.x, b.position.z).distance_to(b.get_meta("home")) > 0.12).size(),
						RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),
						RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576.0, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED) / 1048576.0, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_BUFFER_MEM_USED) / 1048576.0, Performance.get_monitor(Performance.OBJECT_COUNT)])
			var t1 := Time.get_ticks_usec()
			for k in 300:
				Coin.clock += 0.016
				f._sail_boats()
			(t.get_or_add("script, the boats moved, %s us" % ("new" if new else "old"), []) as Array).append((Time.get_ticks_usec() - t1) / 300.0)
			Coin.clock = 95.0
	var keys := t.keys()
	keys.sort()
	for k in keys:
		var a: Array = (t[k] as Array).duplicate()
		var mean: float = a.reduce(func(x, y): return x + y) / a.size()
		a.sort()
		print("QA cost %s: middle %.1f, mean %.1f, each %s" % [k, a[a.size() / 2], mean, str((t[k] as Array).map(func(x): return snappedf(x, 0.1)))])
