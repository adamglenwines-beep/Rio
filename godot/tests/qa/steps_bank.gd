extends RefCounted
## KA3 piece 4: is everything sound where the hill is cut away beside steps and lanes (scripts/steps_bank.gd)? Lines begin with "Bank".
##   --play --plotdraw --askplots --qa=res://tests/qa/steps_bank.gd --qasave=late      (without a window; about a minute)
## 1. over every square cut away for a bank or a flight something is drawn   2. no bank lies over a tread   3. nothing that grows or lies about stands on cut ground
## 4. a terrace wall built beside a lane and pulled down again leaves the banks as they were; one that would stand on a bank is refused
## 5. a road drawn across a terrace wall: 1 to 3 again, and taken away nothing is left of it
const QA := preload("res://tests/qa/qa.gd")
const Walls := preload("res://tests/qa/player_terraces.gd")
var m
var f
var bad := 0


func say(ok: bool, words: String) -> void:
	bad += 0 if ok else 1
	print("Bank %s: %s" % ["ok   " if ok else "WRONG", words])


func frames(n: int) -> void:
	for i in n:
		await m.get_tree().process_frame


func run(m_) -> void:
	m = m_
	f = m.field
	await frames(12)
	m.get_viewport().disable_3d = true
	f.finish_steps()
	await frames(6)
	var b = f.banks
	var rows := 0
	var beside := 0
	for k in b.recs:
		for r in b.recs[k].runs:
			rows += r.size()
			beside += r.filter(func(a): return a.st).size()
	print("Bank: %d rows, %d of them beside steps, on %d squares" % [rows, beside, b._grid.size()])
	_covered()
	_treads()
	await _growing()
	await _terrace()
	await _road()
	print("Bank: %s" % ("PASS" if bad == 0 else "FAIL, %d wrong" % bad))
	m.get_tree().quit()


func _covered() -> void:
	var T := {}                                                # half metre squares -> triangles of what is drawn there
	var stack: Array = [f]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		stack.append_array(n.get_children())
		if n is MeshInstance3D and n.mesh != null and n.is_visible_in_tree():
			var F: PackedVector3Array = n.mesh.get_faces()
			var X: Transform3D = n.global_transform
			for i in range(0, F.size(), 3):
				var t := []
				var box := Rect2()
				for q in 3:
					var v := X * F[i + q]
					t.append(Vector2(v.x, v.z))
					box = Rect2(t[0], Vector2.ZERO) if q == 0 else box.expand(t[q])
				if box.size.x > 12.0 or box.size.y > 12.0:
					continue
				for ix in range(floori(box.position.x * 2.0), floori(box.end.x * 2.0) + 1):
					for iz in range(floori(box.position.y * 2.0), floori(box.end.y * 2.0) + 1):
						T.get_or_add(Vector2i(ix, iz), []).append(t)
	var mr: Rect2 = f.maps_rect()
	var wide := int(mr.size.x / f.CUT_CELL)
	var look := []
	for k in f.banks.recs:
		var r = f.banks.recs[k]
		if not r.runs.is_empty():
			look.append([r.gone, r.runs[0][0].e, "bank"])
	for F in f.meets().flights_of():
		if F.kind in ["piazza steps", "quay steps", "way"]:
			look.append([f.banks._flights.get(f.banks._flight_key(F), PackedInt32Array()), F.top, F.kind])
	var all := 0
	var bare := []
	for e in look:
		var sh: Vector2 = f.map_spot(e[1]) - e[1]
		for c in e[0]:
			all += 1
			var p := Vector2((c % wide + 0.5) * f.CUT_CELL, (c / wide + 0.5) * f.CUT_CELL) + mr.position - sh
			var hit := false
			for t in T.get(Vector2i(floori(p.x * 2.0), floori(p.y * 2.0)), []):
				if Geometry2D.point_is_inside_triangle(p, t[0], t[1], t[2]) or Geometry2D.point_is_inside_triangle(p + Vector2(0.013, 0.007), t[0], t[1], t[2]):      # (a spot right on the line between two triangles is in neither)
					hit = true
					break
			if not hit:
				bare.append("%s %.1f,%.1f" % [e[2], p.x, p.y])
	say(bare.is_empty(), "%d squares cut away for banks and flights, with nothing drawn over them %d %s" % [all, bare.size(), bare.slice(0, 12)])


func _treads() -> void:
	var over := 0
	var most := 0.0
	for k in f.banks.recs:
		for r in f.banks.recs[k].runs:
			for a in r:
				if a.st:
					var y := _lane_y(int(a.no) / 2, a.e)
					var lies: float = f.banks.height(a, -0.05) - y - 0.05
					most = maxf(most, lies)
					over += 1 if lies > 0.03 else 0
					if lies > 0.03:
						print("Bank:   %.2f m at %.1f,%.1f, the hill %.2f m over it" % [lies, a.e.x, a.e.y, a.over])
	say(over == 0, "banks over a tread: %d (the most %.2f m over the line of the steps)" % [over, most])


## The line of a lane's floor at its edge there (between its points too).
func _lane_y(li: int, e: Vector2) -> float:
	var pts: PackedVector2Array = f.plots.lines[li].pts
	var best := INF
	var y := 0.0
	for i in pts.size() - 1:
		var u := clampf((e - pts[i]).dot(pts[i + 1] - pts[i]) / maxf(pts[i].distance_squared_to(pts[i + 1]), 0.0001), 0.0, 1.0)
		var d := pts[i].lerp(pts[i + 1], u).distance_to(e)
		if d < best:
			best = d
			y = lerpf(f.lane_ys[li][i], f.lane_ys[li][i + 1], u)
	return y


func _growing() -> void:
	var cover = m.hill_grass.cover
	cover.replant()
	await frames(4)
	var mr: Rect2 = f.maps_rect()
	var wide := int(mr.size.x / f.CUT_CELL)
	var on := {}
	var some := []
	for whose in [cover, f.trees, m.hill_grass]:
		if whose == null:
			continue
		var stack: Array = [whose]
		while not stack.is_empty():
			var n: Node = stack.pop_back()
			stack.append_array(n.get_children())
			if not (n is MultiMeshInstance3D) or n.multimesh == null or not n.is_visible_in_tree():
				continue
			for i in n.multimesh.instance_count:
				var o: Vector3 = n.global_transform * n.multimesh.get_instance_transform(i).origin
				var p := Vector2(o.x, o.z)
				var up: float = f.banks.at(p)
				if is_nan(up) or not mr.has_point(f.map_spot(p)):
					continue
				var q: Vector2 = (f.map_spot(p) - mr.position) / f.CUT_CELL
				if f.cut[int(q.y) * wide + int(q.x)] != 0 and o.y - up > 0.06:
					on[whose.name] = on.get(whose.name, 0) + 1
					some.append("%s %.1f,%.1f %.2f m up" % [whose.name, p.x, p.y, o.y - up])
	say(some.is_empty(), "plants, stones and trees in the air over a bank: %d %s" % [some.size(), some.slice(0, 8)])


func _state() -> int:
	var all := []
	for k in f.banks.recs:
		var r = f.banks.recs[k]
		all.append(hash([r.cells, r.ys, r.gone]))
	all.sort()
	return hash([all, f.cut])


func _calm() -> void:
	for i in 400:
		await m.get_tree().process_frame
		if not m.terraces.busy() and f._steps.is_empty():
			break
	f.finish_steps()
	await frames(3)


func _terrace() -> void:
	if m.terraces == null:
		return
	var before := _state()
	var runs := []
	for k in f.banks.recs:
		for r in f.banks.recs[k].runs:
			if r.size() > 4:
				runs.append(r)
	var on := 0
	for r in runs:                                             # may a wall stand on a bank?
		var a = r[r.size() / 2]
		if Terraces.town_stop(f, a.e, 30.0).call(a.e + a.n * float(a.w) * 0.7) == "":
			on += 1
	say(on == 0, "banks a terrace wall could be built on: %d of %d" % [on, runs.size()])
	var w := {}
	var at := Vector2.ZERO
	for r in runs:
		var a = r[r.size() / 2]
		for d: float in [0.6, 1.2, 1.8, 2.6]:
			at = a.e + a.n * (float(a.w) + d)
			if w.is_empty():
				w = Walls.build(f, at, 14.0)
	if w.is_empty():
		print("Bank: no place for a terrace wall beside a bank in this town: not tried")
		return
	await _calm()
	var with := _state()
	print("Bank: a terrace wall of %.1f m at %.1f,%.1f changes the banks: %s" % [w.len, at.x, at.y, with != before])
	_covered()
	Terraces.remove(int(w.id))
	await _calm()
	say(_state() == before, "the wall pulled down: the same banks and the same cut ground as before")


func _road() -> void:
	var R = preload("res://tests/qa/redraw.gd").new()
	R.m = m
	R.f = f
	var lane: Array = R._free_lane()
	if lane.is_empty():
		print("Bank: no room for a new road in this town: not tried")
		return
	var w := {}
	for t in range(4, 16):
		if w.is_empty():
			w = Walls.build(f, (lane[0] as Vector2).lerp(lane[2], t / 19.0), 14.0)
	f.set_tool("draw")                                         # laid and taken away once beforehand: a small gap that the road shuts in beside a quay is paved, and stays (KA4)
	f.drawing = lane.duplicate()
	f.finish_path()
	await _calm()
	f.plots.remove_path(f.plots.paths.size() - 1)
	f.refresh()
	await _calm()
	var before := _state()
	print("Bank: a road from %.1f,%.1f to %.1f,%.1f, over a terrace wall: %s" % [lane[0].x, lane[0].y, lane[2].x, lane[2].y, not w.is_empty()])
	f.set_tool("draw")
	f.drawing = lane
	f.finish_path()
	await _calm()
	say(_state() != before, "the new road has the hill cut away beside it")
	_covered()
	_treads()
	await _growing()
	f.plots.remove_path(f.plots.paths.size() - 1)
	f.refresh()
	await _calm()
	say(_state() == before, "the road taken away: the same banks and the same cut ground as before it")
	if not w.is_empty():
		Terraces.remove(int(w.id))
		await _calm()
