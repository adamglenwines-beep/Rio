class_name HillPlants
extends RefCounted
## X3 (plots, checks and cliffs run, 25 Dec 2026): real plants of the dry hills in place of the spiky clumps: mastic, myrtle, rock rose, rosemary,
## tree spurge and broom as leaf pictures round a dark middle, straw-coloured grass, everlasting, thyme, small weeds and an agave now and then.
## This file knows their shapes and which of them takes which place; scripts/ground_cover.gd still finds the places, keeps them off
## lanes, houses, yards and cliffs and draws them. Drawing only, no rules. Every choice comes from the place itself.
## Numbers: data/hill_plants.json. The leaves: textures/hill_leaves.webp (tools/textures/hill_leaves.py).

static var cfg := {}
static var _mat: ShaderMaterial
static var _shapes := {}                 # kind -> its ArrayMeshes (each holds itself three times: all leaves, fewer, a few)
static var made_ms := 0.0                # how long making them took, for the timing notes


static func on() -> bool:
	return StoneRun.on("plants") and StoneRun.on("hill")


static func C() -> Dictionary:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/hill_plants.json"))
	return cfg


static func material() -> ShaderMaterial:
	if _mat == null:
		var L: Dictionary = C().light
		_mat = ShaderMaterial.new()
		_mat.shader = load("res://shaders/hill_plant.gdshader")
		_mat.set_shader_parameter("tex", load("res://textures/hill_leaves.webp"))
		for k in ["tint", "through"]:
			_mat.set_shader_parameter(k, Vector3(L[k][0], L[k][1], L[k][2]))
		for k in ["grey", "cut", "thick"]:
			_mat.set_shader_parameter(k, float(L[k]))
		_mat.set_shader_parameter("thin_edge", Vector2(L.thin_edge[0], L.thin_edge[1]))
		_mat.set_shader_parameter("thin_top", Vector2(L.thin_top[0], L.thin_top[1]))
	return _mat


## The shapes of every kind, made once.
static func shapes() -> Dictionary:
	if _shapes.is_empty():
		var t0 := Time.get_ticks_usec()
		var n := 0
		for kind in C().kinds:
			var K = C().kinds[kind]
			n += 1
			if not K is Dictionary or K.has("as"):
				continue
			_shapes[kind] = []
			for i in int(K.shapes):
				var rng := RandomNumberGenerator.new()
				rng.seed = 9900 + n * 10 + i
				_shapes[kind].append(_make(K, rng))
		made_ms = (Time.get_ticks_usec() - t0) / 1000.0
	return _shapes


## Is this one of the kinds (and not a stone, or one of the old clumps)? Its entry in the data, or nothing.
static func kind(what: String) -> Dictionary:
	var K = C().kinds.get(what)
	return K if K is Dictionary else {}


# ---------------------------------------------------------------- which plant takes which place

## The side of the largest piece of ground plants are drawn with (V3's give_way looks for the pieces a lane crosses).
static func widest() -> float:
	var out := 0.0
	for k in C().kinds:
		out = maxf(out, float((C().kinds[k] as Dictionary).get("patch_m", 0.0)) if C().kinds[k] is Dictionary else 0.0)
	return out


## The old places (GroundCover's candidates: spot, height, sort, size, colour, turn, how tall, shape, luck and, beside a cliff, how it is to stand) with the new
## plants on them. The stones stay as they are. A new one has a finished basis where the old one has a turn, and four things more at its end:
## its square of the town (DrawnGround.block), how far its foot reaches (metres), the piece of ground it is drawn with and the middle of that.
static func places(old: Array, cover: GroundCover, me := -1):       # (V3: a little in each picture; null: not wanted any more)
	var W: Dictionary = C().which
	var H: Dictionary = C().how_many
	var out := []
	var bushes := []
	var rng := RandomNumberGenerator.new()
	for cnd in old:
		if me >= 0 and cover.field.pace.over() and await cover.field.pace.gone("plants", me):
			return null
		var p: Vector2 = cnd[0]
		if cnd[2] == "stone":
			out.append(cnd)
			continue
		if cnd[2] == "bush" and hash([p, 91]) % 1000 < int(float(H.empty) * 1000.0):
			continue
		if cnd[2] == "tuft":
			var in_it := smoothstep(float(H.grass.edge[0]), float(H.grass.edge[1]), cover._noise_at(p.x * float(H.grass.drift) + 0.13, p.y * float(H.grass.drift) + 0.71))
			if hash([p, 47]) % 1000 < int(lerpf(float(H.grass.empty[1]), float(H.grass.empty[0]), in_it) * 1000.0):
				continue
		rng.seed = hash([p, 17])
		var size: float = cnd[3]
		var what := ""
		if cnd[2] == "bush":                                  # the same kinds grow together, with others between
			var mix: Array = W.bush
			size = clampf(size, float(W.bush_size[0]), float(W.bush_size[1]))
			what = mix[int(cover._noise_at(p.x * float(W.drift) + 0.3, p.y * float(W.drift) + 0.6) * float(W.turns)) % mix.size()] if rng.randf() < float(W.together) else mix[rng.randi() % mix.size()]
			if rng.randf() < float(W.agave):
				what = "agave"
		else:
			var mix: Array = W[cnd[2]]
			what = mix[rng.randi() % mix.size()]
		var e := _entry(cover, p, cnd[1], what, size, cnd[5], cnd[6], cnd[8], rng)
		if cnd.size() > 9:
			e[9] = cnd[9].slice(0, 4)
			e[9][0] = INF
		out.append(e)
		if cnd[2] == "bush":
			bushes.append([e, what])
	for b in bushes:                                          # company at their feet
		if me >= 0 and cover.field.pace.over() and await cover.field.pace.gone("plants", me):
			return null
		_company(cover, b[0], b[1], H.company, W, out)
	return _off_boulders(out)


## X3, second try (25 Dec): none grows inside the boulders at the ends of the terrace walls (TerraceWalls.boulders); a bush or an agave, whose leaves
## are stiff and wide, keeps a share of its own width off them as well. The stones of the ground stay.
static func _off_boulders(list: Array) -> Array:
	const SQUARE := 8.0
	var share := float(C().stand.off_boulders)
	var near := {}                                            # square of the ground -> the boulders in it or in one beside it
	for walls in TerraceWalls.boulders.values():
		for r: Vector3 in walls:
			for dx in [-1, 0, 1]:
				for dz in [-1, 0, 1]:
					var k := Vector2i(floori(r.x / SQUARE) + dx, floori(r.z / SQUARE) + dz)
					if not near.has(k):
						near[k] = []
					near[k].append(r)
	if near.is_empty():
		return list
	return list.filter(func(c):
		if c[2] is String and c[2] == "stone":
			return true
		var p: Vector2 = c[0]
		var here = near.get(Vector2i(floori(p.x / SQUARE), floori(p.y / SQUARE)))
		if here == null:
			return true
		var K := kind(c[2])
		var own: float = float(K.wide) * float(c[3]) * (share if K.make in ["shrub", "agave"] else 0.0)
		for r: Vector3 in here:
			if Vector2(r.x, r.z).distance_to(p) < r.y + own:
				return false
		return true)


static func _company(cover: GroundCover, bush: Array, own: String, M: Dictionary, W: Dictionary, out: Array) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([bush[0], 5])
	for i in int(M.each[rng.randi() % (M.each as Array).size()]):
		var a := rng.randf() * TAU
		var p: Vector2 = bush[0] + Vector2(cos(a), sin(a)) * float(bush[3]) * rng.randf_range(float(M.away[0]), float(M.away[1]))
		var sort: String = M.mix[rng.randi() % (M.mix as Array).size()]
		var what: String = own if sort == "own" else W[sort][rng.randi() % (W[sort] as Array).size()]
		var size := rng.randf_range(float(M.own_size[0]), float(M.own_size[1])) if sort == "own" else rng.randf_range(float(M.size[0]), float(M.size[1]))
		var turn := rng.randf() * TAU
		var tall := rng.randf_range(0.8, 1.15)
		var luck := rng.randf()
		if not cover.suits(p):
			continue
		var e := _entry(cover, p, DrawnGround.at_bare(p).x, what, size, turn, tall, luck, rng)
		e[9] = cover.beside(p, "bush", 0.8)
		out.append(e)


static func _entry(cover: GroundCover, p: Vector2, y: float, what: String, size: float, turn: float, tall: float, luck: float, rng: RandomNumberGenerator) -> Array:
	var K := kind(what)
	if K.has("as"):
		size *= float(K.times)
		what = K.as
		K = kind(what)
	var S: Dictionary = C().stand
	var L: Dictionary = C().colour
	var lum := rng.randf_range(float(L.light[0]), float(L.light[1]))
	var by: Array = K.tint if K.has("tint") else L.straw if K.has("straw") else L.other
	var col := Color(lum * float(by[0]), lum * rng.randf_range(1.0 - float(L.warm), 1.0 + float(L.warm)) * float(by[1]), lum * float(by[2]))
	var b := Basis(Vector3.UP, turn) * Basis.from_scale(Vector3(1.0, tall, 1.0))
	if K.make != "tuft":                                      # leaning with the slope, so that a wide one does not stand free of it on its lower side
		var d := Vector3(cover._height(p.x - 0.5, p.y) - cover._height(p.x + 0.5, p.y), 1.0, cover._height(p.x, p.y - 0.5) - cover._height(p.x, p.y + 0.5)).normalized()
		var up := Vector3.UP.lerp(d, float(S.flat_lean if K.make == "mat" else S.lean)).normalized()
		if up.y < 0.9999:
			b = Basis(Vector3(up.z, 0.0, -up.x).normalized(), minf(Vector3.UP.angle_to(up), deg_to_rad(float(S.most)))) * b
	var side := float(K.patch_m)                              # the piece of ground it is drawn with, and which of its kind's shapes that uses
	var cx := floori(p.x / side)
	var cz := floori(p.y / side)
	var shape := posmod(cx * 3 + cz * 5, int(K.shapes))
	return [p, y, what, size, col, b, tall, shape, luck, null, DrawnGround.block(p), float(K.wide) * size * float(S.foot), [cx, cz, what, shape], Vector3((cx + 0.5) * side, 0.0, (cz + 0.5) * side)]


# ---------------------------------------------------------------- the shapes

## The corners of one shape, and which of them each of its three copies is made of.
class Leaves:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var uv := PackedVector2Array()
	var u2 := PackedVector2Array()                             # how far it may bend; and 1 where there is no picture on it, 0.3 on the top of a bush
	var near := PackedInt32Array()
	var some := PackedInt32Array()
	var few := PackedInt32Array()

	func vert(p: Vector3, nn: Vector3, col: Color, t: Vector2, e: Vector2) -> int:
		v.append(p)
		n.append(nn.normalized())
		c.append(col)
		uv.append(t)
		u2.append(e)
		return v.size() - 1

	## A leaf picture standing on `foot`, `way` up its middle and `side` across it; half its width and its height in metres; how light at the foot
	## and at the tip. The light falls on it as on the round bush it is part of (`heart`), not as on a flat card.
	func card(to: PackedInt32Array, foot: Vector3, way: Vector3, side: Vector3, hw: float, h: float, cell: Array, heart: Vector3, lo: float, hi: float, flip := false) -> void:
		var u0 := float(cell[0]) * 0.25 + 0.003
		var u1 := u0 + 0.244
		if flip:
			var t := u0
			u0 = u1
			u1 = t
		var v0 := float(cell[1]) * 0.25 + 0.003
		var v1 := v0 + 0.244
		var k := v.size()
		for q in [[foot - side * hw, Vector2(u0, v1), lo, 0.0], [foot + side * hw, Vector2(u1, v1), lo, 0.0], [foot + side * hw + way * h, Vector2(u1, v0), hi, 1.0], [foot - side * hw + way * h, Vector2(u0, v0), hi, 1.0]]:
			var p: Vector3 = q[0]
			vert(p, (p - heart) * 1.4 + Vector3.UP * 0.55, Color(q[2], q[2], q[2]), q[1], Vector2(q[3], 0.0))
		to.append_array([k, k + 1, k + 2, k, k + 2, k + 3])

	## A rosette lying on a surface that looks `out`. top: on a bush (the shader hides it sooner when it is seen from its edge).
	func flat(to: PackedInt32Array, at: Vector3, out: Vector3, r: float, cell: Array, turn: float, heart: Vector3, light: float, top := false) -> void:
		var a := out.cross(Vector3.UP if absf(out.y) < 0.95 else Vector3.RIGHT).normalized().rotated(out, turn)
		card(to, at - a.cross(out) * r, a.cross(out), a, r, r * 2.0, cell, heart, light, light)
		for i in range(u2.size() - 4, u2.size()):              # it bends as a whole, more the higher it lies
			u2[i] = Vector2(clampf(minf(at.y, v[i].y), 0.0, 1.0), 0.3 if top else 0.0)

	func mesh(copies: Array) -> ArrayMesh:
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = v
		a[Mesh.ARRAY_NORMAL] = n
		a[Mesh.ARRAY_COLOR] = c
		a[Mesh.ARRAY_TEX_UV] = uv
		a[Mesh.ARRAY_TEX_UV2] = u2
		a[Mesh.ARRAY_INDEX] = near
		var less := {}
		if some.size() < near.size():
			less[float(copies[0])] = some
		if few.size() < mini(some.size(), near.size()):
			less[float(copies[1])] = few
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], less)
		return m


static func _make(K: Dictionary, rng: RandomNumberGenerator) -> ArrayMesh:
	var b := Leaves.new()
	match str(K.make):
		"shrub": _shrub(b, K, rng)
		"tuft": _tuft(b, K, rng)
		"mat": _mat_of(b, K, rng)
		"agave": _agave(b, K, rng)
	return b.mesh(C().far.copies)


## A bush: a dark middle, leaf pictures standing round it and leaning out, rosettes on its round top.
static func _shrub(b: Leaves, K: Dictionary, rng: RandomNumberGenerator) -> void:
	var r := float(K.wide)
	var h := float(K.high)
	var heart := Vector3(0, h * 0.25, 0)
	var dark := Color(K.middle[0], K.middle[1], K.middle[2])
	for s in 6:                                               # (it goes on into the ground: on a slope its lower side must not stand free)
		var k := b.v.size()
		for p: Vector3 in [Vector3(cos(TAU * s / 6.0) * r * 0.42, -0.25, sin(TAU * s / 6.0) * r * 0.42), Vector3(cos(TAU * (s + 1) / 6.0) * r * 0.42, -0.25, sin(TAU * (s + 1) / 6.0) * r * 0.42), Vector3(0, h * 0.36, 0)]:
			b.vert(p, Vector3(cos(TAU * (s + 0.5) / 6.0), -0.2, sin(TAU * (s + 0.5) / 6.0)), dark, Vector2.ZERO, Vector2(0, 1))
		for l: PackedInt32Array in [b.near, b.some, b.few]:
			l.append_array([k, k + 1, k + 2])
	var big: Array = C().far.bigger
	var side_wide := float(C().shape.side_wide)
	var S: Dictionary = C().shape
	var sides := int(K.sides)
	for i in sides:
		var a := TAU * (i + rng.randf() * 0.7) / sides
		var o := Vector3(cos(a), 0, sin(a))
		var inner := i % 3 == 0
		var spread := rng.randf_range(S.spreading[0], S.spreading[1])
		var lean := deg_to_rad(rng.randf_range(S.inner[0], S.inner[1]) if inner else lerpf(spread, rng.randf_range(S.upright[0], S.upright[1]), float(K.upright)))
		var way := (o * sin(lean) + Vector3.UP * cos(lean)).normalized()
		var sd := Vector3(-o.z, 0, o.x).rotated(way, rng.randf_range(-0.5, 0.5))
		var ln := h * (1.05 if inner else 0.92) * rng.randf_range(0.85, 1.12)
		var foot := o * r * (0.08 if inner else 0.26) + Vector3(0, -0.05, 0)
		var hi := rng.randf_range(0.95, 1.15)
		var flip := rng.randf() < 0.5
		b.card(b.near, foot, way, sd, ln * side_wide, ln, K.side, heart, 0.42, hi, flip)
		if i % 2 == 0:                                        # the simpler copies: every other one, then four or five of them, each wider
			b.card(b.some, foot, way, sd, ln * side_wide * float(big[0]), ln, K.side, heart, 0.42, hi, flip)
		if i % 3 == 1:
			b.card(b.few, foot, way, sd, ln * side_wide * float(big[1]), ln, K.side, heart, 0.42, hi, flip)
	var tops := int(K.tops)
	var lie := float(K.get("top_at", S.top_at))
	for i in tops:
		var phi := asin(clampf(1.0 - float(i) / tops * 0.9, 0.0, 1.0))     # (the first on the very top)
		var a := i * 2.39996 + rng.randf() * 0.4
		var o := Vector3(cos(a) * cos(phi), sin(phi), sin(a) * cos(phi))
		var at := Vector3(o.x * r, o.y * h, o.z * r) * lie * rng.randf_range(0.9, 1.06)
		var out := (o + Vector3(rng.randf_range(-0.25, 0.25), 0.15, rng.randf_range(-0.25, 0.25))).normalized()
		var wide := r * float(K.get("top_wide", S.top_wide)) * rng.randf_range(0.86, 1.14)
		var turn := rng.randf() * TAU
		var light := lerpf(0.72, 1.18, o.y)
		b.flat(b.near, at, out, wide, K.top, turn, heart, light, true)
		if i % 2 == 0:
			b.flat(b.some, at, out, wide * float(big[0]), K.top, turn, heart, light, true)
		if i % 2 == 0:                                        # (as many on the simplest one: from above a far bush is its top; with fewer it had a bite out of it)
			b.flat(b.few, at, out, wide * float(big[1]), K.top, turn, heart, light, true)


## A tuft: pictures standing crosswise.
static func _tuft(b: Leaves, K: Dictionary, rng: RandomNumberGenerator) -> void:
	var hw := float(K.wide)
	var h := float(K.high)
	var n := int(K.cards)
	for i in n:
		var a := PI * (i + rng.randf() * 0.5) / n
		var sd := Vector3(cos(a), 0, sin(a))
		var o := Vector3(-sd.z, 0, sd.x) * (1.0 if i % 2 == 0 else -1.0)
		var k := rng.randf_range(0.82, 1.12)
		var flip := rng.randf() < 0.5
		for l in 3:
			if l == 0 or i % 2 == 0 and (l == 1 or i < 4):
				b.card([b.near, b.some, b.few][l], o * hw * 0.22 + Vector3(0, -0.03, 0), (Vector3.UP + o * 0.16).normalized(), sd, hw * k, h * k, K.cells[i % (K.cells as Array).size()], Vector3(0, -h * 0.4, 0), 0.62, 1.08, flip)


## A plant that lies on the ground: rosettes, one of them a little higher in the middle.
static func _mat_of(b: Leaves, K: Dictionary, rng: RandomNumberGenerator) -> void:
	var r := float(K.wide)
	var n := int(K.cards)
	for i in n:
		var a := TAU * i / n + rng.randf()
		var o := Vector3(cos(a), 0, sin(a)) * r * (0.0 if i == 0 else 0.55)
		var wide := r * rng.randf_range(0.6, 0.85)
		var light := rng.randf_range(0.85, 1.1)
		var at := o + Vector3(0, 0.05 + (0.07 if i == 0 else 0.0), 0)
		b.flat(b.near, at, (Vector3.UP * 2.0 + o).normalized(), wide, K.cells[i % (K.cells as Array).size()], a, Vector3(0, -0.3, 0), light)
		if i < 3:
			b.flat(b.some, at, (Vector3.UP * 2.0 + o).normalized(), wide * (1.15 if n > 3 else 1.0), K.cells[0], a, Vector3(0, -0.3, 0), light)
		if i == 0:
			b.flat(b.few, at, Vector3.UP, r * 1.05, K.cells[0], a, Vector3(0, -0.3, 0), light)


## An agave: thick hollow leaves, pale at the edge, a dark thorn at the end.
static func _agave(b: Leaves, K: Dictionary, rng: RandomNumberGenerator) -> void:
	var n := int(K.leaves)
	for i in n:
		var f := float(i) / n
		var a := i * 2.39996
		var o := Vector3(cos(a), 0, sin(a))
		var sd := Vector3(-o.z, 0, o.x)
		var rise := deg_to_rad(lerpf(K.rise[0], K.rise[1], pow(f, 0.8)))
		var ln := lerpf(K.leaf_long[0], K.leaf_long[1], f) * rng.randf_range(0.9, 1.08)
		var wd := lerpf(K.leaf_wide[0], K.leaf_wide[1], f)
		var col := Color(K.colour[0], K.colour[1], K.colour[2]) * rng.randf_range(0.85, 1.12) * lerpf(0.85, 1.12, f)
		var rows := []
		var p := o * 0.06 + Vector3(0, 0.03 + f * 0.10, 0)
		const SEGS := 5
		for s in SEGS + 1:                                    # along the leaf: its two edges and the hollow between them
			var t := float(s) / SEGS
			var ang := rise + (0.55 - 0.9 * f) * t * t * -0.9 + 0.12 * t
			var way := o * cos(ang) + Vector3.UP * sin(ang)
			var up := way.cross(sd).normalized()
			if up.y < 0.0:
				up = -up
			var w := wd * (0.75 + 0.9 * t) * (1.0 - pow(t, 3.2)) + 0.002
			rows.append([p - sd * w + up * w * 0.55, p, p + sd * w + up * w * 0.55, up, t])
			p += way * ln / SEGS
		for l in 3:                                           # further off fewer pieces along it, then every other leaf
			if l == 2 and i % 2 == 1:
				continue
			var to: PackedInt32Array = [b.near, b.some, b.few][l]
			for step in [[[0, 1], [1, 2], [2, 3], [3, 4], [4, 5]], [[0, 2], [2, 4], [4, 5]], [[0, 3], [3, 5]]][l]:
				var A: Array = rows[step[0]]
				var B: Array = rows[step[1]]
				for h in 2:
					var bend := sd * (0.45 if h == 0 else -0.45)
					var k := b.v.size()
					for q in [[A[h], A[4], A[3], h], [A[h + 1], A[4], A[3], h + 1], [B[h + 1], B[4], B[3], h + 1], [B[h], B[4], B[3], h]]:
						var t: float = q[1]
						var tone := (col * (0.86 if q[3] == 1 else 1.22) * lerpf(0.55, 1.05, minf(1.0, t * 2.2))).lerp(Color(0.16, 0.10, 0.07), smoothstep(0.93, 1.0, t))
						b.vert(q[0], (q[2] as Vector3) + bend, tone, Vector2.ZERO, Vector2(0, 1))
					to.append_array([k, k + 1, k + 2, k, k + 2, k + 3])
