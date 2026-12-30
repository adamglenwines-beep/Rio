extends "res://tests/qa/gaps.gd"
## The shore (Adam, 30 Dec 2026): "Fill a gap" and the store house up to the water, never in it.
##   --play --plotdraw --askplots --qa=res://tests/qa/shore_fill.gd --qasave=late [--out=<dir>: pictures too (PC renderer)]
## Every seaside filling is built in a real gap on the shore: only seaside ones are offered, nothing stands in the water, it is saved and loaded. A store house is asked for at many spots by the sea.

func dry_poly(q) -> bool:
	var O := PackedVector2Array(q)
	for i in O.size():
		for u in [0.0, 0.25, 0.5, 0.75]:
			var p: Vector2 = O[i].lerp(O[(i + 1) % O.size()], u)
			if PlotField.height_raw(p.x, p.y) <= 0.0:
				return false
	return true


func by_shore(most: float, step: float) -> Array:
	var out := []
	for s in f.services:
		if not Towns.has_piazza(str(s.kind)):
			continue
		var c: Vector2 = s.at
		for x in range(-40, 41):
			for z in range(-40, 41):
				var p := c + Vector2(x, z) * step
				var h := PlotField.height_raw(p.x, p.y)
				if h > 0.2 and h < 4.0 and Island.coast(p.x, p.y) < most and not out.any(func(o): return (o as Vector2).distance_squared_to(p) < step * step * 0.8):
					out.append(p)
	return out


func shot(name: String, at: Vector2, y: float, dist := 17.0) -> void:
	if QA.arg("out") == "":
		return
	var best := [-1.0, 0.0]
	for k in 24:                                                  # from the side where no house stands before it
		QA.look(m, Vector3(at.x, y, at.y), k * 15.0, -36.0, dist)
		m.cam.force_update_transform()
		var seen := 0.0
		for a in 12:
			var q: Vector2 = at + Vector2.from_angle(TAU * a / 12.0) * 3.0
			seen += 0.0 if f.house_between(f._v3(q, y + 0.3)) else 1.0
		if seen > best[0]:
			best = [seen, k * 15.0]
	QA.look(m, Vector3(at.x, y, at.y), best[1], -36.0, dist)
	f._hover_ok = false
	f._draw_preview()
	await QA.snap(m, "%s/%s.png" % [QA.arg("out"), name])


func run(main) -> void:
	m = main
	f = m.field
	P = m.play("play_test")
	G = f.gaps()
	DirAccess.make_dir_recursive_absolute(QA.arg("out", "user://shore"))
	if QA.arg("out") != "":
		QA.prep(m, 13.0)
	await frames(40)
	f.set_speed("paused")
	f.set_tool("gaps")
	for t in Towns.books:
		if bool(Towns.books[t].founded):
			Towns.books[t].purse = 5000
			Towns.books[t].stock["stone"] = 400
	var found := {"small": [], "large": []}
	var spots := by_shore(9.0, 3.0)
	var n := 0
	for p: Vector2 in spots:
		if (found.small + found.large).any(func(g): return Geometry2D.is_point_in_polygon(p, g.poly)):
			continue
		var g: Dictionary = G.ground.look(p, 1.0e6)
		n += 1
		if not g.get("shore", false):
			continue
		G.ground.plan(g)
		if str(g.why) != "" or (g.floors as Array).is_empty():
			continue
		g = g.duplicate()
		g["seen"] = p
		var size := "small" if float(g.area) <= float(G.Fills.cfg.small_most) else "large"
		if not found[size].any(func(o): return Suits.meet(o.poly, g.poly)):
			found[size].append(g)
	print("Gaps: by the sea %d small, %d large, of %d spots" % [found.small.size(), found.large.size(), n])
	say(found.large.size() > 0, "there is a gap on the shore")
	for what in ["nets", "seats", "gear", "perch"]:
		var F: Dictionary = G.Fills.cfg.fills[what]
		var L: Array = found[F.size].duplicate()
		L.sort_custom(func(a, b): return float(a.area) > float(b.area))
		var k := 0
		for g0 in L.slice(0, 3):
			k += 1
			var g: Dictionary = G.ground.look(g0.seen, 1.0e6)
			var ids: Array = G.offers(float(g.area), g.at, bool(g.get("shore", false)))
			say(what in ids and ids.all(func(i): return str(G.Fills.cfg.fills[i].get("where", "inland")) in ["shore", "both"]), "%s: only seaside ones are offered: %s" % [what, ids])
			var own: Dictionary = G.build(what, g)
			if own.is_empty():
				say(false, "%s was not built: %s" % [what, f.note])
				continue
			f.finish_steps()
			await frames(4)
			say(own.floors.all(func(q): return dry_poly(q.poly)), "%s %d: no floor in the water (%.0f m2, lowest %.2f m)" % [what, k, own.area, own.floors.map(func(q): return float(q.y)).min()])
			say(own.things.size() > 0 and own.things.all(func(t): return dry_poly(G._round(t, 0.0))), "%s %d: what stands there is dry: %s" % [what, k, own.things.map(func(t): return t.p)])
			var S := str_to_var(var_to_str(G.Fills.to_save())) as Array
			var kept: int = G.Fills.made.size()
			G.Fills.from_save(S)
			say(G.Fills.made.size() == kept and bool(G.Fills.at(spot(own)).get("shore", false)), "%s %d: saved and loaded, still by the sea" % [what, k])
			await shot("%s-%d" % [what, k], own.at, float(own.floors[0].y))
			for t in own.things:                                  # from close by, for the button: ui/gaps/<fill>.jpg
				if str(t.p) == str({"nets": "gozzo", "seats": "bench_stone", "gear": "net_rack", "perch": "bench_stone"}[what]):
					await shot("close-%s-%d" % [what, k], t.at, float(own.floors[0].y) + 0.3, 6.5 if what != "nets" else 11.0)
					break
			G.remove(G.Fills.at(spot(own)))
			f.finish_steps()
			await frames(2)
	# the store house
	f.set_tool("select")
	var yes := 0
	var near := 0
	var wet := 0
	var why := {}
	var pick := {}
	for p: Vector2 in by_shore(12.0, 4.0).slice(0, 500):
		var says: String = f.place_service("store_house", p, false, true)
		var q: Array = PlotField.service_shape({"kind": "store_house", "at": f.dry_at if says == "" else p})
		var lo := INF
		for c in q:
			lo = minf(lo, PlotField.height_raw(c.x, c.y))
		if says == "":
			yes += 1
			wet += 0 if dry_poly(q) and lo >= 0.29 else 1
			if lo < 0.8:
				near += 1
				if pick.is_empty() or lo < pick.lo:
					pick = {"at": p, "lo": lo}
		else:
			why[says.left(48)] = int(why.get(says.left(48), 0)) + 1
	print("Gaps: store house: %d spots taken, %d of them were too close to the sea before; refused: %s" % [yes, near, why])
	say(near > 0, "a store house stands where it was too close to the sea")
	say(wet == 0, "none in the water: %d" % wet)
	if not pick.is_empty():
		var said: String = f.place_service("store_house", pick.at)
		say(said == "" and not f.services[-1].has("over_water"), "it is built there, %.2f m above the sea %s" % [pick.lo, said])
		f.finish_steps()
		await frames(6)
		await shot("store", pick.at, float(pick.lo), 26.0)
	print("Gaps: %s" % ("PASS" if bad == 0 else "%d WRONG" % bad))
	m.get_tree().quit(0 if bad == 0 else 1)
