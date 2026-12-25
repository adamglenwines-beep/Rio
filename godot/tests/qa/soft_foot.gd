extends RefCounted
const QA := preload("res://tests/qa/qa.gd")
## V10 (25 Dec 2026): the soft foot of plastered houses. --info: what each painted house's walls stand on, and --time: what laying them costs, both
## headless. --frames: a frame old and new in turns. --out=DIR [--samples=4] [--how=old,new] [--hours=11.5,20.5] [--only=lane,front,...]: pictures; both need a window.

## Views: a wall of a house by where the house stands, how far along the wall, how far the camera stands beside straight-on, how it looks down, how far off.
const WALLS := {
	"lane": [90.5, -7.5, 0, 0.4, 76, -20, 5.0], "lane2": [93.4, 3.1, 0, 0.5, -76, -18, 5.0], "yard": [90.3, -1.7, 2, 0.5, 50, -58, 4.5], "yard2": [92.9, -38.3, 2, 0.5, -45, -60, 4.5],
	"slope": [95.3, -42.7, 2, 0.5, 30, -14, 7.0], "slope2": [93.8, -47.8, 2, 0.4, -30, -14, 7.0], "shore": [83.1, -59.9, 3, 0.5, 20, -16, 7.0], "side": [96.5, -30.4, 3, 0.5, 15, -16, 6.0],
	"front": [74.7, -56.7, 0, 0.5, 40, -18, 6.0], "home": [90.3, -1.7, 0, 0.4, 60, -16, 4.5],
	"lane40": [92.0, -4.0, -1, 0.0, 60, -32, 40.0], "back40": [94.0, -40.0, -1, 0.0, 80, -28, 40.0],
	"piazza40": [78.0, -57.0, -1, 0.0, 200, -34, 40.0],
	"town100": [90.0, -30.0, -1, 0.0, 70, -38, 110.0], "town150": [88.0, -30.0, -1, 0.0, 200, -42, 150.0], "quay": [93.3, 3.1, 2, 0.5, 40, -22, 7.0], "low": [97.0, -20.0, -1, 0.0, 95, -9, 45.0],
}


func run(m) -> void:
	var f = m.field
	for i in 10:
		await m.get_tree().process_frame
	if QA.has("paint"):                                      # every house painted, to see and time the most there can be
		for pid in Play.homes:
			Play.homes[pid].level = maxi(2, int(Play.homes[pid].level))
		f.refresh()
	if QA.arg("quay") != "":                                  # --quay=x,z,x,z: a quay of these corners first, its water side at the second x (the late save has none)
		var c := QA.arg("quay").split_floats(",")
		var P := {"pts": [Vector2(c[2], c[1]), Vector2(c[2], c[3])], "poly": [Vector2(c[2], c[1]), Vector2(c[2], c[3]), Vector2(c[0], c[3]), Vector2(c[0], c[1])]}
		f.services.append({"kind": "quay", "at": Vector2(c[2], (c[1] + c[3]) * 0.5), "y": 0.0, "y_deck": f.quays().deck(), "dir": Vector2(1, 0), "pts": P.pts, "turns": [], "poly": P.poly, "area": 60.0, "far": 14.0, "town": 0, "level": 1})
		f.quays_changed()
		f.refresh()
		for i in 60:
			await m.get_tree().process_frame
	if QA.has("info"):
		_info(f)
	if QA.has("time"):
		await _time(m, f)
	if QA.has("frames"):
		await _frames(m, f)
	if QA.arg("out") != "":
		await _shots(m, f)
	m.get_tree().quit()


func _info(f) -> void:
	var n := {}
	for h in f.plots.houses:
		var bare: bool = f.house_bare(h)
		var tag := "cottage" if h.has("cottage") else ("bare" if bare else "painted")
		n[tag] = int(n.get(tag, 0)) + 1
		if tag != "painted":
			continue
		var walls := []
		for i in (h.local as Array).size():
			var w: Dictionary = f._wall(h, i)
			if w.len < 1.0 or w.face == "party":
				continue
			var mid: Vector2 = (w.p as Vector2).lerp(w.q, 0.5) + (w.out as Vector2) * 0.45
			var show: float = float(h.floor_y) - float(f._foot_y(mid, w.face, h.floor_y))
			walls.append("%s%d %.1fm yaw%.0f show%.2f%s" % [w.face, i, w.len, rad_to_deg(atan2(w.out.x, w.out.y)), show, " cut" if f.cut_at(mid) else ""])
		print("QA H %s l%d %s at %.1f,%.1f y%.2f town%s | %s" % [str(h.use), int(h.level), str(h.wealth), h.m.x, h.m.y, h.floor_y, str(h.get("town", 0)), " ; ".join(walls)])
	for q in f.quays().standing():                           # which painted walls look onto a quay
		var box := PackedVector2Array(q.poly)
		for h in f.plots.houses:
			for i in (h.local as Array).size():
				var w: Dictionary = f._wall(h, i)
				var p: Vector2 = (w.p as Vector2).lerp(w.q, 0.5) + (w.out as Vector2) * 0.5
				if not h.has("cottage") and not f.house_bare(h) and Geometry2D.is_point_in_polygon(p, box):
					print("QA on a quay: %.1f,%.1f wall %d %s, %.1f m, foot %s, spot %s" % [h.m.x, h.m.y, i, w.face, w.len, f._foot_y(p, w.face, h.floor_y), f.soft_foot.spot(p)])
	print("QA quays ", f.quays().standing().map(func(q): return "%s %d" % [q.poly[0], q.poly.size()]))
	print("QA counts ", n)
	for s in f.services:
		if Towns.has_piazza(str(s.kind)):
			print("QA piazza %.1f,%.1f" % [s.at.x, s.at.y])


func _shots(m, f) -> void:
	var first := true
	if QA.arg("samples") == "4":                             # (the cloud's drawing program finds no soft dark in corners with the game's own 2 samples; his card does)
		m.get_viewport().msaa_3d = Viewport.MSAA_4X
	for hour in QA.arg("hours", "11.5").split(","):
		for how in QA.arg("how", "new").split(","):
			if StoneRun.cfg.switches.has("softfoot"):
				StoneRun.set_on("softfoot", how == "new")
				f.refresh()
				f._draw_house_feet()
				f._draw_yards()
			if first:
				QA.prep(m, float(hour))
				first = false
			m._set_time(float(hour))
			for v in WALLS:
				if QA.arg("only") != "" and not v in QA.arg("only").split(","):
					continue
				var at := _go(m, f, v)
				await QA.snap(m, "%s/%s-%s-%s.jpg" % [QA.arg("out"), v, hour, how], 6)
				print("QA picture %s %s %s at %s" % [v, hour, how, at])
	print("QA soft foot: done")


## The camera to one of the views. What it looks at.
func _go(m, f, v: String) -> Vector3:
	var W: Array = WALLS[v]
	var at := Vector3(W[0], 0, W[1])
	var yaw := float(W[4])
	if int(W[2]) >= 0:
		var h: Dictionary = {}
		for x in f.plots.houses:
			if not x.has("cottage") and (h.is_empty() or (x.m as Vector2).distance_to(Vector2(W[0], W[1])) < (h.m as Vector2).distance_to(Vector2(W[0], W[1]))):
				h = x
		var w: Dictionary = f._wall(h, int(W[2]))
		var p: Vector2 = (w.p as Vector2).lerp(w.q, float(W[3])) + (w.out as Vector2) * 0.4
		at = Vector3(p.x, float(f._foot_y(p, w.face, h.floor_y)) + 0.35, p.y)
		yaw += rad_to_deg(atan2(w.out.x, w.out.y))
	else:
		at.y = PlotField.height(at.x, at.z) + 1.0
	QA.look(m, at, yaw, float(W[5]), float(W[6]))
	return at


## A frame, old and new in turns, standing still: milliseconds (the middle one), draw calls, triangles, and the memory of textures and meshes.
func _frames(m, f) -> void:
	QA.prep(m, 11.5)
	Engine.max_fps = 0
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	for v in QA.arg("only", "lane,low,town100").split(","):
		_go(m, f, v)
		var ms := {"old": [], "new": []}
		var said := {}
		for r in 6:
			for how in (["old", "new"] if r % 2 == 0 else ["new", "old"]):
				StoneRun.set_on("softfoot", how == "new")
				f._draw_house_feet()
				f._draw_yards()
				for i in 4:
					await m.get_tree().process_frame
				for i in 8:
					var t0 := Time.get_ticks_usec()
					await m.get_tree().process_frame
					ms[how].append((Time.get_ticks_usec() - t0) / 1000.0)
				said[how] = "%d draw calls, %d thousand triangles, %.1f MB of picture memory" % [RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
					RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576.0]
			print("QA turn %s %d" % [v, r])
		for how in ms:
			(ms[how] as Array).sort()
			print("QA frame %s %s %.1f ms (a quarter under %.1f, a quarter over %.1f), %s" % [v, how, ms[how][24], ms[how][12], ms[how][36], said[how]])


## What it costs to lay them (milliseconds, the middle one of nine), old and new in turns: all of it from nothing, and after one house has changed; and a redraw of the whole town.
func _time(m, f) -> void:
	PlotField.spread = false                                  # all in one go
	var t := {}
	for r in 9:
		for how in ["old", "new"]:
			StoneRun.set_on("softfoot", how == "new")
			f._feet_sig = 0
			f.plots._near_kept.clear()                        # (as when the whole town is drawn: every spot's nearest lane is looked for anew)
			f.soft_foot._T = {}
			f.soft_foot._t0 = Time.get_ticks_usec()
			_clock(t, how + " from nothing", func(): f._draw_house_feet())
			if how == "new":
				print("QA prof ", f.soft_foot._T)
			var h: Dictionary = f.plots.houses.filter(func(x): return not x.has("cottage"))[r]
			var was = h.key
			f.house_nodes[was + "x"] = f.house_nodes[was]
			h.key = was + "x"
			_clock(t, how + " one house changed", func(): f._draw_house_feet())
			h.key = was
			f.house_nodes.erase(was + "x")
			f._draw_house_feet()
			var li: int = f._lane_looks.keys()[r % f._lane_looks.size()]
			var looks: PackedInt32Array = f._lane_looks[li]
			var other := looks.duplicate()
			other[other.size() / 2] = other[other.size() / 2] % 5 + 1
			f._lane_looks[li] = other
			_clock(t, how + " one lane changed a little", func(): f._draw_house_feet())
			if how == "new":
				t.get_or_add("houses done again for the lane", []).append(f.soft_foot.made)
			f._lane_looks[li] = looks
			f._draw_house_feet()
			_clock(t, how + " redraw, nothing changed", func():
				f.refresh(false)
				f.finish_steps())
			f._f2_keys = {}
			f._feet_sig = 0
			f._f2_checking = true
			_clock(t, how + " redraw from nothing", func():
				f.refresh(false)
				f.finish_steps())
			f._f2_checking = false
			if how == "new":
				t["houses"] = [f.soft_foot.made]
				t["squares"] = [f.soft_foot.cells_made]
			await m.get_tree().process_frame
	for k in t:
		var a: Array = t[k]
		a.sort()
		print("QA time %-34s %.1f (%.1f to %.1f)" % [k, a[a.size() / 2], a[0], a[-1]])
	for c in f.house_feet.find_children("*", "GeometryInstance3D", true, false):
		var n := 0
		if c is MeshInstance3D:
			n = (c.mesh as Mesh).surface_get_array_len(0)
		elif c is MultiMeshInstance3D:
			n = (c as MultiMeshInstance3D).multimesh.instance_count
		print("QA piece %s/%s %d" % [c.get_parent().name, c.name, n])
	PlotField.spread = true


func _clock(t: Dictionary, what: String, act: Callable) -> void:
	var t0 := Time.get_ticks_usec()
	act.call()
	t.get_or_add(what, []).append((Time.get_ticks_usec() - t0) / 1000.0)
