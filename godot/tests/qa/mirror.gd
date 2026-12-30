extends RefCounted
## MIRROR1 (30 Dec 2026): pictures of the mirror on the water, each view without it and with it. Only pictures.
## -- --play --plotdraw --askplots --qasave=<slot> --qa=res://tests/qa/mirror.gd --out=<folder> --v=name,hour,x,z,yaw,pitch,dist,height,ways   (as many --v as wanted; ways: off+on, only on, or on with
## numbers of data/sea_mirror.json laid over it: on:ripple=0.6:blur=0.2)   --turn=name,hour,x,z,yaw,pitch,dist,height,step,n: n pictures, each turned on by `step` degrees (or tilted, with --tilt)
## In small, without the game (1.5 GB): godot --path godot ... res://tests/qa/sea_bench.tscn -- --views=res://tests/qa/mirror.gd --out= --v=: plain painted blocks with windows, a pier and boats at the first bay.
const QA := preload("res://tests/qa/qa.gd")

func run(m) -> void:
	Growth.speed = "paused"
	Quality.set_level(QA.arg("level", "high"), false)
	QA.prep(m, 11.0)
	if m.field != null:
		m.field.set_tool("select")
	else:
		_blocks(m)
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


## Some plain houses with windows that light up at night, a pier on posts, two hulls: enough to judge a mirror by.
func _blocks(m) -> void:
	for c in m.get_children():
		if c is MeshInstance3D and (c as MeshInstance3D).mesh is BoxMesh:
			c.visible = false                                       # (the bench's own two hang over the water)
	var paint := func(c: Color) -> StandardMaterial3D:
		var s := StandardMaterial3D.new()
		s.albedo_color = c
		s.roughness = 0.95
		return s
	var lit := StandardMaterial3D.new()
	lit.albedo_color = Color(0.05, 0.07, 0.08)
	lit.emission_enabled = true
	lit.emission = Color(1.0, 0.45, 0.12)
	lit.emission_energy_multiplier = float(QA.arg("lit", "0"))
	var shutter: StandardMaterial3D = paint.call(Color(0.05, 0.25, 0.12))
	var box := func(at: Vector3, size: Vector3, mat: Material, turn := 0.0) -> void:
		var b := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = size
		b.mesh = bm
		b.material_override = mat
		b.position = at
		b.rotation.y = turn
		m.add_child(b)
	var from := Vector2(60, -83)
	var to := Vector2(87, -67)
	var turn := atan2(-(to - from).y, (to - from).x)
	var out := Vector2(0.51, -0.86)
	var cols := [Color(0.80, 0.33, 0.20), Color(0.62, 0.16, 0.16), Color(0.78, 0.66, 0.40), Color(0.84, 0.42, 0.52), Color(0.55, 0.62, 0.38)]
	for i in 5:
		var p := from.lerp(to, (i + 0.5) / 5.0)
		var high: float = [11.0, 8.5, 6.5, 10.0, 8.0][i]
		box.call(Vector3(p.x, 1.2 + high * 0.5, p.y), Vector3(6.2, high, 7.0), paint.call(cols[i]), turn)
		box.call(Vector3(p.x, 1.2 + high + 0.3, p.y), Vector3(6.6, 0.6, 7.6), paint.call(Color(0.5, 0.2, 0.1)), turn)
		for fl in int(high / 2.8):
			for k in 3:
				var w := p + (to - from).normalized() * (k - 1) * 1.9 + out * 3.53
				box.call(Vector3(w.x, 2.8 + fl * 2.8, w.y), Vector3(0.7, 1.2, 0.06), lit if (i + k + fl) % 2 == 0 else shutter, turn)
	box.call(Vector3(73.5 + out.x * 6.0, 0.4, -75 + out.y * 6.0), Vector3(34, 1.9, 5.0), paint.call(Color(0.6, 0.48, 0.3)), turn)
	for i in 8:                                                  # a pier on posts
		var p := Vector2(84, -78) + out * (2.0 * i)
		box.call(Vector3(p.x, 0.9, p.y), Vector3(2.0, 0.12, 2.02), paint.call(Color(0.36, 0.26, 0.17)), turn)
		for s in [-0.9, 0.9]:
			box.call(Vector3(p.x + out.y * s, 0.3, p.y - out.x * s), Vector3(0.16, 2.6, 0.16), paint.call(Color(0.25, 0.18, 0.12)), turn)
	for b in [[80.0, -90.0, 60.0], [68.0, -94.0, 200.0]]:
		var g := GozzoNew.make("Afloat", {})
		m.add_child(g)
		g.position = Vector3(b[0], 0.0, b[1])
		g.rotation.y = deg_to_rad(b[2])
		m.valley_sea.add_float(g, 2.8, 0.95)
