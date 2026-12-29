extends RefCounted
## A flight of public steps in stone. The stones are those of a piazza's steps (PL2, KA3; they stood in PlotField._pad_stones until N5 needed them for the
## stairs the player places on a road or a terrace too: one kind of steps, one place where it is made). Drawing only. Numbers: data/stone.json `steps`.

const Meets := preload("res://scripts/meets.gd")
const MeetStone := preload("res://scripts/meet_stone.gd")
const StepLaying := preload("res://scripts/step_laying.gd")
const ShapedStone := preload("res://scripts/shaped_stone.gd")


## A row of block stones along each step's front edge, and a stone side to the left and right, which ends in a block at the foot. y = the floor at the head;
## land = Callable(spot) -> the ground; rim = the edge it leaves, as a ring (may be empty).
static func stones(sw: StoneWall, head: Vector2, out: Vector2, steps: int, y: float, rise: float, tread: float, half: float, tint: Color, key: int, land: Callable, rim := PackedVector2Array()) -> void:
	var PS: Dictionary = StoneWall.cfg.steps
	var side := Vector2(-out.y, out.x) * half
	for j in steps:
		var edge := head + out * (j * tread)
		sw.what = QuayLaying.PAVING                                  # (ST1: its turn, where the stones are laid one by one)
		sw.row(edge - side, edge + side, y - j * rise + float(PS.block_lift), out, tint, float(PS.block_depth), rise + float(PS.block_lift) + float(PS.sink), PS.block_length, [PS.uneven_depth, PS.uneven_level], key + j, float(PS.block_proud))
	sw.what = QuayLaying.WALL
	for sd: float in [-1.0, 1.0]:
		var line := PackedVector2Array()
		var bot := PackedFloat32Array()
		var top := PackedFloat32Array()
		for j in steps + 1:
			var p: Vector2 = head + out * (j * tread) + side * sd
			line.append(p)
			top.append(y - j * rise + float(PS.cheek_rise))
			bot.append(minf(land.call(p) - 0.4, y - 0.05 - j * rise - 0.3))
		if not rim.is_empty():
			var back := Meets.on_ring(rim, line[0], out)              # KA3: where the edge runs aslant this side begins further back, on the block at the corner
			if steps > 0 and (line[0] - back).dot(out) > 0.08 and back.distance_to(line[0]) < 1.3 and absf((line[0] - back).cross(out)) < 0.05:
				line.insert(0, back)
				top.insert(0, top[0])
				bot.insert(0, bot[0])
		sw.wall(line, bot, top, -sd, tint, true, float(PS.cheek_cap_depth), Callable(), 0.5)
		if steps > 0:                                                 # KA3: it ends in one block at the foot
			MeetStone.block(sw, line[-1], out, land.call(line[-1]), top[-1], tint, -side.normalized() * sd * float(PS.cheek_cap_depth) * 0.4)


## N5: a whole flight by itself, from a road or a terrace: the stones, and the cobbled treads behind them. F as StairsTool._down gives it.
## works (ST1): it is still being built: the very same stones, each with its turn.
static func draw(root: Node3D, F: Dictionary, land: Callable, tint: Color, tread_mat: Material, works: StepLaying = null) -> void:
	LaneStone.ready()
	if F.has("parts"):                                             # ST2: the shapes he picks
		ShapedStone.draw(root, F, land, tint, tread_mat, works)
		return
	var way: Vector2 = F.way
	var n := int(F.n)
	var tread := float(F.long) / n
	var y := float(F.y) + 0.05
	var rise := (float(F.y) - float(F.low)) / n
	var side := Vector2(-way.y, way.x) * float(F.half)
	var up := func(p: Vector2, h: float) -> Vector3: return Vector3(p.x, h, p.y)
	var mb := MeshBuilder.new()
	var col := Color(0.9, 0.88, 0.85)
	var back := StoneWall.backing() if works == null else works.core()
	for i in n:
		var a: Vector2 = (F.top as Vector2) + way * tread * i
		var b := a + way * tread
		var h := y - (i + 1) * rise
		if works != null:
			mb.num = works.key(up.call(b, h), QuayLaying.PAVING)
		mb.quad("core", up.call(a - side, h + rise), up.call(a + side, h + rise), up.call(a + side, h - 0.2), up.call(a - side, h - 0.2), Vector3(way.x, 0, way.y), back)
		mb.quad("tread", up.call(b - side, h), up.call(b + side, h), up.call(a + side, h), up.call(a - side, h), Vector3.UP, col)
		for sd: float in [-1.0, 1.0]:
			var g: float = minf(land.call(b + side * sd), h) - 0.4
			if works != null:
				mb.num = works.key(up.call(b + side * sd, h), QuayLaying.FILL)
			mb.quad("core", up.call(a + side * sd, g), up.call(b + side * sd, g), up.call(b + side * sd, h), up.call(a + side * sd, h + rise), Vector3(side.x, 0, side.y).normalized() * sd, back)
	var t0: Vector2 = F.top                                         # the floor goes up to the first row: over the edge stones that stood there
	var sw := StoneWall.new(hash([(F.top as Vector2).snapped(Vector2(0.01, 0.01)), "own steps"]))
	if works != null:
		sw.lay = works
		mb.num = works.key(up.call(t0, y), QuayLaying.PAVING)
	if F.has("land"):                                              # its landing: a block of stone against the wall, its floor in cobbles, a side out to the front and one at its end
		var o: Vector2 = F.land.out
		var deep := float(F.half) * 2.0
		var c := [t0 - way * deep - o * float(F.half), t0 - o * float(F.half), t0 + o * float(F.half), t0 - way * deep + o * float(F.half)]
		mb.quad("tread", up.call(c[0] - o * 0.45, y - 0.004), up.call(c[1] - o * 0.45, y - 0.004), up.call(c[2], y - 0.004), up.call(c[3], y - 0.004), Vector3.UP, col)
		var PS: Dictionary = StoneWall.cfg.steps
		if works != null:
			mb.num = works.key(up.call((c[1] as Vector2).lerp(c[3], 0.5), y), QuayLaying.FILL)
		for e: Array in [[c[3], c[2], o], [c[0], c[3], -way]]:
			var along := ((e[1] as Vector2) - (e[0] as Vector2)).normalized()
			var line := PackedVector2Array([e[0], (e[0] as Vector2).lerp(e[1], 0.5), e[1]])
			var bot := PackedFloat32Array()
			for p in line:
				bot.append(minf(land.call(p), y) - 0.4)
			var lid := y + float(PS.cheek_rise)
			sw.wall(line, bot, PackedFloat32Array([lid, lid, lid]), -signf(Vector2(-along.y, along.x).dot(e[2])), tint, true, float(PS.cheek_cap_depth), Callable(), 0.5)
			mb.quad("core", up.call(e[0], bot[0]), up.call(e[1], bot[2]), up.call(e[1], y), up.call(e[0], y), Vector3(e[2].x, 0, e[2].y), back)
		MeetStone.block(sw, c[3], -way, land.call(c[3]), y + float(PS.cheek_rise), tint)
	else:
		mb.quad("tread", up.call(t0 - side, y - 0.004), up.call(t0 + side, y - 0.004), up.call(t0 + side - way * 0.45, y - 0.004), up.call(t0 - side - way * 0.45, y - 0.004), Vector3.UP, col)
	var core := StandardMaterial3D.new()
	core.vertex_color_use_as_albedo = true
	core.roughness = 1.0
	core.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mi := MeshInstance3D.new()
	mi.name = "Treads"
	mi.mesh = mb.commit({"tread": tread_mat, "core": core} if works == null else {"tread": works.material(tread_mat), "core": works.material(core)})
	root.add_child(mi)
	stones(sw, F.top, way, n, y, rise, tread, float(F.half), tint, 0, land)
	sw.commit(root)
