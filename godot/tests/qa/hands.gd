extends RefCounted
const QA := preload("res://tests/qa/qa.gd")
## E2: the people who carry, seen close by from two sides, from 30 m, from 60 m and from Adam's height, on a real save (--qasave=<slot>).
## For each kind (water home, water out, porter, picker, shopper, fisher) the hour and the place where most of them are
## together; --out=<dir>, --only=water,porter  --views=near,back,mid,far,high. Works on versions before E2 too (for the before
## picture from the same place: --spots=<file> keeps the places found, and uses them if the file is there).
## --click: as a player: from up high, zoomed in on a carrier with the mouse wheel, then a click on it: what its card says must be
## what it has in its hands. --time: what the people cost a frame, with every trip of the day out at once --times over.

var spots := {}


func run(m) -> void:
	var out := QA.arg("out", "/tmp/hands")
	var f = m.field
	MoversView.on = true
	f.movers.dirty = true
	for i in 600:
		await m.get_tree().process_frame
		if not f.movers.dirty and not f.movers._building:
			break
	print("QA hands: %d trips" % f.movers.trips.size())
	var only := QA.arg("only", "water,bucket,porter,picker,shopper,fisher").split(",")
	var views := QA.arg("views", "near,back,mid,far,high").split(",")
	var day := float(Coin.cfg.rent.every_seconds)
	var kept := QA.arg("spots", "")
	if kept != "" and FileAccess.file_exists(kept):          # the same places and hours as last time
		var K: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(kept))
		for k in K:
			spots[k] = {"n": int(K[k][0]), "at": Vector3(K[k][1], K[k][2], K[k][3]), "dir": Vector2(K[k][4], K[k][5]), "now": float(K[k][6]), "high": float(K[k][7])}
	else:
		RenderingServer.render_loop_enabled = false           # (nothing to see yet)
		var now := 20.0
		while now < day * 0.9:                                 # look through the day, a few seconds at a time
			Coin.clock = now
			for i in 2:
				await m.get_tree().process_frame
				Coin.clock = now
			_find(f, now)
			now += 3.0
		for k in spots:
			for i in 2:
				Coin.clock = spots[k].now
				await m.get_tree().process_frame
			spots[k]["high"] = _open_side(m, f, spots[k].at, -38.0, 150.0)
		RenderingServer.render_loop_enabled = true
		if kept != "":
			var K := {}
			for k in spots:
				var q: Dictionary = spots[k]
				K[k] = [q.n, q.at.x, q.at.y, q.at.z, q.dir.x, q.dir.y, q.now, q.high]
			FileAccess.open(kept, FileAccess.WRITE).store_string(JSON.stringify(K))
	print("QA hands: found ", spots.keys())
	if QA.has("click"):
		await _as_a_player(m, f, out)
	QA.prep(m, float(QA.arg("hour", "10.5")))
	for kind in only:
		if not spots.has(kind):
			print("QA hands: nobody is out as ", kind)
			continue
		var s: Dictionary = spots[kind]
		print("QA hands: %s at %.0f s, %d together, at %s" % [kind, s.now, s.n, str((s.at as Vector3).snapped(Vector3.ONE * 0.1))])
		var yaw := rad_to_deg(atan2(s.dir.x, s.dir.y))
		for v in [["near", yaw + 32.0, -14.0, 5.2], ["back", yaw + 32.0 + 178.0, -16.0, 5.6], ["mid", s.high, -34.0, 30.0], ["far", s.high, -38.0, 60.0], ["high", s.high, -38.0, 150.0]]:
			if not v[0] in views or FileAccess.file_exists("%s/%s-%s.png" % [out, kind, v[0]]):   # (a picture that is there stays: a run that was cut off goes on where it was)
				continue
			Coin.clock = s.now
			QA.look(m, (s.at as Vector3) + Vector3(0, 0.95, 0), _free(f, s.at, v[1], v[3]) if v[0] in ["near", "back"] else v[1], v[2], v[3])
			for i in 2:
				await m.get_tree().process_frame
				Coin.clock = s.now
			await QA.snap(m, "%s/%s-%s.png" % [out, kind, v[0]], 1)
		for i in 3:
			Coin.clock = s.now
			await m.get_tree().process_frame
		_agree(f)
	if QA.has("time"):
		await _time(m, f)
	print("QA hands: done")
	m.get_tree().quit()


## Everybody out now, by kind; the best place so far for each.
func _find(f, now: float) -> void:
	var all := []
	for t in f.movers.trips:
		if t.kind != "people" or now < float(t.start) or now > float(t.end):
			continue
		var w := Movers.where(t, now)
		var why := str(t.get("why", ""))
		var kind := ""
		if why == "water" and not bool(w.still):
			kind = "water" if bool(w.back) else "bucket"
		elif why == "gather" and bool(w.back):
			kind = "picker"
		elif why in ["store", "boat", "site", "founding"] and not bool(w.back) and not bool(w.still):
			kind = "porter"
		if kind != "":
			all.append([kind, Vector3(w.at.x, float(w.y), w.at.y), w.dir])
	for c in f.live_view.carriers:
		if c.has("run") or bool(c.back) or not (c.ld.who in ["person", "child", "shopper"]) or (c.ld.get("items", []) as Array).is_empty():
			continue
		all.append(["shopper" if c.ld.who == "shopper" else "fisher", c.at, Vector2(0, 1)])
	for g in f.movers.guests:                                 # (which way they look)
		for a in all:
			if a[0] in ["shopper", "fisher"] and Vector2(a[1].x, a[1].z).distance_to(g.w.at) < 0.05:
				a[2] = g.w.dir
	for a in all:
		var n := all.filter(func(b): return (b[1] as Vector3).distance_to(a[1]) < 4.0).size()
		if not spots.has(a[0]) or n > int(spots[a[0]].n):
			spots[a[0]] = {"n": n, "at": a[1], "dir": a[2], "now": now}


## The way to look (every 30 degrees) with the most people near this spot in sight, no house in front of them.
func _open_side(m, f, at: Vector3, pitch: float, dist: float, near := 40.0) -> float:
	var folk := []
	for t in f.movers.trips:
		if Coin.clock >= float(t.start) and Coin.clock <= float(t.end):
			var w := Movers.where(t, Coin.clock)
			folk.append(Vector3(w.at.x, float(w.y) + 0.9, w.at.y))
	for g in f.movers.guests:
		folk.append(Vector3(g.w.at.x, float(g.w.y) + 0.9, g.w.at.y))
	folk = folk.filter(func(p): return (p as Vector3).distance_to(at) < near)
	folk.sort_custom(func(a, b): return (a as Vector3).distance_to(at) < (b as Vector3).distance_to(at))
	var best := 40.0
	var most := -1
	for y in range(10, 370, 30):
		QA.look(m, at, y, pitch, dist)
		var n := folk.slice(0, 14).filter(func(p): return not f.house_between(p)).size()
		if n > most:
			most = n
			best = y
	return best


## The nearest way to look from which no house stands between.
func _free(f, at: Vector3, yaw: float, dist: float) -> float:
	for by: float in [0.0, 20.0, -20.0, 40.0, -40.0, 65.0, -65.0, 90.0, -90.0]:
		var y := deg_to_rad(yaw + by)
		var eye := Vector2(at.x + sin(y) * dist * 1.25, at.z + cos(y) * dist * 1.25)
		var free := true
		for h in f.plots.houses:
			var poly := PackedVector2Array(h.poly)
			for i in poly.size():
				if Geometry2D.segment_intersects_segment(Vector2(at.x, at.z), eye, poly[i], poly[(i + 1) % poly.size()]) != null:
					free = false
					break
			if not free:
				break
		if free:
			return yaw + by
	return yaw


## What a carrier's card says and what is in its hands must be the same.
func _agree(f) -> void:
	if not "hands" in f.movers:
		return
	var n := 0
	var off := 0
	for c in f.live_view.carriers:
		if c.has("run") or not (str(c.ld.who) in ["person", "child", "shopper"]):
			continue
		var sum := 0
		if not bool(c.back):
			for b in c.ld.get("items", []):
				sum += int(b[0])
		var who := "child" if str(c.ld.who) == "child" else "people"
		var here: Array = f.movers.guests.filter(func(g): return g.kind == who and (g.w.at as Vector2).distance_to(Vector2(c.at.x, c.at.z)) < 0.01)
		n += int(not here.is_empty())
		if not here.is_empty() and not here.any(func(g): return int(g.n) == sum):   # (a family walks together: more than one may be at the same spot)
			off += 1
			print("QA hands: a %s with %d of its own (%s, back %s) is drawn with %s" % [c.ld.who, sum, str(c.ld.get("items", [])), c.back, str(here.map(func(g): return "%d %s" % [int(g.n), g.good]))])
	print("QA hands: %d live carriers on foot, %d of them hold something else than the rules say; in people's hands now: %s" % [n, off, str(f.movers.hands.seen)])


## The way Adam does it: high over the town, the wheel turned over somebody carrying something until they are close, a click.
func _as_a_player(m, f, out: String) -> void:
	var ok := 0
	var tried := 0
	for kind in ["fisher", "shopper", "porter"]:
		if not spots.has(kind):
			continue
		m.get_viewport().disable_3d = true                      # (the wheel and the click do not need the picture, and it takes seconds a frame here)
		var s: Dictionary = spots[kind]
		for i in 2:
			Coin.clock = s.now
			await m.get_tree().process_frame
		QA.look(m, s.at, _open_side(m, f, s.at, -38.0, 9.0, 3.0), -38.0, 150.0)   # (a player turns the view until no house is in front)
		for i in 4:
			Coin.clock = s.now
			await m.get_tree().process_frame
		var C := {}
		for c in f.live_view.carriers:                          # the nearest to that place with something in its hands
			var n := int((c.ld if not c.has("run") else c.run).get("n", 0))
			var on_foot: bool = c.ld.get("who", "") in ["person", "child", "shopper"] if not c.has("run") else str(c.run.kind) == "people"
			if n > 0 and on_foot and not bool(c.back) and (C.is_empty() or (c.at as Vector3).distance_to(s.at) < (C.at as Vector3).distance_to(s.at)):
				C = c
		if C.is_empty():
			print("QA click: nobody with a load near the ", kind)
			continue
		var free := 0
		for y in range(0, 360, 20):                              # (and until none is in front of this one: a carrier behind a house cannot be clicked, by the rules)
			QA.look(m, C.at, y, -38.0, 9.0)
			if not f.house_between((C.at as Vector3) + Vector3(0, 0.9, 0)):
				free = y
				break
		QA.look(m, C.at, free, -38.0, 150.0)
		for i in 4:
			Coin.clock = s.now
			await m.get_tree().process_frame
		C = f.live_view.carrier_named(int(C.tid), str(C.carrier))
		tried += 1
		var turns := 0
		var cam: Camera3D = m.get_viewport().get_camera_3d()
		while m.cam.dist > 9.0 and turns < 40:                  # the wheel, over the one who carries
			var ev := InputEventMouseButton.new()
			ev.button_index = MOUSE_BUTTON_WHEEL_UP
			ev.position = cam.unproject_position((C.at as Vector3) + Vector3(0, 0.9, 0))
			ev.global_position = ev.position
			ev.pressed = true
			Input.parse_input_event(ev)
			turns += 1
			Coin.clock = s.now
			await m.get_tree().process_frame
		for i in 40:                                             # (the camera eases after it)
			Coin.clock = s.now
			await m.get_tree().process_frame
		C = f.live_view.carrier_named(int(C.tid), str(C.carrier))
		var mine := ""                                          # what is in its hands, as drawn
		for g in f.movers.guests:
			if (g.w.at as Vector2).distance_to(Vector2(C.at.x, C.at.z)) < 0.01 and g.kind in ["people", "child"]:
				mine = "%d %s" % [int(g.n), str(g.good)]
		if C.has("run"):
			mine = "%d %s" % [int(C.run.n), str(C.run.good)]
		await m._in_click(cam.unproject_position((C.at as Vector3) + Vector3(0, 0.9, 0)))
		var said := PackedStringArray()
		for lb in f.picker_box.get_children():
			if lb is Label:
				said.append(lb.text)
		var fits: bool = f.picker.visible and said.size() > 1 and mine != "" and said[1].begins_with("Carrying %s of" % mine.get_slice(" ", 0)) and said[1].contains(Records.name_of(mine.get_slice(" ", 1)))
		ok += int(fits)
		print("QA click: %s after %d turns of the wheel (%.1f m off): in its hands %s; the card: %s: %s" % [kind, turns, m.cam.dist, mine, " | ".join(said), "PASS" if fits else "FAIL"])
		m.get_viewport().disable_3d = false
		if DisplayServer.get_name() != "headless":
			for i in 2:
				Coin.clock = s.now
				await m.get_tree().process_frame
			Coin.clock = s.now
			await QA.snap(m, "%s/click-%s.png" % [out, kind], 1)
		f.close_picker()
	print("QA click: %d of %d passed" % [ok, tried])


## What the drawing of the people costs in a frame: the day's trips --times over, all out at once, in the wide view.
func _time(m, f) -> void:
	var base: Array = f.movers.trips.duplicate()
	var want := int(QA.arg("times", "4"))
	var now := 100.0
	var many := []
	for t in base:                                            # each somewhere along its way at `now`
		for k in want:
			var c: Dictionary = t.duplicate()
			var long := float(t.end) - float(t.start)
			c.start = now - long * fposmod(0.13 + 0.618 * many.size(), 1.0)
			c.end = float(c.start) + long
			many.append(c)
	f.movers.trips = many
	f.movers.dirty = false
	var at := Vector3.ZERO
	for t in base:
		at += Vector3(t.path[0].x, 6.0, t.path[0].y) / base.size()
	for v in [["wide", 40.0, -38.0, 150.0], ["near", 40.0, -24.0, 25.0]]:
		QA.look(m, at, v[1], v[2], v[3])
		var fr := []
		var us := []
		for k in int(QA.arg("frames", "40")):
			var t1 := Time.get_ticks_usec()
			Coin.clock = now + k * 0.02
			if DisplayServer.get_name() != "headless":
				await RenderingServer.frame_post_draw
			await m.get_tree().process_frame
			if k >= 6:
				fr.append((Time.get_ticks_usec() - t1) / 1000.0)
				us.append(f.movers.frame_us)
		fr.sort()
		us.sort()
		print("QA time: %s: %d trips, people out %s; people's part of the frame %d us (at best %d), frame %.1f ms; %d draw calls, %.2f million triangles" % [v[0], many.size(), str(f.movers.counts()), us[us.size() / 2], us[0], fr[fr.size() / 2],
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1e6])
	f.movers.trips = base
