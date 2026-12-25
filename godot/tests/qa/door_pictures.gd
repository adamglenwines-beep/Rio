extends "res://tests/qa/doors.gd"
## X1, X2: pictures of the ways up to house doors, old and new from the very same places in one run.
##   xvfb-run -a -s "-screen 0 1600x900x24" godot --path godot --rendering-method forward_plus --rendering-driver vulkan --resolution 1600x900 \
##     -- --play --plotdraw --askplots --nostages --qa=res://tests/qa/door_pictures.gd --out=/tmp/steps --street=3
## Flags: --street=N (the made-up layout of doors.gd with this number; --seed=) or --qasave=<slot>
##   --lifts=x,z,m;x,z,m (the house whose front is nearest to x,z stands m metres higher; few houses are that high by themselves)
##   --views=name,x,y,z,yaw,pitch,dist,hour,ways;...   ways = on, old, or on+old (y = metres over the lane)  --list (only the doors)
##   --rounds=N  no pictures: N rounds of old and new taking turns: the steps' own part of a redraw, a whole redraw, and what they add to a frame
##   --walk=name,x,z,yaw,pitch,dist  four pictures of somebody who goes in at the door nearest to x,z


func run(main) -> void:
	m = main
	f = m.field
	DoorStepsView.keep = true
	m.get_viewport().disable_3d = true
	Growth.speed = "slow"
	Play.ready()
	Play.cfg["autosave"] = false
	for i in 10:
		await m.get_tree().process_frame
	if QA.arg("street") != "":
		var n := int(QA.arg("street"))
		f.new_game()
		f.finish_steps()
		var lay := _layout(KINDS[n % KINDS.size()], RandomNumberGenerator.new(), n)
		_stand_all(lay)
		where_now = "street"
	f.finish_steps()
	var by := {}
	for l in QA.arg("lifts").split(";", false):
		var v := l.split(",")
		var best := {}
		for h in f.plots.houses:
			if str(h.kind) != "annex" and (best.is_empty() or (h.m as Vector2).distance_to(Vector2(float(v[0]), float(v[1]))) < (best.m as Vector2).distance_to(Vector2(float(v[0]), float(v[1])))):
				best = h
		by[best.key] = float(v[2])
	if not by.is_empty():
		lift_all(f, 0, by)
	else:
		f._draw_steps()
	_note(where_now if where_now != "" else "save")
	_say(all)
	for e in f.door_steps.list:
		print("  way up at %.1f,%.2f,%.1f yaw %.0f drop %.2f %s sgn %.0f" % [e[0].at.x, e[0].fy, e[0].at.y, rad_to_deg(atan2(e[0].out.x, e[0].out.y)), e[0].drop, e[1].kind, float(e[1].get("sgn", 0))])
	if QA.arg("rounds") != "":
		await _time(int(QA.arg("rounds")))
		m.get_tree().quit()
		return
	if QA.has("list"):                                         # every door: which way it looks, how high it is, how far it is to the next house in front of it, and how the lane falls
		for d in all:
			var o: Vector2 = d.out
			var free := 40.0
			for h in f.plots.houses:
				for k in (h.poly as Array).size():
					var x = Geometry2D.segment_intersects_segment(d.at + o * 1.0, d.at + o * 40.0, h.poly[k], h.poly[(k + 1) % h.poly.size()])
					if x != null:
						free = minf(free, (d.at as Vector2).distance_to(x))
			var g: float = f._pave_y(d.at + o * 1.2 + o.orthogonal() * 3.0) - f._pave_y(d.at + o * 1.2 - o.orthogonal() * 3.0)
			print("  front %.1f,%.1f yaw %.0f drop %.2f free %.0f slope %.2f %s, with stairs it would be %s, %s" % [d.at.x, d.at.y, rad_to_deg(atan2(d.out.x, d.out.y)), float(d.drop), free, absf(g) / 6.0, d.face, DoorSteps.kind_of(int(d.seed), 1.2), str(f.look_stone(d.h))])
		m.get_tree().quit()
		return
	for i in 60:
		await m.get_tree().process_frame
	QA.prep(m, 13.0)
	Engine.time_scale = 0.0
	var out := QA.arg("out", "user://doors")
	DirAccess.make_dir_recursive_absolute(out)
	m.get_viewport().disable_3d = false
	var hour := -1.0
	for a in QA.arg("views").split(";", false):
		var s := a.split(",")
		if float(s[7]) != hour:
			hour = float(s[7])
			QA.prep(m, hour)
		for w in s[8].split("+"):
			var on: bool = w == "on"
			if StoneRun.on("stairs") != on:
				StoneRun.set_on("stairs", on)
				StoneRun.set_on("lowstep", on)
				f._draw_steps()
			QA.look(m, Vector3(float(s[1]), f._pave_y(Vector2(float(s[1]), float(s[3]))) + float(s[2]), float(s[3])), float(s[4]), float(s[5]), float(s[6]))
			var t0 := Time.get_ticks_msec()
			await QA.snap(m, "%s/%s-%s.jpg" % [out, s[0], w], 14 if RenderingServer.get_current_rendering_method() == "forward_plus" else 2)
			print("picture %s-%s, %.0f s" % [s[0], w, (Time.get_ticks_msec() - t0) / 1000.0])
	StoneRun.set_on("stairs", true)
	StoneRun.set_on("lowstep", true)
	f._draw_steps()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--walk="):
			await _walk(a.trim_prefix("--walk=").split(","), out)
	m.get_tree().quit()


## Somebody goes home: from the lane, up the steps, to the door. The four moments are of one trip, as the game walks it.
func _walk(s: PackedStringArray, out: String) -> void:
	var to := Vector2(float(s[1]), float(s[2]))
	var e: Array = f.door_steps.list[0]
	for q in f.door_steps.list:
		if (q[0].at as Vector2).distance_to(to) < (e[0].at as Vector2).distance_to(to):
			e = q
	var D: Dictionary = e[0]
	var home: Vector2 = D.h.m
	var lane: Dictionary = f.plots.lines[int(D.h.path)]
	var k := 0
	for i in (lane.pts as PackedVector2Array).size():
		if lane.pts[i].distance_to(home) < lane.pts[k].distance_to(home):
			k = i
	var step := 1 if k + 30 < lane.pts.size() else -1
	var path := PackedVector2Array([home])
	for i in 28:
		var j := clampi(k + i * step, 0, lane.pts.size() - 1)
		if path[-1].distance_to(lane.pts[j]) > 0.05:
			path.append(lane.pts[j])
	var t := Movers._trip("people", Movers._fine(path), 9.0, 0.5)
	var b := DoorSteps.bend(t.path, t.cum, f.door_steps.ways)
	t.path = b.path
	t.cum = b.cum
	t.merge(f.walk_heights(t.path, t.cum), true)
	var walls := {}
	for poly in f.door_steps.outlines() + f.plots.houses.map(func(h): return PackedVector2Array(h.poly)):
		for x in range(-1, 2):
			for z in range(-1, 2):
				var c := Vector2i(floori(poly[0].x / 8.0) + x, floori(poly[0].y / 8.0) + z)
				if not walls.has(c):
					walls[c] = []
				walls[c].append(poly)
	t.merge({"room": f.movers._room(t.path, 0.32, walls), "look": Color(0.3, 0.6, 0.4, 0.0), "who": "woman", "tall": 1.0, "aside": 0.4, "step": 0.0, "why": "water"}, true)
	f.movers.on = true
	f.movers.trips = [t]
	f.movers.dirty = false
	QA.prep(m, float(s[7]) if s.size() > 7 else 11.0)
	QA.look(m, Vector3(D.at.x, float(D.fy) + float(s[6]) if s.size() > 6 else float(D.fy) + 0.5, D.at.y), float(s[3]), float(s[4]), float(s[5]))
	var rise := []                                               # how far from the door she is in each picture
	var foot := DoorSteps.way(D, e[1])[-1].distance_to(D.at)
	for far: float in [foot + 1.3, foot - 0.25, foot * 0.45, 0.12]:
		var now := float(t.end)
		while now > float(t.start) and (Movers.where(t, now).at as Vector2).distance_to(D.at) < far if bool(Movers.where(t, now).seen) else now > float(t.start):
			now -= 0.05
		Coin.clock = now
		rise.append(snappedf(float(Movers.where(t, now).y), 0.01))
		for i in 2:
			await m.get_tree().process_frame
		await QA.snap(m, "%s/%s-%d.jpg" % [out, s[0], rise.size()])
	print("walk %s: she stands at %s m; the door's floor is at %.2f, the lane at %.2f" % [s[0], str(rise), D.fy, float(D.fy) - float(D.drop)])


func _set_way(on: bool) -> void:
	StoneRun.set_on("stairs", on)
	StoneRun.set_on("lowstep", on)


func _mid(list: Array) -> float:
	var l := list.duplicate()
	l.sort()
	return l[l.size() / 2]


func _time(rounds: int) -> void:
	DoorStepsView.keep = false
	QA.prep(m, 13.0)
	var c := Vector2.ZERO
	for e in f.door_steps.list:
		c += e[0].at / float(f.door_steps.list.size())
	var steps := {true: [], false: []}
	var whole := {true: [], false: []}
	for r in rounds:
		for on: bool in [r % 2 == 0, r % 2 == 1]:
			_set_way(on)
			f._draw_steps()
			for k in 12:
				await m.get_tree().process_frame
				var t := Time.get_ticks_usec()
				f._draw_steps()
				steps[on].append((Time.get_ticks_usec() - t) / 1000.0)
			for k in 2:
				await m.get_tree().process_frame
				var t := Time.get_ticks_usec()
				f.refresh()
				f.finish_steps()
				whole[on].append((Time.get_ticks_usec() - t) / 1000.0)
	print("time: the steps' part of a redraw, middle of %d: old %.2f ms (%.2f to %.2f), new %.2f ms (%.2f to %.2f)" % [steps[true].size(), _mid(steps[false]), steps[false].min(), steps[false].max(), _mid(steps[true]), steps[true].min(), steps[true].max()])
	print("time: a whole redraw, middle of %d: old %.1f ms (%.1f to %.1f), new %.1f ms (%.1f to %.1f)" % [whole[true].size(), _mid(whole[false]), whole[false].min(), whole[false].max(), _mid(whole[true]), whole[true].min(), whole[true].max()])
	m.get_viewport().disable_3d = false
	m.get_viewport().scaling_3d_scale = 0.25
	for dist: float in [40.0, 120.0]:
		QA.look(m, Vector3(c.x, f._pave_y(c), c.y), 60.0, -45.0, dist)
		for on: bool in [false, true]:
			_set_way(on)
			f._draw_steps()
			var got := []
			for seen: bool in [true, false]:
				f.step_kit.visible = seen
				for i in 6:
					await m.get_tree().process_frame
				await RenderingServer.frame_post_draw
				var vp: RID = m.get_viewport().get_viewport_rid()
				var n := [0, 0]
				for kind in [RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW]:
					n[0] += RenderingServer.viewport_get_render_info(vp, kind, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME)
					n[1] += RenderingServer.viewport_get_render_info(vp, kind, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME)
				got.append(n)
			f.step_kit.visible = true
			print("frame from %.0f m, %s: the steps cost %d draw calls and %d triangles of %d and %d" % [dist, "new" if on else "old", got[0][0] - got[1][0], got[0][1] - got[1][1], got[0][0], got[0][1]])
	print("batches: %d; ways up: %d" % [f.step_kit.get_children().filter(func(n): return n is MultiMeshInstance3D and not n.is_queued_for_deletion()).size(), f.door_steps.list.size()])
