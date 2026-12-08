class_name Props
extends RefCounted

## Every lamp built records where it is, so the scene can put a real light there at night.
static var lamp_points: Array = []
static var lamp_origin := Vector3.ZERO


static func lamp_at(pos: Vector3, energy := 1.0, reach := 9.0) -> void:
	lamp_points.append([lamp_origin + pos, energy, reach])

## Small code-built street furniture: pots, fountain, bench, lantern, washing line, awning.

const UP := Vector3.UP
const TERRACOTTA := Color(0.80, 0.43, 0.27)
const LEAF := Color(0.31, 0.50, 0.24)
const FLOWERS := [Color(0.86, 0.22, 0.45), Color(0.93, 0.36, 0.30), Color(0.78, 0.30, 0.72),
	Color(0.96, 0.78, 0.28), Color(0.95, 0.92, 0.88), Color(0.90, 0.25, 0.25)]
const POT_COLS := [Color(0.80, 0.43, 0.27), Color(0.72, 0.36, 0.24), Color(0.25, 0.45, 0.62),
	Color(0.85, 0.72, 0.35), Color(0.30, 0.52, 0.42), Color(0.86, 0.82, 0.74), Color(0.78, 0.35, 0.30)]


## A pot with something growing in it. `s` is the overall size (1 = knee-high pot).
static func pot(mb: MeshBuilder, rng: RandomNumberGenerator, at: Vector3, s := 1.0, colourful := 0.35) -> void:
	var col: Color = TERRACOTTA.darkened(rng.randf_range(0.0, 0.15))
	if rng.randf() < colourful:
		col = POT_COLS[rng.randi() % POT_COLS.size()]
	var shape := rng.randi() % 3
	var prof := []
	if shape == 0:      # classic flowerpot
		prof = [Vector2(0.001, 0), Vector2(0.14, 0), Vector2(0.20, 0.30), Vector2(0.225, 0.30),
			Vector2(0.225, 0.37), Vector2(0.19, 0.37), Vector2(0.18, 0.33), Vector2(0.001, 0.33)]
	elif shape == 1:    # round-bellied jar
		prof = [Vector2(0.001, 0), Vector2(0.12, 0), Vector2(0.21, 0.12), Vector2(0.24, 0.25),
			Vector2(0.19, 0.38), Vector2(0.17, 0.42), Vector2(0.20, 0.46), Vector2(0.16, 0.46),
			Vector2(0.15, 0.42), Vector2(0.001, 0.42)]
	else:               # low bowl
		prof = [Vector2(0.001, 0), Vector2(0.16, 0), Vector2(0.27, 0.17), Vector2(0.29, 0.17),
			Vector2(0.29, 0.22), Vector2(0.25, 0.22), Vector2(0.24, 0.19), Vector2(0.001, 0.19)]
	var sp := []
	var top := 0.0
	for q in prof:
		sp.append(q * s)
		top = max(top, q.y * s)
	mb.lathe("paint", at, sp, 12, col)
	var plant := rng.randi() % 4
	var c := at + UP * top
	if plant == 0:      # flowering bush
		var fc: Color = FLOWERS[rng.randi() % FLOWERS.size()]
		mb.blob("paint", c + UP * 0.16 * s, Vector3(0.26, 0.2, 0.26) * s, LEAF.darkened(rng.randf() * 0.2), rng)
		for k in 5:
			var o := Vector3(rng.randf_range(-0.2, 0.2), rng.randf_range(0.16, 0.34), rng.randf_range(-0.2, 0.2)) * s
			mb.blob("paint", c + o, Vector3(0.075, 0.06, 0.075) * s, fc, rng, 5, 3)
	elif plant == 1:    # spiky agave
		var g := Color(0.38, 0.55, 0.42).darkened(rng.randf() * 0.15)
		for k in 9:
			var a := TAU * k / 9.0 + rng.randf() * 0.3
			var lean := rng.randf_range(0.35, 1.0)
			var dir := (Vector3(cos(a), 0, sin(a)) * lean + UP).normalized()
			var side := dir.cross(UP).normalized()
			mb.taper("paint", c - UP * 0.02, Vector2(0.09, 0.03) * s, Vector2(0.008, 0.008), rng.randf_range(0.4, 0.6) * s,
				Basis(side, dir, side.cross(dir)), g)
	elif plant == 2:    # green shrub
		mb.blob("paint", c + UP * 0.22 * s, Vector3(0.25, 0.27, 0.25) * s, LEAF.darkened(rng.randf() * 0.25), rng)
		mb.blob("paint", c + UP * 0.42 * s + Vector3(0.05, 0, 0.03) * s, Vector3(0.17, 0.17, 0.17) * s, LEAF.lightened(0.08), rng)
	else:               # trailing geraniums
		var fc2: Color = FLOWERS[rng.randi() % FLOWERS.size()]
		mb.blob("paint", c + UP * 0.1 * s, Vector3(0.28, 0.14, 0.28) * s, LEAF, rng)
		for k in 7:
			var a2 := rng.randf() * TAU
			var o2 := Vector3(cos(a2) * 0.22, rng.randf_range(0.08, 0.22), sin(a2) * 0.22) * s
			mb.blob("paint", c + o2, Vector3(0.07, 0.055, 0.07) * s, fc2, rng, 5, 3)


## A crowd of pots along a line (the favourite-courtyard look).
static func pot_row(mb: MeshBuilder, rng: RandomNumberGenerator, a: Vector3, b: Vector3, count: int,
		out: Vector3) -> void:
	for k in count:
		var t := (k + rng.randf_range(0.2, 0.8)) / count
		var at := a.lerp(b, t) + out * rng.randf_range(0.0, 0.45)
		pot(mb, rng, at, rng.randf_range(0.6, 1.5), 0.45)


static func fountain(mb: MeshBuilder, at: Vector3) -> void:
	var st := Color(0.83, 0.79, 0.71)
	# basin wall
	mb.lathe("stone", at, [Vector2(2.35, 0), Vector2(2.4, 0.1), Vector2(2.25, 0.16), Vector2(2.25, 0.5),
		Vector2(2.38, 0.56), Vector2(2.38, 0.68), Vector2(1.98, 0.68), Vector2(1.98, 0.3)], 28, st)
	mb.lathe("water", at, [Vector2(1.98, 0.5), Vector2(0.001, 0.5)], 28, Color(0.30, 0.56, 0.60))
	# step ring
	mb.lathe("stone", at, [Vector2(2.9, 0), Vector2(2.9, 0.1), Vector2(2.35, 0.1)], 28, st.darkened(0.1))
	# stem and two bowls
	mb.lathe("stone", at, [Vector2(0.5, 0.3), Vector2(0.42, 0.7), Vector2(0.3, 0.85), Vector2(0.24, 1.25),
		Vector2(0.34, 1.4), Vector2(1.05, 1.62), Vector2(1.12, 1.72), Vector2(1.0, 1.72), Vector2(0.3, 1.58),
		Vector2(0.2, 1.62), Vector2(0.17, 2.1), Vector2(0.26, 2.2), Vector2(0.6, 2.32), Vector2(0.66, 2.42),
		Vector2(0.56, 2.42), Vector2(0.14, 2.32), Vector2(0.1, 2.5), Vector2(0.13, 2.62), Vector2(0.001, 2.7)], 20, st)
	mb.lathe("water", at, [Vector2(0.98, 1.69), Vector2(0.25, 1.69)], 20, Color(0.36, 0.62, 0.66))
	mb.lathe("water", at, [Vector2(0.55, 2.4), Vector2(0.14, 2.4)], 20, Color(0.36, 0.62, 0.66))
	# falling water ribbons
	for k in 8:
		var a := TAU * k / 8.0 + 0.2
		var dir := Vector3(cos(a), 0, sin(a))
		var side := dir.cross(UP)
		mb.box("water", at + dir * 1.1 + UP * 1.1, Vector3(0.16, 1.2, 0.03), Basis(side, UP, dir), Color(0.62, 0.82, 0.85))
		mb.box("water", at + dir * 0.63 + UP * 2.04, Vector3(0.1, 0.7, 0.025), Basis(side, UP, dir), Color(0.62, 0.82, 0.85))


static func bench(mb: MeshBuilder, at: Vector3, yaw: float) -> void:
	var b := Basis(UP, yaw)
	var wood := Color(0.62, 0.44, 0.27)
	for k in 4:
		mb.box("wood", at + b * Vector3(0, 0.46, -0.18 + k * 0.12), Vector3(1.7, 0.045, 0.1), b, wood.darkened(0.05 * (k % 2)))
	for k in 3:
		mb.box("wood", at + b * Vector3(0, 0.62 + k * 0.14, -0.29 - k * 0.03), Vector3(1.7, 0.1, 0.04), b, wood)
	for sx in [-0.72, 0.72]:
		mb.box("iron", at + b * Vector3(sx, 0.23, 0), Vector3(0.06, 0.46, 0.5), b, Color(0.2, 0.2, 0.22))
		mb.box("iron", at + b * Vector3(sx, 0.7, -0.3), Vector3(0.06, 0.5, 0.06), b, Color(0.2, 0.2, 0.22))


## Wall lantern on a bracket. `n` is the wall's outward normal.
static func lantern(mb: MeshBuilder, at: Vector3, n: Vector3) -> void:
	var side := n.cross(UP).normalized()
	var b := Basis(side, UP, n)
	var iron := Color(0.16, 0.16, 0.18)
	mb.box("iron", at + n * 0.2, Vector3(0.03, 0.03, 0.4), b, iron)
	mb.box("iron", at + n * 0.02, Vector3(0.1, 0.22, 0.04), b, iron)
	var c := at + n * 0.38 - UP * 0.2
	mb.box("iron", c + UP * 0.17, Vector3(0.03, 0.14, 0.03), b, iron)
	mb.taper("iron", c + UP * 0.07, Vector2(0.24, 0.24), Vector2(0.06, 0.06), 0.1, b, iron)
	mb.taper("lamp", c - UP * 0.17, Vector2(0.12, 0.12), Vector2(0.19, 0.19), 0.24, b, Color(1.0, 0.86, 0.55))
	mb.box("iron", c - UP * 0.185, Vector3(0.14, 0.03, 0.14), b, iron)
	lamp_at(c - UP * 0.25 + n * 0.15)


## Washing or bunting on a sagging line between two points.
static func washing_line(mb: MeshBuilder, rng: RandomNumberGenerator, a: Vector3, b: Vector3, bunting := false) -> void:
	var segs := 14
	var along := (b - a).normalized()
	var side := along.cross(UP).normalized()
	var cols := [Color(0.95, 0.93, 0.88), Color(0.86, 0.46, 0.40), Color(0.55, 0.70, 0.82), Color(0.93, 0.80, 0.45),
		Color(0.90, 0.88, 0.80)]
	var prev := a
	for k in range(1, segs + 1):
		var t := float(k) / segs
		var q := a.lerp(b, t) - UP * sin(t * PI) * 0.45
		var d := q - prev
		var dn := d.normalized()
		mb.box("iron", (q + prev) * 0.5, Vector3(d.length(), 0.015, 0.015), Basis(dn, dn.cross(side).normalized(), side),
			Color(0.3, 0.28, 0.26))
		if k > 1 and k < segs and (bunting or rng.randf() < 0.7):
			var c: Color = cols[rng.randi() % cols.size()]
			var m := (q + prev) * 0.5
			var hw := d.length() * (0.42 if bunting else 0.46)
			if bunting:
				mb.tri("cloth", m - dn * hw, m + dn * hw, m - UP * 0.36, side, c)
			else:
				var hh := rng.randf_range(0.45, 0.8)
				mb.quad("cloth", m - dn * hw, m + dn * hw, m + dn * hw * 0.95 - UP * hh, m - dn * hw * 0.95 - UP * hh, side, c)
		prev = q


## Striped shop awning. `at` is the middle of the wall edge, `n` the wall normal.
static func awning(mb: MeshBuilder, at: Vector3, n: Vector3, width: float, c1: Color, c2: Color) -> void:
	var side := n.cross(UP).normalized()
	var stripes := int(width / 0.3)
	var sw := width / stripes
	var drop := Vector3(0, -0.55, 0) + n * 1.25
	for k in stripes:
		var u0 := -width * 0.5 + k * sw
		var c := c1 if k % 2 == 0 else c2
		var p0 := at + side * u0
		var p1 := at + side * (u0 + sw)
		mb.quad("cloth", p0, p1, p1 + drop, p0 + drop, (UP + n * 0.4).normalized(), c)
		# scalloped valance
		mb.tri("cloth", p0 + drop, p1 + drop, (p0 + p1) * 0.5 + drop - UP * 0.2, n, c.darkened(0.08))
	for sgn in [-1.0, 1.0]:
		var e: Vector3 = at + side * sgn * width * 0.5
		mb.box("iron", e + drop * 0.5, Vector3(0.03, 0.03, drop.length()), Basis(side, drop.cross(side).normalized(), drop.normalized()),
			Color(0.2, 0.2, 0.22))


## A tumble of bougainvillea draped from a point down a wall.
static func bougainvillea(mb: MeshBuilder, rng: RandomNumberGenerator, at: Vector3, n: Vector3, spread: float, drop: float) -> void:
	var side := n.cross(UP).normalized()
	var mag := [Color(0.80, 0.16, 0.50), Color(0.88, 0.24, 0.58), Color(0.70, 0.12, 0.44)]
	for k in int(spread * drop * 34):
		var u := rng.randf_range(-0.5, 0.5)
		var v := pow(rng.randf(), 1.6)
		var c := at + side * u * spread * (1.0 - v * 0.5) - UP * v * drop + n * rng.randf_range(0.1, 0.4)
		var rad := rng.randf_range(0.10, 0.20)
		if rng.randf() < 0.3:
			mb.blob("paint", c, Vector3(rad, rad * 0.8, rad), LEAF.darkened(rng.randf() * 0.2), rng, 6, 4)
		else:
			mb.blob("paint", c, Vector3(rad, rad * 0.8, rad), mag[rng.randi() % 3], rng, 6, 4)


## Small open fishing boat hauled up on the paving. `yaw` turns it; bow points along local +x.
static func boat(mb: MeshBuilder, at: Vector3, yaw: float, hull: Color, trim: Color, chocks := true) -> void:
	var b := Basis(UP, yaw)
	var n := 10
	var length := 4.2
	var rows := []
	for i in n + 1:
		var t := float(i) / n
		var x := (t - 0.5) * length
		var hw := 0.78 * pow(sin(PI * clampf(t * 0.93 + 0.05, 0.0, 1.0)), 0.55)
		var sheer := 0.62 + 0.22 * pow(abs(t - 0.45) * 2.0, 2.0)
		rows.append([x, hw, sheer])
	for i in n:
		var r0: Array = rows[i]
		var r1: Array = rows[i + 1]
		for sgn in [-1.0, 1.0]:
			var g0: Vector3 = at + b * Vector3(r0[0], r0[2], sgn * r0[1])
			var g1: Vector3 = at + b * Vector3(r1[0], r1[2], sgn * r1[1])
			var m0: Vector3 = at + b * Vector3(r0[0], 0.3, sgn * r0[1] * 0.8)
			var m1: Vector3 = at + b * Vector3(r1[0], 0.3, sgn * r1[1] * 0.8)
			var k0: Vector3 = at + b * Vector3(r0[0], 0.06, 0)
			var k1: Vector3 = at + b * Vector3(r1[0], 0.06, 0)
			var out: Vector3 = b * Vector3(0, 0.2, sgn)
			mb.quad("paint", g0, g1, m1, m0, out.normalized(), trim if i % 1 == 0 and false else hull)
			mb.quad("paint", m0, m1, k1, k0, (b * Vector3(0, -0.7, sgn)).normalized(), hull.darkened(0.25))
			# inside faces
			mb.quad("paint", g0, g1, m1, m0, -out.normalized(), hull.lightened(0.25))
			mb.quad("paint", m0, m1, k1, k0, (b * Vector3(0, 0.7, -sgn)).normalized(), hull.lightened(0.15))
			# gunwale stripe
			var d := g1 - g0
			var dn := d.normalized()
			mb.box("paint", (g0 + g1) * 0.5, Vector3(d.length() * 1.05, 0.07, 0.07), Basis(dn, UP, dn.cross(UP).normalized()), trim)
	for x in [-0.9, 0.2, 1.1]:
		mb.box("wood", at + b * Vector3(x, 0.5, 0), Vector3(0.22, 0.04, 1.3), b, Color(0.62, 0.46, 0.30))
	# chocks
	if not chocks:
		return
	for x in [-1.2, 1.2]:
		mb.box("wood", at + b * Vector3(x, 0.05, 0), Vector3(0.18, 0.1, 1.0), b, Color(0.45, 0.33, 0.24))


## Big terracotta oil jar.
static func jar(mb: MeshBuilder, at: Vector3, s := 1.0) -> void:
	var prof := []
	for q in [Vector2(0.001, 0), Vector2(0.16, 0), Vector2(0.36, 0.3), Vector2(0.42, 0.6), Vector2(0.34, 0.92),
			Vector2(0.2, 1.05), Vector2(0.24, 1.12), Vector2(0.17, 1.12), Vector2(0.15, 1.05), Vector2(0.001, 1.05)]:
		prof.append(q * s)
	mb.lathe("paint", at, prof, 14, Color(0.76, 0.44, 0.28))


static func barrel(mb: MeshBuilder, at: Vector3, s := 1.0) -> void:
	var prof := []
	for q in [Vector2(0.001, 0), Vector2(0.3, 0), Vector2(0.37, 0.25), Vector2(0.39, 0.45), Vector2(0.37, 0.65),
			Vector2(0.3, 0.9), Vector2(0.001, 0.9)]:
		prof.append(q * s)
	mb.lathe("wood", at, prof, 14, Color(0.56, 0.40, 0.26))
	for y in [0.2, 0.7]:
		mb.lathe("iron", at, [Vector2(0.385 * s, (y - 0.03) * s), Vector2(0.385 * s, (y + 0.03) * s)], 14, Color(0.2, 0.2, 0.22))
