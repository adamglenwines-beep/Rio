class_name Breakwater
extends RefCounted
## Stone breakwater in the Vernazza manner: a paved mole with a parapet on the sea side and a
## great heap of pale boulders outside it, a round head with a small harbour light.

const UP := Vector3.UP
const WATER_Y := -1.2
const DECK := 0.12
const FLAG := Color(0.80, 0.77, 0.70)
const ROCKS := [Color(1.0, 0.97, 0.90), Color(0.92, 0.90, 0.86), Color(1.05, 0.98, 0.84), Color(0.84, 0.84, 0.84),
	Color(0.98, 0.90, 0.78)]


## One straight run from a to b. `inner` is the unit vector pointing into the harbour.
static func _run(mb: MeshBuilder, rng: RandomNumberGenerator, a: Vector3, b: Vector3, inner: Vector3) -> void:
	var d := b - a
	var length := d.length()
	var dn := d.normalized()
	var basis := Basis(dn, UP, dn.cross(UP))
	var walk := 3.6
	var mid := (a + b) * 0.5
	# solid body down into the water
	var body_c := mid + inner * (walk * 0.5 - 0.35) + UP * ((DECK - 3.6) * 0.5)
	mb.box("quaywall", body_c, Vector3(length, DECK + 3.6, walk + 0.7), basis)
	# flagstones on top, each its own slightly different stone
	var along := 0.0
	var row := 0
	while along < length - 0.05:
		var fl: float = min(rng.randf_range(0.9, 1.5), length - along)
		var across := 0.0
		while across < walk - 0.9:
			var fw: float = min(rng.randf_range(0.7, 1.1), walk - 0.75 - across)
			mb.bbox("stone", a + dn * (along + fl * 0.5) + inner * (0.35 + across + fw * 0.5) + UP * (DECK + rng.randf_range(0.0, 0.012)),
				Vector3(fl - 0.025, 0.07, fw - 0.025), basis, FLAG.darkened(rng.randf() * 0.16), 0.012)
			across += fw
		along += fl
		row += 1
	# coping blocks along the harbour edge, with iron rings
	along = 0.0
	while along < length - 0.05:
		var cl: float = min(rng.randf_range(1.2, 1.9), length - along)
		mb.bbox("stone", a + dn * (along + cl * 0.5) + inner * (walk - 0.3) + UP * (DECK + 0.03), Vector3(cl - 0.03, 0.2, 0.75), basis,
			FLAG.lightened(0.04).darkened(rng.randf() * 0.1), 0.03)
		along += cl
	# parapet on the sea side: rubble wall with rough capstones
	mb.box("quaywall", mid + inner * 0.05 + UP * (DECK + 0.5), Vector3(length, 1.0, 0.6), basis)
	along = 0.0
	while along < length - 0.05:
		var pl: float = min(rng.randf_range(0.8, 1.4), length - along)
		mb.bbox("stone", a + dn * (along + pl * 0.5) + inner * 0.05 + UP * (DECK + 1.06 + rng.randf_range(0.0, 0.03)), Vector3(pl - 0.03, 0.16, 0.78), basis,
			FLAG.darkened(0.05 + rng.randf() * 0.14), 0.04)
		along += pl
	# the boulder heap outside
	var cnt := int(length * 4.2)
	for k in cnt:
		var t := rng.randf()
		var off := pow(rng.randf(), 0.8) * 7.0
		var slope: float = lerp(0.95, -1.9, pow(off / 7.0, 0.85))
		var sz := rng.randf_range(0.65, 1.35) * (1.0 + off * 0.07)
		var c: Vector3 = a + dn * (t * length) - inner * (0.5 + off) + UP * (slope + rng.randf_range(-0.2, 0.25))
		var rb := Basis(UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(-0.5, 0.5))
		mb.rock("rock", c, Vector3(sz * rng.randf_range(0.8, 1.3), sz * rng.randf_range(0.55, 0.9), sz * rng.randf_range(0.8, 1.2)),
			ROCKS[rng.randi() % ROCKS.size()], rng, WATER_Y, rb)
		if off > 4.2 and rng.randf() < 0.55:
			_foam(mb, rng, Vector3(c.x, WATER_Y + 0.025, c.z) - inner * rng.randf_range(0.3, 1.2), rng.randf_range(0.9, 1.9))


static func _foam(mb: MeshBuilder, rng: RandomNumberGenerator, c: Vector3, rad: float) -> void:
	var segs := 9
	var prev := Vector3.ZERO
	var first := Vector3.ZERO
	for k in segs + 1:
		var a := TAU * k / segs
		var q := c + Vector3(cos(a), 0, sin(a)) * rad * rng.randf_range(0.55, 1.1)
		if k == 0:
			first = q
		elif k == segs:
			q = first
		if k > 0:
			mb.tri("foam", c, prev, q, UP, Color(1, 1, 1, 0.0 if false else 1.0))
		prev = q


static func _head(mb: MeshBuilder, rng: RandomNumberGenerator, c: Vector3) -> void:
	var r := 3.4
	mb.lathe("quaywall", c, [Vector2(r, -3.6), Vector2(r, DECK)], 24)
	mb.lathe("stone", c, [Vector2(r + 0.08, DECK - 0.05), Vector2(r + 0.08, DECK + 0.13), Vector2(r - 0.7, DECK + 0.13)], 24, FLAG.lightened(0.04))
	# radial flagstones
	for ring_i in 3:
		var r0: float = [0.9, 1.7, 2.3][ring_i]
		var r1: float = [1.7, 2.3, 2.72][ring_i]
		var segs: int = [8, 12, 16][ring_i]
		for k in segs:
			var a0 := TAU * k / segs
			var a1 := TAU * (k + 1) / segs
			var col := FLAG.darkened(rng.randf() * 0.16)
			var y := DECK + 0.04
			mb.quad("stone", c + Vector3(cos(a0) * r0, y, sin(a0) * r0), c + Vector3(cos(a1) * r0, y, sin(a1) * r0),
				c + Vector3(cos(a1) * r1, y, sin(a1) * r1), c + Vector3(cos(a0) * r1, y, sin(a0) * r1), UP, col)
	# harbour light: stepped base, tapered stone pillar, green lantern
	mb.lathe("stone", c, [Vector2(0.95, DECK), Vector2(0.95, DECK + 0.3), Vector2(0.72, DECK + 0.3), Vector2(0.72, DECK + 0.55), Vector2(0.5, DECK + 0.6),
		Vector2(0.36, 3.2), Vector2(0.5, 3.3), Vector2(0.5, 3.45), Vector2(0.001, 3.45)], 14, Color(0.93, 0.91, 0.86))
	mb.lathe("stone", c, [Vector2(0.44, 1.5), Vector2(0.45, 1.5), Vector2(0.42, 2.1), Vector2(0.41, 2.1)], 14, Color(0.25, 0.50, 0.38))
	mb.lathe("iron", c, [Vector2(0.3, 3.45), Vector2(0.3, 3.5), Vector2(0.001, 3.5)], 10, Color(0.15, 0.15, 0.17))
	mb.lathe("lamp_green", c, [Vector2(0.2, 3.5), Vector2(0.24, 3.95), Vector2(0.001, 3.95)], 10, Color(0.5, 1.0, 0.7))
	mb.lathe("iron", c, [Vector2(0.3, 3.95), Vector2(0.06, 4.2), Vector2(0.001, 4.3)], 10, Color(0.15, 0.15, 0.17))
	for k in 5:
		var a := TAU * k / 5.0
		mb.box("iron", c + Vector3(cos(a) * 0.23, 3.72, sin(a) * 0.23), Vector3(0.02, 0.45, 0.02), Basis.IDENTITY, Color(0.15, 0.15, 0.17))


## The whole breakwater: out from the quay at `start`, then a dog-leg across the harbour mouth.
static func build(mb: MeshBuilder, rng: RandomNumberGenerator, start: Vector3, corner: Vector3, tip: Vector3) -> void:
	var legs := [[start, corner], [corner, tip]]
	for leg in legs:
		var dn: Vector3 = (leg[1] - leg[0]).normalized()
		var inner: Vector3 = dn.cross(UP)
		_run(mb, rng, leg[0], leg[1], inner)
	# fill the elbow, then the round head
	mb.lathe("quaywall", corner, [Vector2(2.0, -3.6), Vector2(2.0, DECK + 0.02), Vector2(0.001, DECK + 0.02)], 16)
	mb.lathe("stone", corner, [Vector2(1.6, DECK + 0.02), Vector2(1.6, DECK + 0.09), Vector2(0.001, DECK + 0.09)], 16, FLAG.darkened(0.06))
	_head(mb, rng, tip)
	# boulders wrap round the head and the elbow on the sea side
	var d2: Vector3 = (tip - corner).normalized()
	var inner2: Vector3 = d2.cross(UP)
	for k in 90:
		var ang := rng.randf_range(-PI * 0.62, PI * 0.62)
		var dir := (d2 * cos(ang) - inner2 * sin(ang) * (1.0 if ang > 0 else 1.0)).normalized()
		if dir.dot(inner2) > 0.35:
			continue
		var off := pow(rng.randf(), 0.8) * 6.0
		var sz := rng.randf_range(0.7, 1.4) * (1.0 + off * 0.07)
		var c: Vector3 = tip + dir * (3.5 + off) + UP * (lerp(0.7, -1.9, pow(off / 6.0, 0.85)) + rng.randf_range(-0.2, 0.2))
		mb.rock("rock", c, Vector3(sz * rng.randf_range(0.8, 1.3), sz * rng.randf_range(0.55, 0.9), sz), ROCKS[rng.randi() % ROCKS.size()], rng, WATER_Y,
			Basis(UP, rng.randf() * TAU))
		if off > 3.6 and rng.randf() < 0.5:
			_foam(mb, rng, Vector3(c.x, WATER_Y + 0.025, c.z) + dir * rng.randf_range(0.3, 1.0), rng.randf_range(0.9, 1.8))
	var d1: Vector3 = (corner - start).normalized()
	var inner1: Vector3 = d1.cross(UP)
	for k in 26:
		var dir2 := (-inner1 * rng.randf_range(0.2, 1.0) - inner2 * rng.randf_range(0.2, 1.0)).normalized()
		var off2 := pow(rng.randf(), 0.8) * 6.5
		var sz2 := rng.randf_range(0.7, 1.4)
		mb.rock("rock", corner + dir2 * (1.2 + off2) + UP * (lerp(0.9, -1.9, pow(off2 / 6.5, 0.85))), Vector3(sz2 * 1.1, sz2 * 0.75, sz2), ROCKS[rng.randi() % ROCKS.size()], rng,
			WATER_Y, Basis(UP, rng.randf() * TAU))

	# life on the mole: bollards, lamps, a bench, nets and crates, moored boats, steps to the water
	for leg in legs:
		var a: Vector3 = leg[0]
		var b: Vector3 = leg[1]
		var dn2: Vector3 = (b - a).normalized()
		var inn: Vector3 = dn2.cross(UP)
		var length := a.distance_to(b)
		var s := 4.0
		var i := 0
		while s < length - 2.0:
			var q := a + dn2 * s
			mb.lathe("iron", q + inn * 3.3 + UP * (DECK + 0.13), [Vector2(0.17, 0), Vector2(0.13, 0.3), Vector2(0.2, 0.38), Vector2(0.2, 0.46), Vector2(0.001, 0.5)], 12, Color(0.16, 0.16, 0.18))
			if i % 2 == 0:
				# lamp post standing on the parapet
				var lp := q + inn * 0.05 + UP * (DECK + 1.14)
				mb.lathe("iron", lp, [Vector2(0.09, 0.0), Vector2(0.05, 0.2), Vector2(0.04, 2.1), Vector2(0.001, 2.1)], 8, Color(0.14, 0.14, 0.16))
				Props.lamp_at(lp + UP * 1.95)
				mb.taper("lamp", lp + UP * 2.1, Vector2(0.12, 0.12), Vector2(0.2, 0.2), 0.28, Basis.IDENTITY, Color(1.0, 0.86, 0.55))
				mb.taper("iron", lp + UP * 2.38, Vector2(0.26, 0.26), Vector2(0.04, 0.04), 0.14, Basis.IDENTITY, Color(0.14, 0.14, 0.16))
			else:
				var hull: Color = [Color(0.86, 0.84, 0.78), Color(0.22, 0.46, 0.60), Color(0.80, 0.30, 0.25), Color(0.25, 0.52, 0.42)][rng.randi() % 4]
				Props.boat(mb, q + inn * 5.4 + UP * (WATER_Y - 0.22), atan2(-dn2.z, dn2.x) + rng.randf_range(-0.15, 0.15), hull, Color(0.94, 0.90, 0.80), false)
				Pier.rope(mb, q + inn * 3.3 + UP * (DECK + 0.45), q + inn * 4.7 + UP * (WATER_Y + 0.5), 0.2, 0.025)
			s += 5.5
			i += 1
	var a0: Vector3 = legs[0][0]
	var dn0: Vector3 = (legs[0][1] - a0).normalized()
	var inn0: Vector3 = dn0.cross(UP)
	Props.bench(mb, a0 + dn0 * 9.0 + inn0 * 0.75 + UP * (DECK + 0.06), atan2(inn0.x, inn0.z))
	Pier.crate(mb, rng, a0 + dn0 * 13.0 + inn0 * 0.9 + UP * (DECK + 0.06))
	Pier.crate(mb, rng, a0 + dn0 * 13.8 + inn0 * 0.95 + UP * (DECK + 0.06), Vector3(0.6, 0.35, 0.45))
	Pier.coil(mb, a0 + dn0 * 6.0 + inn0 * 2.6 + UP * (DECK + 0.08), 0.32)
	Props.pot_row(mb, rng, a0 + dn0 * 1.0 + inn0 * 0.75 + UP * (DECK + 0.06), a0 + dn0 * 4.0 + inn0 * 0.75 + UP * (DECK + 0.06), 5, inn0 * 0.4)
	# heap of nets with floats
	var nc := a0 + dn0 * 16.5 + inn0 * 1.0 + UP * (DECK + 0.06)
	mb.blob("paint", nc + UP * 0.2, Vector3(0.7, 0.28, 0.55), Color(0.34, 0.42, 0.38), rng, 8, 5)
	for k in 6:
		mb.blob("paint", nc + Vector3(rng.randf_range(-0.5, 0.5), 0.4, rng.randf_range(-0.4, 0.4)), Vector3(0.08, 0.08, 0.08), Color(0.88, 0.45, 0.2), null, 5, 3)
	# steps down the inside near the root
	for k in 7:
		mb.bbox("stone", a0 + dn0 * (2.0 + k * 0.42) + inn0 * 4.3 + UP * (DECK - 0.72 - k * 0.19), Vector3(0.42, 1.4, 1.2), Basis(dn0, UP, dn0.cross(UP)), FLAG.darkened(0.08 + 0.03 * (k % 2)), 0.02)
