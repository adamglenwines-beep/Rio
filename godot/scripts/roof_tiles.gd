class_name RoofTiles
extends RefCounted
## R1/R2 (roofs and shadows run, 17 Dec 2026): the 3D tiled clay roof on houses, from the Cala mock-up
## (branch test/cala-roofs, roof_test.gd mode 2 "ridged"), plus the flat painted roof (mode 1) used far off and
## while the near one is still being built. Numbers in data/roofs.json. Switch: Test tools "Tiled roofs",
## flag --notiledroofs. Off = the roof exactly as before.
##
## How it is used: a house builder sets `near` and/or `far` to a fresh Sink before drawing its roof; every
## clay slope and ridge then goes there instead of into the old roof mesh (see House._roof_face and
## KitHouse.roof_polygon). The near (ridged) roof is costly, so it is built a few a frame (`pump`).

static var cfg := {}
static var on := false
static var W := 0.34
static var L := 0.50
static var COVER := 0.80
static var H := 0.105
static var DIP := 0.025
static var far_from := 70.0
static var margin := 6.0
static var per_frame_ms := 4.0

## While a roof is being drawn: where its tiles go (null = the old way).
static var near: Sink = null
static var far: Sink = null
static var _mat := {}
static var queue: Array = []
static var built := 0
static var build_ms := 0.0

# the profile of a column, worked out once
static var _ks: PackedFloat64Array
static var _kh: PackedFloat64Array
static var _kd: PackedFloat64Array      # slope of the profile at each knot (for the normal), per metre across


class Sink:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var c := PackedColorArray()

	func mesh(mat: Material) -> ArrayMesh:
		var m := ArrayMesh.new()
		if v.is_empty():
			return m
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = v
		arr[Mesh.ARRAY_NORMAL] = n
		arr[Mesh.ARRAY_TEX_UV] = uv
		arr[Mesh.ARRAY_COLOR] = c
		var uv2 := PackedVector2Array()
		uv2.resize(v.size())
		arr[Mesh.ARRAY_TEX_UV2] = uv2
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		m.surface_set_material(0, mat)
		return m

	## one triangle facing along `face` (winding fixed here)
	func t(a: Vector3, b: Vector3, cc: Vector3, na: Vector3, nb: Vector3, nc: Vector3,
			ua: Vector2, ub: Vector2, uc: Vector2, col: Color, face: Vector3) -> void:
		if (b - a).cross(cc - a).dot(face) > 0.0:
			v.append(a); v.append(cc); v.append(b)
			n.append(na); n.append(nc); n.append(nb)
			uv.append(ua); uv.append(uc); uv.append(ub)
		else:
			v.append(a); v.append(b); v.append(cc)
			n.append(na); n.append(nb); n.append(nc)
			uv.append(ua); uv.append(ub); uv.append(uc)
		c.append(col); c.append(col); c.append(col)


static func ready() -> void:
	if not cfg.is_empty():
		return
	var f := FileAccess.open("res://data/roofs.json", FileAccess.READ)
	if f:
		cfg = JSON.parse_string(f.get_as_text())
	if cfg == null:
		cfg = {}
	pale_on = bool(cfg.get("pale", {}).get("on", false)) and not OS.get_cmdline_user_args().has("--nopaleroofs")   # RC1
	var t: Dictionary = cfg.get("tiles", {})
	W = float(t.get("column", W))
	L = float(t.get("row", L))
	COVER = float(t.get("cover", COVER))
	H = float(t.get("height", H))
	DIP = float(t.get("dip", DIP))
	far_from = float(cfg.get("far_from", far_from))
	margin = float(cfg.get("margin", margin))
	per_frame_ms = float(cfg.get("per_frame_ms", per_frame_ms))
	var ua := OS.get_cmdline_user_args()
	on = bool(cfg.get("on", false))
	if "--notiledroofs" in ua:
		on = false
	for a in ua:
		if a.begins_with("--roofswap="):             # R2: pictures with the swap at another distance
			far_from = float(a.trim_prefix("--roofswap="))
			cfg["swap"] = true
	_ks = PackedFloat64Array()
	var m := 6
	for i in m + 1:
		_ks.append(COVER * (0.5 - 0.5 * cos(PI * i / m)))
	_ks.append(COVER + (1.0 - COVER) * 0.5)
	_ks.append(1.0)
	_kh = PackedFloat64Array()
	_kd = PackedFloat64Array()
	for i in _ks.size():
		var f0: float = _ks[i]
		_kh.append(prof(f0))
		var fd := f0
		if i == 0:
			fd = 0.004
		elif absf(f0 - COVER) < 1e-6:
			fd = COVER - 0.004
		elif i == _ks.size() - 1:
			fd = 0.999
		var e := 0.01
		_kd.append(clampf((prof(clampf(fd + e, 0.0, 0.9999)) - prof(clampf(fd - e, 0.0, 0.9999))) / (2.0 * e * W), -2.2, 2.2))


## Height of the roof's skin above the slope at f (0..1 across a column). The shader has the same curve.
static func prof(f: float) -> float:
	if f < COVER:
		var x := f / COVER * 2.0 - 1.0
		return H * sqrt(maxf(0.0, 1.0 - x * x * 0.96))
	var y := (f - COVER) / (1.0 - COVER) * 2.0 - 1.0
	return -DIP * (1.0 - y * y) + H * 0.2 * absf(y)


static func material(k: int) -> ShaderMaterial:
	ready()
	if not _mat.has(k):
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/roof_tiles.gdshader")
		m.set_shader_parameter("mode", k)
		for u in [["W", W], ["L", L], ["COVER", COVER], ["H", H], ["DIP", DIP]]:
			m.set_shader_parameter(u[0], float(u[1]))
		var hv := float(cfg.get("house_vary", 0.0))
		for a in OS.get_cmdline_user_args():
			if a.begins_with("--roofvary="):
				hv = float(a.trim_prefix("--roofvary="))
		m.set_shader_parameter("house_vary", hv)
		_mat[k] = m
		set_islands()
		set_colours([])
	return _mat[k]


## The five clay colours from a palette's three roof colours: the mock-up's five, moved by how far the palette's
## average is from the default palette's average (so the default palette gives exactly the mock-up's five).
static var pale_on := false
## RC1: the five clay colours in use (paler ones when Roof colour is set to paler).
static func five() -> Array:
	return cfg.get("colours_pale", cfg.get("colours", [])) if pale_on else cfg.get("colours", [])


## RC1: any clay colour made paler and softer the same way, when the switch is on (the spring hut's tiles).
static func pale_of(c: Color) -> Color:
	if not pale_on:
		return c
	var P: Dictionary = cfg.get("pale", {})
	return Color.from_hsv(c.h, c.s * float(P.get("less_colour", 0.86)), minf(1.0, c.v + float(P.get("lighter", 0.045))))


## v1.284 (Adam, 20 Dec 2026): towns on different islands may have different roofs, but every roof in a town alike.
## data/roofs.json by_island: how grey each island's clay roofs are (0 = the orange clay, 1 = the grey). Called again
## when the islands are known.
static func set_islands() -> void:
	var B: Dictionary = cfg.get("by_island", {})
	var list: Array = []
	if bool(B.get("on", false)) and not OS.get_cmdline_user_args().has("--oneroof"):
		for S in Island.isles:
			var g := float(B.get("grey", {}).get(str(S.name), 0.0)) * float(B.get("amount", 0.75))
			var hf: Vector2 = S.half if S.half is Vector2 else Vector2(float(S.half), float(S.half))
			if g > 0.0 and list.size() < 8:
				list.append(Vector4(S.at.x, S.at.y, hf.length() * float(B.get("reach", 1.2)), g))
	var n := list.size()
	while list.size() < 8:
		list.append(Vector4.ZERO)
	for m in _mat.values():
		(m as ShaderMaterial).set_shader_parameter("isle_roof", list)
		(m as ShaderMaterial).set_shader_parameter("isle_n", n)


static var last_three := []
static func set_colours(three: Array) -> void:
	ready()
	if not three.is_empty():
		last_three = three
	if three.is_empty():
		three = last_three
	var five: Array = five()
	var base: Array = cfg.get("default_three", [])
	var k := Vector3.ONE
	if three.size() == 3 and base.size() == 3:
		var a := Vector3.ZERO
		var b := Vector3.ZERO
		for i in 3:
			var p: Color = three[i]
			a += Vector3(p.r, p.g, p.b)
			b += Vector3(base[i][0], base[i][1], base[i][2])
		k = Vector3(a.x / maxf(b.x, 0.01), a.y / maxf(b.y, 0.01), a.z / maxf(b.z, 0.01))
	var names := ["dark", "red", "mid", "pale", "cream"]
	for m in _mat.values():
		for i in mini(5, five.size()):
			var c: Array = five[i]
			(m as ShaderMaterial).set_shader_parameter(names[i], Color(minf(c[0] * k.x, 1.0), minf(c[1] * k.y, 1.0), minf(c[2] * k.z, 1.0)))
	set_islands()


## True while a roof is being drawn the new way and `rmat` is clay.
static func takes(rmat: String) -> bool:
	return (near != null or far != null) and rmat == "roof"


## One slope. `uv` is its outline in metres (u along the eave, v up the slope), `v3` the same corners in 3D.
## `o` is the eave's start in 3D, U along the eave, V up the slope, fn the slope's normal. `thirds`: its triangles, corners by number (none given: a fan).
static func slope(v3: Array, uv: Array, fn: Vector3, U: Vector3, V: Vector3, o: Vector3, seed_c: float, thirds := []) -> void:
	var col := Color(seed_c, 0.0, 0.0, 1.0)
	if far != null:
		if thirds.is_empty():
			for k in range(1, v3.size() - 1):
				thirds.append([0, k, k + 1])
		for t: Array in thirds:
			far.t(v3[t[0]], v3[t[1]], v3[t[2]], fn, fn, fn, uv[t[0]], uv[t[1]], uv[t[2]], col, fn)
	if near == null:
		return
	var s := near
	var umin := 1e9
	var umax := -1e9
	for q in uv:
		umin = minf(umin, q.x)
		umax = maxf(umax, q.x)
	# does the outline's order turn the same way as U x V . fn? Then strips keep its order.
	var area := 0.0
	var m := uv.size()
	for i in m:
		var a: Vector2 = uv[i]
		var b: Vector2 = uv[(i + 1) % m]
		area += a.x * b.y - b.x * a.y
	var keep := (area > 0.0) == (U.cross(V).dot(fn) < 0.0)
	var c0 := int(floorf(umin / W))
	var c1 := int(ceilf(umax / W))
	var nk := _ks.size()
	var normals := []
	for i in nk:
		normals.append((fn - U * _kd[i]).normalized())
	var poly := PackedVector2Array(uv)
	for c in range(c0, c1):
		var colp := _clipx(poly, c * W, (c + 1) * W)
		if colp.size() < 3:
			continue
		for i in nk - 1:
			var u0: float = (c + _ks[i]) * W
			var u1: float = (c + _ks[i + 1]) * W
			var p := _clipx(colp, u0, u1)
			var pn := p.size()
			if pn < 3:
				continue
			var h0: float = _kh[i]
			var h1: float = _kh[i + 1]
			var n0: Vector3 = normals[i]
			var n1: Vector3 = normals[i + 1]
			var inv := 1.0 / (u1 - u0)
			var P := PackedVector3Array()
			var N := PackedVector3Array()
			P.resize(pn)
			N.resize(pn)
			for j in pn:
				var q := p[j]
				var tt := clampf((q.x - u0) * inv, 0.0, 1.0)
				P[j] = o + U * q.x + V * q.y + fn * lerpf(h0, h1, tt)
				N[j] = n0.lerp(n1, tt).normalized()
			for k in range(1, pn - 1):
				if keep:
					s.v.append(P[0]); s.v.append(P[k]); s.v.append(P[k + 1])
					s.n.append(N[0]); s.n.append(N[k]); s.n.append(N[k + 1])
					s.uv.append(p[0]); s.uv.append(p[k]); s.uv.append(p[k + 1])
				else:
					s.v.append(P[0]); s.v.append(P[k + 1]); s.v.append(P[k])
					s.n.append(N[0]); s.n.append(N[k + 1]); s.n.append(N[k])
					s.uv.append(p[0]); s.uv.append(p[k + 1]); s.uv.append(p[k])
				s.c.append(col); s.c.append(col); s.c.append(col)
		# the open end of the cover at the eave, only where this column's foot really is the eave
		var e0 := Vector2(c * W + 0.02, 0.01)
		var e1 := Vector2(c * W + COVER * W - 0.02, 0.01)
		if Geometry2D.is_point_in_polygon(e0, poly) and Geometry2D.is_point_in_polygon(e1, poly):
			_end(s, c, o, U, V, fn, col)


## Keep the part of a convex polygon with lo <= x <= hi.
static func _clipx(poly: PackedVector2Array, lo: float, hi: float) -> PackedVector2Array:
	var r := PackedVector2Array()
	var m := poly.size()
	for i in m:
		var p := poly[i]
		var q := poly[(i + 1) % m]
		if p.x >= lo:
			r.append(p)
		if (p.x < lo) != (q.x < lo):
			r.append(p + (q - p) * ((lo - p.x) / (q.x - p.x)))
	var r2 := PackedVector2Array()
	m = r.size()
	for i in m:
		var p := r[i]
		var q := r[(i + 1) % m]
		if p.x <= hi:
			r2.append(p)
		if (p.x > hi) != (q.x > hi):
			r2.append(p + (q - p) * ((hi - p.x) / (q.x - p.x)))
	return r2


static func _end(s: Sink, c: int, o: Vector3, U: Vector3, V: Vector3, fn: Vector3, col: Color) -> void:
	var u0 := c * W
	var m := 6
	var at := func(q: Vector2, h: float) -> Vector3: return o + U * q.x + V * q.y + fn * h
	for i in m:
		var f0 := COVER * (0.5 - 0.5 * cos(PI * i / m))
		var f1 := COVER * (0.5 - 0.5 * cos(PI * (i + 1) / m))
		var a := Vector2(u0 + f0 * W, 0.0)
		var b := Vector2(u0 + f1 * W, 0.0)
		var p0 := prof(f0)
		var p1 := prof(f1)
		for ring in [[0.0, 0.03, 0.5], [0.03, 9.0, 1.0]]:
			var A: Vector3 = at.call(a, maxf(p0 - ring[0], -DIP))
			var B: Vector3 = at.call(b, maxf(p1 - ring[0], -DIP))
			var C: Vector3 = at.call(b, maxf(p1 - ring[1], -DIP))
			var D: Vector3 = at.call(a, maxf(p0 - ring[1], -DIP))
			var lc := Color(col.r, 0.0, ring[2], 1.0)
			s.t(A, B, C, -V, -V, -V, a, b, b, lc, -V)
			s.t(A, C, D, -V, -V, -V, a, b, a, lc, -V)


## The round tiles along a ridge or down a roof's edge, from a to b. `verge` = a sloping edge (slimmer).
static func cap(a: Vector3, b: Vector3, seed_c: float, verge: bool) -> void:
	var dir := (b - a).normalized()
	var side := dir.cross(Vector3.UP).normalized()
	var up := side.cross(dir).normalized()
	var len := a.distance_to(b)
	if far != null:                                      # the same plain box as before, in the roof's own colours
		var s1 := far
		var col1 := Color(seed_c, 0.25, 0.0, 1.0)
		_skirt(s1, a, dir, side, up, len, 0.119, 0.03, seed_c)
		var mm := (a + b) * 0.5 + up * 0.03
		for f in [[up, side, 0.055, 0.12], [side, up, 0.12, 0.055], [-side, up, 0.12, 0.055]]:
			var nn: Vector3 = f[0]
			var tt: Vector3 = f[1]
			var cc: Vector3 = mm + nn * f[2]
			var p := [cc - dir * len * 0.5 - tt * f[3], cc + dir * len * 0.5 - tt * f[3], cc + dir * len * 0.5 + tt * f[3], cc - dir * len * 0.5 + tt * f[3]]
			s1.t(p[0], p[1], p[2], nn, nn, nn, Vector2(0.1, 0), Vector2(0.1, len), Vector2(0.1, len), col1, nn)
			s1.t(p[0], p[2], p[3], nn, nn, nn, Vector2(0.1, 0), Vector2(0.1, len), Vector2(0.1, 0), col1, nn)
	if near == null:
		return
	var s := near
	var rad := 0.125 if verge else 0.15
	var base := a + up * (0.045 if verge else 0.06)
	_skirt(s, base, dir, side, up, len, rad * 0.97, 0.11, seed_c)
	var cnt := maxi(1, int(round(len / 0.46)))
	var l := len / cnt
	var segs := 8
	var col := Color(seed_c, 0.25, 0.0, 1.0)
	var lc := Color(seed_c, 0.25, 0.5, 1.0)
	var dc := Color(seed_c, 0.25, 0.9, 1.0)
	var r0 := rad * 1.07                                 # the wide end laps over the tile before
	var r1 := rad * 0.95
	var ring := []
	for i in segs + 1:
		var an := PI * i / segs
		ring.append(side * cos(an) + up * sin(an))
	for k in cnt:
		var t0 := k * l - (0.05 if k > 0 else 0.0)
		var t1 := (k + 1) * l
		var uv0 := Vector2(0.1, (k + 0.02) * L)
		var uv1 := Vector2(0.1, (k + 0.98) * L)
		var p0 := base + dir * t0
		var p1 := base + dir * t1
		for i in segs:
			var n0: Vector3 = ring[i]
			var n1: Vector3 = ring[i + 1]
			var mid := n0 + n1
			s.t(p0 + n0 * r0, p0 + n1 * r0, p1 + n1 * r1, n0, n1, n1, uv0, uv0, uv1, col, mid)
			s.t(p0 + n0 * r0, p1 + n1 * r1, p1 + n0 * r1, n0, n1, n0, uv0, uv1, uv1, col, mid)
			s.t(p0 + n0 * r0, p0 + n1 * r0, p0 + n1 * (r0 - 0.03), -dir, -dir, -dir, uv0, uv0, uv0, lc, -dir)
			s.t(p0 + n0 * r0, p0 + n1 * (r0 - 0.03), p0 + n0 * (r0 - 0.03), -dir, -dir, -dir, uv0, uv0, uv0, lc, -dir)
			if k == 0:
				s.t(p0 + dir * 0.02, p0 + dir * 0.02 + n0 * (r0 - 0.02), p0 + dir * 0.02 + n1 * (r0 - 0.02), -dir, -dir, -dir, uv0, uv0, uv0, dc, -dir)
			if k == cnt - 1:
				s.t(p1, p1 + n0 * r1, p1 + n1 * r1, dir, dir, dir, uv1, uv1, uv1, col, dir)


## Mortar under a row of edge tiles: closes the sides and the underside, so nothing shows through from below.
static func _skirt(s: Sink, a: Vector3, dir: Vector3, side: Vector3, up: Vector3, len: float, r: float, drop: float, seed_c: float) -> void:
	var col := Color(seed_c, 0.25, 0.5, 1.0)
	var z := Vector2.ZERO
	var b := a + dir * len
	for sg in [-1.0, 1.0]:
		var o: Vector3 = side * r * sg
		var nn: Vector3 = side * sg
		s.t(a + o, b + o, b + o - up * drop, nn, nn, nn, z, z, z, col, nn)
		s.t(a + o, b + o - up * drop, a + o - up * drop, nn, nn, nn, z, z, z, col, nn)
	var d := -up * drop
	s.t(a - side * r + d, b - side * r + d, b + side * r + d, -up, -up, -up, z, z, z, col, -up)
	s.t(a - side * r + d, b + side * r + d, a + side * r + d, -up, -up, -up, z, z, z, col, -up)


## The chimney's clay top in the roof's own colours, not bright orange.
static func dull(mb: MeshBuilder) -> void:
	for d in [mb.surf, mb.placed]:
		if d.has("paint"):
			var cs: PackedColorArray = d.paint.c
			for i in cs.size():
				if cs[i].r > cs[i].b * 1.8 and cs[i].r > 0.6:
					cs[i] = Color(0.62, 0.42, 0.33)
			d.paint.c = cs


## H3: the ridges and edges of a slate roof in slate, not in clay.
static func slate(mb: MeshBuilder) -> void:
	for d in [mb.surf, mb.placed]:
		if d.has("paint"):
			var cs: PackedColorArray = d.paint.c
			for i in cs.size():
				if cs[i].r > cs[i].b * 1.8 and cs[i].r > 0.5:
					cs[i] = Color(0.33, 0.345, 0.37)
			d.paint.c = cs


## Hang a finished roof on its house. With R2 the near one shows only close up, the far one only far off.
static func attach(root: Node3D, s: Sink, k: int) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = "RoofTilesNear" if k == 2 else "RoofTilesFar"
	mi.mesh = s.mesh(material(k))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	if bool(cfg.get("swap", false)):
		# v1.278: no waiting margin on either. With one, a house first seen from just about far_from away showed neither
		# roof (each waited for the camera to go well past the line). The two overlap by half a metre instead, and the
		# far one shows from close up too until the near one is there (pump).
		if k == 2:
			mi.visibility_range_end = far_from + 0.5
			var f := root.get_node_or_null("RoofTilesFar") as MeshInstance3D
			if f:
				f.visibility_range_begin = far_from
	root.add_child(mi)
	return mi


## A near roof to build later: `draw` re-draws the roof with `near` set. Until then the far roof shows.
static func later(root: Node3D, draw: Callable, warp := Callable()) -> void:
	queue.append([root, draw, warp])


## R3: a bent house (scripts/crook.gd) bends its roof's tiles too, corner by corner.
static func bend(s: Sink, warp: Callable) -> void:
	if not warp.is_valid():
		return
	for i in s.v.size():
		s.v[i] = warp.call(s.v[i])


## Build queued near roofs for up to per_frame_ms (or all of them with ms < 0).
static func pump(ms := -2.0) -> void:
	if queue.is_empty():
		return
	var budget := per_frame_ms if ms < -1.0 else ms
	var t0 := Time.get_ticks_usec()
	while not queue.is_empty():
		var job: Array = queue.pop_front()
		var root = job[0]
		if not is_instance_valid(root) or (root as Node).is_queued_for_deletion():
			continue
		var t1 := Time.get_ticks_usec()
		near = Sink.new()
		var oldfar := far
		far = null
		(job[1] as Callable).call()
		var s := near
		near = null
		far = oldfar
		bend(s, job[2])
		attach(root, s, 2)
		if not bool(cfg.get("swap", false)):            # R1: no far view yet: the flat roof only fills in until this is ready
			var f := (root as Node).get_node_or_null("RoofTilesFar")
			if f:
				f.visible = false
		built += 1
		build_ms += (Time.get_ticks_usec() - t1) / 1000.0
		if budget >= 0.0 and (Time.get_ticks_usec() - t0) / 1000.0 > budget:
			break


## R3: the clay-roof materials on Blender models (data/roofs.json models.slots): only their colour is matched.
static func model_slots() -> Array:
	ready()
	return cfg.get("models", {}).get("slots", [])


static var _tex_mean := {}

## The colour to give a model's clay so that, with its own picture, it comes out at the tiled roof's average colour.
## Never above 1 (engine-facts: multipliers above 1 differ between the two renderers).
static func model_tint(src: StandardMaterial3D, col: Color) -> Color:
	var mean := Color(1, 1, 1)
	if src.albedo_texture:
		var p := src.albedo_texture.resource_path
		var known: Array = cfg.get("models", {}).get("clay", {}).get(p.get_file(), [])   # V1: written down, so that packing the picture for the card changes no roof
		if not _tex_mean.has(p) and known.size() == 3:
			_tex_mean[p] = Color(known[0], known[1], known[2])
		if not _tex_mean.has(p):
			var img := src.albedo_texture.get_image()
			if img:
				img = img.duplicate()
				if img.is_compressed():
					img.decompress()
				img.resize(1, 1, Image.INTERPOLATE_BILINEAR)
				_tex_mean[p] = img.get_pixel(0, 0)
			else:
				_tex_mean[p] = Color(1, 1, 1)
		mean = _tex_mean[p]
	var five: Array = five()
	if five.size() < 5:
		return col
	var k := float(cfg.get("models", {}).get("shade", 0.85))
	var t := Color(lerpf(five[2][0], five[3][0], 0.42) * k, lerpf(five[2][1], five[3][1], 0.42) * k, lerpf(five[2][2], five[3][2], 0.42) * k)
	var now := Color(col.r * mean.r, col.g * mean.g, col.b * mean.b)
	return Color(clampf(col.r * t.r / maxf(now.r, 0.01), 0.0, 1.0), clampf(col.g * t.g / maxf(now.g, 0.01), 0.0, 1.0), clampf(col.b * t.b / maxf(now.b, 0.01), 0.0, 1.0))
