class_name Pier
extends RefCounted
## A rustic wooden fishing pier with a pergola at its head, plus the quay edge it leaves from.
## Built plank by plank so nothing is quite straight.

const UP := Vector3.UP
const WATER_Y := -1.2
const ROPE := Color(0.78, 0.66, 0.46)


static func _wood(rng: RandomNumberGenerator, grey := 0.5) -> Color:
	var warm := Color(0.66, 0.56, 0.44)
	var silver := Color(0.62, 0.62, 0.60)
	var c := warm.lerp(silver, clampf(grey + rng.randf_range(-0.35, 0.35), 0.0, 1.0))
	var k := rng.randf_range(0.78, 1.06)
	return Color(c.r * k, c.g * k, c.b * k)


## A round timber pile from the seabed up to `top`, darker and greener near the water.
static func pile(mb: MeshBuilder, rng: RandomNumberGenerator, at: Vector3, top: float, r := 0.16) -> void:
	var lean := Vector3(rng.randf_range(-0.03, 0.03), 0, rng.randf_range(-0.03, 0.03))
	var c := _wood(rng, 0.45)
	var steps := [[-3.4, 0.30, r * 1.1], [WATER_Y - 0.05, 0.42, r * 1.05], [WATER_Y + 0.35, 0.62, r], [top - 0.04, 1.0, r * 0.95]]
	for i in steps.size() - 1:
		var a: Array = steps[i]
		var b: Array = steps[i + 1]
		var shade: float = b[1]
		var col := Color(c.r * shade, c.g * shade * (1.12 if i == 1 else 1.0), c.b * shade)
		mb.lathe("pier_wood", at + lean * (a[0] + 3.4), [Vector2(a[2], a[0]), Vector2(b[2], b[0])], 9, col)
	mb.lathe("pier_wood", at + lean * (top + 3.4), [Vector2(r * 0.95, top - 0.04), Vector2(r * 0.8, top), Vector2(0.001, top)], 9, c.lightened(0.18))


## Rope hanging between two points.
static func rope(mb: MeshBuilder, a: Vector3, b: Vector3, sag := 0.25, thick := 0.04, col := ROPE, segs := 10) -> void:
	var prev := a
	for k in range(1, segs + 1):
		var t := float(k) / segs
		var q := a.lerp(b, t) - UP * sin(t * PI) * sag
		var d := q - prev
		var dn := d.normalized()
		var side := dn.cross(UP)
		if side.length() < 0.01:
			side = Vector3.RIGHT
		side = side.normalized()
		mb.box("paint", (q + prev) * 0.5, Vector3(d.length() * 1.04, thick, thick), Basis(dn, side.cross(dn).normalized(), side), col.darkened(0.08 * (k % 2)))
		prev = q


## String of little lamps between two points.
static func fairy_lights(mb: MeshBuilder, a: Vector3, b: Vector3, sag := 0.5) -> void:
	rope(mb, a, b, sag, 0.015, Color(0.2, 0.2, 0.2), 14)
	var n := int(a.distance_to(b) / 0.55)
	Props.lamp_at(a.lerp(b, 0.5) - UP * (sag + 0.25), 0.55, 6.0)
	for k in range(1, n):
		var t := float(k) / n
		var q := a.lerp(b, t) - UP * sin(t * PI) * sag
		mb.blob("lamp", q - UP * 0.07, Vector3(0.05, 0.065, 0.05), Color(1.0, 0.85, 0.55), null, 5, 3)


static func coil(mb: MeshBuilder, at: Vector3, r := 0.3) -> void:
	for k in 3:
		var rr := r - k * 0.035
		mb.lathe("paint", at + UP * k * 0.045, [Vector2(rr + 0.03, 0.0), Vector2(rr + 0.03, 0.05), Vector2(rr - 0.03, 0.05), Vector2(rr - 0.03, 0.0)], 14, ROPE.darkened(0.06 * k))


static func crate(mb: MeshBuilder, rng: RandomNumberGenerator, at: Vector3, s := Vector3(0.7, 0.4, 0.5)) -> void:
	var b := Basis(UP, rng.randf_range(-0.3, 0.3))
	var c := _wood(rng, 0.2)
	for k in 3:
		var y := s.y * (k + 0.5) / 3.0
		for sgn in [-1.0, 1.0]:
			mb.box("pier_wood", at + b * Vector3(0, y, sgn * s.z * 0.5), Vector3(s.x, s.y / 3.0 - 0.03, 0.025), b, c.darkened(0.06 * k))
			mb.box("pier_wood", at + b * Vector3(sgn * s.x * 0.5, y, 0), Vector3(0.025, s.y / 3.0 - 0.03, s.z), b, c.darkened(0.06 * k))
	mb.box("pier_wood", at + UP * 0.02, Vector3(s.x, 0.03, s.z), b, c.darkened(0.2))


## Planked deck over a rectangle (x0..x1, z0..z1) with planks running across x.
static func deck(mb: MeshBuilder, rng: RandomNumberGenerator, x0: float, x1: float, z0: float, z1: float, y: float) -> void:
	var z := z0
	while z < z1 - 0.05:
		var pw := rng.randf_range(0.16, 0.24)
		if rng.randf() > 0.025:
			var over0 := rng.randf_range(0.02, 0.22)
			var over1 := rng.randf_range(0.02, 0.22)
			var b := Basis(UP, deg_to_rad(rng.randf_range(-1.4, 1.4))) * Basis(Vector3.RIGHT, deg_to_rad(rng.randf_range(-1.2, 1.2)))
			mb.box("pier_wood", Vector3((x0 - over0 + x1 + over1) * 0.5, y + rng.randf_range(-0.012, 0.012), z + pw * 0.5),
				Vector3(x1 - x0 + over0 + over1, 0.055, pw - 0.018), b, _wood(rng, 0.55))
		z += pw
	# stringers under the planks
	for fx in [0.12, 0.5, 0.88]:
		mb.box("pier_wood", Vector3(lerp(x0, x1, fx), y - 0.14, (z0 + z1) * 0.5), Vector3(0.14, 0.22, z1 - z0), Basis.IDENTITY, Color(0.42, 0.36, 0.30))


## One row of piles across the pier with a cap beam and cross bracing. Returns the pile tops.
static func bent(mb: MeshBuilder, rng: RandomNumberGenerator, x0: float, x1: float, z: float, y: float, top_l: float, top_r: float) -> void:
	pile(mb, rng, Vector3(x0 - 0.1, 0, z), top_l, rng.randf_range(0.15, 0.19))
	pile(mb, rng, Vector3(x1 + 0.1, 0, z), top_r, rng.randf_range(0.15, 0.19))
	mb.box("pier_wood", Vector3((x0 + x1) * 0.5, y - 0.34, z), Vector3(x1 - x0 + 0.7, 0.18, 0.2), Basis.IDENTITY, Color(0.44, 0.38, 0.31))
	var a := Vector3(x0 - 0.1, y - 0.45, z + 0.12)
	var b := Vector3(x1 + 0.1, WATER_Y + 0.15, z + 0.12)
	for pair in [[a, b], [Vector3(x1 + 0.1, y - 0.45, z - 0.12), Vector3(x0 - 0.1, WATER_Y + 0.15, z - 0.12)]]:
		var d: Vector3 = pair[1] - pair[0]
		var dn := d.normalized()
		mb.box("pier_wood", (pair[0] + pair[1]) * 0.5, Vector3(d.length(), 0.13, 0.06), Basis(dn, Vector3.BACK.cross(dn).normalized(), Vector3.BACK), Color(0.46, 0.40, 0.33))


static func lamp_post(mb: MeshBuilder, at: Vector3, top: float, arm: Vector3) -> void:
	var tip := at + UP * (top - 0.15) + arm * 0.55
	var d := tip - (at + UP * (top - 0.5))
	var dn := d.normalized()
	mb.box("pier_wood", at + UP * (top - 0.33) + arm * 0.27, Vector3(d.length(), 0.06, 0.06), Basis(dn, arm.cross(UP).cross(dn).normalized(), arm.cross(UP)), Color(0.40, 0.33, 0.26))
	mb.box("iron", tip - UP * 0.1, Vector3(0.015, 0.2, 0.015), Basis.IDENTITY, Color(0.15, 0.15, 0.17))
	var c := tip - UP * 0.3
	mb.taper("iron", c + UP * 0.1, Vector2(0.22, 0.22), Vector2(0.05, 0.05), 0.1, Basis.IDENTITY, Color(0.15, 0.15, 0.17))
	mb.taper("lamp", c - UP * 0.14, Vector2(0.11, 0.11), Vector2(0.17, 0.17), 0.24, Basis.IDENTITY, Color(1.0, 0.86, 0.55))
	mb.box("iron", c - UP * 0.155, Vector3(0.13, 0.03, 0.13), Basis.IDENTITY, Color(0.15, 0.15, 0.17))
	Props.lamp_at(c - UP * 0.3)


## The whole pier. It leaves the quay at (cx, 0, z0) and runs out along +z.
static func build(mb: MeshBuilder, rng: RandomNumberGenerator, cx: float, z0: float) -> void:
	var w := 2.7
	var length := 24.0
	var x0 := cx - w * 0.5
	var x1 := cx + w * 0.5
	var y := -0.02
	var z1 := z0 + length
	deck(mb, rng, x0, x1, z0 - 0.3, z1, y)

	# bents: left side carries rail posts and lamps, right side short mooring posts
	var n := 8
	var tall := []
	for i in n:
		var z := z0 + 1.4 + i * (length - 1.6) / (n - 1)
		var lamp := i % 3 == 1
		var top_l := 3.1 if lamp else rng.randf_range(1.05, 1.25)
		var top_r := rng.randf_range(0.45, 0.8) if i % 2 == 0 else y + 0.03
		bent(mb, rng, x0, x1, z, y, top_l, top_r)
		if lamp:
			lamp_post(mb, Vector3(x0 - 0.1, 0, z), top_l, Vector3.RIGHT)
			tall.append(Vector3(x0 - 0.1, top_l - 0.1, z))
		if i > 0:
			var zp := z0 + 1.4 + (i - 1) * (length - 1.6) / (n - 1)
			rope(mb, Vector3(x0 - 0.1, 1.0, zp), Vector3(x0 - 0.1, 1.0, z), 0.22, 0.045)
			rope(mb, Vector3(x0 - 0.1, 0.55, zp), Vector3(x0 - 0.1, 0.55, z), 0.16, 0.035)
		if i % 2 == 0:
			coil(mb, Vector3(x1 - 0.45, y + 0.03, z + 0.5), rng.randf_range(0.24, 0.32))
	for i in tall.size() - 1:
		fairy_lights(mb, tall[i], tall[i + 1], 0.7)

	# pier head: a wider platform with a pergola
	var hx0 := cx - 3.6
	var hx1 := cx + 3.6
	var hz0 := z1 - 0.2
	var hz1 := z1 + 5.6
	deck(mb, rng, hx0, hx1, hz0, hz1, y)
	for z in [hz0 + 0.6, hz1 - 0.5]:
		bent(mb, rng, hx0, hx1, z, y, 0.9 if z > hz0 + 1 else y + 0.03, 0.9 if z > hz0 + 1 else y + 0.03)
	bent(mb, rng, hx0, hx1, (hz0 + hz1) * 0.5, y, y + 0.03, 0.75)
	pile(mb, rng, Vector3(cx - 1.2, 0, hz1 + 0.1), 0.85)
	pile(mb, rng, Vector3(cx + 1.2, 0, hz1 + 0.1), 0.85)
	rope(mb, Vector3(hx0 - 0.1, 0.8, hz1 - 0.5), Vector3(cx - 1.2, 0.78, hz1 + 0.1), 0.2, 0.045)
	rope(mb, Vector3(cx + 1.2, 0.78, hz1 + 0.1), Vector3(hx1 + 0.1, 0.8, hz1 - 0.5), 0.2, 0.045)

	# pergola
	var px0 := cx - 2.6
	var px1 := cx + 1.4
	var pz0 := hz0 + 0.9
	var pz1 := hz1 - 1.1
	var ph := 2.55
	var post_c := Color(0.50, 0.42, 0.34)
	for px in [px0, px1]:
		for pz in [pz0, pz1]:
			mb.box("pier_wood", Vector3(px, ph * 0.5 + y, pz), Vector3(0.14, ph, 0.14), Basis(UP, rng.randf_range(-0.1, 0.1)), post_c)
	for pz in [pz0, pz1]:
		mb.box("pier_wood", Vector3((px0 + px1) * 0.5, ph + y + 0.06, pz), Vector3(px1 - px0 + 0.9, 0.14, 0.1), Basis.IDENTITY, post_c.darkened(0.08))
	var cnt := 9
	for k in cnt:
		var px: float = lerp(px0 - 0.2, px1 + 0.2, float(k) / (cnt - 1))
		mb.box("pier_wood", Vector3(px, ph + y + 0.17, (pz0 + pz1) * 0.5), Vector3(0.07, 0.09, pz1 - pz0 + 0.8), Basis(UP, rng.randf_range(-0.02, 0.02)), _wood(rng, 0.4))
	# bougainvillea over the pergola, tumbling down one corner
	var mag := [Color(0.80, 0.16, 0.50), Color(0.88, 0.24, 0.58), Color(0.70, 0.12, 0.44), Color(0.92, 0.40, 0.62)]
	var leaf := Color(0.30, 0.48, 0.24)
	for k in 420:
		var q := Vector3(rng.randf_range(px0 - 0.3, px1 + 0.3), ph + y + rng.randf_range(0.12, 0.42), rng.randf_range(pz0 - 0.4, pz1 + 0.4))
		var rad := rng.randf_range(0.08, 0.16)
		mb.blob("paint", q, Vector3(rad, rad * 0.75, rad), leaf.darkened(rng.randf() * 0.2) if rng.randf() < 0.3 else mag[rng.randi() % 4], rng, 6, 4)
	for k in 160:
		var v := pow(rng.randf(), 1.5)
		var q2 := Vector3(px0 + rng.randf_range(-0.35, 0.35) * (1.0 - v * 0.4), ph + y - v * 2.2, pz0 + rng.randf_range(-0.35, 0.35))
		var rad2 := rng.randf_range(0.07, 0.13)
		mb.blob("paint", q2, Vector3(rad2, rad2 * 0.8, rad2), leaf if rng.randf() < 0.3 else mag[rng.randi() % 4], rng, 6, 4)
	# its trunk climbs out of a big pot
	Props.pot(mb, rng, Vector3(px0 - 0.05, y + 0.03, pz0 - 0.45), 1.5, 0.0)
	fairy_lights(mb, Vector3(px0, ph + y, pz0), Vector3(px1, ph + y, pz1), 0.35)
	fairy_lights(mb, Vector3(px1, ph + y, pz0), Vector3(px0, ph + y, pz1), 0.35)
	if tall.size() > 0:
		fairy_lights(mb, tall[tall.size() - 1], Vector3(px0, ph + y, pz0), 0.5)

	# under the pergola: a bench facing the sea, a little table, pots everywhere
	Props.bench(mb, Vector3((px0 + px1) * 0.5, y + 0.03, pz0 + 0.9), PI)
	var tx := px1 - 0.5
	var tz := pz1 - 0.6
	mb.lathe("pier_wood", Vector3(tx, y + 0.03, tz), [Vector2(0.06, 0.0), Vector2(0.06, 0.66), Vector2(0.42, 0.66), Vector2(0.42, 0.71), Vector2(0.001, 0.71)], 12, Color(0.60, 0.50, 0.40))
	mb.lathe("paint", Vector3(tx + 0.08, y + 0.74, tz), [Vector2(0.05, 0.0), Vector2(0.06, 0.2), Vector2(0.03, 0.26), Vector2(0.03, 0.34), Vector2(0.001, 0.34)], 8, Color(0.25, 0.42, 0.28))
	mb.lathe("paint", Vector3(tx - 0.14, y + 0.74, tz + 0.1), [Vector2(0.035, 0.0), Vector2(0.045, 0.1), Vector2(0.001, 0.1)], 8, Color(0.92, 0.90, 0.84))
	Props.pot_row(mb, rng, Vector3(hx0 + 0.4, y + 0.03, hz0 + 0.5), Vector3(hx0 + 0.4, y + 0.03, hz1 - 0.6), 9, Vector3.RIGHT * 0.5)
	Props.pot_row(mb, rng, Vector3(px1 + 0.5, y + 0.03, pz0 - 0.3), Vector3(hx1 - 0.5, y + 0.03, pz0 - 0.3), 5, Vector3.BACK * 0.5)
	# lemon tree in a tub
	var lt := Vector3(hx1 - 0.9, y + 0.03, hz1 - 1.0)
	mb.lathe("paint", lt, [Vector2(0.001, 0), Vector2(0.34, 0), Vector2(0.42, 0.5), Vector2(0.36, 0.5), Vector2(0.001, 0.46)], 12, Color(0.78, 0.43, 0.28))
	mb.box("pier_wood", lt + UP * 0.95, Vector3(0.07, 1.0, 0.07), Basis.IDENTITY, Color(0.42, 0.33, 0.24))
	for k in 6:
		var o := Vector3(rng.randf_range(-0.4, 0.4), 1.5 + rng.randf_range(-0.2, 0.4), rng.randf_range(-0.4, 0.4))
		mb.blob("paint", lt + o, Vector3(0.45, 0.38, 0.45), Color(0.24, 0.42, 0.20).lightened(rng.randf() * 0.1), rng)
	for k in 14:
		var a := rng.randf() * TAU
		var o2 := Vector3(cos(a) * rng.randf_range(0.35, 0.7), 1.4 + rng.randf_range(-0.25, 0.5), sin(a) * rng.randf_range(0.35, 0.7))
		mb.blob("paint", lt + o2, Vector3(0.07, 0.09, 0.07), Color(0.98, 0.86, 0.22), rng, 5, 3)

	# working clutter along the walkway: crates, a barrel, nets drying on the rail
	crate(mb, rng, Vector3(x1 - 0.5, y + 0.03, z0 + 4.2))
	crate(mb, rng, Vector3(x1 - 0.45, y + 0.44, z0 + 4.25), Vector3(0.6, 0.35, 0.45))
	crate(mb, rng, Vector3(x1 - 0.5, y + 0.03, z0 + 12.6))
	Props.barrel(mb, Vector3(x1 - 0.45, y + 0.03, z0 + 17.4), 0.9)
	Props.pot(mb, rng, Vector3(x1 - 0.4, y + 0.03, z0 + 9.0), 1.1, 0.6)
	Props.pot(mb, rng, Vector3(x1 - 0.42, y + 0.03, z0 + 20.6), 0.9, 0.6)
	for k in 9:
		var zz := z0 + 6.0 + k * 0.42
		var sagy := 1.0 - 0.2 * sin((zz - (z0 + 4.6)) / 3.3 * PI)
		var net := Color(0.36, 0.44, 0.40).darkened(0.1 * (k % 2))
		mb.quad("cloth", Vector3(x0 - 0.12, sagy, zz), Vector3(x0 - 0.12, sagy, zz + 0.4), Vector3(x0 - 0.3, 0.12 + 0.1 * (k % 3), zz + 0.44), Vector3(x0 - 0.3, 0.1, zz - 0.04), Vector3.LEFT, net)
		mb.blob("paint", Vector3(x0 - 0.3, 0.1 + 0.1 * (k % 3), zz + 0.2), Vector3(0.07, 0.07, 0.07), Color(0.86, 0.45, 0.2), null, 5, 3)

	# ladder down to the water at the head
	for sx in [-0.25, 0.25]:
		mb.box("pier_wood", Vector3(cx + sx, -0.75, hz1 + 0.14), Vector3(0.07, 2.0, 0.07), Basis.IDENTITY, Color(0.46, 0.40, 0.33))
	for k in 6:
		mb.box("pier_wood", Vector3(cx, 0.1 - k * 0.32, hz1 + 0.14), Vector3(0.5, 0.05, 0.06), Basis.IDENTITY, Color(0.52, 0.45, 0.37))

	# boats on the water, tied to the posts
	var boats := [[Vector3(x1 + 1.5, WATER_Y - 0.22, z0 + 7.5), 86.0, Color(0.88, 0.86, 0.80), Color(0.20, 0.45, 0.60)],
		[Vector3(x1 + 1.6, WATER_Y - 0.22, z0 + 14.5), 95.0, Color(0.80, 0.30, 0.25), Color(0.95, 0.92, 0.84)],
		[Vector3(x0 - 2.0, WATER_Y - 0.22, z0 + 19.0), 78.0, Color(0.22, 0.50, 0.42), Color(0.95, 0.80, 0.35)],
		[Vector3(hx1 + 1.7, WATER_Y - 0.22, hz0 + 3.0), 100.0, Color(0.95, 0.80, 0.38), Color(0.75, 0.25, 0.22)]]
	for bt in boats:
		Props.boat(mb, bt[0], deg_to_rad(bt[1]), bt[2], bt[3], false)
		var post := Vector3(x1 + 0.1 if bt[0].x > cx else x0 - 0.1, 0.5, bt[0].z)
		rope(mb, post, bt[0] + Vector3(-0.5 if bt[0].x > cx else 0.5, 0.75, 0), 0.25, 0.025)
	# mooring buoys
	for q in [Vector3(cx - 6.5, WATER_Y, z0 + 9), Vector3(cx + 7.5, WATER_Y, z0 + 21), Vector3(cx - 8, WATER_Y, z0 + 27), Vector3(cx + 10, WATER_Y, z0 + 6)]:
		mb.blob("paint", q + UP * 0.08, Vector3(0.26, 0.24, 0.26), Color(0.92, 0.42, 0.16), null, 8, 5)


## Stone quay edge along z = z0 from xa to xb: coping stones, wall down into the water, bollards.
static func quay(mb: MeshBuilder, rng: RandomNumberGenerator, xa: float, xb: float, z0: float, skip_x: float) -> void:
	mb.quad("quaywall", Vector3(xa, 0, z0), Vector3(xb, 0, z0), Vector3(xb, -3.6, z0), Vector3(xa, -3.6, z0), Vector3.BACK)
	var x := xa
	var k := 0
	while x < xb:
		var len := rng.randf_range(1.1, 1.9)
		mb.box("stone", Vector3(x + len * 0.5, 0.03, z0 - 0.32), Vector3(len - 0.03, 0.2, 0.8), Basis.IDENTITY, Color(0.74, 0.71, 0.66).darkened(rng.randf() * 0.12))
		x += len
		k += 1
	x = xa + 6.0
	while x < xb - 3.0:
		if abs(x - skip_x) > 3.0:
			mb.lathe("iron", Vector3(x, 0.13, z0 - 0.4), [Vector2(0.17, 0), Vector2(0.13, 0.3), Vector2(0.2, 0.38), Vector2(0.2, 0.46), Vector2(0.001, 0.5)], 12, Color(0.16, 0.16, 0.18))
		x += 9.0
	# steps down to the water beside the pier
	for s in 7:
		mb.box("stone", Vector3(skip_x - 3.2 - s * 0.42, -0.1 - s * 0.19 - 0.6, z0 + 0.6), Vector3(0.42, 1.4, 1.2), Basis.IDENTITY, Color(0.70, 0.67, 0.62).darkened(0.03 * (s % 2)))
