class_name LaneStone
extends RefCounted
## S2 (stone and quay run, 23 Dec 2026): a lane's edges in separate stones: a wall with caps where the ground falls away, a row
## of flat edging stones where a paved lane lies level, and the dirt, weeds and loose stones at a wall's foot. Drawing only.
## Numbers in data/lane_look.json; the stones are scripts/stone_wall.gd.
## Each lane is one piece of work, kept until something about it changes, so a new house does not lay the whole town's
## lanes again.

const StepsBank := preload("res://scripts/steps_bank.gd")

static var cfg := {}
static var _foot_mat: ShaderMaterial
static var plants := {}                 # "weed", "tuft" -> Array of ArrayMesh, and "mat": lent by the ground's plants

var root := Node3D.new()
var _kept := {}                         # lane -> [key, node]
var laid := 0                           # lanes laid afresh in the last drawing (for checks)


static func ready() -> void:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/lane_look.json"))


## The switch was thrown, or the numbers were read again.
func reset() -> void:
	cfg = {}
	ready()                                                    # (at once: the piazzas are drawn again before the lanes, and ask for them)
	_foot_mat = null
	for k in _kept:
		_kept[k][1].queue_free()
	_kept = {}


## Lanes that are no longer there.
func keep_only(n: int) -> void:
	for k in _kept.keys():
		if k is int and k >= n:
			_kept[k][1].queue_free()
			_kept.erase(k)


## Lay one lane's edges. sides = for each side a Dictionary {"pts", "top", "bot", "kind", "face"}: the lane's edge point by
## point; kind[i] = what stands from point i to the next (0 nothing, 1 edging stones, 2 wall, 3 steps lying
## in the ground: only dirt and grass). stairs = [from, its sideways, to, its sideways, height, rise] for each step, or
## [place, sideways, way out, height, drop] for the lane's own edge above the first step.
## kept = the floors of filled gaps beside it, where nothing may grow or lie.
## ground(Vector2) -> float: the land's height. datum: the height the rows of stones are counted from (the nearest piazza's).
func lane(li: int, sides: Array, tint: Color, datum: float, stairs: Array, ground: Callable, half := 1.4, kept := []) -> void:
	ready()
	var key := hash([sides, stairs, tint, datum, StoneWall.style] + kept)
	if _kept.has(li):
		if _kept[li][0] == key:
			return
		_kept[li][1].queue_free()
	laid += 1
	var node := Node3D.new()
	node.name = "Lane%d" % li
	root.add_child(node)
	_kept[li] = [key, node]
	var sw := StoneWall.new(hash(["lane", (sides[0].pts as PackedVector2Array)[0].snapped(Vector2(0.01, 0.01))]))
	sw.datum = datum
	sw.few = int(cfg.few)
	sw.by_place = true                                        # KA3
	var foot := Foot.new(ground)
	for S in sides:
		var kinds: PackedInt32Array = S.kind
		var i := 0
		while i < kinds.size():
			var kd := kinds[i]
			var j := i
			while j < kinds.size() and kinds[j] == kd:
				j += 1
			if kd > 0:
				_run(sw, foot, S, i, j, kd, tint)
			i = j
	var St: Dictionary = cfg.stairs
	for n in stairs.size():
		var e: Array = stairs[n]
		if e.size() == 6:
			sw.step(e[0], e[1], e[2], e[3], half, e[4], e[5], tint, St, n, StepsBank.ragged())
		elif e.size() == 7:                                      # O1: the steps up to its wall from a pier's foot, so wide to each side
			sw.step(e[0], e[1], e[2], e[3], e[6], e[4], e[5], tint, St, n)
		elif e.size() == 4:                                      # R1: a cross-rib of a ramp
			RampStone.rib(sw, e, half - 0.03, tint, n)
		else:
			sw.row(e[0] - e[1] * half, e[0] + e[1] * half, e[3], e[2], tint, float(St.lip_depth), float(e[4]) + 0.12, St.length, [St.uneven_edge, St.uneven_top], n)
	foot.keep_off(kept)
	foot.commit(node, sw, tint)
	sw.commit(node, Vector3.ZERO, float(cfg.split))


## The yards' walls of the islands that are no longer there.
func only_yards(isles: Dictionary) -> void:
	for k in _kept.keys():
		if k is String and not isles.has(k):
			_kept[k][1].queue_free()
			_kept.erase(k)


## The walls round the yards cut into one island's hill. works = [[line, bottoms, tops, face, with caps], ...]
func yards(isle: String, works: Array, tint: Color, datum: float, cap_depth: float) -> void:
	ready()
	var key := hash([works, tint, datum, StoneWall.style])
	if _kept.has(isle):
		if _kept[isle][0] == key:
			return
		_kept[isle][1].queue_free()
	var node := Node3D.new()
	node.name = "Yards"
	root.add_child(node)
	_kept[isle] = [key, node]
	var sw := StoneWall.new(hash(["yards", isle]))
	sw.datum = datum
	sw.few = int(cfg.few)
	for w in works:
		sw.wall(w[0], w[1], w[2], w[3], tint, w[4], cap_depth if w[4] else 0.0, Callable(), 0.3)
	sw.commit(node, Vector3.ZERO, float(cfg.split))


func _run(sw: StoneWall, foot: Foot, S: Dictionary, i: int, j: int, kd: int, tint: Color) -> void:
	var line := PackedVector2Array()
	var top := PackedFloat32Array()
	var bot := PackedFloat32Array()
	var way := Vector2.ZERO
	for k in range(i, j + 1):
		var p: Vector2 = S.pts[k]
		if not line.is_empty():
			if line[-1].distance_to(p) < 0.12 or (way != Vector2.ZERO and (p - line[-1]).dot(way) <= 0.0):   # the inside of a sharp bend folds back on itself
				top[-1] = maxf(top[-1], S.top[k])
				bot[-1] = minf(bot[-1], S.bot[k])
				continue
			way = p - line[-1]
		line.append(p)
		top.append(S.top[k])
		bot.append(S.bot[k])
	if line.size() < 2:
		return
	if kd == 3:
		pass                                                  # KA3: steps with open earth beside them have a bank of it (scripts/steps_bank.gd); a strip of dirt meant for the foot of a wall ended there on a ruler's line
	elif kd == 2:
		sw.wall(line, bot, top, float(S.face), tint, true, float(cfg.cap_depth), Callable(), 0.6)
		foot.along(line, float(S.face))
	else:
		for k in top.size():
			top[k] -= float(cfg.kerb_sink)
		sw.caps(line, top, float(S.face), tint, float(cfg.kerb_depth))


static func foot_material() -> ShaderMaterial:
	if _foot_mat == null:
		ready()
		var F: Dictionary = cfg.foot
		_foot_mat = ShaderMaterial.new()
		_foot_mat.shader = load("res://shaders/wall_foot.gdshader")
		_foot_mat.set_shader_parameter("noise_tex", load("res://textures/noise.png"))
		_foot_mat.set_shader_parameter("dirt", Color(F.dirt[0], F.dirt[1], F.dirt[2]))
		_foot_mat.set_shader_parameter("strong", float(F.strong))
	return _foot_mat


## The ground at the foot of a wall: a frayed strip of dirt, loose stones, weeds and grass.
class Foot:
	var ground: Callable
	var mb := MeshBuilder.new()
	var any := false
	var stones := []                    # [place, size]
	var plants_at := {"weed": [], "tuft": []}
	var cut := 0.6                      # V10 (26 Dec 2026): the strip is cut at least every so many metres
	const MID := 0.45                   # V10: the strip given by SoftFoot has a point here too (SoftFoot.MID)
	var light := 1.0                    # V10 (26 Dec 2026): how much of the dirt lies here (painted houses: less)
	var per_m := {}                     # V10: own numbers in place of loose_per_m, weeds_per_m, tufts_per_m; twos = the share of plants that stand in twos

	func _init(ground_: Callable) -> void:
		ground = ground_
		LaneStone.ready()

	## Along `line`, on the side `face` says (as StoneWall.wall).
	## given (V10): for each point of the line the ground across the strip, as SoftFoot has it: [at the wall, height, in the middle, height, at the edge, height].
	func along(line: PackedVector2Array, face: float, given := []) -> void:
		var F: Dictionary = LaneStone.cfg.foot
		var wide := float(F.wide)
		var rng := RandomNumberGenerator.new()
		rng.seed = hash([line[0].snapped(Vector2(0.01, 0.01)), "foot"])
		var s := 0.0
		var out := func(i: int) -> Vector2:
			var t := (line[mini(i + 1, line.size() - 1)] - line[maxi(i - 1, 0)]).normalized()
			return Vector2(t.y, -t.x) * face
		var mv := PackedVector3Array()
		var mt := PackedVector2Array()
		if not given.is_empty():                              # V10 (26 Dec 2026, try 3): a painted house: the soft foot has just worked out the ground along this wall
			_along_given(line, given, rng)
			return
		var w1 := wide * 0.45
		var from := 0                                         # V10 (26 Dec 2026, try 3): the ground across the strip at every cut, each asked for once: place at the wall, middle, edge; their heights
		var p0 := PackedVector2Array()
		var p1 := PackedVector2Array()
		var p2 := PackedVector2Array()
		var g := PackedFloat32Array()
		for i in line.size() - 1:
			var l := line[i].distance_to(line[i + 1])
			var cuts := maxi(1, ceili(l / cut))
			var o0: Vector2 = out.call(i)
			var o1: Vector2 = out.call(i + 1)
			for c in range(1 if i > 0 else 0, cuts + 1):
				var a := line[i].lerp(line[i + 1], float(c) / cuts)
				var o := o0.lerp(o1, float(c) / cuts)
				var q0 := a + o * 0.02
				var q1 := a + o * w1
				var q2 := a + o * wide
				p0.append(q0)
				p1.append(q1)
				p2.append(q2)
				var up := float(ground.call(q0))
				var by := float(ground.call(q1))
				if up - by > 0.2:                               # KA4: a quay's paving begins a hand's breadth from this wall and is dug in: the earth left between them is under its edge, and no bank of dirt lies against the wall
					up = minf(up, float(ground.call(a + o * 0.12)))
				g.append(up)
				g.append(by)
				g.append(float(ground.call(q2)))
			for c in cuts:
				var k := from + c
				var u0 := s + l * c / cuts
				var u1 := s + l * (c + 1) / cuts
				for h in 2:
					var g0 := g[k * 3 + h]
					var g1 := g[k * 3 + 3 + h]
					var g2 := g[k * 3 + 4 + h]
					var g3 := g[k * 3 + 1 + h]
					var low := minf(minf(g0, g1), minf(g2, g3))
					if low < 0.25 or maxf(maxf(g0, g1), maxf(g2, g3)) - low > 0.7:   # where the waves reach, or over a step in the ground: none
						continue
					any = true
					var a0 := p0[k] if h == 0 else p1[k]
					var b0 := p0[k + 1] if h == 0 else p1[k + 1]
					var b1 := p1[k + 1] if h == 0 else p2[k + 1]
					var a1 := p1[k] if h == 0 else p2[k]
					var A := Vector3(a0.x, g0 + 0.035, a0.y)
					var B := Vector3(b0.x, g1 + 0.035, b0.y)
					var C := Vector3(b1.x, g2 + 0.03, b1.y)
					var D := Vector3(a1.x, g3 + 0.03, a1.y)
					var v0 := 0.02 / wide if h == 0 else 0.45
					var v1 := 0.45 if h == 0 else 1.0
					var ta := Vector2(u0, v0)
					var tb := Vector2(u1, v0)
					var tc := Vector2(u1, v1)
					var td := Vector2(u0, v1)
					# (V10: MeshBuilder.quad's two triangles, front up, put in at once)
					if (B - A).cross(C - A).y > 0.0:
						mv.append_array(PackedVector3Array([A, C, B]))
						mt.append_array(PackedVector2Array([ta, tc, tb]))
					else:
						mv.append_array(PackedVector3Array([A, B, C]))
						mt.append_array(PackedVector2Array([ta, tb, tc]))
					if (C - A).cross(D - A).y > 0.0:
						mv.append_array(PackedVector3Array([A, D, C]))
						mt.append_array(PackedVector2Array([ta, td, tc]))
					else:
						mv.append_array(PackedVector3Array([A, C, D]))
						mt.append_array(PackedVector2Array([ta, tc, td]))
			for kind in [["loose_per_m", ""], ["weeds_per_m", "weed"], ["tufts_per_m", "tuft"]]:
				var want := l * float(per_m.get(kind[0], F[kind[0]]))
				for n in int(want) + (1 if rng.randf() < want - int(want) else 0):
					var f := rng.randf()
					var near := rng.randf()
					var off := lerpf(float(F.out[0]), float(F.out[1]), near * near)
					var p := line[i].lerp(line[i + 1], f) + o0.lerp(o1, f) * off
					var y := 0.0
					if off <= wide:                              # (it lies on the strip: its height is known)
						var k := from + mini(int(f * cuts), cuts - 1)
						var x := f * cuts - float(k - from)
						var m := lerpf(g[k * 3 + 1], g[k * 3 + 4], x)
						y = lerpf(lerpf(g[k * 3], g[k * 3 + 3], x), m, off / w1) if off < w1 else lerpf(m, lerpf(g[k * 3 + 2], g[k * 3 + 5], x), (off - w1) / (wide - w1))
					else:
						y = float(ground.call(p))
					var at := Vector3(p.x, y, p.y)
					if at.y < 0.25:
						continue
					if kind[1] == "":
						stones.append([at, rng.randf_range(float(F.size[0]), float(F.size[1]))])
					else:
						plants_at[kind[1]].append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.7, 1.35)), at - Vector3(0, 0.02, 0)))
						if per_m.has("twos") and rng.randf() < float(per_m.twos):       # V10: a smaller one beside it
							plants_at[kind[1]].append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.45, 0.8)), at + Vector3(rng.randf_range(-0.13, 0.13), -0.02, rng.randf_range(-0.13, 0.13))))
			from += cuts
			s += l
		if not mv.is_empty():
			var mine := mb._s("foot")
			var up := PackedVector3Array()
			up.resize(mv.size())
			up.fill(Vector3.UP)
			var white := PackedColorArray()
			white.resize(mv.size())
			white.fill(Color(light, light, light))
			mine.v.append_array(mv)
			mine.uv.append_array(mt)
			mine.n.append_array(up)
			mine.c.append_array(white)

	## V10 (26 Dec 2026, try 3): the same strip at a painted house, on places that are known already: nothing is asked of the ground anew. As wide as the soil there.
	func _along_given(line: PackedVector2Array, given: Array, rng: RandomNumberGenerator) -> void:
		var F: Dictionary = LaneStone.cfg.foot
		var mine := mb._s("foot")
		var white := Color(light, light, light)
		var tufts := float(per_m.tufts_per_m)
		var twos := float(per_m.twos)
		var s := 0.0
		for i in line.size() - 1:
			var l := line[i].distance_to(line[i + 1])
			var a: Array = given[i]
			var b: Array = given[i + 1]
			for h: int in [0, 2]:
				var low := minf(minf(a[h + 1], b[h + 1]), minf(a[h + 3], b[h + 3]))
				if maxf(maxf(a[h + 1], b[h + 1]), maxf(a[h + 3], b[h + 3])) - low > 0.7 or low < 0.25:      # over a step in the ground, or where the waves reach: none
					continue
				any = true
				var up0 := 0.035 if h == 0 else 0.03
				var A := Vector3(a[h].x, float(a[h + 1]) + up0, a[h].y)
				var B := Vector3(b[h].x, float(b[h + 1]) + up0, b[h].y)
				var C := Vector3(b[h + 2].x, float(b[h + 3]) + 0.03, b[h + 2].y)
				var D := Vector3(a[h + 2].x, float(a[h + 3]) + 0.03, a[h + 2].y)
				var w0 := 0.0 if h == 0 else MID
				var w1 := MID if h == 0 else 1.0
				var ta := Vector2(s, w0)
				var tb := Vector2(s + l, w0)
				var tc := Vector2(s + l, w1)
				var td := Vector2(s, w1)
				if (B - A).cross(C - A).y > 0.0:
					mine.v.append_array(PackedVector3Array([A, C, B, A, D, C]))
					mine.uv.append_array(PackedVector2Array([ta, tc, tb, ta, td, tc]))
				else:
					mine.v.append_array(PackedVector3Array([A, B, C, A, C, D]))
					mine.uv.append_array(PackedVector2Array([ta, tb, tc, ta, tc, td]))
				mine.n.append_array(PackedVector3Array([Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP]))
				mine.c.append_array(PackedColorArray([white, white, white, white, white, white]))
			var want := l * tufts
			for n in int(want) + (1 if rng.randf() < want - int(want) else 0):
				var f := rng.randf()
				var near := rng.randf()
				var out := lerpf(float(F.out[0]), 1.0, near * near)            # (a share of the strip's width here)
				var g := out / MID if out < MID else (out - MID) / (1.0 - MID)
				var h := 0 if out < MID else 2
				var p: Vector2 = (a[h] as Vector2).lerp(b[h], f).lerp((a[h + 2] as Vector2).lerp(b[h + 2], f), g)
				var y := lerpf(lerpf(a[h + 1], b[h + 1], f), lerpf(a[h + 3], b[h + 3], f), g)
				if y < 0.25:
					continue
				plants_at.tuft.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.7, 1.35)), Vector3(p.x, y - 0.02, p.y)))
				if rng.randf() < twos:                                     # a smaller one beside it
					plants_at.tuft.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.45, 0.8)), Vector3(p.x + rng.randf_range(-0.13, 0.13), y - 0.04, p.y + rng.randf_range(-0.13, 0.13))))
			s += l

	## No tufts and no loose stones on these floors (N14, N15: filled gaps).
	func keep_off(floors: Array) -> void:
		if floors.is_empty():
			return
		var free := func(p: Vector3) -> bool: return not floors.any(func(F): return Geometry2D.is_point_in_polygon(Vector2(p.x, p.z), F))
		stones = stones.filter(func(e): return free.call(e[0]))
		for kind in plants_at:
			plants_at[kind] = plants_at[kind].filter(func(t: Transform3D): return free.call(t.origin))

	func commit(parent: Node3D, sw: StoneWall, tint: Color, off := Vector3.ZERO) -> void:
		var n := 0
		for e in stones:
			n += 1
			sw.loose(e[0], e[1], tint, 9000 + n)
		if any:
			var mi := MeshInstance3D.new()
			mi.name = "WallFoot"
			mi.mesh = mb.commit({"foot": LaneStone.foot_material()})
			mi.position = -off
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			parent.add_child(mi)
		if LaneStone.plants.is_empty():
			return
		for kind in plants_at:
			var cells := {}
			for t: Transform3D in plants_at[kind]:
				var k := Vector2i(floori(t.origin.x / 32.0), floori(t.origin.z / 32.0))
				if not cells.has(k):
					cells[k] = []
				cells[k].append(t)
			for k: Vector2i in cells:
				var mid := Vector3((k.x + 0.5) * 32.0, cells[k][0].origin.y, (k.y + 0.5) * 32.0)
				var mm := MultiMesh.new()
				mm.transform_format = MultiMesh.TRANSFORM_3D
				mm.use_colors = true
				mm.mesh = LaneStone.plants[kind][absi(k.x + k.y) % LaneStone.plants[kind].size()]
				mm.instance_count = cells[k].size()
				for i in cells[k].size():
					var t: Transform3D = cells[k][i]
					t.origin -= mid
					mm.set_instance_transform(i, t)
					mm.set_instance_color(i, Color.WHITE)
				var mi := MultiMeshInstance3D.new()
				mi.name = "WallFootPlants"
				mi.multimesh = mm
				mi.material_override = LaneStone.plants.mat
				mi.position = mid - off
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				Quality.reach(mi, &"small", float(LaneStone.cfg.foot.range))      # GS1
				parent.add_child(mi)
