extends RefCounted
const QA := preload("res://tests/qa/qa.gd")
## 26 Dec 2026 (Adam: "Stop those too"): does everything stand still in a pause: water, clouds' shadows, plants, smoke, lamps, people, boats? A late save, whole pictures.
##   ... --rendering-method forward_plus --rendering-driver vulkan --fixed-fps 12 --path godot -- --play --plotdraw --askplots --qasave=late --kilnsmoke --qa=res://tests/qa/pause_all.gd --out=DIR [--only=a,b]
## For each place two pictures in a pause 3 seconds apart (a, b), two while the game runs (c, d), and where a and b differ (moved). Lines "Pause all": how many dots changed.
## name, x, z, yaw, pitch, dist, hour ("kiln": the first lime kiln)
const VIEWS := [["kiln", 0, 0, 30, -18, 26, 12.0], ["land", 78, -35, 40, -34, 150, 10.0], ["grass", 60, -75, 20, -24, 22, 10.0], ["beach", 80, 62, 112, -30, 30, 12.0], ["cliff", 0, 0, 112, -30, 40, 12.0], ["night", 92, -74, 180, -20, 28, 20.5]]


func run(m) -> void:
	var out := QA.arg("out", "/tmp/pause_all")
	DirAccess.make_dir_recursive_absolute(out)
	QA.prep(m, 12.0)
	m.field.set_tool("select")
	m.get_viewport().msaa_3d = Viewport.MSAA_4X                  # (the cloud's software card has no 2 samples: see clouds.gd)
	ProjectSettings.set_setting("rendering/anti_aliasing/quality/msaa_3d", Viewport.MSAA_4X)
	m.get_viewport().disable_3d = true                          # (a whole picture takes seconds in the cloud)
	Growth.speed = "slow"
	Coin.clock = GameClock.day() * 0.3
	for i in 40:
		await m.get_tree().process_frame
	var kiln: Node3D = m.find_children("Smoke", "", true, false).filter(func(q): return q is KilnSmoke and not q.is_queued_for_deletion()).pop_front()
	var bush: Node3D = null
	for q in m.find_children("*", "MultiMeshInstance3D", true, false):
		var mm := q as MultiMeshInstance3D
		if bush == null and mm.material_override is ShaderMaterial and (mm.material_override as ShaderMaterial).shader.resource_path.contains("cliff_bush") and mm.multimesh.instance_count > 20:
			bush = mm
	for v in VIEWS:
		if QA.arg("only") != "" and not v[0] in QA.arg("only").split(","):
			continue
		var at := Vector3(v[1], maxf(PlotField.height(v[1], v[2]), 0.0) + 1.0, v[2])
		if v[0] == "kiln":
			if kiln == null:
				continue
			kiln.set_working(true)
			at = kiln.global_position + Vector3(0, 4, 0)
		elif v[0] == "cliff":
			if bush == null:
				continue
			at = bush.global_transform * bush.get_aabb().get_center()
		QA.look(m, at, v[3], v[4], v[5])
		m._set_time(v[6])
		print("Pause all: ", v[0])
		m.get_viewport().disable_3d = false
		Growth.speed = "paused"
		m.get_viewport().disable_3d = true                      # grass and near roofs are laid a few a frame
		for i in 60:
			await m.get_tree().process_frame
		for i in 600:
			if not m.find_children("*", "", true, false).any(func(q): return q is HillGrass and not q._todo.is_empty()):
				break
			await m.get_tree().process_frame
		m.get_viewport().disable_3d = false
		await QA.snap(m, "", 3)
		m.get_viewport().scaling_3d_scale = 0.25                # and the sky's light goes on for a while after a change of hour
		for i in 40:
			await m.get_tree().process_frame
		m.get_viewport().scaling_3d_scale = 1.0
		var p := await _pair(m, "paused", "%s/%s" % [out, v[0]], ["a", "b"])
		var r := await _pair(m, "slow", "%s/%s" % [out, v[0]], ["c", "d"])
		var moved := Image.create(p[0].get_width(), p[0].get_height(), false, Image.FORMAT_L8)
		print("Pause all: %s at %s: dots changed in 3 s: %d in a pause, %d running, of %d" % [v[0], str(at.snapped(Vector3.ONE)), _count(p[0], p[1], moved), _count(r[0], r[1], null), p[0].get_width() * p[0].get_height()])
		moved.save_png("%s/%s_moved.png" % [out, v[0]])
	print("Pause all: done")
	m.get_tree().quit()


func _pair(m, speed: String, name: String, ab: Array) -> Array:
	Growth.speed = speed
	var vp: Viewport = m.get_viewport()
	vp.disable_3d = true
	for i in 14:
		await m.get_tree().process_frame
	vp.disable_3d = false
	var got := [await QA.snap(m, "%s_%s.png" % [name, ab[0]], 2)]
	vp.disable_3d = true
	for i in 33:
		await m.get_tree().process_frame
	vp.disable_3d = false
	print("Pause all:   ", name.get_file(), " ", speed)
	got.append(await QA.snap(m, "%s_%s.png" % [name, ab[1]], 2))
	return got


static func _count(a: Image, b: Image, moved: Image) -> int:
	var n := 0
	for y in a.get_height():
		for x in a.get_width():
			var p := a.get_pixel(x, y)
			var q := b.get_pixel(x, y)
			if maxi(absi(p.r8 - q.r8), maxi(absi(p.g8 - q.g8), absi(p.b8 - q.b8))) > 1:
				n += 1
				if moved != null:
					moved.set_pixel(x, y, Color.WHITE)
	return n
