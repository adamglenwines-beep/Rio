class_name House
extends RefCounted
## Builds one Ligurian house from a small spec (see scripts/main.gd for the specs).
## Everything is real geometry: recessed openings, stone surrounds, louvred shutters,
## balconies on corbels, string course, plinth, quoins, cornice and a tiled roof.

const GF := 3.3          # ground-floor height (m)
const FL := 2.95         # upper-floor height
const REVEAL := 0.26     # how deep windows and doors sit in the wall
const TRIM_W := 0.20     # width of stone surrounds
const TRIM_OUT := 0.10   # how far surrounds stand proud of the wall
const UP := Vector3.UP
## How crooked houses are built (v1.11): 0 = ruler-straight as before, 1 = normal.
static var wonk := 0.0
static var last_crook: Crook = null   # the bend used by the most recent build() (null if straight)

const FLOWERS := [Color(0.86, 0.22, 0.45), Color(0.93, 0.36, 0.30), Color(0.78, 0.30, 0.72),
	Color(0.96, 0.78, 0.28), Color(0.95, 0.92, 0.88)]
const LEAF := Color(0.33, 0.50, 0.24)
const TERRACOTTA := Color(0.78, 0.42, 0.27)


static func height(spec: Dictionary) -> float:
	return spec.get("height", GF + FL * (int(spec.floors) - 1))


static func build(spec: Dictionary, mats: Dictionary, wall_mat: ShaderMaterial) -> MeshInstance3D:
	var mb := MeshBuilder.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = int(spec.get("seed", 1))
	var w: float = spec.w
	var d: float = spec.d
	var hgt := height(spec)
	var ck := wonk * float(spec.get("crook", 1.0))
	last_crook = null
	if ck > 0.0:
		last_crook = Crook.for_house(spec, hgt, wonk)
		mb.warp = last_crook.apply

	var sides := {
		"front": [Vector3(-w / 2, 0, d / 2), Vector3.RIGHT, Vector3.BACK, w],
		"right": [Vector3(w / 2, 0, d / 2), Vector3.FORWARD, Vector3.RIGHT, d],
		"back": [Vector3(w / 2, 0, -d / 2), Vector3.LEFT, Vector3.FORWARD, w],
		"left": [Vector3(-w / 2, 0, -d / 2), Vector3.BACK, Vector3.LEFT, d],
	}
	# When the house is bent, all four walls are cut at the same heights, so that they still meet
	# exactly at the corners after bending.
	var shared_vs := []
	if ck > 0.0:
		var dry := RandomNumberGenerator.new()
		for name in sides:
			var sd0 = spec.get("sides", {}).get(name, {})
			if sd0 is String:
				continue
			for op in _layout(dry, spec, sd0, sides[name][3], true):
				shared_vs.append(op.v0)
				shared_vs.append(op.top)
	for name in sides:
		var s: Array = sides[name]
		_side(mb, rng, spec, name, s[0], s[1], s[2], s[3], hgt, shared_vs)

	var tiled: bool = not RoofTiles.cfg.is_empty() and spec.get("mat_roof", "roof") == "roof"   # R3: the tiled roof here too (not in the first test town, built before their numbers are read)
	if tiled:
		RoofTiles.far = RoofTiles.Sink.new()
	_roof(mb, spec, w, d, hgt)
	var far_sink := RoofTiles.far
	RoofTiles.far = null
	if ck > 0.0:
		# dark lining just inside the walls, so no hairline seam between bent pieces can show daylight
		mb.box("paint", Vector3(0, hgt * 0.5, 0), Vector3(w - 0.64, hgt - 0.1, d - 0.64), Basis.IDENTITY,
			Color(0.05, 0.05, 0.06))
	if spec.get("chimney", true):
		_chimney(mb, rng, w, d, hgt)

	var mi := MeshInstance3D.new()
	var all := mats.duplicate()
	all["wall"] = wall_mat
	if tiled:
		RoofTiles.dull(mb)
	mi.mesh = mb.commit(all)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	if tiled:
		var bend: Callable = last_crook.apply if last_crook != null else Callable()
		RoofTiles.bend(far_sink, bend)
		RoofTiles.attach(mi, far_sink, 1)
		RoofTiles.later(mi, func() -> void: _roof(MeshBuilder.new(), spec, w, d, hgt), bend)
	return mi


# ---------------------------------------------------------------- one façade

static func _side(mb: MeshBuilder, rng: RandomNumberGenerator, spec: Dictionary, name: String,
		o: Vector3, r: Vector3, n: Vector3, width: float, hgt: float, shared_vs: Array = []) -> void:
	var sd = spec.get("sides", {}).get(name, {})
	var blank := sd is String
	var basis := Basis(r, UP, n)
	var p := func(u: float, v: float, dp: float) -> Vector3:
		return o + r * u + UP * v + n * dp

	# a side listed in "kit_sides" gets its wall and windows from kit pieces placed by main.gd;
	# here it only keeps the building-wide trim (plinth, string course, cornice, quoins)
	var kit: bool = name in spec.get("kit_sides", [])
	var ops := [] if (blank or kit) else _layout(rng, spec, sd, width)

	# wall with holes: cut the façade into a grid along every opening edge
	var us := [0.0, width]
	var vs := [0.0, hgt]
	for sv in shared_vs:
		var fresh := true
		for e in vs:
			if absf(e - sv) < 0.0005:
				fresh = false
		if fresh:
			vs.append(sv)
	for op in ops:
		us.append(op.u0); us.append(op.u1)
		vs.append(op.v0); vs.append(op.top)
	var ck: float = wonk * float(spec.get("crook", 1.0))
	if ck > 0.0:     # extra cuts near the corners so they can be rounded
		for f in [0.2, 0.45, 0.72, 1.0]:
			for cu2 in [0.3 * ck * f, width - 0.3 * ck * f]:
				var clear := true
				for e in us:
					if absf(e - cu2) < 0.03:
						clear = false
				if clear:
					us.append(cu2)
	us.sort(); vs.sort()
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
			var hole := false
			for op in ops:
				if cu > op.u0 and cu < op.u1 and cv > op.v0 and cv < op.top:
					hole = true
					break
			if not hole and not kit:
				mb.quad("wall", p.call(u0, v0, 0), p.call(u1, v0, 0), p.call(u1, v1, 0),
					p.call(u0, v1, 0), n)

	for op in ops:
		_opening(mb, rng, spec, op, p, basis, r, n)

	if blank and not spec.get("trim_blank", true):
		return
	var trim: Color = spec.get("trim", Color(0.80, 0.76, 0.68))

	# stone plinth, broken where doors and shopfronts reach the ground
	var gaps := []
	for op in ops:
		if op.v0 < 0.6:
			gaps.append([op.u0 - TRIM_W, op.u1 + TRIM_W])
	gaps.sort_custom(func(a, b): return a[0] < b[0])
	var cur := -0.05
	gaps.append([width + 0.05, width + 0.05])
	for g in gaps:
		if g[0] - cur > 0.05:
			var mid: float = (cur + g[0]) * 0.5
			mb.bbox("stone", p.call(mid, 0.28, 0.045), Vector3(g[0] - cur, 0.56, 0.09), basis,
				trim.darkened(0.12))
			mb.bbox("stone", p.call(mid, 0.59, 0.03), Vector3(g[0] - cur, 0.07, 0.13), basis, trim)
		cur = max(cur, g[1])

	# string course at first-floor level, cornice under the eaves
	if int(spec.floors) > 1 and spec.get("string_course", true):
		mb.bbox("stone", p.call(width / 2, GF - 0.02, 0.04), Vector3(width + 0.16, 0.17, 0.08),
			basis, trim)
		mb.bbox("stone", p.call(width / 2, GF + 0.085, 0.06), Vector3(width + 0.24, 0.05, 0.12),
			basis, trim)
	mb.bbox("stone", p.call(width / 2, hgt - 0.13, 0.07), Vector3(width + 0.28, 0.26, 0.14),
		basis, trim)
	mb.bbox("stone", p.call(width / 2, hgt - 0.34, 0.035), Vector3(width + 0.14, 0.16, 0.07),
		basis, trim.darkened(0.06))

	# quoins: alternating long and short corner stones
	if spec.get("quoins", false):
		var y := 0.62
		var k := 0
		while y < hgt - 0.75:
			var qw := 0.52 if k % 2 == 0 else 0.34
			var tone := trim.darkened(0.04 * (k % 3))
			mb.bbox("stone", p.call(qw / 2 - 0.03, y + 0.2, 0.035), Vector3(qw, 0.37, 0.07),
				basis, tone)
			mb.bbox("stone", p.call(width - qw / 2 + 0.03, y + 0.2, 0.035), Vector3(qw, 0.37, 0.07),
				basis, tone)
			y += 0.41
			k += 1


## Works out where the openings go on one façade.
static func _layout(rng: RandomNumberGenerator, spec: Dictionary, sd: Dictionary,
		width: float, all_windows := false) -> Array:
	var ops := []
	var bays: int = sd.get("bays", max(1, int(width / 2.4)))
	var bw := width / bays
	var gf: Array = sd.get("gf", [])
	var balc: Dictionary = sd.get("balc", {})
	var skip: Array = sd.get("skip", [])
	var floors: int = spec.floors
	for b in bays:
		var cu := bw * (b + 0.5)
		var kind: String = gf[b] if b < gf.size() else ("win" if (all_windows or rng.randf() < 0.75) else "none")
		match kind:
			"win":
				ops.append(_op("window", cu, 0.98, 1.15, 1.3, false, 0, b))
			"door":
				ops.append(_op("door", cu, 1.1, 0.18, 2.15, false, 0, b))
			"door_arch":
				ops.append(_op("door", cu, 1.2, 0.18, 1.7, true, 0, b))
			"shop":
				ops.append(_op("shop", cu, min(bw - 0.75, 2.3), 0.62, 1.95, false, 0, b))
			"arch":
				ops.append(_op("shop", cu, min(bw - 0.8, 1.9), 0.18, 1.55, true, 0, b))
			"boat":      # wide boat-store or cart arch with timber doors, at ground level
				ops.append(_op("boat", cu, min(bw - 0.7, 2.7), 0.0, 1.45, true, 0, b))
			"portal":    # church door
				ops.append(_op("door", cu, 2.1, 0.18, 2.5, true, 0, b))
			"lancet":    # tall arched church window, no shutters
				ops.append(_op("window", cu, 0.95, 3.4, 2.7, true, 0, b))
			"chapel_door":
				ops.append(_op("door", cu, 1.3, 0.18, 1.5, true, 0, b))
			"slitwin":
				ops.append(_op("window", cu, 0.5, 2.0, 0.9, true, 0, b))
			"belfry":    # open arch near the top of a tower
				ops.append(_op("void", cu, min(bw - 1.3, 1.5), height(spec) - 4.3, 2.0, true, 0, b))
				ops.append(_op("void", cu, 0.34, height(spec) * 0.42, 1.1, false, 0, b))
		for f in range(1, floors):
			if [f, b] in skip:
				continue
			var base := GF + FL * (f - 1)
			var has_balc: bool = balc.has(f) and b in balc[f]
			if has_balc:
				var op := _op("french", cu, 1.02, base + 0.03, 2.2, false, f, b)
				op.balcony = true
				ops.append(op)
			else:
				var top_floor := f == floors - 1
				var hh := 1.25 if (top_floor and floors > 2) else 1.5
				ops.append(_op("window", cu, 0.98, base + 0.92, hh, false, f, b))
	# nothing lines up exactly: nudge each opening a little off its grid position
	var ck: float = wonk * float(spec.get("crook", 1.0))
	if ck > 0.0:
		var jr := RandomNumberGenerator.new()
		for op in ops:
			# each opening's nudge depends only on which opening it is, never on the others
			jr.seed = hash([int(spec.get("seed", 1)), int(width * 100.0), op.floor, op.bay, op.kind, int(op.v0 * 10.0)])
			var big: bool = op.kind in ["shop", "boat", "void"] or (op.u1 - op.u0) > 1.6
			var du := jr.randf_range(-0.16, 0.16) * ck * (0.3 if big else 1.0)
			var dv := jr.randf_range(-0.11, 0.11) * ck
			var gw := 1.0 + jr.randf_range(-0.10, 0.10) * ck
			if op.v0 < 0.7 or op.balcony:
				dv = 0.0 if op.v0 < 0.7 else dv * 0.4
			var cc: float = (op.u0 + op.u1) * 0.5 + du
			var half: float = (op.u1 - op.u0) * 0.5 * gw
			op.u0 = cc - half
			op.u1 = cc + half
			op.v0 += dv
			op.v1 += dv
			op.top = op.v1 + (half if op.arch else 0.0)
	return ops


static func _op(kind: String, cu: float, w: float, v0: float, h: float, arch: bool, floor_i: int,
		bay: int) -> Dictionary:
	var op := {
		"kind": kind, "u0": cu - w / 2, "u1": cu + w / 2, "v0": v0, "v1": v0 + h, "arch": arch,
		"floor": floor_i, "bay": bay, "balcony": false,
	}
	op.top = op.v1 + (w / 2 if arch else 0.0)
	return op


# ---------------------------------------------------------------- one opening

static func _opening(mb: MeshBuilder, rng: RandomNumberGenerator, spec: Dictionary, op: Dictionary,
		p: Callable, basis: Basis, r: Vector3, n: Vector3) -> void:
	var u0: float = op.u0
	var u1: float = op.u1
	var v0: float = op.v0
	var v1: float = op.v1
	var ow := u1 - u0
	var cu := (u0 + u1) * 0.5
	var rad := ow * 0.5
	var trim: Color = spec.get("trim", Color(0.80, 0.76, 0.68))
	var shut: Color = spec.get("shutter", Color(0.30, 0.50, 0.28))
	var frame_col: Color = spec.get("frame", Color(0.92, 0.90, 0.84))
	var door_col: Color = spec.get("door", Color(0.50, 0.33, 0.20))
	var dk := Color(0.62, 0.60, 0.58)   # reveals sit in shade: slightly darker plaster
	var back := -REVEAL

	# reveals (the thickness of the wall)
	mb.quad("wall", p.call(u0, v0, 0), p.call(u0, v1, 0), p.call(u0, v1, back),
		p.call(u0, v0, back), r, dk)
	mb.quad("wall", p.call(u1, v0, 0), p.call(u1, v1, 0), p.call(u1, v1, back),
		p.call(u1, v0, back), -r, dk)
	mb.quad("stone", p.call(u0, v0, 0), p.call(u1, v0, 0), p.call(u1, v0, back),
		p.call(u0, v0, back), UP, trim)
	var arc := []
	if op.arch:
		var segs := 12
		for k in segs + 1:
			var a := PI * k / segs
			arc.append(Vector2(cu + rad * cos(a), v1 + rad * sin(a)))
		for k in segs:
			var a0: Vector2 = arc[k]
			var a1: Vector2 = arc[k + 1]
			var am := PI * (k + 0.5) / segs
			var inward := -(r * cos(am) + UP * sin(am))
			mb.quad("wall", p.call(a0.x, a0.y, 0), p.call(a1.x, a1.y, 0),
				p.call(a1.x, a1.y, back), p.call(a0.x, a0.y, back), inward, dk)
			# spandrel: wall between the arch and the square corner of the hole
			var corner := Vector2(u1, op.top) if k < segs / 2 else Vector2(u0, op.top)
			mb.tri("wall", p.call(corner.x, corner.y, 0), p.call(a0.x, a0.y, 0),
				p.call(a1.x, a1.y, 0), n)
	else:
		mb.quad("wall", p.call(u0, v1, 0), p.call(u1, v1, 0), p.call(u1, v1, back),
			p.call(u0, v1, back), -UP, dk)

	# what fills the hole
	var kind: String = op.kind
	if kind == "door":
		_door(mb, rng, op, p, basis, n, arc, door_col, spec.get("mat_door", "wood"))
	elif kind == "boat":
		_door(mb, rng, op, p, basis, n, arc, spec.get("boat_door", Color(0.36, 0.50, 0.50)).darkened(rng.randf() * 0.25),
			spec.get("mat_door", "wood"))
	elif kind == "void":
		var dark := Color(0.07, 0.07, 0.09)
		mb.quad("paint", p.call(u0, v0, back), p.call(u1, v0, back), p.call(u1, v1, back), p.call(u0, v1, back), n, dark)
		for k in arc.size() - 1:
			mb.tri("paint", p.call(cu, v1, back), p.call(arc[k].x, arc[k].y, back),
				p.call(arc[k + 1].x, arc[k + 1].y, back), n, dark)
	else:
		var gcol := Color(0.16, 0.22, 0.28) if kind != "shop" else Color(0.22, 0.26, 0.28)
		mb.quad("glass", p.call(u0, v0, back), p.call(u1, v0, back), p.call(u1, v1, back),
			p.call(u0, v1, back), n, gcol)
		for k in arc.size() - 1:
			mb.tri("glass", p.call(cu, v1, back), p.call(arc[k].x, arc[k].y, back),
				p.call(arc[k + 1].x, arc[k + 1].y, back), n, gcol)
		var fc := frame_col if kind != "shop" else door_col
		var fz := back + 0.035
		var ft := 0.065
		mb.box("paint", p.call(u0 + ft / 2, (v0 + v1) / 2, fz), Vector3(ft, v1 - v0, 0.07), basis, fc)
		mb.box("paint", p.call(u1 - ft / 2, (v0 + v1) / 2, fz), Vector3(ft, v1 - v0, 0.07), basis, fc)
		mb.box("paint", p.call(cu, v1 - ft / 2, fz), Vector3(ow, ft, 0.07), basis, fc)
		mb.box("paint", p.call(cu, v0 + ft / 2, fz), Vector3(ow, ft, 0.07), basis, fc)
		if kind == "shop":
			var parts: int = max(2, int(round(ow / 0.8)))
			for k in range(1, parts):
				mb.box("paint", p.call(u0 + ow * k / parts, (v0 + v1) / 2, fz),
					Vector3(0.05, v1 - v0, 0.06), basis, fc)
		else:
			mb.box("paint", p.call(cu, (v0 + v1) / 2, fz), Vector3(0.05, v1 - v0, 0.06), basis, fc)
			mb.box("paint", p.call(cu, v0 + (v1 - v0) * 0.62, fz), Vector3(ow, 0.04, 0.05), basis, fc)
			if kind == "french":
				mb.box("paint", p.call(cu, v0 + 0.3, fz - 0.01), Vector3(ow - 0.1, 0.5, 0.03),
					basis, fc.darkened(0.05))

	# stone surround
	var to := TRIM_OUT
	if op.arch:
		var segs2 := 9
		var seg_len := PI * (rad + TRIM_W * 0.5) / segs2
		for k in segs2:
			var am := PI * (k + 0.5) / segs2
			var radial := r * cos(am) + UP * sin(am)
			var tang := -r * sin(am) + UP * cos(am)
			var c: Vector3 = p.call(cu, v1, to * 0.5) + radial * (rad + TRIM_W * 0.5)
			var key := k == segs2 / 2
			var sz := Vector3(TRIM_W * (1.25 if key else 1.0), seg_len * 1.04, to * (1.5 if key else 1.0))
			mb.bbox("stone", c, sz, Basis(radial, tang, n), trim.darkened(0.03 * (k % 2)))
		for sgn in [-1.0, 1.0]:
			var uu: float = cu + sgn * (rad + TRIM_W * 0.5)
			mb.bbox("stone", p.call(uu, (v0 + v1) / 2, to * 0.5), Vector3(TRIM_W, v1 - v0, to), basis, trim)
			mb.bbox("stone", p.call(uu, v1, to * 0.6), Vector3(TRIM_W + 0.05, 0.12, to * 1.3), basis, trim)
	else:
		for sgn in [-1.0, 1.0]:
			var uu: float = cu + sgn * (rad + TRIM_W * 0.5)
			mb.bbox("stone", p.call(uu, (v0 + v1) / 2, to * 0.5), Vector3(TRIM_W, v1 - v0, to), basis, trim)
		mb.bbox("stone", p.call(cu, v1 + TRIM_W * 0.55, to * 0.6),
			Vector3(ow + TRIM_W * 2 + 0.12, TRIM_W * 1.1, to * 1.25), basis, trim)
		if kind == "shop":
			mb.bbox("stone", p.call(cu, v1 + TRIM_W * 1.2, to * 0.9),
				Vector3(ow + TRIM_W * 2 + 0.24, 0.07, to * 1.8), basis, trim)
	if kind == "window" or kind == "shop":
		mb.bbox("stone", p.call(cu, v0 - 0.055, (to + 0.1) * 0.5),
			Vector3(ow + TRIM_W * 2 + 0.18, 0.11, to + 0.12), basis, trim)
		mb.bbox("stone", p.call(cu, v0 - 0.15, to * 0.5),
			Vector3(ow + TRIM_W * 2 + 0.06, 0.09, to), basis, trim.darkened(0.06))
	if kind == "door" or (kind == "shop" and op.arch):
		mb.bbox("stone", p.call(cu, 0.09, 0.3), Vector3(ow + 0.75, 0.18, 0.6), basis, trim.darkened(0.08))
		mb.bbox("stone", p.call(cu, 0.045, 0.62), Vector3(ow + 1.1, 0.09, 0.5), basis, trim.darkened(0.14))

	if (kind == "window" or kind == "french") and not op.arch and spec.get("shutters", true):
		_shutters(mb, rng, op, p, r, n, shut, spec.get("shutters_closed", 0.15), spec.get("mat_shutter", "paint"))
	if op.balcony:
		_balcony(mb, rng, op, p, basis, r, n, trim)
	elif kind == "window" and not op.arch and rng.randf() < spec.get("flowerbox", 0.35):
		_flowerbox(mb, rng, p.call(cu, v0 + 0.02, to + 0.16), basis, ow * 0.9)


static func _door(mb: MeshBuilder, rng: RandomNumberGenerator, op: Dictionary, p: Callable,
		basis: Basis, n: Vector3, arc: Array, col: Color, mat := "wood") -> void:
	var u0: float = op.u0
	var u1: float = op.u1
	var v0: float = op.v0
	var v1: float = op.v1
	var cu := (u0 + u1) * 0.5
	var z := -REVEAL * 0.75
	mb.quad(mat, p.call(u0, v0, z), p.call(u1, v0, z), p.call(u1, v1, z), p.call(u0, v1, z), n, col)
	for k in arc.size() - 1:
		mb.tri(mat, p.call(cu, v1, z), p.call(arc[k].x, arc[k].y, z),
			p.call(arc[k + 1].x, arc[k + 1].y, z), n, col.darkened(0.1))
	var ow := u1 - u0
	var planks: int = max(5, int(ow / 0.24))
	for k in planks:
		var uu := u0 + ow * (k + 0.5) / planks
		mb.box(mat, p.call(uu, (v0 + v1) / 2, z + 0.02), Vector3(ow / planks - 0.025, v1 - v0 - 0.04, 0.04),
			basis, col.darkened(0.05 * (k % 2)) if k % 2 == 0 else col.lightened(0.04))
	for vv in [v0 + 0.25, v1 - 0.25]:
		mb.box(mat, p.call(cu, vv, z + 0.045), Vector3(ow - 0.04, 0.12, 0.03), basis, col.darkened(0.18))
	mb.box(mat, p.call(cu, v1 + 0.02, z + 0.03), Vector3(ow, 0.08, 0.07), basis, col.darkened(0.25))
	mb.box("iron", p.call(u1 - 0.2, v0 + 1.02, z + 0.08), Vector3(0.05, 0.14, 0.06), basis, Color(0.75, 0.62, 0.3))


static func _shutters(mb: MeshBuilder, rng: RandomNumberGenerator, op: Dictionary, p: Callable,
		r: Vector3, n: Vector3, col: Color, closed_chance: float, mat := "paint") -> void:
	var u0: float = op.u0
	var u1: float = op.u1
	var v0: float = op.v0 + 0.03
	var hh: float = op.v1 - op.v0 - 0.06
	var lw: float = (u1 - u0) * 0.5 - 0.01
	var roll := rng.randf()
	for side in 2:
		var closed := roll < closed_chance or (roll < closed_chance * 1.8 and side == 0)
		var c := col.darkened(rng.randf_range(0.0, 0.08))
		var hinge: Vector3
		var dir: Vector3
		if closed:
			hinge = p.call(u0 if side == 0 else u1, v0, -0.07)
			dir = r if side == 0 else -r
		else:
			var t := deg_to_rad(rng.randf_range(2.0, 20.0))
			hinge = p.call(u0 - 0.01 if side == 0 else u1 + 0.01, v0, TRIM_OUT + 0.035)
			dir = ((-r if side == 0 else r) * cos(t) + n * sin(t)).normalized()
		_leaf(mb, hinge, dir, lw, hh, c, mat)


## One louvred shutter leaf: stiles, rails and angled slats.
static func _leaf(mb: MeshBuilder, hinge: Vector3, dir: Vector3, lw: float, hh: float, col: Color, mat := "paint",
		droop := 0.0) -> void:
	var z := dir.cross(UP).normalized()
	var b := Basis(dir, UP, z)
	if droop != 0.0:
		var inner := MeshBuilder.new()
		_leaf(inner, Vector3.ZERO, dir, lw, hh, col, mat, 0.0)
		var rot := Basis(z, droop)
		for m in inner.surf:
			var s: Dictionary = inner.surf[m]
			for i in range(0, s.v.size(), 3):
				mb.tri(m, hinge + rot * s.v[i], hinge + rot * s.v[i + 1], hinge + rot * s.v[i + 2],
					rot * s.n[i], s.c[i])
		return
	var th := 0.045
	var st := 0.065
	var mid := hinge + dir * lw * 0.5 + UP * hh * 0.5
	mb.box(mat, hinge + dir * st * 0.5 + UP * hh * 0.5, Vector3(st, hh, th), b, col)
	mb.box(mat, hinge + dir * (lw - st * 0.5) + UP * hh * 0.5, Vector3(st, hh, th), b, col)
	for vv in [st * 0.5, hh * 0.5, hh - st * 0.5]:
		mb.box(mat, hinge + dir * lw * 0.5 + UP * vv, Vector3(lw - st * 2, st, th), b, col)
	var sb := b * Basis(Vector3.RIGHT, deg_to_rad(38))
	var sc := col.darkened(0.12)
	var y := st + 0.04
	while y < hh - st:
		if abs(y - hh * 0.5) > st * 0.7:
			mb.box(mat, hinge + dir * lw * 0.5 + UP * y, Vector3(lw - st * 2, 0.012, 0.05), sb, sc)
		y += 0.075
	# backing so you cannot see through between slats from far away
	mb.box(mat, mid, Vector3(lw - st * 2, hh - st * 2, 0.006), b, col.darkened(0.45))


static func _balcony(mb: MeshBuilder, rng: RandomNumberGenerator, op: Dictionary, p: Callable,
		basis: Basis, r: Vector3, n: Vector3, trim: Color) -> void:
	var cu: float = (op.u0 + op.u1) * 0.5
	var bw: float = (op.u1 - op.u0) + 1.0
	var dep := 0.85
	var v: float = op.v0
	mb.bbox("stone", p.call(cu, v - 0.07, dep * 0.5), Vector3(bw, 0.14, dep), basis, trim)
	mb.bbox("stone", p.call(cu, v - 0.17, dep * 0.5 - 0.04), Vector3(bw - 0.12, 0.07, dep - 0.08), basis,
		trim.darkened(0.07))
	for sgn in [-1.0, 1.0]:
		var uu: float = cu + sgn * (bw * 0.5 - 0.22)
		mb.taper("stone", p.call(uu, v - 0.62, 0.09), Vector2(0.17, 0.18), Vector2(0.19, 0.66), 0.42,
			basis, trim.darkened(0.04), Vector3(0, 0, 0.24))
	var iron := Color(0.17, 0.17, 0.19)
	var rh := 1.0
	var x0 := cu - bw * 0.5 + 0.04
	var x1 := cu + bw * 0.5 - 0.04
	var zf := dep - 0.04
	for vv in [v + rh, v + 0.09]:
		mb.box("iron", p.call(cu, vv, zf), Vector3(x1 - x0 + 0.03, 0.035, 0.035), basis, iron)
		for uu in [x0, x1]:
			mb.box("iron", p.call(uu, vv, zf * 0.5), Vector3(0.035, 0.035, zf), basis, iron)
	var cnt := int((x1 - x0) / 0.13)
	for k in cnt + 1:
		mb.box("iron", p.call(lerp(x0, x1, float(k) / cnt), v + rh * 0.5 + 0.04, zf),
			Vector3(0.022, rh - 0.08, 0.022), basis, iron)
	var cs := int(zf / 0.13)
	for k in range(1, cs):
		for uu in [x0, x1]:
			mb.box("iron", p.call(uu, v + rh * 0.5 + 0.04, zf * k / cs), Vector3(0.022, rh - 0.08, 0.022),
				basis, iron)
	# pots on the balcony
	for k in rng.randi_range(1, 3):
		var pu := rng.randf_range(x0 + 0.2, x1 - 0.2)
		Props.pot(mb, rng, p.call(pu, v, zf - 0.2), rng.randf_range(0.55, 0.8))


static func _flowerbox(mb: MeshBuilder, rng: RandomNumberGenerator, c: Vector3, basis: Basis,
		w: float) -> void:
	mb.box("paint", c + UP * 0.08, Vector3(w, 0.17, 0.2), basis, TERRACOTTA.darkened(rng.randf_range(0.0, 0.15)))
	var fc: Color = FLOWERS[rng.randi() % FLOWERS.size()]
	var cnt := int(w / 0.2)
	for k in cnt:
		var off := basis.x * (-w * 0.5 + w * (k + 0.5) / cnt)
		mb.blob("paint", c + off + UP * 0.22, Vector3(0.14, 0.11, 0.13), LEAF.darkened(rng.randf() * 0.15), rng, 6, 4)
		mb.blob("paint", c + off + UP * rng.randf_range(0.27, 0.33) + basis.z * rng.randf_range(-0.03, 0.06),
			Vector3(0.075, 0.06, 0.075), fc, rng, 5, 3)


# ---------------------------------------------------------------- roof

static func _roof(mb: MeshBuilder, spec: Dictionary, w: float, d: float, hgt: float) -> void:
	var wood := Color(0.45, 0.33, 0.24)
	var ov: float = spec.get("overhang", 0.55)
	var pitch := deg_to_rad(spec.get("pitch", 23.0))
	if spec.get("roof", "hip") == "gable":
		# ridge runs front to back; the front and back walls rise into gables
		var gy := hgt + 0.02
		var gx := w / 2 + 0.45
		var gz := d / 2 + 0.4
		var top := gy + gx * tan(pitch)
		var rf := Vector3(0, top, gz)
		var rb := Vector3(0, top, -gz)
		_roof_face(mb, spec.get("mat_roof", "roof"), [Vector3(gx, gy, gz), Vector3(gx, gy, -gz), rb, rf])
		_roof_face(mb, spec.get("mat_roof", "roof"), [Vector3(-gx, gy, -gz), Vector3(-gx, gy, gz), rf, rb])
		if RoofTiles.takes(spec.get("mat_roof", "roof")):
			RoofTiles.cap(rb, rf, fposmod(w * 3.7 + d * 5.3, 1.0), false)
		else:
			mb.box("paint", (rf + rb) * 0.5 + UP * 0.03, Vector3(0.26, 0.12, gz * 2), Basis.IDENTITY, Color(0.80, 0.42, 0.27))
		var apex := hgt + (w / 2) * tan(pitch)
		for sgn in [1.0, -1.0]:
			var z: float = sgn * d / 2
			mb.tri("wall", Vector3(-w / 2, hgt, z), Vector3(w / 2, hgt, z), Vector3(0, apex, z), Vector3(0, 0, sgn))
			# soffits under the overhang
			mb.quad("wood", Vector3(sgn * w / 2, gy, gz), Vector3(sgn * gx, gy, gz), Vector3(sgn * gx, gy, -gz),
				Vector3(sgn * w / 2, gy, -gz), -UP, wood.darkened(0.2))
		return
	var y := hgt + 0.04
	var ex := w / 2 + ov
	var ez := d / 2 + ov
	var c := [Vector3(-ex, y, ez), Vector3(ex, y, ez), Vector3(ex, y, -ez), Vector3(-ex, y, -ez)]
	# soffit and fascia
	mb.quad("wood", c[0], c[1], c[2], c[3], -UP, wood.darkened(0.2))
	mb.box("wood", Vector3(0, y + 0.03, ez), Vector3(ex * 2, 0.15, 0.07), Basis.IDENTITY, wood)
	mb.box("wood", Vector3(0, y + 0.03, -ez), Vector3(ex * 2, 0.15, 0.07), Basis.IDENTITY, wood)
	mb.box("wood", Vector3(ex, y + 0.03, 0), Vector3(0.07, 0.15, ez * 2), Basis.IDENTITY, wood)
	mb.box("wood", Vector3(-ex, y + 0.03, 0), Vector3(0.07, 0.15, ez * 2), Basis.IDENTITY, wood)
	# rafter ends showing under the eaves
	var cnt := int(ex * 2 / 0.6)
	for k in cnt:
		var x := -ex + ex * 2 * (k + 0.5) / cnt
		for sgn in [-1.0, 1.0]:
			mb.box("wood", Vector3(x, y - 0.06, sgn * (ez - 0.22)), Vector3(0.1, 0.12, 0.42), Basis.IDENTITY, wood.darkened(0.1))
	y += 0.1
	for i in 4:
		c[i].y = y
	var rcol := Color(0.80, 0.42, 0.27)
	var rmat: String = spec.get("mat_roof", "roof")
	if w >= d:
		var hh := ez * tan(pitch)
		var r0 := Vector3(-(ex - ez), y + hh, 0)
		var r1 := Vector3(ex - ez, y + hh, 0)
		_roof_face(mb, rmat, [c[0], c[1], r1, r0])
		_roof_face(mb, rmat, [c[2], c[3], r0, r1])
		_roof_face(mb, rmat, [c[1], c[2], r1])
		_roof_face(mb, rmat, [c[3], c[0], r0])
		if RoofTiles.takes(rmat):
			if r0.distance_to(r1) > 0.05:
				RoofTiles.cap(r0, r1, fposmod(w * 3.7 + d * 5.3, 1.0), false)
		else:
			mb.box("paint", (r0 + r1) * 0.5 + UP * 0.03, Vector3((ex - ez) * 2 + 0.3, 0.12, 0.26), Basis.IDENTITY, rcol)
		for pair in [[c[0], r0], [c[1], r1], [c[2], r1], [c[3], r0]]:
			_hip_cap(mb, pair[0], pair[1], rcol)
	else:
		var hh := ex * tan(pitch)
		var r0 := Vector3(0, y + hh, ez - ex)
		var r1 := Vector3(0, y + hh, -(ez - ex))
		_roof_face(mb, rmat, [c[1], c[2], r1, r0])
		_roof_face(mb, rmat, [c[3], c[0], r0, r1])
		_roof_face(mb, rmat, [c[0], c[1], r0])
		_roof_face(mb, rmat, [c[2], c[3], r1])
		if RoofTiles.takes(rmat):
			if r0.distance_to(r1) > 0.05:
				RoofTiles.cap(r0, r1, fposmod(w * 3.7 + d * 5.3, 1.0), false)
		else:
			mb.box("paint", (r0 + r1) * 0.5 + UP * 0.03, Vector3(0.26, 0.12, (ez - ex) * 2 + 0.3), Basis.IDENTITY, rcol)
		for pair in [[c[0], r0], [c[1], r0], [c[2], r1], [c[3], r1]]:
			_hip_cap(mb, pair[0], pair[1], rcol)


static func _hip_cap(mb: MeshBuilder, a: Vector3, b: Vector3, col: Color) -> void:
	if RoofTiles.near != null or RoofTiles.far != null:
		RoofTiles.cap(a, b, fposmod(absf(a.x * 3.1 + b.z * 4.7), 1.0), true)
		return
	var dir := (b - a).normalized()
	var side := dir.cross(UP).normalized()
	var up := side.cross(dir).normalized()
	mb.box("paint", (a + b) * 0.5 + up * 0.03, Vector3((b - a).length(), 0.11, 0.24), Basis(dir, up, side), col)


## One roof plane; pts[0]→pts[1] is the eave. UVs are in metres for the tile shader.
static func _roof_face(mb: MeshBuilder, rmat: String, pts: Array) -> void:
	var e: Vector3 = (pts[1] - pts[0]).normalized()
	var n: Vector3 = e.cross(pts[2] - pts[0]).normalized()
	if n.y < 0:
		n = -n
	var s := n.cross(e).normalized()
	if s.y < 0:
		s = -s
	var uv := []
	for q in pts:
		uv.append(Vector2((q - pts[0]).dot(e), (q - pts[0]).dot(s)))
	if RoofTiles.takes(rmat):                            # R1: the tiled roof
		RoofTiles.slope(pts, uv, n, e, s, pts[0], fposmod(absf(pts[0].x * 3.7 + pts[0].z * 5.3 + pts[2].y * 1.9), 1.0))
		return
	if pts.size() == 4:
		mb.quad(rmat, pts[0], pts[1], pts[2], pts[3], n, Color.WHITE, uv)
	else:
		mb.tri(rmat, pts[0], pts[1], pts[2], n, Color.WHITE, uv[0], uv[1], uv[2])


static func _chimney(mb: MeshBuilder, rng: RandomNumberGenerator, w: float, d: float, hgt: float, plain := false) -> void:
	var x := rng.randf_range(-w * 0.28, w * 0.28)
	var z := rng.randf_range(-d * 0.2, d * 0.2)
	var base := Vector3(x, hgt + 0.4, z)
	var hh := rng.randf_range(1.5, 2.1)
	if plain:                                                # H3: a poor house's square brick stack with an open top
		hh -= 0.25
		mb.box("chimney_brick", base + UP * hh * 0.5, Vector3(0.56, hh, 0.56))
		mb.box("chimney_brick", base + UP * (hh - 0.09), Vector3(0.66, 0.14, 0.66))
		mb.box("paint", base + UP * (hh + 0.002), Vector3(0.32, 0.012, 0.32), Basis.IDENTITY, Color(0.05, 0.045, 0.04))
		return
	mb.box("wall", base + UP * hh * 0.5, Vector3(0.6, hh, 0.6))
	mb.bbox("stone", base + UP * (hh + 0.05), Vector3(0.78, 0.1, 0.78), Basis.IDENTITY, Color(0.78, 0.74, 0.66))
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			mb.box("paint", base + UP * (hh + 0.2) + Vector3(sx * 0.26, 0, sz * 0.26), Vector3(0.1, 0.22, 0.1),
				Basis.IDENTITY, TERRACOTTA.darkened(0.1))
	mb.taper("paint", base + UP * (hh + 0.31), Vector2(0.86, 0.86), Vector2(0.1, 0.1), 0.26, Basis.IDENTITY,
		TERRACOTTA)
