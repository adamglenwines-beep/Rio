class_name Church
extends RefCounted
## Two churches for comparing levels: a rustic level 1 chapel and a fuller parish church.
## Local coordinates: origin at the middle of the front step line, front faces +z.

const UP := Vector3.UP
const X := Vector3.RIGHT
const Z := Vector3.BACK
const MARBLE := Color(0.90, 0.88, 0.83)
const DARK := Color(0.30, 0.33, 0.35)
const STONE := Color(0.80, 0.76, 0.67)


# ------------------------------------------------------------ wall with real holes

static func hole(shape: String, u0: float, u1: float, v0: float, v1: float) -> Dictionary:
	# shape "rect": v1 is the top. "arch": v1 is the springing, a half-circle sits on it.
	# shape "round": a circle inside the square u0..u1 / v0..v1.
	var top := v1
	if shape == "arch":
		top = v1 + (u1 - u0) * 0.5
	return {"shape": shape, "u0": u0, "u1": u1, "v0": v0, "v1": v1, "top": top}


static func arc_points(h: Dictionary, segs := 16) -> Array:
	var pts := []
	var cu: float = (h.u0 + h.u1) * 0.5
	var rad: float = (h.u1 - h.u0) * 0.5
	if h.shape == "arch":
		for k in segs + 1:
			var a := PI * k / segs
			pts.append(Vector2(cu + rad * cos(a), h.v1 + rad * sin(a)))
	elif h.shape == "round":
		var cv: float = (h.v0 + h.top) * 0.5
		for k in segs * 2 + 1:
			var a2 := TAU * k / (segs * 2)
			pts.append(Vector2(cu + rad * cos(a2), cv + rad * sin(a2)))
	return pts


## Flat wall on the plane through `o` (right = r, outward = n) with holes cut through it.
## Reveals go back `depth`. With `inner`, the back face is drawn too (for open belfries).
static func wall(mb: MeshBuilder, mat: String, o: Vector3, r: Vector3, n: Vector3, w: float, hgt: float,
		holes: Array, depth: float, inner := false, col := Color.WHITE) -> void:
	var p := func(u: float, v: float, d: float) -> Vector3:
		return o + r * u + UP * v + n * d
	var us := [0.0, w]
	var vs := [0.0, hgt]
	for h in holes:
		us.append(h.u0); us.append(h.u1); vs.append(h.v0); vs.append(h.top)
	us.sort(); vs.sort()
	var polys := []
	for i in us.size() - 1:
		for j in vs.size() - 1:
			var u0: float = us[i]
			var u1: float = us[i + 1]
			var v0: float = vs[j]
			var v1: float = vs[j + 1]
			if u1 - u0 < 0.0005 or v1 - v0 < 0.0005:
				continue
			var cu := (u0 + u1) * 0.5
			var cv := (v0 + v1) * 0.5
			var inside := false
			for h in holes:
				if cu > h.u0 and cu < h.u1 and cv > h.v0 and cv < h.top:
					inside = true
					break
			if not inside:
				polys.append([Vector2(u0, v0), Vector2(u1, v0), Vector2(u1, v1), Vector2(u0, v1)])
	var dk := Color(col.r * 0.62, col.g * 0.61, col.b * 0.60)
	for h in holes:
		var pts := arc_points(h)
		var cu2: float = (h.u0 + h.u1) * 0.5
		if h.shape == "rect":
			mb.quad(mat, p.call(h.u0, h.top, 0), p.call(h.u1, h.top, 0), p.call(h.u1, h.top, -depth), p.call(h.u0, h.top, -depth), -UP, dk)
		if h.shape != "round":
			mb.quad(mat, p.call(h.u0, h.v0, 0), p.call(h.u0, h.v1, 0), p.call(h.u0, h.v1, -depth), p.call(h.u0, h.v0, -depth), r, dk)
			mb.quad(mat, p.call(h.u1, h.v0, 0), p.call(h.u1, h.v1, 0), p.call(h.u1, h.v1, -depth), p.call(h.u1, h.v0, -depth), -r, dk)
			mb.quad(mat, p.call(h.u0, h.v0, 0), p.call(h.u1, h.v0, 0), p.call(h.u1, h.v0, -depth), p.call(h.u0, h.v0, -depth), UP, dk)
		var cv2: float = h.v1 if h.shape == "arch" else (h.v0 + h.top) * 0.5
		for k in pts.size() - 1:
			var a0: Vector2 = pts[k]
			var a1: Vector2 = pts[k + 1]
			var mid := (a0 + a1) * 0.5
			var inward := -(r * (mid.x - cu2) + UP * (mid.y - cv2)).normalized()
			mb.quad(mat, p.call(a0.x, a0.y, 0), p.call(a1.x, a1.y, 0), p.call(a1.x, a1.y, -depth), p.call(a0.x, a0.y, -depth), inward, dk)
			var corner := Vector2(h.u1 if mid.x > cu2 else h.u0, h.top if mid.y > cv2 else h.v0)
			polys.append([corner, a0, a1])
	for poly in polys:
		if poly.size() == 4:
			mb.quad(mat, p.call(poly[0].x, poly[0].y, 0), p.call(poly[1].x, poly[1].y, 0), p.call(poly[2].x, poly[2].y, 0), p.call(poly[3].x, poly[3].y, 0), n, col)
			if inner:
				mb.quad(mat, p.call(poly[0].x, poly[0].y, -depth), p.call(poly[1].x, poly[1].y, -depth), p.call(poly[2].x, poly[2].y, -depth), p.call(poly[3].x, poly[3].y, -depth), -n, dk)
		else:
			mb.tri(mat, p.call(poly[0].x, poly[0].y, 0), p.call(poly[1].x, poly[1].y, 0), p.call(poly[2].x, poly[2].y, 0), n, col)
			if inner:
				mb.tri(mat, p.call(poly[0].x, poly[0].y, -depth), p.call(poly[1].x, poly[1].y, -depth), p.call(poly[2].x, poly[2].y, -depth), -n, dk)


## Ring of stone blocks round a circle or half-circle on a wall plane.
static func ring(mb: MeshBuilder, c: Vector3, r: Vector3, n: Vector3, r0: float, r1: float, out: float, count: int,
		a_from: float, a_to: float, cols: Array, bevel := 0.02) -> void:
	for k in count:
		var a0: float = lerp(a_from, a_to, float(k) / count)
		var a1: float = lerp(a_from, a_to, float(k + 1) / count)
		var am := (a0 + a1) * 0.5
		var radial := r * cos(am) + UP * sin(am)
		var tang := -r * sin(am) + UP * cos(am)
		var seg := (a1 - a0) * (r0 + r1) * 0.5
		mb.bbox("stone", c + radial * (r0 + r1) * 0.5 + n * out * 0.5, Vector3(r1 - r0, seg * 1.03, out), Basis(radial, tang, n), cols[k % cols.size()], bevel)


static func bell(mb: MeshBuilder, at: Vector3, s := 1.0) -> void:
	var prof := []
	for q in [Vector2(0.42, 0.0), Vector2(0.44, 0.06), Vector2(0.34, 0.2), Vector2(0.27, 0.45), Vector2(0.22, 0.62),
			Vector2(0.12, 0.72), Vector2(0.001, 0.75)]:
		prof.append(q * s)
	mb.lathe("iron", at, prof, 14, Color(0.62, 0.48, 0.24))
	mb.lathe("iron", at, [Vector2(0.001, -0.05 * s), Vector2(0.06 * s, -0.05 * s), Vector2(0.06 * s, 0.04 * s), Vector2(0.001, 0.04 * s)], 8, Color(0.25, 0.22, 0.18))


static func cross(mb: MeshBuilder, at: Vector3, s: float, mat: String, col: Color) -> void:
	mb.bbox(mat, at + UP * 0.6 * s, Vector3(0.14 * s, 1.2 * s, 0.14 * s), Basis.IDENTITY, col, 0.015)
	mb.bbox(mat, at + UP * 0.82 * s, Vector3(0.7 * s, 0.14 * s, 0.14 * s), Basis.IDENTITY, col, 0.015)


static func cypress(mb: MeshBuilder, rng: RandomNumberGenerator, at: Vector3, hgt: float) -> void:
	mb.box("wood", at + UP * 0.4, Vector3(0.16, 0.8, 0.16), Basis.IDENTITY, Color(0.36, 0.28, 0.2))
	var prof := [Vector2(0.001, 0.7)]
	var n := 12
	for k in n + 1:
		var t := float(k) / n
		var rad: float = 0.72 * pow(sin(PI * clampf(0.12 + t * 0.88, 0.0, 1.0)), 0.7) * (1.0 - t * 0.35) * rng.randf_range(0.88, 1.08)
		prof.append(Vector2(max(rad, 0.02), lerp(0.75, hgt, t)))
	prof.append(Vector2(0.001, hgt + 0.25))
	mb.lathe("paint", at, prof, 11, Color(0.17, 0.31, 0.21))
	# a few darker tufts break the smooth outline
	for k in 10:
		var a := rng.randf() * TAU
		var y := rng.randf_range(1.2, hgt * 0.85)
		var rr: float = 0.55 * (1.0 - y / hgt * 0.6)
		mb.blob("paint", at + Vector3(cos(a) * rr, y, sin(a) * rr), Vector3(0.22, 0.4, 0.22), Color(0.14, 0.27, 0.18), rng, 6, 4)


## Ligurian pebble mosaic (risseu) laid in rings in front of the door.
static func risseu(mb: MeshBuilder, c: Vector3, radius: float) -> void:
	var rings := 7
	var segs := 32
	var light := Color(0.86, 0.84, 0.78)
	var dark := Color(0.34, 0.36, 0.38)
	for ri in rings:
		var r0 := radius * ri / rings
		var r1 := radius * (ri + 1) / rings
		for k in segs:
			var a0 := TAU * k / segs
			var a1 := TAU * (k + 1) / segs
			var is_dark := ((k + ri * 2) / 2) % 2 == 0
			if ri == 0:
				is_dark = k % 4 < 2
			if ri == rings - 1:
				is_dark = false
			var col := dark if is_dark else light
			var y := c.y + 0.02
			var p0 := Vector3(c.x + cos(a0) * r0, y, c.z + sin(a0) * r0)
			var p1 := Vector3(c.x + cos(a1) * r0, y, c.z + sin(a1) * r0)
			var p2 := Vector3(c.x + cos(a1) * r1, y, c.z + sin(a1) * r1)
			var p3 := Vector3(c.x + cos(a0) * r1, y, c.z + sin(a0) * r1)
			if ri == 0:
				mb.tri("pebble", p0, p2, p3, UP, col)
			else:
				mb.quad("pebble", p0, p1, p2, p3, UP, col)
	mb.lathe("stone", c, [Vector2(radius + 0.35, 0.0), Vector2(radius + 0.35, 0.04), Vector2(radius, 0.04)], 32, STONE)


static func double_door(mb: MeshBuilder, p: Callable, basis: Basis, n: Vector3, u0: float, u1: float, v0: float, v1: float,
		depth: float, col: Color) -> void:
	mb.quad("wood", p.call(u0, v0, -depth), p.call(u1, v0, -depth), p.call(u1, v1, -depth), p.call(u0, v1, -depth), n, col.darkened(0.3))
	var cu := (u0 + u1) * 0.5
	for side in 2:
		var a := u0 + 0.04 if side == 0 else cu + 0.02
		var b := cu - 0.02 if side == 0 else u1 - 0.04
		var m := (a + b) * 0.5
		mb.bbox("wood", p.call(m, (v0 + v1) * 0.5, -depth + 0.04), Vector3(b - a, v1 - v0 - 0.04, 0.07), basis, col, 0.012)
		var rows := 3
		for k in rows:
			var y0: float = lerp(v0 + 0.14, v1 - 0.14, float(k) / rows)
			var y1: float = lerp(v0 + 0.14, v1 - 0.14, float(k + 1) / rows)
			mb.bbox("wood", p.call(m, (y0 + y1) * 0.5, -depth + 0.09), Vector3(b - a - 0.24, y1 - y0 - 0.14, 0.05), basis, col.lightened(0.06), 0.02)
			for sx in [-1.0, 1.0]:
				mb.blob("iron", p.call(m + sx * ((b - a) * 0.5 - 0.06), y0 + 0.02, -depth + 0.09), Vector3(0.025, 0.025, 0.025), Color(0.2, 0.18, 0.15), null, 5, 3)
		mb.lathe("iron", p.call(cu + (-0.12 if side == 0 else 0.12), v0 + 1.1, -depth + 0.1), [Vector2(0.001, -0.02), Vector2(0.05, -0.02), Vector2(0.05, 0.02), Vector2(0.001, 0.02)], 8, Color(0.6, 0.5, 0.25))


# ------------------------------------------------------------ level 2: parish church

static func build_parish(mb: MeshBuilder, rng: RandomNumberGenerator) -> void:
	var w := 10.0
	var hr := 9.2
	var o := Vector3(-w / 2, 0, 0)
	var basis := Basis(X, UP, Z)
	var p := func(u: float, v: float, d: float) -> Vector3:
		return o + X * u + UP * v + Z * d
	var rv := 0.33
	var portal := hole("arch", 3.9, 6.1, 0.54, 3.2)
	var rose := hole("round", 3.75, 6.25, 5.45, 7.95)
	var niche_l := hole("arch", 1.28, 2.18, 2.3, 3.5)
	var niche_r := hole("arch", 7.82, 8.72, 2.3, 3.5)
	wall(mb, "wall", o, X, Z, w, hr, [portal, rose, niche_l, niche_r], rv)
	var apex := hr + (w / 2) * tan(deg_to_rad(30.0))
	mb.tri("wall", p.call(0, hr, 0), p.call(w, hr, 0), p.call(w / 2, apex, 0), Z)
	mb.quad("wall", p.call(0, 0, 0), p.call(0, hr, 0), p.call(0, hr, -0.45), p.call(0, 0, -0.45), -X)
	mb.quad("wall", p.call(w, 0, 0), p.call(w, hr, 0), p.call(w, hr, -0.45), p.call(w, 0, -0.45), X)
	mb.tri("wall", p.call(0, hr, -0.45), p.call(w, hr, -0.45), p.call(w / 2, apex, -0.45), -Z)

	# plinth, giant pilasters, entablature
	for seg in [[0.0, 3.25], [6.75, w]]:
		mb.bbox("stone", p.call((seg[0] + seg[1]) * 0.5, 0.32, 0.1), Vector3(seg[1] - seg[0] + 0.1, 0.64, 0.24), basis, STONE.darkened(0.1), 0.03)
		mb.bbox("stone", p.call((seg[0] + seg[1]) * 0.5, 0.69, 0.08), Vector3(seg[1] - seg[0] + 0.06, 0.1, 0.3), basis, STONE, 0.02)
	for cu in [0.45, 3.0, 7.0, 9.55]:
		mb.bbox("stone", p.call(cu, 4.75, 0.07), Vector3(0.66, 7.4, 0.14), basis, STONE.lightened(0.04), 0.03)
		mb.bbox("stone", p.call(cu, 0.95, 0.1), Vector3(0.86, 0.34, 0.2), basis, STONE, 0.04)
		mb.bbox("stone", p.call(cu, 1.17, 0.09), Vector3(0.76, 0.1, 0.18), basis, STONE.darkened(0.04), 0.02)
		mb.bbox("stone", p.call(cu, 8.3, 0.09), Vector3(0.76, 0.12, 0.18), basis, STONE.darkened(0.04), 0.02)
		mb.bbox("stone", p.call(cu, 8.47, 0.11), Vector3(0.92, 0.22, 0.22), basis, STONE, 0.04)
	mb.bbox("stone", p.call(w / 2, 8.74, 0.1), Vector3(w + 0.2, 0.26, 0.2), basis, STONE.darkened(0.03), 0.03)
	mb.bbox("stone", p.call(w / 2, 8.95, 0.16), Vector3(w + 0.36, 0.16, 0.32), basis, STONE, 0.03)
	mb.bbox("stone", p.call(w / 2, 9.11, 0.24), Vector3(w + 0.6, 0.16, 0.48), basis, STONE.lightened(0.03), 0.03)
	# raking cornices of the pediment
	for sgn in [-1.0, 1.0]:
		var a: Vector3 = p.call(w / 2 + sgn * (w / 2 + 0.3), hr + 0.02, 0.0)
		var b: Vector3 = p.call(w / 2, apex + 0.22, 0.0)
		var dn := (b - a).normalized()
		var up: Vector3 = Z.cross(dn).normalized() * sgn
		if up.y < 0:
			up = -up
		var bs := Basis(dn, up, dn.cross(up))
		mb.bbox("stone", (a + b) * 0.5 + Z * 0.22, Vector3((b - a).length() + 0.2, 0.18, 0.5), bs, STONE.lightened(0.03), 0.03)
		mb.bbox("stone", (a + b) * 0.5 - up * 0.16 + Z * 0.14, Vector3((b - a).length(), 0.14, 0.3), bs, STONE.darkened(0.03), 0.03)
		# ball finials on the corners
		var fc: Vector3 = p.call(w / 2 + sgn * (w / 2 - 0.1), hr + 0.2, 0.05)
		mb.lathe("stone", fc, [Vector2(0.22, 0.0), Vector2(0.22, 0.12), Vector2(0.1, 0.2), Vector2(0.1, 0.3), Vector2(0.2, 0.42), Vector2(0.2, 0.56), Vector2(0.001, 0.72)], 10, STONE)
	mb.bbox("stone", p.call(w / 2, apex + 0.42, 0.0), Vector3(0.6, 0.36, 0.5), basis, STONE, 0.04)
	cross(mb, p.call(w / 2, apex + 0.58, 0.0), 1.1, "stone", MARBLE)
	# medallion in the pediment
	var mc: Vector3 = p.call(w / 2, hr + 1.25, 0.0)
	ring(mb, mc, X, Z, 0.42, 0.6, 0.1, 14, 0.0, TAU, [STONE, STONE.darkened(0.05)])
	for k in 14:
		var a0 := TAU * k / 14.0
		var a1 := TAU * (k + 1) / 14.0
		mb.tri("paint", mc + Z * 0.01, mc + (X * cos(a0) + UP * sin(a0)) * 0.42 + Z * 0.01, mc + (X * cos(a1) + UP * sin(a1)) * 0.42 + Z * 0.01, Z, Color(0.42, 0.52, 0.62))

	# portal: striped jambs and voussoirs, columns carrying an outer arch, panelled doors
	var stripes := [MARBLE, DARK]
	var pc: Vector3 = p.call(5.0, 3.2, 0.0)
	ring(mb, pc, X, Z, 1.1, 1.62, 0.18, 15, 0.0, PI, stripes, 0.02)
	ring(mb, pc, X, Z, 1.62, 1.86, 0.3, 11, 0.0, PI, [STONE, STONE.darkened(0.04)], 0.03)
	var k2 := 0
	var yy := 0.54
	while yy < 3.2 - 0.01:
		var bh: float = min(0.333, 3.2 - yy)
		for sgn in [-1.0, 1.0]:
			mb.bbox("stone", p.call(5.0 + sgn * 1.36, yy + bh * 0.5, 0.09), Vector3(0.52, bh, 0.18), basis, stripes[k2 % 2], 0.02)
		yy += bh
		k2 += 1
	for sgn in [-1.0, 1.0]:
		var cc: Vector3 = p.call(5.0 + sgn * 1.76, 0.54, 0.34)
		mb.bbox("stone", cc + UP * 0.12, Vector3(0.46, 0.24, 0.46), Basis.IDENTITY, STONE, 0.03)
		mb.lathe("stone", cc, [Vector2(0.2, 0.24), Vector2(0.2, 0.32), Vector2(0.155, 0.4), Vector2(0.14, 2.3), Vector2(0.16, 2.36), Vector2(0.24, 2.52), Vector2(0.24, 2.6), Vector2(0.001, 2.6)], 14, MARBLE)
		mb.bbox("stone", cc + UP * 2.7, Vector3(0.52, 0.2, 0.56), Basis.IDENTITY, STONE, 0.03)
	double_door(mb, p, basis, Z, 3.9, 6.1, 0.54, 3.2, rv, Color(0.30, 0.24, 0.17))
	mb.bbox("stone", p.call(5.0, 3.26, -rv + 0.1), Vector3(2.2, 0.16, 0.2), basis, MARBLE, 0.03)
	var parc := arc_points(portal)
	for k in parc.size() - 1:
		mb.tri("paint", p.call(5.0, 3.2, -rv), p.call(parc[k].x, parc[k].y, -rv), p.call(parc[k + 1].x, parc[k + 1].y, -rv), Z, Color(0.36, 0.46, 0.58))
	cross(mb, p.call(5.0, 3.45, -rv + 0.03), 0.42, "stone", Color(0.85, 0.72, 0.36))
	for k in 3:
		mb.bbox("stone", Vector3(0, 0.09 + k * 0.18, 1.25 - k * 0.3), Vector3(5.6 - k * 0.9, 0.18, 2.5 - k * 0.6), Basis.IDENTITY, STONE.darkened(0.12 - k * 0.04), 0.035)

	# rose window: deep round reveal, stone tracery, dark jewel-coloured glass
	var rc: Vector3 = p.call(5.0, 6.7, 0.0)
	ring(mb, rc, X, Z, 1.25, 1.52, 0.14, 24, 0.0, TAU, [STONE, STONE.darkened(0.05)], 0.02)
	ring(mb, rc, X, Z, 1.52, 1.64, 0.07, 24, 0.0, TAU, [STONE.lightened(0.04)], 0.015)
	var glass := [Color(0.10, 0.17, 0.36), Color(0.36, 0.10, 0.13), Color(0.12, 0.26, 0.24), Color(0.46, 0.33, 0.10)]
	for k in 24:
		var a0 := TAU * k / 24.0
		var a1 := TAU * (k + 1) / 24.0
		mb.tri("glass", rc - Z * rv, rc - Z * rv + (X * cos(a0) + UP * sin(a0)) * 1.25, rc - Z * rv + (X * cos(a1) + UP * sin(a1)) * 1.25, Z, glass[(k / 2) % 4])
	for k in 12:
		var a := TAU * k / 12.0
		var radial := X * cos(a) + UP * sin(a)
		var tang := -X * sin(a) + UP * cos(a)
		mb.bbox("stone", rc - Z * (rv - 0.07) + radial * 0.78, Vector3(0.95, 0.075, 0.12), Basis(radial, tang, Z), MARBLE, 0.015)
		mb.lathe("stone", rc - Z * (rv - 0.07) + radial * 1.12, [Vector2(0.001, 0)], 4)
	ring(mb, rc - Z * (rv - 0.02), X, Z, 0.2, 0.34, 0.14, 12, 0.0, TAU, [MARBLE], 0.015)
	ring(mb, rc - Z * (rv - 0.02), X, Z, 0.72, 0.8, 0.1, 24, 0.0, TAU, [MARBLE], 0.012)

	# niches with a painted back and a little urn of flowers
	for nh in [niche_l, niche_r]:
		var ncu: float = (nh.u0 + nh.u1) * 0.5
		var npts := arc_points(nh)
		mb.quad("paint", p.call(nh.u0, nh.v0, -rv), p.call(nh.u1, nh.v0, -rv), p.call(nh.u1, nh.v1, -rv), p.call(nh.u0, nh.v1, -rv), Z, Color(0.40, 0.50, 0.62))
		for k in npts.size() - 1:
			mb.tri("paint", p.call(ncu, nh.v1, -rv), p.call(npts[k].x, npts[k].y, -rv), p.call(npts[k + 1].x, npts[k + 1].y, -rv), Z, Color(0.40, 0.50, 0.62))
		ring(mb, p.call(ncu, nh.v1, 0.0), X, Z, 0.45, 0.6, 0.1, 9, 0.0, PI, [STONE, STONE.darkened(0.04)])
		for sgn in [-1.0, 1.0]:
			mb.bbox("stone", p.call(ncu + sgn * 0.525, (nh.v0 + nh.v1) * 0.5, 0.05), Vector3(0.15, nh.v1 - nh.v0, 0.1), basis, STONE, 0.02)
		mb.bbox("stone", p.call(ncu, nh.v0 - 0.07, 0.1), Vector3(1.4, 0.14, 0.3), basis, STONE, 0.03)
		mb.lathe("stone", p.call(ncu, nh.v0, -0.12), [Vector2(0.08, 0.0), Vector2(0.06, 0.1), Vector2(0.16, 0.3), Vector2(0.13, 0.46), Vector2(0.001, 0.46)], 10, MARBLE)
		mb.blob("paint", p.call(ncu, nh.v0 + 0.56, -0.12), Vector3(0.17, 0.14, 0.15), Color(0.30, 0.48, 0.24), rng, 6, 4)
		for k in 5:
			mb.blob("paint", p.call(ncu + rng.randf_range(-0.14, 0.14), nh.v0 + rng.randf_range(0.56, 0.72), -0.08 + rng.randf_range(-0.05, 0.05)), Vector3(0.05, 0.05, 0.05), Color(0.90, 0.88, 0.80), rng, 5, 3)

	# buttresses down the nave sides, a round apse behind
	for k in 5:
		for sgn in [-1.0, 1.0]:
			mb.bbox("stone", Vector3(sgn * 4.78, 4.2, -0.9 - k * 3.85), Vector3(0.3, 8.4, 0.75), Basis.IDENTITY, STONE.lightened(0.02), 0.04)
			mb.taper("stone", Vector3(sgn * 4.78, 8.4, -0.9 - k * 3.85), Vector2(0.3, 0.75), Vector2(0.05, 0.75), 0.4, Basis.IDENTITY, STONE, Vector3(-sgn * 0.12, 0, 0))
	mb.lathe("wall", Vector3(0, 0, -16.6), [Vector2(3.3, 0.0), Vector2(3.3, 6.4)], 20)
	mb.lathe("stone", Vector3(0, 0, -16.6), [Vector2(3.4, 6.3), Vector2(3.5, 6.6), Vector2(3.3, 6.6)], 20, STONE)
	mb.lathe("paint", Vector3(0, 0, -16.6), [Vector2(3.6, 6.6), Vector2(0.001, 8.4)], 20, Color(0.78, 0.42, 0.27))

	_tower(mb, rng, Vector3(7.7, 0, -7.0))

	# forecourt: pebble mosaic, low walls, cypresses, lamps, pots
	risseu(mb, Vector3(0, 0, 5.6), 3.6)
	for sgn in [-1.0, 1.0]:
		mb.bbox("stone", Vector3(sgn * 6.4, 0.45, 5.0), Vector3(0.45, 0.9, 9.6), Basis.IDENTITY, STONE.darkened(0.08), 0.04)
		mb.bbox("stone", Vector3(sgn * 6.4, 0.95, 5.0), Vector3(0.6, 0.12, 9.8), Basis.IDENTITY, STONE, 0.03)
		mb.bbox("stone", Vector3(sgn * 6.4, 0.7, 9.9), Vector3(0.7, 1.4, 0.7), Basis.IDENTITY, STONE, 0.05)
		mb.lathe("stone", Vector3(sgn * 6.4, 1.4, 9.9), [Vector2(0.3, 0.0), Vector2(0.3, 0.1), Vector2(0.14, 0.2), Vector2(0.26, 0.42), Vector2(0.001, 0.62)], 10, STONE)
		cypress(mb, rng, Vector3(sgn * 5.5, 0, 1.2), 7.0)
		Props.lantern(mb, p.call(5.0 + sgn * 2.55, 3.3, 0.14), Z)
		Props.pot_row(mb, rng, Vector3(sgn * 3.6, 0, 0.6), Vector3(sgn * 4.6, 0, 0.6), 3, Z)
		Props.bench(mb, Vector3(sgn * 5.6, 0, 6.2), -sgn * PI * 0.5)


static func _tower(mb: MeshBuilder, rng: RandomNumberGenerator, c: Vector3) -> void:
	var s := 4.2
	var h1 := 13.0
	var h2 := 17.4
	var sides := [[Vector3(-s / 2, 0, s / 2), X, Z], [Vector3(s / 2, 0, s / 2), -Z, X], [Vector3(s / 2, 0, -s / 2), -X, -Z], [Vector3(-s / 2, 0, -s / 2), Z, -X]]
	for i in 4:
		var sd: Array = sides[i]
		var o: Vector3 = c + sd[0]
		var r: Vector3 = sd[1]
		var n: Vector3 = sd[2]
		var basis := Basis(r, UP, n)
		var slits := [hole("rect", 1.9, 2.3, 4.2, 5.4), hole("rect", 1.9, 2.3, 8.2, 9.4)]
		wall(mb, "wall", o, r, n, s, h1, slits, 0.3)
		for sl in slits:
			mb.quad("paint", o + r * sl.u0 + UP * sl.v0 - n * 0.3, o + r * sl.u1 + UP * sl.v0 - n * 0.3, o + r * sl.u1 + UP * sl.top - n * 0.3, o + r * sl.u0 + UP * sl.top - n * 0.3, n, Color(0.07, 0.07, 0.09))
			mb.bbox("stone", o + r * 2.1 + UP * (sl.v0 - 0.06) + n * 0.06, Vector3(0.7, 0.12, 0.2), basis, STONE, 0.02)
		# belfry stage: an open arch on every side, drawn inside and out
		var arch := hole("arch", 1.1, 3.1, 0.75, 2.5)
		wall(mb, "wall", o + UP * h1, r, n, s, h2 - h1, [arch], 0.45, true)
		ring(mb, o + UP * (h1 + 2.5) + r * 2.1, r, n, 1.0, 1.26, 0.1, 11, 0.0, PI, [STONE, STONE.darkened(0.05)])
		for sgn in [-1.0, 1.0]:
			mb.bbox("stone", o + UP * (h1 + 2.5) + r * (2.1 + sgn * 1.13) + n * 0.06, Vector3(0.34, 0.16, 0.14), basis, STONE, 0.02)
		mb.bbox("stone", o + UP * (h1 + 0.72) + r * 2.1 - n * 0.2, Vector3(2.0, 0.12, 0.6), basis, STONE, 0.02)
		for k in 7:
			mb.lathe("stone", o + UP * (h1 + 0.78) + r * (1.25 + k * 0.283) - n * 0.2, [Vector2(0.06, 0.0), Vector2(0.09, 0.12), Vector2(0.05, 0.3), Vector2(0.08, 0.42), Vector2(0.001, 0.42)], 8, MARBLE)
		mb.bbox("stone", o + UP * (h1 + 1.24) + r * 2.1 - n * 0.2, Vector3(2.0, 0.09, 0.3), basis, STONE, 0.02)
		# string courses, cornice, quoins
		for lv in [[0.35, 0.7, 0.16], [6.0, 0.22, 0.12], [h1 - 0.1, 0.3, 0.16], [h1 + 0.12, 0.12, 0.26]]:
			mb.bbox("stone", o + UP * lv[0] + r * (s / 2) + n * lv[2] * 0.5, Vector3(s + lv[2] * 2, lv[1], lv[2]), basis, STONE.darkened(0.02), 0.03)
		for lv in [[h2 - 0.22, 0.3, 0.14], [h2 - 0.02, 0.14, 0.3], [h2 + 0.12, 0.14, 0.46]]:
			mb.bbox("stone", o + UP * lv[0] + r * (s / 2) + n * lv[2] * 0.5, Vector3(s + lv[2] * 2, lv[1], lv[2]), basis, STONE.lightened(0.02), 0.03)
		var y := 0.8
		var k3 := 0
		while y < h1 - 0.6:
			var qw := 0.6 if k3 % 2 == 0 else 0.4
			for end in [qw / 2 - 0.03, s - qw / 2 + 0.03]:
				mb.bbox("stone", o + UP * (y + 0.22) + r * end + n * 0.035, Vector3(qw, 0.4, 0.07), basis, STONE.darkened(0.04 * (k3 % 3)), 0.025)
			y += 0.45
			k3 += 1
		for end in [0.3, s - 0.3]:
			mb.bbox("stone", o + UP * ((h1 + h2) * 0.5) + r * end + n * 0.04, Vector3(0.5, h2 - h1 - 0.5, 0.08), basis, STONE, 0.03)
		if i == 0:
			# clock face
			var cc: Vector3 = o + UP * 11.1 + r * 2.1 + n * 0.03
			for k in 24:
				var a0 := TAU * k / 24.0
				var a1 := TAU * (k + 1) / 24.0
				mb.tri("paint", cc, cc + (r * cos(a0) + UP * sin(a0)) * 0.85, cc + (r * cos(a1) + UP * sin(a1)) * 0.85, n, Color(0.93, 0.91, 0.85))
			ring(mb, cc - n * 0.02, r, n, 0.85, 1.02, 0.1, 20, 0.0, TAU, [STONE, STONE.darkened(0.05)])
			for k in 12:
				var a := TAU * k / 12.0
				var radial := r * cos(a) + UP * sin(a)
				mb.box("iron", cc + radial * 0.7 + n * 0.02, Vector3(0.12, 0.035, 0.02), Basis(radial, n.cross(radial), n), Color(0.12, 0.12, 0.14))
			mb.box("iron", cc + (r * 0.17 + UP * 0.2) + n * 0.03, Vector3(0.05, 0.56, 0.02), Basis(r, UP, n) * Basis(Vector3.BACK, deg_to_rad(-40)), Color(0.12, 0.12, 0.14))
			mb.box("iron", cc + (r * -0.2 + UP * 0.12) + n * 0.04, Vector3(0.06, 0.42, 0.02), Basis(r, UP, n) * Basis(Vector3.BACK, deg_to_rad(60)), Color(0.12, 0.12, 0.14))
	# belfry floor and ceiling, bell on its beam
	mb.box("stone", c + UP * (h1 + 0.2), Vector3(s - 0.1, 0.1, s - 0.1), Basis.IDENTITY, STONE.darkened(0.3))
	mb.box("stone", c + UP * (h2 - 0.3), Vector3(s - 0.1, 0.1, s - 0.1), Basis.IDENTITY, STONE.darkened(0.35))
	mb.box("wood", c + UP * (h1 + 3.3), Vector3(s - 0.9, 0.18, 0.18), Basis.IDENTITY, Color(0.36, 0.27, 0.19))
	bell(mb, c + UP * (h1 + 1.55), 1.9)
	# cap: pinnacles, eight-sided drum, small dome, ball and cross
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var pc := c + Vector3(sx * (s / 2 - 0.2), h2 + 0.19, sz * (s / 2 - 0.2))
			mb.bbox("stone", pc + UP * 0.25, Vector3(0.55, 0.5, 0.55), Basis.IDENTITY, STONE, 0.04)
			mb.taper("stone", pc + UP * 0.5, Vector2(0.45, 0.45), Vector2(0.1, 0.1), 1.0, Basis.IDENTITY, STONE.lightened(0.03))
			mb.blob("stone", pc + UP * 1.6, Vector3(0.14, 0.14, 0.14), STONE, null, 8, 5)
	var top := c + UP * (h2 + 0.19)
	mb.lathe("wall", top, [Vector2(1.55, 0.0), Vector2(1.55, 1.3)], 8)
	mb.lathe("stone", top, [Vector2(1.62, 1.25), Vector2(1.75, 1.42), Vector2(1.75, 1.55), Vector2(1.5, 1.55)], 8, STONE)
	var dome := []
	for k in 9:
		var a := (PI * 0.5) * k / 8.0
		dome.append(Vector2(1.62 * cos(a) + 0.001, 1.55 + 1.75 * sin(a)))
	mb.lathe("paint", top, dome, 16, Color(0.74, 0.40, 0.27))
	mb.lathe("stone", top + UP * 3.25, [Vector2(0.16, 0.0), Vector2(0.1, 0.25), Vector2(0.2, 0.42), Vector2(0.2, 0.52), Vector2(0.001, 0.7)], 10, MARBLE)
	cross(mb, top + UP * 3.9, 0.8, "iron", Color(0.15, 0.15, 0.17))


# ------------------------------------------------------------ level 1: rustic chapel extras
# (the stone shell itself is a plain House with a gable roof; see main.gd)

static func build_chapel_extras(mb: MeshBuilder, rng: RandomNumberGenerator, w: float, eave: float, pitch_deg: float) -> void:
	var rough := Color(0.66, 0.63, 0.58)
	var apex := eave + (w / 2) * tan(deg_to_rad(pitch_deg))
	var p := func(u: float, v: float, d: float) -> Vector3:
		return Vector3(u, v, d)
	# small round window over the door
	var oc := Vector3(0, 3.35, 0.0)
	ring(mb, oc, X, Z, 0.26, 0.44, 0.1, 10, 0.0, TAU, [rough, rough.darkened(0.08)], 0.03)
	for k in 10:
		var a0 := TAU * k / 10.0
		var a1 := TAU * (k + 1) / 10.0
		mb.tri("glass", oc + Z * 0.01, oc + (X * cos(a0) + UP * sin(a0)) * 0.26 + Z * 0.01, oc + (X * cos(a1) + UP * sin(a1)) * 0.26 + Z * 0.01, Z, Color(0.10, 0.13, 0.18))
	# bell-cote on the gable: two rough piers, a little arch, the bell, a wooden cross
	var by := apex - 0.25
	for sgn in [-1.0, 1.0]:
		mb.bbox("rubble", Vector3(sgn * 0.55, by + 0.7, -0.1), Vector3(0.36, 1.4, 0.5), Basis.IDENTITY, Color.WHITE, 0.04)
	ring(mb, Vector3(0, by + 1.4, -0.1 - 0.25), X, Z, 0.37, 0.75, 0.5, 7, 0.0, PI, [rough, rough.darkened(0.1), rough.lightened(0.05)], 0.04)
	mb.box("wood", Vector3(0, by + 1.42, -0.1), Vector3(0.8, 0.08, 0.08), Basis.IDENTITY, Color(0.36, 0.27, 0.19))
	bell(mb, Vector3(0, by + 0.72, -0.1), 0.85)
	cross(mb, Vector3(0, by + 2.12, -0.1), 0.7, "wood", Color(0.40, 0.30, 0.21))
	# rough stone slabs along the gable edge
	for sgn in [-1.0, 1.0]:
		var a := Vector3(sgn * (w / 2 + 0.35), eave, 0.02)
		var b := Vector3(sgn * 0.75, apex - 0.42, 0.02)
		var n := 6
		for k in n:
			var q0 := a.lerp(b, float(k) / n)
			var q1 := a.lerp(b, float(k + 1) / n)
			var dn := (q1 - q0).normalized()
			var up: Vector3 = Z.cross(dn)
			if up.y < 0:
				up = -up
			mb.bbox("stone", (q0 + q1) * 0.5 + up * 0.05, Vector3((q1 - q0).length() * 1.02, 0.13 + 0.03 * (k % 2), 0.46), Basis(dn, up, dn.cross(up)), rough.darkened(0.05 * (k % 3)), 0.03)
	# lime-wash that has mostly weathered off round the door
	var lime := Color(0.90, 0.87, 0.80)
	for q in [[-1.5, 0.3, 1.0, 1.5], [0.75, 0.2, 1.1, 1.9], [-1.2, 2.3, 2.3, 0.7], [1.1, 2.5, 0.8, 1.0], [-2.0, 1.6, 0.6, 1.2]]:
		var c0 := Vector3(q[0], q[1], 0.012)
		var segs := 9
		var cc := c0 + Vector3(q[2] * 0.5, q[3] * 0.5, 0)
		for k in segs:
			var a0 := TAU * k / segs
			var a1 := TAU * (k + 1) / segs
			var r0 := rng.randf_range(0.7, 1.05)
			var r1 := rng.randf_range(0.7, 1.05)
			mb.tri("paint", cc, cc + Vector3(cos(a0) * q[2] * 0.5 * r0, sin(a0) * q[3] * 0.5 * r0, 0), cc + Vector3(cos(a1) * q[2] * 0.5 * r1, sin(a1) * q[3] * 0.5 * r1, 0), Z, lime.darkened(rng.randf() * 0.08))
	# dry-stone wall round a small yard, a rough bench, a wayside lantern, a few pots
	for seg in [[Vector3(-4.2, 0, 0.4), Vector3(-4.2, 0, 6.0)], [Vector3(4.2, 0, 0.4), Vector3(4.2, 0, 6.0)], [Vector3(-4.2, 0, 6.0), Vector3(-1.4, 0, 6.0)], [Vector3(1.4, 0, 6.0), Vector3(4.2, 0, 6.0)]]:
		var d: Vector3 = seg[1] - seg[0]
		var cnt := int(d.length() / 0.8)
		for k in cnt:
			var q: Vector3 = seg[0].lerp(seg[1], (k + 0.5) / cnt)
			var hh := rng.randf_range(0.7, 0.95)
			mb.bbox("rubble", q + UP * hh * 0.5, Vector3(d.length() / cnt + 0.04 if abs(d.x) > 0.1 else 0.5, hh, 0.5 if abs(d.x) > 0.1 else d.length() / cnt + 0.04), Basis(UP, rng.randf_range(-0.04, 0.04)), Color.WHITE, 0.06)
	mb.bbox("stone", Vector3(-2.9, 0.42, 0.75), Vector3(1.7, 0.12, 0.5), Basis.IDENTITY, rough, 0.03)
	for sx in [-0.6, 0.6]:
		mb.bbox("rubble", Vector3(-2.9 + sx, 0.18, 0.75), Vector3(0.34, 0.36, 0.44), Basis.IDENTITY, Color.WHITE, 0.04)
	Props.lantern(mb, Vector3(1.15, 2.2, 0.02), Z)
	Props.pot_row(mb, rng, Vector3(1.3, 0, 0.5), Vector3(3.2, 0, 0.5), 4, Z)
	Props.pot(mb, rng, Vector3(-1.2, 0, 0.5), 0.9, 0.0)
	# worn stepping stones up to the door
	for k in 5:
		mb.bbox("stone", Vector3(rng.randf_range(-0.2, 0.2), 0.03, 1.4 + k * 1.0), Vector3(rng.randf_range(1.0, 1.4), 0.06, rng.randf_range(0.7, 0.9)), Basis(UP, rng.randf_range(-0.2, 0.2)), rough.darkened(rng.randf() * 0.1), 0.025)
	cypress(mb, rng, Vector3(-3.3, 0, 4.9), 5.2)
