extends RefCounted
const QA := preload("res://tests/qa/qa.gd")
## V2 (25 Dec 2026): the same view drawn in several ways, one after the other in ONE run, everything standing still: pictures to lay over one another,
## the time of a frame and of each part of it, and (with the counting layer, see $DOTS) how many dots each pass paints.
##   --places=<json file>: [{"name","x","z","up","yaw","pitch","dist","hour","ways","shot"}]   ways: which ways are drawn there ("game,noshade")
##   --out=<dir>  --rounds=2 (the ways take turns)  --frames=3 (whole frames timed for each way in each round)
## Ways: game = as it is; noshade = corner shade off; order = old order (all alike, before V2); bed, under, sea = that thing left out;
##   sky = the hour moves a little every frame (the sky's light picture is then made again without end)
var m
var before := {}

func run(main) -> void:
	m = main
	var out := QA.arg("out", "/tmp/less_painting")
	DirAccess.make_dir_recursive_absolute(out)
	var places: Array = JSON.parse_string(FileAccess.get_file_as_string(QA.arg("places")))
	QA.prep(m, float(places[0].hour))
	m.get_viewport().disable_3d = true
	for i in 60:
		await m.get_tree().process_frame
	for p in places:                                               # one lap first, so that the grass and the foam near each place are laid
		_go(p)
		for i in 40:
			await m.get_tree().process_frame
	m.get_viewport().disable_3d = false
	Engine.time_scale = 0.0
	var vp: RID = m.get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	for p in places:
		if not is_equal_approx(m.time_h, float(p.hour)):
			m._set_time(float(p.hour))
		_go(p)
		for i in 12:
			await m.get_tree().process_frame
		var ways: PackedStringArray = str(p.get("ways", "game")).split(",")
		var sums := {}
		for r in int(QA.arg("rounds", "2")):
			for w in ways:
				_way(w, true)
				for i in 3:
					await m.get_tree().process_frame
				if r == 0 and bool(p.get("shot", true)):
					await QA.snap(m, "%s/%s-%s.png" % [out, p.name, w], 2)
				var t := {"gpu": 0.0, "cpu": 0.0, "wall": 0.0}
				var n := int(QA.arg("frames", "3"))
				for i in n:
					if w == "sky":
						m._set_time(float(p.hour) + 0.001 * (i + 1))
					var t0 := Time.get_ticks_usec()
					await m.get_tree().process_frame
					t.wall += (Time.get_ticks_usec() - t0) / 1000.0 / n
					t.gpu += RenderingServer.viewport_get_measured_render_time_gpu(vp) / n
					t.cpu += RenderingServer.viewport_get_measured_render_time_cpu(vp) / n
				var parts := _parts()
				print("LP %s %s %d: picture %.0f ms, processor %.1f ms, whole frame %.0f ms | %s | %s" % [p.name, w, r, t.gpu, t.cpu, t.wall, _dots(), parts])
				_way(w, false)
	m.get_tree().quit()


func _go(p: Dictionary) -> void:
	QA.look(m, Vector3(p.x, m.field.height(p.x, p.z) + float(p.get("up", 0.0)), p.z), p.yaw, p.pitch, p.dist, float(p.get("fov", 45.0)))
	m.cam._process(0.0)


func _way(w: String, on: bool) -> void:
	match w:
		"noshade":
			if on:
				before.shade = m.env.ssao_enabled
				m.env.ssao_enabled = false
			else:
				m.env.ssao_enabled = before.shade
		"bed":
			m.find_child("IslandSeaBed", true, false).visible = not on
		"sea":
			m.valley_sea.visible = not on
		"under":                                                     # the ground that lies wholly under water, and the bed
			m.find_child("IslandSeaBed", true, false).visible = not on
			var n := 0
			for t in m.find_children("*", "MeshInstance3D", true, false):
				if t.mesh != null and t.get_active_material(0) == m.field_mat and (t.global_transform * t.get_aabb()).end.y < -0.8:
					t.visible = not on
					n += 1
			if on:
				print("LP under: %d pieces of ground" % n)
		"order":                                                     # sea after the land, bed after the sea
			m.valley_water.render_priority = 1 if on else 0
			var b: MeshInstance3D = m.find_child("IslandSeaBed", true, false)
			if on:
				var c: ShaderMaterial = m.field_mat.duplicate()
				c.render_priority = 2
				b.material_override = c
			else:
				b.material_override = null
		"order2":                                                    # and the ground after houses and plants
			_way("order", on)
			m.field_mat.render_priority = 1 if on else 0
			if on:
				m.valley_water.render_priority = 2
				m.find_child("IslandSeaBed", true, false).material_override.render_priority = 3


## The last whole frame the counting layer wrote: the dots of each pass, biggest first. (P width height colours samples format DOTS triangles ms)
func _dots() -> String:
	var f := OS.get_environment("DOTS")
	if f == "" or not FileAccess.file_exists(f):
		return "not counted"
	var all := FileAccess.get_file_as_string(f)
	var frames := all.rsplit("F ", true, 1)
	var out: Array[String] = []
	for l in frames[-1].split("\n"):
		var c := l.split(" ")
		if c.size() == 9 and int(c[6]) + int(c[7]) > 0:
			out.append("%sx%s c%s f%s: %.0fk dots %.0fk tri %.0f ms" % [c[1], c[2], c[3], c[5], float(c[6]) / 1000.0, float(c[7]) / 1000.0, float(c[8])])
	return "; ".join(out)


## Godot's own marks (with --gpu-profile): how long each part of the picture took.
func _parts() -> String:
	var rd := RenderingServer.get_rendering_device()
	var out: Array[String] = []
	for i in rd.get_captured_timestamps_count() - 1:
		var ms := (rd.get_captured_timestamp_gpu_time(i + 1) - rd.get_captured_timestamp_gpu_time(i)) / 1e6
		if ms > 0.4:
			out.append("%s %.1f" % [rd.get_captured_timestamp_name(i), ms])
	return ", ".join(out)
