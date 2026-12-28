extends RefCounted
const QA := preload("res://tests/qa/qa.gd")
## Plots, checks and cliffs run, G1: do people walk on the steps that are drawn? Lists every flight from a piazza, on to a quay and up from a
## boat ramp in a saved game, with the worst difference between the height people walk at and the drawn stone (read from the meshes),
## and follows everybody whose way crosses one. Then each piazza is raised with the real mouse and looked at again. It needs a window:
##   xvfb-run -a -s "-screen 0 1600x900x24" godot --path godot --rendering-driver opengl3 --rendering-method gl_compatibility \
##     --resolution 1600x900 -- --play --qa=res://tests/qa/steps.gd --qasave=<slot>
## Prints what failed, then "Steps walked: N checks, M failed" (about a minute). --long prints every 0.3 m of each flight.
## Pictures instead, of people on the first flight of a piazza: --out=<dir> [--name=...] [--view=yaw,pitch,dist[,mule] ...]

var m
var f
var faces := []                        # the drawn faces near the flights: [three corners, box]
var checks := 0
var bad := 0


func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		bad += 1
		print("FAILED: ", what)


func run(main) -> void:
	m = main
	f = m.field
	m.get_viewport().disable_3d = true
	await _settle()
	await _set_out()
	if QA.arg("out") != "":
		await _pictures()
		m.get_tree().quit()
		return
	await _walk_all("as it was saved")
	for i in f.services.size():
		var s: Dictionary = f.services[i]
		if Towns.is_well(str(s.kind)) and s.has("pad_y") and not s.has("site"):
			Towns.book(int(s.get("town", 0))).stock["stone"] = 900
			var was := float(s.pad_y)
			for k in 2:
				await _raise(s)
			print("Steps: the piazza at %s raised from %.2f to %.2f m" % [str((s.at as Vector2).round()), was, float(s.pad_y)])
	await _set_out()
	await _walk_all("with the piazzas raised")
	print("Steps walked: %d checks, %d failed" % [checks, bad])
	m.get_tree().quit(0 if bad == 0 else 1)


func _settle() -> void:
	for i in 20:
		await m.get_tree().process_frame
	f.finish_steps()
	for i in 5:
		await m.get_tree().process_frame


## Everybody's ways worked out anew.
func _set_out() -> void:
	f.movers.on = true
	f.movers.dirty = true
	for i in 900:
		await m.get_tree().process_frame
		if not f.movers.dirty and not f.movers._building:
			return


## With the real mouse: click the well, its card's Piazza tab, and Raise.
func _raise(s: Dictionary) -> void:
	await m.play("play_test")._wl_tool("select")
	await m.play("play_test")._in_look(s.at)
	await m.play("play_test")._in_click(m.play("play_test")._in_at(s.at))
	await m.play("play_test")._in_press("Tab1", f.picker_box)
	var was := float(s.pad_y)
	check(await m.play("play_test")._in_press("PiazzaUp", f.picker_box), "no Raise button in the card of the well at %s" % str(s.at))
	var most := Levelling.clamp_y(f.level_heights(s.at), was + float(Levelling.cfg.nudge))
	check(is_equal_approx(float(s.pad_y), most), "the piazza is at %.2f m and not at %.2f" % [s.pad_y, most])
	await m.play("play_test")._in_key(KEY_ESCAPE)
	await _settle()


## Every flight: {"name", "top", "out" (the way down), "long", "half", "y" (over the top step)}
func flights() -> Array:
	var out := []
	for s in f.services:
		for st in f.pad_stairs(s):
			var d: Vector2 = ((st[0] as Vector2) - (st[2] as Vector2)).normalized()
			out.append({"name": "piazza %s at %s" % [str((s.at as Vector2).round()), str((st[2] as Vector2).snapped(Vector2(0.1, 0.1)))], "top": st[2], "out": d, "long": (st[0] as Vector2).distance_to(st[2]) - 0.4, "half": float(Levelling.cfg.step_width) * 0.5, "y": float(s.pad_y)})
		var runs := []
		if str(s.kind) == "quay":
			for w in f.quays().ways(s):
				if str(w.kind) == "steps":
					out.append({"name": "quay steps at %s" % str((w.top as Vector2).snapped(Vector2(0.1, 0.1))), "top": w.top, "out": w["in"], "long": float(w.long), "half": float(w.half), "y": float(w.y)})
			runs = f.quays().doors(s).map(func(e): return e[2])
		elif str(s.kind) == "slipway" and f.ramp_joins_on():
			runs = [f._ramp_run(s)]
		for r in runs:
			if r.is_empty() or int(r.get("steps", 0)) < 1:
				continue
			var a := _along(r.line, float(r.steps_from))
			var b := _along(r.line, float(r.steps_to))
			if float(r.y2) > float(r.y0):
				var c := a
				a = b
				b = c
			out.append({"name": "stone way of the %s at %s" % [str(s.kind), str(a.snapped(Vector2(0.1, 0.1)))], "top": a, "out": (b - a).normalized(), "long": a.distance_to(b), "half": RampJoin.half_of(r), "y": maxf(float(r.y0), float(r.y2))})
	return out


func _along(line: PackedVector2Array, far: float) -> Vector2:
	for i in range(1, line.size()):
		var d: float = line[i].distance_to(line[i - 1])
		if far <= d:
			return line[i - 1].lerp(line[i], far / d)
		far -= d
	return line[-1]


## The level faces of everything drawn near the flights.
func _gather(all: Array) -> void:
	faces = []
	var boxes := []
	for F in all:
		var a: Vector2 = F.top - F.out
		var b: Vector2 = F.top + F.out * (F.long + 1.0)
		boxes.append(AABB(Vector3(a.x, F.y - 20.0, a.y), Vector3.ZERO).expand(Vector3(b.x, F.y + 0.6, b.y)).abs().grow(0.4))
	for n: MeshInstance3D in f.find_children("*", "MeshInstance3D", true, false):
		if n.mesh == null or not boxes.any(func(b): return b.intersects(n.global_transform * n.get_aabb())):
			continue
		for k in n.mesh.get_surface_count():
			var A := n.mesh.surface_get_arrays(k)
			if A.is_empty():
				continue
			var V: PackedVector3Array = A[Mesh.ARRAY_VERTEX]
			var I: PackedInt32Array = A[Mesh.ARRAY_INDEX] if A[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(V.size()))
			for t in range(0, I.size() - 2, 3):
				var q := [n.global_transform * V[I[t]], n.global_transform * V[I[t + 1]], n.global_transform * V[I[t + 2]]]
				if absf(((q[1] - q[0]).cross(q[2] - q[0]) as Vector3).normalized().y) < 0.7:
					continue
				var bb := AABB(q[0], Vector3.ZERO).expand(q[1]).expand(q[2])
				if boxes.any(func(b): return b.intersects(bb.grow(0.01))):
					faces.append([q[0], q[1], q[2], bb])


## The height of the highest thing drawn at a spot, up to a step over `top` (tables and the like stand higher).
func drawn(p: Vector2, top: float) -> float:
	var best := PlotField.height_raw(p.x, p.y)
	for t in faces:
		var bb: AABB = t[3]
		if p.x < bb.position.x or p.x > bb.end.x or p.y < bb.position.z or p.y > bb.end.z:
			continue
		var h = Geometry3D.ray_intersects_triangle(Vector3(p.x, top + 0.2, p.y), Vector3.DOWN, t[0], t[1], t[2])
		if h != null:
			best = maxf(best, h.y)
	return best


func _walk_all(when: String) -> void:
	var all := flights()
	_gather(all)
	print("Steps, %s: %d flights, %d people and mules out in a day" % [when, all.size(), f.movers.trips.size()])
	for F in all:
		var worst := 0.0
		var x := 0.05
		while x < F.long:
			var p: Vector2 = F.top + F.out * x
			var y: float = f.walk_y(p)
			var d := drawn(p, y)                                    # what is drawn just over or anywhere under them ...
			d = maxf(d, drawn(p, F.y - floorf(x / 0.32) * 0.18))    # ... and over them, if they walk through it
			if absf(y - d) > absf(worst):
				worst = y - d
			if QA.has("long"):
				print("    %.2f m down: drawn %.2f, walked %.2f" % [x, d, y])
			x += 0.3
		# and those whose way goes over it
		var ways := {}
		var off := 0.0
		var jump := 0.0
		for t in f.movers.trips:
			if ways.has(hash(t.path)):
				continue
			var T := {"path": t.path, "cum": t.cum, "ys": t.ys, "treads": t.get("treads", []), "len": t.len, "speed": 1.0, "start": 0.0, "stay": 0.0}
			var was := NAN
			for k in int(float(t.len) / 0.05):
				var w := Movers.where(T, k * 0.05)
				var on: Vector2 = (w.at as Vector2) - F.top
				var u := on.dot(F.out)
				if u < 0.0 or u > F.long or absf(on.dot((F.out as Vector2).orthogonal())) > F.half - 0.1:
					was = NAN
					continue
				ways[hash(t.path)] = true
				off = maxf(off, absf(float(w.y) - drawn(w.at, maxf(F.y - floorf(u / 0.32) * 0.18, float(w.y)))))
				if not is_nan(was):
					jump = maxf(jump, absf(float(w.y) - was))
				was = w.y
		print("  %s: from %.2f m, %.1f m long: walked and drawn differ by %.2f m at most; %d ways go over it, never more than %.2f m off, %.2f m in 5 cm" % [F.name, F.y, F.long, worst, ways.size(), off, jump])
		check(absf(worst) < 0.06, "%s: the height to walk at is %.2f m from the drawn step" % [F.name, worst])
		check(off < 0.17, "%s: somebody is %.2f m off the step under them" % [F.name, off])


func _pictures() -> void:
	var F: Dictionary = flights()[0]
	print("Steps: pictures of ", F.name)
	# two people on it, one near the middle and one near the foot, and for a view that ends in ",mule" a mule half way (where only mules go
	# that way, somebody walks as the mule does)
	var sets := {"people": [0.42, 0.84], "mule": [0.5]}
	var on := {"people": [], "mule": []}
	var now := float(Coin.cfg.rent.every_seconds) * 0.3
	for kind: String in sets:
		for part: float in sets[kind]:
			var got := {}
			for t in f.movers.trips:
				if (kind == "mule" and t.kind != "mule") or t.kind == "cart" or on[kind].any(func(o): return o.path == t.path and o.look == t.look):
					continue
				var T := {"path": t.path, "cum": t.cum, "ys": t.ys, "treads": t.get("treads", []), "len": t.len, "speed": 1.0, "start": 0.0, "stay": 0.0}
				for k in range(1, int(float(t.len) * 2.0 / 0.05)):
					var w := Movers.where(T, k * 0.05)
					var d: Vector2 = (w.at as Vector2) - F.top
					if absf(d.dot(F.out) - F.long * part) < 0.05 and absf(d.dot((F.out as Vector2).orthogonal())) < 0.8 and (w.dir as Vector2).dot(F.out) > 0.5:
						got = t.duplicate()
						got.kind = kind
						got.start = now - k * 0.05 / float(t.speed) - (float(t.stay) if bool(w.back) else 0.0)   # (they set out so that they are there now)
						got.end = now + 600.0
						on[kind].append(got)
						print("  %s %.1f m down the flight, at %.2f m" % [kind, F.long * part, w.y])
						break
				if not got.is_empty():
					break
	QA.prep(m, float(QA.arg("hour", "11.5")))
	Engine.time_scale = 0.0
	m.get_viewport().disable_3d = false
	var mid: Vector2 = F.top + F.out * F.long * 0.5
	var n := 0
	for a in OS.get_cmdline_user_args():
		if not a.begins_with("--view="):
			continue
		var b := a.trim_prefix("--view=").split(",")
		f.movers.trips = on["mule" if a.ends_with(",mule") else "people"]
		QA.look(m, Vector3(mid.x, F.y - 0.4, mid.y), float(b[0]), float(b[1]), float(b[2]))
		for i in 3:
			Coin.clock = now
			await m.get_tree().process_frame
		for i in 4:
			Coin.clock = now
			await QA.snap(m, "%s/%s-%d.jpg" % [QA.arg("out"), QA.arg("name", "steps"), n] if i == 3 else "", 1)
		n += 1
