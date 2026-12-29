extends RefCounted
const QA := preload("res://tests/qa/qa.gd")
## CT1: what the bare home ground costs to draw, the same three heights over the harbour: run it on two lands, taking turns, and compare.
##   ... -- --play --plotdraw --askplots [--land=vernazza] --qasave=fresh --qa=res://tests/qa/land_cost.gd

func run(m) -> void:
	QA.prep(m, 10.5)
	var sp: Vector2 = m.field.springs()[0]
	var vp: Viewport = m.get_viewport()
	for v in [["street", 60.0, -14.0], ["usual", 150.0, -35.0], ["whole", 450.0, -60.0]]:
		var parts := []
		for yaw in [20.0, 140.0, 260.0]:
			QA.look(m, Vector3(sp.x, 5.0, sp.y), yaw, v[2], v[1])
			for i in 6:
				await m.get_tree().process_frame
			var t := Time.get_ticks_usec()
			for i in 5:
				await RenderingServer.frame_post_draw
			parts.append((Time.get_ticks_usec() - t) / 5000.0)
			print("Land cost: %s %s yaw %d: %.0f ms a frame, %d thousand triangles, %d draw calls" % [Lands.home, v[0], int(yaw), parts[-1], vp.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME) / 1000,
				vp.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)])
		print("Land cost: %s %s: %.0f ms" % [Lands.home, v[0], (parts[0] + parts[1] + parts[2]) / 3.0])
	m.get_tree().quit()
