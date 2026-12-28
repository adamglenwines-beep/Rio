extends RefCounted
## KA3: can one look under the ground anywhere that things to walk on meet? The hill is cut away under pavings, lanes and beside steps; wherever nothing is drawn in such a cut, one sees
## a dark blue hole. From eight sides and from above, looks go down on every meeting place as the player's eye does; one that passes through cut ground and meets nothing
## within a short way under it is a hole.   --qasave=<slot>  --near=x,z,far (one spot only)  --all (every cut square's surroundings, not only the meeting places)
## Needs a window (the stones cannot be read without one): the quick one will do. Prints "Under: PASS" or the spots.
const QA := preload("res://tests/qa/qa.gd")
const STEP := 0.09                         # between two looks
const DEEP := 3.6                          # so far under the ground's surface something must be met
const PATCH := 4                           # so many looks side by side make a hole one sees

var f: PlotField
var tm := {}                               # 8 m square -> TriangleMesh
var faces := {}
var home := {}                             # quarter metre squares a house stands on (its walls are kits, not looked at)
var thin := {}                             # and for each of its triangles: is it seen from its front only?


func run(m) -> void:
	m.get_viewport().disable_3d = true
	for i in 10:
		await m.get_tree().process_frame
	f = m.field
	f.finish_steps()
	for i in 6:
		await m.get_tree().process_frame
	_gather()
	for h in f.plots.houses:
		for q: PackedVector2Array in Geometry2D.offset_polygon(PackedVector2Array(h.poly), 0.3):
			var box := Quay.box_of(q)
			for ix in range(floori(box.position.x * 4.0), ceili(box.end.x * 4.0)):
				for iz in range(floori(box.position.y * 4.0), ceili(box.end.y * 4.0)):
					if Geometry2D.is_point_in_polygon((Vector2(ix, iz) + Vector2(0.5, 0.5)) * 0.25, q):
						home[Vector2i(ix, iz)] = true
	var spots := []
	if QA.arg("near") != "":
		var b := QA.arg("near").split_floats(",")
		spots = [[Vector2(b[0], b[1]), b[2]]]
	else:
		var M = f.meets()
		for g in M.openings():
			spots.append([g.at, 3.2])
		for F in M.flights_of():
			spots.append([(F.top as Vector2) + (F.way as Vector2) * float(F.long), 2.6])
			spots.append([F.top, 2.6])
		for n in M.surf.size():
			if M.surf[n].has("firm"):
				var ring: PackedVector2Array = M.surf[n].ring
				for k in ring.size():
					spots.append([ring[k], 2.2])
			elif M.surf[n].k == "lane":
				var L: PackedVector2Array = f.plots.lines[M.surf[n].li].pts
				for k in range(0, L.size(), 6):
					spots.append([L[k], 2.4])
	var done := {}                                             # so that no square of ground is looked at twice
	var cells := {}
	for e in spots:
		var r: float = e[1]
		for ix in range(floori((e[0].x - r) / STEP), ceili((e[0].x + r) / STEP)):
			for iz in range(floori((e[0].y - r) / STEP), ceili((e[0].y + r) / STEP)):
				cells[Vector2i(ix, iz)] = true
	var ways := [Vector3(0, -1, 0)]
	for k in 8:
		var a := TAU * k / 8.0
		ways.append(Vector3(cos(a), -tan(deg_to_rad(42.0)), sin(a)).normalized())
	var t0 := Time.get_ticks_msec()
	var holes := {}                                             # [way] -> cells
	for c: Vector2i in cells:
		var p := (Vector2(c) + Vector2(0.5, 0.5)) * STEP
		if _home(p) or not _cut(p):                            # the look goes into the ground here: only where it is cut away
			continue
		var y: float = DrawnGround.at(p).x
		for w in ways.size():
			if _hole(Vector3(p.x, y, p.y), ways[w]):
				holes.get_or_add(w, {})[c] = true
	var out := []                                              # patches of them
	for w in holes:
		var H: Dictionary = holes[w]
		while not H.is_empty():
			var first: Vector2i = H.keys()[0]
			var todo := [first]
			H.erase(first)
			var mid := Vector2.ZERO
			var n := 0
			while not todo.is_empty():
				var c: Vector2i = todo.pop_back()
				mid += (Vector2(c) + Vector2(0.5, 0.5)) * STEP
				n += 1
				for dx in [-1, 0, 1]:
					for dz in [-1, 0, 1]:
						var d := c + Vector2i(dx, dz)
						if H.has(d):
							H.erase(d)
							todo.append(d)
			if n >= PATCH:
				out.append([mid / n, n, w])
	out.sort_custom(func(a, b): return a[1] > b[1])
	var places := []
	for o in out:
		var was: Array = places.filter(func(q): return (q[0] as Vector2).distance_to(o[0]) < 1.0)
		if was.is_empty():
			places.append([o[0], o[1], [o[2]]])
		else:
			was[0][2].append(o[2])
	print("Under: %d squares looked at in %d ms, %d places where one looks under the ground" % [cells.size(), Time.get_ticks_msec() - t0, places.size()])
	for q in places:
		print("Under   at %.2f, %.2f: %.2f m2, seen from %s" % [q[0].x, q[0].y, q[1] * STEP * STEP, ", ".join(q[2].map(func(w): return "above" if w == 0 else "%d" % ((w - 1) * 45)))])
	print("Under: ", "PASS" if places.is_empty() else "%d to look at" % places.size())
	OS.kill(OS.get_process_id())


## The look comes down along w and reaches the ground's surface at p, where that is cut away.
func _hole(p: Vector3, w: Vector3) -> bool:
	var far := 9.0
	var back := 0.25
	while w.y > -0.99 and back < 9.0:                           # (past a house one does not see)
		if _home(Vector2(p.x - w.x * back, p.z - w.z * back)):
			return false
		back += 0.3
	var from := p - w * far
	back = 0.25
	while w.y > -0.99 and back < DEEP:                          # (and further on it ends at a house's own wall)
		if _home(Vector2(p.x + w.x * back, p.z + w.z * back)):
			return false
		back += 0.3
	var hit := _first(from, w, far + DEEP / absf(w.y))
	if hit >= 0.0:
		return false
	var u := 0.6                                               # (and before that the hill itself did not stand in the way)
	while u < 6.0 and w.y > -0.99:
		var q := p - w * u
		if DrawnGround.at(Vector2(q.x, q.z)).x > q.y + 0.02 and not _cut(Vector2(q.x, q.z)):
			return false
		u += 0.6
	return true


func _home(p: Vector2) -> bool:
	return home.has(Vector2i(floori(p.x * 4.0), floori(p.y * 4.0)))


func _first(from: Vector3, w: Vector3, long: float) -> float:
	var seen := {}
	var u := 0.0
	var best := INF
	while u < long + 0.5:                                       # every 8 m square the look passes
		var q := from + w * u
		var k := Vector2i(floori(q.x / 8.0), floori(q.z / 8.0))
		if not seen.has(k):
			seen[k] = true
			if tm.has(k):
				var at := from
				for turn in 12:
					var h: Dictionary = (tm[k] as TriangleMesh).intersect_ray(at, w)
					if h.is_empty():
						break
					if thin[k][h.face_index] == 1:                  # (its back is not drawn: one looks through it)
						var i: int = h.face_index * 3
						var P: PackedVector3Array = faces[k]
						if (P[i + 1] - P[i]).cross(P[i + 2] - P[i]).dot(w) < 0.0:
							at = (h.position as Vector3) + w * 0.002
							continue
					best = minf(best, from.distance_to(h.position))
					break
		u += 1.0
	return best if best <= long else -1.0


func _cut(p: Vector2) -> bool:
	var mr := f.maps_rect()
	var s := f.map_spot(p)
	if is_inf(s.x):
		return false
	var cx := int(mr.size.x / PlotField.CUT_CELL)
	var c := int((s.y - mr.position.y) / PlotField.CUT_CELL) * cx + int((s.x - mr.position.x) / PlotField.CUT_CELL)
	return c >= 0 and c < f.cut.size() and f.cut[c] > 0


func _gather() -> void:
	var cube := (BoxMesh.new() as BoxMesh).get_faces()
	var todo: Array = [f]
	while not todo.is_empty():
		var n: Node = todo.pop_back()
		if n is Node3D and not (n as Node3D).visible:
			continue
		todo.append_array(n.get_children())
		if n is GeometryInstance3D and n.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
			continue
		if n is MultiMeshInstance3D and n.multimesh != null and n.multimesh.mesh != null and n.multimesh.mesh in StoneWall.meshes():
			for i in n.multimesh.instance_count:
				_take(cube, n.global_transform * n.multimesh.get_instance_transform(i), false)
		elif n is MeshInstance3D and n.mesh is ArrayMesh:
			for s in n.mesh.get_surface_count():
				if n.mesh.surface_get_primitive_type(s) != Mesh.PRIMITIVE_TRIANGLES:
					continue
				var A: Array = n.mesh.surface_get_arrays(s)
				var v: PackedVector3Array = A[Mesh.ARRAY_VERTEX]
				if A[Mesh.ARRAY_INDEX] != null:
					var w := PackedVector3Array()
					for i in A[Mesh.ARRAY_INDEX]:
						w.append(v[i])
					v = w
				var mt: Material = n.get_active_material(s)
				var one: bool = mt == null or mt is BaseMaterial3D and mt.cull_mode == BaseMaterial3D.CULL_BACK or mt is ShaderMaterial and mt.shader != null and not mt.shader.code.contains("cull_disabled")
				_take(v, n.global_transform, one)
	for k in faces:
		var t := TriangleMesh.new()
		t.create_from_faces(faces[k])
		tm[k] = t


func _take(F: PackedVector3Array, X: Transform3D, one: bool) -> void:
	for i in range(0, F.size(), 3):
		var a := X * F[i]
		var b := X * F[i + 1]
		var c := X * F[i + 2]
		var x0 := floori(minf(a.x, minf(b.x, c.x)) / 8.0)
		var x1 := floori(maxf(a.x, maxf(b.x, c.x)) / 8.0)
		var z0 := floori(minf(a.z, minf(b.z, c.z)) / 8.0)
		var z1 := floori(maxf(a.z, maxf(b.z, c.z)) / 8.0)
		if x1 - x0 > 20 or z1 - z0 > 20:
			continue
		for x in range(x0, x1 + 1):
			for z in range(z0, z1 + 1):
				var k := Vector2i(x, z)
				var P: PackedVector3Array = faces.get_or_add(k, PackedVector3Array())
				P.append(a)
				P.append(b)
				P.append(c)
				faces[k] = P
				var T: PackedByteArray = thin.get_or_add(k, PackedByteArray())
				T.append(int(one))
				thin[k] = T
