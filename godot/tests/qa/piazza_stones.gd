extends RefCounted
## LOOK3: old and new piazza stones from the same spots, with the draw calls and triangles of each. PC renderer; -- --play --qasave=late
##   --qa=res://tests/qa/piazza_stones.gd --out=DIR [--views=yaw:pitch:dist,...]
const QA := preload("res://tests/qa/qa.gd")


func run(m) -> void:
	print("STONES begins")
	Growth.speed = "paused"
	m.get_viewport().disable_3d = true
	QA.prep(m, 12.0)
	var t: Vector2 = Towns.book(int(Towns.ids()[0])).at
	var i := 0
	for v in QA.arg("views", "162:-40:110,162:-40:40,342:-40:110,342:-40:40").split(","):
		QA.look(m, Vector3(t.x, m.field.height(t.x, t.y), t.y), float(v.get_slice(":", 0)), float(v.get_slice(":", 1)), float(v.get_slice(":", 2)))
		for on in [false, true]:
			StoneWall.set_calm(on, m.field.mats)
			m.get_viewport().disable_3d = false
			await QA.snap(m, "%s/%d-%s.png" % [QA.arg("out"), i, "new" if on else "old"], 14)
			print("STONES %s %s: %d draw calls, %d triangles" % [v, "new" if on else "old", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
		i += 1
	m.get_tree().quit()
