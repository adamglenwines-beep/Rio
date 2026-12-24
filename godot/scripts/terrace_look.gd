class_name TerraceLook
extends RefCounted
## C1 (stone and quay run): what the farm terraces are drawn with: walls (D2: of single stones, pale and heavy), the shade at a wall's
## foot, vines on stakes.
## Drawing only; made here by code from data/cliff_look.json. scripts/terrace_walls.gd lays them out.

const SHAPES := 2                      # how many different stretches of wall and vines: each is a drawing call in every square of ground

static var cfg := {}
static var _walls: Array[ArrayMesh] = []
static var _wall_mat: ShaderMaterial
static var _steps_mat: ShaderMaterial
static var _vines: Array[ArrayMesh] = []
static var _shade: ArrayMesh
static var _leaf_mat: ShaderMaterial
static var _shade_mat: ShaderMaterial


static func ready() -> void:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/cliff_look.json"))


static func on() -> bool:
	ready()
	return StoneRun.on("cliffs") and PlotField.land == "island"


## What the worn steps' colour is multiplied by on an island: it leans a little to the island's own stone.
static func wall_colour(isle: String) -> Color:
	ready()
	return Origins.tint(Origins.of_island(isle), float(cfg.wall.own_stone)) if isle != "" else Color.WHITE


## D2: the colour of an island's terrace walls: pale and warm, leaning to its own stone more in hue than in lightness.
static func wall_stone(isle: String) -> Color:
	ready()
	var W: Dictionary = cfg.wall
	var c := Color(W.colour[0], W.colour[1], W.colour[2])
	if isle == "":
		return c
	var own := Origins.tint(Origins.of_island(isle), 1.0)
	var l := own.get_luminance()
	var hue := Color.WHITE.lerp(Color(own.r / l, own.g / l, own.b / l), float(W.own_stone))
	var light := lerpf(1.0, l, float(W.own_light))
	return Color(c.r * hue.r * light, c.g * hue.g * light, c.b * hue.b * light)


static func _mesh(v: PackedVector3Array, n: PackedVector3Array, c: PackedColorArray, u: PackedVector2Array, u2: PackedVector2Array) -> ArrayMesh:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_COLOR] = c
	a[Mesh.ARRAY_TEX_UV] = u
	a[Mesh.ARRAY_TEX_UV2] = u2
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m


## D2: two metres of wall, made of single stones: the face in rows from the top down, a heavy top row, and a row of big stones at
## the foot. shaders/terrace_wall.gdshader says what each number means and puts the stones in their place: they keep their size on
## every wall, and the rows that a low wall has no room for go into the ground. The rows' lines are the same in every shape and meet
## themselves after two metres, and every other row starts further along, so that two stretches side by side lock together.
static func walls() -> Array[ArrayMesh]:
	ready()
	if _walls.is_empty():
		var W: Dictionary = cfg.wall
		var T: Dictionary = cfg.top
		var F: Dictionary = cfg.wall.foot
		var rows := RandomNumberGenerator.new()
		rows.seed = 402
		var ys := [-0.02]                                      # each row's upper line: its height, how it waves, and how the joint at its ends slants
		var waves := [[0.0, 0.0, 0.0]]
		while ys[-1] > -float(W.deepest):
			ys.append(ys[-1] - rows.randf_range(W.row[0], W.row[1]))
			waves.append([rows.randf() * TAU, rows.randf() * TAU, rows.randf_range(-1.0, 1.0)])
		var line := func(r: int, x: float) -> float:           # the height of row r's upper line at x
			return ys[r] + (0.0 if r == 0 else float(W.wave) * (sin(PI * x + waves[r][0]) + 0.6 * sin(3.0 * PI * x + waves[r][1])))
		for i in SHAPES:
			var rng := RandomNumberGenerator.new()
			rng.seed = 611 + i
			var m := _empty()
			# the dark between the stones: a plain sheet behind them, in four parts so that it follows a bend
			for q in 4:
				var x := -1.0 + q * 0.5
				_face(m, [Vector3(x, -float(W.deepest) - 0.1, 0), Vector3(x + 0.5, -float(W.deepest) - 0.1, 0), Vector3(x + 0.5, 0.05, 0), Vector3(x, 0.05, 0)], Vector3.BACK, [Vector3.BACK], [float(W.joint_dark)], 0.0, 0.0, true)
			for x in [-1.0, 1.0]:                              # the ends, seen only where a wall stops
				_face(m, [Vector3(x, -float(W.deepest), -0.3), Vector3(x, -float(W.deepest), 0.0), Vector3(x, 0.05, 0.0), Vector3(x, 0.05, -0.3)], Vector3(x, 0, 0), [Vector3(x, 0, 0)], [0.6], 0.0, 0.5)
			var held := []                                     # where stones of the row above reach down into this one: [from, to]
			for r in ys.size() - 1:
				var from := -1.0 + (0.0 if r % 2 == 0 else float(W.shift))
				var kind := 0.0 if r % 2 == 0 else 0.1          # (0.1 = a row that starts further along)
				var ends := [float(waves[r][2]) * float(W.slant), float(waves[r][2]) * float(W.slant)]      # the same at both ends of the stretch
				var gaps := []                                 # the room that is left, as [from, to, the slant at each end]
				var x := from
				var sl: float = ends[0]
				for h in held:
					gaps.append([x, h[0], sl, 0.0])
					x = h[1]
					sl = 0.0
				gaps.append([x, from + 2.0, sl, ends[1]])
				held = []
				for gp in gaps:
					var before: float = gp[2]
					var sts := _row(rng, gp[0], gp[1], W.length)
					for si in sts.size():
						var x0: float = sts[si][0]
						var x1: float = sts[si][1]
						var after: float = gp[3] if si == sts.size() - 1 else rng.randf_range(-1.0, 1.0) * float(W.slant)
						var low := r + 1
						if r < ys.size() - 2 and x0 > -0.7 and x1 < 0.7 and x1 - x0 > (ys[r] - ys[r + 2]) * 0.8 and rng.randf() < float(W.tall_share) and (held.is_empty() or x0 - before > held[-1][1] + 0.05):
							low = r + 2                        # a tall one, two rows high
							held.append([x0 - before, x1 - after])
						var p := [Vector2(x0 - before, line.call(low, x0 - before)), Vector2(x1 - after, line.call(low, x1 - after)), Vector2(x1 + after, line.call(r, x1 + after)), Vector2(x0 + before, line.call(r, x0 + before))]
						if low == r + 1 and x1 - x0 < float(W.split_under) and rng.randf() < float(W.split_share):       # two thin ones, one on the other
							var ca := rng.randf_range(0.38, 0.62)
							var cb := clampf(ca + rng.randf_range(-0.12, 0.12), 0.3, 0.7)
							var l: Vector2 = (p[0] as Vector2).lerp(p[3], ca)
							var g: Vector2 = (p[1] as Vector2).lerp(p[2], cb)
							_stone(m, rng, [p[0], p[1], g, l], rng.randf_range(W.proud[0], W.proud[1]), kind)
							_stone(m, rng, [l, g, p[2], p[3]], rng.randf_range(W.proud[0], W.proud[1]), kind)
						else:
							_stone(m, rng, p, rng.randf_range(W.proud[0], W.proud[1]), kind)
						before = after
			var at := -1.0 + float(W.shift) * 0.5
			for st in _row(rng, at, at + 2.0, F.length):
				var h := rng.randf_range(F.height[0], F.height[1])
				_stone(m, rng, [Vector2(st[0], -0.12), Vector2(st[1], -0.12), Vector2(st[1], h + rng.randf_range(-0.05, 0.05)), Vector2(st[0], h + rng.randf_range(-0.05, 0.05))], rng.randf_range(F.proud[0], F.proud[1]), 1.0)
			at = -1.0 + float(W.shift) * 1.5
			for st in _row(rng, at, at + 2.0, T.length):
				_slab(m, rng, st[0], st[1])
			_walls.append(_wall_mesh(m, "TerraceWall%d" % i))
		_walls.append(_end())                                  # the last one: where a wall stops
	return _walls


static func _empty() -> Dictionary:
	return {"v": PackedVector3Array(), "n": PackedVector3Array(), "c": PackedColorArray(), "u": PackedVector2Array(), "k": PackedVector2Array(), "i": PackedInt32Array(), "far": PackedInt32Array(), "stones": 0}


static func _wall_mesh(m: Dictionary, name: String) -> ArrayMesh:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = m.v
	a[Mesh.ARRAY_NORMAL] = m.n
	a[Mesh.ARRAY_COLOR] = m.c
	a[Mesh.ARRAY_TEX_UV] = m.u
	a[Mesh.ARRAY_TEX_UV2] = m.k
	a[Mesh.ARRAY_INDEX] = m.i
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {float(cfg.wall.far_detail): m.far})      # from where a stone's sides are no more than a pixel, only the fronts and the top row
	mesh.resource_name = name
	return mesh


## D2, second try: the squared end of a wall: big rough blocks one on the other, by turns one long one and two short ones, from the
## front round to both sides, with a heavy stone on top. x from -1 to 1 is wall.end.length metres long.
static func _end() -> ArrayMesh:
	var E: Dictionary = cfg.wall.end
	var rng := RandomNumberGenerator.new()
	rng.seed = 97
	var m := _empty()
	m.stones = 40
	var half := float(E.length) * 0.5
	var y := 0.0
	var r := 0
	while y > -float(cfg.wall.deepest):
		var h := rng.randf_range(E.row[0], E.row[1])
		var cuts := [-1.0, 1.0] if r % 3 == 0 else [-1.0, rng.randf_range(-0.35, 0.35), 1.0]
		for i in cuts.size() - 1:
			_block(m, rng, cuts[i] * half, cuts[i + 1] * half, y - h, y, rng.randf_range(E.proud[0], E.proud[1]), -float(E.deep), 0.0, half)
		y -= h
		r += 1
	var top := rng.randf_range(E.top[0], E.top[1])
	var out := float(cfg.top.out[1]) + float(cfg.wall.stand_out)
	_block(m, rng, -half * 1.12, half * 1.12, -0.03, top, out, -float(E.deep), 0.5, half)
	return _wall_mesh(m, "TerraceWallEnd")


## One rough block, seen from the front, from above and from both sides. Metres; x is written as a share of `half`.
static func _block(m: Dictionary, rng: RandomNumberGenerator, x0: float, x1: float, y0: float, y1: float, z1: float, z0: float, kind: float, half: float) -> void:
	m.stones += 1
	var number := fposmod(m.stones * 0.6180339, 1.0)
	var g := float(cfg.wall.joint) * 0.5
	var e := 0.03
	var dark := float(cfg.wall.joint_dark)
	var j := func(a: float) -> float: return rng.randf_range(-a, a)
	var at := func(x: float, y: float, z: float) -> Vector3: return Vector3(x / half, y, z)
	var a := []                                                # the front's four corners, set back at the joint; and standing out
	var b := []
	for c in [Vector2(x0, y0), Vector2(x1, y0), Vector2(x1, y1), Vector2(x0, y1)]:
		var sx: float = 1.0 if c.x == x0 else -1.0
		var sy: float = 1.0 if c.y == y0 else -1.0
		a.append(at.call(c.x + sx * g, c.y + sy * g, z1 - e * 1.6))
		b.append(at.call(c.x + sx * (g + e * rng.randf_range(0.6, 1.8)), c.y + sy * (g + e * rng.randf_range(0.5, 1.5)), z1 + j.call(0.02)))
	var front := b.duplicate()
	front.append((b[0] + b[1] + b[2] + b[3]) * 0.25 + Vector3(0, 0, 0.025))
	var tilt := Vector3(j.call(0.12), j.call(0.1), 0.0)
	_face(m, front, Vector3.BACK, [Vector3(-0.25, -0.2, 1) + tilt, Vector3(0.25, -0.2, 1) + tilt, Vector3(0.25, 0.25, 1) + tilt, Vector3(-0.25, 0.25, 1) + tilt, Vector3(0, 0, 1) + tilt], [0.84, 0.84, 0.95, 0.95, 1.0], kind, number, true)
	_face(m, [a[3], a[2], b[2], b[3]], Vector3(0, 1, 0.7), [Vector3(0, 1, 0.6)], [dark, dark, 0.95, 0.95], kind, number)
	_face(m, [a[1], b[1], b[2], a[2]], Vector3(1, 0, 0.7), [Vector3(1, 0, 0.6)], [0.7, 0.85, 0.85, 0.7], kind, number)
	_face(m, [a[0], a[3], b[3], b[0]], Vector3(-1, 0, 0.7), [Vector3(-1, 0, 0.6)], [0.7, 0.7, 0.85, 0.85], kind, number)
	for s in 2:                                                # the sides reach back into the bank
		var c0: Vector3 = a[1] if s == 1 else a[0]
		var c1: Vector3 = a[2] if s == 1 else a[3]
		var w := Vector3(1, 0, 0) if s == 1 else Vector3(-1, 0, 0)
		var q := [c0, Vector3(c0.x, c0.y, z0), Vector3(c1.x, c1.y, z0), c1]
		q.append((q[0] + q[1] + q[2] + q[3]) * 0.25 + w * 0.04 / half)
		_face(m, q, w, [w + Vector3(0, -0.2, 0.2), w + Vector3(0, -0.2, -0.2), w + Vector3(0, 0.25, -0.2), w + Vector3(0, 0.25, 0.2), w], [0.72, 0.72, 0.85, 0.85, 0.95], kind, number, true)
	if kind > 0.25:                                            # the stone on top
		_face(m, [a[3], a[2], Vector3(a[2].x, y1 - 0.03, z0), Vector3(a[3].x, y1 - 0.03, z0)], Vector3.UP, [Vector3(-0.1, 1, 0.1), Vector3(0.1, 1, 0.1), Vector3(0.1, 1, -0.1), Vector3(-0.1, 1, -0.1)], [0.95, 1.0, 0.85, 0.9], kind, number, true)
		_face(m, [Vector3(a[2].x, -0.6, z0), Vector3(a[3].x, -0.6, z0), Vector3(a[3].x, y1 - 0.03, z0), Vector3(a[2].x, y1 - 0.03, z0)], Vector3.FORWARD, [Vector3(0, 0.3, -1)], [0.6, 0.6, 0.75, 0.75], kind, number)


## Where the stones of a row begin and end, from x0 to x1 metres. More short ones than long ones.
static func _row(rng: RandomNumberGenerator, x0: float, x1: float, length: Array) -> Array:
	var out := []
	var x := x0
	while x < x1 - 0.001:
		var l := lerpf(length[0], length[1], pow(rng.randf(), 1.4))
		if x1 - (x + l) < float(length[0]) * 0.8:
			l = x1 - x
		out.append([x, x + l])
		x += l
	return out


## One flat or bent face: four corners (and a middle, if a fifth point is given). `normals`, `shade`: one for all, or one for each point.
## far: the face is drawn from far off too, as one flat piece.
static func _face(m: Dictionary, p: Array, way: Vector3, normals: Array, shade: Array, kind: float, number: float, far := false) -> void:
	var base: int = m.v.size()
	var scale := float(cfg.wall.tex_scale)
	var flat := absf(way.y) > 0.6
	for i in p.size():
		var q: Vector3 = p[i]
		m.v.append(q)
		m.n.append((normals[i % normals.size()] as Vector3).normalized())
		var s: float = shade[i % shade.size()]
		m.c.append(Color(s, s, s, 1.0))
		m.u.append((Vector2(q.x, q.z) if flat else (Vector2(q.z, q.y) if absf(way.x) > 0.6 else Vector2(q.x, q.y))) * scale)
		m.k.append(Vector2(kind, number))
	var tris := [[0, 1, 2], [0, 2, 3]] if p.size() == 4 else [[0, 1, 4], [1, 2, 4], [2, 3, 4], [3, 0, 4]]
	for list in [tris, [[0, 1, 2], [0, 2, 3]] if far else []]:
		for t in list:
			var a: Vector3 = p[t[0]]
			var turned := ((p[t[1]] as Vector3) - a).cross((p[t[2]] as Vector3) - a).dot(way) > 0.0      # Godot's front faces wind clockwise
			var three := [base + t[0], base + (t[2] if turned else t[1]), base + (t[1] if turned else t[2])]
			if is_same(list, tris):
				m.i.append_array(three)
			else:
				m.far.append_array(three)


## One stone of the face or of the foot, between four corners (lower left, lower right, upper right, upper left): a front that bulges
## a little and looks its own way, and sloping sides down into the joint.
static func _stone(m: Dictionary, rng: RandomNumberGenerator, p: Array, proud: float, kind: float) -> void:
	var W: Dictionary = cfg.wall
	m.stones += 1
	var number := fposmod(m.stones * 0.6180339, 1.0)
	var c: Vector2 = (p[0] + p[1] + p[2] + p[3]) * 0.25
	var g := float(W.joint) * 0.5
	var tall := minf((p[3] as Vector2).y - (p[0] as Vector2).y, (p[2] as Vector2).y - (p[1] as Vector2).y)
	var e := minf(float(W.edge), tall * 0.2)
	var side := [Vector2(1, 1), Vector2(-1, 1), Vector2(-1, -1), Vector2(1, -1)]
	var b := []
	var f := []
	var ns := []
	var tilt := Vector3(rng.randf_range(-1.0, 1.0), rng.randf_range(-0.6, 1.0), 0.0) * float(W.tilt)
	for i in 4:
		var q: Vector2 = p[i]
		var s2: Vector2 = side[i]
		b.append(Vector3(q.x + s2.x * g, q.y + s2.y * g, 0.0))
		var cut := e * rng.randf_range(0.6, 2.2)                    # some corners are knocked off more than others
		f.append(Vector3(q.x + s2.x * (g + cut), q.y + s2.y * (g + cut * 0.8), proud * rng.randf_range(0.72, 1.0)))
		ns.append(Vector3(-s2.x * 0.32, -s2.y * 0.32, 1.0) + tilt)
	f.append(Vector3(c.x + rng.randf_range(-0.05, 0.05), c.y + rng.randf_range(-0.03, 0.03), proud + 0.008 + 0.1 * tall * rng.randf_range(0.2, 0.8)))
	ns.append(Vector3(0, 0, 1) + tilt)
	var under := func(y: float) -> float: return 1.0 if kind > 0.5 else lerpf(float(cfg.top.shade), 1.0, smoothstep(0.0, float(cfg.top.shade_down), -y))
	var ed := float(W.edge_dark)
	_face(m, f, Vector3.BACK, ns, [ed * under.call(f[0].y), ed * under.call(f[1].y), ed * under.call(f[2].y), ed * under.call(f[3].y), under.call(f[4].y)], kind, number, true)
	for i in [1, 2, 3]:                                         # (not the underside: the camera is never below a stone)
		var k: int = (i + 1) % 4
		var way: Vector3 = [Vector3.DOWN, Vector3.RIGHT, Vector3.UP, Vector3.LEFT][i]
		var lit: float = [0.62, 0.8, 1.0, 0.8][i]
		var dark := float(W.joint_dark)
		_face(m, [b[i], b[k], f[k], f[i]], way + Vector3(0, 0, 0.7), [way + Vector3(0, 0, 0.6)], [dark, dark, ed * lit * under.call(f[k].y), ed * lit * under.call(f[i].y)], kind, number)


## One stone of the top row: a rough slab that lies across the wall, juts out over the face and reaches back on to the soil.
static func _slab(m: Dictionary, rng: RandomNumberGenerator, x0: float, x1: float) -> void:
	var T: Dictionary = cfg.top
	m.stones += 1
	var number := fposmod(m.stones * 0.6180339, 1.0)
	var g := float(T.gap) * 0.5
	var h := lerpf(T.height[0], T.height[1], rng.randf())
	var out := rng.randf_range(T.out[0], T.out[1]) + float(cfg.wall.stand_out)
	var back := -rng.randf_range(T.deep[0], T.deep[1])
	var j := func(a: float) -> float: return rng.randf_range(-a, a)
	var u := -float(T.under)
	var r := float(T.rough)
	var skew := float(j.call(r))                               # a slab lies a little askew: its front edge runs in at one end
	var b := [Vector3(x0 + g, u, out + skew + j.call(r * 0.4)), Vector3(x1 - g, u, out - skew + j.call(r * 0.4)), Vector3(x1 - g, u, back), Vector3(x0 + g, u, back)]
	var e := float(T.edge)
	var t := []
	for i in 4:
		var q: Vector3 = b[i]
		var sx := 1.0 if i == 0 or i == 3 else -1.0
		var sz := -1.0 if i < 2 else 1.0
		t.append(Vector3(q.x + sx * e * rng.randf_range(0.5, 2.0), h * (1.0 if i < 2 else 0.92) + j.call(r * 0.6), q.z + sz * e * rng.randf_range(0.5, 1.8)))
	var tilt := Vector3(rng.randf_range(-1.0, 1.0), 0.0, rng.randf_range(-0.4, 1.0)) * float(T.tilt)
	var ns := [Vector3(-0.22, 1, 0.22) + tilt, Vector3(0.22, 1, 0.22) + tilt, Vector3(0.22, 1, -0.22) + tilt, Vector3(-0.22, 1, -0.22) + tilt, Vector3.UP + tilt]
	t.append((t[0] + t[1] + t[2] + t[3]) * 0.25 + Vector3(j.call(0.06), 0.012, j.call(0.05)))
	_face(m, t, Vector3.UP, ns, [0.93, 0.93, 0.8, 0.8, 1.0], 0.5, number, true)
	_face(m, [b[0], b[1], t[1], t[0]], Vector3.BACK, [Vector3(0, 0.25, 1)], [0.55, 0.55, 0.88, 0.88], 0.5, number, true)
	_face(m, [b[1], b[2], t[2], t[1]], Vector3.RIGHT, [Vector3(1, 0.7, 0)], [0.4, 0.4, 0.8, 0.8], 0.5, number)
	b[2].y = -0.6                                              # its back goes down into the soil, as the wall may stand over it a little
	b[3].y = -0.6
	_face(m, [b[2], b[3], t[3], t[2]], Vector3.FORWARD, [Vector3(0, 0.4, -1)], [0.6, 0.6, 0.75, 0.75], 0.5, number)
	_face(m, [b[3], b[0], t[0], t[3]], Vector3.LEFT, [Vector3(-1, 0.7, 0)], [0.4, 0.4, 0.8, 0.8], 0.5, number)


## D2: the walls' material: one for every island, as each stretch carries its own colour.
static func wall_material() -> ShaderMaterial:
	ready()
	if _wall_mat == null:
		var W: Dictionary = cfg.wall
		var T: Dictionary = cfg.top
		_wall_mat = ShaderMaterial.new()
		_wall_mat.shader = load("res://shaders/terrace_wall.gdshader")
		_wall_mat.set_shader_parameter("col_tex", load("res://textures/wall_stone_c.jpg"))
		_wall_mat.set_shader_parameter("nrm_tex", load("res://textures/rock_face_03_n.jpg"))
		_wall_mat.set_shader_parameter("noise_tex", load("res://textures/noise.png"))
		for k in ["upright", "stand_out", "detail", "bump", "stone_vary", "warm_vary", "odd_share", "odd_dark", "foot_dark", "foot_up", "bounce", "calm_from", "calm_to", "far_joint", "far_foot_up", "joint_dark", "shift", "patch_vary", "patch_m"]:
			_wall_mat.set_shader_parameter(k, float(W[k]))
		_wall_mat.set_shader_parameter("top_light", float(T.light))
		_wall_mat.set_shader_parameter("ragged", float(T.ragged))
		_wall_mat.set_shader_parameter("dusk", Vector3(W.dusk[0], W.dusk[1], W.dusk[2]))
		for k in ["patch_hue", "growth", "foot_hue"]:
			_wall_mat.set_shader_parameter(k, Vector3(W[k][0], W[k][1], W[k][2]))
		_wall_mat.set_shader_parameter("far_top", float(T.far_light))
	return _wall_mat


## D2, second try: the flights of steps up the walls: the stone blocks of the lanes, but in the same light as the wall they lean on.
static func steps_material() -> ShaderMaterial:
	ready()
	if _steps_mat == null:
		var W: Dictionary = cfg.wall
		_steps_mat = StoneWall.material().duplicate()
		_steps_mat.shader = load("res://shaders/terrace_steps.gdshader")
		_steps_mat.set_shader_parameter("bounce", float(W.bounce))
		_steps_mat.set_shader_parameter("dusk", Vector3(W.dusk[0], W.dusk[1], W.dusk[2]))
	return _steps_mat


## The ground's own flat face (a picture of a stone wall): seen beside houses, where the stretches are hidden, and beyond their range.
static func flat_face(m: ShaderMaterial) -> void:
	ready()
	var W: Dictionary = cfg.wall
	var c := wall_stone("")
	m.set_shader_parameter("tint", Color(c.r / float(W.flat_mean[0]), c.g / float(W.flat_mean[1]), c.b / float(W.flat_mean[2])).linear_to_srgb())
	m.set_shader_parameter("gain", float(W.flat))
	m.set_shader_parameter("fill", float(W.flat_fill))


## The strip of shade on the ground, two metres long; shaders/foot_shade.gdshader lays it along the wall's foot. In four parts along, for bends.
static func shade() -> ArrayMesh:
	ready()
	if _shade == null:
		var S: Dictionary = cfg.shade
		var v := PackedVector3Array()
		var n := PackedVector3Array()
		var c := PackedColorArray()
		var u := PackedVector2Array()
		var u2 := PackedVector2Array()
		for q in 4:
			var x := -1.0 + q * 0.5
			for k in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
				v.append(Vector3(x + k.x * 0.5, 0.0, k.y * float(S.out)))
				n.append(Vector3.UP)
				c.append(Color.WHITE)
				u.append(Vector2(x + k.x * 0.5, k.y))
				u2.append(Vector2.ZERO)
		_shade = _mesh(v, n, c, u, u2)
		_shade.custom_aabb = AABB(Vector3(-1.1, -2.7, -0.5), Vector3(2.2, 2.9, 3.0))      # the shader lowers it to the foot: Godot must not think it out of sight
	return _shade


static func shade_material() -> ShaderMaterial:
	ready()
	if _shade_mat == null:
		_shade_mat = ShaderMaterial.new()
		_shade_mat.shader = load("res://shaders/foot_shade.gdshader")
		var S: Dictionary = cfg.shade
		_shade_mat.set_shader_parameter("colour", Vector3(S.colour[0], S.colour[1], S.colour[2]))
		for k in ["dark", "start", "far_wide", "far_m", "nearer"]:
			_shade_mat.set_shader_parameter(k, float(S[k]))
		for k in ["upright", "stand_out"]:
			_shade_mat.set_shader_parameter(k, float(cfg.wall[k]))
	return _shade_mat


## One vine: a stake, and sprays of leaves round it. Its foot is at 0.
static func vines() -> Array[ArrayMesh]:
	ready()
	if _vines.is_empty():
		var V: Dictionary = cfg.vines
		var rng := RandomNumberGenerator.new()
		rng.seed = 733
		var stake := Color(V.stake[0], V.stake[1], V.stake[2])
		for i in SHAPES:
			var v := PackedVector3Array()
			var n := PackedVector3Array()
			var c := PackedColorArray()
			var u := PackedVector2Array()
			var u2 := PackedVector2Array()
			var h := rng.randf_range(0.95, 1.2)
			var lean := Vector3(rng.randf_range(-0.07, 0.07), 0, rng.randf_range(-0.05, 0.05))
			for side in [Vector3(0.028, 0, 0), Vector3(0, 0, 0.028)]:
				var p := [-side, side, side + lean + Vector3(0, h, 0), -side + lean + Vector3(0, h, 0)]
				for k in [0, 1, 2, 0, 2, 3]:
					v.append(p[k])
					n.append(Vector3(0.3, 0.6, 0.7).normalized())
					c.append(stake)
					u.append(Vector2.ZERO)
					u2.append(Vector2(1, 0))
			var tall := float(V.tall)
			var wide := float(V.wide)
			var mid := Vector3(0, 0.3 + tall * 0.5, 0)
			var many := int(V.cards)
			for k in many:
				var a := TAU * (k + rng.randf_range(-0.25, 0.25)) / many * 2.0
				var up := lerpf(-0.75, 0.95, (k + 0.5) / many)
				var r := sqrt(maxf(0.0, 1.0 - up * up)) * 0.5
				var out := Vector3(cos(a) * r * wide, up * tall * 0.42 + rng.randf_range(-0.07, 0.07), sin(a) * r * wide * 0.55)
				var face := (out.normalized() + Vector3(rng.randf_range(-0.5, 0.5), 0.35, rng.randf_range(-0.5, 0.5))).normalized()
				var x := face.cross(Vector3.UP).normalized().rotated(face, rng.randf() * TAU)
				var y := face.cross(x)
				var s := float(V.card) * rng.randf_range(0.8, 1.15) * 0.5
				var at := mid + out
				var tone := clampf(0.62 + 0.42 * (up * 0.5 + 0.5), 0.0, 1.1) * rng.randf_range(0.88, 1.1)
				var p := [at - x * s - y * s, at + x * s - y * s, at + x * s + y * s, at - x * s + y * s]
				var w := [Vector2(0.015, 0.485), Vector2(0.485, 0.485), Vector2(0.485, 0.015), Vector2(0.015, 0.015)]
				for q in [0, 1, 2, 0, 2, 3]:
					v.append(p[q])
					n.append(((p[q] - mid).normalized() + Vector3(0, 0.45, 0)).normalized())
					c.append(Color(tone, tone, tone))
					u.append(w[q])
					u2.append(Vector2.ZERO)
			_vines.append(_mesh(v, n, c, u, u2))
	return _vines


static func leaf_material() -> ShaderMaterial:
	ready()
	if _leaf_mat == null:
		_leaf_mat = ShaderMaterial.new()
		_leaf_mat.shader = load("res://shaders/vine_leaves.gdshader")
		_leaf_mat.set_shader_parameter("tex", load("res://kit/props/buildings/tex/VineCards.png"))
		var t: Array = cfg.vines.tint
		_leaf_mat.set_shader_parameter("tint", Vector3(t[0], t[1], t[2]))
	return _leaf_mat


## The ground's share (shaders/field.gdshader): dry soil with grass in patches on the level strips.
static func ground_look(m: ShaderMaterial) -> void:
	ready()
	var S: Dictionary = cfg.soil
	Cliffs.look(m)
	m.set_shader_parameter("cliff_on", 1.0 if on() else 0.0)
	m.set_shader_parameter("terr_on", 1.0 if on() else 0.0)
	m.set_shader_parameter("terr_dry", Vector3(S.dry[0], S.dry[1], S.dry[2]))
	m.set_shader_parameter("terr_grass", Vector3(S.grass[0], S.grass[1], S.grass[2]))
	m.set_shader_parameter("terr_share", float(S.grass_share))
