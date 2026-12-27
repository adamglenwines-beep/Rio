extends RefCounted
## N35: films of boats coming in to their places in a saved town, seen from above as the owner films them. PC renderer:
##   --fixed-fps 8 ... --qasave=late --qa=res://tests/qa/ashore_film.gd --boat=fish:zone:2:2:0 --out=DIR [--home] [--secs=26] [--qaspeed=slow] [--dist=34] [--yaw=20] [--pitch=-55]
## --boat: a fishing boat's key, or route:<n> (then to the other town, or with --home back to its own). --hour: the light.
const QA := preload("res://tests/qa/qa.gd")


func run(m) -> void:
	var f: PlotField = m.field
	for i in 8:
		await m.get_tree().process_frame
	QA.prep(m, float(QA.arg("hour", "15")))
	var key := QA.arg("boat")
	var day := float(Coin.cfg.rent.every_seconds)
	f.fishing_day().look()
	f.boat_ways().look(true)
	var at := Vector2.ZERO
	var ends := 0.0
	if key.begins_with("route:"):
		var home := QA.has("home")
		for r in Routes.list:
			if "route:%d" % int(r.id) == key:
				var late := f.boat_ways().late(key, "back" if home else "out", float(r.go.get("late", 0.0)))
				ends = (float(r.go.back_to if home else r.go.out_to) + late) * day
		at = f.moorings().spot(key if home else key.replace("route", "visit")).at
	else:
		for b in f.boats_node.get_children():
			if BoatWays.key_of(b) == key:
				ends = float(f.boat_hours(b, f.fish_hours()).back_to) * day
				at = b.get_meta("home")
	Growth.speed = QA.arg("qaspeed", "slow")
	var fast := float(Play.cfg.arrivals.speeds.get(Growth.speed, 1.0))
	var secs := float(QA.arg("secs", "26"))
	Coin.clock = ends - secs + 5.0 - 1.0 * fast
	var dir := QA.arg("out")
	DirAccess.make_dir_recursive_absolute(dir)
	QA.look(m, Vector3(at.x + float(QA.arg("dx", "0")), 0.5, at.y + float(QA.arg("dz", "0"))), float(QA.arg("yaw", "20")), float(QA.arg("pitch", "-55")), float(QA.arg("dist", "34")), 45.0)
	var n := 0
	var until := ends + 5.0
	print("Ashore film: %s is there at %.1f, from %.1f" % [key, ends, Coin.clock])
	while Coin.clock < until and n < 600:
		await m.get_tree().process_frame
		if DisplayServer.get_name() == "headless":
			n += 1
			continue
		await RenderingServer.frame_post_draw
		if Coin.clock > ends - secs + 5.0:
			m.get_viewport().get_texture().get_image().save_jpg("%s/f%04d.jpg" % [dir, n], 0.93)
			if n % 20 == 0:
				print("Ashore film: picture %d at %.2f" % [n, Coin.clock - ends])
			n += 1
	print("Ashore film: %d pictures" % n)
	m.get_tree().quit()
