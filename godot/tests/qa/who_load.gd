extends RefCounted
## FPS2 (29 Dec 2026): who is seen just after a load, while the game is paused, after the camera has moved in the pause, and after a moment of play? Everybody in the picture is counted, as he is really
## drawn, and at the end written down with his place, so that two versions can be held against each other. Everything as in play (a little in each picture, not all at once). It needs a window:
##   xvfb-run -a godot --path godot --rendering-driver opengl3 --rendering-method gl_compatibility --fixed-fps 30 -- --play --plotdraw --askplots --qasave=<slot> --qa=res://tests/qa/who_load.gd
const VIEWS := [[78, -54, 72, -36, 100], [70, -64, 72, -30, 28], [70, -64, 250, -20, 16], [78, -54, 160, -40, 45]]
var m
var f


func run(main) -> void:
	m = main
	f = m.field
	var tree: SceneTree = m.get_tree()
	Play.ready()
	Play.cfg["autosave"] = false
	m.get_viewport().disable_3d = true
	PlotField.spread = true
	MoversView.on = true
	Growth.speed = "paused"
	var line := []
	for i in 121:
		await tree.process_frame
		if i in [1, 5, 10, 20, 30, 40, 60, 80, 120]:
			line.append("%d: %d" % [i, _seen().size()])
	print("Who is there: paused after the load, picture: people in it | " + ", ".join(line))
	for round_ in 2:
		for v in VIEWS:
			m.cam.set_view({"target": Vector3(v[0], 2, v[1]), "yaw": float(v[2]), "pitch": float(v[3]), "dist": float(v[4]), "fov": 45.0})
			var after := []
			for i in 13:
				await tree.process_frame
				if i in [1, 2, 4, 12]:
					after.append("%d" % _seen().size())
			var all := _seen()
			all.sort()
			print("Who is there: %s, view %s: after 1, 2, 4 and 12 pictures %s | %s" % ["paused" if round_ == 0 else "after a moment of play", str(v), ", ".join(after), str(hash(all))])
			for q in all:
				print("  who %d %s %s" % [round_, str(v[4]), q])
		Growth.speed = "slow"
		for i in 60:
			await tree.process_frame
		Growth.speed = "paused"
		await tree.process_frame
	print("Who is there: done")
	OS.kill(OS.get_process_id())


## Everybody who is drawn and in the picture: [who, where, which way], as text.
func _seen() -> Array:
	var planes: Array = m.cam.get_frustum()
	var out := []
	for kind in f.movers._mm:
		for mi in f.movers._mm[kind]:
			if not mi.visible or str(mi.name).contains("shade"):
				continue
			for q in mi.multimesh.visible_instance_count:
				var t: Transform3D = mi.multimesh.get_instance_transform(q)
				if not planes.any(func(p): return p.distance_to(t.origin) > 0.0):
					out.append("%s %.2f %.2f %.2f" % [str(kind).trim_suffix("_far"), t.origin.x, t.origin.y, t.origin.z])
	return out
