extends "res://tests/qa/gaps.gd"
## N14, N15: pictures of the filled gaps (PC renderer): each filling in a gap of its own, from Adam's usual height (-far), nearer (-near) and small for the button (-card);
## and the tool in use, with its small pictures beside the gap (tool.jpg).
##   --play --plotdraw --askplots --qa=res://tests/qa/gaps_shots.gd --qasave=late --out=<dir> [--fills=pots,court] [--only=far,near,card,tool,high,fade,close]
##   --only=buttons [--tries=5]: the small pictures of the tool's buttons (ui/gaps/<fill>.jpg), each filling in several gaps to choose from, from close by, at noon: <fill>-<gap>.jpg. Then: python3 tools/icons/make_gap_pictures.py

## Look at it from the side where one sees most of its ground past the houses. d = metres away, pitch = degrees down (steeper where the houses stand close).
func see(own: Dictionary, d: float, pitch: float) -> void:
	var spots := []
	for F in own.floors:
		var tri := Geometry2D.triangulate_polygon(F.poly)
		for i in range(0, tri.size(), 3):
			spots.append(f._v3((F.poly[tri[i]] + F.poly[tri[i + 1]] + F.poly[tri[i + 2]]) / 3.0, float(F.y) + 0.2))
	var mid := Vector3.ZERO
	for q in spots:
		mid += q / spots.size()
	var best := [-1.0, 0.0, pitch]
	for up: float in [pitch, pitch + 10.0, pitch + 20.0]:
		for k in 24:
			QA.look(m, mid, k * 15.0, -up, d)
			m.cam.force_update_transform()
			var seen := 0.0
			for q in spots:
				if not f.house_between(q):
					seen += 1.0 / spots.size()
			seen -= (up - pitch) * 0.012 + 0.001 * absf(k - 2.0)
			if seen > best[0]:
				best = [seen, k * 15.0, up]
	QA.look(m, mid, best[1], -best[2], d)


## FIX1: each filling in several gaps, seen so that most of what stands there is in the picture and in the sun.
func buttons(want: Array, small: Array, large: Array, out: String) -> void:
	for what in want:
		var is_small: bool = G.Fills.cfg.fills[what].size == "small"
		var list: Array = small if is_small else large
		for k in mini(int(QA.arg("tries", "5")), list.size()):
			var own: Dictionary = G.build(what, G.ground.look(spot(list[k]), 1.0e6))
			f.finish_steps()
			if own.is_empty():
				continue
			f._hover_ok = false
			f._draw_preview()
			var spots := []
			for t in own.things:
				spots.append(Vector3(t.at.x, float(t.y) + 0.4, t.at.y))
			for r in own.rows:
				for u in [0.2, 0.5, 0.8]:
					var p: Vector2 = (r[0] as Vector2).lerp(r[1], u)
					spots.append(Vector3(p.x, float(r[2]) + 0.4, p.y))
			var mid := Vector3.ZERO
			for q in spots:
				mid += q / spots.size()
			var wide := 0.0
			for q in spots:
				wide = maxf(wide, q.distance_to(mid))
			var d := clampf(wide * 2.6 + 2.0, 5.5, 15.0)
			var space: Vector3 = m.sun.global_transform.basis.z
			var best := [-INF, 0.0, 45.0]
			for up: float in [38.0, 48.0, 58.0]:
				for a in 24:
					QA.look(m, mid, a * 15.0, -up, d)
					m.cam.force_update_transform()
					var see_ := 0.0
					for q in spots:
						see_ += (0.0 if f.house_between(q) else 1.0) / spots.size()
					var from: Vector3 = m.cam.global_position - mid
					see_ += 0.12 * Vector2(from.x, from.z).normalized().dot(Vector2(space.x, space.z).normalized()) - (up - 38.0) * 0.004
					if see_ > best[0]:
						best = [see_, a * 15.0, up]
			QA.look(m, mid, best[1], -best[2], d)
			await QA.snap(m, "%s/%s-%d.jpg" % [out, what, k])
			print("Gaps: a picture %s %d: seen %.2f, %d things, %.1f m wide" % [what, k, best[0], own.things.size(), wide])
			G.Fills.drop(own)
			G._changed("")
			f.finish_steps()


func run(m_) -> void:
	m = m_
	f = m.field
	P = m.play("play_test")
	G = f.gaps()
	var out := QA.arg("out")
	var only := QA.arg("only", "far,near,card,tool").split(",")
	await frames(12)
	f.finish_steps()
	for t in Towns.books:
		Towns.book(int(t)).stock["stone"] = 400
		Towns.book(int(t)).purse = 5000
	f.set_tool("gaps")
	m.get_viewport().disable_3d = true
	var all := find().filter(func(g): return str(g.why) == "" and not g.open.is_empty())
	var small := all.filter(func(g): return float(g.area) <= 15.0 and float(g.area) > 6.0)
	var large := all.filter(func(g): return float(g.area) > 20.0 and float(g.area) < 135.0)
	small.sort_custom(func(a, b): return a.area > b.area)
	large.sort_custom(func(a, b): return a.area > b.area)
	m.get_viewport().disable_3d = false
	var want := QA.arg("fills", "pots,gear,lemon,court,lemons,vegetables").split(",")
	if "tool" in only and not large.is_empty():
		var g: Dictionary = large[0]
		var q := spot(g)
		var by := QA.arg("tool_at", "").split_floats(",", false)       # (--tool_at=x,z: this gap instead)
		if by.size() == 2:
			q = Vector2(by[0], by[1])
		m.sun_follows = false
		m._set_time(12.0)
		var l: Dictionary = G.ground.look(q, 1.0e6)
		G.ground.plan(l)
		see(l, 38.0, 42.0)
		m.get_viewport().disable_3d = true
		for i in 20:                                              # (the line "Loaded" is gone then)
			await frames(20)
			print("Gaps: waiting %d" % i)
		m.get_viewport().disable_3d = false
		f.finish_steps()
		f._hover = q
		f._hover_ok = true
		G.click()
		f._draw_preview()
		await QA.snap(m, out + "/tool.jpg")
		print("Gaps: a picture tool")
		G.close()
	QA.prep(m, 12.5 if "buttons" in only else 14.0)
	m.get_node("IslandMarks").visible = false
	if "buttons" in only:
		await buttons(want, small, large, out)
		m.get_tree().quit()
		return
	var made := []
	for what in want:
		var from: Array = small if G.Fills.cfg.fills[what].size == "small" else large
		if from.is_empty():
			from = small if not small.is_empty() else large
		var g: Dictionary = from.pop_front()
		var own: Dictionary = G.build(what, G.ground.look(spot(g), 1.0e6))
		f.finish_steps()
		print("Gaps: %s for the pictures: %s (%s)" % [what, str(own.get("things", []).map(func(t): return t.p)), f.note])
		if not own.is_empty():
			made.append(own)
	f._hover_ok = false
	f._draw_preview()
	for own in made:
		for shot in [["fade", 42.0, float(G.Fills.cfg.show.props_m) - 0.5 * float(G.Fills.cfg.show.margin_m)], ["high", 42.0, 70.0], ["far", 42.0, 45.0], ["near", 38.0, 13.0 if float(own.area) <= 15.0 else 22.0], ["card", 48.0, 10.0 if float(own.area) <= 15.0 else 17.0]]:
			if not shot[0] in only:
				continue
			see(own, shot[2], shot[1])
			await QA.snap(m, "%s/%s-%s.jpg" % [out, own.fill, shot[0]])
			print("Gaps: a picture %s %s: %d triangles, %d draw calls" % [own.fill, shot[0], RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
	if "close" in only:                                             # its crates, benches and tables from close by; the sun put by hand behind the one who looks, 40 degrees up (not a real hour)
		var n := 0
		for own in made:
			for t in own.things:
				if not str(t.p) in ["cafe_set", "bench_wood", "vegetable_crate", "crate_stack", "grape_basket", "handcart"]:
					continue
				var p := Vector3(t.at.x, float(t.y) + 0.35, t.at.y)
				var best := [-1.0, 0.0]
				for k in 24:
					QA.look(m, p, k * 15.0, -32.0, 5.5)
					m.cam.force_update_transform()
					var free := 0.0 if f.house_between(p) else 1.0
					free -= 0.004 * absf(wrapf(k * 15.0 - float(t.yaw) - 25.0, -180.0, 180.0))
					if free > best[0]:
						best = [free, k * 15.0]
				QA.look(m, p, best[1], -32.0, 5.5)
				m.cam.force_update_transform()
				var w: Vector3 = m.cam.global_position - p
				w = Vector3(w.x, 0, w.z).normalized().rotated(Vector3.UP, deg_to_rad(-35.0))
				var at := (w * cos(deg_to_rad(40.0)) + Vector3.UP * sin(deg_to_rad(40.0))).normalized()
				m.sun.look_at_from_position(m.sun.global_position, m.sun.global_position - at)
				n += 1
				await QA.snap(m, "%s/close-%d-%s.jpg" % [out, n, t.p])
				print("Gaps: a picture close %s" % t.p)
	if "shore" in only:                                             # the gap nearest to the sea, filled, with the shore before it
		var by := all.duplicate()
		var from_sea := func(g) -> float: return Array(g.poly).map(func(q): return Island.coast(q.x, q.y)).min()
		by.sort_custom(func(a, b): return from_sea.call(a) < from_sea.call(b))
		for g in by.slice(0, 2):
			var q := spot(g)
			var own: Dictionary = G.Fills.at(q)
			if own.is_empty():
				own = G.build(G.offers(float(g.area), q)[0], G.ground.look(q, 1.0e6))
				f.finish_steps()
			if own.is_empty():
				continue
			print("Gaps: shore: %s, %.1f m from the coast" % [own.fill, from_sea.call(g)])
			var out_ := Island.seaward(q.x, q.y)
			QA.look(m, f._v3(q + out_ * 5.0, 1.5), rad_to_deg(atan2(out_.x, out_.y)), -48.0, 42.0)
			await QA.snap(m, "%s/shore-%d.jpg" % [out, by.find(g)])
	if "before" in only:                                            # the same places without them
		for own in made.duplicate():
			G.Fills.drop(own)
		f.refresh(false)
		f.finish_steps()
		await frames(10)
		for own in made:
			see(own, 22.0 if float(own.area) > 15.0 else 13.0, 38.0)
			await QA.snap(m, "%s/%s-before.jpg" % [out, own.fill])
	m.get_tree().quit()
