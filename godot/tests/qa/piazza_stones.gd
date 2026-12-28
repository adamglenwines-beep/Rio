extends RefCounted
## LOOK3: the piazza stones of three versions from the same spots (0 = the oldest, 1 = the first round, 2 = the second, with large soft differences, 3 = the third, paler in the shade), with the draw calls and
## triangles of each. PC renderer; -- --play --qasave=late --qa=res://tests/qa/piazza_stones.gd --out=DIR [--views=yaw:pitch:dist,...] [--hours=12,17] [--looks=2,3]
##   [--towns=0,1,...] (the piazzas in the order they were laid; default: the first)   [--cost]  how long a picture takes with each, taking turns
const QA := preload("res://tests/qa/qa.gd")
const SECOND := {"way_light": 0.1, "rest_dark": 0.08, "under_dark": 0.2, "wide_dark": 0.2, "cloud": 0.1, "grime": Color(0.92, 0.83, 0.71), "lift": Vector3.ONE}
var m


func look(n: int) -> void:
	StoneWall.set_calm(n > 0, m.field.mats)
	if n == 1:
		for k in m.field.mats:
			if str(k).begins_with("floor_"):
				m.field.mats[k].set_shader_parameter("life", 0.0)
	if n == 2:                                                # (its numbers in v1.525)
		for k in m.field.mats:
			if str(k).begins_with("floor_"):
				for v in SECOND:
					m.field.mats[k].set_shader_parameter(v, SECOND[v])


func run(m_) -> void:
	m = m_
	print("STONES begins")
	Growth.speed = "paused"
	m.get_viewport().disable_3d = true
	var hours := QA.arg("hours", "12").split(",")
	QA.prep(m, float(hours[0]))
	var all: Array = m.field.services.filter(func(s): return Towns.has_piazza(str(s.kind)) and not s.has("site"))
	for i in all.size():
		var stalls: int = m.field.services.filter(func(o): return Towns.is_stall(str(o.kind)) and Towns.on_piazza(all[i].at, o.at)).size()
		print("STONES piazza %d: %s, radius %.1f, %s, %d stalls, island %s" % [i, all[i].kind, Towns.radius_at(all[i].at), "levelled" if all[i].has("pad_y") else "on the ground", stalls, m.field.isle_name(all[i].at)])
	for t in QA.arg("towns", "0").split(","):
		if int(t) >= all.size():
			continue
		var at: Vector2 = all[int(t)].at
		for v in QA.arg("views", "162:-40:110,162:-40:40,342:-40:110,342:-40:40").split(","):
			for h in hours:
				m._set_time(float(h))
				QA.look(m, Vector3(at.x, m.field.height(at.x, at.y), at.y), float(v.get_slice(":", 0)), float(v.get_slice(":", 1)), float(v.get_slice(":", 2)))
				if QA.has("cost"):
					await cost("%s, piazza %s" % [v, t])
					continue
				for n in QA.arg("looks", "2,3").split(","):
					look(int(n))
					m.get_viewport().disable_3d = false
					await QA.snap(m, "%s/p%s-%s-%s-%s.png" % [QA.arg("out"), t, v.replace(":", "_"), h, n], 14)
					print("STONES p%s %s %s:00 look %s: %d draw calls, %d triangles" % [t, v, h, n, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
	m.get_tree().quit()


func cost(where: String) -> void:
	m.get_viewport().disable_3d = false
	Engine.time_scale = 0.0
	for i in 12:
		await m.get_tree().process_frame
	var got := {2: [], 3: []}
	for r in 10:
		print("STONES round %d" % r)
		for k in 2:
			var n := 2 + (k + r) % 2
			look(n)
			for i in 5:
				var t0 := Time.get_ticks_usec()
				await RenderingServer.frame_post_draw
				await m.get_tree().process_frame
				if i > 1:
					got[n].append((Time.get_ticks_usec() - t0) / 1000.0)
	var line := ""
	for n in got:
		got[n].sort()
		line += "   look %d: %.0f ms (half of them %.0f to %.0f)" % [n, got[n][got[n].size() / 2], got[n][got[n].size() / 4], got[n][got[n].size() * 3 / 4]]
	print("STONES cost %s:%s" % [where, line])
