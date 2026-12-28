extends "res://tests/qa/gaps.gd"
## N14, N15: what a town with every gap filled costs beside the same town without: the pictures (drawn and not drawn, taking turns) and a new look at the town. PC renderer.
##   --play --plotdraw --askplots --qa=res://tests/qa/gaps_speed.gd --qasave=late [--frames=30]


func run(m_) -> void:
	m = m_
	f = m.field
	P = m.play("play_test")
	G = f.gaps()
	await frames(12)
	f.finish_steps()
	for t in Towns.books:
		Towns.book(int(t)).stock["stone"] = 4000
		Towns.book(int(t)).purse = 50000
	var bare := []
	for i in 4:
		var t0 := Time.get_ticks_usec()
		f.refresh(false)
		bare.append((Time.get_ticks_usec() - t0) / 1000.0)
		f.finish_steps()
	f.set_tool("gaps")
	m.get_viewport().disable_3d = true
	var all := find().filter(func(g): return str(g.why) == "")
	var turn := {"small": ["pots", "gear", "lemon"], "large": ["court", "lemons", "vegetables"]}
	var worst := Vector2.ZERO
	for g in all:
		var size := "small" if float(g.area) <= 15.0 else "large"
		var what: String = turn[size].pop_front()
		turn[size].append(what)
		var l: Dictionary = G.ground.look(spot(g), 1.0e6)
		if l.has("poly"):
			G.build(what, l)
			f.finish_steps()
			worst = spot(g)
	print("Gaps: %d filled, %d things, %d vegetables rows" % [G.Fills.made.size(), G.Fills.made.reduce(func(a, o): return a + o.things.size(), 0), G.Fills.made.reduce(func(a, o): return a + o.rows.size(), 0)])
	var filled := []
	for i in 4:
		var t0 := Time.get_ticks_usec()
		f.refresh(false)
		filled.append((Time.get_ticks_usec() - t0) / 1000.0)
		f.finish_steps()
	spread_of("a new look at the town, no gap filled", bare)
	spread_of("a new look at the town, all filled", filled)
	m.get_viewport().disable_3d = false
	QA.prep(m, 14.0)
	var n := int(QA.arg("frames", "30"))
	var rid: RID = m.get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid, true)
	var mid := Vector2.ZERO
	for own in G.Fills.made:
		mid += (own.at as Vector2) / G.Fills.made.size()
	var near: Array = G.Fills.made.duplicate()
	near.sort_custom(func(a, b): return (a.at as Vector2).distance_to(Vector2(80, -45)) < (b.at as Vector2).distance_to(Vector2(80, -45)))
	for v in [["his usual height", near[0].at, 45.0], ["close by", near[0].at, 18.0], ["far", near[0].at, 120.0]]:
		var q: Vector2 = v[1]
		QA.look(m, f._v3(q, PlotField.height(q.x, q.y)), 150.0, -40.0, v[2])
		await frames(20)
		var got := {true: [], false: []}
		var info := {}
		for t in 8:
			var on := t % 2 == 0
			G.view._root.visible = on
			await frames(4)
			for i in n:
				await m.get_tree().process_frame
				got[on].append(RenderingServer.viewport_get_measured_render_time_cpu(rid) + RenderingServer.viewport_get_measured_render_time_gpu(rid))
			info[on] = [RenderingServer.viewport_get_render_info(rid, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME),
				RenderingServer.viewport_get_render_info(rid, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME)]
		for on in got:
			got[on].sort()
		print("Gaps: ms a picture, %s: with %.1f, without %.1f; draw calls %d and %d, triangles %d and %d" % [v[0], got[true][got[true].size() / 2], got[false][got[false].size() / 2], info[true][0], info[false][0], info[true][1], info[false][1]])
	m.get_tree().quit()
