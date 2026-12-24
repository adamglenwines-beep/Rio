extends "res://tests/qa/gozzo.gd"
## H2: a fisherman throws his round net, filmed in the game: one picture a frame, the clock moved on by 1/--fps second each (--fixed-fps of the same).
##   godot --path godot --fixed-fps 24 ... -- --play --qa=res://tests/qa/net.gd --out=/tmp/x --view=close [--from=0 --to=37 --fps=24] [--boat=3] [--night]
## --view: close and side (from two sides), 40m, 150m, child; or --cam=yaw,pitch,metres. --from, --to: seconds of the movement (scripts/net_throw.gd);
## before 0 he lays in his oars. --time: what it costs, on and off in turn. --count: triangles and draw calls. --all: every boat throws (for --time).

const VIEWS := {"close": [62.0, -20.0, 10.5, 2.0], "side": [-58.0, -24.0, 9.0, 1.2], "bow": [18.0, -16.0, 8.5, 1.2], "man": [70.0, -14.0, 5.2, 0.3], "man2": [-40.0, -16.0, 5.2, 0.3], "crate": [110.0, -42.0, 4.0, 0.4],
	"child": [35.0, -18.0, 4.2, 0.0], "40m": [120.0, -35.0, 40.0, 2.0], "150m": [120.0, -40.0, 150.0, 2.0]}


func run(main) -> void:
	m = main
	f = m.field
	Play.ready()
	Play.cfg["autosave"] = false
	Growth.speed = "paused"
	QA.prep(m, 13.0)
	if QA.arg("qasave") == "":
		_harbour(int(QA.arg("fleet", "10")))
	for i in 4:
		await m.get_tree().process_frame
	if QA.has("time"):
		await _cost()
	else:
		await _film(QA.arg("out", "/tmp/net"))
	print("QA net: done")
	m.get_tree().quit()


func _boat_for() -> Node3D:
	if QA.arg("boat") != "":
		return _boats()[int(QA.arg("boat"))]
	return _choose("row", func(b): return not b.has_meta("night") and bool(b.get_meta("sails")))


func _film(out: String) -> void:
	DirAccess.make_dir_recursive_absolute(out)
	var fps := float(QA.arg("fps", "24"))
	var from := float(QA.arg("from", "0"))
	var to := float(QA.arg("to", "35"))
	var night := QA.has("night")
	_clock(_when("fish"))
	var b := _boat_for()
	if night:
		b.set_meta("night", true)
		f._rig_lampara(b)
		m._set_time(21.5)
	var g: GozzoNew = b.get_meta("crew")
	var F := LiveFish.fishing_hours()
	print("QA net: %s; a boat fishes for %.0f s of real time at the slow speed; the day %s" % [b.name, (_phase(float(F.to)) - _phase(float(F.from))) * float(Coin.cfg.rent.every_seconds), str(F)])
	# the movement is played as the rules would: he sits, his oars are laid in, then the clock of the throw runs. The day's clock creeps on with it.
	g.net.throw.first = 0.0
	var lead := maxf(0.0, -from)
	var t := from
	var every := float(Coin.cfg.rent.every_seconds)
	Coin.clock = _phase(float(F.from) + 0.02) * every
	var v: Array = VIEWS[QA.arg("view", "close")]
	if QA.arg("cam") != "":
		var c := QA.arg("cam").split(",")
		v = [float(c[0]), float(c[1]), float(c[2]), float(c[3]) if c.size() > 3 else 1.0]
	var n := 0
	g.rowing.out = 1.0 if lead > 0.0 else 0.0
	var again := false
	while t < to:
		Coin.clock += 0.0001
		f._sail_boats()
		if t >= 0.0:                                          # this second of it, whatever the day's clock says
			var was: float = g.net.throw.t
			g.net.throw.t = minf(t, float(g.net.throw.times.end) - 0.001)
			g.rowing.out = 0.0
			if was >= 0.0 and t > was and t - was < 0.5:
				g.net._splash(was, t)
				NetShow._clock += (1.0 / fps) if NetShow._ticked != Engine.get_process_frames() else 0.0
			g.net._draw()
			g._show()
		elif lead > 0.0:
			g.rowing.lay = true
			g.rowing.go("fishing", 0.0, 50.0, 1.0 / fps)
			g._show()
		var yaw := rad_to_deg(b.transform.basis.get_euler().y)
		var p := b.transform * Vector3(float(v[3]), 0.7, 0.2)
		QA.look(m, Vector3(p.x, 0.7, p.z), yaw + float(v[0]), float(v[1]), float(v[2]), 45.0)
		await RenderingServer.frame_post_draw
		if n == 0:                                            # the first pictures are for the shaders to be made ready
			for k in 6:
				await RenderingServer.frame_post_draw
		if QA.has("count"):
			print("QA net at %.2f: %s" % [t, _count()])
		var img: Image = m.get_viewport().get_texture().get_image()
		img.save_jpg("%s/%05d.jpg" % [out, n], 0.93)
		n += 1
		t += 1.0 / fps
		await m.get_tree().process_frame


## On and off in turn: the whole frame, and the script's own part of it, all day boats at their fishing places and (with --all) all of them throwing.
func _cost() -> void:
	var t := {}
	for turn in int(QA.arg("turns", "4")):
		for new in [true, false]:
			StoneRun.set_on("net", new)
			m._stone_switched("net")
			_draw_fleet()
			_clock(_when("fish"))
			var bs := _boats()
			var k0 := 0
			for b in bs:
				var g: GozzoNew = b.get_meta("crew")
				if g.net != null and g.rowing.aboard:
					g.rowing.out = 0.0
					g.net.throw.t = 12.3 if k0 == 0 else fposmod(k0 * 7.3, 30.0)
					g.net.throw.rate = 1.0
					k0 += 1
			var b := _boat_for()
			for v in [["near", 14.0], ["40 m", 40.0], ["usual", 150.0]]:
				QA.look(m, Vector3(b.position.x, 0.0, b.position.z), 120.0, -38.0, v[1])
				for k in 4:
					await m.get_tree().process_frame
				var fr := []
				for k in int(QA.arg("frames", "9")):
					Coin.clock += 0.02
					var t0 := Time.get_ticks_usec()
					await RenderingServer.frame_post_draw
					await m.get_tree().process_frame
					fr.append((Time.get_ticks_usec() - t0) / 1000.0)
				fr.sort()
				var key := "%s %s" % [v[0], "net" if new else "no net"]
				(t.get_or_add(key, []) as Array).append(fr[fr.size() / 2])
				if turn == 0:
					print("QA count %s: %s" % [key, _count()])
			var sea: Sea = m.valley_sea
			var t1 := Time.get_ticks_usec()
			for k in 300:
				Coin.clock += 0.0005
				f._sail_boats()
			(t.get_or_add("script, boats moved, %s" % ("net" if new else "no net"), []) as Array).append((Time.get_ticks_usec() - t1) / 300.0)
			t1 = Time.get_ticks_usec()
			for k in 300:
				sea.after.call()
			(t.get_or_add("script, on the water, %s" % ("net" if new else "no net"), []) as Array).append((Time.get_ticks_usec() - t1) / 300.0)
	for k in t:
		var a: Array = t[k]
		print("QA time %s: %s; mean %.2f %s" % [k, str(a.map(func(x): return snappedf(x, 0.1))), (a.duplicate() as Array).reduce(func(x, y): return x + y) / a.size(), "us a frame" if k.begins_with("script") else "ms"])
