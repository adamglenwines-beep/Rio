extends RefCounted
const QA := preload("res://tests/qa/qa.gd")
## T4 (26 Dec 2026): the sailing gozzo in the late save (it has four sea routes sailed by gozzi, and one gozzo hauled out on a beach): at sea,
## tied up, on the beach beside a rowing one; close by, low, from 40 m and from 120 m; by day and at night. Always the same places.
##   godot --path godot ... -- --play --plotdraw --askplots --qasave=late --qa=res://tests/qa/sail_gozzo.gd --out=<folder> [--only=sea,beach] [--oldsailgozzo]
##   --both: every picture with the new boat (new-...) and then the old one (old-...), in one run
##   --list: no pictures: the boats of a whole day, their colours at every moment, and what is wrong (no window needed)
##   --time: old and new taking turns in one run, ten of them in view (lines "T4 ...")
## Pictures: <place>-<how>.jpg

var m
var f
var both := false


func run(main) -> void:
	m = main
	f = m.field
	Play.ready()
	Play.cfg["autosave"] = false
	Growth.speed = "paused"
	both = QA.has("both")
	QA.prep(m, 13.0)
	for i in 8:
		await m.get_tree().process_frame
	f._moored_t = 1.0
	f._draw_moored(0.0)
	if QA.has("list"):
		await _list()
	elif QA.has("time"):
		await _time()
	else:
		await _pictures(QA.arg("out", "/tmp/sail_gozzo"))
	print("QA sail_gozzo: done")
	m.get_tree().quit()


func _clock(phase: float) -> void:
	Coin.clock = phase * float(Coin.cfg.rent.every_seconds)
	f._sail_boats()
	f._sail_route_boats()


func _switch(new: bool) -> void:
	StoneRun.set_on("sail_gozzo", new)
	m._stone_switched("sail_gozzo")
	f._moored_t = 1.0
	f._draw_moored(0.0)


func _hauled() -> Node3D:
	for c in f.moored_node.get_children():
		if not c.is_queued_for_deletion() and c.has_meta("ramp"):
			return c
	return null


## The three places: what stands there now is asked for anew each time, as the switch draws the boats again.
func _place(what: String) -> Node3D:
	return _hauled() if what == "beach" else f._route_boats.get(1)


func _pictures(out: String) -> void:
	var only := QA.arg("only").split(",", false)
	if only.is_empty() or "colours" in only:
		await _three(out)
	var beside: Node3D = null
	for part in [["sea", 13.0, 0.27], ["berth", 13.0, 0.0], ["beach", 13.0, 0.0], ["berth-night", 21.5, 0.0], ["sea-dusk", 18.4, 0.27]]:
		if not only.is_empty() and not part[0] in only:
			continue
		m._set_time(part[1])
		var what: String = (part[0] as String).get_slice("-", 0)
		for side in ["new", "old"] if both else [""]:
			if both:
				_switch(side == "new")
			_clock(part[2])
			var b := _place(what)
			if b == null:
				print("QA FAIL: no boat for ", part[0])
				continue
			if what == "beach" and beside == null:                   # a rowing one beside it, as in his picture
				var x := b.transform.basis.x.normalized() * 4.2
				var at := b.position + x
				beside = PropKit.add(f, "gozzo", at, rad_to_deg(b.rotation.y) + 6.0, "Beached", {"HullPaint": Color(0.24, 0.44, 0.3), "HullTrim": Color(0.92, 0.88, 0.78)})
				beside.transform = Transform3D(b.transform.basis.rotated(Vector3.UP, 0.1), Vector3(at.x, b.position.y + PlotField.height(at.x, at.z) - PlotField.height(b.position.x, b.position.z), at.z))
			var p := b.position
			var y := rad_to_deg(b.rotation.y)
			var mid := Vector3(p.x, p.y + 0.6, p.z)
			print("QA sail_gozzo: %s %s at %s, yaw %.0f" % [part[0], side, str(p), y])
			var views := {"close": [mid + Vector3(0, 0.3, 0), y + 125.0, -24.0, 8.5], "bow": [mid, y + (-35.0 if what == "berth" else 35.0), -30.0, 8.0], "low": [mid + Vector3(0, 1.2, 0), y + 95.0, -5.0, 14.0],
				"40m": [mid, y + 60.0, -30.0, 40.0], "120m": [mid, y + 60.0, -40.0, 120.0], "above": [mid, y + 100.0, -68.0, 9.0], "stern": [mid + Vector3(0, 0.2, 0) - b.basis.z.normalized() * 2.6, y + 150.0, -14.0, 4.6]}
			if what == "beach":
				views["beside"] = [mid + b.basis.x.normalized() * 2.1, y + 20.0, -26.0, 14.0]
			for v in (["close", "40m"] if part[0].contains("-") else views.keys()):
				var V: Array = views[v]
				QA.look(m, V[0], V[1], V[2], V[3])
				await QA.snap(m, "%s/%s%s-%s.jpg" % [out, side + "-" if side != "" else "", part[0], v])


## Three of them beside each other on the open water, in the colours of routes 1, 2 and 3: two under sail, one with the sail rolled up and a load of wine.
func _three(out: String) -> void:
	m._set_time(13.0)
	var put := []
	for k in 3:
		var at := Vector2(620.0 + k * 9.0, 190.0 - k * 2.5)
		var b := PropKit.add(f, "gozzo_vela", Vector3(at.x, 0.0, at.y), -54.0 + k * 5.0, "Afloat" if k == 1 else "Sailing", SailGozzo.colours("route", k + 1))
		if k == 1:
			for e in Cargo.pieces("gozzo_vela", {"wine": 8}):
				var pc := PropKit.add(b, e.prop, e.at, e.yaw, e.variant)
				pc.scale *= e.scale
		f.float_boat.call(b)                                      # (so that the sea keeps out of it)
		put.append(b)
	var mid := Vector3(629.0, 1.4, 187.5)
	for v in [["close", 40.0, -20.0, 21.0], ["40m", 60.0, -30.0, 40.0], ["120m", 60.0, -40.0, 120.0], ["load", 90.0, -48.0, 7.0]]:
		QA.look(m, mid if v[0] != "load" else Vector3(629.0, 0.3, 187.5), v[1], v[2], v[3])
		await QA.snap(m, "%s/colours-%s.jpg" % [out, v[0]])
	for b in put:
		b.free()


## Two days looked through at fast speed: does a boat keep its colours (tied up, under sail, at the other end), and are there several?
## Lines "T4 day ...": boat, colours seen, how it stood (sail up, rolled), and at how many places.
func _list() -> void:
	Growth.speed = "fast"
	var seen := {}
	var from: int = Records.today
	var frames := 0
	while Records.today < from + 2 and frames < 9000:
		await m.get_tree().process_frame
		frames += 1
		if frames % 300 == 0:
			print("T4 day: picture %d, day %d" % [frames, Records.today - from])
		if frames % 5 != 1:
			continue
		for b: Node3D in m.field.find_children("*", "Node3D", true, false):
			if not b.has_meta("sail_gozzo") or not b.is_visible_in_tree():
				continue
			var id = f._route_boats.find_key(b)                      # (not the node's name: Godot counts that up when the boat is made anew)
			var who := "route %s" % str(id) if id != null else str(b.name) if str(b.name).begins_with("Moored") else ""
			if who == "":
				continue
			var s: Dictionary = seen.get_or_add(who, {"colours": {}, "sail": {}, "places": {}, "load": {}})
			s.colours[str((b.get_node("Boat/Hull") as GeometryInstance3D).get_instance_shader_parameter("hull"))] = true
			s.sail["up" if (b.get_node("Boat/Rig") as GeometryInstance3D).get_instance_shader_parameter("sail").x > 0.5 else "rolled"] = true
			s.places["%d,%d" % [roundi(b.global_position.x / 20.0), roundi(b.global_position.z / 20.0)]] = true
			s.load[str(b.get_node("Cargo").get_child_count()) if b.has_node("Cargo") else "0"] = true
	for w in seen:
		print("T4 day %s: colours %s, sail %s, places %d, load %s" % [w, seen[w].colours.keys(), seen[w].sail.keys(), seen[w].places.size(), seen[w].load.keys()])


## Ten of them in view under sail, new and old in turns, from close by and from his usual height: lines "T4 time ..." (this machine's, only to compare).
func _time() -> void:
	var t := {}
	var sea := Vector2(620.0, 190.0)
	for turn in int(QA.arg("turns", "4")):
		for new in [true, false]:
			print("T4 turn %d, %s" % [turn, "new" if new else "old"])
			_switch(new)
			var put := []
			for k in 10:
				var at := sea + Vector2((k % 5) * 16 - 32, (k / 5) * 20 - 10)
				put.append(PropKit.add(m.field, "gozzo_vela", Vector3(at.x, 0.0, at.y), 30.0 + k * 11, "Sailing"))
				f.float_boat.call(put[-1])
			for v in [["near", 40.0], ["usual", 140.0]]:
				QA.look(m, Vector3(sea.x, 2.0, sea.y), 120.0, -36.0, v[1])
				for k in 5:
					await m.get_tree().process_frame
				var fr := []
				for k in int(QA.arg("frames", "9")):
					var t0 := Time.get_ticks_usec()
					await RenderingServer.frame_post_draw
					await m.get_tree().process_frame
					fr.append((Time.get_ticks_usec() - t0) / 1000.0)
				fr.sort()
				var key := "%s %s" % [v[0], "new" if new else "old"]
				(t.get_or_add(key, []) as Array).append(fr[fr.size() / 2])
				if turn == 0:
					print("T4 count %s: %d triangles, %d draw calls, pictures %.1f MB, meshes %.1f MB" % [key, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),
						RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED) / 1048576.0,
						RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_BUFFER_MEM_USED) / 1048576.0])
			for b in put:
				b.free()
	for k in t:
		var a: Array = t[k]
		print("T4 time %s: %s; mean %.1f ms" % [k, str(a.map(func(x): return snappedf(x, 0.1))), a.reduce(func(x, y): return x + y) / a.size()])
