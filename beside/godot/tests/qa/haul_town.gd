extends RefCounted
## P2 (26 Dec 2026): films of a gozzo hauled up or pushed down, in a saved town with the game's own light and people. The game runs; its frames go to the views in turn:
##   godot --path godot --rendering-method forward_plus --rendering-driver vulkan --resolution 640x360 --fixed-fps <12 times the number of views> -- --play --plotdraw
##     --askplots --qasave=late --qa=res://tests/qa/haul_town.gd --out=DIR --boat=fish:91.7,-44.6:0 --when=home|morn --from=-22 --to=8 [--hour=21] [--qaramp] [--nohaul]
##     --view=near,62,-14,10/shore,100,-9,24/usual,30,-42,60      (name, turned from the sea, pitch, metres away)
## Seconds: home = the second it is home (its fish lands .2 s later), morn = the second it leaves. --qaramp: a boat ramp is built and its boat is the one filmed.
const QA := preload("res://tests/qa/qa.gd")


func run(m) -> void:
	var f: PlotField = m.field
	for i in 10:
		await m.get_tree().process_frame
	QA.prep(m, 10.0)
	m.get_viewport().disable_3d = true
	var key := QA.arg("boat", "fish:91.7,-44.6:0")
	if QA.has("qaramp"):
		var D = load("res://tests/qa/haul_day.gd").new()
		D.m = m
		D.f = f
		await D._ramp()
	var b: Node3D = null
	for c: Node3D in f.boats_node.get_children():
		if not c.is_queued_for_deletion() and c.has_meta("ramp") and (c.get_meta("place", "") == key if not QA.has("qaramp") else not str(c.get_meta("place", "")).begins_with("fish:")):
			b = c
	if b == null:
		print("QA haul town: no such boat")
		m.get_tree().quit()
		return
	key = str(b.get_meta("place", b.name))
	f.fishing_day().look()
	var T: Dictionary = b.get_meta("trip")
	var zero := float(T.home if QA.arg("when", "home") == "home" else T.leave)
	var out := QA.arg("out", "/tmp")
	var views := Array(QA.arg("view", "near,62,-14,10/usual,30,-42,60").split("/")).map(func(v): return v.split(","))
	for v in views:
		DirAccess.make_dir_recursive_absolute(out + "/" + v[0])
	var R: Dictionary = b.get_meta("ramp")
	var rest: Vector2 = (R.at as Vector2) + (R.dir as Vector2) * float(R.rest)
	var look_at := rest + (R.dir as Vector2) * 2.0
	var sea := rad_to_deg(atan2((R.dir as Vector2).x, (R.dir as Vector2).y))
	print("QA haul town: %s at %s, leaves %.1f, home %.1f, haul %.1f s" % [key, rest, T.leave, T.home, T.slide])
	Growth.speed = "slow"
	Coin.clock = maxf(0.05, zero + float(QA.arg("from", "-22")) - 1.0)
	var k := 0
	while Coin.clock < zero + float(QA.arg("to", "8")) and k < 6000:
		await m.get_tree().process_frame
		if Coin.clock < zero + float(QA.arg("from", "-22")):
			continue
		var v: PackedStringArray = views[k % views.size()]
		QA.look(m, Vector3(look_at.x, 1.0, look_at.y), sea + float(v[1]), float(v[2]), float(v[3]), 45.0)
		if k % 24 == 0:
			m._set_time(float(QA.arg("hour", str(fposmod(NewTime.hour_at(Coin.clock), 24.0)))))
		m.get_viewport().disable_3d = false
		await RenderingServer.frame_post_draw
		if k >= views.size() and DisplayServer.get_name() != "headless":
			m.get_viewport().get_texture().get_image().save_jpg("%s/%s/%05d.jpg" % [out, v[0], k / views.size()], 0.92)
		k += 1
		if k % 48 == 0:
			print("QA haul town: %d pictures" % k)                    # (a run that says nothing for five minutes is stopped)
	print("QA haul town: done, %d pictures" % k)
	m.get_tree().quit()
