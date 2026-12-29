extends "res://tests/qa/stair_shapes_shots.gd"
## ST4: pictures of stairs with pots, a lamp, a shrine and an arch.
##   --play --plotdraw --askplots --qa=res://tests/qa/stair_dress_shots.gd --qasave=late --stairshots=<dir> [--set=pad:straight:normal:wall:arch+pots[:steep],...] [--far=48] [--half] [--night]     (PC renderer)

const DSET := "pad:straight:normal:wall:arch+pots,pad:l_left:normal:wall:arch+pots+lamp+shrine,lane:right:normal:wall:arch+lamp,lane:straight:grand:open:arch+pots,terrace:left:normal:wall:arch+pots+lamp,terrace:u_left:normal:wall:arch+shrine+pots+lamp,lane:right:normal:open:pots+lamp"
var with_ := ""


func shape(go: String, wide := "normal", sides := "open", steep := "usual") -> Dictionary:
	return {"go": go, "wide": wide, "sides": sides, "steep": steep, "with": with_}


## Only those that have all that was asked for; an arch that is built against a house first.
func fitting(kind: String, sh: Dictionary, why := {}) -> Array:
	var all := super(kind, sh, why)
	var out := all.filter(func(F): return Shape.Round.is_one(str(sh.go)) or Array(with_.split(",", false)).all(func(k): return f.stairs().Extras.has(str(F.shape["with"]), k)))
	print("Shapes: %s %s with %s: %d of %d" % [kind, sh.go, with_, out.size(), all.size()])
	for F in out:
		F["best"] = 0 if not F.has("arch") else F.arch.ends.map(func(e): return {"house": 2, "wall": 1}.get(str(e.kind), 0)).reduce(func(a, b): return a + b)
	out.sort_custom(func(a, b): return a.best > b.best or a.best == b.best and int(a.n) > int(b.n))
	return out


## ... and two more: from the foot, as somebody sees it who is about to go up; and before the shrine.
func shot(tag: String, what: String) -> void:
	await super(tag, what)
	if what != "side":
		return
	for F in f.stairs().standing():
		if F.has("arch"):
			var A: Dictionary = F.arch
			QA.look(m, Vector3(A.c.x, float(A.ys) + 0.1, A.c.y), rad_to_deg(atan2(A.way.x, A.way.y)) + 14.0, -4.0, 5.6)
			await super(tag, "eye")
		if f.stairs().Extras.has(str(F.shape["with"]), "shrine"):
			var q: Dictionary = f.stairs().Extras.places(F, "shrine", f.quays().land_y)[0]
			QA.look(m, q.at + Vector3(0, 0.2, 0), rad_to_deg(q.yaw) + 18.0, -24.0, 3.6)
			await super(tag, "shrine")


func run(m_) -> void:
	m = m_
	f = m.field
	Step.at_once()
	shots = QA.arg("stairshots")
	m.get_viewport().disable_3d = true
	await frames(12)
	f.finish_steps()
	for t in Towns.books:
		Towns.book(int(t)).stock["stone"] = 60
	await quay_()
	f.stairs().patience_ms = 1000.0
	f.ramps().on = false
	f.stairs().pick(true)
	QA.prep(m, float(QA.arg("hour", "15")))
	f.preview_mi.visible = true
	Growth.speed = "paused"
	if QA.has("times"):
		await _times()
		m.get_tree().quit()
		return
	for one_ in QA.arg("set", DSET).split(","):
		var w := one_.split(":")
		if not spots.has(w[0]):
			var all := places(w[0], 60, 2.0).map(func(e): return e[2])
			spots[w[0]] = (all + reds).filter(func(L): return L.has("edge"))
		with_ = ",".join(f.stairs().Extras.KINDS.filter(func(k): return k in w[4].split("+")))
		f.stairs().plan.pick["with"] = with_
		await picture(w[0], shape(w[1], w[2], w[3], w[5] if w.size() > 5 else "usual"))
	print("Shapes: pictures done")
	m.get_tree().quit()


## What a picture costs: the same six flights bare and with all there is on them, by turns, from his usual height and close by. (On the cloud's machine without a graphics card.)
func _times() -> void:
	var roots := {}
	var at := Vector2.INF
	var n := 0
	for kind in ["pad", "terrace"]:
		var all := places(kind, 60, 2.0).map(func(e): return e[2])
		spots[kind] = (all + reds).filter(func(L): return L.has("edge"))
	for w in ["bare", "all"]:
		roots[w] = Node3D.new()
		f.add_child(roots[w])
	with_ = f.stairs().Extras.ALL
	for kind in spots:
		for F in fitting(kind, shape("left", "normal", "wall")).filter(func(G): return G.has("arch")):
			at = F.top if is_inf(at.x) else at
			if n >= 6 or (F.top as Vector2).distance_to(at) > 60.0:
				continue
			n += 1
			f.stairs()._draw_one(roots.all, F, false)
			var B: Dictionary = F.duplicate(true)
			B.shape["with"] = ""
			B.erase("arch")
			f.stairs()._draw_one(roots.bare, B, false)
	print("Shapes: times with %d flights near %s" % [n, at.snapped(Vector2.ONE)])
	m.get_viewport().disable_3d = false
	for look_: Array in [["usual height", 48.0], ["close by", 16.0]]:
		QA.look(m, Vector3(at.x, PlotField.height(at.x, at.y), at.y), 25.0, -42.0, look_[1])
		var ms := {"bare": [], "all": []}
		var said := {}
		for turn in 6:
			for w in ["bare", "all"]:
				roots.bare.visible = w == "bare"
				roots.all.visible = w == "all"
				await frames(3)
				var t0 := Time.get_ticks_usec()
				await frames(3)
				ms[w].append((Time.get_ticks_usec() - t0) / 3000.0)
				said[w] = [Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)]
		for w in ms:
			ms[w].sort()
		print("Shapes: cloud ms a picture, %s: bare %.0f, with all of it %.0f; draw calls %d and %d, triangles %d and %d" % [look_[0], ms.bare[3], ms.all[3], said.bare[0], said.all[0], said.bare[1], said.all[1]])
