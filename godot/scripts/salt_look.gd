class_name SaltLook
extends RefCounted
## O14 (28 Dec 2026): what a salt work looks like (scripts/salt_pans.gd says where its pools lie; numbers: data/salt_pans.json look). Drawing only.
## Four pieces for one work, each a single mesh: the low stone walls with the hut and the yard, the pools, the salt heaps, the wood. The pools are one flat
## opaque sheet each: no second water with waves. The year is a few numbers for two materials that all works share, so a new week costs nothing.

static var _mats := {}
static var _made := {}                    # what a work is made from -> its four meshes: it is drawn again far oftener than it changes
static var _week := Vector3(-1, 0, 0)


static func L() -> Dictionary:
	SaltPans.ready()
	return SaltPans.cfg.look


## The work under its node (in the sea's metres, so the node is set back).
static func draw(root: Node3D, s: Dictionary) -> void:
	season(maxi(1, Records.today))
	root.position = Vector3(s.at.x, 0.0, s.at.y)
	var key := hash([s.at, s.pools, s.yard])
	if not _made.has(key):
		if _made.size() > 60:
			_made.clear()
		_made[key] = _build(s)
	var M: Array = _made[key]
	for i in 4:
		var mi := MeshInstance3D.new()
		mi.name = ["Walls", "Pools", "Heaps", "Wood"][i]
		mi.mesh = M[i]
		mi.set_surface_override_material(0, _mat(["stone", "pool", "heap", "wood"][i]))
		if i == 1:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mi)


## The pools and heaps as they are in this week of the year.
static func season(day: int) -> void:
	RealCarry.ready()
	var by: Array = L().by_week
	var w: Array = by[(day - 1) % by.size()]
	var now := Vector3(w[0], w[1], w[2])
	if now == _week and not _mats.is_empty():
		return
	_week = now
	_mat("pool").set_shader_parameter("water", now.x)
	_mat("pool").set_shader_parameter("salt", now.y)
	_mat("stone").set_shader_parameter("salt", now.y)
	_mat("heap").set_shader_parameter("grown", now.z)


static func _mat(which: String) -> Material:
	if not _mats.has(which):
		if which == "wood":
			var w := StandardMaterial3D.new()
			w.vertex_color_use_as_albedo = true
			w.roughness = 0.9
			_mats[which] = w
		else:
			var m := ShaderMaterial.new()
			m.shader = load({"stone": "res://shaders/salt_stone.gdshader", "pool": "res://shaders/salt_pool.gdshader", "heap": "res://shaders/salt_heap.gdshader"}[which])
			m.set_shader_parameter("noise_tex", load("res://textures/noise.png"))
			if which == "stone":
				m.set_shader_parameter("rock_c", load("res://textures/stone_wall_c.jpg"))
				m.set_shader_parameter("rock_n", load("res://textures/stone_wall_n.jpg"))
			_mats[which] = m
	return _mats[which]


# ---------------------------------------------------------------- the meshes

static func _build(s: Dictionary) -> Array:
	var C := L()
	var o: Vector2 = s.at
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([s.at.snapped(Vector2.ONE * 0.1)])
	var walls := MeshBuilder.new()
	var pools := MeshBuilder.new()
	var heaps := MeshBuilder.new()
	var wood := MeshBuilder.new()
	var stone := Color(C.stone[0], C.stone[1], C.stone[2])
	var wide := float(C.wide)
	var high := float(C.wall)
	# the pools farthest from the sea are the ones where the salt is raked
	var by_row: Array = s.pools.duplicate()
	by_row.sort_custom(func(a, b) -> bool: return a.at[0] > b.at[0] if a.at[0] != b.at[0] else a.at[1] < b.at[1])
	var small_n := roundi(by_row.size() * float(C.small))
	var small := {}
	for i in small_n:
		small[by_row[i]["at"]] = true
	var spots := []                                            # where a heap may lie: [spot, height]
	for one in s.pools + [s.yard]:
		var q := PackedVector2Array(one.ring)
		var mid := Vector2.ZERO
		for i in q.size():
			mid += q[i] / q.size()
		for i in q.size():
			q[i] -= o
		mid -= o
		var y: float = one.y
		var tone := stone * (0.9 + 0.16 * rng.randf())
		tone.a = 1.0
		var is_yard: bool = is_same(one, s.yard)
		var foot := float(one.lo) - float(C.foot)
		if is_yard:
			for i in q.size():                                     # the yard: a level floor of stone, without a rim
				var a := q[i]
				var b := q[(i + 1) % q.size()]
				var n := _out(a, b, mid)
				walls.tri("m", _v(mid, y), _v(a, y), _v(b, y), Vector3.UP, tone * 0.96)
				walls.quad("m", _v(a, y), _v(b, y), _v(b, foot), _v(a, foot), Vector3(n.x, 0, n.y), tone * 0.86)
			_hut(walls, wood, s, mid, y, rng)
			continue
		var kind := 1.0 if small.has(one.at) else 0.0
		var inner := PackedVector2Array()
		for i in q.size():
			inner.append(q[i] + _inward(q, i, wide))
		# the wall round it: its top, down to the floor inside, down into the ground outside
		for i in q.size():
			var j := (i + 1) % q.size()
			var ya := y + high + _lump(q[i] + o)
			var yb := y + high + _lump(q[j] + o)
			var n := _out(q[i], q[j], mid)
			var c := tone * (0.93 + 0.12 * _bit(i, one.at))
			c.a = 1.0
			var v0: Vector2 = (inner[i] - q[i]) * 0.3
			var v1: Vector2 = (inner[j] - q[j]) * 0.3
			var o3 := Vector3(n.x, 1.1, n.y).normalized()
			var i3 := Vector3(-n.x, 1.1, -n.y).normalized()
			var salty := Color(c.r, c.g, c.b, 0.5)                  # (alpha: salt sits on this side)
			walls.quad("m", _v(q[i], ya - 0.09), _v(q[j], yb - 0.09), _v(q[j] + v1, yb), _v(q[i] + v0, ya), o3, c)
			walls.quad("m", _v(q[i] + v0, ya), _v(q[j] + v1, yb), _v(inner[j] - v1, yb), _v(inner[i] - v0, ya), Vector3.UP, c)
			walls.quad("m", _v(inner[i] - v0, ya), _v(inner[j] - v1, yb), _v(inner[j], yb - 0.09), _v(inner[i], ya - 0.09), i3, salty)
			walls.quad("m", _v(inner[i], ya - 0.09), _v(inner[j], yb - 0.09), _v(inner[j], y - 0.06), _v(inner[i], y - 0.06), Vector3(-n.x, 0, -n.y), salty)
			walls.quad("m", _v(q[i], ya - 0.09), _v(q[j], yb - 0.09), _v(q[j], foot), _v(q[i], foot), Vector3(n.x, 0, n.y), c * Color(0.92, 0.92, 0.92, 1.0))
		# its floor with what lies on it. COLOR: r = its own number, g = 1 where the salt is raked, b = how near the sea; UV: metres to the wall are worked out from it
		var own := Color(rng.randf(), kind, clampf(1.0 - float(one.at[0] - by_row[-1].at[0]) / 4.0, 0.0, 1.0))
		var deep := INF                                         # (one number for its middle, or its triangles would show)
		for i in inner.size():
			deep = minf(deep, Geometry2D.get_closest_point_to_segment(mid, inner[i - 1], inner[i]).distance_to(mid))
		for i in inner.size():
			var j := (i + 1) % inner.size()
			pools.tri("m", _v(mid, y), _v(inner[i], y), _v(inner[j], y), Vector3.UP, own, Vector2(deep, 0))
		if kind > 0.5:                                          # parted by low ridges into small ones
			var ways := [[1.5, 7.5], [4.5, 10.5]] if rng.randf() < 0.5 else [[1.0, 8.0], [2.0, 7.0], [4.5, 10.5]]
			for w in ways:
				_ridge(walls, _on(inner, w[0]), _on(inner, w[1]), y, tone)
			for i in [0, 3, 6, 9]:
				spots.append([inner[i].lerp(mid, 0.3), y])
	# heaps: on the yard first, then in corners of the raked pools
	var ring := PackedVector2Array(s.yard.ring)
	var my := Vector2.ZERO
	for p in ring:
		my += (p - o) / ring.size()
	var put := [[(ring[0] - o).lerp(my, 0.40), float(s.yard.y)], [(ring[3] - o).lerp(my, 0.36), float(s.yard.y)]]
	while put.size() < int(C.heaps) and not spots.is_empty():
		var k := rng.randi() % spots.size()
		put.append(spots[k])
		spots.remove_at(k)
	for i in put.size():
		_heap(heaps, put[i][0], put[i][1], lerpf(float(C.heap[0]), float(C.heap[1]), rng.randf()) * (1.35 if i < 2 else 1.0), rng)
	# rakes: they lie on the walls beside the raked pools, and two lean on the hut
	var raked: Array = s.pools.filter(func(p) -> bool: return small.has(p.at))
	for i in int(C.rakes):
		if raked.is_empty():
			break
		var one: Dictionary = raked[(i * 3 + 1) % raked.size()]
		var q: Array = one.ring
		var k: int = [0, 3, 6, 9][i % 4]
		var c := Vector2.ZERO
		for p in q:
			c += (p as Vector2 - o) / q.size()
		var a: Vector2 = ((q[k] as Vector2) - o).lerp(c, 0.05)
		var b: Vector2 = ((q[(k + 2) % 12] as Vector2) - o).lerp(c, 0.16)
		_rake(wood, _v(a, float(one.y) + high + 0.1), _v(a + (b - a).limit_length(2.0), float(one.y) + high + 0.05))
	return [walls.commit({"m": null}), pools.commit({"m": null}), heaps.commit({"m": null}), wood.commit({"m": null})]


static func _v(p: Vector2, y: float) -> Vector3:
	return Vector3(p.x, y, p.y)


static func _bit(i: int, at: Array) -> float:
	return float(absi(hash([i, at])) % 100) / 100.0


## The walls' tops go up and down a little, the same for both pools beside them.
static func _lump(p: Vector2) -> float:
	return 0.045 * sin(p.x * 1.7 + p.y * 0.9) + 0.035 * sin(p.y * 2.9 - p.x * 1.1)


static func _out(a: Vector2, b: Vector2, mid: Vector2) -> Vector2:
	var n := (b - a).orthogonal().normalized()
	return n if n.dot((a + b) * 0.5 - mid) > 0.0 else -n


## From corner i of a ring inwards, so that the ring inside keeps the same distance from every side.
static func _inward(q: PackedVector2Array, i: int, by: float) -> Vector2:
	var n := q.size()
	var a := (q[i] - q[(i + n - 1) % n]).normalized()
	var b := (q[(i + 1) % n] - q[i]).normalized()
	var turn := 1.0 if Geometry2D.is_polygon_clockwise(q) else -1.0
	var na := a.orthogonal() * turn
	var nb := b.orthogonal() * turn
	var m := (na + nb).normalized()
	return m * minf(by / maxf(0.4, m.dot(na)), by * 1.6)


## A spot on a ring of twelve corners, by a number that may lie between two of them.
static func _on(q: PackedVector2Array, k: float) -> Vector2:
	var i := int(floor(k)) % q.size()
	return q[i].lerp(q[(i + 1) % q.size()], k - floor(k))


static func _ridge(mb: MeshBuilder, a: Vector2, b: Vector2, y: float, tone: Color) -> void:
	var n := (b - a).orthogonal().normalized()
	var c := Color(tone.r, tone.g, tone.b, 0.5)
	for side in [-1.0, 1.0]:
		mb.quad("m", _v(a, y + 0.11), _v(b, y + 0.11), _v(b + n * side * 0.16, y - 0.02), _v(a + n * side * 0.16, y - 0.02), Vector3(n.x * side, 1.2, n.y * side).normalized(), c)


## A heap: a cone that has slid a little, its foot flat. UV2-free: how high a point is, is its colour's alpha (the shader lets it grow).
static func _heap(mb: MeshBuilder, p: Vector2, y: float, r: float, rng: RandomNumberGenerator) -> void:
	var h := r * 0.95
	var n := 12
	var rings := []
	for k in 4:
		var u: float = [1.0, 0.62, 0.28, 0.0][k]
		var one := []
		for i in n:
			var a := TAU * i / n
			var w := 1.0 + (0.16 * (rng.randf() - 0.5) if k in [0, 1, 2] else 0.0)
			one.append(Vector3(cos(a) * r * u * w, h * [0.0, 0.36, 0.74, 1.0][k], sin(a) * r * u * w))
		rings.append(one)
	var at := _v(p, y - 0.02)
	for k in 3:
		for i in n:
			var j := (i + 1) % n
			var a: Vector3 = rings[k][i]
			var b: Vector3 = rings[k][j]
			var c: Vector3 = rings[k + 1][j]
			var d: Vector3 = rings[k + 1][i]
			var na := Vector3(a.x, r * 0.9, a.z).normalized()
			var nb := Vector3(b.x, r * 0.9, b.z).normalized()
			var ca := _from(a, r)
			var cb := _from(b, r)
			mb.tri3("m", at + a, at + b, at + c, na, nb, nb, ca, cb, _from(c, r))
			if k < 2:
				mb.tri3("m", at + a, at + c, at + d, na, nb, na, ca, _from(c, r), _from(d, r))


## Where a point of a heap lies from its middle, written as a colour (the shader draws it together while the heap is small).
static func _from(v: Vector3, r: float) -> Color:
	return Color(v.x / 4.0 + 0.5, v.y / 4.0, v.z / 4.0 + 0.5, 1.0)


static func _rake(mb: MeshBuilder, a: Vector3, b: Vector3) -> void:
	var d := (b - a).normalized()
	var side := d.cross(Vector3.UP).normalized()
	var up := side.cross(d).normalized()
	var B := Basis(side, up, -d)
	var grey := Color(0.52, 0.43, 0.32)
	mb.box("m", (a + b) * 0.5, Vector3(0.05, 0.05, a.distance_to(b)), B, grey)
	mb.box("m", b, Vector3(0.85, 0.13, 0.05), B, grey * 0.88)


## The hut in its yard: rough walls, a door towards the pools, a roof of reddish tiles; a rake leans on it and two baskets stand by the door.
static func _hut(walls: MeshBuilder, wood: MeshBuilder, s: Dictionary, mid: Vector2, y: float, rng: RandomNumberGenerator) -> void:
	var C := L()
	var Z: Array = C.hut
	var q: Array = s.yard.ring
	var along: Vector2 = ((q[3] as Vector2) - (q[0] as Vector2)).normalized()
	var land: Vector2 = ((q[9] as Vector2) - (q[0] as Vector2)).normalized()
	if absf(along.dot(land)) > 0.02:
		land = along.orthogonal() * (1.0 if along.orthogonal().dot(land) > 0.0 else -1.0)
	var at := mid + land * 0.55
	var x := Vector3(along.x, 0, along.y)
	var z := Vector3(-land.x, 0, -land.y)                      # the front looks to the sea
	var hw := float(Z[0]) * 0.5
	var wh := float(Z[1])
	var hd := float(Z[2]) * 0.5
	var rise := float(Z[3])
	var o := _v(at, y)
	var w := Color(C.hut_wall[0], C.hut_wall[1], C.hut_wall[2])
	var B := Basis(x, Vector3.UP, z) if x.cross(Vector3.UP).dot(z) > 0.0 else Basis(-x, Vector3.UP, z)
	walls.box("m", o + Vector3(0, wh * 0.5, 0), Vector3(hw * 2.0, wh, hd * 2.0), B, w)
	for sx in [-1.0, 1.0]:
		walls.tri("m", o + B * Vector3(sx * hw, wh, -hd), o + B * Vector3(sx * hw, wh, hd), o + B * Vector3(sx * hw, wh + rise, 0), B * Vector3(sx, 0, 0), w)
	for k in 4:                                                # the door: four boards and two across, of weathered blue green
		wood.box("m", o + B * Vector3(0.02 + 0.22 * k, 0.86, hd + 0.02), Vector3(0.205, 1.72, 0.06), B, Color(0.30, 0.40, 0.40) * (0.85 + 0.3 * rng.randf()))
	for g: float in [0.45, 1.3]:
		wood.box("m", o + B * Vector3(0.35, g, hd + 0.06), Vector3(0.86, 0.12, 0.05), B, Color(0.24, 0.32, 0.32))
	wood.box("m", o + B * Vector3(0.35, 1.8, hd + 0.02), Vector3(1.2, 0.16, 0.1), B, Color(0.45, 0.37, 0.28))
	var tiles := RoofTiles.pale_of(Color(0.78, 0.42, 0.27))
	var ov := 0.2
	var n := 15
	for sz in [-1.0, 1.0]:                                     # each slope in rows of tiles, one round ridge beside the other, four tiles from top to eaves
		var up := (B * Vector3(0, hd, sz * rise)).normalized()
		for i in n:
			for k in 4:
				var c := tiles * (0.82 + 0.3 * rng.randf())
				c.a = 1.0
				var P := []
				for u: Array in [[0.0, 0.0], [0.5, 0.075], [1.0, 0.0]]:
					for g: float in [k / 4.0, (k + 1.0) / 4.0]:
						P.append(o + B * Vector3(lerpf(-hw - ov, hw + ov, (i + float(u[0])) / n), lerpf(wh - rise * ov / hd, wh + rise, g), sz * lerpf(hd + ov, 0.0, g)) + up * (0.05 + float(u[1]) + (0.03 if g == k / 4.0 else 0.0)))
				for e in [0, 1]:
					var side := (up + B * Vector3(-0.8 if e == 0 else 0.8, 0, 0)).normalized()
					wood.quad("m", P[e * 2], P[e * 2 + 2], P[e * 2 + 3], P[e * 2 + 1], side, c)
	wood.box("m", o + Vector3(0, wh + rise + 0.1, 0), Vector3((hw + ov) * 2.0, 0.12, 0.2), B, tiles * 0.95)
	_rake(wood, o + B * Vector3(-0.62, 0.05, hd + 0.5), o + B * Vector3(-0.7, 1.95, hd + 0.1))
	_rake(wood, o + B * Vector3(-1.05, 0.05, hd + 0.45), o + B * Vector3(-1.2, 1.85, hd + 0.1))
	for k in 2:
		var p := o + B * Vector3(1.2 + 0.1 * k, 0.17, hd + 0.4 + k * 0.6)
		wood.box("m", p, Vector3(0.44, 0.34, 0.44), Basis(Vector3.UP, 0.4 + k), Color(0.62, 0.49, 0.30))
		wood.box("m", p + Vector3(0, 0.18, 0), Vector3(0.36, 0.06, 0.36), Basis(Vector3.UP, 0.4 + k), Color(0.93, 0.93, 0.90))
