extends RefCounted
## Y6 (26 Dec 2026): boat ramps and bollards in a saved town, seen from near and far. The late save has none, so this builds them by the game's own rules:
##   godot --path godot --rendering-method forward_plus --rendering-driver vulkan --resolution 1280x720 --fixed-fps 24 -- --play --plotdraw --askplots --qasave=late
##     --qa=res://tests/qa/boat_ramp.gd --out=DIR [--oldramp] [--noboats: boats only in the views with a second] [--flip: the switch off and on] [--reel=11 --fps=12: from the (one) view with a second on, every frame for 11 seconds; start godot with --fixed-fps 12] [--view=name,ramp,yaw,pitch,metres,out,up[,hour[,second]]/...]
## ramp: house (at the shore below a fishing house: its boat rests on it), piazza, lane, quay (each joined to one), yaw 0 = from the sea, out = the camera looks so far down the
## ramp, up = so high; second: the house's ramp at so many seconds before (-) or after its boat is home (these views last, seconds rising), else the clock of the day stands at --at=0.75.
## --time: no pictures; how long the ramps take to lay, a redraw of all buildings, and a frame at the harbour ("Y6 time ..." lines).
const QA := preload("res://tests/qa/qa.gd")
const PLACES := {"house": Vector2(101.666, -59.973), "piazza": Vector2(67.668, -82.188), "lane": Vector2(96.681, 31.836)}
const VIEWS := "his,quay,-42,36,15,2.6,0.2/his,lane,-42,36,15,2.6,0.2/his,piazza,42,36,15,2.6,0.2/his,house,-42,36,15,2.6,0.2/low,quay,-28,7,9,2.2,0.4/down,quay,178,24,7.5,2.6,0.6/post,quay,-30,26,3.2,0.1,1.4/forty,quay,-30,36,40,2,0/usual,quay,-20,42,120,2,0/his,quay,-42,36,15,2.6,0.2,17.5"
var m
var f: PlotField


func run(m_) -> void:
	BoatRamp.done_at_once()                                    # N11: a ramp takes a day to build: not here
	m = m_
	f = m.field
	for i in 10:
		await m.get_tree().process_frame
	m.get_viewport().disable_3d = true
	Growth.speed = "slow"
	for tid in Towns.ids():
		Towns.book(tid).purse = 99999
		for g in ["stone", "wood", "lime"]:
			Towns.book(tid).stock[g] = 999
	var at := await _build()
	var more: int = f.find_children("BoatRamp", "MeshInstance3D", true, false).size()      # each boat ramp has one slope, and nothing else has any (a quay's way to the lane is laid by the same hand)
	print("Boat ramps: %d slopes drawn for %d ramps: %s" % [more, f.services.filter(func(q): return str(q.kind) == "slipway").size(), "well" if BoatRamp.last_tris == 0 or more == 2 * f.services.filter(func(q): return str(q.kind) == "slipway").size() else "FAULT"])
	if QA.has("flip"):                                        # the switch in Test tools, off and on again while the town stands
		for on: bool in [false, true]:
			StoneRun.set_on("boat_ramp", on)
			m._stone_switched("boat_ramp")
			await m.get_tree().process_frame
			await m.get_tree().process_frame
			var seen := 0
			var posts := 0
			for q: Node in f.find_children("BoatRamp", "MeshInstance3D", true, false):
				seen += 0 if q.is_queued_for_deletion() else 1
			for q: Node in f.find_children("Bollard", "MeshInstance3D", true, false):
				posts += 1 if BoatRamp._posts.values().has((q as MeshInstance3D).mesh) else 0
			print("Boat ramps: switched %s: %d new slopes, %d new bollards: %s" % ["on" if on else "off", seen, posts, "well" if (seen > 0) == on and (posts > 0) == on else "FAULT"])
	if QA.has("time"):
		await _time(at)
		m.get_tree().quit()
		return
	QA.prep(m, 11.0)
	var day := float(Coin.cfg.rent.every_seconds)
	Coin.clock = day * float(QA.arg("at", "0.75"))
	for i in 20:
		await m.get_tree().process_frame
	var b: Node3D = null
	for c: Node3D in f.boats_node.get_children():
		if not c.is_queued_for_deletion() and c.has_meta("ramp") and at.has("house") and ((c.get_meta("ramp") as Dictionary).get("top", c.get_meta("ramp").at) as Vector2).distance_to(at.house.at) < 4.0:
			b = c
	print("Boat ramps: %s; a boat on the house's: %s" % [str(at.keys().map(func(k): return "%s %s" % [k, at[k].at])), "yes" if b != null else "no"])
	var n := 0
	for one in QA.arg("view", VIEWS).split("/"):
		var v := one.split(",")
		if v.size() < 7 or not at.has(v[1]):
			continue
		var s: Dictionary = at[v[1]]
		var d: Vector2 = (s.dir as Vector2).normalized()
		if v.size() > 8 and b != null:
			f.fishing_day().look()
			var zero := float((b.get_meta("trip") as Dictionary).home)
			var to := zero + float(v[8])
			if Coin.clock > to or Coin.clock < to - 40.0:
				Coin.clock = maxf(0.05, to - 30.0)
			while Coin.clock < to:
				await m.get_tree().process_frame
			Engine.time_scale = 0.0
		m._set_time(float(v[7]) if v.size() > 7 and v[7] != "" else 11.0)
		var p: Vector2 = s.at + d * float(v[5])
		QA.look(m, Vector3(p.x, float(v[6]), p.y), rad_to_deg(atan2(d.x, d.y)) + float(v[2]), -absf(float(v[3])), float(v[4]))
		f.boats_node.visible = v.size() > 8 or not QA.has("noboats")
		m.get_viewport().disable_3d = false
		if DisplayServer.get_name() != "headless":
			await QA.snap(m, "%s/%02d_%s_%s.jpg" % [QA.arg("out", "/tmp"), n, v[0], v[1]], 5)
			if QA.arg("reel", "") != "" and v.size() > 8:                       # every frame from this view's second on, for so many seconds
				Engine.time_scale = 1.0
				for i in int(float(QA.arg("reel", "11")) * float(QA.arg("fps", "12"))):
					await m.get_tree().process_frame
					await RenderingServer.frame_post_draw
					m.get_viewport().get_texture().get_image().save_jpg("%s/r%04d.jpg" % [QA.arg("out", "/tmp"), i], 0.92)
		m.get_viewport().disable_3d = true
		Engine.time_scale = 1.0
		n += 1
		print("Boat ramps: picture %d %s" % [n, one])
	m.get_tree().quit()


## The ramps, each where it can stand: name -> the ramp.
func _build() -> Dictionary:
	var out := {}
	for k in PLACES:
		for i in 30:
			var sp = f.shore_point(PLACES[k] + Vector2.from_angle(i * 2.4) * sqrt(i) * 0.5)
			if sp != null and f.place_service("slipway", sp, true) == "":
				out[k] = f.services[f.services.size() - 1]
				break
	if not QA.has("noquay"):
		var T = load("res://tests/qa/toss_day.gd").new()
		T.m = m
		T.f = f
		await T._lay()
		for s in f.services.filter(func(q): return str(q.kind) == "quay"):
			var pts: Array = Array(s.poly)
			for i in pts.size() * 9:
				var p: Vector2 = (pts[i / 9] as Vector2).lerp(pts[(i / 9 + 1) % pts.size()], (i % 9 + 1) / 10.0)
				f.place_kind = "slipway"
				if f.place_service("slipway", p, true) == "":
					out["quay"] = f.services[f.services.size() - 1]
					break
	f._boats_sig = ""
	f.refresh(false)
	for i in 40:
		await m.get_tree().process_frame
	LiveFish.towns.clear()
	f._live_sig = ""
	return out


func _time(at: Dictionary) -> void:
	var lay := []
	var redraw := []
	for k in 6:
		for s in f.ramps_laid.values():
			s[1].free()
		f.ramps_laid.clear()
		var t := Time.get_ticks_usec()
		f.services_changed()
		f.refresh()
		lay.append((Time.get_ticks_usec() - t) / 1000.0)
		await m.get_tree().process_frame
		t = Time.get_ticks_usec()
		f.services_changed()
		f.refresh()
		redraw.append((Time.get_ticks_usec() - t) / 1000.0)
		await m.get_tree().process_frame
	lay.sort()
	redraw.sort()
	var frame := []
	if DisplayServer.get_name() != "headless":
		QA.prep(m, 11.0)
		var s: Dictionary = at.get("quay", at.values()[0])
		QA.look(m, Vector3(s.at.x, 0.5, s.at.y), rad_to_deg(atan2(s.dir.x, s.dir.y)) - 30.0, -36.0, float(QA.arg("far", "40")))
		m.get_viewport().disable_3d = false
		for i in 24:
			var t := Time.get_ticks_usec()
			await m.get_tree().process_frame
			await RenderingServer.frame_post_draw
			if i > 5:
				frame.append((Time.get_ticks_usec() - t) / 1000.0)
		frame.sort()
	print("Y6 time: %d ramps; laid anew with everything %.1f ms; a redraw %.1f ms; a frame %.0f ms; triangles %d, draws %d, memory %.1f MB" % [at.size(), lay[2], redraw[2], frame[frame.size() / 2] if frame.size() > 0 else 0.0,
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), OS.get_static_memory_usage() / 1048576.0])
