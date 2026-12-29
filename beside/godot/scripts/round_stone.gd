extends RefCounted
## ST3 (29 Dec 2026): stairs round a stone post, in stone (scripts/stair_round.gd says where every step lies). Drawing only. Every step is one worn block, broad outside and narrow
## at the post, a little hollow where people tread; the post is a pile of round stones. Where one can go underneath them the steps hang from the post
## like a fan; elsewhere a round wall stands under them, down to the ground. Sides: open, a low wall or an iron rail that goes round with them.

const Round := preload("res://scripts/stair_round.gd")
const Shape := preload("res://scripts/stair_shape.gd")
const StepLaying := preload("res://scripts/step_laying.gd")

static func _v(p: Vector2, y: float) -> Vector3:
	return Vector3(p.x, y, p.y)


static func draw(root: Node3D, F: Dictionary, land: Callable, tint: Color, tread_mat: Material, works: StepLaying = null) -> void:
	StoneWall.ready()
	LaneStone.ready()
	var R: Dictionary = F.round
	var PS: Dictionary = StoneWall.cfg.steps
	var sw := StoneWall.new(hash([(F.top as Vector2).snapped(Vector2(0.01, 0.01)), "own steps"]))
	sw.lay = works
	var mb := MeshBuilder.new()
	var back := tint * Color(0.62, 0.58, 0.53) if works == null else works.core()
	var n := int(R.n)
	var da := float(R.da)
	var r0 := float(R.r0)
	var r1 := float(R.r1)
	var y0 := float(R.y) + 0.05
	var rise := float(R.rise)
	_treads(root, R, tint, works)
	_landing(sw, mb, F, land, tint, back, tread_mat, works, PS)
	# the round wall under them, and the straight one where the open part ends
	var hang := int(R.hang)
	if hang < n:
		var line := PackedVector2Array()
		var bot := PackedFloat32Array()
		var top := PackedFloat32Array()
		var ends := n * da
		var m := maxi(2, (n - hang) * 2)
		for i in m + 1:
			var a := lerpf(hang * da, ends, float(i) / m)
			line.append(Round.at(R, a, r1 - 0.05))
			top.append(maxf(y0 - (a / da + 0.5) * rise - 0.14, y0 - n * rise - 0.14))
			bot.append(minf(land.call(line[-1]) - 0.4, top[-1] - 0.2))
		sw.what = QuayLaying.WALL
		sw.wall(line, bot, top, _face(line[0], line[1], Round.dir(R, hang * da)), tint, false, 0.0, Callable(), 0.0)
		for i in m:
			_sheet(mb, works, line[i], line[i + 1], bot[i], bot[i + 1], top[i] - 0.02, top[i + 1] - 0.02, back, QuayLaying.WALL)
		if hang > 0 or R.air:
			_radial(sw, mb, R, hang * da, y0 - (hang + 1) * rise - 0.12, -Round.on(R, hang * da), land, tint, back, works)
	_post(root, R, land, tint, works, float(Round.C().cap[0 if str(F.shape.sides) == "open" else 1]))
	_sides(root, sw, mb, F, land, tint, back, works)
	var core := StandardMaterial3D.new()
	core.vertex_color_use_as_albedo = true
	core.roughness = 1.0
	core.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mi := MeshInstance3D.new()
	mi.name = "Treads"
	mi.mesh = mb.commit({"tread": tread_mat, "core": core} if works == null else {"tread": works.material(tread_mat), "core": works.material(core)})
	root.add_child(mi)
	sw.commit(root)


static func _face(a: Vector2, b: Vector2, o: Vector2) -> float:
	var along := b - a
	return -signf(Vector2(-along.y, along.x).dot(o))


## The steps: a block each, from the post to the outer edge, its back a hand's breadth under the step above. Three blocks a little unlike each other, over and over.
static func _treads(root: Node3D, R: Dictionary, tint: Color, works: StepLaying) -> void:
	var n := int(R.n)
	var da := float(R.da)
	var hand := 1.0 if _v(Round.dir(R, 0.0), 0.0).cross(Vector3.UP).dot(_v(Round.on(R, 0.0), 0.0)) > 0.0 else -1.0
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([(R.c as Vector2).snapped(Vector2(0.01, 0.01)), "treads"])
	for kind in 3:
		var ks := range(1, n + 1).filter(func(k): return (k + n) % 3 == kind)
		if ks.is_empty():
			continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.use_custom_data = true
		mm.mesh = _wedge(R, hand, kind)
		mm.instance_count = ks.size()
		for i in ks.size():
			var k: int = ks[i]
			var a := k * da
			var y := float(R.y) + 0.05 - k * float(R.rise)
			var b := Basis(_v(Round.dir(R, a), 0.0), Vector3.UP, _v(Round.on(R, a) * hand, 0.0)) * Basis(Vector3(0, 0, 1), deg_to_rad(rng.randf_range(-0.4, 0.4)))
			mm.set_instance_transform(i, Transform3D(b, _v(R.c, y + rng.randf_range(-0.006, 0.006))))
			var v := rng.randf_range(0.94, 1.1)
			var w := rng.randf_range(-0.03, 0.03)
			mm.set_instance_color(i, Color(tint.r * v * (1.0 + w), tint.g * v, tint.b * v * (1.0 - w)).srgb_to_linear())
			mm.set_instance_custom_data(i, Color(rng.randf(), rng.randf(), rng.randf(), 1.0 if works == null else works.key(_v(Round.at(R, a - da * 0.5, R.rw), y), QuayLaying.PAVING)))
		var mi := MultiMeshInstance3D.new()
		mi.name = "Steps%d" % kind
		mi.multimesh = mm
		mi.material_override = StoneWall.material() if works == null else works.material(StoneWall.material())
		root.add_child(mi)


## One such block, about the middle of the post: x = outward along its front edge, z = down the stairs (times hand), y = 0 at its top.
static func _wedge(R: Dictionary, hand: float, kind: int) -> ArrayMesh:
	const RADS := 5
	const ANGS := 3
	const SOFT := 0.018
	var r0 := float(R.r0) * 0.8
	var r1 := float(R.r1) + 0.03
	var high := Round.thick(float(R.rise))
	var from := -float(R.da) - 0.11 / float(R.rw)
	var hollow := float(Round.C().swell)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(["wedge", kind])
	var off := []
	for i in 40:
		off.append(rng.randf_range(-1.0, 1.0) * 0.009)
	var spot := func(u: float, v: float, inset: float) -> Vector3:           # u = 0 to 1 outward, v = 0 to 1 towards the front edge
		var r := lerpf(r0, r1 - inset, u)
		var n_ := int(u * RADS + 0.5) + int(v * ANGS + 0.5) * (RADS + 1)
		var a := lerpf(from, 0.02 / maxf(r, 0.2) - inset / maxf(r, 0.2), v) + float(off[n_]) / maxf(r, 0.25)
		r += float(off[n_ + 8]) if u > 0.9 else 0.0
		var dip := hollow * exp(-pow((r - float(R.rw)) / (0.32 * (float(R.r1) - float(R.r0))), 2.0)) * (0.35 + 0.65 * v)
		return Vector3(cos(a) * r, -dip, sin(a) * r * hand)
	var vs := PackedVector3Array()
	var ns := PackedVector3Array()
	var cs := PackedColorArray()
	var ix := PackedInt32Array()
	var face := func(q: Array, nn: Array, sh: Array) -> void:                 # four corners in a ring
		var o := vs.size()
		for i in 4:
			vs.append(q[i])
			ns.append((nn[i] as Vector3).normalized())
			cs.append(Color(sh[i], sh[i], sh[i]))
		var turned: bool = ((q[1] as Vector3) - q[0]).cross((q[2] as Vector3) - q[0]).dot((nn[0] as Vector3) + nn[1] + nn[2]) > 0.0
		ix.append_array([o, o + 2, o + 1, o, o + 3, o + 2] if turned else [o, o + 1, o + 2, o, o + 2, o + 3])
	for i in RADS:
		for j in ANGS:
			var q := [Vector2i(i, j), Vector2i(i + 1, j), Vector2i(i + 1, j + 1), Vector2i(i, j + 1)].map(func(g): return spot.call(float(g.x) / RADS, float(g.y) / ANGS, SOFT))
			face.call(q, [Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP], [1.0, 1.0, 1.0, 1.0])
			face.call(q.map(func(p: Vector3): return Vector3(p.x, -high, p.z)), [Vector3.DOWN, Vector3.DOWN, Vector3.DOWN, Vector3.DOWN], [0.85, 0.85, 0.85, 0.85])
	var ring := []                                                            # the edge, once round: [u, v]
	for i in RADS + 1:
		ring.append(Vector2(float(i) / RADS, 1.0))
	for j in ANGS:
		ring.append(Vector2(1.0, 1.0 - float(j + 1) / ANGS))
	for i in RADS:
		ring.append(Vector2(1.0 - float(i + 1) / RADS, 0.0))
	for i in ring.size() - 1:
		var A: Array = [spot.call(ring[i].x, ring[i].y, SOFT), spot.call(ring[i + 1].x, ring[i + 1].y, SOFT)]
		var B: Array = [spot.call(ring[i].x, ring[i].y, 0.0), spot.call(ring[i + 1].x, ring[i + 1].y, 0.0)]
		var o: Vector3 = ((B[1] as Vector3) - B[0]).cross(Vector3.UP)
		o.y = 0.0
		var mid: Vector3 = ((B[0] as Vector3) + B[1]) * 0.5
		var heart: Vector3 = spot.call(0.55, 0.5, 0.0)
		o = (o if o.dot(Vector3(mid.x - heart.x, 0, mid.z - heart.z)) > 0.0 else -o).normalized()
		var dn := func(p: Vector3, y: float) -> Vector3: return Vector3(p.x, p.y - y, p.z)
		face.call([A[0], A[1], dn.call(B[1], SOFT), dn.call(B[0], SOFT)], [Vector3.UP + o * 0.3, Vector3.UP + o * 0.3, o + Vector3.UP * 0.4, o + Vector3.UP * 0.4], [0.95, 0.95, 0.88, 0.88])
		face.call([dn.call(B[0], SOFT), dn.call(B[1], SOFT), Vector3(B[1].x, -high, B[1].z), Vector3(B[0].x, -high, B[0].z)], [o, o, o, o], [0.92, 0.92, 0.72, 0.72])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = vs
	arr[Mesh.ARRAY_NORMAL] = ns
	arr[Mesh.ARRAY_COLOR] = cs
	arr[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m


## What is solid behind the stones of a wall.
static func _sheet(mb: MeshBuilder, works: StepLaying, a: Vector2, b: Vector2, a0: float, b0: float, a1: float, b1: float, col: Color, what: int) -> void:
	if works != null:
		mb.num = works.key(_v(a.lerp(b, 0.5), maxf(a1, b1)), what)      # (its middle: a corner of the landing counts as beside it, and its back stood in the air before a stone was laid)
	var o := (b - a).orthogonal().normalized()
	mb.quad("core", _v(a, a0), _v(b, b0), _v(b, b1), _v(a, a1), _v(o, 0.0), col)


## A straight wall from the post to the outer edge, facing `o`.
static func _radial(sw: StoneWall, mb: MeshBuilder, R: Dictionary, a: float, y: float, o: Vector2, land: Callable, tint: Color, back: Color, works: StepLaying) -> void:
	var p := Round.at(R, a, float(R.r0) * 0.6)
	var q := Round.at(R, a, float(R.r1) - 0.04)
	var low: float = minf(minf(land.call(p), land.call(q)) - 0.3, y - 0.2)
	sw.what = QuayLaying.WALL
	sw.wall(PackedVector2Array([p, p.lerp(q, 0.5), q]), PackedFloat32Array([low, low, low]), PackedFloat32Array([y, y, y]), _face(p, q, o), tint, false, 0.0, Callable(), 0.0)
	_sheet(mb, works, p, q, low, low, y, y, back, QuayLaying.WALL)


## The level landing at the edge: paving, a row of blocks round it, and under it a wall, or nothing.
static func _landing(sw: StoneWall, mb: MeshBuilder, F: Dictionary, land: Callable, tint: Color, back: Color, tread_mat: Material, works: StepLaying, PS: Dictionary) -> void:
	var R: Dictionary = F.round
	var out := -(R.u as Vector2)
	var al: Vector2 = R.al
	var h := float(R.land[1])
	var deep := float(R.land[2])
	var y := float(R.y) + 0.05
	var top: Vector2 = R.land[0]
	var a := top - al * h
	var b := top + al * h
	if works != null:
		mb.num = works.key(_v(top + out * deep * 0.5, y), QuayLaying.PAVING)
	mb.quad("tread", _v(a - out * 0.45, y - 0.004), _v(b - out * 0.45, y - 0.004), _v(b + out * deep, y - 0.004), _v(a + out * deep, y - 0.004), Vector3.UP, Color(0.9, 0.88, 0.85))
	sw.what = QuayLaying.PAVING
	var hgt := 0.32
	var c := a + out * deep
	var d := b + out * deep - al * float(R.r0) * 0.5
	sw.row(c, d, y + 0.012, out, tint, 0.34, hgt, PS.block_length, [0.01, 0.006], 901, 0.03)
	sw.row(a + out * 0.05, c - out * 0.3, y + 0.012, -al, tint, 0.34, hgt, PS.block_length, [0.01, 0.006], 902, 0.03)
	sw.row(b + out * 0.05, b + out * (deep - 0.1), y + 0.012, al, tint, 0.3, hgt, PS.block_length, [0.01, 0.006], 903, 0.0)      # (its edge above the first step)
	if R.air:
		if works != null:
			mb.num = works.key(_v(top + out * deep * 0.5, y), QuayLaying.PAVING)
		mb.quad("core", _v(a, y - 0.3), _v(b, y - 0.3), _v(b + out * deep, y - 0.3), _v(c, y - 0.3), Vector3.DOWN, tint * 0.8)
		return
	sw.what = QuayLaying.WALL
	for W: Array in [[a, c, -al], [c, d + al * float(R.r0) * 0.5, out]]:
		var p: Vector2 = (W[0] as Vector2) - (W[2] as Vector2) * 0.02
		var q: Vector2 = (W[1] as Vector2) - (W[2] as Vector2) * 0.02
		var line := PackedVector2Array([p, p.lerp(q, 0.5), q])
		var bot := PackedFloat32Array()
		for w in line:
			bot.append(minf(land.call(w) - 0.4, y - 0.6))
		var up := y - 0.28
		sw.wall(line, bot, PackedFloat32Array([up, up, up]), _face(p, q, W[2]), tint, false, 0.0, Callable(), 0.0)
		_sheet(mb, works, p, q, bot[0], bot[2], up, up, back, QuayLaying.WALL)


## The post: a drum for every step, from the ground up to a little over the landing, or to where a hand lies where there is a wall or a rail, and a round cap on it.
static func _post(root: Node3D, R: Dictionary, land: Callable, tint: Color, works: StepLaying, over: float) -> void:
	var y1 := float(R.y) + 0.05 + over
	var y0: float = land.call(R.c) - 0.3
	var n := maxi(2, roundi((y1 - y0) / 0.3))
	var high := (y1 - y0) / n
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = drum()
	mm.instance_count = n + 1
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([(R.c as Vector2).snapped(Vector2(0.01, 0.01)), "post"])
	for i in n + 1:
		var cap := i == n
		var r := float(R.r0) * 2.0 * (rng.randf_range(0.98, 1.05) if not cap else 1.32)
		var at := _v(R.c, y0 + (i + 0.5) * high) if not cap else _v(R.c, y1 + 0.05)
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis.from_scale(Vector3(r, high - 0.008 if not cap else 0.14, r)), at))
		var v := rng.randf_range(0.93, 1.06)
		mm.set_instance_color(i, Color(tint.r * v, tint.g * v, tint.b * v).srgb_to_linear())
		mm.set_instance_custom_data(i, Color(rng.randf(), rng.randf(), rng.randf(), 1.0 if works == null else works.key(at, QuayLaying.CAP)))
	var mi := MultiMeshInstance3D.new()
	mi.name = "Post"
	mi.multimesh = mm
	mi.material_override = StoneWall.material() if works == null else works.material(StoneWall.material())
	mi.visibility_range_end = float(StoneWall.w().range_m)
	root.add_child(mi)


static var _drum: ArrayMesh = null

## A round stone, one metre across and one high, its edges worn.
static func drum() -> ArrayMesh:
	if _drum != null:
		return _drum
	const ROUND := 14
	var rows := [[0.0, -0.5, Vector2(0, -1)], [0.45, -0.5, Vector2(0.3, -1)], [0.49, -0.44, Vector2(1, -0.4)], [0.5, 0.0, Vector2(1, 0)], [0.49, 0.44, Vector2(1, 0.4)], [0.45, 0.5, Vector2(0.3, 1)], [0.0, 0.5, Vector2(0, 1)]]
	var v := PackedVector3Array()
	var nr := PackedVector3Array()
	var co := PackedColorArray()
	var ix := PackedInt32Array()
	for q: Array in rows:
		for i in ROUND + 1:
			var d := Vector2.from_angle(TAU * i / ROUND)
			v.append(Vector3(d.x * q[0], q[1], d.y * q[0]))
			nr.append(Vector3(d.x * q[2].x, q[2].y, d.y * q[2].x).normalized())
			var sh := 0.72 if absf(q[1]) > 0.4 and q[0] > 0.4 else 1.0
			co.append(Color(sh, sh, sh))
	for j in rows.size() - 1:
		for i in ROUND:
			var a := j * (ROUND + 1) + i
			var b := a + ROUND + 1
			ix.append_array([a, a + 1, b, a + 1, b + 1, b])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = nr
	arr[Mesh.ARRAY_COLOR] = co
	arr[Mesh.ARRAY_INDEX] = ix
	_drum = ArrayMesh.new()
	_drum.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return _drum


## Where a wall or a rail goes: round the landing, and round the steps from where the raised ground is no longer beside them. [[spot, height of the floor there, the way out], ...] twice.
static func edges(F: Dictionary, by := 2) -> Array:
	var R: Dictionary = F.round
	var out := -(R.u as Vector2)
	var al: Vector2 = R.al
	var y := float(R.y)
	var top: Vector2 = R.land[0]
	var a := top - al * float(R.land[1])
	var c := a + out * float(R.land[2])
	var one := [[a, y, -al], [c, y, (out - al).normalized()], [c + al * (float(R.land[1]) * 2.0 - float(R.r0)), y, out]]
	var from := 0.0
	var r := float(R.r1)
	while r - r * cos(from) < 0.4 and from < 1.5:
		from += 0.05
	var to := (int(R.n) - 0.5) * float(R.da)
	var m := maxi(2, ceili((to - from) / float(R.da)) * by)
	var two := []
	for i in m + 1:
		var b := lerpf(from, to, float(i) / m)
		two.append([Round.at(R, b, r), y - (b / float(R.da) + 0.5) * float(R.rise), Round.dir(R, b)])
	return [one, two]


static func _sides(root: Node3D, sw: StoneWall, mb: MeshBuilder, F: Dictionary, land: Callable, tint: Color, back: Color, works: StepLaying) -> void:
	var kind := str(F.shape.sides)
	if kind == "open":
		return
	var W: Dictionary = Shape.cfg().wall
	var E := edges(F)
	if kind == "rail":
		for L: Array in E:
			ShapedRail.round_rail(root, L, works)
		return
	var thick := float(W.thick)
	var high := float(W.high)
	for j in 2:
		var L: Array = E[j]
		var outer := PackedVector2Array()
		var inner := PackedVector2Array()
		var bot := PackedFloat32Array()
		var top := PackedFloat32Array()
		var fl := PackedFloat32Array()
		for e: Array in L:
			outer.append((e[0] as Vector2) + (e[2] as Vector2) * 0.03)
			inner.append((e[0] as Vector2) - (e[2] as Vector2) * (thick - 0.03) * (1.41 if j == 0 and e == L[1] else 1.0))
			fl.append(float(e[1]) - 0.2)
			bot.append(float(e[1]) - 0.22)
			top.append(float(e[1]) + 0.05 + high)
		sw.what = QuayLaying.CAP
		var o: Vector2 = L[0][2] if j == 1 else -(F.round.al as Vector2)
		var face := _face(outer[0], outer[1], o)
		sw.wall(outer, bot, top, face, tint, true, thick + 0.12, Callable(), 0.0)
		sw.wall(inner, fl, top, -face, tint, false, 0.0, Callable(), 0.0)
		for i in outer.size() - 1:
			_sheet(mb, works, outer[i], outer[i + 1], bot[i], bot[i + 1], top[i] - 0.13, top[i + 1] - 0.13, back, QuayLaying.CAP)
			_sheet(mb, works, inner[i].lerp(outer[i], 0.12), inner[i + 1].lerp(outer[i + 1], 0.12), fl[i], fl[i + 1], top[i] - 0.13, top[i + 1] - 0.13, back, QuayLaying.CAP)
		if j == 1:                                                     # it ends in a block at the foot
			var e: Array = L[-1]
			var way := Round.on(F.round, (int(F.round.n) - 0.5) * float(F.round.da))
			ShapedRail._post(sw, (e[0] as Vector2) - (e[2] as Vector2) * (thick * 0.5 - 0.03), way, land.call(e[0]), float(e[1]) + 0.05 + high + float(W.posts), tint)


const ShapedRail := preload("res://scripts/shaped_stone.gd")


## The green plan of it: every step, the post, the landing, the sides.
static func ghost(mb: MeshBuilder, F: Dictionary, c: Color, dark: Color, rim: Color, up: float, f: PlotField) -> void:
	var R: Dictionary = F.round
	var y := float(R.y)
	var da := float(R.da)
	for k in range(1, int(R.n) + 1):
		var h := y - k * float(R.rise) + up
		var a := (k - 1) * da
		var b := k * da
		mb.quad("preview", _v(Round.at(R, a, R.r0), h), _v(Round.at(R, a, R.r1), h), _v(Round.at(R, b, R.r1), h), _v(Round.at(R, b, R.r0), h), Vector3.UP, c)
		mb.quad("preview", _v(Round.at(R, a, R.r0), h + float(R.rise)), _v(Round.at(R, a, R.r1), h + float(R.rise)), _v(Round.at(R, a, R.r1), h), _v(Round.at(R, a, R.r0), h), _v(Round.on(R, a), 0.0), dark)
		if k > int(R.hang):
			var p := Round.at(R, a, R.r1)
			var q := Round.at(R, b, R.r1)
			mb.quad("preview", _v(p, h), _v(q, h), _v(q, minf(h, PlotField.height_raw(q.x, q.y))), _v(p, minf(h, PlotField.height_raw(p.x, p.y))), _v(Round.dir(R, a), 0.0), dark)
	var top: Vector2 = R.land[0]
	var side := (R.al as Vector2) * float(R.land[1])
	var o := -(R.u as Vector2) * float(R.land[2])
	mb.quad("preview", _v(top - side, y + up), _v(top + side, y + up), _v(top + side + o, y + up), _v(top - side + o, y + up), Vector3.UP, c)
	var low := PlotField.height_raw((R.c as Vector2).x, (R.c as Vector2).y)
	var over := float(Round.C().cap[0 if str(F.shape.sides) == "open" else 1])
	for i in 8:
		var p := Round.at(R, TAU * i / 8, R.r0)
		var q := Round.at(R, TAU * (i + 1) / 8, R.r0)
		mb.quad("preview", _v(p, low), _v(q, low), _v(q, y + over), _v(p, y + over), _v(Round.dir(R, TAU * i / 8), 0.0), dark)
	var high := {"open": 0.0, "wall": float(Shape.cfg().wall.high), "rail": 0.88}[str(F.shape.sides)] as float
	for L: Array in edges(F, 1):
		var line := []
		var ys := []
		for i in L.size():
			line.append(L[i][0])
			ys.append(float(L[i][1]) + high)
			if i > 0 and str(F.shape.sides) == "wall":
				mb.quad("preview", _v(line[i - 1], ys[i - 1] - high), _v(line[i], ys[i] - high), _v(line[i], ys[i]), _v(line[i - 1], ys[i - 1]), _v(L[i][2], 0.0), dark)
			if str(F.shape.sides) == "rail":
				var d := (L[i][2] as Vector2).orthogonal() * 0.03
				mb.quad("preview", _v(line[i] - d, ys[i] - high), _v(line[i] + d, ys[i] - high), _v(line[i] + d, ys[i]), _v(line[i] - d, ys[i]), _v(L[i][2], 0.0), rim)
		f.ramps()._line_marks(mb, line, ys, rim)


## ST1: in what order its stones are laid: from the foot round and up, the wall under a step first, then the step; the post grows with them.
class Laying extends "res://scripts/step_laying.gd":
	const Around := preload("res://scripts/stair_round.gd")
	var _R: Dictionary

	func _init(F: Dictionary, line: PackedVector2Array, ground: Callable, B: Dictionary) -> void:
		_R = F.round
		super(line, float(F.low), float(F.y) + 0.05, float(F.half), 0.3, ground, B)

	## How far up it is, from 0 at the foot to 1 at the head; and the height of the floor there.
	func _far(at: Vector3) -> Array:
		var p := Vector2(at.x, at.z)
		var n := int(_R.n)
		var d := p - (_R.c as Vector2)
		if d.length() < float(_R.r0) * 1.2:
			var u := clampf((at.y - low) / maxf(0.1, y - low), 0.0, 1.0)
			return [u * 0.95, at.y]
		var e := p - (_R.land[0] as Vector2)
		var o_ := -e.dot(_R.u)
		if o_ > -0.6 and o_ < float(_R.land[2]) + 0.2 and absf(e.dot(_R.al)) < float(_R.land[1]) + 0.2 and (at.y > y - 0.5 or d.length() > float(_R.r1) + 0.12):      # (the walls beside the landing too)
			return [0.97, y]
		var a := fposmod(atan2(d.dot(_R.al), d.dot(_R.u)), TAU)
		var best := [0.97, y]
		var off := INF
		while a < (n + 1) * float(_R.da):
			var k := clampf(a / float(_R.da), 0.0, n)
			var h := y - ceilf(k) * float(_R.rise)
			var o := h - at.y if h > at.y - 1.0 else (at.y - h) * 4.0      # (the lowest step over it: what stands on the ground carries that one)
			if o < off:
				off = o
				best = [0.95 * (1.0 - k / n), h]
			a += TAU
		return best

	func turn(at: Vector3, what: int, _up := 1.0) -> float:
		var F := _far(at)
		var u := float(F[0])
		var on := float(_B.run) * u + 0.01 * fposmod(sin(at.x * 12.9898 + at.z * 78.233) * 43758.5453, 1.0)
		match what:
			WALL, BACK: return on + float(_B.wall) * (1.0 - clampf((float(F[1]) - at.y) / float(_B.lead), 0.0, 1.0))
			PAVING: return on + float(_B.paving)
			CAP: return on + float(_B.cap)
		return on + float(_B.wall)
