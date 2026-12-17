class_name RoofTest
extends RefCounted
## TEST ONLY (17 Dec 2026): three ways to make a tiled roof, on the Cala test town. ROOFTEST=1 builds all of them on
## every house and _shots() shows one at a time.
##   0 = the roof as it is in this test copy
##   1 = flat slopes, painted tiles that take the sun as if round (roof_test.gdshader)
##   2 = every column of tiles is a real round ridge; the rows are painted on
##   3 = every tile is its own shape, tapered, tilted over the one below and a little out of line

const W := 0.34        # one column: a round cover tile and the channel beside it, metres
const L := 0.50        # one row of tiles that shows
const COVER := 0.80    # how much of a column is the round cover
const H := 0.105       # how far the cover stands above the slope
const DIP := 0.025     # how far the channel sinks
const NAMES := ["now", "painted", "ridged", "tiles"]

static var mode := 0
static var counts := [0, 0, 0, 0]
static var ms := [0.0, 0.0, 0.0, 0.0]
static var _m := {}


static func material(k: int) -> ShaderMaterial:
	if not _m.has(k):
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/roof_test.gdshader")
		m.set_shader_parameter("mode", k)
		_m[k] = m
	return _m[k]


## Show one kind of roof on every house.
static func show(tree: SceneTree, k: int) -> void:
	for i in 4:
		for nd in tree.get_nodes_in_group("rooft_%d" % i):
			(nd as Node3D).visible = i == k


static func on() -> bool:
	return OS.get_environment("ROOFTEST") != ""


## Height of the roof's skin above the slope at f (0..1 across a column). The shader has the same curve.
static func prof(f: float) -> float:
	if f < COVER:
		var x := f / COVER * 2.0 - 1.0
		return H * sqrt(maxf(0.0, 1.0 - x * x * 0.96))
	var y := (f - COVER) / (1.0 - COVER) * 2.0 - 1.0
	return -DIP * (1.0 - y * y) + H * 0.2 * absf(y)


static func _knots(fine: bool) -> Array:
	var k := []
	var m := 8 if fine else 6
	for i in m + 1:
		k.append(COVER * (0.5 - 0.5 * cos(PI * i / m)))
	k.append(COVER + (1.0 - COVER) * 0.5)
	return k


static func _clip1(poly: Array, A: Vector2, B: float) -> Array:
	return KitHouse._clip(poly, A, B)


## The chimney's clay top in the roof's own colours, not bright orange.
static func dull(mb: MeshBuilder) -> void:
	if mode == 0:
		return
	for d in [mb.surf, mb.placed]:
		if d.has("paint"):
			for i in d.paint.c.size():
				if d.paint.c[i].r > d.paint.c[i].b * 1.8:
					d.paint.c[i] = Color(0.62, 0.42, 0.33)


static func _hash(a: float, b: float) -> float:
	var s := sin(a * 127.1 + b * 311.7) * 43758.5453
	return s - floorf(s)


## One slope. `uv` is its outline in metres (u along the eave, v up the slope), `v3` the same corners in 3D.
static func slope(mb: MeshBuilder, v3: Array, uv: Array, fn: Vector3, U: Vector3, V: Vector3, o: Vector3, seed_c: float) -> void:
	var umin := 1e9
	var umax := -1e9
	var vmax := 0.0
	for q in uv:
		umin = minf(umin, q.x)
		umax = maxf(umax, q.x)
		vmax = maxf(vmax, q.y)
	var col := Color(seed_c, 0.0, 0.0, 1.0)
	var mat := "rooft"
	if mode == 1:
		for k in range(1, v3.size() - 1):
			mb.tri(mat, v3[0], v3[k], v3[k + 1], fn, col, uv[0], uv[k], uv[k + 1])
		return
	var ks := _knots(mode == 3)
	var c0 := int(floorf(umin / W))
	var c1 := int(ceilf(umax / W))
	var at := func(q: Vector2, h: float) -> Vector3: return o + U * q.x + V * q.y + fn * h
	if mode == 2:
		for c in range(c0, c1):
			for i in ks.size():
				var f0: float = ks[i]
				var f1: float = ks[i + 1] if i + 1 < ks.size() else 1.0
				_facet(mb, mat, uv, (c + f0) * W, (c + f1) * W, -1.0, vmax + 1.0, f0, f1, at, U, V, fn, col, func(_q): return 0.0)
			# the open end of the cover at the eave: dark inside, a pale rim (painted from the colour's blue)
			_end(mb, mat, c, 0.0, at, V, col, umin, umax)
		return
	# mode 3: tile by tile
	for k in range(1, v3.size() - 1):                    # boards under the tiles, so no gap shows through
		mb.tri(mat, v3[0] - fn * 0.04, v3[k] - fn * 0.04, v3[k + 1] - fn * 0.04, fn, Color(seed_c, 0.0, 1.0, 1.0))
	var rows := int(ceilf(vmax / L))
	for r in rows:
		for c in range(c0, c1):
			var j := _hash(c + seed_c * 91.0, r + seed_c * 17.0)
			var j2 := _hash(c + 5.0 + seed_c * 91.0, r + 3.0)
			var slip := (j - 0.5) * 0.05 if r > 0 else 0.0
			var side := (j2 - 0.5) * 0.022
			var v0 := r * L + slip
			var v1 := (r + 1) * L + 0.07
			var lift := 0.034 + 0.016 * j2
			var up := func(q: Vector2) -> float: return lift * (1.0 - clampf((q.y - v0) / (v1 - v0), 0.0, 1.0)) - 0.004
			var c2 := Color(seed_c, 0.0, 0.0, 1.0)
			# the tile keeps its own number however far it has slipped: row in green, as r/64
			c2.g = 0.5 + (r + 0.5) / 128.0
			for i in ks.size():
				var f0: float = ks[i]
				var f1: float = ks[i + 1] if i + 1 < ks.size() else 1.0
				_facet(mb, mat, uv, (c + f0) * W, (c + f1) * W, v0, v1, f0, f1, at, U, V, fn, c2, up, side, true)


## One flat strip of the skin between two lines across the column, cut to the slope's outline.
static func _facet(mb: MeshBuilder, mat: String, uv: Array, u0: float, u1: float, v0: float, v1: float, f0: float, f1: float,
		at: Callable, U: Vector3, V: Vector3, fn: Vector3, col: Color, up: Callable, side := 0.0, lip := false) -> void:
	var p := _clip1(uv, Vector2(-1, 0), -u0)
	p = _clip1(p, Vector2(1, 0), u1)
	if v0 > -0.5:
		p = _clip1(p, Vector2(0, -1), -v0)
		p = _clip1(p, Vector2(0, 1), v1)
	if p.size() < 3:
		return
	var h0 := prof(f0)
	var h1 := prof(f1)
	var n0 := _pn(f0, U, fn)
	var n1 := _pn(f1 if f1 < 0.999 else 0.999, U, fn)
	if f0 < COVER and f1 >= COVER - 0.001:
		n1 = _pn(COVER - 0.004, U, fn)
	if f0 >= COVER - 0.001:
		n0 = _pn(maxf(f0, COVER + 0.004), U, fn)
	var P := []
	var N := []
	for q in p:
		var t := clampf((q.x - u0) / (u1 - u0), 0.0, 1.0)
		# a cover tile is a little narrower at its top end
		var h: float = lerpf(h0, h1, t) + up.call(q)
		P.append(at.call(q + Vector2(side, 0), h))
		N.append(n0.lerp(n1, t).normalized())
	var s := mb._s(mat)
	for k in range(1, P.size() - 1):
		_t(s, P[0], P[k], P[k + 1], N[0], N[k], N[k + 1], p[0], p[k], p[k + 1], col, fn)
	if lip:                                              # the tile's thickness at its lower edge
		var a := Vector2(u0, v0)
		var b := Vector2(u1, v0)
		if Geometry2D.is_point_in_polygon((a + b) * 0.5 + Vector2(0, 0.01), PackedVector2Array(uv)):
			var th := 0.035 if f0 < COVER else 0.02
			var ha: float = h0 + up.call(a)
			var hb: float = h1 + up.call(b)
			var lc := Color(col.r, col.g, 0.5, 1.0)
			var sa := Vector2(side, 0)
			var A: Vector3 = at.call(a + sa, ha)
			var B: Vector3 = at.call(b + sa, hb)
			var C: Vector3 = at.call(b + sa, hb - th)
			var D: Vector3 = at.call(a + sa, ha - th)
			_t(s, A, B, C, -V, -V, -V, a, b, b, lc, -V)
			_t(s, A, C, D, -V, -V, -V, a, b, a, lc, -V)
			if v0 < 0.01 and f0 < COVER:                 # looking into the end tiles at the eave
				var dc := Color(col.r, col.g, 1.0, 1.0)
				_t(s, at.call(a + Vector2(0, 0.05), ha - th * 0.5), at.call(b + Vector2(0, 0.05), hb - th * 0.5), at.call(b + Vector2(0, 0.05), -DIP), -V, -V, -V, a, b, b, dc, -V)
				_t(s, at.call(a + Vector2(0, 0.05), ha - th * 0.5), at.call(b + Vector2(0, 0.05), -DIP), at.call(a + Vector2(0, 0.05), -DIP), -V, -V, -V, a, b, a, dc, -V)


static func _pn(f: float, U: Vector3, fn: Vector3) -> Vector3:
	var e := 0.01
	var d := (prof(clampf(f + e, 0.0, 0.9999)) - prof(clampf(f - e, 0.0, 0.9999))) / (2.0 * e * W)
	return (fn - U * clampf(d, -2.2, 2.2)).normalized()


static func _t(s: Dictionary, a: Vector3, b: Vector3, c: Vector3, na: Vector3, nb: Vector3, nc: Vector3,
		ua: Vector2, ub: Vector2, uc: Vector2, col: Color, face: Vector3) -> void:
	if (b - a).cross(c - a).dot(face) > 0.0:
		var t := b; b = c; c = t
		var tn := nb; nb = nc; nc = tn
		var tu := ub; ub = uc; uc = tu
	s.v.append(a); s.v.append(b); s.v.append(c)
	s.n.append(na); s.n.append(nb); s.n.append(nc)
	s.uv.append(ua); s.uv.append(ub); s.uv.append(uc)
	s.c.append(col); s.c.append(col); s.c.append(col)


static func _end(mb: MeshBuilder, mat: String, c: int, v: float, at: Callable, V: Vector3, col: Color, umin: float, umax: float) -> void:
	var u0 := c * W
	if u0 < umin - 0.01 or u0 + COVER * W > umax + 0.01:
		return
	var s := mb._s(mat)
	var m := 6
	for i in m:
		var f0 := COVER * (0.5 - 0.5 * cos(PI * i / m))
		var f1 := COVER * (0.5 - 0.5 * cos(PI * (i + 1) / m))
		var a := Vector2(u0 + f0 * W, v)
		var b := Vector2(u0 + f1 * W, v)
		for ring in [[0.0, 0.03, 0.5, 0.0], [0.03, 9.0, 1.0, 0.0]]:
			var A: Vector3 = at.call(a, maxf(prof(f0) - ring[0], -DIP))
			var B: Vector3 = at.call(b, maxf(prof(f1) - ring[0], -DIP))
			var C: Vector3 = at.call(b, maxf(prof(f1) - ring[1], -DIP))
			var D: Vector3 = at.call(a, maxf(prof(f0) - ring[1], -DIP))
			var lc := Color(col.r, 0.0, ring[2], 1.0)
			_t(s, A, B, C, -V, -V, -V, a, b, b, lc, -V)
			_t(s, A, C, D, -V, -V, -V, a, b, a, lc, -V)


## The round tiles along a ridge or down a roof's edge, from a to b. `verge` = an edge down a gable (slimmer).
static func cap(mb: MeshBuilder, a: Vector3, b: Vector3, seed_c: float, verge: bool) -> void:
	var dir := (b - a).normalized()
	var side := dir.cross(Vector3.UP).normalized()
	var up := side.cross(dir).normalized()
	var len := a.distance_to(b)
	var rad := 0.125 if verge else 0.15
	var base := a + up * ((0.045 if verge else 0.06) if mode > 1 else 0.01)
	var s := mb._s("rooft")
	if mode == 1:                                        # the same plain box as the game, in the roof's own colours
		var col1 := Color(seed_c, 0.25, 0.0, 1.0)
		_skirt(s, a + up * 0.0, dir, side, up, len, 0.119, 0.03, seed_c)
		var m := (a + b) * 0.5 + up * 0.03
		for f in [[up, side, 0.055, 0.12], [side, up, 0.12, 0.055], [-side, up, 0.12, 0.055]]:
			var n: Vector3 = f[0]
			var t: Vector3 = f[1]
			var c: Vector3 = m + n * f[2]
			var p := [c - dir * len * 0.5 - t * f[3], c + dir * len * 0.5 - t * f[3], c + dir * len * 0.5 + t * f[3], c - dir * len * 0.5 + t * f[3]]
			_t(s, p[0], p[1], p[2], n, n, n, Vector2(0.1, 0), Vector2(0.1, len), Vector2(0.1, len), col1, n)
			_t(s, p[0], p[2], p[3], n, n, n, Vector2(0.1, 0), Vector2(0.1, len), Vector2(0.1, 0), col1, n)
		return
	_skirt(s, base, dir, side, up, len, rad * 0.97, 0.11, seed_c)
	var cnt := maxi(1, int(round(len / 0.46)))
	var l := len / cnt
	var segs := 8
	for k in cnt:
		var t0 := k * l - (0.05 if k > 0 else 0.0)
		var t1 := (k + 1) * l
		var j := (_hash(k + seed_c * 31.0, 2.0) - 0.5) * (0.02 if mode == 3 else 0.0)
		var r0 := rad * 1.07                             # wide end laps over the tile before
		var r1 := rad * 0.95
		var col := Color(seed_c, 0.25, 0.0, 1.0)
		var uv0 := Vector2(0.1, (k + 0.02) * L)
		var uv1 := Vector2(0.1, (k + 0.98) * L)
		for i in segs:
			var a0 := PI * i / segs
			var a1 := PI * (i + 1) / segs
			var n0 := side * cos(a0) + up * sin(a0)
			var n1 := side * cos(a1) + up * sin(a1)
			var p0 := base + dir * t0 + side * j
			var p1 := base + dir * t1
			var mid := n0 + n1
			_t(s, p0 + n0 * r0, p0 + n1 * r0, p1 + n1 * r1, n0, n1, n1, uv0, uv0, uv1, col, mid)
			_t(s, p0 + n0 * r0, p1 + n1 * r1, p1 + n0 * r1, n0, n1, n0, uv0, uv1, uv1, col, mid)
			var lc := Color(seed_c, 0.25, 0.5, 1.0)
			_t(s, p0 + n0 * r0, p0 + n1 * r0, p0 + n1 * (r0 - 0.03), -dir, -dir, -dir, uv0, uv0, uv0, lc, -dir)
			_t(s, p0 + n0 * r0, p0 + n1 * (r0 - 0.03), p0 + n0 * (r0 - 0.03), -dir, -dir, -dir, uv0, uv0, uv0, lc, -dir)
			if k == 0:
				var dc := Color(seed_c, 0.25, 0.9, 1.0)
				_t(s, p0 + dir * 0.02, p0 + dir * 0.02 + n0 * (r0 - 0.02), p0 + dir * 0.02 + n1 * (r0 - 0.02), -dir, -dir, -dir, uv0, uv0, uv0, dc, -dir)
			if k == cnt - 1:
				_t(s, p1, p1 + n0 * r1, p1 + n1 * r1, dir, dir, dir, uv1, uv1, uv1, col, dir)


## Mortar under a row of edge tiles: closes the sides and the underside, so nothing shows through from below.
static func _skirt(s: Dictionary, a: Vector3, dir: Vector3, side: Vector3, up: Vector3, len: float, r: float, drop: float, seed_c: float) -> void:
	var col := Color(seed_c, 0.25, 0.5, 1.0)
	var z := Vector2.ZERO
	var b := a + dir * len
	for sg in [-1.0, 1.0]:
		var o: Vector3 = side * r * sg
		var n: Vector3 = side * sg
		_t(s, a + o, b + o, b + o - up * drop, n, n, n, z, z, z, col, n)
		_t(s, a + o, b + o - up * drop, a + o - up * drop, n, n, n, z, z, z, col, n)
	var d := -up * drop
	_t(s, a - side * r + d, b - side * r + d, b + side * r + d, -up, -up, -up, z, z, z, col, -up)
	_t(s, a - side * r + d, b + side * r + d, a + side * r + d, -up, -up, -up, z, z, z, col, -up)
