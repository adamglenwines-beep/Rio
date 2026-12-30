extends RefCounted
## MIRROR1 (30 Dec 2026): pictures of the mirror on the water, each view without it and with it. Only pictures.
## -- --play --plotdraw --askplots --qasave=<slot> --qa=res://tests/qa/mirror.gd --out=<folder> --v=name,hour,x,z,yaw,pitch,dist,height,ways   (as many --v as wanted; ways: off+on, only on, or on with
## numbers of data/sea_mirror.json laid over it: on:ripple=0.6:blur=0.2)   --turn=name,hour,x,z,yaw,pitch,dist,height,step,n: n pictures, each turned on by `step` degrees (or tilted, with --tilt)
const QA := preload("res://tests/qa/qa.gd")

func run(m) -> void:
	Growth.speed = "paused"
	Quality.set_level(QA.arg("level", "high"), false)
	QA.prep(m, 11.0)
	m.field.set_tool("select")
	m.get_viewport().msaa_3d = Viewport.MSAA_4X
	for i in 6:
		await m.get_tree().process_frame
	var mir: Node = m.get_node_or_null("SeaMirror")
	print("MIR squares ", mir.tiles.size() if mir else -1)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--v="):
			var c := a.substr(4).split(",")
			_look(m, c)
			for way in (c[8] if c.size() > 8 else "off+on").split("+"):
				var parts := way.split(":")
				Quality.set_one("mirror", "off" if parts[0] == "off" else "now", false)
				for p in parts.slice(1):
					mir.mat.set_shader_parameter("mir_" + p.get_slice("=", 0), float(p.get_slice("=", 1)))
				await QA.snap(m, "%s/%s-%s.jpg" % [QA.arg("out"), c[0], way.replace(":", "_").replace("=", "")], 8)
				print("MIR ", c[0], " ", way, " whole ", mir.whole, " seen ", mir.visible)
				for p in parts.slice(1):
					mir.mat.set_shader_parameter("mir_" + p.get_slice("=", 0), float(SeaMirror.cfg[p.get_slice("=", 0)]))
		elif a.begins_with("--turn=") or a.begins_with("--tilt="):
			var c := a.substr(7).split(",")
			Quality.set_one("mirror", "now", false)
			for i in int(c[9]):
				var d := c.duplicate()
				var k := 4 if a.begins_with("--turn=") else 5
				d[k] = str(float(c[k]) + i * float(c[8]))
				_look(m, d)
				await QA.snap(m, "%s/%s-%02d.jpg" % [QA.arg("out"), c[0], i], 8 if i == 0 else 2)
	print("PICS ALLDONE")
	m.get_tree().quit()


func _look(m, c: PackedStringArray) -> void:
	if not is_equal_approx(m.time_h, float(c[1])):
		m._set_time(float(c[1]))
	QA.look(m, Vector3(float(c[2]), float(c[7]), float(c[3])), float(c[4]), float(c[5]), float(c[6]), 45.0)
