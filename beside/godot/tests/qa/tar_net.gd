extends RefCounted
## T3-net: pictures of a fishing tartana of a save at work, in the whole game: the game runs on by itself, at each asked second of the net's own clock the picture stands still.
##   pl.sh ... godot --path godot --rendering-method forward_plus ... --fixed-fps 10 -- --play --plotdraw --askplots --qasave=late --qa=res://tests/qa/tar_net.gd --out=DIR
##   [--boat=0] [--at=-1,8,17,23,30,38,48,57] [--view=close,men,40m,150m,low] [--start=70] [--film=12 (pictures a second, first view only)]
const QA := preload("res://tests/qa/qa.gd")


func run(m) -> void:
	var f: PlotField = m.field
	QA.prep(m, 9.0)
	for i in 10:
		await m.get_tree().process_frame
	m.get_viewport().disable_3d = true
	SailingBoat.all = true
	Growth.speed = "slow"
	Coin.clock = float(QA.arg("start", "70"))
	var out := QA.arg("out", "/tmp/tarnet")
	DirAccess.make_dir_recursive_absolute(out)
	var want := Array(QA.arg("at", "-1,8,17,23,30,38,48,57").split(",")).map(func(x): return float(x))
	var film := float(QA.arg("film", "0"))
	if film > 0.0:
		var a: float = want[0]
		var b: float = want[-1]
		want = []
		while a < b:
			want.append(a)
			a += 1.0 / film
	var cam := Camera3D.new()
	cam.fov = 40.0
	cam.far = 4000.0
	m.add_child(cam)
	cam.make_current()
	var boat: Node3D = null
	var n := 0
	var frames := 0
	while n < want.size() and Coin.clock < 300.0:
		await m.get_tree().process_frame
		frames += 1
		if frames % 40 == 0:
			print("TN clock %.1f" % Coin.clock)                      # (g.sh stops a run that says nothing for 5 minutes)
		if boat == null or not is_instance_valid(boat):
			var all := f.boats_node.get_children().filter(func(b): return b.has_meta("sailing") and str(b.get_meta("big_boat")) == "tartana" and not b.is_queued_for_deletion() and (b.get_meta("sailing") as SailingBoat).net != null and (b.get_meta("sailing") as SailingBoat).net.busy())
			if all.size() > int(QA.arg("boat", "0")):
				boat = all[int(QA.arg("boat", "0"))]
				print("TN ", boat.get_meta("place"), " at ", boat.position, " clock ", Coin.clock)
			else:
				continue
		var s: SailingBoat = boat.get_meta("sailing")
		if s.net.now() > TarNet.NONE and s.net.now() < want[n]:
			_look(cam, boat, "close")
			continue
		var was := Engine.time_scale
		Engine.time_scale = 0.0
		m.get_viewport().disable_3d = false
		for v in QA.arg("view", "close,men,40m,150m,low").split(","):
			_look(cam, boat, v)
			for i in (1 if film > 0.0 else 2):
				await m.get_tree().process_frame
			RenderingServer.force_draw()
			m.get_viewport().get_texture().get_image().save_jpg("%s/%s-%03d.jpg" % [out, v, n], 0.9)
		m.get_viewport().disable_3d = true
		Engine.time_scale = was
		n += 1
		print("TN picture ", n)
	print("TN pictures ", n)
	m.get_tree().quit()


func _look(cam: Camera3D, boat: Node3D, v: String) -> void:
	var e: Array = {"close": [Vector3(1.8, 0.6, -1.0), 60.0, -20.0, 17.0], "men": [Vector3(0.6, 1.0, -1.5), 35.0, -25.0, 7.0], "40m": [Vector3(2, 0, 0), 70.0, -30.0, 40.0],
		"150m": [Vector3(2, 0, 0), 60.0, -42.0, 130.0], "low": [Vector3(1.5, 1.0, 0), 110.0, -5.0, 34.0], "deck": [Vector3(0.0, 0.9, -2.0), 205.0, -30.0, 8.0],
		"fish": [Vector3(0.0, 0.7, -2.0), 200.0, -38.0, 4.5], "bag": [Vector3(1.2, 0.8, -1.5), 75.0, -14.0, 6.0], "stern": [Vector3(0.0, 1.0, -3.2), 60.0, -25.0, 5.0]}[v]
	var yaw := atan2(boat.transform.basis.z.x, boat.transform.basis.z.z)
	var q := Basis(Vector3.UP, yaw + deg_to_rad(e[1])) * Basis(Vector3.RIGHT, deg_to_rad(e[2]))
	cam.global_transform = Transform3D(q, boat.position + Basis(Vector3.UP, yaw) * (e[0] as Vector3) + q.z * e[3])
