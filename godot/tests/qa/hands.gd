extends RefCounted
const QA := preload("res://tests/qa/qa.gd")
## E2: the people who carry, seen close by from two sides, at 20 m and from Adam's height, on a real save (--qasave=<slot>).
## For each kind (water home, water out, porter, picker, shopper, fisher) the hour and the place where most of them are
## together; --out=<dir>, --only=water,porter  --views=near,back,mid,high. Works on versions before E2 too (for the before
## picture from the same place). --time: what the people cost a frame, with every trip of the day out at once --times over.

var spots := {}


func run(m) -> void:
	var out := QA.arg("out", "/tmp/hands")
	var f = m.field
	QA.prep(m, float(QA.arg("hour", "10.5")))
	MoversView.on = true
	f.movers.dirty = true
	for i in 600:
		await m.get_tree().process_frame
		if not f.movers.dirty and not f.movers._building:
			break
	print("QA hands: %d trips" % f.movers.trips.size())
	var only := QA.arg("only", "water,bucket,porter,picker,shopper,fisher").split(",")
	var views := QA.arg("views", "near,back,mid,high").split(",")
	var day := float(Coin.cfg.rent.every_seconds)
	var at := QA.arg("clock", "")
	var now := 20.0
	RenderingServer.render_loop_enabled = false               # (nothing to see yet)
	while now < day * 0.9:                                    # look through the day, a few seconds at a time
		if at != "" and absf(now - float(at)) > 1.5:
			now += 3.0
			continue
		Coin.clock = now
		for i in 2:
			await m.get_tree().process_frame
			Coin.clock = now
		_find(f, now)
		now += 3.0
	RenderingServer.render_loop_enabled = true
	print("QA hands: found ", spots.keys())
	for kind in only:
		if not spots.has(kind):
			print("QA hands: nobody is out as ", kind)
			continue
		var s: Dictionary = spots[kind]
		print("QA hands: %s at %.0f s, %d together, at %s" % [kind, s.now, s.n, str((s.at as Vector3).snapped(Vector3.ONE * 0.1))])
		var yaw := rad_to_deg(atan2(s.dir.x, s.dir.y))
		for v in [["near", yaw + 32.0, -14.0, 5.2], ["back", yaw + 32.0 + 178.0, -16.0, 5.6], ["mid", yaw + 32.0, -32.0, 20.0], ["high", 40.0, -38.0, 150.0]]:
			if not v[0] in views:
				continue
			Coin.clock = s.now
			QA.look(m, (s.at as Vector3) + Vector3(0, 0.95, 0), _free(f, s.at, v[1], v[3]) if v[0] in ["near", "back"] else v[1], v[2], v[3])
			for i in 2:
				await m.get_tree().process_frame
				Coin.clock = s.now
			await QA.snap(m, "%s/%s-%s.png" % [out, kind, v[0]], 1)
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
		if c.has("run"):
			continue
		var sum := 0
		for b in c.ld.get("items", []):
			sum += int(b[0])
		for g in f.movers.guests:
			if (g.w.at as Vector2).distance_to(Vector2(c.at.x, c.at.z)) < 0.01 and g.kind in ["people", "child"]:
				n += 1
				if int(g.n) != (0 if bool(c.back) else sum):
					off += 1
				break
	print("QA hands: %d live carriers on foot, %d of them hold something else than the rules say; in people's hands now: %s" % [n, off, str(f.movers.hands.seen)])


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
