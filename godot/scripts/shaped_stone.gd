extends RefCounted
## ST2 (29 Dec 2026): stairs in the shape the player picked, in stone: any row of strips (steps and landings) as scripts/stair_shape.gd gives them, with open sides, low stone walls or an
## iron rail. Drawing only. The stones are those of all public steps (scripts/flight_stone.gd; data/piazza_look.json `steps`), the rail is that of the houses' outside stairs
## (scripts/door_steps_view.gd, data/door_steps.json `rail`).

const MeetStone := preload("res://scripts/meet_stone.gd")
const StepLaying := preload("res://scripts/step_laying.gd")
const Shape := preload("res://scripts/stair_shape.gd")
const Meets := preload("res://scripts/meets.gd")
const Extras := preload("res://scripts/stair_extras_view.gd")


static func _v(p: Vector2, y: float) -> Vector3:
	return Vector3(p.x, y, p.y)


## works (ST1): it is still being built: the very same stones, each with its turn.
static func draw(root: Node3D, F: Dictionary, land: Callable, tint: Color, tread_mat: Material, works: StepLaying = null) -> void:
	if F.has("round"):                                             # ST3
		load("res://scripts/round_stone.gd").draw(root, F, land, tint, tread_mat, works)
		return
	StoneWall.ready()
	var PS: Dictionary = StoneWall.cfg.steps
	var mb := MeshBuilder.new()
	var col := Color(0.9, 0.88, 0.85)
	var back := StoneWall.backing() if works == null else works.core()
	var sw := StoneWall.new(hash([(F.top as Vector2).snapped(Vector2(0.01, 0.01)), "own steps"]))
	if works != null:
		sw.lay = works
	var P: Array = F.parts
	for i in P.size():
		var p: Dictionary = P[i]
		var way: Vector2 = p.way
		var side := way.orthogonal() * float(p.half)
		var a: Vector2 = p.top
		var y := float(p.y) + 0.05
		if p.n == 0:                                                  # a landing
			var b := a + way * float(p.long)
			if works != null:
				mb.num = works.key(_v(a.lerp(b, 0.5), y), QuayLaying.PAVING)
			var a_ := a - way * (0.45 if i == 0 else 0.0)                # (over the edge stones that stood there)
			mb.quad("tread", _v(a_ - side, y - 0.004), _v(b - side, y - 0.004), _v(b + side, y - 0.004), _v(a_ + side, y - 0.004), Vector3.UP, col)
			continue
		var tread := float(p.long) / int(p.n)
		var rise := (float(p.y) - float(p.low)) / int(p.n)
		if i == 0:                                                   # the floor goes up to the first row
			if works != null:
				mb.num = works.key(_v(a, y), QuayLaying.PAVING)
			mb.quad("tread", _v(a - side, y - 0.004), _v(a + side, y - 0.004), _v(a + side - way * 0.45, y - 0.004), _v(a - side - way * 0.45, y - 0.004), Vector3.UP, col)
		for j in int(p.n):
			var c := a + way * tread * j
			var d := c + way * tread
			var h := y - (j + 1) * rise
			if works != null:
				mb.num = works.key(_v(d, h), QuayLaying.PAVING)
			mb.quad("core", _v(c - side, h + rise), _v(c + side, h + rise), _v(c + side, h - 0.2), _v(c - side, h - 0.2), _v(way, 0.0), back)
			mb.quad("tread", _v(d - side, h), _v(d + side, h), _v(c + side, h), _v(c - side, h), Vector3.UP, col)
			sw.what = QuayLaying.PAVING
			sw.row(c - side, c + side, h + rise + float(PS.block_lift), way, tint, float(PS.block_depth), rise + float(PS.block_lift) + float(PS.sink), PS.block_length, [PS.uneven_depth, PS.uneven_level], i * 40 + j, float(PS.block_proud))
	var sides := str(F.shape.sides)
	var W: Dictionary = Shape.cfg().wall
	for s: Dictionary in F.sides:
		_side(sw, mb, s, "open" if not s.free else sides, W, PS, land, tint, back, works, F.has("arch") and Extras.X.Arch.feet(F.arch, 0.15).any(func(q): return Geometry2D.is_point_in_polygon(s.pts[0][0], q)))
		if sides == "rail" and s.free:
			_rail(root, s, works, float(PS.cheek_rise))
	var core := StandardMaterial3D.new()
	core.vertex_color_use_as_albedo = true
	core.roughness = 1.0
	core.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mi := MeshInstance3D.new()
	mi.name = "Treads"
	mi.mesh = mb.commit({"tread": tread_mat, "core": core} if works == null else {"tread": works.material(tread_mat), "core": works.material(core)})
	root.add_child(mi)
	sw.commit(root)
	Extras.draw(root, F, land, tint, works)                       # ST4


## One side: a wall from the ground up to just over the steps, or up to where a hand lies, with a block at its corners and its foot.
static func _side(sw: StoneWall, mb: MeshBuilder, s: Dictionary, kind: String, W: Dictionary, PS: Dictionary, land: Callable, tint: Color, back: Color, works: StepLaying, no_head := false) -> void:       # (no_head, ST4: its first block would stand in a side of the arch)
	var high: float = float(W.high) if kind == "wall" else float(PS.cheek_rise)
	var thick: float = float(W.thick) if kind == "wall" else float(PS.cheek_cap_depth)
	if works == null and kind == "wall":                          # (under a sloping cap wedges of it are seen, as wide as a hand: stone in the shade, not brown mortar)
		back = tint * Color(0.62, 0.58, 0.53)
	var pts: Array = s.pts
	for i in pts.size() - 1:
		var a: Vector2 = pts[i][0]
		var b: Vector2 = pts[i + 1][0]
		var ya := float(pts[i][1]) + 0.05
		var yb := float(pts[i + 1][1]) + 0.05
		var o: Vector2 = s.os[i]
		var n := maxi(1, ceili(a.distance_to(b) / 0.34))
		var line := PackedVector2Array()
		var inner := PackedVector2Array()
		var bot := PackedFloat32Array()
		var top := PackedFloat32Array()
		var floor_ := PackedFloat32Array()
		for k in n + 1:
			var p := a.lerp(b, float(k) / n)
			var y := lerpf(ya, yb, float(k) / n)
			line.append(p)
			inner.append(p - o * thick)
			var hill: float = land.call(p + o * 0.12) + 0.08
			top.append(hill if hill > y + high and hill < y + high + 0.6 else y + high)      # (where the hill stands a little higher than the steps it holds the hill; more than that is the wall they stand by)
			floor_.append(y - 0.24)
			bot.append(minf(land.call(p) - 0.4, y - 0.35))
		var face := _face(a, b, o)
		sw.what = QuayLaying.WALL
		sw.wall(line, bot, top, face, tint, true, thick + 0.04, Callable(), 0.5)
		if kind == "wall":
			sw.wall(inner, floor_, top, -face, tint, false, 0.0, Callable(), 0.3)
		for k in n:                                                    # what is solid behind the stones
			if works != null:
				mb.num = works.key(_v(line[k + 1], top[k + 1] - high), QuayLaying.FILL)
			mb.quad("core", _v(line[k], bot[k]), _v(line[k + 1], bot[k + 1]), _v(line[k + 1], top[k + 1] - 0.03), _v(line[k], top[k] - 0.03), _v(o, 0.0), back)
			if kind == "wall":
				mb.quad("core", _v(inner[k], floor_[k]), _v(inner[k + 1], floor_[k + 1]), _v(inner[k + 1], top[k + 1] - 0.03), _v(inner[k], top[k] - 0.03), _v(-o, 0.0), back)
	var post := high + (float(W.posts) if kind == "wall" else 0.0)
	for i in pts.size():
		var p: Vector2 = pts[i][0]
		var y := float(pts[i][1]) + 0.05
		if i == pts.size() - 1:                                       # it ends in one block at the foot, or against the corner of what comes next
			_post(sw, p - (s.os[-1] as Vector2) * thick * 0.5, (pts[i][0] - pts[i - 1][0] as Vector2).normalized(), land.call(p), y + post, tint)
		elif i > 0 and absf((s.os[i - 1] as Vector2).dot(s.os[i])) < 0.5:
			_post(sw, p - ((s.os[i - 1] as Vector2) + (s.os[i] as Vector2)) * thick * 0.5, s.os[i], land.call(p), y + post, tint)
		elif i == 0 and kind == "wall" and not no_head:
			_post(sw, p - (s.os[0] as Vector2) * thick * 0.5 + (pts[1][0] - p as Vector2).normalized() * 0.2, (pts[1][0] - p as Vector2).normalized(), minf(land.call(p), y), y + post, tint)


## A block of stone with its middle at p.
static func _post(sw: StoneWall, p: Vector2, along: Vector2, y0: float, y1: float, tint: Color) -> void:
	Meets.ready()
	MeetStone.block(sw, p, along, y0, y1, tint, -along * (float(Meets.cfg.block[0]) * 0.5 - 0.02))


## Which face of StoneWall.wall shows to the side `o`.
static func _face(a: Vector2, b: Vector2, o: Vector2) -> float:
	var along := b - a
	return -signf(Vector2(-along.y, along.x).dot(o))


## The iron rail: an upper and a lower bar, thin uprights, a thicker post at its ends and corners, standing in the cap stones. In pieces while it is being built, so that it comes a piece at a time.
static func _rail(root: Node3D, s: Dictionary, works: StepLaying, over: float) -> void:
	DoorSteps.ready()
	var C: Dictionary = Shape.cfg().rail
	var line := []
	var pts: Array = s.pts
	for i in pts.size():
		var a: Vector2 = s.os[maxi(0, i - 1)]
		var b: Vector2 = s.os[mini(i, s.os.size() - 1)]
		var in_ := a if a.dot(b) > 0.5 else a + b
		line.append(_v((pts[i][0] as Vector2) - in_ * float(C["in"]), float(pts[i][1]) + 0.05 + over))
	_bars(root, line, works)


## ST3: the same rail round a spiral. L = [[spot, height of the floor there, the way out], ...].
static func round_rail(root: Node3D, L: Array, works: StepLaying) -> void:
	DoorSteps.ready()
	_bars(root, L.map(func(e): return _v((e[0] as Vector2) - (e[2] as Vector2) * 0.07, float(e[1]) + 0.05)), works, true)


## soft: a rail that bends all the way, with a thick post only at its two ends and, on the landing, at the corner.
static func _bars(root: Node3D, line: Array, works: StepLaying, soft := false) -> void:
	var up := Vector3.UP
	var R: Dictionary = DoorSteps.cfg.rail
	var C: Dictionary = Shape.cfg().rail
	var bars := []
	var bar := func(a: Vector3, b: Vector3, thick: float) -> void:
		var way := b - a
		var long := way.length()
		way /= maxf(long, 0.001)
		var x := way.cross(up if absf(way.y) < 0.9 else Vector3.RIGHT).normalized()
		bars.append(Transform3D(Basis(x * thick, way.cross(x) * thick, way * long), (a + b) * 0.5))
	var hang := func(at: Vector3) -> void:
		if bars.is_empty():
			return
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = DoorStepsView.bar_mesh()
		mm.instance_count = bars.size()
		for k in bars.size():
			var t: Transform3D = bars[k]
			t.origin -= at
			mm.set_instance_transform(k, t)
			mm.set_instance_color(k, Color.WHITE)
		var mi := MultiMeshInstance3D.new()
		mi.name = "Rail"
		mi.multimesh = mm
		mi.material_override = DoorStepsView.iron()
		mi.position = at
		root.add_child(mi)
		if works != null:
			QuayLaying.at_turn(mi, minf(0.985, works.turn(at, QuayLaying.CAP) + 0.02))
		bars.clear()
	for i in line.size() - 1:
		var a: Vector3 = line[i]
		var b: Vector3 = line[i + 1]
		var cut := maxi(1, roundi(a.distance_to(b) / float(C.piece))) if works != null else 1
		var n := maxi(1 if soft else 2, int(a.distance_to(b) / float(R.bar_every)))
		for c in cut:
			var a1 := a.lerp(b, float(c) / cut)
			var b1 := a.lerp(b, float(c + 1) / cut)
			bar.call(a1 + up * float(R.top), b1 + up * float(R.top), float(R.top_thick))
			bar.call(a1 + up * float(R.low), b1 + up * float(R.low), float(R.low_thick))
			for j in n + 1:
				if j == 0 and i > 0 or not (float(j) / n >= float(c) / cut and (float(j) / n < float(c + 1) / cut or c == cut - 1)):
					continue
				var q := a.lerp(b, float(j) / n)
				bar.call(q - up * 0.05, q + up * float(R.top), float(R.post_thick) if (j == 0 or j == n) and (not soft or line.size() == 3 or i == 0 and j == 0 or i == line.size() - 2 and j == n) else float(R.bar_thick))
			if works != null:
				hang.call(a1.lerp(b1, 0.5))
	if works == null:
		hang.call(line[line.size() / 2])


## ... and as the green (or red) plan of it: every step, the landings, the sides as they will be.
static func ghost(mb: MeshBuilder, F: Dictionary, c: Color, dark: Color, rim: Color, up: float, f: PlotField) -> void:
	if F.has("round"):                                             # ST3
		load("res://scripts/round_stone.gd").ghost(mb, F, c, dark, rim, up, f)
		return
	for p: Dictionary in F.parts:
		var way: Vector2 = p.way
		var side := way.orthogonal() * float(p.half)
		var m := maxi(1, int(p.n))
		var rise := (float(p.y) - float(p.low)) / m
		for i in m:
			var a: Vector2 = (p.top as Vector2) + way * float(p.long) * i / m
			var b: Vector2 = (p.top as Vector2) + way * float(p.long) * (i + 1) / m
			var y := float(p.y) - (i + 1) * rise + up
			if p.n > 0:
				mb.quad("preview", _v(a - side, y + rise), _v(a + side, y + rise), _v(a + side, y), _v(a - side, y), _v(way, 0.0), dark)
			mb.quad("preview", _v(a - side, y), _v(a + side, y), _v(b + side, y), _v(b - side, y), Vector3.UP, c)
	var high := {"open": 0.0, "wall": float(Shape.cfg().wall.high), "rail": 0.88}[str(F.shape.sides)] as float
	for s: Dictionary in F.sides:
		var line := []
		var ys := []
		for i in s.pts.size():
			line.append(s.pts[i][0])
			ys.append(float(s.pts[i][1]) + (high if s.free else 0.0))
			if i == 0:
				continue
			var a: Vector2 = s.pts[i - 1][0]
			var b: Vector2 = s.pts[i][0]
			var n := maxi(1, ceili(a.distance_to(b) / 0.4))
			for k in n:
				var q0 := a.lerp(b, float(k) / n)
				var q1 := a.lerp(b, float(k + 1) / n)
				var y0 := lerpf(s.pts[i - 1][1], s.pts[i][1], float(k) / n) + up
				var y1 := lerpf(s.pts[i - 1][1], s.pts[i][1], float(k + 1) / n) + up
				var t := high if str(F.shape.sides) == "wall" and s.free else 0.0
				mb.quad("preview", _v(q0, y0 + t), _v(q1, y1 + t), _v(q1, minf(y1, PlotField.height_raw(q1.x, q1.y))), _v(q0, minf(y0, PlotField.height_raw(q0.x, q0.y))), _v(s.os[i - 1], 0.0), dark)
		if str(F.shape.sides) == "rail" and s.free:                  # the posts of the rail, so that one sees it is one
			for i in s.pts.size() - 1:
				var a: Vector2 = s.pts[i][0]
				var b: Vector2 = s.pts[i + 1][0]
				var n := maxi(1, roundi(a.distance_to(b) / 0.8))
				for k in n + 1:
					var q := a.lerp(b, float(k) / n)
					var y := lerpf(s.pts[i][1], s.pts[i + 1][1], float(k) / n) + up
					var d := (b - a).normalized() * 0.03
					mb.quad("preview", _v(q - d, y), _v(q + d, y), _v(q + d, y + high), _v(q - d, y + high), _v(s.os[i], 0.0), rim)
		f.ramps()._line_marks(mb, line, ys, rim)
	var foot := Shape.foot(F)
	var sd := (foot[1] as Vector2).orthogonal() * float(F.half)
	f.ramps()._line_marks(mb, [foot[0] + sd, foot[0] - sd], [F.low, F.low], rim)
	Extras.ghost(mb, F, c, dark, f.quays().land_y)                # ST4
