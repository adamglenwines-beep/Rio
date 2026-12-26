extends RefCounted
## Pictures of the shade steps (data/look.json s1): --shades=3,4 --hours=10.5,17.3 --c=name,x,z,yaw,pitch,dist,fov,y
const QA := preload("res://tests/qa/qa.gd")
func run(m) -> void:
	var f = m.field
	QA.prep(m, 10.5)
	f.set_tool("select")
	for i in 3:
		await m.get_tree().process_frame
	Engine.time_scale = 0.0
	for a in OS.get_cmdline_user_args():
		if not a.begins_with("--c="):
			continue
		var p: PackedStringArray = a.trim_prefix("--c=").split(",")
		var hrs := (p[8] if p.size() > 8 else "10.5").split("/")
		for h in hrs:
			for s in QA.arg("shades", "3,4").split(","):
				Look.shade = int(s)
				m._set_time(float(h))
				QA.look(m, Vector3(float(p[1]), float(p[7]), float(p[2])), float(p[3]), float(p[4]), float(p[5]), float(p[6]))
				await QA.snap(m, "%s/%s-%s-%s.png" % [QA.arg("out"), p[0], h, s], 3)
				print("LIGHT %s %s shade %s: sun %.3f %s fill %.3f bounce %.3f ambient %.3f %s corners %.2f/%.2f/%.2f/%.3f colour %.2f" % [p[0], h, s, m.sun.light_energy, str(m.sun.light_color), m.fill.light_energy, m.bounce.light_energy, m.env.ambient_light_energy, str(m.env.ambient_light_color), m.env.ssao_intensity, m.env.ssao_radius, m.env.ssao_power, m.env.ssao_light_affect, m.env.adjustment_saturation])
	m.get_tree().quit()
