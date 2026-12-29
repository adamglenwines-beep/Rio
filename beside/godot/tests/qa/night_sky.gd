extends RefCounted
## N41: the night sky: pictures at chosen hours, a clip of it turning, and the time of a frame. Runs on versions from before N41 too, for old beside new.
## --at=name,x,z,yaw,pitch,dist@hour/hour (as often as you like)  --out=<dir>
## --time=<frames> : the middle frame of each place and hour, with the sky's numbers standing still and with them moving, as they do while the clock runs.
## --clip=<pictures> : that many pictures of each place, the first at its first hour, a quarter of a second of the night between them.
const QA := preload("res://tests/qa/qa.gd")

func run(m) -> void:
	QA.prep(m, 3.58)
	m.get_viewport().msaa_3d = Viewport.MSAA_4X               # (the cloud's renderer cannot do 2: see clouds.gd)
	var out := QA.arg("out", "/tmp/n41")
	var jobs := {}                                            # hour -> places: the light is worked out anew for each hour
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--at="):
			var two: PackedStringArray = a.trim_prefix("--at=").split("@")
			for h in two[1].split("/"):
				if not jobs.has(h):
					jobs[h] = []
				jobs[h].append(two[0].split(","))
	for h: String in jobs:
		m._set_time(float(h))
		for p: PackedStringArray in jobs[h]:
			var at := Vector3(float(p[1]), maxf(PlotField.height(float(p[1]), float(p[2])), 0.0), float(p[2]))
			QA.look(m, at, float(p[3]), float(p[4]), float(p[5]))
			if QA.arg("time") != "":
				for i in 12:
					await m.get_tree().process_frame
				print("N41 time %s at %s: still %.1f ms, clock running %.1f ms" % [p[0], h, await _frames(m, float(h), 0.0), await _frames(m, float(h), 0.002)])
			elif QA.arg("clip") != "":
				for i in 20:
					await m.get_tree().process_frame
				for i in int(QA.arg("clip")):
					m._set_time(float(h) + i * 0.128)
					await QA.snap(m, "%s/%s-%03d.jpg" % [out, p[0], i], 2)
			else:
				await QA.snap(m, "%s/%s-%s.jpg" % [out, p[0], h], 3)
				print("N41 picture ", p[0], " ", h)
	print("N41 done")
	m.get_tree().quit()


func _frames(m, h: float, on: float) -> float:
	var t := []
	for i in int(QA.arg("time")):
		if on > 0.0:
			m._set_time(h + on * i)
		var t0 := Time.get_ticks_usec()
		await m.get_tree().process_frame
		t.append((Time.get_ticks_usec() - t0) / 1000.0)
	t.sort()
	return t[t.size() / 2]
