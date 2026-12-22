class_name BreakwallStone
extends RefCounted
## S4 (stone and quay run, 23 Dec 2026): a breakwall drawn as one: an upright wall of separate stones with caps on the
## harbour side, a flat paved top, and a pile of weathered boulders on the sea side and round the outer end. Drawing only.
## Numbers in data/breakwall_look.json; what may be built where, and what it costs, is scripts/breakwall.gd.

static var cfg := {}
static var _rock_mat: ShaderMaterial
static var _rock_mesh: Array = []


static func ready() -> void:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/breakwall_look.json"))


static func reset() -> void:
	cfg = {}
	_rock_mat = null


static func rock_material() -> ShaderMaterial:
	ready()
	if _rock_mat == null:
		var R: Dictionary = cfg.rock
		_rock_mat = ShaderMaterial.new()
		_rock_mat.shader = load("res://shaders/wet_rock.gdshader")
		_rock_mat.set_shader_parameter("col_tex", load(str(R.picture)))
		_rock_mat.set_shader_parameter("noise_tex", load("res://textures/noise.png"))
		_rock_mat.set_shader_parameter("scale", float(R.scale))
		_rock_mat.set_shader_parameter("colour", Color(R.colour[0], R.colour[1], R.colour[2]))
		_rock_mat.set_shader_parameter("wet", float(cfg.wet))
		_rock_mat.set_shader_parameter("wet_dark", float(cfg.wet_dark))
		_rock_mat.set_shader_parameter("weed", Color(cfg.weed[0], cfg.weed[1], cfg.weed[2]))
	return _rock_mat


static func rock_meshes() -> Array:
	if _rock_mesh.is_empty():
		for k in 8:
			var inst: Node = load("res://kit/props/rocks/sea_rock_%d.glb" % (k + 1)).instantiate()
			_rock_mesh.append((inst.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh)
			inst.free()
	return _rock_mesh


## The line beside `pts` at `d` metres (to the right of its direction; negative = left), whole round the bends.
static func beside(pts: PackedVector2Array, d: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in pts.size():
		var a := (pts[i] - pts[i - 1]).normalized() if i > 0 else (pts[1] - pts[0]).normalized()
		var b := (pts[i + 1] - pts[i]).normalized() if i < pts.size() - 1 else a
		var na := Vector2(a.y, -a.x)
		var n := (na + Vector2(b.y, -b.x)).normalized()
		out.append(pts[i] + n * d / maxf(0.35, n.dot(na)))
	return out


## Which side the harbour is on: 1 = right of the wall's direction, -1 = left. share(Vector2) -> how open that water is, 0 to 1.
static func harbour_side(pts: PackedVector2Array, share: Callable) -> float:
	var r := 0.0
	var l := 0.0
	for i in range(1, pts.size()):
		for f: float in [0.5, 0.95]:
			var p := pts[i - 1].lerp(pts[i], f)
			var t := (pts[i] - pts[i - 1]).normalized()
			var n := Vector2(t.y, -t.x)
			r += float(share.call(p + n * 9.0))
			l += float(share.call(p - n * 9.0))
	return 1.0 if r <= l else -1.0


## Draw it under `root` (which stands at the origin). pts = its corners from the shore out; half = half its width; top = its
## height over the sea; height = the ground; side = harbour_side; joined = its start or end meets another wall: [bool, bool].
static func draw(root: Node3D, pts: PackedVector2Array, half: float, top: float, height: Callable, side: float, joined: Array, tint: Color, floor_mat: Material) -> void:
	ready()
	StoneWall.ready()
	var n := pts.size()
	var ends := float(cfg.ends)
	var line := pts.duplicate()                                  # the paved top runs a little into the land and a little past the last point
	var d0 := (pts[1] - pts[0]).normalized()
	var d1 := (pts[n - 1] - pts[n - 2]).normalized()
	line[0] = pts[0] - d0 * (half if joined[0] else 0.6)
	line[n - 1] = pts[n - 1] + d1 * (half if joined[1] else ends)
	var fine := PackedVector2Array([line[0]])                    # a point every metre or so, so foot and rows follow the sea bed
	for i in range(1, n):
		var cuts := maxi(1, roundi(line[i - 1].distance_to(line[i]) / 1.2))
		for c in range(1, cuts + 1):
			fine.append(line[i - 1].lerp(line[i], float(c) / cuts))
	var hb := beside(fine, half * side)
	var sb := beside(fine, -float(cfg.top_out) * side)
	var sw := StoneWall.new(hash([pts[0].snapped(Vector2(0.01, 0.01)), "breakwall"]))
	sw.datum = top
	sw.few = 5
	sw.wet_y = float(cfg.wet)
	sw.wet_dark = float(cfg.wet_dark)
	var mb := MeshBuilder.new()
	var under := -float(cfg.stone_down)
	# the harbour face, its caps, and both ends of the paved top
	var face := PackedVector2Array()
	if not joined[0]:
		face.append(sb[0])
	face.append_array(hb)
	if not joined[1]:
		face.append(sb[sb.size() - 1])
	var bots := PackedFloat32Array()
	var tops := PackedFloat32Array()
	for p in face:
		bots.append(maxf(float(height.call(p)) - 0.35, under))
		tops.append(top)
	sw.wall(face, bots, tops, side, tint, true, float(cfg.cap_depth), Callable(), 0.5)
	var sbot := PackedFloat32Array()                             # stones on the sea side too, seen between the boulders
	var stop := PackedFloat32Array()
	for p in sb:
		sbot.append(maxf(float(height.call(p)) - 0.35, -0.3))
		stop.append(top)
	sw.wall(sb, sbot, stop, -side, tint, true, float(cfg.cap_depth) * 0.8, Callable(), 0.2)
	for i in fine.size() - 1:
		var a := Vector3(hb[i].x, top - 0.03, hb[i].y)
		var b := Vector3(hb[i + 1].x, top - 0.03, hb[i + 1].y)
		var c := Vector3(sb[i + 1].x, top - 0.03, sb[i + 1].y)
		var d := Vector3(sb[i].x, top - 0.03, sb[i].y)
		mb.quad("floor", a, b, c, d, Vector3.UP, Color.WHITE)
	# the core: a plain sheet behind the boulders, and under the stones down to the sea bed
	var t2 := tint * 0.7
	t2.a = 1.0
	for L in [[hb, side, -0.12], [sb, -side, -0.12]]:
		var q: PackedVector2Array = L[0]
		for i in q.size() - 1:
			var t := (q[i + 1] - q[i]).normalized()
			var nn: Vector2 = Vector2(t.y, -t.x) * float(L[1])
			var o: Vector2 = nn * float(L[2])
			var g0 := float(height.call(q[i])) - 0.6
			var g1 := float(height.call(q[i + 1])) - 0.6
			mb.quad("core", Vector3(q[i].x + o.x, minf(g0, top - 0.2), q[i].y + o.y), Vector3(q[i + 1].x + o.x, minf(g1, top - 0.2), q[i + 1].y + o.y), Vector3(q[i + 1].x + o.x, top - 0.06, q[i + 1].y + o.y), Vector3(q[i].x + o.x, top - 0.06, q[i].y + o.y), Vector3(nn.x, 0, nn.y), t2)
	for e in [[0, -d0], [hb.size() - 1, d1]]:
		var p0 := hb[e[0]]
		var p1 := sb[e[0]]
		var g := minf(float(height.call(p0)), float(height.call(p1))) - 0.6
		var nn: Vector2 = e[1]
		mb.quad("core", Vector3(p0.x, g, p0.y), Vector3(p1.x, g, p1.y), Vector3(p1.x, top - 0.06, p1.y), Vector3(p0.x, top - 0.06, p0.y), Vector3(nn.x, 0, nn.y), t2)
	var core := StandardMaterial3D.new()
	core.vertex_color_use_as_albedo = true
	core.vertex_color_is_srgb = true
	core.cull_mode = BaseMaterial3D.CULL_DISABLED
	core.roughness = 1.0
	var mi := MeshInstance3D.new()
	mi.name = "BreakwallTop"
	mi.mesh = mb.commit({"floor": floor_mat, "core": core})
	root.add_child(mi)
	sw.commit(root, Vector3.ZERO, 32.0)
	_boulders(root, line, half, height, side, joined, tint)


## The boulders: rows along the sea side and round the outer end, the biggest lowest, down to the sea bed.
static func _boulders(root: Node3D, line: PackedVector2Array, half: float, height: Callable, side: float, joined: Array, tint: Color) -> void:
	var R: Dictionary = cfg.rock
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([line[1].snapped(Vector2(0.01, 0.01)), "boulders"])
	var ms := rock_meshes()
	var by := {}
	var rows: Array = (cfg.boulders as Array).duplicate()
	var last: Array = rows[-1]
	var y := float(last[1]) - float(cfg.deep)
	while y > -float(cfg.down_to):                               # lower rows, as far down as the sea is deep
		rows.append([minf(float(last[0]) + 0.25, float(cfg.out_most) - 0.6), y, float(last[2]), float(last[3])])
		y -= float(cfg.deep)
	var end := line[line.size() - 1]
	var dir := (end - line[line.size() - 2]).normalized()
	for row in rows:
		var off := float(row[0])
		var path := beside(line, -off * side)
		if not joined[1]:                                        # round the outer end, from the sea side to the harbour side
			path[path.size() - 1] = end - Vector2(dir.y, -dir.x) * off * side
			for k in range(1, 9):
				var a := PI * k / 8.0
				var out := half * 0.35 + off * 0.62                    # how far past the paved end the pile stands
				var q := end - Vector2(dir.y, -dir.x) * side * cos(a) * (off if a < PI * 0.5 else maxf(off, half - 0.15)) + dir * sin(a) * out
				path.append(q)
		var s := 0.0
		for i in path.size() - 1:
			var L := path[i].distance_to(path[i + 1])
			while s < L:
				var p := path[i].lerp(path[i + 1], s / maxf(L, 0.001))
				s += float(row[4] if row.size() > 4 else cfg.every) * rng.randf_range(0.8, 1.2)
				p += Vector2(rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0)) * float(cfg.jog)
				var size := rng.randf_range(float(row[2]), float(row[3]))
				var tall := size * rng.randf_range(float(cfg.tall[0]), float(cfg.tall[1]))
				var yaw := rng.randf() * TAU
				var tip := Vector2(rng.randf_range(-0.35, 0.35), rng.randf_range(-0.35, 0.35))
				var kind := rng.randi() % ms.size()
				var v := 1.0 + rng.randf_range(-1.0, 1.0) * float(R.vary)
				var warm := rng.randf_range(-0.04, 0.04)
				var g := float(height.call(p))
				var cy := float(row[1])
				if cy + tall * 0.5 < g - 0.1:                         # under the sea bed
					continue
				if g > 0.0:                                            # at the shore they lie on the ground
					cy = maxf(cy, minf(g + 0.1, 1.0))
				# no boulder over the paving or on the harbour side, nor out where boats go
				var near := Geometry2D.get_closest_point_to_segment(p, line[0], line[1])
				var seg := 0
				for q in range(1, line.size() - 1):
					var c := Geometry2D.get_closest_point_to_segment(p, line[q], line[q + 1])
					if c.distance_to(p) < near.distance_to(p):
						near = c
						seg = q
				var dist := p.distance_to(near)
				var past := (p - end).dot(dir) > 0.05
				if not past:
					var t := (line[seg + 1] - line[seg]).normalized()
					if (p - near).dot(Vector2(t.y, -t.x)) * side > 0.0 or (cy > -0.2 and dist < float(cfg.top_out) + size * 0.2):
						continue
				if dist + size * 0.5 > float(cfg.out_most) and not past:
					p = near + (p - near) / maxf(dist, 0.01) * maxf(0.0, float(cfg.out_most) - size * 0.5)
				var mesh: Mesh = ms[kind]
				var bb := mesh.get_aabb()
				var wide := maxf(bb.size.x, bb.size.z)
				var b := (Basis(Vector3.RIGHT, tip.x) * Basis(Vector3.BACK, tip.y) * Basis(Vector3.UP, yaw)).scaled_local(Vector3(size / wide, tall / maxf(bb.size.y, 0.01), size / wide))
				if not by.has(kind):
					by[kind] = []
				var col := Color(v * (1.0 + warm), v, v * (1.0 - warm)).lerp(tint * (v / maxf(0.05, tint.get_luminance())), float(R.town))
				by[kind].append([Transform3D(b, Vector3(p.x, cy, p.y) - b * bb.get_center()), col])
			s -= L
	for kind in by:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = ms[kind]
		mm.instance_count = by[kind].size()
		for i in by[kind].size():
			mm.set_instance_transform(i, by[kind][i][0])
			mm.set_instance_color(i, by[kind][i][1])
		var mi := MultiMeshInstance3D.new()
		mi.name = "BreakwallBoulders"
		mi.multimesh = mm
		mi.material_override = rock_material()
		root.add_child(mi)
