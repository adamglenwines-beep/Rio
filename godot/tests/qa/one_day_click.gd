extends RefCounted
## DAY1: real clicks in the running game: on people who walk (from several sides), just beside them, on houses and buildings; then what lets them go and what does not. And, with --out=<folder>, pictures.
## -- --play --plotdraw --askplots --qasave=late --qa=res://tests/qa/one_day_click.gd [--out=DIR] [--shots=lane,stairs,door,end] [--errand=who,nth,from_hour,seconds]
const QA := preload("res://tests/qa/qa.gd")
const Day := preload("res://tests/qa/one_day.gd")
const Roofs := preload("res://scripts/one_day_roofs.gd")
var m
var f
var V: OneDayView
var bad := 0
var good := 0
var _beat := 0
var day


func _is(what: String, ok: bool) -> void:
	if ok: good += 1
	else:
		bad += 1
		print("DAY1C FAIL ", what)


func _frames(n: int) -> void:
	for i in n: await m.get_tree().process_frame


func _window(p: Vector2) -> Vector2:
	return m.get_viewport().get_screen_transform() * p


func _button(p: Vector2, b := MOUSE_BUTTON_LEFT) -> void:
	p = _window(p)
	for down in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = b
		e.pressed = down
		e.position = p
		e.global_position = p
		Input.parse_input_event(e)
		await _frames(1)


func _drag(p: Vector2, by: Vector2, mask: int) -> void:
	p = _window(p)
	var e := InputEventMouseMotion.new()
	e.position = p
	e.global_position = p
	e.relative = by
	e.button_mask = mask
	Input.parse_input_event(e)
	await _frames(1)


func _key(k: Key) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.keycode = k
		e.physical_keycode = k
		e.pressed = down
		Input.parse_input_event(e)
		await _frames(1)


## Everybody on foot at this moment: [person, where they are drawn], as the drawing works it out.
func _all(every := false) -> Array:                       # (every: also who has only just set out, or is nearly there)
	var out := []
	var hour: float = f.live_hour()
	for t in f.movers.trips:
		if t.kind == "people" and Coin.clock > float(t.start) + (0.0 if every else 2.0) and Coin.clock < float(t.end) - (0.0 if every else 4.0):
			var w := Movers.where(t, Coin.clock)
			var side := float(t.aside)
			if t.has("room"):
				var r: PackedFloat32Array = t.room[1 if w.back else 0]
				side = minf(side, lerpf(r[int(w.i) - 1], r[int(w.i)], float(w.u)))
			if w.seen: out.append([OneDay.by_walk(f, t), Vector3(w.at.x - w.dir.y * side, w.y, w.at.y + w.dir.x * side)])
	for c in f.live_view.carriers:
		if str(c.ld.who) in ["mule", "cart"] or not every and float(c.ld.arrive) < hour + 0.06: continue
		var W: Dictionary = f.live_view.where_load(c.ld, LiveFish.towns[c.tid], hour)
		var w: Dictionary = W.get("w", {})
		if w.is_empty(): continue
		var by: float = f.live_view._figure(str(c.ld.who), str(c.carrier), [c.ld.left, c.ld.arrive, c.back], "", 0, str(c.ld.who) == "handcart").g.aside + float(W.by)
		if w.has("room"): by = minf(by, lerpf(w.room[1 if w.back else 0][int(w.i) - 1], w.room[1 if w.back else 0][int(w.i)], float(w.u)))
		if w.has("room") and by < 0.0: by = maxf(by, -lerpf(w.room[0 if w.back else 1][int(w.i) - 1], w.room[0 if w.back else 1][int(w.i)], float(w.u)))
		out.append([V.person(c), Vector3(w.at.x - w.dir.y * by, w.y, w.at.y + w.dir.x * by)])
	return out


func run(game) -> void:
	m = game
	f = m.field
	V = f.one_day
	day = Day.new()
	day.f = f
	day.V = V
	var tree: SceneTree = m.get_tree()
	Play.ready(); Play.cfg["autosave"] = false
	MoversView.on = true
	var vp: Viewport = m.get_viewport()
	vp.scaling_3d_scale = 0.25
	vp.disable_3d = true
	_beats()
	Growth.speed = "paused"
	await _frames(60)
	while not f._steps.is_empty(): await tree.process_frame
	f.set_tool("select")
	vp.disable_3d = true
	if QA.arg("errand") != "":
		await _film(QA.arg("errand").split(","))
		tree.quit(0); return
	if not QA.has("noclicks"):
		await _clicks()
	vp.scaling_3d_scale = 1.0
	if QA.arg("out") != "":
		for s in QA.arg("shots", "lane,stairs,door,end").split(","):
			await _shot(s)
	print("DAY1C clicks: %d right, %d wrong: %s" % [good, bad, "PASS" if bad == 0 else "FAIL"])
	tree.quit(0 if bad == 0 else 1)


## A sign of life for whoever watches the run.
func _beats() -> void:
	while true:
		await m.get_tree().process_frame
		if Time.get_ticks_msec() < _beat + 20000: continue
		_beat = Time.get_ticks_msec()
		print("DAY1B %.2f %d" % [f.live_hour(), Engine.get_process_frames()])


func _until(hour: float) -> void:
	m.get_viewport().disable_3d = true
	Growth.speed = "fast"
	while f.live_hour() < hour: await m.get_tree().process_frame
	Growth.speed = "slow"
	await _frames(4)


func _clicks() -> void:
	var middle: Vector2 = m.get_viewport().get_visible_rect().size * 0.5
	var asked := 0
	var miss := 0
	for hour in [7.0, 9.0, 11.5, 15.0]:
		await _until(hour)
		var all := _all()
		var step := maxi(1, all.size() / 9)
		for i in range(0, all.size(), step):
			var now := _all().filter(func(e): return OneDay.same(e[0], all[i][0]))
			if now.is_empty(): continue
			var P: Dictionary = now[0][0]
			V.let_go()
			var turn := asked * 0.9                             # (from a side where there is no house in between, if there is one)
			for k in 12:
				if V._roofs().sees(now[0][1] + Roofs._dir(turn, deg_to_rad(-42.0)) * (22.0 + 6.0 * (asked % 4)), now[0][1] + Vector3(0, 1.2, 0)) or asked % 9 == 0: break
				turn += TAU / 12.0
			m.cam.set_view({"target": now[0][1], "yaw": rad_to_deg(turn), "pitch": -42.0, "dist": 22.0 + 6.0 * (asked % 4), "fov": 45.0})
			asked += 1
			await _frames(2)
			now = _all().filter(func(e): return OneDay.same(e[0], P))
			if now.is_empty() or (now[0][1] as Vector3).distance_to(m.cam.target) > 3.0: continue
			var at: Vector3 = now[0][1]
			var eye: Vector3 = m.cam.global_position
			var px: Vector2 = m.cam.unproject_position(at + Vector3(0, 0.9, 0))
			var hid: bool = not V._roofs().sees(eye, at + Vector3(0, 1.2, 0))
			await _button(px)
			if hid:
				miss += 1
				_is("somebody behind a house cannot be clicked", not V.on() or not OneDay.same(V.who, P))
				continue
			_is("a click on %s at %.1f" % [str(P.get("id", P.get("why"))), hour], V.on())
			if not V.on():
				print("DAY1C   at ", at, " on the picture ", px, " looked at ", m.cam.target, " led ", m.cam.led, " from ", eye.distance_to(at), " m; now ", _all().filter(func(e): return OneDay.same(e[0], P)), " card ", f.carrier_open, f.picked, " covered ", V._roofs().covered(at), " just before it: ", V.under(px).keys(), " ", f.live_view.carriers.filter(func(c): return str(c.carrier) == str(P.get("id"))).map(func(c): return [c.ld.left, c.ld.arrive, f.live_hour()]))
			if not V.on(): continue
			if not OneDay.same(V.who, P):                        # somebody else stands right there?
				var o := _all(true).filter(func(e): return OneDay.same(e[0], V.who))
				_is("another one was meant: %s, not %s" % [str(V.who.get("id", V.who.get("why"))), str(P.get("id", P.get("why")))], not o.is_empty() and m.cam.unproject_position(o[0][1]).distance_to(m.cam.unproject_position(at)) < 60.0)
			_is("no card opens", f.picked == null and f.carrier_open.is_empty())
			await _frames(30)
			_is("still followed after a second and a half", V.on())
			# turned and zoomed: they stay; moved: gone
			await _button(middle, MOUSE_BUTTON_WHEEL_UP)
			await _drag(middle, Vector2(40, 5), MOUSE_BUTTON_MASK_MIDDLE)
			_is("turned and zoomed: still followed", V.on())
			match asked % 4:
				0:
					await _drag(middle, Vector2(30, 0), MOUSE_BUTTON_MASK_RIGHT)
					_is("the map moved: let go", not V.on())
				1:
					await _key(KEY_ESCAPE)
					_is("Esc: let go", not V.on())
				2:
					f.set_tool("road")
					await _frames(2)
					_is("a tool taken: let go", not V.on())
					f.set_tool("select")
				3:
					var h = f.plots.houses[(asked * 7) % f.plots.houses.size()]
					var spot := Vector2.INF
					await _frames(60)                                    # (the zoom comes to rest)
					for x in range(60, int(middle.x * 2.0) - 60, 40):
						for y in range(120, int(middle.y * 2.0) - 260, 40):
							if f.house_under(Vector2(x, y)) != null and f.house_under(Vector2(x + 14, y + 14)) == f.house_under(Vector2(x, y)) and f.house_under(Vector2(x - 14, y - 14)) == f.house_under(Vector2(x, y)) and V.under(Vector2(x, y)).is_empty(): spot = Vector2(x, y)
					if spot != Vector2.INF:
						h = f.house_under(spot)
						await _button(spot)
						_is("a click on a house: let go", not V.on())
						_is("and the house's card opens (or that of the number over a carrier) %s %s" % [spot, f.note], f.picked != null or not f.carrier_open.is_empty() or f.house_under(spot) == null)
						f.close_picker()
	print("DAY1C asked %d, of them behind a house %d" % [asked, miss])
	# where nobody is, everything is as before
	var n := 0
	await _until(16.0)
	for view in 4:
		V.let_go()
		var h0: Dictionary = f.plots.houses[view * 11 % f.plots.houses.size()]
		m.cam.set_view({"target": Vector3(h0.m.x, float(h0.get("floor_y", 2.0)), h0.m.y), "yaw": view * 80.0, "pitch": -45.0, "dist": 60.0, "fov": 45.0})
		await _frames(3)
		for x in range(200, int(middle.x * 2.0) - 200, 170):
			for y in range(150, int(middle.y * 2.0) - 250, 120):
				var p := Vector2(x, y)
				if not V.under(p).is_empty(): continue
				var h = f.house_under(p)
				var s = f.service_under(p) if h == null else null
				f.picked = null
				await _button(p)
				n += 1
				_is("nobody there: nobody followed", not V.on())
				if h != null: _is("a house's card at %s" % p, f.picked == h.m)
				elif s != null: _is("a building's card at %s: %s, %s, %s" % [p, str(s.kind), f.note, f.picked], f.picked == null and f.note == "")
				f.close_picker()
	print("DAY1C clicks where nobody is: %d" % n)
	# just beside somebody: not on them
	var beside := 0
	for e in _all().slice(0, 12):
		m.cam.set_view({"target": e[1], "yaw": 30.0, "pitch": -45.0, "dist": 25.0, "fov": 45.0})
		await _frames(2)
		var p2: Vector2 = m.cam.unproject_position(m.cam.target) + Vector2(70, 0)
		if V.under(p2).is_empty():
			await _button(p2)
			beside += 1
			_is("beside somebody: not followed", not V.on())
			f.close_picker()
	print("DAY1C beside: %d" % beside)
	m.cam.set_view({"target": Vector3(80, 4, -50), "yaw": 35.0, "pitch": -40.0, "dist": 90.0, "fov": 45.0})
	await _frames(3)
	var t0 := Time.get_ticks_usec()
	for i in 100: V.under(Vector2(300 + (i % 10) * 100, 200 + (i / 10) * 45))
	print("DAY1C a look at who is under the pointer: %.3f ms (at most ten a second, only while it moves)" % ((Time.get_ticks_usec() - t0) / 100000.0))


func _follow(sort: String, nth := 0, tries := 4000) -> bool:
	for i in tries:
		var P: Dictionary = day._find(sort, nth)
		if not P.is_empty():
			m.cam.set_view({"target": Vector3(80, 4, -50), "yaw": 35.0, "pitch": -40.0, "dist": 60.0, "fov": 45.0})
			await _frames(2)
			V.follow(P)
			return true
		await _frames(1)
	return false


func _pic(name: String) -> void:
	m.get_viewport().disable_3d = false
	await QA.snap(m, QA.arg("out") + "/" + name + ".jpg", 14)
	m.get_viewport().disable_3d = true
	print("DAY1C picture %s: %s at %.2f | s %.1f pitch %.0f arm %.1f lift %.2f" % [name, V.said, f.live_hour(), V._s, rad_to_deg(V._pitch), V._arm, V._lift])


func _shot(what: String) -> void:
	V.let_go()
	match what:
		"lane":
			var k := 0
			for e in [["water", 1, 7.5], ["p2", 2, 9.0], ["porter", 0, 10.0], ["c2", 0, 11.0], ["sell", 1, 8.0]]:
				k += 1
				await _until(maxf(f.live_hour(), float(e[2])) if f.live_hour() < 30.0 else 0.0)
				if not await _follow(e[0], e[1]): continue
				await _frames(120)
				if V.on(): await _pic("lane%d" % k)
		"stairs":
			var n := 0
			for i in 60:
				V.let_go()
				var all := _all()
				if all.is_empty(): await _frames(40); continue
				V.follow(all[(i * 5) % all.size()][0])
				for j in 400:
					await _frames(1)
					if not V.on() or V._way.is_empty() or V.state.get("over", true) or j > 60 and V._to * (float(V._way.to) - V._s) < 3.0: break
					var a: Vector3 = V._spot(clampf(V._s - 1.5, 0.0, V._way.len))
					var b: Vector3 = V._spot(clampf(V._s + 2.5, 0.0, V._way.len))
					if j > 60 and absf(a.y - b.y) > 1.3:
						n += 1
						await _pic("stairs%d" % n)
						break
				if n >= 3: return
		"door":
			for k in ["p2", "p1"]:
				if not await _follow(k, 1): continue
				for i in 9000:
					await _frames(1)
					if not V.on() or V.state.over and V.state.does == "home": break
				await _frames(60)
				if V.on(): await _pic("door_" + k)
				V.let_go()
		"end":
			await _next_morning()
			for k in [["porter", 0], ["c2", 2], ["porter", 2]]:
				if not await _follow(k[0], k[1]): continue
				await _until(17.8)
				if V.on(): await _pic("end_%s%d" % k)
				V.let_go()
				await _next_morning()


func _next_morning() -> void:
	Growth.speed = "fast"
	while f.live_hour() > 8.0: await _frames(1)
	while f.live_hour() < 6.3: await _frames(1)
	Growth.speed = "slow"


## One person from door to door, for a film, 12 pictures a second: --errand=<x>,<z>,<hour>,<seconds>: the first walk for water from the house at x, z after that hour.
func _film(a: PackedStringArray) -> void:
	await _until(float(a[2]))
	var P := {}
	while P.is_empty():
		await _frames(1)
		for t in f.movers.trips:
			if OneDay.why_of(t) == "water" and (t.path[0] as Vector2).distance_to(Vector2(float(a[0]), float(a[1]))) < 1.0 and Coin.clock > float(t.start) + 0.5 and Coin.clock < float(t.start) + 6.0:
				P = OneDay.by_walk(f, t)
	m.cam.set_view({"target": Vector3(float(a[0]), 3.0, float(a[1])), "yaw": 35.0, "pitch": -38.0, "dist": 48.0, "fov": 45.0})
	V.follow(P)
	var vp: Viewport = m.get_viewport()
	var out := QA.arg("out")
	DirAccess.make_dir_recursive_absolute(out)
	RoofTiles.pump(-1.0)
	vp.disable_3d = false
	vp.scaling_3d_scale = 1.0
	await _frames(12)
	for i in int(float(a[3]) * 12.0):
		await RenderingServer.frame_post_draw
		vp.get_texture().get_image().save_jpg("%s/f%04d.jpg" % [out, i], 0.85)
		if i % 60 == 0: print("DAY1C film %d %s" % [i, V.said])
		await _frames(1)
