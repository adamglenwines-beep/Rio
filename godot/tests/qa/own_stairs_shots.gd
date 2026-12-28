extends "res://tests/qa/own_stairs.gd"
## N5: pictures of the stairs the player places himself: at each kind of edge green under the pointer, red (something in the way) and built, from two sides.
##   --play --plotdraw --askplots --qa=res://tests/qa/own_stairs_shots.gd --qasave=late --stairshots=<dir> [--kinds=pad,quay,lane,terrace] [--ramps]        (PC renderer)


var shots := ""


func run(m_) -> void:
	m = m_
	f = m.field
	if not QA.has("works"):
		preload("res://scripts/step_works.gd").at_once()         # (ST1: step_works_shots.gd takes them half built)
	shots = QA.arg("stairshots")
	await frames(12)
	f.finish_steps()
	for t in Towns.books:
		Towns.book(int(t)).stock["stone"] = 60
	if f.quays().standing().is_empty():
		for pts in [[Vector2(103, 4), Vector2(107, 14), Vector2(106, 25), Vector2(101, 35)], [Vector2(103, -38), Vector2(110.5, -37), Vector2(110.5, -23), Vector2(104, -22)]]:
			print("Stairs: a quay for the pictures: ", f.quays().build(f.quays().look(pts)))
		for q in f.services:
			if q.kind == "quay":                                 # (finished at once, not laid stone by stone)
				q.erase("site")
				q.erase("laying")
		f.quays_changed()
		f.refresh(false)
		f.finish_steps()
	f.stairs().patience_ms = 1000.0
	f.set_tool("logistics")
	f.stairs().pick(true)
	QA.prep(m, 15.0)
	f.preview_mi.visible = true
	for kind in QA.arg("kinds", "pad,quay,lane,terrace").split(","):
		await shoot(kind)
	print("Stairs: pictures done")
	m.get_tree().quit()


func shoot(kind: String) -> void:
	var all := places(kind, 40)
	var red := {}
	for L in reds:
		if red.is_empty() and L.has("n") and seen_from(L, 13.0) and str(L.why) in ["building", "steps", "door", "road", "plot"]:
			red = L
	all.sort_custom(func(a, b): return int(a[2].n) > int(b[2].n))
	var best := []                                             # the longest that can be seen; at a terrace one that goes straight down too
	for want in ["land", "straight"]:
		for e in all:
			if e[2].has("land") == (want == "land") and seen_from(e[2], 13.0):
				best.append([e, want])
				break
	var strict: Dictionary = Ramps.cfg.open.duplicate()
	if QA.has("loose"):                                          # (the hillsides of this town have no room for a ramp there: looser rules for the ground, to see how one is drawn)
		Ramps.cfg.open.merge({"tilt": 3.0, "uneven": 3.0, "before": 4.0, "buried": 6.0, "wall_most": 12.0, "wet": -9.0}, true)
	print("Stairs: pictures at a %s: %d places, red %s" % [kind, all.size(), str(red.get("why", "none"))])
	for b in best:
		var L: Dictionary = b[0][2]
		var tag := "%s-%s" % [kind, b[1]]
		seen_from(L, 13.0)
		show_ghost(L)
		await QA.snap(m, "%s/%s-green.jpg" % [shots, tag])
		print("Stairs: a picture")
		f.stairs().build(L)
		f.finish_steps()
		if f.stairs().Own.made.is_empty():
			print("Stairs WRONG: gone again as soon as built: ", tag)
			continue
		f._hover_ok = false
		f._draw_preview()
		await frames(4)
		await QA.snap(m, "%s/%s-built.jpg" % [shots, tag])
		print("Stairs: a picture")
		seen_from(L, 7.0, 40.0)
		await QA.snap(m, "%s/%s-near.jpg" % [shots, tag])
		print("Stairs: a picture")
		seen_from(L, 6.0, -55.0, 50.0)
		await QA.snap(m, "%s/%s-side.jpg" % [shots, tag])
		print("Stairs: a picture")
		var rr: Dictionary = f.stairs()._ramp_of(f.stairs().Own.made[-1], {}, []) if kind != "pad" else {}
		if rr.has("o"):
			f.stairs().turn(f.stairs().Own.made[-1], rr)
			f.refresh(false)
			f.finish_steps()
			await frames(4)
			seen_from(L, 13.0)
			await QA.snap(m, "%s/%s-ramp.jpg" % [shots, tag])
			print("Stairs: a picture")
		f._hover_ok = true
		f.stairs().remove(f.stairs().Own.made[-1], true)
		f.finish_steps()
		await frames(3)
	Ramps.cfg.open.merge(strict, true)
	if not red.is_empty():
		seen_from(red, 13.0)
		show_ghost(red)
		await QA.snap(m, "%s/%s-red.jpg" % [shots, kind])
		print("Stairs: a picture")


func show_ghost(L: Dictionary) -> void:
	f._hover_ok = true
	f.stairs()._ghost = L
	f.stairs()._ghost_for = hash([f._hover, f._ray, Ramps.version, f.services.size(), f._standing_no, f._lane_ys_key, Terraces.version, Towns.books.values().map(func(b): return b.stock.get("stone", 0))])
	f._draw_preview()


## The camera before a flight, turned until no house stands between. true = it can be seen.
func seen_from(L: Dictionary, dist: float, more := 0.0, pitch := 32.0) -> bool:
	var mid: Vector2 = (L.top as Vector2) + (L.way as Vector2) * float(L.long) * 0.5
	var at := Vector3(mid.x, (float(L.y) + float(L.low)) * 0.5 + 0.3, mid.y)
	var out: Vector2 = L.land.out if L.has("land") else L.way
	for t: float in [25.0, -25.0, 50.0, -50.0, 0.0, 75.0, -75.0, 26.0, -26.0, 51.0, -51.0, 1.0]:
		var from := out.rotated(deg_to_rad(t + more))
		pitch = 58.0 if fmod(absf(t), 25.0) == 1.0 else pitch       # (from higher up, over the roofs)
		QA.look(m, at, rad_to_deg(atan2(from.x, from.y)), -pitch, dist)
		m.cam.force_update_transform()
		if [Vector2.ZERO, L.way, -(L.way as Vector2)].all(func(d): return not f.house_between(at + Vector3(d.x, 0.5, d.y))):
			return true
	return false
