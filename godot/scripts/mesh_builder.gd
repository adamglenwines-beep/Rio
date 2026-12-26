class_name MeshBuilder
extends RefCounted
## Collects triangles per material name and turns them into one ArrayMesh.
## Every shape is flat-shaded: each triangle carries the normal it is given.

var surf := {}
## Optional bend applied to every point when the mesh is finished (see scripts/crook.gd).
## Long triangles are first cut into pieces no longer than max_edge so they can curve.
var warp: Callable = Callable()
var max_edge := 0.8
var warp_normals := true
## K-quay (26 Dec 2026): where a quay is laid stone by stone each piece carries when it is laid (scripts/quay_laying.gd); NAN = it carries nothing.
var num := NAN


## Small parts (slats, pots, quoins) are moved whole to where the bend puts their centre,
## which is much quicker than bending every point. They are collected here, already placed.
var placed := {}
var _placing := false

func _s(mat: String) -> Dictionary:
	var d: Dictionary = placed if _placing else surf
	if not d.has(mat):
		d[mat] = {
			"v": PackedVector3Array(), "n": PackedVector3Array(),
			"uv": PackedVector2Array(), "c": PackedColorArray(),
		}
	return d[mat]


## v1.274: add everything another builder has collected (before any bend).
func merge(o: MeshBuilder) -> void:
	for mat in o.surf:
		var s := _s(mat)
		var t: Dictionary = o.surf[mat]
		s.v.append_array(t.v)
		s.n.append_array(t.n)
		s.uv.append_array(t.uv)
		s.c.append_array(t.c)


## If a part this big can be moved whole, returns where its centre goes and starts collecting
## it as already placed; the caller must call _end_place() afterwards.
func _begin_place(center: Vector3, biggest: float) -> Vector3:
	if _placing or not warp.is_valid() or biggest > 0.6:
		return center
	_placing = true
	return warp.call(center)


## One triangle whose front faces along n (winding is fixed up automatically).
func tri(mat: String, a: Vector3, b: Vector3, c: Vector3, n: Vector3, col := Color.WHITE,
		ua := Vector2.ZERO, ub := Vector2.ZERO, uc := Vector2.ZERO) -> void:
	var s := _s(mat)
	# Godot front faces are clockwise seen from the front.
	if (b - a).cross(c - a).dot(n) > 0.0:
		var t := b
		b = c
		c = t
		var tu := ub
		ub = uc
		uc = tu
	s.v.append(a); s.v.append(b); s.v.append(c)
	s.n.append(n); s.n.append(n); s.n.append(n)
	s.uv.append(ua); s.uv.append(ub); s.uv.append(uc)
	s.c.append(col); s.c.append(col); s.c.append(col)
	if not is_nan(num):
		if not s.has("k"):
			s["k"] = PackedFloat32Array()
		s.k.append(num); s.k.append(num); s.k.append(num)


## Triangle with its own normal at each corner (smooth shading).
func tri3(mat: String, a: Vector3, b: Vector3, c: Vector3, na: Vector3, nb: Vector3, nc: Vector3,
		ca := Color.WHITE, cb := Color.WHITE, cc := Color.WHITE) -> void:
	var s := _s(mat)
	if (b - a).cross(c - a).dot(na + nb + nc) > 0.0:
		var t := b; b = c; c = t
		var tn := nb; nb = nc; nc = tn
		var tc := cb; cb = cc; cc = tc
	s.v.append(a); s.v.append(b); s.v.append(c)
	s.n.append(na); s.n.append(nb); s.n.append(nc)
	s.uv.append(Vector2.ZERO); s.uv.append(Vector2.ZERO); s.uv.append(Vector2.ZERO)
	s.c.append(ca); s.c.append(cb); s.c.append(cc)


func quad(mat: String, a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3,
		col := Color.WHITE, uvs: Array = []) -> void:
	if uvs.size() == 4:
		tri(mat, a, b, c, n, col, uvs[0], uvs[1], uvs[2])
		tri(mat, a, c, d, n, col, uvs[0], uvs[2], uvs[3])
	else:
		tri(mat, a, b, c, n, col)
		tri(mat, a, c, d, n, col)


## Box centred on `center`; `basis` columns are its local x, y, z directions.
func box(mat: String, center: Vector3, size: Vector3, basis := Basis.IDENTITY,
		col := Color.WHITE) -> void:
	var was := _placing
	center = _begin_place(center, maxf(size.x, maxf(size.y, size.z)))
	var h := size * 0.5
	var ax := [basis.x, basis.y, basis.z]
	var hs := [h.x, h.y, h.z]
	for i in 3:
		var j := (i + 1) % 3
		var k := (i + 2) % 3
		for sgn in [-1.0, 1.0]:
			var n: Vector3 = ax[i] * sgn
			var o: Vector3 = center + n * hs[i]
			var u: Vector3 = ax[j] * hs[j]
			var w: Vector3 = ax[k] * hs[k]
			quad(mat, o - u - w, o + u - w, o + u + w, o - u + w, n, col)
	_placing = was


## Box with chamfered edges, so corners catch the light instead of looking knife-sharp.
func bbox(mat: String, center: Vector3, size: Vector3, basis := Basis.IDENTITY, col := Color.WHITE,
		bevel := 0.03) -> void:
	var h := size * 0.5
	var b: float = min(bevel, min(h.x, min(h.y, h.z)) * 0.6)
	if b < 0.004:
		box(mat, center, size, basis, col)
		return
	var was := _placing
	center = _begin_place(center, maxf(size.x, maxf(size.y, size.z)))
	var ax := [basis.x, basis.y, basis.z]
	var hs := [h.x, h.y, h.z]
	for i in 3:
		var j := (i + 1) % 3
		var k := (i + 2) % 3
		for sgn in [-1.0, 1.0]:
			var n: Vector3 = ax[i] * sgn
			var o: Vector3 = center + n * hs[i]
			var u: Vector3 = ax[j] * (hs[j] - b)
			var w: Vector3 = ax[k] * (hs[k] - b)
			quad(mat, o - u - w, o + u - w, o + u + w, o - u + w, n, col)
		# the four edges that run along axis k, between faces i and j
		for si in [-1.0, 1.0]:
			for sj in [-1.0, 1.0]:
				var n2: Vector3 = (ax[i] * si + ax[j] * sj).normalized()
				var pa: Vector3 = center + ax[i] * si * hs[i] + ax[j] * sj * (hs[j] - b)
				var pb: Vector3 = center + ax[i] * si * (hs[i] - b) + ax[j] * sj * hs[j]
				var w2: Vector3 = ax[k] * (hs[k] - b)
				quad(mat, pa - w2, pa + w2, pb + w2, pb - w2, n2, col)
	for sx in [-1.0, 1.0]:
		for sy in [-1.0, 1.0]:
			for sz in [-1.0, 1.0]:
				var c0: Vector3 = center + ax[0] * sx * hs[0] + ax[1] * sy * (hs[1] - b) + ax[2] * sz * (hs[2] - b)
				var c1: Vector3 = center + ax[0] * sx * (hs[0] - b) + ax[1] * sy * hs[1] + ax[2] * sz * (hs[2] - b)
				var c2: Vector3 = center + ax[0] * sx * (hs[0] - b) + ax[1] * sy * (hs[1] - b) + ax[2] * sz * hs[2]
				tri(mat, c0, c1, c2, (ax[0] * sx + ax[1] * sy + ax[2] * sz).normalized(), col)
	_placing = was


## Tapered box: bottom size and top size differ (for corbels, chimneys, pots stands).
func taper(mat: String, base_center: Vector3, bottom: Vector2, top: Vector2, height: float,
		basis := Basis.IDENTITY, col := Color.WHITE, top_shift := Vector3.ZERO) -> void:
	var b := []
	var t := []
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			b.append(base_center + basis.x * sx * bottom.x * 0.5 + basis.z * sz * bottom.y * 0.5)
			t.append(base_center + basis.y * height + basis * top_shift
				+ basis.x * sx * top.x * 0.5 + basis.z * sz * top.y * 0.5)
	# order: 0(-,-) 1(-,+) 2(+,-) 3(+,+)
	var mid: Vector3 = base_center + basis.y * height * 0.5
	quad(mat, b[0], b[1], b[3], b[2], -basis.y, col)
	quad(mat, t[0], t[1], t[3], t[2], basis.y, col)
	for f in [[0, 2], [2, 3], [3, 1], [1, 0]]:
		var a0: Vector3 = b[f[0]]
		var a1: Vector3 = b[f[1]]
		var n: Vector3 = (a1 - a0).cross(t[f[0]] - a0).normalized()
		if n.dot((a0 + a1) * 0.5 - mid) < 0.0:
			n = -n
		quad(mat, a0, a1, t[f[1]], t[f[0]], n, col)


## Surface of revolution round a vertical axis. profile = [Vector2(radius, y), ...],
## travelling so the outside is on the right (up the outside, inwards over the top).
func lathe(mat: String, center: Vector3, profile: Array, segs := 16, col := Color.WHITE,
		squash := Vector2.ONE) -> void:
	var was := _placing
	var big := 0.0
	for q in profile:
		big = maxf(big, maxf(q.x * 2.0, q.y))
	center = _begin_place(center, big)
	_lathe(mat, center, profile, segs, col, squash)
	_placing = was


func _lathe(mat: String, center: Vector3, profile: Array, segs: int, col: Color, squash: Vector2) -> void:
	for i in profile.size() - 1:
		var p0: Vector2 = profile[i]
		var p1: Vector2 = profile[i + 1]
		var d := p1 - p0
		if d.length() < 0.0001:
			continue
		var n2 := Vector2(d.y, -d.x).normalized()
		for sidx in segs:
			var a0 := TAU * sidx / segs
			var a1 := TAU * (sidx + 1) / segs
			var am := (a0 + a1) * 0.5
			var r0 := Vector3(cos(a0) * squash.x, 0, sin(a0) * squash.y)
			var r1 := Vector3(cos(a1) * squash.x, 0, sin(a1) * squash.y)
			var n0 := (Vector3(cos(a0), 0, sin(a0)) * n2.x + Vector3.UP * n2.y).normalized()
			var n1 := (Vector3(cos(a1), 0, sin(a1)) * n2.x + Vector3.UP * n2.y).normalized()
			var a := center + r0 * p0.x + Vector3.UP * p0.y
			var b := center + r1 * p0.x + Vector3.UP * p0.y
			var c := center + r1 * p1.x + Vector3.UP * p1.y
			var e := center + r0 * p1.x + Vector3.UP * p1.y
			if p0.x >= 0.0001:
				tri3(mat, a, b, c, n0, n1, n1, col, col, col)
			if p1.x >= 0.0001:
				tri3(mat, a, c, e, n0, n1, n0, col, col, col)


## Lumpy low-poly ball, for foliage and flowers.
func blob(mat: String, center: Vector3, radius: Vector3, col := Color.WHITE,
		rng: RandomNumberGenerator = null, segs := 7, rings := 5) -> void:
	var was := _placing
	center = _begin_place(center, maxf(radius.x, maxf(radius.y, radius.z)) * 2.0)
	_blob(mat, center, radius, col, rng, segs, rings)
	_placing = was


func _blob(mat: String, center: Vector3, radius: Vector3, col: Color, rng: RandomNumberGenerator,
		segs: int, rings: int) -> void:
	var pts := []
	for r in rings + 1:
		var row := []
		var phi := PI * r / rings
		for sidx in segs:
			var th := TAU * sidx / segs + (0.4 if r % 2 == 1 else 0.0)
			var j := 1.0
			if rng != null and r > 0 and r < rings:
				j = rng.randf_range(0.8, 1.15)
			var dir := Vector3(sin(phi) * cos(th), cos(phi), sin(phi) * sin(th))
			row.append(center + dir * radius * j)
		pts.append(row)
	var nr := func(q: Vector3) -> Vector3:
		return ((q - center) / radius).normalized()
	var sh := func(q: Vector3) -> Color:
		var k: float = 0.62 + 0.38 * clampf(nr.call(q).y * 0.6 + 0.5, 0.0, 1.0)
		return Color(col.r * k, col.g * k, col.b * k)
	for r in rings:
		for sidx in segs:
			var s2 := (sidx + 1) % segs
			var a: Vector3 = pts[r][sidx]
			var b: Vector3 = pts[r][s2]
			var c: Vector3 = pts[r + 1][s2]
			var d: Vector3 = pts[r + 1][sidx]
			if r != 0:
				tri3(mat, a, b, c, nr.call(a), nr.call(b), nr.call(c), sh.call(a), sh.call(b), sh.call(c))
			if r != rings - 1:
				tri3(mat, a, c, d, nr.call(a), nr.call(c), nr.call(d), sh.call(a), sh.call(c), sh.call(d))


## Angular boulder: a jittered ball with flat facets, darker where it sits in the water.
func rock(mat: String, center: Vector3, radius: Vector3, col: Color, rng: RandomNumberGenerator,
		wet_y := -99.0, basis := Basis.IDENTITY) -> void:
	var segs := 7
	var rings := 4
	var pts := []
	for r in rings + 1:
		var row := []
		var phi := PI * r / rings
		for sidx in segs:
			var th := TAU * sidx / segs + (0.45 if r % 2 == 1 else 0.0)
			var j := rng.randf_range(0.72, 1.18) if (r > 0 and r < rings) else rng.randf_range(0.8, 1.0)
			var dir := Vector3(sin(phi) * cos(th), cos(phi), sin(phi) * sin(th))
			row.append(center + basis * (dir * radius * j))
		pts.append(row)
	var shade := func(q: Vector3, k: float) -> Color:
		var w := 1.0
		if q.y < wet_y + 0.35:
			w = lerp(0.5, 1.0, clampf((q.y - wet_y) / 0.35, 0.0, 1.0))
		return Color(col.r * k * w, col.g * k * w * (1.0 + (1.0 - w) * 0.12), col.b * k * w)
	for r in rings:
		for sidx in segs:
			var s2 := (sidx + 1) % segs
			var quad_pts := [pts[r][sidx], pts[r][s2], pts[r + 1][s2], pts[r + 1][sidx]]
			for t in [[0, 1, 2], [0, 2, 3]]:
				var a: Vector3 = quad_pts[t[0]]
				var b: Vector3 = quad_pts[t[1]]
				var c: Vector3 = quad_pts[t[2]]
				var n := (b - a).cross(c - a)
				if n.length() < 0.00001:
					continue
				n = n.normalized()
				if n.dot((a + b + c) / 3.0 - center) < 0.0:
					n = -n
				var k := rng.randf_range(0.9, 1.06)
				tri3(mat, a, b, c, n, n, n, shade.call(a, k), shade.call(b, k), shade.call(c, k))


func commit(mats: Dictionary) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	for mat in placed:
		_placing = false
		_s(mat)
	for mat in surf:
		var s: Dictionary = surf[mat]
		if s.v.size() == 0 and not placed.has(mat):
			continue
		if warp.is_valid():
			var t0 := Time.get_ticks_msec()
			var nin: int = s.v.size()
			s = _warped(s)
			if OS.has_environment("BORGO_PROFILE"):
				print("warp ", mat, " in ", nin, " out ", s.v.size(), " ms ", Time.get_ticks_msec() - t0, " props ", not warp_normals)
		if placed.has(mat):
			var pl: Dictionary = placed[mat]
			s = {"v": s.v + pl.v, "n": s.n + pl.n, "uv": s.uv + pl.uv, "c": s.c + pl.c}
		if s.v.size() == 0:
			continue
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = s.v
		arr[Mesh.ARRAY_NORMAL] = s.n
		arr[Mesh.ARRAY_TEX_UV] = s.uv
		arr[Mesh.ARRAY_COLOR] = s.c
		# all zero: tells the wall paint this wall knows nothing about openings (v1.51). Written
		# out so the shader never depends on what a mesh without these numbers reads as.
		var uv2 := PackedVector2Array()
		uv2.resize(s.v.size())
		if s.has("k"):                                        # (K-quay: x = when it is laid)
			for i in s.k.size():
				uv2[i].x = s.k[i]
		arr[Mesh.ARRAY_TEX_UV2] = uv2
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		if mats.has(mat):
			mesh.surface_set_material(mesh.get_surface_count() - 1, mats[mat])
	return mesh


# ---------------------------------------------------------------- bending

var _wc := {}      # cache: point -> bent point

func _w(q: Vector3) -> Vector3:
	var r = _wc.get(q)
	if r == null:
		r = warp.call(q)
		_wc[q] = r
	return r


## Should the edge a-b be cut in two? Only where a straight edge would miss the bend by more
## than a few millimetres. The answer depends on the edge alone, so neighbouring triangles
## always agree and no cracks open.
func _cut(a: Vector3, b: Vector3) -> bool:
	var l2 := a.distance_squared_to(b)
	if l2 < 0.0625:
		return false
	if l2 > 9.0:
		return true
	return _w((a + b) * 0.5).distance_squared_to((_w(a) + _w(b)) * 0.5) > 0.000064


## Returns a copy of one surface, cut finely enough to bend, with every point moved by `warp`
## and normals turned to match.
func _warped(s: Dictionary) -> Dictionary:
	var o := {
		"v": PackedVector3Array(), "n": PackedVector3Array(),
		"uv": PackedVector2Array(), "c": PackedColorArray(),
	}
	_wc = {}
	var ncache := {}
	var stack := []
	var sv: PackedVector3Array = s.v
	var sn: PackedVector3Array = s.n
	var suv: PackedVector2Array = s.uv
	var sc: PackedColorArray = s.c
	var ov: PackedVector3Array = o.v
	var on: PackedVector3Array = o.n
	var ouv: PackedVector2Array = o.uv
	var oc: PackedColorArray = o.c
	var small2 := 0.0625    # must match the shortest edge _cut() will split
	var no_cut := max_edge > 100.0
	for i in range(0, sv.size(), 3):
		var p0 := sv[i]
		var p1 := sv[i + 1]
		var p2 := sv[i + 2]
		var l0 := p0.distance_squared_to(p1)
		var l1 := p1.distance_squared_to(p2)
		var l2 := p2.distance_squared_to(p0)
		# fast path: small parts (slats, railings, pots) are moved as they are and keep their shading
		if no_cut or (l0 < small2 and l1 < small2 and l2 < small2):
			ov.append(_w(p0)); ov.append(_w(p1)); ov.append(_w(p2))
			on.append(sn[i]); on.append(sn[i + 1]); on.append(sn[i + 2])
			ouv.append(suv[i]); ouv.append(suv[i + 1]); ouv.append(suv[i + 2])
			oc.append(sc[i]); oc.append(sc[i + 1]); oc.append(sc[i + 2])
			continue
		stack.append([p0, p1, p2, sn[i], sn[i + 1], sn[i + 2],
			suv[i], suv[i + 1], suv[i + 2], sc[i], sc[i + 1], sc[i + 2], 0])
		while stack.size() > 0:
			var t: Array = stack.pop_back()
			var dp: int = t[12] + 1
			# safety stop: borderline edges and hair-thin slivers could otherwise split for ever
			var deep: bool = dp > 9 or (t[0].distance_squared_to(t[1]) < 0.000004
				or t[1].distance_squared_to(t[2]) < 0.000004 or t[2].distance_squared_to(t[0]) < 0.000004)
			var sab := not deep and _cut(t[0], t[1])
			var sbc := not deep and _cut(t[1], t[2])
			var sca := not deep and _cut(t[2], t[0])
			var cnt := int(sab) + int(sbc) + int(sca)
			if cnt == 0:
				for j in 3:
					ov.append(_w(t[j]))
					on.append(_warp_normal(t[j], t[3 + j], ncache) if warp_normals else t[3 + j])
					ouv.append(t[6 + j])
					oc.append(t[9 + j])
				continue
			if cnt == 1:
				if sbc:
					t = _rot(t)
				elif sca:
					t = _rot(_rot(t))
				var mab := _mid(t, 0, 1)
				stack.append(_tri(_vx(t, 0), mab, _vx(t, 2), dp))
				stack.append(_tri(mab, _vx(t, 1), _vx(t, 2), dp))
			elif cnt == 2:
				# rotate so the uncut edge is c-a
				if not sab:
					t = _rot(t)
				elif not sbc:
					t = _rot(_rot(t))
				var mab2 := _mid(t, 0, 1)
				var mbc2 := _mid(t, 1, 2)
				stack.append(_tri(mab2, _vx(t, 1), mbc2, dp))
				stack.append(_tri(_vx(t, 0), mab2, mbc2, dp))
				stack.append(_tri(_vx(t, 0), mbc2, _vx(t, 2), dp))
			else:
				var m0 := _mid(t, 0, 1)
				var m1 := _mid(t, 1, 2)
				var m2v := _mid(t, 2, 0)
				stack.append(_tri(_vx(t, 0), m0, m2v, dp))
				stack.append(_tri(m0, _vx(t, 1), m1, dp))
				stack.append(_tri(m2v, m1, _vx(t, 2), dp))
				stack.append(_tri(m0, m1, m2v, dp))
	o.v = ov; o.n = on; o.uv = ouv; o.c = oc
	_wc = {}
	return o


func _vx(t: Array, i: int) -> Array:
	return [t[i], t[3 + i], t[6 + i], t[9 + i]]


func _mid(t: Array, i: int, j: int) -> Array:
	var n: Vector3 = (t[3 + i] + t[3 + j])
	n = n.normalized() if n.length() > 0.0001 else t[3 + i]
	return [(t[i] + t[j]) * 0.5, n, (t[6 + i] + t[6 + j]) * 0.5, t[9 + i].lerp(t[9 + j], 0.5)]


func _tri(a: Array, b: Array, c: Array, depth: int) -> Array:
	return [a[0], b[0], c[0], a[1], b[1], c[1], a[2], b[2], c[2], a[3], b[3], c[3], depth]


func _rot(t: Array) -> Array:
	return [t[1], t[2], t[0], t[4], t[5], t[3], t[7], t[8], t[6], t[10], t[11], t[9], t[12]]


## The normal after bending: push two small steps along the surface through the warp.
func _warp_normal(q: Vector3, n: Vector3, cache: Dictionary) -> Vector3:
	var key := q + n * 512.0
	var hit = cache.get(key)
	if hit != null:
		return hit
	var t1 := n.cross(Vector3.UP)
	if t1.length() < 0.01:
		t1 = n.cross(Vector3.RIGHT)
	t1 = t1.normalized()
	var t2 := n.cross(t1)
	var w0 := _w(q)
	var r: Vector3 = (warp.call(q + t1 * 0.02) - w0).cross(warp.call(q + t2 * 0.02) - w0)
	r = r.normalized() if r.length() > 0.0000001 else n
	if r.dot(n) < 0.0:
		r = -r
	cache[key] = r
	return r
