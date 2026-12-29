extends "res://tests/qa/stair_shapes.gd"
## ST2: pictures of stairs in their shapes: the green plan with its pictures beside it, built from near by, and from the height he plays at.
##   --play --plotdraw --askplots --qa=res://tests/qa/stair_shapes_shots.gd --qasave=late --stairshots=<dir> [--set=pad:straight:grand:wall,lane:l_left:normal:rail,...] [--high] [--far=48]
##   [--row=8]: people walking down and up on it, as a row of so many pictures. [--about=18]: one with about so many steps. [--half]: one half built.    (PC renderer)

const SET := "pad:straight:grand:wall,pad:l_left:normal:rail,pad:u_right:normal:wall,pad:right:normal:rail,quay:straight:narrow:rail,quay:l_right:normal:wall,lane:right:normal:wall,lane:u_right:normal:rail,lane:l_left:grand:open,terrace:l_right:normal:wall,terrace:u_left:normal:rail,terrace:right:narrow:wall,terrace:l_left:grand:open"
var shots := ""


func run(m_) -> void:
	m = m_
	f = m.field
	Step.at_once()
	shots = QA.arg("stairshots")
	print("Shapes: pictures begin")
	m.get_viewport().disable_3d = true                            # (drawn only for the pictures: a frame takes seconds without a graphics card)
	await frames(12)
	f.finish_steps()
	print("Shapes: the town stands")
	for t in Towns.books:
		Towns.book(int(t)).stock["stone"] = 60
	await quay_()
	f.stairs().patience_ms = 1000.0
	f.ramps().on = false
	f.stairs().pick(true)
	QA.prep(m, float(QA.arg("hour", "15")))
	f.preview_mi.visible = true
	Growth.speed = "paused"
	for one_ in QA.arg("set", SET).split(","):
		var w := one_.split(":")
		if not spots.has(w[0]):
			var all := places(w[0], 60, 2.0).map(func(e): return e[2])
			print("Shapes: looked round for ", w[0])
			spots[w[0]] = (all + reds).filter(func(L): return L.has("edge"))
		await picture(w[0], shape(w[1], w[2], w[3], w[4] if w.size() > 4 else "usual"))
	print("Shapes: pictures done")
	m.get_tree().quit()


func shot(tag: String, what: String) -> void:
	m.get_viewport().disable_3d = false
	await QA.snap(m, "%s/%s-%s.jpg" % [shots, tag, what])
	m.get_viewport().disable_3d = true
	print("Shapes: a picture ", tag, " ", what)


func picture(kind: String, sh: Dictionary) -> void:
	var F := {}
	var all := fitting(kind, sh)
	if QA.arg("about") != "":
		var want := int(QA.arg("about"))
		all.sort_custom(func(a, b): return absi(int(a.n) - want) < absi(int(b.n) - want))
	for G in all:
		if see(G, 9.0):
			F = G
			break
	var tag := "%s-%s-%s-%s-%s" % [kind, sh.go, sh.wide, sh.sides, sh.steep]
	if F.is_empty():
		print("Shapes: no place to see: %s (%d fit)" % [tag, all.size()])
		return
	see(F, 14.0)
	f.stairs().plan.begin(F)
	for i in 14:
		f.stairs().plan.step()
	await frames(6)
	f.game_ui.hidden = false                                      # (with the screen round it)
	f.game_ui.update()
	var box: Control = f.game_ui.get_node_or_null("StairsPanel")
	if box != null:
		box.visible = true
	else:
		print("Shapes WRONG: no pictures beside the stairs")
	await shot(tag, "plan")
	f.game_ui.hidden = true
	f.game_ui.update()
	f.stairs().plan.close()
	if QA.has("half"):
		Step.cfg()["secs"] = 60.0
	f.stairs().build(F)
	f._hover_ok = false
	f._draw_preview()
	if QA.has("half"):
		await frames(20)
		for w in Step.list:
			w.t0 = HarbourSite.now() - 48.0
		await frames(10)
		see(F, 9.0)
		await shot(tag, "half")
		for w in Step.list:
			w.t0 = -999.0
		await frames(6)
		Step.at_once()
	await calm()
	await frames(8)
	if QA.arg("row") != "":
		await film(F, tag, int(QA.arg("row")))
		f._hover_ok = true
		await wipe()
		return
	see(F, 9.0)
	await shot(tag, "near")
	see(F, 5.5, 48.0, 40.0)
	await shot(tag, "side")
	see(F, float(QA.arg("far", "48")), 0.0, 48.0)
	await shot(tag, "far")
	f._hover_ok = true
	await wipe()


## ST3: three people go down and one comes up, as the game itself lets them walk: every so many seconds a picture.
func film(F: Dictionary, tag: String, n: int) -> void:
	var G: Dictionary = f.stairs().standing()[0]
	var foot := Shape.foot(G)
	var way := Movers._fine(f.track_way((G.top as Vector2) - (G.way as Vector2) * 0.8, (foot[0] as Vector2) + (foot[1] as Vector2) * 1.2))
	var back := way.duplicate()
	back.reverse()
	var M = f.movers
	M.trips = []
	var t0: float = Coin.clock
	var room := M._room(way, 0.32, M.walls_now) as Array
	for i in 4:
		var t := Movers._trip("people", way if i < 3 else back, 9.0, 0.1)
		t.merge(f.walk_heights(t.path, t.cum))
		t.merge({"room": room if i < 3 else M._room(back, 0.32, M.walls_now), "look": Color(0.2 + i * 0.23, 0.6 - i * 0.1, 0.4, 0.0), "who": "woman" if i % 2 == 0 else "man", "tall": 1.0, "step": i * 0.3, "aside": 0.25, "stay": 900.0}, true)
		t.start = t0 - i * 3.0 if i < 3 else t0
		t.end = t.start + 9000.0
		M.trips.append(t)
	M.on = true
	M.dirty = false
	var go: float = float(M.trips[0].len) / float(M.trips[0].speed)
	print("Shapes: the way takes %.1f seconds for %.1f m; the straight way down so many steps %.1f m" % [go, float(M.trips[0].len), int(G.n) * 0.32])
	see(F, 7.5, 0.0, 30.0)
	for q in n:
		Coin.clock = t0 + go * (q + 0.5) / n
		M.dirty = false
		await frames(3)
		await shot(tag, "walk%02d" % q)
	Coin.clock = t0
	M.trips = []


## The camera before it, turned until no house stands between.
func see(F: Dictionary, dist: float, more := 0.0, pitch := 34.0) -> bool:
	var mid := Vector2.ZERO
	var parts := Shape.parts(F)
	for p in parts:
		mid += ((p.top as Vector2) + (p.way as Vector2) * float(p.long) * 0.5) / parts.size()
	var at := Vector3(mid.x, (float(F.y) + float(F.low)) * 0.5 + 0.3, mid.y)
	for t: float in [25.0, -25.0, 50.0, -50.0, 0.0, 75.0, -75.0]:
		var from := (F.way as Vector2).rotated(deg_to_rad(t + more))
		QA.look(m, at, rad_to_deg(atan2(from.x, from.y)), -pitch, dist)
		m.cam.force_update_transform()
		if [Vector2.ZERO, F.way, -(F.way as Vector2)].all(func(d): return not f.house_between(at + Vector3(d.x, 0.5, d.y))):
			return true
	return false
