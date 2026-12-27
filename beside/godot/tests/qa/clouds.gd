extends RefCounted
## V5: the shadows of the clouds: pictures without and with, pictures some seconds apart, a clip, and the time of a frame.
## --at=name,x,z,yaw,pitch,dist (as often as you like)  --hours=11,8,22  --ways=without,with  --clocks=0,5,10 (seconds of drift)  --out=<dir>
## --time : without and with taking turns in one run.  --clip=<seconds>,<pictures a second> : start the game with --fixed-fps of the same number; the town goes on.
## --goods=fish : with the lines of that good shown.
## --cfg=dark:0.3,begin:0.5,soft:0.25 : try other numbers.
const QA := preload("res://tests/qa/qa.gd")

func run(m) -> void:
	QA.prep(m, 11.0)
	m.field.set_tool("select")
	for i in 3:
		await m.get_tree().process_frame
	# The cloud's software renderer can only smooth edges with 4 samples, not with the 2 of "Picture: smooth" (measured 26 Dec 2026): with 2 its depth picture
	# is empty, and the sheet takes everything to lie at the height of the sea. A real card has 2, 4 and 8. So here always 4.
	m.get_viewport().msaa_3d = Viewport.MSAA_4X
	ProjectSettings.set_setting("rendering/anti_aliasing/quality/msaa_3d", Viewport.MSAA_4X)
	var out := QA.arg("out", "/tmp/v5")
	DirAccess.make_dir_recursive_absolute(out)
	var C: Dictionary = CloudShadows.cfg()
	for t in QA.arg("cfg").split(",", false):
		var kv := t.split(":")
		if kv[0] == "dark":                                       # (deep is given to the sheet once: not to be tried this way)
			C.dark = float(kv[1])
		else:
			C.cover[kv[0]] = float(kv[1])
	if QA.arg("goods") != "":                                  # the lines of a good on the map: the clouds must not touch them
		Track.good = ""
		Track.toggle(QA.arg("goods"))
		m.field.track_view.build()
	Engine.time_scale = 0.0 if QA.arg("clip") == "" else 1.0
	print("V5 begins; the wind blows to ", Wind.way(), "; programs made ", _programs())
	for h in QA.arg("hours", "11").split(","):
		for a in OS.get_cmdline_user_args():
			if not a.begins_with("--at="):
				continue
			var p: PackedStringArray = a.trim_prefix("--at=").split(",")
			var at := Vector3(float(p[1]), maxf(PlotField.height(float(p[1]), float(p[2])), 0.0), float(p[2]))
			QA.look(m, at, float(p[3]), float(p[4]), float(p[5]))
			for way in QA.arg("ways", "without,with").split(","):
				StoneRun.set_on("clouds", way == "with")
				m._set_time(float(h))
				if QA.arg("clip") != "":
					await _clip(m, "%s/%s-%s-%s" % [out, p[0], h, way])
					continue
				for c in QA.arg("clocks", "0").split(","):
					Sea._clock = float(c)
					await QA.snap(m, "%s/%s-%s-%s-%s.jpg" % [out, p[0], h, way, c], 3)
					print("V5 picture %s at %s, %s, %s s" % [p[0], h, way, c])
			if QA.has("time"):
				await _time(m, "%s at %s" % [p[0], h])
	print("V5 programs made ", _programs())
	print("V5 done")
	m.get_tree().quit()


## How many painting programs the game has had to make while painting (a hitch each).
func _programs() -> int:
	return RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_DRAW)


func _clip(m, to: String) -> void:
	var z: PackedStringArray = QA.arg("clip").split(",")
	DirAccess.make_dir_recursive_absolute(to)
	for i in 24:                                                # the marks of the map fade first, and what is made a few a frame gets done
		await m.get_tree().process_frame
	Sea._clock = float(QA.arg("clocks", "0"))
	for i in int(z[0]) * int(z[1]):
		await RenderingServer.frame_post_draw
		if i % 24 == 0:
			print("V5 clip %s: picture %d" % [to.get_file(), i])
		m.get_viewport().get_texture().get_image().save_jpg("%s/%04d.jpg" % [to, i], 0.92)
		await m.get_tree().process_frame


## The middle one of nine frames, five turns each. "still": the sheet is there but takes nothing away (what the depth picture and the sheet cost by themselves
## is the same with it), so the two ways are only: no sheet, sheet.
func _time(m, what: String) -> void:
	var t := {"without": [], "with": []}
	for turn in 6:
		print("V5 turn %d" % turn)                               # (a run without a word for some minutes is taken for a hung one)
		for way in (["without", "with"] if turn % 2 == 0 else ["with", "without"]):
			StoneRun.set_on("clouds", way == "with")
			m._apply_time()
			for i in 3:
				await m.get_tree().process_frame
			for i in 9:
				var t0 := Time.get_ticks_usec()
				await m.get_tree().process_frame
				t[way].append((Time.get_ticks_usec() - t0) / 1000.0)
	for way in t:
		t[way].sort()
	print("V5time %s: without %.1f ms, with %.1f ms a frame (%+.2f %%); quickest %.1f and %.1f; video memory %d MB" % [what, t.without[27], t.with[27], (t.with[27] / t.without[27] - 1.0) * 100.0, t.without[0], t.with[0],
		int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576.0)])
