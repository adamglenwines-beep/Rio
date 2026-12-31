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


## The same line without the loops it makes on the inner side of a bend, where its points run past the corner and back (`mid` = the line it lies
## beside). G4: the sheet behind the stones took such a loop for a corner of 180 degrees and shot out over the sea like a beam.
static func unfold(q: PackedVector2Array, mid: PackedVector2Array) -> PackedVector2Array:
	for c in range(1, mid.size() - 1):
		var a := (mid[c] - mid[c - 1]).normalized()
		var b := (mid[c + 1] - mid[c]).normalized()
		if a.dot(b) > 0.9999:
			continue
		var j := c - 1
		while j > 0 and (q[j] - q[c]).dot(a) > 0.0 and (mid[j] - mid[j - 1]).normalized().dot(a) > 0.999:
			q[j] = q[c]
			j -= 1
		j = c + 1
		while j < mid.size() - 1 and (q[j] - q[c]).dot(b) < 0.0 and (mid[j + 1] - mid[j]).normalized().dot(b) > 0.999:
			q[j] = q[c]
			j += 1
	return q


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
## G5: way = its slope down to the land (BreakwallWay.find; {} = none): the stones, caps, paving and boulders follow it; bare(Vector2) -> true
## where no boulder may lie (on a quay, a lane).
## HARB1: lay_out = [null]: it is still being built: each stone is given its turn (WallLaying, which is put there), and is left out until the work has come so far.
static func draw(root: Node3D, pts: PackedVector2Array, half: float, top: float, height: Callable, side: float, joined: Array, tint: Color, floor_mat: Material, way := {}, bare := Callable(), piers := [], lay_out := []) -> void:
	ready()
	StoneWall.ready()
	var n := pts.size()
	var ends := float(cfg.ends)
	var line := pts.duplicate()                                  # the paved top runs a little into the land and a little past the last point
	var d0 := (pts[1] - pts[0]).normalized()
	var d1 := (pts[n - 1] - pts[n - 2]).normalized()
	line[0] = pts[0] - d0 * (half if joined[0] else 0.6)
	line[n - 1] = pts[n - 1] + d1 * (half if joined[1] else ends)
	var under_m := 0.0                                           # G5: metres of it that run on under the ground, lane or quay it comes from
	if not way.is_empty():
		line = (way.line as PackedVector2Array).duplicate()
		n = line.size()
		under_m = float(cfg.under)
		d0 = (line[1] - line[0]).normalized()
		line[0] -= d0 * under_m
		line[n - 1] += d1 * (half if joined[1] else ends)
	var top_at := func(s: float) -> float:
		if way.is_empty():
			return top
		return BreakwallWay.height_at(way, s - under_m) - (0.12 * smoothstep(under_m, 0.0, s) if s < under_m else 0.0)
	var fine := PackedVector2Array([line[0]])                    # a point every metre or so, so foot and rows follow the sea bed
	for i in range(1, n):
		var cuts := maxi(1, roundi(line[i - 1].distance_to(line[i]) / 1.2))
		for c in range(1, cuts + 1):
			fine.append(line[i - 1].lerp(line[i], float(c) / cuts))
	var high := PackedFloat32Array()                             # the top's height at each of them
	var s_ := 0.0
	for i in fine.size():
		s_ += fine[i].distance_to(fine[i - 1]) if i > 0 else 0.0
		high.append(top_at.call(s_))
	var lay: WallLaying = null
	if not lay_out.is_empty():
		lay = WallLaying.new(fine, top, height)
		lay_out[0] = lay
	var hb := unfold(beside(fine, half * side), fine)
	var sb := unfold(beside(fine, -float(cfg.top_out) * side), fine)
	var sw := StoneWall.new(hash([pts[0].snapped(Vector2(0.01, 0.01)), "breakwall"]))
	sw.lay = lay
	sw.datum = top
	sw.few = 5
	sw.wet_y = float(cfg.wet)
	sw.wet_dark = float(cfg.wet_dark)
	var mb := MeshBuilder.new()
	var under := -float(cfg.stone_down)
	# the harbour face, its caps, and both ends of the paved top
	var face := PackedVector2Array()
	var tops := PackedFloat32Array()
	if not joined[0] and way.is_empty():
		face.append(sb[0])
		tops.append(high[0])
	face.append_array(hb)
	tops.append_array(high)
	if not joined[1]:
		face.append(sb[sb.size() - 1])
		tops.append(high[high.size() - 1])
	var bots := PackedFloat32Array()
	for i in range(face.size() - 1, 0, -1):                       # (no two points on one spot: a wall's stones need a way to go)
		if face[i].distance_to(face[i - 1]) < 0.02:
			face.remove_at(i)
			tops.remove_at(i)
	for i in face.size():
		bots.append(minf(tops[i] - 0.2, maxf(float(height.call(face[i])) - 0.35, under)))
	sw.wall(face, bots, tops, side, tint, true, float(cfg.cap_depth), Callable(), 0.5)
	var sbot := PackedFloat32Array()                             # stones on the sea side too, seen between the boulders
	var stop := PackedFloat32Array()
	var sea := PackedVector2Array()
	for i in sb.size():
		if i > 0 and sb[i].distance_to(sb[i - 1]) < 0.02:
			continue
		sea.append(sb[i])
		sbot.append(minf(high[i] - 0.2, maxf(float(height.call(sb[i])) - 0.35, -0.3)))
		stop.append(high[i])
	sw.wall(sea, sbot, stop, -side, tint, true, float(cfg.cap_depth) * 0.8, Callable(), 0.2)
	for i in fine.size() - 1:
		var a := Vector3(hb[i].x, high[i] - 0.03, hb[i].y)
		var b := Vector3(hb[i + 1].x, high[i + 1] - 0.03, hb[i + 1].y)
		var c := Vector3(sb[i + 1].x, high[i + 1] - 0.03, sb[i + 1].y)
		var d := Vector3(sb[i].x, high[i] - 0.03, sb[i].y)
		var up := (c - a).cross(d - b).normalized()                 # (across both corners: on the inner side of a bend two of them are one)
		if lay != null:
			mb.num = lay.key((a + c) * 0.5, QuayLaying.PAVING)
		mb.quad("floor", a, b, c, d, Vector3.UP if absf(up.y) < 0.5 else (up if up.y > 0.0 else -up), Color.WHITE)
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
			if lay != null:                                    # (row by row, with the stones before it)
				_rows(mb, lay, q[i] + o, q[i + 1] + o, minf(g0, high[i] - 0.2), minf(g1, high[i + 1] - 0.2), high[i] - 0.06, high[i + 1] - 0.06, Vector3(nn.x, 0, nn.y), t2)
				continue
			mb.quad("core", Vector3(q[i].x + o.x, minf(g0, high[i] - 0.2), q[i].y + o.y), Vector3(q[i + 1].x + o.x, minf(g1, high[i + 1] - 0.2), q[i + 1].y + o.y), Vector3(q[i + 1].x + o.x, high[i + 1] - 0.06, q[i + 1].y + o.y), Vector3(q[i].x + o.x, high[i] - 0.06, q[i].y + o.y), Vector3(nn.x, 0, nn.y), t2)
	for e in [[0, -d0], [hb.size() - 1, d1]]:
		var p0 := hb[e[0]]
		var p1 := sb[e[0]]
		var topy := high[e[0]]
		var g := minf(minf(float(height.call(p0)), float(height.call(p1))) - 0.6, topy - 0.2)
		var nn: Vector2 = e[1]
		if lay != null:
			_rows(mb, lay, p0, p1, g, g, topy - 0.06, topy - 0.06, Vector3(nn.x, 0, nn.y), t2)
			continue
		mb.quad("core", Vector3(p0.x, g, p0.y), Vector3(p1.x, g, p1.y), Vector3(p1.x, topy - 0.06, p1.y), Vector3(p0.x, topy - 0.06, p0.y), Vector3(nn.x, 0, nn.y), t2)
	var core := StandardMaterial3D.new()
	core.vertex_color_use_as_albedo = true
	core.vertex_color_is_srgb = true
	core.cull_mode = BaseMaterial3D.CULL_DISABLED
	core.roughness = 1.0
	var mi := MeshInstance3D.new()
	mi.name = "BreakwallTop"
	mi.mesh = mb.commit({"floor": floor_mat, "core": core} if lay == null else {"floor": lay.material(floor_mat), "core": lay.material(core)})
	root.add_child(mi)
	sw.commit(root, Vector3.ZERO, 32.0)
	var all := boulders(line, half, height, side, joined, rock_meshes().size())
	if not way.is_empty():
		all = all.filter(func(B): return _low_enough(B, line, top_at, height, top) and not (bare.is_valid() and [B.p, B.p + sideways(line, side) * B.size * 0.5].any(func(q): return bare.call(q))))
	for L in piers:                                             # BW1: a pier goes out over them
		make_room(all, L)
	_boulders(root, all, tint, lay)
	if lay != null:
		lay.fill(root, hb, sb, high, height)


## HARB1: a sheet behind the stones in rows of half a metre, each with its turn. a, b = its ends, ya to za and yb to zb = from where to where it goes up there.
static func _rows(mb: MeshBuilder, lay: WallLaying, a: Vector2, b: Vector2, ya: float, yb: float, za: float, zb: float, n: Vector3, col: Color) -> void:
	var rows := maxi(1, ceili(maxf(za - ya, zb - yb) / 0.5))
	for r in rows:
		var u := float(r) / rows
		var v := float(r + 1) / rows
		var C := Vector3(a.x, lerpf(ya, za, v), a.y)
		var D := Vector3(b.x, lerpf(yb, zb, v), b.y)
		mb.num = lay.key((C + D) * 0.5, QuayLaying.WALL)
		mb.quad("core", Vector3(a.x, lerpf(ya, za, u), a.y), Vector3(b.x, lerpf(yb, zb, u), b.y), D, C, n, col)


## BW1: the boulders under a pier's planks lie low. L = the pier (Piers.line_of).
static func make_room(all: Array, L: Dictionary) -> void:
	var low := float(Breakwall.cfg.piers.boulder_top)
	for B in all:
		var o := (B.p as Vector2) - (L.at as Vector2)
		if o.dot(L.dir) > -0.5 and o.dot(L.dir) < float(L.len) and absf(o.dot((L.dir as Vector2).orthogonal())) < float(Piers.cfg.walk_width) * 0.5 + float(B.size) * 0.4:
			B.y = minf(float(B.y), low - float(B.tall) * 0.5)


## G5: beside the slope down to the land no boulder stands above the paving: it lies lower, or is left out where the ground is too high for that.
static func _low_enough(B: Dictionary, line: PackedVector2Array, top_at: Callable, height: Callable, top: float) -> bool:
	var a := BreakwallWay.along(line, B.p)
	var y: float = top_at.call(a[0])
	if B.head or y > top - 0.02:
		return float(height.call(B.p)) < float(cfg.dry_most)
	var most := y - 0.1 - float(B.tall) * 0.5
	if B.y > most:
		B.y = most
	return a[0] > float(cfg.under) + 0.5 and float(B.y) + float(B.tall) * 0.5 > float(height.call(B.p)) + 0.15 and float(height.call(B.p)) < float(cfg.dry_most)


## Square to a wall's first run, towards the harbour.
static func sideways(line: PackedVector2Array, side: float) -> Vector2:
	var d := (line[1] - line[0]).normalized()
	return Vector2(d.y, -d.x) * side


## Where each boulder lies: rows along the sea side and round the outer end, the biggest lowest, down to the sea bed. line = the middle
## line of the paved top; joined[1] = another wall goes on from its outer end. Rules only: [{"p", "y" (its middle), "size", "tall", "yaw",
## "tip", "kind", "shade", "warm", "head" (true = round the outer end)}].
## G4: the pile follows the outer end's own outline, at the same distance from the stones as along the sea side: round both its corners and
## a little way back along the harbour side (head_back). Before, it came in on the harbour side and left that corner bare.
static func boulders(line: PackedVector2Array, half: float, height: Callable, side: float, joined: Array, kinds := 8) -> Array:
	ready()
	var out := []
	var R: Dictionary = cfg.rock
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([line[1].snapped(Vector2(0.01, 0.01)), "boulders"])
	var rows: Array = (cfg.boulders as Array).duplicate()
	var last: Array = rows[-1]
	var y := float(last[1]) - float(cfg.deep)
	while y > -float(cfg.down_to):                               # lower rows, as far down as the sea is deep
		rows.append([minf(float(last[0]) + 0.25, float(cfg.out_most) - 0.6), y, float(last[2]), float(last[3])])
		y -= float(cfg.deep)
	var end := line[line.size() - 1]
	var dir := (end - line[line.size() - 2]).normalized()
	var sea := -Vector2(dir.y, -dir.x) * side                    # square to the last run, towards the open sea
	var top_out := float(cfg.top_out)
	for ri in rows.size():
		var row: Array = rows[ri]
		var off := float(row[0])
		var path := beside(line, -off * side)
		var from_head := INF                                     # how far along its row the outer end begins
		if not joined[1]:
			path[path.size() - 1] = end + sea * off
			from_head = 0.0
			for i in range(1, path.size()):
				from_head += path[i].distance_to(path[i - 1])
			var r := off - top_out                                 # as far from the stones as along the sea side
			for k in range(1, 7):
				path.append(end + sea * top_out + sea.rotated(sea.angle_to(dir) * k / 6.0) * r)
			for k in 7:
				path.append(end - sea * half + dir.rotated(dir.angle_to(-sea) * k / 6.0) * r * (1.0 - 0.3 * k / 6.0))   # (a little closer in where the boats pass)
			path.append(path[path.size() - 1] - dir * float(cfg.head_back) * minf(1.0, (ri + 1) / 3.0))   # (the top row the shortest: the pile runs out along the wall)
		var s := 0.0
		var gone := 0.0
		for i in path.size() - 1:
			var L := path[i].distance_to(path[i + 1])
			while s < L:
				var p := path[i].lerp(path[i + 1], s / maxf(L, 0.001))
				var head := gone + s > from_head - 0.3
				var size := rng.randf_range(float(row[2]), float(row[3]))
				var next := float(row[4] if row.size() > 4 else cfg.every) * rng.randf_range(0.8, 1.2)
				s += minf(next, size * float(cfg.head_close)) if head else next   # (round the end each touches the next)
				p += Vector2(rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0)) * float(cfg.jog) * (0.5 if head else 1.0)
				var B := {"p": p, "y": float(row[1]), "size": size, "tall": size * rng.randf_range(float(cfg.tall[0]), float(cfg.tall[1])), "yaw": rng.randf() * TAU,
					"tip": Vector2(rng.randf_range(-0.35, 0.35), rng.randf_range(-0.35, 0.35)), "kind": rng.randi() % kinds,
					"shade": 1.0 + rng.randf_range(-1.0, 1.0) * float(R.vary), "warm": rng.randf_range(-0.04, 0.04), "head": head}
				if _keep(B, line, half, height, side, end, dir, sea):
					out.append(B)
			s -= L
			gone += L
	return out


## May this boulder lie there? Not under the sea bed, over the paving, on the harbour side, nor out where boats go. (It may be moved a little.)
static func _keep(B: Dictionary, line: PackedVector2Array, half: float, height: Callable, side: float, end: Vector2, dir: Vector2, sea: Vector2) -> bool:
	var p: Vector2 = B.p
	var g := float(height.call(p))
	if float(B.y) + float(B.tall) * 0.5 < g - 0.1:
		return false
	if g > 0.0:                                                # at the shore they lie on the ground
		B.y = maxf(B.y, minf(g + 0.1, 1.0))
	var clear := float(B.size) * 0.2                            # how far its middle stays off the paving's edge
	if B.head:
		var out := (p - end).dot(dir)
		var wide := (p - end).dot(sea)
		return float(B.y) < -0.2 or out > clear or wide > float(cfg.top_out) + clear or wide < -half - clear
	var near := line[0]
	var seg := 0
	var best := INF
	for q in line.size() - 1:
		var c := Geometry2D.get_closest_point_to_segment(p, line[q], line[q + 1])
		if c.distance_to(p) < best - 0.001:
			best = c.distance_to(p)
			near = c
			seg = q
	var t := (line[seg + 1] - line[seg]).normalized()
	if seg < line.size() - 2 and near.distance_to(line[seg + 1]) < 0.001:   # off the corner of a bend: neither run alone says which side that is
		t = (t + (line[seg + 2] - line[seg + 1]).normalized()).normalized()
	if (p - near).dot(Vector2(t.y, -t.x)) * side > 0.0 or (float(B.y) > -0.2 and best < float(cfg.top_out) + clear):
		return false
	if best + float(B.size) * 0.5 > float(cfg.out_most):
		B.p = near + (p - near) / maxf(best, 0.01) * maxf(0.0, float(cfg.out_most) - float(B.size) * 0.5)
	return true


static func _boulders(root: Node3D, all: Array, tint: Color, lay: WallLaying = null) -> void:
	var R: Dictionary = cfg.rock
	var ms := rock_meshes()
	var by := {}
	var when := {}
	if lay != null:                                            # HARB1: in the order in which they are tipped in
		for B in all:
			B["turn"] = lay.rock(B)
		all.sort_custom(func(a, b): return a.turn < b.turn)
	for B in all:
		var mesh: Mesh = ms[B.kind]
		var bb := mesh.get_aabb()
		var wide := maxf(bb.size.x, bb.size.z)
		var b := (Basis(Vector3.RIGHT, B.tip.x) * Basis(Vector3.BACK, B.tip.y) * Basis(Vector3.UP, B.yaw)).scaled_local(Vector3(B.size / wide, B.tall / maxf(bb.size.y, 0.01), B.size / wide))
		if not by.has(B.kind):
			by[B.kind] = []
			when[B.kind] = PackedFloat32Array()
		if lay != null:
			when[B.kind].append(B.turn)
		var v: float = B.shade
		var col := Color(v * (1.0 + B.warm), v, v * (1.0 - B.warm)).lerp(tint * (v / maxf(0.05, tint.get_luminance())), float(R.town))
		by[B.kind].append([Transform3D(b, Vector3(B.p.x, B.y, B.p.y) - b * bb.get_center()), col])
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
		if lay != null:
			mm.visible_instance_count = 0
			lay.rocks(mm, when[kind])
