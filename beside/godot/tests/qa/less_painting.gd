extends RefCounted
const QA := preload("res://tests/qa/qa.gd")
## V2 (25 Dec 2026): the same view drawn in several ways, one after the other in ONE run, everything standing still: pictures to lay over one another,
## the time of a frame and of each part of it, and (with the counting layer, see $DOTS) how many dots each pass paints.
##   --places=<json file>: [{"name","x","z","up","yaw","pitch","dist","hour","ways","shot"}]   ways: which ways are drawn there ("game,noshade")
##   --out=<dir>  --rounds=2 (the ways take turns, every other round backwards)  --frames=3 (whole frames timed for each way in each round)
##   --samples=4: smooth the edges with so many samples in place of the 2 of "Picture: smooth". Without a graphics card this is needed for the soft dark in
##     corners to be there at all: the program that draws here has 1 and 4 samples, not 2, and with 2 asked for Godot finds no corners (his card has 2).
## Ways: new = as the game is now; old = as before V2; full, none, 75, 50, 25 = the soft dark in corners at that strength, whatever the height;
##   order0, order1 = painted in the old order, in the new one (data order), whatever the data has on; bed, under, sea = that thing left out;
##   solid, solidsea = the ground (the sea too) without holes (no discard); solidpaving = the paving of piazzas and lanes; solidall = all three;
##   skylate = the sky's light as it was a step of the hour ago; clock, clockold = the hour moves on as in the game at 30 pictures a second, 24 frames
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
	match QA.arg("samples"):
		"4": m.get_viewport().msaa_3d = Viewport.MSAA_4X
		"0": m.get_viewport().msaa_3d = Viewport.MSAA_DISABLED
	_cpu()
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
			var turn := Array(ways)
			if r % 2 == 1:
				turn.reverse()
			for w: String in turn:
				_way(w, true)
				for i in 10 if w == "skylate" or r == 0 and w == ways[0] else 3:
					await m.get_tree().process_frame
				if r == 0 and bool(p.get("shot", true)):
					await QA.snap(m, "%s/%s-%s.png" % [out, p.name, w], 2)
				var t := {"gpu": 0.0, "cpu": 0.0, "wall": 0.0, "sky": 0.0}
				var n := 24 if w.begins_with("clock") else int(QA.arg("frames", "3"))
				var painted := _painters()
				var others := _painters(true)
				for i in n:
					if w.begins_with("clock") and i % 7 == 0:           # (0.015 hours: the step in which the game moves the sun)
						m._set_time(m.time_h + 0.015)
					var t0 := Time.get_ticks_usec()
					await m.get_tree().process_frame
					t.wall += (Time.get_ticks_usec() - t0) / 1000.0 / n
					t.gpu += RenderingServer.viewport_get_measured_render_time_gpu(vp) / n
					t.cpu += RenderingServer.viewport_get_measured_render_time_cpu(vp) / n
					t.sky += _sky_time() / n
				var parts := _parts() + ", Painters %.0f, Others %.0f, Sky mean %.1f" % [(_painters() - painted) * 10.0 / n, (_painters(true) - others) * 10.0 / n, t.sky]
				print("LP %s %s %d: picture %.0f ms, processor %.1f ms, whole frame %.0f ms | %s | %s" % [p.name, w, r, t.gpu, t.cpu, t.wall, _dots(), parts])
				_way(w, false)
	m.get_tree().quit()


func _go(p: Dictionary) -> void:
	QA.look(m, Vector3(p.x, m.field.height(p.x, p.z) + float(p.get("up", 0.0)), p.z), p.yaw, p.pitch, p.dist, float(p.get("fov", 45.0)))
	m.cam._process(0.0)


func _corner(from: float) -> void:
	LessPainting.cfg.corner.dist = {"from": from, "to": from + 1.0}
	LessPainting.cfg.corner.near = {"from": from, "to": from + 1.0}


## The three materials as LessPainting.order() says now (so "new" is always what the data has).
func _order() -> void:
	var bed: MeshInstance3D = m.find_child("IslandSeaBed", true, false)
	if m.bed_mat == null and LessPainting.order("sea_bed") > 0:       # the order is off in the data: the bed has no material of its own yet
		m.bed_mat = m.field_mat.duplicate()
	if m.bed_mat != null:
		m.bed_mat.render_priority = LessPainting.order("sea_bed")
		bed.set_surface_override_material(0, m.bed_mat if LessPainting.order("sea_bed") > 0 else m.field_mat)
	m.field_mat.render_priority = LessPainting.order("ground")
	m.valley_water.render_priority = LessPainting.order("sea")


## Every paving material in the scene (piazzas, lanes, steps).
func _paving() -> Array:
	if not before.has("paving"):
		var all := {}
		for g: GeometryInstance3D in m.find_children("*", "GeometryInstance3D", true, false):
			var some: Array = [g.material_override]
			var mesh: Mesh = g.mesh if g is MeshInstance3D else (g.multimesh.mesh if g is MultiMeshInstance3D and g.multimesh != null else null)
			for i in mesh.get_surface_count() if mesh != null else 0:
				some.append(mesh.surface_get_material(i))
				if g is MeshInstance3D:
					some.append(g.get_surface_override_material(i))
			for x in some:
				if x is ShaderMaterial and x.shader != null and x.shader.resource_path.ends_with("paving.gdshader"):
					all[x] = true
		before.paving = all.keys()
		print("LP paving materials: %d" % all.size())
	return before.paving


func _way(w: String, on: bool) -> void:
	var bed: MeshInstance3D = m.find_child("IslandSeaBed", true, false)
	match w:
		"old", "clockold":
			LessPainting.on = not on
			_order()
		"order0", "order1":
			if on:
				before.order = LessPainting.cfg.order.on
			LessPainting.cfg.order.on = w == "order1" if on else before.order
			_order()
		"full", "none":
			if on:
				before.corner = LessPainting.cfg.corner.duplicate(true)
				_corner(1.0e8 if w == "full" else -10.0)
			else:
				LessPainting.cfg.corner = before.corner
		"75", "50", "25":
			_way("full", on)
			if on:
				before.corner_full = m.corner_full
				m.corner_full *= float(w) / 100.0
			else:
				m.corner_full = before.corner_full
		"bed":
			bed.visible = not on
		"sea":
			m.valley_sea.visible = not on
		"under":                                                     # the ground that lies wholly under water, and the bed
			bed.visible = not on
			for t in m.find_children("*", "MeshInstance3D", true, false):
				if t.mesh != null and t.get_active_material(0) == m.field_mat and (t.global_transform * t.get_aabb()).end.y < -0.8:
					t.visible = not on
		"solid", "solidsea", "solidpaving", "solidall":
			var mats: Array = {"solid": [m.field_mat], "solidsea": [m.field_mat, m.valley_water], "solidpaving": _paving(), "solidall": [m.field_mat, m.valley_water] + _paving()}[w]
			for mat: ShaderMaterial in mats:
				if on:
					before[mat] = mat.shader
					if not before.has(mat.shader.resource_path):           # one copy for all materials that share a shader, as in the game
						var sh := Shader.new()
						sh.code = mat.shader.code.replace("discard;", ";")
						before[mat.shader.resource_path] = sh
					mat.shader = before[mat.shader.resource_path]
				else:
					mat.shader = before[mat]
		"skylate":
			if on:
				var h: float = m.time_h
				before.sky = LessPainting.cfg.sky.duplicate()
				LessPainting.cfg.sky.every_hours = 0.0
				m._set_time(h - float(before.sky.every_hours))
				LessPainting.cfg.sky.every_hours = 9.0
				LessPainting.cfg.sky.high_sun = -1.0
				LessPainting.cfg.sky.spare = -200.0
				m._set_time(h)
			else:
				LessPainting.cfg.sky = before.sky
				m._sky_at = -100.0
				m._set_time(m.time_h)


## The processor's time for one move of the sun, old and new in turns.
func _cpu() -> void:
	var h: float = m.time_h
	for r in 3:
		for old in [true, false]:
			LessPainting.on = not old
			var t0 := Time.get_ticks_usec()
			for i in 100:
				m._set_time(h + 0.015 * (i + 1))
			print("LP processor, one move of the sun, %s: %.3f ms" % ["old" if old else "new", (Time.get_ticks_usec() - t0) / 100000.0])
	m._set_time(h)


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


## How long the sky's light took in this picture (with --gpu-profile): the mean over all pictures counts, as it is made in eight of them and then rests.
func _sky_time() -> float:
	var at := _parts().find("Setup Sky ")
	return _parts().substr(at + 10).to_float() if at >= 0 else 0.0


## The time the painting threads of the drawing program have worked, in hundredths of a second (llvmpipe, without a graphics card only): how much there is to
## paint. others: all the other threads instead. The picture's own time also has the waiting of one thread for another in it.
func _painters(others := false) -> float:
	var sum := 0.0
	for t in DirAccess.get_directories_at("/proc/self/task"):
		var f := FileAccess.open("/proc/self/task/%s/stat" % t, FileAccess.READ)
		if f == null:
			continue
		var l := f.get_line()
		if l.contains("(llvmpipe") != others:
			var c := l.get_slice(") ", 1).split(" ")
			sum += float(c[11]) + float(c[12])
	return sum


## Godot's own marks (with --gpu-profile): how long each part of the picture took.
func _parts() -> String:
	var rd := RenderingServer.get_rendering_device()
	var out: Array[String] = []
	for i in rd.get_captured_timestamps_count() - 1:
		var ms := (rd.get_captured_timestamp_gpu_time(i + 1) - rd.get_captured_timestamp_gpu_time(i)) / 1e6
		if ms > 0.4:
			out.append("%s %.1f" % [rd.get_captured_timestamp_name(i), ms])
	return ", ".join(out)
