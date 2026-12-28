class_name Props
extends RefCounted
## Small things built in code: pots with plants, washing lines, oil jars.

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


## Big terracotta oil jar.
static func jar(mb: MeshBuilder, at: Vector3, s := 1.0) -> void:
	var prof := []
	for q in [Vector2(0.001, 0), Vector2(0.16, 0), Vector2(0.36, 0.3), Vector2(0.42, 0.6), Vector2(0.34, 0.92),
			Vector2(0.2, 1.05), Vector2(0.24, 1.12), Vector2(0.17, 1.12), Vector2(0.15, 1.05), Vector2(0.001, 1.05)]:
		prof.append(q * s)
	mb.lathe("paint", at, prof, 14, Color(0.76, 0.44, 0.28))
