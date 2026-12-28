class_name StandView
## N26 (28 Dec 2026): draws what a placed building on a slope stands on (scripts/stands.gd): the paving round it, the terrace's walls down to the ground, the low walls that hold
## the cut hill back, and the steps or the opening of the way in. All of the island's own stone, with the pieces piazzas and quays are built of (StoneWall).


## The edge all round, in the order of its outline, with a point every so often and at both ends of the way in's opening: [points, the ground at each, what stands on the piece
## after each: 1 = a wall down, 2 = a wall up to the hill, 5 = open].
static func rim(s: Dictionary, land: Callable) -> Array:
	var T: Dictionary = s.own_stand
	var W: Dictionary = T.way
	var C: Dictionary = Stands.cfg.wall
	var pts := PackedVector2Array()
	var kinds := PackedInt32Array()
	for k in 4:
		var a: Vector2 = T.poly[k]
		var b: Vector2 = T.poly[(k + 1) % 4]
		var L := a.distance_to(b)
		var way := (b - a) / L
		var stops := [0.0, L]
		var gate := Vector2(-1.0, -1.0)
		if not W.is_empty() and int(W.edge) == k:
			var half := (float(Stands.cfg.gate) if int(W.n) == 0 else float(Stands.cfg.steps.wide)) * 0.5
			var m := (W.at as Vector2).distance_to(a)
			gate = Vector2(maxf(0.0, m - half), minf(L, m + half))
			stops.append_array([gate.x, gate.y])
		stops.sort()
		for i in stops.size() - 1:
			var len: float = stops[i + 1] - stops[i]
			if len < 0.02:
				continue
			var open: bool = stops[i] >= gate.x - 0.001 and stops[i + 1] <= gate.y + 0.001
			var n := 1 if open else maxi(1, roundi(len / float(C.step)))
			for j in n:
				pts.append(a + way * (stops[i] + len * j / n))
				kinds.append(5 if open else 0)
	var g := PackedFloat32Array()
	var mid: Vector2 = s.at
	for p in pts:
		g.append(land.call(p + (p - mid).normalized() * 0.12))
	for i in pts.size():
		if kinds[i] == 0:
			kinds[i] = 2 if (g[i] + g[(i + 1) % pts.size()]) * 0.5 > float(T.y) + 0.1 else 1
	return [pts, g, kinds]


## The stretches of the edge that `want` picks, each a list of corner numbers.
static func _runs(kinds: PackedInt32Array, want: Array) -> Array:
	var n := kinds.size()
	var start := 0
	for k in n:
		if not kinds[k] in want:
			start = k
			break
	var out := []
	var cur := []
	for j in n:
		var k := (start + j) % n
		if kinds[k] in want:
			if cur.is_empty():
				cur.append(k)
			cur.append((k + 1) % n)
		elif not cur.is_empty():
			out.append(cur)
			cur = []
	if not cur.is_empty():
		out.append(cur)
	return out


static var kept := {}                      # where it stands -> [what it was made for, its pieces]: a redraw that changes nothing about it lays no stones again
const ASPECTS: Array[StringName] = [&"name", &"position", &"material_override", &"cast_shadow", &"visibility_range_end", &"visibility_range_end_margin", &"visibility_range_fade_mode", &"extra_cull_margin", &"layers"]


## The pieces of `hold` written down, to be put up again later without working them out.
static func _keep(hold: Node3D) -> Array:
	var out := []
	for c in hold.get_children():
		var many := c is MultiMeshInstance3D
		out.append([many, c.multimesh if many else c.mesh, ASPECTS.map(func(a: StringName) -> Variant: return c.get(a))])
	return out


static func _again(hold: Node3D, pieces: Array) -> void:
	for p in pieces:
		var c: GeometryInstance3D
		if p[0]:
			c = MultiMeshInstance3D.new()
			c.multimesh = p[1]
		else:
			c = MeshInstance3D.new()
			c.mesh = p[1]
		for i in ASPECTS.size():
			c.set(ASPECTS[i], p[2][i])
		hold.add_child(c)


static func draw(f, root: Node3D, s: Dictionary) -> void:
	StoneWall.ready()
	LaneStone.ready()
	var T: Dictionary = s.own_stand
	var y := float(T.y)
	var at: Vector2 = s.at
	var off := Vector3(at.x, y, at.y)
	var hold := Node3D.new()                                   # (the building is turned to its lane; the stones lie as they are on the map)
	hold.name = "Stand"
	hold.top_level = true
	hold.position = off
	root.add_child(hold)
	var land: Callable = f._land_before(at, float((T.poly[0] as Vector2).distance_to(at)))
	var R := rim(s, land)
	var pts: PackedVector2Array = R[0]
	var g: PackedFloat32Array = R[1]
	var kinds: PackedInt32Array = R[2]
	var foots := []                                             # (the ground its steps or its opening come down to)
	if not (T.way as Dictionary).is_empty():
		for k in 5:
			foots.append(land.call((T.way.at as Vector2) + (T.way.out as Vector2) * k * 0.6))
	var key := hash([T, R, foots, Stands.frame(s), StoneWall.style, LaneStone.plants.size(), f.get_instance_id()])
	if kept.has(at) and kept[at][0] == key:
		_again(hold, kept[at][1])
		return
	if kept.size() > Levelling.stands.size() * 2 + 8:           # (those that were taken away)
		kept = {}
	var C: Dictionary = Stands.cfg.wall
	var back := StoneWall.backing()
	var pm := MeshBuilder.new()
	var flat := func(mat: String, q: Array, yy: Array, col: Color) -> void:
		var v := []
		for i in 4:
			v.append(Vector3(q[i].x, yy[i], q[i].y) - off)
		pm.quad(mat, v[0], v[1], v[2], v[3], Vector3.UP, col)
		pm.quad(mat, v[3], v[2], v[1], v[0], Vector3.UP, col)
	var up := func(a: Vector2, b: Vector2, a0: float, b0: float, a1: float, b1: float, out: Vector2) -> void:   # what lies behind the stones
		var n := Vector3(out.x, 0, out.y)
		pm.quad("rubble", Vector3(a.x, a0, a.y) - off, Vector3(b.x, b0, b.y) - off, Vector3(b.x, b1, b.y) - off, Vector3(a.x, a1, a.y) - off, n, back)
		pm.quad("rubble", Vector3(a.x, a1, a.y) - off, Vector3(b.x, b1, b.y) - off, Vector3(b.x, b0, b.y) - off, Vector3(a.x, a0, a.y) - off, -n, back)
	# the paving: four pieces round the building, and a floor a little lower under it, where the hill is cut away
	var F := Stands.frame(s)
	var inner := Stands._ring(at, F, [-0.2, -0.2, -0.2, -0.2])
	var pale := Color(0.88, 0.86, 0.83)
	var four := [y, y, y, y]
	for k in 4:
		flat.call("paving", [T.poly[k], T.poly[(k + 1) % 4], inner[(k + 1) % 4], inner[k]], four, pale)
	flat.call("rubble", Array(inner), [y - 0.05, y - 0.05, y - 0.05, y - 0.05], back)
	# the walls
	var sw := StoneWall.new(hash([snappedf(at.x, 0.01), snappedf(at.y, 0.01), "stand"]))
	sw.datum = y
	sw.by_place = true
	var tint := StoneWall.tint(Origins.colour(Origins.of_island(f.isle_name(at))))
	var foot := LaneStone.Foot.new(land)
	var n := pts.size()
	for run in _runs(kinds, [1]):
		var line := PackedVector2Array()
		var bot := PackedFloat32Array()
		var top := PackedFloat32Array()
		for k in run:
			line.append(pts[k])
			bot.append(minf(g[k], y) - float(C.under))
			top.append(y)
		sw.wall(line, bot, top, 1.0, tint, false)
		sw.caps(line, top, 1.0, tint)
		foot.along(line, 1.0)
	for run in _runs(kinds, [2]):
		var line := PackedVector2Array()
		var bot := PackedFloat32Array()
		var top := PackedFloat32Array()
		for k in run:
			line.append(pts[k])
			bot.append(y)
			top.append(maxf(g[k], y) + float(C.over))
		sw.wall(line, bot, top, -1.0, tint, true, float(C.cap), Callable(), 0.4)
	for k in n:
		var a := pts[k]
		var b := pts[(k + 1) % n]
		var ga := g[k]
		var gb := g[(k + 1) % n]
		var out := (a - b).orthogonal().normalized()
		if (a - at).dot(out) < 0.0:
			out = -out
		if kinds[k] == 2:
			up.call(a, b, y, y, maxf(ga, y) + float(C.over) - 0.04, maxf(gb, y) + float(C.over) - 0.04, -out)
			var o := out * (float(Stands.cfg.behind) + 0.2)              # (the edge of the cut lies under this)
			flat.call("rubble", [a, b, b + o, a + o], [maxf(ga, y) + float(C.over) - 0.05, maxf(gb, y) + float(C.over) - 0.05, maxf(land.call(b + o), y) - 0.02, maxf(land.call(a + o), y) - 0.02], back)
		elif y - minf(ga, gb) > 0.02:
			up.call(a, b, ga - float(C.under), gb - float(C.under), y - 0.02, y - 0.02, out)
	if not (T.way as Dictionary).is_empty():
		_way(s, sw, tint, land, flat)
	foot.commit(hold, sw, tint, off)
	sw.commit(hold, off)
	var mi := MeshInstance3D.new()
	mi.name = "Paving"
	mi.mesh = pm.commit({"paving": f._floor_mat(int(Quay.cfg.look.paving_level), true, "", false, s), "rubble": f.mats.get("rubble", f.mats.get("stone", f.flat_mat))})
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hold.add_child(mi)
	kept[at] = [key, _keep(hold)]


## The steps, or the paving that goes on a little way over the ground where one comes in level.
static func _way(s: Dictionary, sw: StoneWall, tint: Color, land: Callable, flat: Callable) -> void:
	var W: Dictionary = s.own_stand.way
	var y := float(s.own_stand.y)
	var S: Dictionary = Stands.cfg.steps
	var out: Vector2 = W.out
	if int(W.n) == 0:
		var side := out.orthogonal() * float(Stands.cfg.gate) * 0.5
		var far := out * 0.55
		var a: Vector2 = W.at - side - out * 0.02
		var b: Vector2 = W.at + side - out * 0.02
		flat.call("paving", [a, b, b + far, a + far], [y, y, minf(land.call(b + far), y + 0.3) + 0.012, minf(land.call(a + far), y + 0.3) + 0.012], Color(0.86, 0.84, 0.8))
		return
	var into := str(W.kind) == "into"
	var d := -out if into else out                               # the way down
	var side := d.orthogonal() * float(S.wide) * 0.5
	var head := float(W.y)
	var floor_at := func(p: Vector2) -> float: return y if into else float(land.call(p))
	for i in range(1, int(W.n) + 1):
		var b: Vector2 = W.at + d * (i - 1) * float(S.tread)
		sw.step(b + d * float(S.tread), side.normalized(), b, side.normalized(), float(S.wide) * 0.5, head - i * float(S.rise), float(S.rise), tint, LaneStone.cfg.stairs, i)
	var PS: Dictionary = StoneWall.cfg.steps
	for sd: float in [-1.0, 1.0]:
		var line := PackedVector2Array()
		var bot := PackedFloat32Array()
		var top := PackedFloat32Array()
		for j in int(W.n) + 1:
			var p: Vector2 = W.at + d * (j * float(S.tread)) + side * sd
			line.append(p)
			top.append(head - j * float(S.rise) + float(PS.cheek_rise))
			bot.append(minf(floor_at.call(p) - 0.4, head - j * float(S.rise) - 0.3))
		sw.wall(line, bot, top, -sd, tint, true, float(PS.cheek_cap_depth), Callable(), 0.5)


## Before the click: the terrace at its height, its walls down to the ground, the walls up to the cut hill, and the way in.
static func ghost(mb: MeshBuilder, s: Dictionary, ok: bool, no: Color) -> void:
	var T: Dictionary = s.own_stand
	var y := float(T.y) + 0.04
	var land := func(p: Vector2) -> float: return PlotField.height(p.x, p.y)
	var G: Dictionary = Stands.cfg.ghost
	var col := func(k: String) -> Color:
		var c: Array = G[k]
		return Color(c[0], c[1], c[2], c[3]) if ok else Color(no.r, no.g, no.b, c[3])
	var two := func(a: Vector3, b: Vector3, c: Vector3, d: Vector3, cc: Color) -> void:
		mb.quad("ghost", a, b, c, d, Vector3.UP, cc)
		mb.quad("ghost", d, c, b, a, Vector3.UP, cc)
	var p: PackedVector2Array = T.poly
	two.call(_v(p[0], y), _v(p[1], y), _v(p[2], y), _v(p[3], y), col.call("floor"))
	var R := rim(s, land)
	var pts: PackedVector2Array = R[0]
	for k in pts.size():
		if R[2][k] == 5:
			continue
		var b := (k + 1) % pts.size()
		var cut: bool = R[2][k] == 2
		var ya := maxf(R[1][k], y) + 0.35 if cut else minf(R[1][k], y)      # (where the hill is cut away it hides what lies in the cut: a low edge stands up along it)
		var yb := maxf(R[1][b], y) + 0.35 if cut else minf(R[1][b], y)
		two.call(_v(pts[k], y), _v(pts[b], y), _v(pts[b], yb), _v(pts[k], ya), col.call("cut" if cut else "wall"))
		if cut:
			var o := (pts[k] - pts[b]).orthogonal().normalized() * 0.3
			if (pts[k] - (s.at as Vector2)).dot(o) > 0.0:
				o = -o
			two.call(_v(pts[k], ya), _v(pts[b], yb), _v(pts[b] + o, yb), _v(pts[k] + o, ya), col.call("cut"))
	var W: Dictionary = T.way
	if W.is_empty():
		return
	var S: Dictionary = Stands.cfg.steps
	var d: Vector2 = W.out
	if int(W.n) == 0:
		var side := d.orthogonal() * float(Stands.cfg.gate) * 0.5
		var e: Vector2 = W.at
		two.call(_v(e - side - d * 0.7, y + 0.06), _v(e + side - d * 0.7, y + 0.06), _v(e + side + d * 0.8, maxf(y, land.call(e + d * 0.8)) + 0.12), _v(e - side + d * 0.8, maxf(y, land.call(e + d * 0.8)) + 0.12), col.call("steps"))
		return
	if str(W.kind) == "into":
		d = -d
	var side := d.orthogonal() * float(S.wide) * 0.5
	for i in range(1, int(W.n) + 1):
		var a: Vector2 = W.at + d * (i - 1) * float(S.tread)
		var b := a + d * float(S.tread)
		var yy := float(W.y) - i * float(S.rise) + 0.06
		two.call(_v(a - side, yy), _v(a + side, yy), _v(b + side, yy), _v(b - side, yy), col.call("steps"))
		two.call(_v(a - side, yy), _v(a + side, yy), _v(a + side, yy + float(S.rise)), _v(a - side, yy + float(S.rise)), col.call("steps"))


static func _v(p: Vector2, y: float) -> Vector3:
	return Vector3(p.x, y, p.y)
