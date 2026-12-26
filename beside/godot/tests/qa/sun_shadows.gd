extends RefCounted
## V4: the sun's and the moon's shadows, old and new, from one spot at several heights.
## --at=name,x,z,yaw  --pitch=-40  --dists=40,100,150,250  --hours=9,12,17.5,22  --ways=old,new  --out=<dir>  --count: what the shadow maps take (draw
## calls, triangles).  --zoom=from,to,frames : a slow zoom, one small picture a frame, and how much it changes from one to the next.
const QA := preload("res://tests/qa/qa.gd")

func run(m) -> void:
	QA.prep(m, 9.0)
	m.field.set_tool("select")
	for i in 3:
		await m.get_tree().process_frame
	Engine.time_scale = 0.0
	print("V4 begins")
	var out := QA.arg("out", "/tmp/v4")
	var pitch := float(QA.arg("pitch", "-40"))
	for h in QA.arg("hours", "9").split(","):
		m._set_time(float(h))
		for a in OS.get_cmdline_user_args():
			if not a.begins_with("--at="):
				continue
			var p: PackedStringArray = a.trim_prefix("--at=").split(",")
			var at := Vector3(float(p[1]), maxf(PlotField.height(float(p[1]), float(p[2])), 0.0), float(p[2]))
			var tilt := float(p[4]) if p.size() > 4 else pitch
			for d in (p[5].split("/") if p.size() > 5 else QA.arg("dists", "150").split(",")):
				for way in QA.arg("ways", "old,new").split(","):
					_way(way)
					QA.look(m, at, float(p[3]), tilt, float(d))
					await QA.snap(m, "%s/%s-%s-%s-%s.%s" % [out, p[0], d, h, way, QA.arg("ext", "jpg")], 3)
					_say(m, "%s %s m at %s, %s" % [p[0], d, h, way])
				if QA.has("time"):
					await _time(m, "%s %s m at %s" % [p[0], d, h])
			if QA.arg("zoom") != "":
				for way in QA.arg("ways", "old,new").split(","):
					_way(way)
					await _zoom(m, at, float(p[3]), tilt, "%s/zoom-%s-%s-%s" % [out, p[0], h, way])
	print("V4 done")
	m.get_tree().quit()


## old, new, or a try: one (one map at every tilt), four (four rings always), thin (as new, thin parts and all),
## parts (as new, every part of a wall for itself), wide (as new, one step of the reach further).
func _way(way: String) -> void:
	var fresh: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/sun_shadows.json"))
	StoneRun.set_on("shadows", way != "old")
	if way.contains("one"):
		fresh.one_map.under = 1.0e6
		fresh.one_map.over = 1.0e6
	if way.contains("four"):
		fresh.one_map.under = 0.0
		fresh.one_map.over = 0.0
	if way.contains("thin"):
		fresh.thin.from = 1.0e6
	if way.contains("parts"):                                 # as new, the walls' own parts and no sheets
		fresh.sheet.from = 1.0e6
	if way.contains("wide"):                                  # one step of the reach further, the camera where it is
		fresh.far.spare *= float(fresh.step.size)
		fresh.far.most *= float(fresh.step.size)
	SunReach.cfg = fresh


## --time: old and new taking turns on one view: the middle one of 9 frames, three turns each.
func _time(m, what: String) -> void:
	var t := {"old": [], "new": []}
	for turn in 3:
		for way in (["old", "new"] if turn % 2 == 0 else ["new", "old"]):
			_way(way)
			for i in 3:
				await m.get_tree().process_frame
			for i in 9:
				var t0 := Time.get_ticks_usec()
				await m.get_tree().process_frame
				t[way].append((Time.get_ticks_usec() - t0) / 1000.0)
	for way in t:
		t[way].sort()
	print("V4time %s: old %.0f ms, new %.0f ms a frame (%+.1f %%); quickest %.0f and %.0f" % [what, t.old[13], t.new[13], (t.new[13] / t.old[13] - 1.0) * 100.0, t.old[0], t.new[0]])


func _say(m, what: String) -> void:
	var vp: RID = m.get_viewport().get_viewport_rid()
	var S := RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW
	var V := RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE
	var s: DirectionalLight3D = m.sun if m.sun.visible else m.moon
	print("V4 %s: shadows %d calls, %d thousand triangles; picture %d calls, %d thousand; reach %.0f m, %s, first ring %.0f m, blur %.2f, lift %.4f" % [what,
		RenderingServer.viewport_get_render_info(vp, S, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME),
		RenderingServer.viewport_get_render_info(vp, S, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME) / 1000,
		RenderingServer.viewport_get_render_info(vp, V, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME),
		RenderingServer.viewport_get_render_info(vp, V, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME) / 1000,
		s.directional_shadow_max_distance, "one map" if s.directional_shadow_mode == DirectionalLight3D.SHADOW_ORTHOGONAL else "four rings",
		s.directional_shadow_split_1 * s.directional_shadow_max_distance, s.shadow_blur, s.shadow_bias])


## A slow zoom out: the picture of each frame, and how far it is from the one before (the mean of the differences, 0 to 255), next to the same zoom without
## any shadow: what is over is the shadows' own doing.
func _zoom(m, at: Vector3, yaw: float, tilt: float, to: String) -> void:
	var z: PackedStringArray = QA.arg("zoom").split(",")
	var n := int(z[2])
	DirAccess.make_dir_recursive_absolute(to)
	for i in n:
		var d := float(z[0]) * pow(float(z[1]) / float(z[0]), float(i) / (n - 1))
		QA.look(m, at, yaw, tilt, d)
		await QA.snap(m, "%s/%04d.jpg" % [to, i], 2 if i > 0 else 3)
		print("V4zoom %s %d %.2f %.1f %s" % [to.get_file(), i, d, m.sun.directional_shadow_max_distance, "one" if m.sun.directional_shadow_mode == 0 else "four"])
