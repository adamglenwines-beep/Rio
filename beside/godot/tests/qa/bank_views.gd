extends RefCounted
## D4 (plots, checks and cliffs run): the steep banks where a lane runs close to a cliff: there the ground stands under the lane and gives way
## beside it. The late save has none, so lanes are laid along the cliffs at a few fixed places first (found by --find); then each is seen
## from the side it faces, at several hours. Pictures of what grows on the cliffs' edges the same way (--view).
##   ... --qasave=late --qa=res://tests/qa/bank_views.gd --out=<dir> [--find] [--banks=0,3] [--hours=8,11.5,16,21]
##   --view=name,x,y,z,yaw,pitch,dist (again and again; yaw "way": from where the ground falls)   --noshadow: every picture once more without the sun's shadow
##   --time=N: the middle frame of N in each view, no pictures
const QA := preload("res://tests/qa/qa.gd")
var G: Variant = load("res://scripts/drawn_ground.gd")     # not by its name, so that this file also runs on v1.371 with that one laid beside it


func run(m) -> void:
	for i in 6:
		await m.get_tree().process_frame
	var hours := []
	for h in QA.arg("hours", "11.5").split(","):
		hours.append(float(h))
	var views := lay(m)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--view="):
			var b: PackedStringArray = a.trim_prefix("--view=").split(",")
			var w := _way(Vector2(float(b[1]), float(b[3])))
			views.append([b[0], Vector3(float(b[1]), float(b[2]), float(b[3])), rad_to_deg(atan2(w.x, w.y)) if b[4] == "way" else float(b[4]), float(b[5]), float(b[6])])
	QA.prep(m, hours[0])
	if QA.has("banklist"):
		_list(m)
	var sun: DirectionalLight3D = m.sun
	for v in views if not DisplayServer.get_name() == "headless" else []:
		for h: float in hours if str(v[0]).begins_with("bank") else hours.slice(0, 1):
			m._set_time(h)
			QA.look(m, v[1], v[2], v[3], v[4])
			if QA.arg("time") != "":
				for i in 40:
					await m.get_tree().process_frame
				var fr := []
				for i in int(QA.arg("time")):
					var t1 := Time.get_ticks_usec()
					await RenderingServer.frame_post_draw
					await m.get_tree().process_frame
					fr.append((Time.get_ticks_usec() - t1) / 1000.0)
				fr.sort()
				print("BANK time %s %.1f: middle %.0f ms (%.0f to %.0f)" % [v[0], h, fr[fr.size() / 2], fr[0], fr[-1]])
				continue
			await QA.snap(m, "%s/%s_%d.jpg" % [QA.arg("out", "/tmp/banks"), v[0], int(h * 100.0)], int(QA.arg("frames", "30")))
			if QA.has("noshadow"):
				var was := sun.shadow_enabled
				sun.shadow_enabled = false
				await QA.snap(m, "%s/%s_%d_noshadow.jpg" % [QA.arg("out", "/tmp/banks"), v[0], int(h * 100.0)], 4)
				sun.shadow_enabled = was
			print("BANK picture ", v[0], " ", h)
	print("BANK done")
	m.get_tree().quit()


## Lay the lanes asked for (--banks=0,3 or all). Gives a view of each: its name, the place, which way to look at it from.
func lay(m) -> Array:
	G.isle(Vector2.ZERO)
	G.gives = true
	var spots := _find(m)
	var views := []
	var want := QA.arg("banks", "")
	for i in spots.size():
		if want != "all" and not str(i) in want.split(","):
			continue
		var s: Array = spots[i]
		var side := (s[1] as Vector2).orthogonal()
		var pts := []
		for k in range(-4, 5):                                # along the cliff's edge, as it bends
			var q: Vector2 = s[0] + side * k * 2.5
			var d := _way(q)
			pts.append(q - (d if d != Vector2.ZERO else s[1] as Vector2) * 1.0)
		m.field.plots.add_path(pts, false)
		var at := Vector3(s[0].x + s[1].x * 2.5, 0.0, s[0].y + s[1].y * 2.5)
		at.y = PlotField.height(s[0].x, s[0].y) - 1.5
		views.append(["bank%d" % i, at, rad_to_deg(atan2(s[1].x, s[1].y)), -38.0, 15.0])
	if not views.is_empty():
		m.field.refresh()
		m.field.finish_steps()
	return views


## Which way the ground gives way most within a few metres (nothing: nowhere).
func _way(p: Vector2) -> Vector2:
	var g = G.isle(p)
	var out := Vector2.ZERO
	if g == null or g.rock.is_empty():
		return out
	for a in 16:
		var o := Vector2.from_angle(TAU * a / 16.0)
		for r: float in [2.0, 3.0, 4.0]:
			var q: Vector2 = p + o * r - (g.at as Vector2) + Vector2(g.half, g.half)
			var by: float = g.rock[g.n * g.n + clampi(roundi(q.y), 0, g.n - 1) * g.n + clampi(roundi(q.x), 0, g.n - 1)] / 255.0 * 24.0
			out += o * minf(by, 8.0)
	return out.normalized() if out.length() > 12.0 else Vector2.ZERO


## Places for a lane along a cliff's edge on the home island, the deepest first, 30 m apart.
func _find(m) -> Array:
	var g = G.isle(Vector2.ZERO)
	var all := []
	var cover: GroundCover = m.hill_grass.cover
	for iz in range(6, g.n - 6, 2):
		for ix in range(6, g.n - 6, 2):
			var c: int = iz * g.n + ix
			if g.top[c] < 5.0 or g.tw[c] > 0.0 or g.rock[g.n * g.n + c] > 0:
				continue
			if absf(g.top[c + 2] - g.top[c - 2]) + absf(g.top[c + 2 * g.n] - g.top[c - 2 * g.n]) > 3.0:
				continue
			var near := 0
			for z in range(-4, 5):
				var row: int = g.n * g.n + c + z * g.n
				for by in (g.rock as PackedByteArray).slice(row - 4, row + 5):
					near += 1 if by > 50 else 0
			if near < 12:
				continue
			var p := Vector2(ix, iz) - Vector2(g.half, g.half)
			var way := _way(p)
			if way != Vector2.ZERO and cover.wear_at(p) <= 0.0:
				all.append([p, way, near])
	all.sort_custom(func(a, b): return a[2] > b[2])
	var out := []
	for e in all:
		if out.all(func(o): return (o[0] as Vector2).distance_to(e[0]) > 30.0):
			out.append(e)
		if out.size() == 14:
			break
	if QA.has("find"):
		for i in out.size():
			print("BANK place %d: %s, faces %s, %d corners give way" % [i, out[i][0], out[i][1], out[i][2]])
	return out


func _list(m) -> void:
	G.town(m.hill_grass.cover)
	var n := 0
	var g = G.isle(Vector2.ZERO)
	for c in range(g.n, g.n * g.n - g.n):
		if g.rock[g.n * g.n + c] > 0 or g.rock[g.n * g.n + c + 1] > 0:
			n += 1 if absf(g.top[c] - G.drop(g, c) - g.top[c + 1] + G.drop(g, c + 1)) > 3.0 else 0
	print("BANK steep edges: ", n)
