extends "res://tests/qa/gozzo.gd"
## H2: a fisherman throws his round net, filmed in the game: one picture a frame, the clock moved on by 1/--fps second each (--fixed-fps of the same).
##   godot --path godot --fixed-fps 24 ... -- --play --qa=res://tests/qa/net.gd --out=/tmp/x --view=close [--from=0 --to=37 --fps=24] [--boat=3] [--night]
## --view: close and side (from two sides), 40m, 150m, child; or --cam=yaw,pitch,metres. --from, --to: seconds of the movement (scripts/net_throw.gd);
## before 0 he lays in his oars. --time: what it costs, on and off in turn. --count: triangles and draw calls. --all: every boat throws (for --time).
## --why: which part of it a far view pays for, and who works longer: the card's painting threads or the rest (the cloud's software card only).

const VIEWS := {"close": [62.0, -22.0, 5.2, 0.7, 7.8, 2.5], "side": [-50.0, -26.0, 5.4, 0.6, 7.0, 1.9], "bow": [18.0, -16.0, 8.5, 1.2], "man": [48.0, -14.0, 3.2, 0.5], "man2": [-35.0, -18.0, 3.2, 0.4], "crate": [110.0, -42.0, 4.0, 0.4],
	"child": [35.0, -18.0, 4.2, 0.0], "40m": [120.0, -35.0, 40.0, 2.0], "trip": [62.0, -24.0, 11.0, 1.5], "150m": [120.0, -40.0, 150.0, 2.0],
	"pair": [0.0, -40.0, 150.0, 0.0], "pair_near": [0.0, -30.0, 62.0, 0.0]}   # --real: the two nearest boats that fish at the same time, from between them


func run(main) -> void:
	m = main
	f = m.field
	if not NetThrow.on():                                      # (the net is off when the game starts: --net)
		StoneRun.set_on("net", true)
		m._stone_switched("net")
	Play.ready()
	Play.cfg["autosave"] = false
	Growth.speed = "paused"
	QA.prep(m, 13.0)
	if QA.arg("qasave") == "":
		_harbour(int(QA.arg("fleet", "10")))
	for i in 4:
		await m.get_tree().process_frame
	if QA.has("find"):                                         # (headless) which boats lie near each other, and when
		_clock(_when("fish"))
		_pair()
	elif QA.has("why"):
		await _why()
	elif QA.has("time"):
		await _cost()
	else:
		# --list=<file>: several films in one run, a line of arguments each (or a file beside --out, of the same name with .list). --fixed-fps is then --rate.
		var out := QA.arg("out", "/tmp/net")
		var list := QA.arg("list", out + ".list")
		if FileAccess.file_exists(list):
			for l in FileAccess.get_file_as_string(list).split("\n", false):
				_line = {}
				for a in l.split(" ", false):
					var q := a.trim_prefix("--").split("=")
					_line[q[0]] = q[1] if q.size() > 1 else ""
				Coin.clock = 0.0
				for b: Node3D in _boats():                       # everybody home and seated first
					var g: GozzoNew = b.get_meta("crew")
					g.rowing.ashore()
					if g.net != null:
						g.net.ashore()
				await _film(out + "/" + str(_line.name))
		else:
			await _film(out)
	print("QA net: done")
	m.get_tree().quit()


var _lit: Node3D = null


## The day's clock stands at the boat's own fishing hours in a night film, and the field puts the lamp out again. (A named function: one without a name,
## kept by the drawing engine, stops the game as it closes: claude/engine-facts.md.)
func _lamp_on() -> void:
	for nm in ["LamparaGlow", "LamparaLight", "LamparaHalo"]:
		if is_instance_valid(_lit) and _lit.has_node(nm):
			_lit.get_node(nm).visible = true


var _line := {}                         # the arguments of the film being made, if there are several


func _arg(k: String, d := "") -> String:
	return str(_line.get(k, d)) if not _line.is_empty() else QA.arg(k, d)


func _has(k: String) -> bool:
	return _line.has(k) if not _line.is_empty() else QA.has(k)


func _boat_for() -> Node3D:
	if _arg("boat") != "":
		return _boats()[int(_arg("boat"))]
	var best: Node3D = null                                   # the one with the most open water round it
	var most := -INF
	for b: Node3D in _boats():
		if b.has_meta("night") or not bool(b.get_meta("sails")):
			continue
		var d := 40.0
		for o: Node3D in _boats():
			if o != b:
				d = minf(d, o.position.distance_to(b.position))
		for k in 48:
			var q := Vector2(b.position.x, b.position.z) + Vector2.from_angle(TAU * k / 16.0) * (6.0 + 8.0 * (k / 16))
			d -= 3.0 if PlotField.height(q.x, q.y) > -1.5 or SeaRocks.covers(q, 0.5) else 0.0
		if d > most:
			most = d
			best = b
	return best


## The two boats whose fishing places are nearest to each other, of those that are there together for the length of a throw at least; and the places.
func _pair() -> Array:
	var best := []
	var least := INF
	var bs := _boats().filter(func(x): return not x.has_meta("night") and bool(x.get_meta("sails")) and not (x.get_meta("trip", {}) as Dictionary).is_empty())
	for i in bs.size():
		for j in range(i + 1, bs.size()):
			var A: Dictionary = bs[i].get_meta("trip")
			var B: Dictionary = bs[j].get_meta("trip")
			var both: float = minf(A.start, B.start) - maxf(A.there, B.there)
			var d := (A.spot as Vector2).distance_to(B.spot)
			print("QA net: %s and %s: %.0f m apart, %.0f s together" % [bs[i].name, bs[j].name, d, both])
			if both > 38.0 and d < least and d > 18.0:
				least = d
				var first: bool = A.there <= B.there
				best = [bs[i] if first else bs[j], bs[j] if first else bs[i], A.spot, B.spot]
	print("QA net: the pair %s, %.0f m apart" % [str(best.slice(0, 2)), least])
	return best


func _film(out: String) -> void:
	DirAccess.make_dir_recursive_absolute(out)
	var fps := float(_arg("fps", "24"))
	var from := float(_arg("from", "0"))
	var to := float(_arg("to", "35"))
	var night := _has("night")
	_clock(_when("fish"))
	var b := _boat_for()
	var two := _pair() if _arg("view").begins_with("pair") else []
	if not two.is_empty():
		b = two[0]
	if night:
		b.set_meta("night", true)
		f._rig_lampara(b)
		m._set_time(21.5)
		_lit = b
		if not RenderingServer.frame_pre_draw.is_connected(_lamp_on):
			RenderingServer.frame_pre_draw.connect(_lamp_on)
	var g: GozzoNew = b.get_meta("crew")
	var F := LiveFish.fishing_hours()
	print("QA net: %s; a boat fishes for %.0f s of real time at the slow speed; the day %s" % [b.name, (_phase(float(F.to)) - _phase(float(F.from))) * float(Coin.cfg.rent.every_seconds), str(F)])
	# the movement is played as the rules would: he sits, his oars are laid in, then the clock of the throw runs. The day's clock creeps on with it.
	var real_ := _has("real")                               # --real: nothing is set, the game's own rules play the outing: --from and --to are seconds from when the boat comes to its ground
	g.net.throw.first = 0.0 if real_ else INF                  # (else he would get up by himself in the seconds before 0)
	var lead := maxf(0.0, -from)
	var t := from
	var every := float(Coin.cfg.rent.every_seconds)
	Coin.clock = _phase(float(F.from) + 0.02) * every
	var D: Dictionary = b.get_meta("trip", {})
	if FishingDay.on() and not D.is_empty():                  # the hours of this very boat
		Coin.clock = float(D.there) + 0.5
	var views := {}                                           # several at once: each moment is drawn once for each (--fixed-fps that many times --fps)
	for name in _arg("view", "close").split(","):
		views[name] = VIEWS.get(name)
	if _arg("cam") != "":
		var c := _arg("cam").split(",")
		views = {"cam": [float(c[0]), float(c[1]), float(c[2]), float(c[3]) if c.size() > 3 else 1.0]}
	for name in views:
		DirAccess.make_dir_recursive_absolute(out + "/" + name)
	var n := 0
	var began := Time.get_ticks_msec()
	# a run that was stopped goes on where it was: what is there already is played through without being drawn
	var skip := maxi(DirAccess.get_files_at(out + "/" + str(views.keys()[-1])).size() - 1, 0)
	skip += roundi((float(_arg("draw", str(from))) - from) * fps)     # --draw=<seconds>: played from --from, drawn from here
	var pad := maxi(roundi(float(_arg("rate", "0")) / fps) - views.size(), 0)   # frames that go by undrawn, so that the clock of the whole run fits this film
	var step := 1.0 / fps / (views.size() + pad)
	Sea._clock = 200.0
	if real_:
		Coin.clock = float(D.there) + from - 4.0
		for k in 40:                                            # he is rowing already when the film begins
			f._sail_boats()
			await m.get_tree().process_frame
			Coin.clock += 0.1
		print("QA net: it fishes from %.1f to %.1f s of the day" % [D.there, D.start])
	var drawn := Engine.get_frames_drawn()
	RenderingServer.render_loop_enabled = skip == 0
	if skip == 0:
		RenderingServer.force_draw(false, 200.0 - drawn * step)     # the water's small waves, at the same moment every time
	g.rowing.out = 1.0 if lead > 0.0 else 0.0
	var eye_yaw := NAN
	while t < to:
		var go := func(i: int) -> void:                          # --real: the game's clock goes on a little with every frame, drawn or not
			if real_:
				Coin.clock = float(D.there) + t + i * step
				f._sail_boats()
		if not real_:
			Coin.clock += 0.0001
			f._sail_boats()
		else:
			go.call(0)
		if real_:
			pass
		elif t >= 0.0:                                          # this second of it, whatever the day's clock says
			var was: float = g.net.throw.t
			g.net.throw.thrown = int(_arg("thrown", "0")) + (1 if t >= float(g.net.throw.times.lay) else 0)
			var end := float(g.net.throw.times.end)
			g.net.throw.t = t if t < end else -1.0
			g.rowing.out = clampf((t - end) / float(NetThrow.cfg.trip.oars_seconds), 0.0, 1.0)     # and after it he puts the oars out again
			if was >= 0.0 and t > was and t - was < 0.5:
				g.net._splash(was, t)
				NetShow._clock += (1.0 / fps) if NetShow._ticked != Engine.get_process_frames() else 0.0
			g.net._draw()
			g._show()
		elif lead > 0.0:
			g.rowing.out = clampf(-t / float(NetThrow.cfg.trip.oars_seconds), 0.0, 1.0)
			g._show()
		var yaw := rad_to_deg(b.transform.basis.get_euler().y)
		if real_:                                              # the eye goes round after the boat, slowly
			eye_yaw = yaw if is_nan(eye_yaw) else rad_to_deg(lerp_angle(deg_to_rad(eye_yaw), deg_to_rad(yaw), 0.4 / fps))
			yaw = eye_yaw
		if QA.has("say") and n % 6 == 0:
			var say := []
			for o: Node3D in _boats():
				var th: NetThrow = (o.get_meta("crew") as GozzoNew).net.throw
				say.append("%s %.1f/%d" % [str(o.name).trim_prefix("gozzo"), th.t, th.thrown])
			print("QA say %.1f: %s" % [t, ", ".join(say)])
		if n < skip:
			for k in views.size() + pad:
				if k > 0:
					go.call(k)
				await m.get_tree().process_frame
			if n % 48 == 0:
				print("QA net: played over, not drawn: %.0f s after %.0f s" % [t, (Time.get_ticks_msec() - began) / 1000.0])   # (hardly quicker than drawing)
			n += 1
			t += 1.0 / fps
			if n == skip:
				RenderingServer.render_loop_enabled = true
				RenderingServer.force_draw(false, 200.0 + n / fps + 6.0 * step - drawn * step)
				print("QA net: goes on at picture %d, after %.0f s" % [n, (Time.get_ticks_msec() - began) / 1000.0])
			continue
		for name in views:
			if name != views.keys()[0]:
				go.call(views.keys().find(name))
			var v: Array = views[name]
			var far := smoothstep(9.8, 11.5, t) * (1.0 - smoothstep(16.0, 19.0, t)) if v.size() > 4 else 0.0   # it draws back while the net flies
			if not two.is_empty():                              # the eye stands still, over the middle between the two
				var e: Vector2 = (two[2] + two[3]) / 2.0
				var along: Vector2 = two[3] - two[2]
				QA.look(m, Vector3(e.x, 0.8, e.y), rad_to_deg(atan2(along.x, along.y)) + 90.0, float(v[1]), float(v[2]), 45.0)
			var p := b.transform * Vector3(lerpf(float(v[3]), float(v[5]), far) if v.size() > 4 else float(v[3]), 0.7, 0.2)
			if two.is_empty():
				QA.look(m, Vector3(p.x, 0.8 + 0.85 * (m.valley_sea.height_at(Vector2(b.position.x, b.position.z)) - m.valley_sea.rest_y), p.z), yaw + float(v[0]), float(v[1]), lerpf(float(v[2]), float(v[4]), far) if v.size() > 4 else float(v[2]), 45.0)
			await RenderingServer.frame_post_draw
			if n == skip and name == views.keys()[0]:          # the first pictures are for the shaders to be made ready
				for k in 6 if n == 0 else 1:
					await RenderingServer.frame_post_draw
			if _has("count"):
				print("QA net %s at %.2f: %s" % [name, t, _count()])
			m.get_viewport().get_texture().get_image().save_jpg("%s/%s/%05d.jpg" % [out, name, n], 0.93)
			await m.get_tree().process_frame
		if pad > 0:
			RenderingServer.render_loop_enabled = false
			for k in pad:
				go.call(views.size() + k)
				await m.get_tree().process_frame
			RenderingServer.render_loop_enabled = true
		if n % 24 == 0:
			print("QA net: %.2f s of it after %.0f s" % [t, (Time.get_ticks_msec() - began) / 1000.0])
		n += 1
		t += 1.0 / fps


## --real --view=trip --from=-6 --to=85: an outing as the game itself plays it: he rows in, throws as often as there is time for, and rows home.
## On and off in turn: the whole frame, and the script's own part of it, all day boats at their fishing places and (with --all) all of them throwing.
func _cost() -> void:
	var t := {}
	for turn in int(QA.arg("turns", "4")):
		for new in ([false, true] if turn % 2 == 0 else [true, false]):   # (without it first: the net's files are read at its first turn, for the memory it takes)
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
			for v in [["near", 14.0], ["40 m", 40.0], ["usual", 150.0]] if DisplayServer.get_name() != "headless" else []:   # (with no window: only the script's part)
				QA.look(m, Vector3(b.position.x, 0.0, b.position.z), 120.0, -38.0, v[1])
				for k in 4:
					await m.get_tree().process_frame
				var fr := []
				var w := _work()
				for k in int(QA.arg("frames", "9")):
					Coin.clock += 0.02
					var t0 := Time.get_ticks_usec()
					await RenderingServer.frame_post_draw
					await m.get_tree().process_frame
					fr.append((Time.get_ticks_usec() - t0) / 1000.0)
				w = (_work() - w) * 1000.0 / fr.size()
				fr.sort()
				var key := "%s %s" % [v[0], "net" if new else "no net"]
				(t.get_or_add(key, []) as Array).append(fr[fr.size() / 2])
				(t.get_or_add("painting threads, " + key, []) as Array).append(w.x)
				var eye: Vector3 = m.get_viewport().get_camera_3d().global_position
				var busy := []                                 # each boat: the moment of its throw, how far from the eye, D: its drops are drawn
				for x in bs:
					var g: GozzoNew = x.get_meta("crew")
					if g.net != null and g.rowing.aboard:
						var far: float = eye.distance_to(g.net.drops.global_position)
						busy.append("%.1f at %.0f m%s" % [g.net.throw.t, far, " D" if g.net.drops.is_visible_in_tree() and far < g.net.drops.visibility_range_end else ""])
				print("QA frame %d, %s: %.0f ms, the painting threads %.0f, the others %.0f; %d rings; %s; %s" % [turn, key, fr[fr.size() / 2], w.x, w.y, int((m.valley_sea.mat as ShaderMaterial).get_meta("rings", 0)), _count(), ", ".join(busy)])
				if turn == 0:
					print("QA count %s: %s; %d boats out, %d throwing; memory %.0f MB, of the graphics card %.0f MB (%.0f MB textures)" % [key, _count(), bs.filter(func(x): return x.get_meta("crew").rowing.aboard).size(), bs.filter(func(x): return x.get_meta("crew").behind_or_busy()).size(),
						Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0, Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0, Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0])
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


## Seconds of work so far of the software card's painting threads, and of all the other threads of the game (claude/engine-facts.md, 25 Dec 2026).
func _work() -> Vector2:
	var out := []
	OS.execute("bash", ["-c", "cat /proc/%d/task/*/stat" % OS.get_process_id()], out)
	var w := Vector2.ZERO
	for l: String in str(out[0]).split("\n", false):
		var n := l.rfind(")")
		var a := l.substr(n + 2).split(" ")
		w[0 if l.contains("(llvmpipe-") else 1] += (int(a[11]) + int(a[12])) / 100.0
	return w


## --why: the usual height, everything standing still at one moment of the throw in every boat, and one part after another taken away or put back.
func _why() -> void:
	var cases := {"net off": [], "standing": [2.0], "in the air": [10.8], "landed": [11.9], "landed, the drops from afar too": [11.9, "far drops"], "landed, no rings": [11.9, "rings"],
		"landed, no picture under water": [11.9, "under"], "hauling": [24.0], "hauling, the drops from afar too": [24.0, "far drops"]}
	var got := {}
	for turn in int(QA.arg("turns", "4")):
		var names := cases.keys()
		if turn % 2 == 1:
			names.reverse()
		for key: String in names:
			var c: Array = cases[key]
			StoneRun.set_on("net", not c.is_empty())
			m._stone_switched("net")
			_draw_fleet()
			_clock(_when("fish"))
			var shows: Array[NetShow] = []
			for b in _boats():
				var g: GozzoNew = b.get_meta("crew")
				if g.net != null and g.rowing.aboard:
					g.rowing.out = 0.0
					g.net.throw.t = float(c[0]) - 0.6
					g.net.throw.rate = 1.0
					shows.append(g.net)
			var at := _boat_for().position
			QA.look(m, Vector3(at.x, 0.0, at.z), 120.0, -38.0, 150.0)
			for k in 12:                                       # up to that moment, so that what falls into the water by then has fallen
				Coin.clock += 0.05
				await m.get_tree().process_frame
			for s in shows:
				s.drops.visibility_range_end = 260.0 if c.has("far drops") else float(NetThrow.cfg.look.drops)
				if c.has("under"):
					s.net.material_override = NetShow._net_dry
			if c.has("rings"):
				NetShow._rings.clear()
			for k in 3:
				await m.get_tree().process_frame
			var fr := []
			var w := _work()
			for k in int(QA.arg("frames", "8")):
				var t0 := Time.get_ticks_usec()
				await RenderingServer.frame_post_draw
				await m.get_tree().process_frame
				fr.append((Time.get_ticks_usec() - t0) / 1000.0)
			w = (_work() - w) * 1000.0 / fr.size()
			fr.sort()
			(got.get_or_add(key, []) as Array).append([fr[fr.size() / 2], w.x, w.y])
			print("QA why %d, %s: %.0f ms a frame; the painting threads %.0f, the others %.0f; %d rings; %d boats at %.1f; %s" % [turn, key, fr[fr.size() / 2], w.x, w.y, int((m.valley_sea.mat as ShaderMaterial).get_meta("rings", 0)),
				shows.size(), shows[0].throw.t if not shows.is_empty() else -1.0, _count()])
	for key in got:
		var a: Array = got[key]
		var sum := Vector3.ZERO
		for x in a:
			sum += Vector3(x[0], x[1], x[2]) / a.size()
		print("QA why mean, %s: %.0f ms a frame; the painting threads %.0f, the others %.0f" % [key, sum.x, sum.y, sum.z])
