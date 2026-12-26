extends RefCounted
## TRIAL (K7 design): terraces as a list of walls; ground = f(hill, walls). Home island only.
static var H := 2.4
static var LEAN := 0.24                 # metres of hill height the face takes up
static var TAPER := 3.0
static var walls := []                  # {"E", "line": contour, longer by TAPER at both ends, "len"}
static var cells := {}                  # cell of the 1 m grid -> [[E, Vector4(w at its corners k, k+1, k+n+1, k+n)], ...] by E
static var phi := NAN                   # while the walls' stones are laid: the shift that makes the old formulas fit this wall
static var now := {}

static func hill(p: Vector2) -> float:
	return Island._at(Island.h, p.x, p.y, -24.0)

static func grad(p: Vector2) -> Vector2:
	return Vector2(hill(p + Vector2(1, 0)) - hill(p - Vector2(1, 0)), hill(p + Vector2(0, 1)) - hill(p - Vector2(0, 1))) / 2.0

static func trace(p0: Vector2, E: float, side: float, most: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	var p := p0
	var t := Vector2.ZERO
	for i in int(most / 0.5):
		var g := grad(p)
		var l := g.length_squared()
		if l < 1e-4:
			break
		var way := Vector2(-g.y, g.x).normalized() * side
		if t != Vector2.ZERO and way.dot(t) < -0.2:
			break
		t = way
		p += way * 0.5
		for j in 3:
			g = grad(p)
			p += (g * (E - hill(p)) / maxf(g.length_squared(), 0.01)).limit_length(0.4)
		out.append(p)
	return out

static func on_contour(p: Vector2, E: float) -> Vector2:
	for i in 60:
		var g := grad(p)
		p += (g * (E - hill(p)) / maxf(g.length_squared(), 0.01)).limit_length(0.5)
	return p

static func add(a: Vector2, b: Vector2, E := NAN) -> Dictionary:
	if is_nan(E):
		E = hill(a)
	else:
		a = on_contour(a, E)
	var best := []
	for side in [1.0, -1.0]:
		var L := trace(a, E, side, 120.0)
		for i in L.size():
			var d := L[i].distance_to(b)
			if best.is_empty() or d < best[0]:
				best = [d, side, i]
	var s: float = best[1]
	var line := trace(a, E, -s, TAPER)
	line.reverse()
	line.append(a)
	line.append_array(trace(a, E, s, (best[2] + 1) * 0.5 + TAPER))
	var acc := PackedFloat32Array([0.0])
	for i in range(1, line.size()):
		acc.append(acc[i - 1] + line[i].distance_to(line[i - 1]))
	var w := {"E": E, "line": line, "acc": acc, "len": acc[acc.size() - 1], "a": a, "b": line[line.size() - 1]}
	walls.append(w)
	return w

static func weight(w: Dictionary, p: Vector2) -> float:
	var bd := INF
	var s := 0.0
	var line: PackedVector2Array = w.line
	for i in line.size():
		var d := line[i].distance_squared_to(p)
		if d < bd:
			bd = d
			s = w.acc[i]
	if bd > 18.0 * 18.0:
		return 0.0
	return smoothstep(0.0, TAPER, s) * smoothstep(0.0, TAPER, w.len - s)

## Works out the cells of one wall. Returns the box (grid points) that changed.
static func fill(w: Dictionary) -> Rect2i:
	var n := Island.n
	var half := Island.half
	var box := Rect2(w.line[0], Vector2.ZERO)
	for p in w.line:
		box = box.expand(p)
	box = box.grow(16.0)
	var x0 := maxi(1, int(box.position.x + half))
	var z0 := maxi(1, int(box.position.y + half))
	var x1 := mini(n - 2, int(box.end.x + half) + 1)
	var z1 := mini(n - 2, int(box.end.y + half) + 1)
	var ws := {}
	var E: float = w.E
	var got := Rect2i()
	for iz in range(z0, z1):
		for ix in range(x0, x1):
			var k := iz * n + ix
			var c := [Island.h[k], Island.h[k + 1], Island.h[k + n + 1], Island.h[k + n]]
			if maxf(maxf(c[0], c[1]), maxf(c[2], c[3])) <= E or minf(minf(c[0], c[1]), minf(c[2], c[3])) >= E + H:
				continue
			var q := Vector4.ZERO
			for i in 4:
				var kk: int = [k, k + 1, k + n + 1, k + n][i]
				if not ws.has(kk):
					ws[kk] = weight(w, Vector2(kk % n - half, kk / n - half))
				q[i] = ws[kk]
			if q == Vector4.ZERO:
				continue
			if not cells.has(k):
				cells[k] = []
			cells[k].append([E, q])
			got = Rect2i(ix, iz, 2, 2) if got.size == Vector2i.ZERO else got.merge(Rect2i(ix, iz, 2, 2))
	return got

static func lift(h: float, E: float, w: float) -> float:
	if h <= E or h >= E + H or w <= 0.0:
		return h
	return lerpf(h, E + H * minf(1.0, (h - E) / LEAN), w)

static func apply(x: float, z: float, h: float) -> float:
	var fx := x + Island.half
	var fz := z + Island.half
	var c = cells.get(int(fz) * Island.n + int(fx))
	if c == null or fx < 0.0 or fz < 0.0:
		return h
	var u := fx - int(fx)
	var v := fz - int(fz)
	for b in c:
		if h > b[0] and h < b[0] + H:
			var q: Vector4 = b[1]
			return lift(h, b[0], lerpf(lerpf(q.x, q.y, u), lerpf(q.w, q.z, u), v))
	return h

static func w_at(p: Vector2) -> float:
	return weight(now, p)

## One square metre of ground cut along the walls: like main.gd _terrace_tri, with the levels of the walls in it.
static func cut(m, k: int, P: Array, out: Dictionary) -> void:
	for tri in [[0, 1, 2], [0, 2, 3]]:
		var levels := [-1e9]
		for b in cells[k]:
			levels.append_array([b[0], b[0] + LEAN, b[0] + H])
		levels.append(1e9)
		for li in levels.size() - 1:
			var lo: float = levels[li]
			var hi: float = levels[li + 1]
			if hi - lo < 1e-4:
				continue
			var kind := li % 3                                  # 0 hill, 1 face, 2 flat
			var b: Array = cells[k][li / 3] if kind > 0 else [0.0, Vector4.ZERO]
			if kind == 0 and li > 0 and li / 3 < cells[k].size() and lo >= hi - 1e-4:
				continue
			var q: Vector4 = b[1]
			var poly := []
			for i in tri:
				poly.append(Vector4(P[i].x, P[i].y, P[i].z, q[i]))
			poly = m._clip_k(m._clip_k(poly, lo, 1.0), hi, -1.0)
			if poly.size() < 3:
				continue
			var pts := []
			var tw := 0.0
			for c in poly:
				var y: float = c.z
				if kind == 1:
					y = lerpf(c.z, b[0] + H * clampf((c.z - b[0]) / LEAN, 0.0, 1.0), c.w)
				elif kind == 2:
					y = lerpf(c.z, b[0] + H, c.w)
				pts.append(Vector3(c.x, y, c.y))
				tw += c.w / poly.size()
			var nrm := Vector3.ZERO
			for i in range(1, pts.size() - 1):
				nrm += (pts[i + 1] - pts[0]).cross(pts[i] - pts[0])
			if nrm.length() < 1e-7:
				continue
			nrm = nrm.normalized()
			var wall := kind == 1 and tw > 0.3
			for i in range(1, pts.size() - 1):
				for t in [0, i, i + 1]:
					if wall:
						out.wv.append(pts[t])
						out.wn.append(nrm)
					else:
						out.tv.append(pts[t])
						var fade: float = 1.0 if kind != 2 else 1.0 - smoothstep(0.35, 0.8, poly[t].w)
						out.tn.append(nrm if fade <= 0.0 else nrm.lerp(m._hill_normal(out.hill, poly[t].x, poly[t].y), fade).normalized())
						out.tc.append(Color(poly[t].w if kind == 2 else 0.0, 0.0, 0.0))
