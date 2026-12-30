extends RefCounted
## NEIGH1: pictures of the neighbour town (scripts/neighbour_town.gd). -- --play --samples=4 --qa=res://tests/qa/neighbour.gd --out=DIR --views=name,name [--hour=13]
const QA := preload("res://tests/qa/qa.gd")

func run(m) -> void:
	var out := QA.arg("out", "/tmp/neigh")
	for i in 6:
		await m.get_tree().process_frame
	QA.prep(m, float(QA.arg("hour", "15.4")))
	var live := float(QA.arg("live", "0"))                          # the game runs on by itself for so many seconds first
	if live > 0.0:
		Engine.time_scale = 4.0
		var from := Time.get_ticks_msec()
		var n := 0
		while Time.get_ticks_msec() - from < live * 1000.0:
			await m.get_tree().process_frame
			n += 1
		print("NEIGH live: ", n, " pictures in ", live, " s; town in the scene: ", is_instance_valid(NeighbourTown.now))
	Engine.time_scale = 0.0
	var V := {"open": NeighbourTown.cfg.view if NeighbourTown.on() else Island.cfg.start_view, "close": [140, 4, -138, 60, -32, 70, 44], "piazza": [142, 4, -134, 28, -20, 34, 44]}
	for v in QA.arg("views", "open").split(","):
		var a: Array = V[v] if V.has(v) else Array(v.split("/")).map(func(x): return float(x))
		QA.look(m, Vector3(a[0], a[1], a[2]), a[3], a[4], a[5], a[6])
		var t := Time.get_ticks_msec()
		await QA.snap(m, "%s/%s.jpg" % [out, v.replace("/", "_")])
		print("NEIGH: ", v, " ", Time.get_ticks_msec() - t, " ms, draws ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " prims ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
		if QA.arg("cost", "") != "" and NeighbourTown.now != null:      # what it adds: the same view with and without, in turns
			var sum := {true: [0.0, 0, 0], false: [0.0, 0, 0]}
			for turn in 8:
				var there := turn % 2 == 0
				NeighbourTown.now.visible = there
				for i in 2:
					await RenderingServer.frame_post_draw
				var t0 := Time.get_ticks_usec()
				for i in 5:
					await RenderingServer.frame_post_draw
				sum[there][0] += (Time.get_ticks_usec() - t0) / 5000.0 / 4.0
				sum[there][1] = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
				sum[there][2] = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
			NeighbourTown.now.visible = true
			for i in 2:
				await RenderingServer.frame_post_draw
			if QA.arg("cost", "") == "parts":                            # and what each piece of it takes
				for n in NeighbourTown.now.find_children("*", "GeometryInstance3D", true, false):
					if not (n as Node3D).is_visible_in_tree():
						continue
					(n as Node3D).visible = false
					for i in 2:
						await RenderingServer.frame_post_draw
					print("NEIGH part: ", n.name, " ", int(sum[true][2]) - RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), " triangles")
					(n as Node3D).visible = true
			print("NEIGH cost: ", v, "  with ", sum[true], "  without ", sum[false], "  (ms a picture, draws, triangles)")
	print("NEIGH: in the unknown sea? ", UnknownSea.hides(NeighbourTown.at()))
	m.get_tree().quit()
