class_name QuayStone
extends RefCounted
const Meets := preload("res://scripts/meets.gd")
const MeetStone := preload("res://scripts/meet_stone.gd")
## Q1 (stone and quay run, 23 Dec 2026): a quay drawn: flat cobbles, an upright wall of separate stones with caps along the
## water, and a low wall behind where the ground stands higher. Drawing only. Numbers in data/quay.json look.

## Draw it under `root` (at the origin). poly = the paving's outline, y = its height; ground(Vector2) -> the ground's height round it;
## stop(Vector2) -> what stands there ("lane" and "piazza" have cap stones of their own); floor_mat = the cobbles.
## R (KA3) = the record of where things to walk on meet: where the edge is open and whose wall stands where; without one (still being laid) it has a plain edge all round.
## lay (K-quay, 26 Dec 2026): each stone is given its turn, and is left out until the work has come so far (QuayLaying).
static func draw(root: Node3D, s: Dictionary, ground: Callable, stop: Callable, gaps: Array, flights: Array, doors: Array, tint: Color, floor_mat: Material, lay: QuayLaying = null, R: Meets = null) -> void:
	Quay.ready()
	StoneWall.ready()
	var L: Dictionary = Quay.cfg.look
	var y := float(s.y_deck)
	var me := R.number(s.at) if R != null else -1
	var ways := doors.duplicate()                              # Q2: where its own ways leave, and (KA3) where a ramp or breakwall begins: the edge is cut just there
	for o in gaps:
		ways.append([o[0], o[1], {}])
	var line0 := fine(outward(PackedVector2Array(s.poly)), float(L.cut))
	var codes := [line0, PackedInt32Array(), PackedInt32Array()]
	if me >= 0:
		codes = R.cut(me, line0, true)
	var cut := _opened(codes[0], ways, codes[1], codes[2])
	var ring: PackedVector2Array = cut[0]
	var n := ring.size()
	var g := PackedFloat32Array()                              # the ground outside, at each point and in the middle of each piece
	var out := PackedVector2Array()
	for i in n:
		var t0 := (ring[i] - ring[(i + n - 1) % n]).normalized()
		var t1 := (ring[(i + 1) % n] - ring[i]).normalized()
		var o := (Vector2(t0.y, -t0.x) + Vector2(t1.y, -t1.x)).normalized()
		out.append(o)
		g.append(float(ground.call(ring[i] + o * 0.4)))
	var kind := PackedInt32Array()                             # 0 = the paving meets the ground, 1 = a wall down, 2 = a wall up, 3 = up to a lane or piazza, 5 = another quay
	for i in n:
		var j := (i + 1) % n
		var m := (ring[i] + ring[j]) * 0.5 + (out[i] + out[j]).normalized() * 0.4
		var gm := float(ground.call(m))
		var k := 0
		if y - minf(gm, minf(g[i], g[j])) > float(L.wall_from) and gm < y + 0.05:
			k = 1
		elif gm - y > float(L.wall_from):
			k = 3 if me < 0 and str(stop.call(m)) in ["lane", "piazza"] else 2
		var here := (ring[i] + ring[j]) * 0.5
		var along := (ring[j] - ring[i]).normalized()
		if str(stop.call(here + Vector2(along.y, -along.x) * 0.3)) == "quay":
			k = 5                                                # D3: another quay goes on here: its paving meets this one's, with no row of stones between
		if me >= 0 and k != 5:                                   # KA3: what the record says, but on open ground
			match int(cut[2][i]):
				Meets.OPEN:
					k = 6 if str(R.surf[cut[3][i]].k) == "pier" else 5          # (out to a pier the wall goes on under the first plank)
				Meets.HEAD:
					k = 4
				Meets.MINE:
					k = 1
				Meets.THEIRS:
					k = 3 if R.held(cut[3][i], me, here) else 2       # the other's wall: a dark sheet behind it, and no stones of this one's; but where that one builds none, this one's holds the drop
		if cut[1][i] == 1:
			k = 4                                                # Q2: its way to a lane leaves here: nothing across it
		elif cut[1][i] == 2:
			k = 6 if k == 1 else (5 if k == 0 else k)            # a ramp or a breakwall begins here: its wall has no caps
		if me >= 0 and int(cut[3][i]) >= 0 and (k == 3 or k == 2 and int(cut[2][i]) == Meets.THEIRS or k == 1 and int(cut[2][i]) == Meets.MINE):
			for e: int in [i, j]:                                  # (as high as what lies there)
				var o := R.y_of(cut[3][i], ring[e] + out[e] * 0.3) + 0.05
				g[e] = o if k == 3 else (maxf(g[e], o) if k == 2 else minf(g[e], o))
		kind.append(k)
	var over := []                                              # KA3: slivers between it and another quay or a piazza, paved over: [the outline, is it the first or last of its row]
	if me >= 0:
		for i in n:
			if kind[i] != 5 or cut[3][i] < 0 or not R.surf[cut[3][i]].has("firm") or cut[3][i] > me and R.surf[cut[3][i]].k == "quay":
				continue
			var j := (i + 1) % n
			var P: PackedVector2Array = R.surf[cut[3][i]].poly
			var w := [0.0, 0.0]
			for e in 2:
				var p: Vector2 = ring[i] if e == 0 else ring[j]
				var o: Vector2 = (out[i] if e == 0 else out[j]) if kind[(i + n - 1) % n if e == 0 else j] == 5 else (ring[j] - ring[i]).normalized().orthogonal() * -1.0
				for far: float in [0.05, 0.15, 0.3, 0.45, 0.6, 0.75, 0.9]:
					if not Geometry2D.is_point_in_polygon(p + o * far, P):
						w[e] = far
				w[e] = [p, p + o * (w[e] + 0.17 if w[e] < 0.9 and w[e] > 0.0 else 0.0), R.lane_y(cut[3][i]) + 0.05]
			if (w[0][0] as Vector2).distance_to(w[0][1]) + (w[1][0] as Vector2).distance_to(w[1][1]) > 0.02:
				over.append([w, kind[(i + n - 1) % n] != 5, kind[j] != 5, out[i]])
	var sw := StoneWall.new(hash([(s.at as Vector2).snapped(Vector2(0.01, 0.01)), "quay"]))
	sw.datum = y
	sw.few = 5
	sw.wet_y = float(L.wet)
	sw.wet_dark = float(L.wet_dark)
	sw.lay = lay
	sw.by_place = lay == null                                  # KA3
	var mb := MeshBuilder.new()
	if lay != null:
		lay.start(root, ring, ground, tint, floor_mat)
	var tri := Geometry2D.triangulate_polygon(ring) if lay == null else PackedInt32Array()
	for i in range(0, tri.size(), 3):
		var a := ring[tri[i]]
		var b := ring[tri[i + 1]]
		var c := ring[tri[i + 2]]
		if (b - a).cross(c - a) < 0.0:
			var x := b
			b = c
			c = x
		mb.tri("floor", Vector3(a.x, y - 0.03, a.y), Vector3(b.x, y - 0.03, b.y), Vector3(c.x, y - 0.03, c.y), Vector3.UP)
	for e: Array in over:
		var a: Vector2 = e[0][0][0]
		var b: Vector2 = e[0][1][0]
		var a2: Vector2 = e[0][0][1]
		var b2: Vector2 = e[0][1][1]
		var yo := minf(float(e[0][0][2]), y - 0.03) - 0.006
		mb.quad("floor", Vector3(a.x, y - 0.034, a.y), Vector3(b.x, y - 0.034, b.y), Vector3(b2.x, yo, b2.y), Vector3(a2.x, yo, a2.y), Vector3.UP)
		for q in 2:                                                # (closed below at its open ends)
			if e[1 + q]:
				var u := a if q == 0 else b
				var v := a2 if q == 0 else b2
				var t := (a - b).normalized() * (1.0 if q == 0 else -1.0)
				mb.quad("core", Vector3(u.x, y - 1.6, u.y), Vector3(v.x, y - 1.6, v.y), Vector3(v.x, y - 0.04, v.y), Vector3(u.x, y - 0.04, u.y), Vector3(t.x, 0, t.y), tint * Color(0.7, 0.66, 0.6))
	var foot := LaneStone.Foot.new(ground)
	var dark := tint * 0.7
	dark.a = 1.0
	var start := 0                                             # the stretches of one kind, whole round the corner where the list begins
	for i in n:
		if kind[i] != kind[(i + n - 1) % n]:
			start = i
			break
	var i0 := 0
	while i0 < n:
		var k := kind[(start + i0) % n]
		var i1 := i0
		while i1 < n and kind[(start + i1) % n] == k:
			i1 += 1
		var line := PackedVector2Array()
		var bot := PackedFloat32Array()
		var top := PackedFloat32Array()
		for q in range(i0, i1 + 1):
			var at := (start + q) % n
			line.append(ring[at])
			match k:
				1, 6:
					bot.append(maxf(g[at] - 0.35, -float(L.stone_down)))
					top.append(y)
				0, 5:
					bot.append(y - 0.3)
					top.append(y)
				_:
					bot.append(y - 0.1)
					top.append(maxf(g[at], y + 0.1) + (float(L.back_over) if k == 2 else 0.0))
		if k == 4:
			pass
		elif k == 1 or k == 6:
			sw.what = QuayLaying.WALL
			if k == 6:                                            # (without caps: its top stones as low as they lie under those)
				for q in top.size():
					top[q] -= 0.12
			sw.wall(line, bot, top, 1.0, tint, k == 1, float(L.cap_depth), Callable(), 0.4)
			foot.along(line, 1.0)
			for q in line.size() - 1:                          # a plain sheet behind the stones, down to the sea bed
				var o: Vector2 = out[(start + i0 + q) % n]
				var a := line[q] - o * 0.12
				var b := line[q + 1] - out[(start + i0 + q + 1) % n] * 0.12
				var ga := float(ground.call(line[q])) - 0.6
				var gb := float(ground.call(line[q + 1])) - 0.6
				if lay != null:                                    # (it goes up with the stones before it)
					_core_rows(mb, lay, a, b, minf(ga, y - 0.2), minf(gb, y - 0.2), y - 0.06, o, dark)
					continue
				mb.quad("core", Vector3(a.x, minf(ga, y - 0.2), a.y), Vector3(b.x, minf(gb, y - 0.2), b.y), Vector3(b.x, y - 0.06, b.y), Vector3(a.x, y - 0.06, a.y), Vector3(o.x, 0, o.y), dark)
		elif k == 0 or k == 5:                                   # flush: a row of edge stones, and the last of the paving lost in the ground
			if k == 0:
				sw.caps(line, top, 1.0, tint, float(L.cap_depth) * 0.6)
				foot.along(line, 1.0)
			for q in line.size() - 1:
				var oa: Vector2 = out[(start + i0 + q) % n] * float(L.ragged)
				var ob: Vector2 = out[(start + i0 + q + 1) % n] * float(L.ragged)
				var a := line[q]
				var b := line[q + 1]
				var most := INF if k == 0 else y                  # (D3: under another quay's paving it lies flat)
				if lay != null:
					mb.num = lay.key(Vector3(a.x, y, a.y), QuayLaying.CAP)
				mb.quad("core", Vector3(a.x, y - 0.05, a.y), Vector3(b.x, y - 0.05, b.y), Vector3(b.x + ob.x, minf(float(ground.call(b + ob)), most) - 0.06, b.y + ob.y), Vector3(a.x + oa.x, minf(float(ground.call(a + oa)), most) - 0.06, a.y + oa.y), Vector3.UP, tint * Color(0.85, 0.82, 0.76))
		else:                                                    # it holds the ground, a lane or the piazza back
			sw.what = QuayLaying.BACK
			if k == 2 and me >= 0:                                # KA3: no drop in its top over a bit too short for a stone: that one stood on end
				for q in range(1, top.size()):
					if line[q].distance_to(line[q - 1]) < 0.3:
						top[q] = maxf(top[q], top[q - 1])
			if k == 2 or me < 0:
				sw.wall(line, bot, top, -1.0, tint, k == 2, 0.0, Callable(), 0.2)
			if k == 2:
				var behind := PackedVector2Array()
				for q in line.size():
					behind.append(line[q] + out[(start + i0 + q) % n] * 0.35)
				foot.along(behind, 1.0)
			var along := 0.0
			for q in line.size() - 1:
				var o: Vector2 = out[(start + i0 + q) % n]
				var a := line[q] + o * 0.1
				var b := line[q + 1] + out[(start + i0 + q + 1) % n] * 0.1
				if lay != null:                                    # (the cut bank: bare earth from the first day)
					mb.num = 0.0
				mb.quad("core" if lay == null else "bank", Vector3(a.x, y - 0.3, a.y), Vector3(b.x, y - 0.3, b.y), Vector3(b.x, top[q + 1] - 0.05, b.y), Vector3(a.x, top[q] - 0.05, a.y), Vector3(-o.x, 0, -o.y), dark,
					[Vector2(along, y), Vector2(along + a.distance_to(b), y), Vector2(along + a.distance_to(b), y), Vector2(along, y)])      # (metres along the bank: its earth runs on evenly, whichever way it goes)
				along += a.distance_to(b)
				if k == 3 and me >= 0:
					continue
				var a2 := line[q] + o * 0.6                       # and the bank behind it, over the edge of the cut
				var b2 := line[q + 1] + out[(start + i0 + q + 1) % n] * 0.6
				if str(stop.call(a2)) == "quay" or str(stop.call(b2)) == "quay":
					continue                                        # (D3: another quay's paving, no bank)
				if lay != null:
					mb.num = lay.key(Vector3(a.x, y, a.y), QuayLaying.BACK)
				mb.quad("core", Vector3(a.x, top[q] - 0.06, a.y), Vector3(b.x, top[q + 1] - 0.06, b.y), Vector3(b2.x, float(ground.call(b2)) - 0.05, b2.y), Vector3(a2.x, float(ground.call(a2)) - 0.05, a2.y), Vector3.UP, tint * Color(0.75, 0.72, 0.64))
		i0 = i1
	var core := StandardMaterial3D.new()
	core.vertex_color_use_as_albedo = true
	core.vertex_color_is_srgb = true
	core.cull_mode = BaseMaterial3D.CULL_DISABLED
	core.roughness = 1.0
	sw.what = QuayLaying.LATE
	for k in flights.size():
		_steps(sw, flights[k], tint, hash((flights[k].top as Vector2).snapped(Vector2(0.05, 0.05))) % 100000 if me >= 0 else k * 50, me >= 0)
	if me >= 0:
		for b in R.blocks(me):                                   # KA3: a block at each corner of an opening
			MeetStone.block(sw, b[0], b[2], minf(float(ground.call((b[0] as Vector2) + (b[3] as Vector2) * 0.4)), y), maxf(y, float(b[1])), tint)
	var mi := MeshInstance3D.new()
	mi.name = "QuayTop"
	if lay == null:
		mi.mesh = mb.commit({"floor": floor_mat, "core": core})
	root.add_child(mi)
	sw.what = QuayLaying.LATE
	foot.commit(root, sw, tint)
	if lay != null:
		mi.mesh = mb.commit({"core": lay.material(core), "bank": lay.material(StoneWall.mortar_material())})
		for c in root.get_children():                          # the dirt and the weeds along the walls' foot come last
			if c != mi:
				QuayLaying.at_turn(c, 0.985)
	sw.commit(root, Vector3.ZERO, 32.0)


## K-quay: the plain sheet behind the stones in rows, each with its turn: what lies under the lowest stones goes in before them.
static func _core_rows(mb: MeshBuilder, lay: QuayLaying, a: Vector2, b: Vector2, ya: float, yb: float, top: float, o: Vector2, col: Color) -> void:
	var rows := clampi(ceili((top - minf(ya, yb)) / 0.6), 1, 16)
	for r in rows:
		var f0 := float(r) / rows
		var f1 := float(r + 1) / rows
		var A := Vector3(a.x, lerpf(ya, top, f0), a.y)
		var B := Vector3(b.x, lerpf(yb, top, f0), b.y)
		var C := Vector3(b.x, lerpf(yb, top, f1), b.y)
		var D := Vector3(a.x, lerpf(ya, top, f1), a.y)
		mb.num = lay.key((C + D) * 0.5, QuayLaying.FOOT if C.y < -float(Quay.cfg.look.stone_down) + 0.3 else QuayLaying.WALL)
		mb.quad("core", A, B, C, D, Vector3(o.x, 0, o.y), col)


## Q2: a flight of steps up to a lane or piazza, between two low walls of its own stone.
## capped (KA3): as a piazza's: with caps a hand's breadth over the treads, outside the steps' own width, and one block at the foot.
static func _steps(sw: StoneWall, w: Dictionary, tint: Color, key: int, capped := false) -> void:
	LaneStone.ready()
	var hw := float(w.get("half", Quay.cfg.walk.half))
	var d: Vector2 = w["in"]
	var side := d.orthogonal()
	var n := int(w.n)
	var tread := float(w.long) / n
	var rise := (float(w.low) - float(w.y)) / n
	for k in n:
		var a: Vector2 = (w.top as Vector2) + d * tread * k
		sw.step(a, side, a + d * tread, side, hw, float(w.y) + (k + 0.5) * rise, rise, tint, LaneStone.cfg.stairs, key + k)
	if capped:                                                 # one more row behind the first, just under the lane's cobbles: a lane that bends left a slit there
		sw.step((w.top as Vector2) - d * 0.4, side, w.top, side, hw, float(w.y) - 0.03, rise, tint, LaneStone.cfg.stairs, key + n)
	var PS: Dictionary = StoneWall.cfg.steps
	var deep := float(PS.cheek_cap_depth)
	for sd: float in [1.0, -1.0]:
		var line := PackedVector2Array()
		var bot := PackedFloat32Array()
		var top := PackedFloat32Array()
		for k in n + 1:
			line.append((w.top as Vector2) + d * tread * k + side * (hw + (deep - 0.12 if capped else 0.0)) * sd)
			bot.append(float(w.low) - 0.12)
			top.append(maxf(float(w.low) + 0.02, float(w.y) + minf(k, n - 0.5) * rise - 0.03) if not capped else maxf(float(w.low), float(w.y) + k * rise) + float(PS.cheek_rise))
		sw.wall(line, bot, top, -sd, tint, capped, deep if capped else 0.0, Callable(), 0.0)
		if capped:
			MeetStone.block(sw, line[-1], d, float(w.low), top[-1], tint, -side * sd * deep * 0.4)


## The outline turned so that its outside is on the right of its direction, as StoneWall wants it.
static func outward(poly: PackedVector2Array) -> PackedVector2Array:
	var a := 0.0
	for i in poly.size():
		a += poly[i - 1].cross(poly[i])
	var p := poly.duplicate()
	if a > 0.0:                                                 # x right, z down the screen: this way round the outside is on the right
		return p
	p.reverse()
	return p


## D3: the outline with a point where each side of its way to a lane crosses it, so that the walls end just there, under the way's own
## side stones, and not somewhat before or in it: [the outline, for each piece: 1 = the way leaves over it].
## KA3: codes, others = what each piece is already, carried along; a door without a way ([place, half width, {}]) is a plain gap: 2.
static func _opened(ring: PackedVector2Array, doors: Array, codes := PackedInt32Array(), others := PackedInt32Array()) -> Array:
	var out := PackedVector2Array()
	var open := PackedByteArray()
	var kept := [PackedInt32Array(), PackedInt32Array()]
	for i in ring.size():
		var a := ring[i]
		var b := ring[(i + 1) % ring.size()]
		var near := doors.filter(func(e): return Geometry2D.get_closest_point_to_segment(e[0], a, b).distance_to(e[0]) < float(e[1]) + 1.0)
		var long := a.distance_to(b)
		var cuts := maxi(1, floori((long - 0.16) / 0.04)) if not near.is_empty() else 1   # (no piece shorter than 8 cm)
		var was := -1
		for c in cuts:
			var from := 0.08 + 0.04 * c
			var p := a.move_toward(b, from + 0.02 if cuts > 1 else long * 0.5)
			var on := 1 if near.any(func(e): return not e[2].is_empty() and RampJoin.beside(e[2], p)[1] < RampJoin.half_of(e[2]) - 0.12) else 0
			if on == 0 and near.any(func(e): return e[2].is_empty() and (e[0] as Vector2).distance_to(p) < float(e[1])):
				on = 2
			if on != was:
				out.append(a if c == 0 else a.move_toward(b, from))
				open.append(on)
				kept[0].append(codes[i] if i < codes.size() else 0)
				kept[1].append(others[i] if i < others.size() else -1)
			was = on
	return [out, open, kept[0], kept[1]]


## The same outline with a point at least every `step` metres.
static func fine(poly: PackedVector2Array, step: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in poly.size():
		var a := poly[i]
		var b := poly[(i + 1) % poly.size()]
		var cuts := maxi(1, roundi(a.distance_to(b) / step))
		for c in cuts:
			out.append(a.lerp(b, float(c) / cuts))
	return out
