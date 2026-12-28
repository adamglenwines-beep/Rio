extends RefCounted
const QA := preload("res://tests/qa/qa.gd")
## F2 (v1.314): the open sea from Adam's height, close up and wide, in daylight, new and old in turn, and with parts off.
## -- --play --qa=res://tests/qa/sea.gd --out=/tmp/x [--parts] [--row] (row: five moments of the middle view)

func run(m) -> void:
	var out := "/tmp/sea"
	var args := OS.get_cmdline_user_args()
	for a in args:
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
	DirAccess.make_dir_recursive_absolute(out)
	var t: SceneTree = m.get_tree()
	QA.prep(m, 10.0)
	var mat: ShaderMaterial = m.valley_water
	var views := [["adam", Vector3(92, 0, 78), 100.0, -48.0, 52.0], ["mid", Vector3(120, 0, 95), 250.0, -52.0, 62.0], ["close", Vector3(125, 0, 100), 250.0, -40.0, 22.0], ["wide", Vector3(150, 0, 60), 285.0, -38.0, 230.0], ["low", Vector3(140, 0, 90), 160.0, -14.0, 60.0]]
	var takes := [["new", {}]] if QA.has("newonly") else [["new", {}], ["old", {"sea3_weave": 0.0}]]
	if "--parts" in args:
		takes = [["old", {"sea3_weave": 0.0}], ["old-noripples", {"sea3_weave": 0.0, "sea3_chop": 0.0, "ripple_amount": 0.0}], ["old-noswell", {"sea3_weave": 0.0, "roll_count": 0}], ["new", {}]]
	for v in views:
		if QA.arg("only") != "" and not v[0] in QA.arg("only").split(","):
			continue
		if "--parts" in args and v[0] != "adam":
			continue
		m.cam.set_view({"target": v[1], "yaw": v[2], "pitch": v[3], "dist": v[4], "fov": 45.0})
		for k in takes:
			var was := {}
			for p in k[1]:
				was[p] = mat.get_shader_parameter(p)
				mat.set_shader_parameter(p, k[1][p])
			for n in (5 if "--row" in args and v[0] == "adam" else 1):
				Sea._clock = 30.0 + n * 0.8
				for i in 5:
					await t.process_frame
				await RenderingServer.frame_post_draw
				m.get_viewport().get_texture().get_image().save_jpg("%s/%s-%s%s.jpg" % [out, v[0], k[0], "" if n == 0 else "-%d" % n], 0.9)
			for p in was:
				mat.set_shader_parameter(p, was[p])
	print("QA sea: done")
	t.quit()
