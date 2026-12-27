extends RefCounted
## N26 (28 Dec 2026): placed buildings on slopes, in a new town of the script's own: each kind on gentle and on steep ground, some beside a lane, placed as the mouse would
## (place_spot, the ghost's dry run, the click). Says how each stands, how long placing takes, and looks whether the ground, the walkers and the walls agree.
##   godot --headless --path godot -- --play --plotdraw --askplots --qa=res://tests/qa/stands.gd      --out=<dir>: pictures too (PC renderer)
const QA := preload("res://tests/qa/qa.gd")
const WELL := Vector2(66, -66)
const KINDS := ["chapel", "small_mule_stable", "store_house", "mule_stable", "cart_shed", "cistern", "lighthouse"]
var bad := 0


func check(ok: bool, what: String) -> void:
	print("QA %s: %s" % ["ok" if ok else "FAILED", what])
	bad += 0 if ok else 1


## How much the ground falls under a building of this kind at p, and how fast.
func _fall(f, kind: String, p: Vector2) -> Array:
	var h: Array = f.svc_half(kind)
	var lo := INF
	var hi := -INF
	for x in [-1, 0, 1]:
		for z in [-1, 0, 1]:
			var g := PlotField.height(p.x + float(h[0]) * x, p.y + float(h[1]) * z)
			lo = minf(lo, g)
			hi = maxf(hi, g)
	return [hi - lo, lo]


func run(m) -> void:
	var f = m.field
	var out := QA.arg("out", "")
	if QA.arg("qasave") != "":
		await _beside_lanes(m, f, out)
		return
	f.set_tool("select")
	f.new_game()
	f.place_service("fountain", WELL)
	Towns.book(0).purse = 50000
	for k in ["stone", "wood", "lime"]:
		Towns.book(0).stock[k] = 5000
	f.refresh()
	f.finish_steps()
	if QA.has("lanes"):                                        # five lanes along the hill, one above the other, with nothing beside them yet
		for k in 5:
			var at := WELL + Vector2(-30, -18 - k * 22)
			var pts := [at]
			for i in 14:
				var g := Vector2(PlotField.height(at.x + 3, at.y) - PlotField.height(at.x - 3, at.y), PlotField.height(at.x, at.y + 3) - PlotField.height(at.x, at.y - 3))
				var e := g.orthogonal().normalized()
				at += (e if e.x > 0.0 else -e) * 6.0
				pts.append(at)
			f.set_tool("draw")
			f.drawing = pts
			f.finish_path()
			f.finish_steps()
		f.set_tool("select")
		await _beside_lanes(m, f, out)
		return
	var put := []
	for kind in KINDS:
		for want: float in [0.9, 1.7]:
			var best := Vector2.INF
			var off := INF
			var yaw := 0
			for ix in range(-22, 23):
				for iz in range(-22, 23):
					var p := WELL + Vector2(ix, iz) * 3.0
					var d := _fall(f, kind, p)
					var e: float = absf(float(d[0]) - want) + p.distance_to(WELL) * 0.004
					if float(d[1]) < 2.5 or e >= off or put.any(func(s): return (s.at as Vector2).distance_to(p) < 17.0):
						continue
					# the door looks down the hill
					var g := Vector2(PlotField.height(p.x + 3, p.y) - PlotField.height(p.x - 3, p.y), PlotField.height(p.x, p.y + 3) - PlotField.height(p.x, p.y - 3))
					var t := 0
					for k in 4:
						if f.door_dir(kind, k * PI * 0.5).dot(-g) > f.door_dir(kind, t * PI * 0.5).dot(-g):
							t = k
					f.place_turn = t
					if f.place_service(kind, p, true, true) == "":
						best = p
						off = e
						yaw = t
			if best == Vector2.INF:
				print("QA no place for a %s that falls %.1f" % [kind, want])
				continue
			f.place_turn = yaw
			var t0 := Time.get_ticks_usec()
			f.place_service(kind, best, true, true)
			var t1 := Time.get_ticks_usec()
			var why: String = f.place_service(kind, best, true)
			var t2 := Time.get_ticks_usec()
			f.finish_steps()
			var s: Dictionary = f.services[-1]
			put.append(s)
			var W: Dictionary = s.get("own_stand", {}).get("way", {})
			print("QA %s %s at %s turn %d: floor %.2f, margins %s, way in: %s %s steps; ghost %.1f ms, placed %.1f ms" % [kind, why, best, yaw, float(s.y), s.get("own_stand", {}).get("m"), W.get("kind", "none"), W.get("n", "-"), (t1 - t0) / 1000.0, (t2 - t1) / 1000.0])
	f.place_turn = 0
	for i in 40:
		await m.get_tree().process_frame
	f.finish_steps()
	for s in put:
		_looks(f, s)
	print("Stands: %s" % ("PASS" if bad == 0 else "%d FAILED" % bad))
	if out != "":
		await _pictures(m, f, put, out)
	m.get_tree().quit(0 if bad == 0 else 1)


func _cut(f, p: Vector2) -> bool:
	var mr: Rect2 = PlotField.maps_rect()
	var c := ((PlotField.map_spot(p) - mr.position) / PlotField.CUT_CELL).floor()
	return f.cut[int(c.y) * int(mr.size.x / PlotField.CUT_CELL) + int(c.x)] != 0


func _looks(f, s: Dictionary) -> void:
	if not Stands.has(s):
		print("QA %s: level ground" % s.kind)
		return
	var T: Dictionary = s.own_stand
	var name := "%s %s" % [s.kind, s.at]
	check(absf(PlotField.height(s.at.x, s.at.y) - float(T.y)) < 0.001 and float(s.y) == float(T.y), "%s: the ground under it is its floor" % name)
	var F := Stands.frame(s)
	var lo := INF
	var hi := -INF
	for x in [-1, 0, 1]:
		for z in [-1, 0, 1]:
			var p: Vector2 = s.at + F[1] * F[0].x * x + F[2] * F[0].y * z
			lo = minf(lo, PlotField.height_raw(p.x, p.y))
			hi = maxf(hi, PlotField.height_raw(p.x, p.y))
	check(QA.has("lanes") or absf((lo + hi) * 0.5 - float(T.y)) < 0.02, "%s: halfway between %.2f and %.2f" % [name, lo, hi])
	var high := 0
	for i in 60:                                                # no hill stands up through the paving
		for j in 60:
			var u := (T.poly[0] as Vector2).lerp(T.poly[1], (i + 0.5) / 60.0)
			var w := (T.poly[3] as Vector2).lerp(T.poly[2], (i + 0.5) / 60.0)
			var p := u.lerp(w, (j + 0.5) / 60.0)
			if PiazzaShape.edge_dist(T.poly, p) < -0.2 and PlotField.height_raw(p.x, p.y) > float(T.y) + 0.02 and not _cut(f, p):
				high += 1
	check(high == 0, "%s: the hill is cut away (%d of 3600 spots stand above the paving)" % [name, high])
	check(not (T.way as Dictionary).is_empty(), "%s: there is a way in" % name)
	if (T.way as Dictionary).is_empty():
		return
	# somebody comes from all round
	for k in 8:
		var from: Vector2 = s.at + Vector2.from_angle(TAU * k / 8.0) * 14.0
		var w := Stands.walked(PackedVector2Array([from, s.at]), {s.at: s})
		if w.is_empty():
			check(false, "%s: from %d no way" % [name, k])
			continue
		var most := 0.0
		var was := NAN
		var wall := 0
		var steps := []
		for p: Vector2 in w.path:
			var y: float = f.stand_height(p)
			steps.append("%.1f,%.1f %.2f" % [p.x, p.y, y])
			if not is_nan(was) and PiazzaShape.edge_dist(T.poly, p) < 0.3:
				most = maxf(most, absf(y - was))
			was = y
			if p == T.way.pts[-1]:                                  # (at the door)
				break
			if Geometry2D.is_point_in_polygon(p, PackedVector2Array(PlotField.service_solid(s, -0.05))):
				wall += 1
		if most > 0.62 or wall > 0:
			check(false, "%s: from %d a step of %.2f m, %d spots in the wall" % [name, k, most, wall])
			if QA.has("steps"):
				print("     ", " | ".join(steps))


func _pictures(m, f, put: Array, out: String) -> void:
	QA.prep(m, 11.0)
	f.set_tool("select")
	for i in put.size():
		var s: Dictionary = put[i]
		var F := Stands.frame(s)
		var d: Vector2 = F[2]
		QA.look(m, Vector3(s.at.x + d.x * 2.0, float(s.y) + 0.6, s.at.y + d.y * 2.0), rad_to_deg(atan2(d.x, d.y)) + 35.0, -24.0, 20.0)
		await QA.snap(m, "%s/%02d-%s.jpg" % [out, i, s.kind], 5)
		if i % 3 == 0:
			QA.look(m, Vector3(s.at.x, float(s.y) + 0.6, s.at.y), rad_to_deg(atan2(-d.x, -d.y)) + 35.0, -30.0, 20.0)
			await QA.snap(m, "%s/%02d-%s-behind.jpg" % [out, i, s.kind], 5)


## A saved town (--qasave=late): each kind beside lanes on slopes, where a click there puts it; with --out the ghost before the click and the building after it.
func _beside_lanes(m, f, out: String) -> void:
	for tid in Towns.ids():
		Towns.book(tid).purse = 90000
		for k in ["stone", "wood", "lime"]:
			Towns.book(tid).stock[k] = 5000
	Growth.speed = "paused"
	if out != "":
		QA.prep(m, 11.0)
	m.get_viewport().disable_3d = true
	for i in 40:
		await m.get_tree().process_frame
	var sum := {}
	var put := []
	for kind in KINDS:
		for side: float in [1.0, -1.0]:                           # above the lane, below it
			var best := []
			var off := INF
			for li in f.plots.lines.size():
				var L: Dictionary = f.plots.lines[li]
				for i in range(4, L.pts.size() - 4, 5):
					for sd: float in [1.0, -1.0] if (li * 7 + i) % 3 == 0 else []:
						var q: Vector2 = L.pts[i] + L.nrm[i] * sd * 5.0
						if side * (PlotField.height(q.x, q.y) - PlotField.height(L.pts[i].x, L.pts[i].y)) < 0.4:
							continue
						f.place_turn = 0
						var spot: Vector2 = f.place_spot(kind, q)
						if put.any(func(s): return (s.at as Vector2).distance_to(spot) < 18.0):
							continue
						var fall: float = _fall(f, kind, spot)[0]
						var no := "too level" if fall < 0.5 else ("too steep" if fall > 3.0 else str(f.place_service(kind, spot, not QA.has("lanes"), true)))
						if no != "":
							var w := "%s %s: %s" % [kind, "above" if side > 0 else "below", no]
							sum[w] = int(sum.get(w, 0)) + 1
							continue
						var W: Dictionary = f.dry_stand.get("way", {})
						sum["%s %s" % ["above" if side > 0 else "below", W.get("kind", "none")]] = int(sum.get("%s %s" % ["above" if side > 0 else "below", W.get("kind", "none")], 0)) + 1
						if absf(fall - 1.5) < off:
							off = absf(fall - 1.5)
							best = [q, spot]
			if best.is_empty():
				print("QA no place for a %s %s a lane" % [kind, "above" if side > 0 else "below"])
				continue
			f.set_tool("place")
			f.place_kind = kind
			f._hover = best[0]
			f._hover_ok = true
			f._ghost = {}
			f._update_ghost()
			f._draw_preview()
			var gs: Dictionary = f._ghost.duplicate()
			var eye := func() -> void:
				var F := Stands.frame(gs)
				QA.look(m, Vector3(gs.at.x + F[2].x * 1.5, PlotField.height(gs.at.x, gs.at.y) + 0.6, gs.at.y + F[2].y * 1.5), rad_to_deg(atan2(F[2].x, F[2].y)) + 35.0, -28.0, 21.0)
			if out != "" and kind in ["chapel", "small_mule_stable", "cart_shed", "store_house"]:
				m.get_viewport().disable_3d = false
				eye.call()
				await m.get_tree().process_frame
				await m.play("play_test")._in_build(kind)
				var g3 := Vector3(best[0].x, PlotField.height(best[0].x, best[0].y), best[0].y)
				await m.play("play_test")._in_move(m.cam.unproject_position(g3))
				f.preview_mi.visible = true                          # (QA.prep hides it)
				await QA.snap(m, "%s/%s-%s-0ghost.jpg" % [out, kind, "above" if side > 0 else "below"], 5)
				m.get_viewport().disable_3d = true
			var spot: Vector2 = f.place_spot(kind, best[0])
			print("SPOT %s %.3f %.3f %.3f %.3f %.3f" % [kind, best[0].x, best[0].y, gs.at.x, gs.at.y, atan2(Stands.frame(gs)[2].x, Stands.frame(gs)[2].y)])
			var why: String = f.place_service(kind, spot, true, true)
			var dry: Dictionary = f.dry_stand.duplicate()
			var g2: Dictionary = gs.duplicate()
			var stop := Stands.town(f, g2)
			var F2 := Stands.frame(g2)
			var got := []
			for d: Vector2 in [Vector2(0, 1), Vector2(0, -1), Vector2(-1, 0), Vector2(1, 0)]:
				var line := []
				for c: float in [-0.9, 0.0, 0.9]:
					var hh: Vector2 = F2[0]
					var u: Vector2 = d * (hh + Vector2(0.4, 0.4)) + Vector2(d.y, d.x) * hh * c
					line.append(stop.call(gs.at + F2[1] * u.x + F2[2] * u.y))
				got.append(line)
			var nl: Dictionary = f.plots.nearest(gs.at)
			var room := []
			for c: float in [-1.0, 0.0, 1.0]:
				var z := 0.0
				while z < 6.0 and stop.call(gs.at + F2[1] * F2[0].x * c + F2[2] * (F2[0].y + z)) == "":
					z += 0.1
				room.append("%.1f" % z)
			print("QA what stops it, front back left right: %s; dry: %s; from the lane's middle to its front %.2f (half a lane %.2f), room before it %s" % [got, dry.get("m"), float(nl.dist) - F2[0].y, f.plots.half_w, room])
			why = f.place_service(kind, spot, true)
			f.set_tool("select")
			f.finish_steps()
			for i in 30:
				await m.get_tree().process_frame
			var s: Dictionary = f.services[-1]
			put.append(s)
			var W: Dictionary = s.get("own_stand", {}).get("way", {})
			print("QA %s %s a lane %s: falls %.2f, margins %s, way in: %s %s steps" % [kind, "above" if side > 0 else "below", why, _fall(f, kind, s.at)[0], s.get("own_stand", {}).get("m"), W.get("kind", "none"), W.get("n", "-")])
			_looks(f, s)
			if out != "":
				m.get_viewport().disable_3d = false
				eye.call()
				await QA.snap(m, "%s/%s-%s-1.jpg" % [out, kind, "above" if side > 0 else "below"], 5)
				m.get_viewport().disable_3d = true
	for w in sum:
		if not ":" in w or QA.has("why"):
			print("Places looked at: %4d %s" % [sum[w], w])
	print("Stands: %s" % ("PASS" if bad == 0 else "%d FAILED" % bad))
	m.get_tree().quit(0 if bad == 0 else 1)
