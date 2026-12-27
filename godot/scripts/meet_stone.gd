extends RefCounted
## KA3 (27 Dec 2026): what belongs to neither side where two things people walk on meet: the block at each corner of an opening, a pier's landing in the
## town's own stone with one straight row of caps at its first plank, and the sum that cuts a floor along another's outline. Drawing only; where things meet
## is scripts/meets.gd, the numbers are in data/meets.json. Used by preload.

const Meets := preload("res://scripts/meets.gd")


## One squared block on which the walls end that come together at a corner of an opening. spot = the corner, along = the way along the edge away from the
## opening (the block stands beside it, never in it), y0 = the ground there, y1 = the top of the caps.
static func block(sw: StoneWall, spot: Vector2, along: Vector2, y0: float, y1: float, tint: Color, in_ := Vector2.ZERO) -> void:
	Meets.ready()
	var S: Array = Meets.cfg.block
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([spot.snapped(Vector2(0.05, 0.05)), "block"])
	var out := along.orthogonal()
	var at := spot + along * (float(S[0]) * 0.5 - 0.02) + in_
	var top := y1 + float(Meets.cfg.block_over)
	var low := minf(y0 - 0.25, top - 0.4)
	var parts := maxi(1, ceili((top - low) / 0.5))
	var was := sw.what
	sw.what = QuayLaying.CAP
	for k in parts:
		var a := lerpf(low, top, float(k) / parts)
		var b := lerpf(low, top, float(k + 1) / parts)
		var last := k == parts - 1
		var turn := deg_to_rad(rng.randf_range(-1.5, 1.5))
		var size := Vector3(float(S[0]) - (0.0 if last else 0.05), b - a - 0.012, float(S[1]) - (0.0 if last else 0.05))
		sw._put(rng, Vector3(at.x, (a + b) * 0.5, at.y), Vector3(along.x, 0, along.y).rotated(Vector3.UP, turn), Vector3.UP, Vector3(out.x, 0, out.y).rotated(Vector3.UP, turn), size, sw._colour(rng, tint, 1.06), 1.0)
	sw.what = was


## The landing of a pier (P = its surface in the record): the paving goes on from what lies behind it to its first plank, and one straight row of caps lies there.
## ground(Vector2) = the land's height. `root` lies at the origin.
static func landing(root: Node3D, R: Meets, n: int, ground: Callable, tint: Color, floor_mat: Material) -> void:
	var P: Dictionary = R.surf[n]
	if float(P.land) <= 0.0:
		return
	LaneStone.ready()
	var out: Vector2 = P.dir
	var side := out.orthogonal()
	var half := float(P.half)
	var first: Vector2 = P.first
	var y := float(P.y) - float(Meets.cfg.quay_floor) + 0.05
	var sw := StoneWall.new(hash([first.snapped(Vector2(0.01, 0.01)), "landing"]))
	sw.by_place = true
	sw.few = 4
	var mb := MeshBuilder.new()
	var deep := float(Meets.cfg.row_deep)
	var q := PackedVector2Array([first + side * half, first - side * half, first - side * half - out * float(P.land), first + side * half - out * float(P.land)])
	if float(P.land) > deep + 0.15:                            # what is not paved yet between the two
		var left := [q]
		for sd: float in [1.0, -1.0]:                            # and a narrow gap on either side of it, where paving goes on beyond
			var u := 0.0
			while u < float(P.land):
				var p := first + side * half * sd - out * (u + 0.1)
				if R.at(p + side * sd * 0.06, n).is_empty() and not R.at(p + side * sd * 0.5, n).is_empty():
					left.append(PackedVector2Array([p + out * 0.1 - side * sd * 0.03, p - out * 0.1 - side * sd * 0.03, p - out * 0.1 + side * sd * 0.5, p + out * 0.1 + side * sd * 0.5]))
					if Geometry2D.is_polygon_clockwise(left[-1]):
						(left[-1] as PackedVector2Array).reverse()
				u += 0.2
		var y2 := NAN
		for m in R.surf.size():
			var S: Dictionary = R.surf[m]
			if S.has("firm") and (S.box as Rect2).grow(0.5).intersects(P.box):
				left = cut_all(left, S.poly)
				if is_nan(y2):
					y2 = R.lane_y(m) + 0.05
			elif S.k == "lane":
				var L: Dictionary = R.f.plots.lines[S.li]
				for i in L.pts.size() - 1:
					if (L.pts[i] as Vector2).distance_to(first) < 6.0:
						var hw: float = R.f.plots.half_w
						left = cut_all(left, PackedVector2Array([L.pts[i] + L.nrm[i] * hw, L.pts[i] - L.nrm[i] * hw, L.pts[i + 1] - L.nrm[i + 1] * hw, L.pts[i + 1] + L.nrm[i + 1] * hw]))
		if is_nan(y2):
			var h := R.at(first - out * (float(P.land) - 0.05), n)
			y2 = R.y_of(h[0], first - out * float(P.land), h[1]) + 0.05 if not h.is_empty() else y
		var y_at := func(p: Vector2) -> float: return lerpf(y, y2, clampf((first - p).dot(out) / float(P.land), 0.0, 1.0))
		for p: PackedVector2Array in left:
			var t := Geometry2D.triangulate_polygon(p)
			for i in range(0, t.size(), 3):
				var A := p[t[i]]
				var B := p[t[i + 1]]
				var C := p[t[i + 2]]
				mb.tri("floor", Vector3(A.x, y_at.call(A), A.y), Vector3(B.x, y_at.call(B), B.y), Vector3(C.x, y_at.call(C), C.y), Vector3.UP)
		for sd: float in [1.0, -1.0]:                            # its open sides
			var line := PackedVector2Array()
			var bot := PackedFloat32Array()
			var top := PackedFloat32Array()
			var u := 0.0
			while u <= float(P.land) + 0.01:
				var p := first + side * half * sd - out * u
				if not R.at(p + side * sd * 0.2, n).is_empty() or not R.at(p - side * sd * 0.1, n).is_empty():
					break
				line.append(p)
				bot.append(minf(float(ground.call(p + side * sd * 0.3)), y) - 0.35)
				top.append(y_at.call(p))
				u += 0.2
			if line.size() > 2:
				var face := 1.0 if Vector2((-out).y, -(-out).x).dot(side * sd) > 0.0 else -1.0
				sw.wall(line, bot, top, face, tint, true, 0.34, Callable(), 0.3)
	sw.row(first + side * half, first - side * half, y + 0.012, out, tint, deep, 0.3, [0.42, 0.8], [0.01, 0.006], 0, 0.03)
	var mi := MeshInstance3D.new()
	mi.name = "Landing"
	mi.mesh = mb.commit({"floor": floor_mat})
	root.add_child(mi)
	var row := Node3D.new()
	row.name = "PierRow"
	root.add_child(row)
	sw.commit(row)


## Along a side of lane li that is open to a piazza or quay: where the two floors differ by a few fingers the lane's paving runs out on to the other one in a flat slope,
## and where a sliver is left between them it reaches across. S = what the side does along each piece (field_drawing._edge_codes), mat(i) = the paving of piece i.
static func seam(mb: MeshBuilder, R: Meets, li: int, S: Array, sd: float, mat: Callable) -> void:
	var L: Dictionary = R.f.plots.lines[li]
	var me := R.number(li)
	var hw: float = R.f.plots.half_w
	var flat := float(Meets.cfg.seam_flat)
	for i in S.size():
		for e: Array in S[i]:
			if e[2] != Meets.OPEN or e[3] < 0:
				continue
			if R.surf[e[3]].k == "lane":                             # (a lane that goes down from here: a lip, so that nothing shows between its first step and this edge)
				_lip(mb, R, li, i, e, sd, mat)
				continue
			var pier: bool = R.surf[e[3]].k == "pier"
			if not R.surf[e[3]].has("firm") and not pier:
				continue
			var P: PackedVector2Array = R.surf[e[3]].poly
			var on := R.lane_y(e[3]) if not pier else float(R.surf[e[3]].y) - float(Meets.cfg.quay_floor)
			var p := []
			var n := []
			var y := []
			var w := []
			var need := false
			for u: float in [e[0], e[1]]:
				var c: Vector2 = (L.pts[i] as Vector2).lerp(L.pts[i + 1], u)
				var way: Vector2 = (L.nrm[i] as Vector2).lerp(L.nrm[i + 1], u) * sd
				var q := c + way * hw
				var h := R.y_of(me, q, i)
				var hole := 0.0
				for far: float in [0.03, 0.12, 0.24, 0.4, 0.6, 0.8, 1.0]:
					if not Geometry2D.is_point_in_polygon(q + way * far, P):
						hole = far
				if hole >= 1.0:                                    # (it is not there: the ring's own corner)
					hole = 0.0
				if absf(h - on) > flat or hole > 0.0:
					need = true
				p.append(q)
				n.append(way)
				y.append(h)
				w.append(clampf(absf(h - on) * float(Meets.cfg.seam_slope), hole + 0.22, 1.1))
			if not need or R.hidden(li, (p[0] + p[1]) * 0.5 - (n[0] as Vector2) * 0.05, (y[0] + y[1]) * 0.5):
				continue
			var a := []
			for k in 2:
				var low: Vector2 = p[k] + n[k] * w[k]
				var hi: Vector2 = p[k] - n[k] * 0.02
				if y[k] < on - flat:                                # (the other one is higher: up to its edge)
					hi = p[k] - n[k] * w[k]
					low = p[k] + n[k] * 0.02
					a.append([_v(hi, y[k] + 0.052), _v(low, on + 0.05)])
				else:
					a.append([_v(hi, y[k] + 0.05), _v(low, on + 0.045)])
			var up := (a[1][0] - a[0][0] as Vector3).cross(a[0][1] - a[0][0]).normalized()
			mb.quad(mat.call(i), a[0][0], a[1][0], a[1][1], a[0][1], up if up.y > 0.0 else -up)


static func _lip(mb: MeshBuilder, R: Meets, li: int, i: int, e: Array, sd: float, mat: Callable) -> void:
	var L: Dictionary = R.f.plots.lines[li]
	var a := []
	for u: float in [e[0], e[1]]:
		var way: Vector2 = (L.nrm[i] as Vector2).lerp(L.nrm[i + 1], u) * sd
		var q: Vector2 = (L.pts[i] as Vector2).lerp(L.pts[i + 1], u) + way * float(R.f.plots.half_w)
		var h := R.y_of(R.number(li), q, i)
		var low := R.y_of(e[3], q + way * 0.3)
		if h - low < float(Meets.cfg.seam_flat):
			return
		a.append([_v(q - way * 0.02, h + 0.05), _v(q + way * 0.3, low - 0.02)])
	if R.hidden(li, _flat((a[0][0] + a[1][0]) * 0.5), (a[0][0].y + a[1][0].y) * 0.5 - 0.05):
		return
	var up := (a[1][0] - a[0][0] as Vector3).cross(a[0][1] - a[0][0]).normalized()
	mb.quad(mat.call(i), a[0][0], a[1][0], a[1][1], a[0][1], up if up.y > 0.0 else -up)


## KA3 piece 5: where the edge of piazza n is open to a lane or a quay at its height, its slabs run out among the cobbles over seam_wide metres: its own paving once more over the other's
## floor, with holes (shaders/paving.gdshader, `seam`: UV.x = 0 at the edge, 1 where the last slab lies). Put into mb as "seam"; `off` = where its root stands.
static func runs_out(mb: MeshBuilder, R: Meets, n: int, off: Vector3) -> void:
	var wide := float(Meets.cfg.seam_wide)
	for E: Array in R.edges(n):
		var line: PackedVector2Array = E[0]
		var count: int = (E[1] as PackedInt32Array).size()
		var outs := PackedVector2Array()
		for i in count:
			var t := (line[(i + 1) % line.size()] - line[i]).normalized()
			var o := Vector2(t.y, -t.x)
			outs.append(o if not Geometry2D.is_point_in_polygon((line[i] + line[(i + 1) % line.size()]) * 0.5 + o * 0.15, R.surf[n].poly) else -o)
		for i in count:
			if E[1][i] != Meets.OPEN or E[2][i] < 0 or not (R.surf[E[2][i]].k in ["lane", "quay"]):
				continue
			var a := line[i]
			var b := line[(i + 1) % line.size()]
			var oa := _between(outs[posmod(i - 1, count)], outs[i])
			var ob := _between(outs[i], outs[(i + 1) % count])
			var cuts := maxi(1, ceili(a.distance_to(b) / 0.45))
			var rows := ceili(wide / 0.3)
			var P := []
			for k in cuts + 1:
				var u := float(k) / cuts
				var col := []
				for j in rows + 1:
					var d := wide * j / rows
					var p := a.lerp(b, u) + oa.lerp(ob, u) * d
					var h := R.at(p + oa.lerp(ob, u) * (0.03 if j == 0 else 0.0), n)
					var y := NAN
					if not h.is_empty() and R.surf[h[0]].k in ["lane", "quay"]:
						y = R.y_of(h[0], p, h[1]) if R.surf[h[0]].k == "lane" else R.lane_y(h[0])
						if absf(y - float(R.surf[n].y)) > 0.3:
							y = NAN
					col.append([p, y, float(j) / rows])
				P.append(col)
			for k in cuts:
				for j in rows:
					var q := [P[k][j], P[k + 1][j], P[k + 1][j + 1], P[k][j + 1]]
					if q.any(func(c): return is_nan(c[1])):
						continue
					var v := q.map(func(c): return Vector3(c[0].x, float(c[1]) + 0.058, c[0].y) - off)
					mb.quad("seam", v[0], v[1], v[2], v[3], Vector3.UP, Color.WHITE, q.map(func(c): return Vector2(maxf(c[2], 0.01), 0.0)))


static func _between(a: Vector2, b: Vector2) -> Vector2:
	var m := (a + b).normalized()
	return m / maxf(0.6, m.dot(a))


static func _flat(p: Vector3) -> Vector2:
	return Vector2(p.x, p.z)


static func _v(p: Vector2, y: float) -> Vector3:
	return Vector3(p.x, y, p.y)


static func cut_all(list: Array, by: PackedVector2Array) -> Array:
	var out := []
	for p: PackedVector2Array in list:
		for q: PackedVector2Array in Geometry2D.clip_polygons(p, by):
			if q.size() > 2 and not Geometry2D.is_polygon_clockwise(q):
				out.append(q)
	return out


## The triangles of `mat` put into mb since number `from` are cut along the outlines of what takes their place (Meets.covers): what lies inside goes.
static func cut_floor(mb: MeshBuilder, mat: String, from: int, R: Meets, li: int, lift := 0.05) -> void:
	var C := R.covers(li)
	if C.is_empty() or not mb.surf.has(mat):
		return
	var s: Dictionary = mb.surf[mat]
	var v: PackedVector3Array = s.v
	if from >= v.size():
		return
	var ov := v.slice(0, from)
	var n: PackedVector3Array = s.n
	var uv: PackedVector2Array = s.uv
	var c: PackedColorArray = s.c
	var on := n.slice(0, from)
	var ouv := uv.slice(0, from)
	var oc := c.slice(0, from)
	var changed := false
	for t in range(from, v.size(), 3):
		var a := Vector2(v[t].x, v[t].z)
		var b := Vector2(v[t + 1].x, v[t + 1].z)
		var d := Vector2(v[t + 2].x, v[t + 2].z)
		var box := Rect2(a, Vector2.ZERO).expand(b).expand(d)
		var left := [PackedVector2Array([a, b, d])]
		var hit := false
		for e: Array in C:
			if not (e[1] as Rect2).intersects(box):
				continue
			var some: Array = []
			for q: PackedVector2Array in left:
				some.append_array(Geometry2D.intersect_polygons(q, e[0]))
			if some.is_empty() or (some[0] as PackedVector2Array).size() < 3:
				continue
			var mid := Vector2.ZERO
			for p: Vector2 in some[0]:
				mid += p / (some[0] as PackedVector2Array).size()
			if not R._over(e, mid, _plane(v, t, mid) - lift):
				continue
			left = cut_all(left, e[0])
			hit = true
			if left.is_empty():
				break
		if not hit:
			for k in 3:
				ov.append(v[t + k])
				on.append(n[t + k])
				ouv.append(uv[t + k])
				oc.append(c[t + k])
			continue
		changed = true
		for p: PackedVector2Array in left:
			var T := Geometry2D.triangulate_polygon(p)
			for i in range(0, T.size(), 3):
				var w := [p[T[i]], p[T[i + 1]], p[T[i + 2]]]
				var area := (w[1] - w[0] as Vector2).cross(w[2] - w[0])
				if absf(area) < 0.00002:
					continue
				if area * (b - a).cross(d - a) < 0.0:
					w = [w[0], w[2], w[1]]
				for x: Vector2 in w:
					var B := _share(a, b, d, x)
					ov.append(v[t] * B.x + v[t + 1] * B.y + v[t + 2] * B.z)
					on.append(n[t])
					ouv.append(uv[t] * B.x + uv[t + 1] * B.y + uv[t + 2] * B.z)
					oc.append(c[t] * B.x + c[t + 1] * B.y + c[t + 2] * B.z)
	if changed:
		s.v = ov
		s.n = on
		s.uv = ouv
		s.c = oc


static func _share(a: Vector2, b: Vector2, c: Vector2, p: Vector2) -> Vector3:
	var all := (b - a).cross(c - a)
	if absf(all) < 0.0000001:
		return Vector3(1, 0, 0)
	var y := (p - a).cross(c - a) / all
	var z := (b - a).cross(p - a) / all
	return Vector3(1.0 - y - z, y, z)


static func _plane(v: PackedVector3Array, t: int, p: Vector2) -> float:
	var B := _share(Vector2(v[t].x, v[t].z), Vector2(v[t + 1].x, v[t + 1].z), Vector2(v[t + 2].x, v[t + 2].z), p)
	return v[t].y * B.x + v[t + 1].y * B.y + v[t + 2].y * B.z


## The steps of a lane, narrowed or left out where something takes their place. stairs as LaneStone.lane wants them: [from, its sideways, to, its sideways, height, rise] or
## [place, sideways, way out, height, drop]; half = half the lane's width.
static func cut_stairs(stairs: Array, R: Meets, li: int, half: float) -> Array:
	var C := R.covers(li)
	if C.is_empty() or stairs.is_empty():
		return stairs
	var out := []
	for e: Array in stairs:
		if e.size() == 4:
			out.append(e)
			continue
		var six := e.size() == 6
		var at: Vector2 = ((e[0] as Vector2) + e[2]) * 0.5 if six else e[0]
		var na: Vector2 = e[1]
		var nb: Vector2 = e[3] if six else e[1]
		var y: float = (e[4] if six else e[3]) - 0.05
		var near := C.filter(func(c): return (c[1] as Rect2).grow(half + 0.3).has_point(at))
		if near.is_empty():
			out.append(e)
			continue
		var nn := (na + nb).normalized()
		var from := NAN
		var runs := []
		for k in range(-14, 15):
			var u := half * k / 14.0
			var free := k <= 14 and not near.any(func(c): return R.hides(c, at + nn * u * 0.99, y))
			if free and is_nan(from):
				from = u
			if not is_nan(from) and (not free or k == 14):
				runs.append([from, u])
				from = NAN
		for r in runs:
			var wide: float = r[1] - r[0]
			if wide > half * 1.99:
				out.append(e)
			elif wide > 0.3:
				var m: float = (r[0] + r[1]) * 0.5
				var part := wide * 0.5 / half
				out.append([(e[0] as Vector2) + na * m, na * part, (e[2] as Vector2) + nb * m, nb * part, e[4], e[5]] if six else [(e[0] as Vector2) + na * m, na * part, e[2], e[3], e[4]])
	return out
