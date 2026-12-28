class_name RampStone
extends RefCounted
## R1 (plots, checks and cliffs run): a ramp's stones: cobbles like the paving it stands on, a wall of the quay's own stones under each open side
## with a low kerb of cap stones on it, and a cross-rib every metre or so for hooves and wheels. Drawing only: r is what Ramps.find gives.

## R2 (25 Dec 2026): one that ends on open ground (r.ground): its walls go down to the ground as it lies, its foot lies aslant where the ground does,
## and its last stones run in under the earth.

const StepLaying := preload("res://scripts/step_laying.gd")

## Draw it under `root` (at the origin). ground(Vector2) -> the height outside the paving behind it (a lane, the land); floor_mat = the paving's.
## works (ST1): it is still being built: the very same stones, each with its turn; its cobbles a piece at a time.
static func draw(root: Node3D, r: Dictionary, ground: Callable, tint: Color, floor_mat: Material, works: StepLaying = null) -> void:
	Ramps.ready()
	var K: Dictionary = Ramps.cfg.look
	var e: Vector2 = r.e
	var f: Vector2 = r.f
	var low := float(r.low)
	var up := float(K.kerb_up)
	var kerb := float(Ramps.cfg.kerb)
	var sw := StoneWall.new(hash([(r.o as Vector2).snapped(Vector2(0.01, 0.01)), "ramp made"]))
	sw.datum = low + 0.03
	sw.few = 5
	sw.lay = works
	var laid := func(p: Vector2, h: float, what: int) -> float: return NAN if works == null else works.key(Vector3(p.x, h, p.y), what)
	var mb := MeshBuilder.new()
	var dark := tint * 0.7
	dark.a = 1.0
	var land: bool = r.has("ground")
	var foot_at := func(p: Vector2) -> float: return low - 0.1 if not land else minf(float(ground.call(p)) - 0.35, float(r.y) - 0.3)   # (where a wall begins)
	var cuts := PackedFloat32Array([float(r.s0)])                # its cross-cuts: where the slope begins, and every half metre
	if float(r.s1) > float(r.s0) + 0.05:
		var m := ceili((float(r.s1) - float(r.s0)) / 0.5)
		for i in range(1, m + 1):
			cuts.append(lerpf(r.s0, r.s1, float(i) / m))
	var n := ceili(float(r.long) / 0.5)
	for i in range(1, n + 1):
		cuts.append(lerpf(r.s1, r.s2, float(i) / n))
	# the cobbles
	for i in cuts.size() - 1:
		var a := cuts[i]
		var b := cuts[i + 1]
		var ya := Ramps.height(r, a)
		var yb := Ramps.height(r, b)
		var nrm := Vector3(e.x * (ya - yb), b - a, e.y * (ya - yb)).normalized()
		var p0 := _at(r, a, 0.04)
		var p1 := _at(r, a, Ramps.back_at(r, a) - (0.04 if r.both else 0.0))
		var q0 := _at(r, b, 0.04)
		var q1 := _at(r, b, Ramps.back_at(r, b) - (0.04 if r.both else 0.0))
		if works == null and (not land or maxf(absf(Ramps.surface(r, b, 0.0) - yb), absf(Ramps.surface(r, a, 0.0) - ya)) < 0.004):
			mb.quad("floor", Vector3(p0.x, ya, p0.y), Vector3(p1.x, ya, p1.y), Vector3(q1.x, yb, q1.y), Vector3(q0.x, yb, q0.y), nrm)
			continue
		var over := 4                                               # R2: aslant: in strips
		for j in over:
			var c: Array = [p0.lerp(p1, float(j) / over), p0.lerp(p1, float(j + 1) / over), q0.lerp(q1, float(j + 1) / over), q0.lerp(q1, float(j) / over)]
			var v := c.map(func(p: Vector2) -> Vector3:
				var d := p - (r.o as Vector2)
				return Vector3(p.x, Ramps.surface(r, d.dot(e), -d.dot(f)), p.y))
			mb.num = laid.call((c[0] as Vector2).lerp(c[2], 0.5), ya, QuayLaying.PAVING)
			var nn: Vector3 = ((v[1] as Vector3) - v[0]).cross((v[3] as Vector3) - v[0]).normalized()
			mb.quad("floor", v[0], v[1], v[2], v[3], nn if nn.y > 0.0 else -nn)
	if land:                                                    # R2: past its foot the cobbles dip under the earth
		var dip := func(s: float, t: float, down: float) -> Vector3:
			var p := _at(r, s, lerpf(0.04, Ramps.back_at(r, r.s2) - 0.04, t))
			var y := Ramps.surface(r, r.s2, lerpf(0.04, Ramps.back_at(r, r.s2) - 0.04, t))
			return Vector3(p.x, y if down == 0.0 else minf(y, float(ground.call(p))) - down, p.y)
		mb.num = laid.call(_at(r, r.s2, float(r.wide) * 0.5), low, QuayLaying.PAVING)
		for j in 4:
			mb.quad("floor", dip.call(r.s2, j / 4.0, 0.0), dip.call(r.s2, (j + 1) / 4.0, 0.0), dip.call(float(r.s2) + 0.5, (j + 1) / 4.0, 0.12), dip.call(float(r.s2) + 0.5, j / 4.0, 0.12), Vector3.UP)
	# its sill: the paving carried on to the piazza or lane behind its head, where bare ground lies open between them
	var turned := int(r.turn) != 0
	var bare_from := float(Ramps.cfg.sill.from)
	var J: PackedVector2Array = r.get("sill", PackedVector2Array())
	var behind := func(u: float, out_: float) -> Vector2:        # (a place u along its head, so far behind it)
		return _at(r, lerpf(r.s0, r.s1, u), Ramps.back_at(r, lerpf(r.s0, r.s1, u)) + out_) if turned else _at(r, float(r.s0) - out_, float(r.wide) * u)
	for i in J.size() - 1:
		if maxf(J[i].x, J[i + 1].x) <= bare_from:
			continue
		var u0 := float(i) / (J.size() - 1)
		var u1 := float(i + 1) / (J.size() - 1)
		var a0: Vector2 = behind.call(u0, 0.0)
		var a1: Vector2 = behind.call(u0, J[i].x + 0.14)
		var b0: Vector2 = behind.call(u1, 0.0)
		var b1: Vector2 = behind.call(u1, J[i + 1].x + 0.14)
		var y0 := float(r.y) - 0.004                              # (a hair under the paving it meets)
		mb.num = laid.call(a0, y0, QuayLaying.PAVING)
		var c0 := Vector3(a0.x, y0, a0.y)
		var c1 := Vector3(a1.x, J[i].y - 0.008, a1.y)
		var d1 := Vector3(b1.x, J[i + 1].y - 0.008, b1.y)
		var d0 := Vector3(b0.x, y0, b0.y)
		if turned:                                                # (the same way round as the cobbles)
			mb.quad("floor", c0, c1, d1, d0, Vector3.UP)
		else:
			mb.quad("floor", c1, d1, d0, c0, Vector3.UP)
	var end0 := J[0].x if not J.is_empty() and J[0].x > bare_from else 0.0     # its two open ends get a wall like the ramp's
	var end1 := J[-1].x if not J.is_empty() and J[-1].x > bare_from else 0.0
	# the walls under its open sides, each with a row of kerb stones: along the front (and round the end of the landing), and behind where the
	# land outside does not stand up to it
	var sides := []                                             # [[place, height of the paving there], ...] with the open side on the right
	var front := []
	if not turned and end0 > 0.0:
		front.append([behind.call(0.0, end0), J[0].y])
	for s in cuts:
		front.append([_at(r, s, 0.0), Ramps.surface(r, s, 0.0)])
	if not r.both:
		var bk := Ramps.back_at(r, r.s0) - 0.03 + (end0 if turned else 0.0)
		var m := ceili(bk / 0.6)
		var head := []
		for i in m:
			head.append([_at(r, r.s0, bk * (1.0 - float(i) / m)), float(r.y)])
		front = head + front
	sides.append(front)
	if turned and end1 > 0.0:                                    # (the end of the sill over the slope)
		sides.append([[behind.call(1.0, 0.0), float(r.y)], [behind.call(1.0, end1), J[-1].y], e])
	var run := []
	if not turned and end1 > 0.0:
		run.append([behind.call(1.0, end1), J[-1].y])
	for i in cuts.size():
		var s := cuts[i]
		var b := Ramps.back_at(r, s)
		var y := Ramps.surface(r, s, b)
		var bare: bool = r.both or (s > float(r.s1) + 0.05 and float(ground.call(_at(r, s, b + 0.35))) < y - 0.1)
		if land and not r.both:                                    # (R2: wherever it stands free of the piazza's wall, to the very foot)
			bare = s > float(r.s1) + 0.05 and b < float(r.wide) + 0.02
		if bare:
			if land and not r.both and run.is_empty() and i > 0:      # R2: from where its landing leaves the piazza's wall
				run.append([_at(r, cuts[i - 1], Ramps.back_at(r, cuts[i - 1])), Ramps.surface(r, cuts[i - 1], Ramps.back_at(r, cuts[i - 1]))])
			run.append([_at(r, s, b + (0.0 if r.both or land else 0.12)), y])
		if not bare or i == cuts.size() - 1:
			if run.size() > 1:
				sides.append(run)
			run = []
	for k in sides.size():
		var out: Vector2 = sides[k].pop_back() if sides[k][-1] is Vector2 else (f if k == 0 else -f)
		var line := PackedVector2Array()
		var bot := PackedFloat32Array()
		var top := PackedFloat32Array()
		for c: Array in sides[k]:
			line.append(c[0])
			bot.append(foot_at.call(c[0]))
			top.append(float(c[1]) + up)
		var t := line[-1] - line[-2]
		var face := 1.0 if Vector2(t.y, -t.x).dot(out) > 0.0 else -1.0
		sw.wall(line, bot, top, face, tint, true, kerb, Callable(), float(K.lean))
		for i in line.size() - 1:                                 # a plain sheet behind the stones
			var tt := (line[i + 1] - line[i]).normalized()
			var o := Vector2(tt.y, -tt.x) * face
			var a := line[i] - o * 0.1
			var b := line[i + 1] - o * 0.1
			mb.num = laid.call(a.lerp(b, 0.5), top[i], QuayLaying.FILL)
			mb.quad("core", Vector3(a.x, bot[i] - 0.1, a.y), Vector3(b.x, bot[i + 1] - 0.1, b.y), Vector3(b.x, top[i + 1] - up + 0.03, b.y), Vector3(a.x, top[i] - up + 0.03, a.y), Vector3(o.x, 0, o.y), dark)
	# the cross-ribs, and the row of stones at its foot
	sw.what = QuayLaying.PAVING
	var every := float(K.rib_every)
	var m := maxi(1, roundi(float(r.long) / every))
	for i in range(0 if int(r.turn) != 0 else 1, m + 1):
		var toe := i == m
		var s := lerpf(float(r.s1), float(r.s2), float(i) / m) + (float(K.toe) if toe else 0.0)
		var a := _at(r, s, kerb - 0.12)                         # (its ends lie under the kerb stones and against the wall behind)
		var b := _at(r, s, Ramps.back_at(r, s) - (kerb - 0.12 if r.both else -0.04))
		var past := s - (0.0 if toe else float(K.rib_deep))
		var half := Ramps.back_at(r, s) * 0.5
		var parts := 1 if not land else clampi(ceili(absf(Ramps.surface(r, past, 0.0) - Ramps.surface(r, past, half * 2.0)) / 0.07), 1, 5)   # (R2: where it lies aslant, stone by stone)
		for j in parts:
			var mid := (float(j) + 0.5) / parts
			sw.row(a.lerp(b, float(j) / parts), a.lerp(b, float(j + 1) / parts), (Ramps.height(r, past) if parts == 1 else Ramps.surface(r, past, mid * half * 2.0)) + float(K.rib_up), e, tint, float(K.toe) if toe else float(K.rib_deep), float(K.rib_high), K.lens, K.uneven, i + j * 100, 0.0)
	var core := StandardMaterial3D.new()
	core.vertex_color_use_as_albedo = true
	core.vertex_color_is_srgb = true
	core.cull_mode = BaseMaterial3D.CULL_DISABLED
	core.roughness = 1.0
	var mi := MeshInstance3D.new()
	mi.name = "RampTop"
	mi.mesh = mb.commit({"floor": floor_mat, "core": core} if works == null else {"floor": works.material(floor_mat), "core": works.material(core)})
	root.add_child(mi)
	sw.commit(root, Vector3.ZERO, 32.0)


## R2: where its paving meets that of the piazza at its head: no cap stones stand across it there.
static func mouth(r: Dictionary) -> PackedVector2Array:
	Ramps.ready()
	var k := float(Ramps.cfg.kerb)
	if r.both:
		return PackedVector2Array([_at(r, -1.2, k), _at(r, 1.2, k), _at(r, 1.2, float(r.wide) - k), _at(r, -1.2, float(r.wide) - k)])
	var a := float(r.s0) + k
	var b := float(r.s1) - k * 0.5
	return PackedVector2Array([_at(r, a, 0.0), _at(r, b, 0.0), _at(r, b, Ramps.back_at(r, b) + 1.2), _at(r, a, Ramps.back_at(r, a) + 1.2)])


static func _at(r: Dictionary, s: float, back: float) -> Vector2:
	return (r.o as Vector2) + (r.e as Vector2) * s - (r.f as Vector2) * back


## A stone way or a lane without its steps: the places of its cross-ribs: [[place, sideways, the way down, the height of its top], ...] from
## so many metres along it to so many. at(metres) -> [place, sideways, height].
static func ribs(from: float, to: float, at: Callable) -> Array:
	Ramps.ready()
	var out := []
	var m := maxi(1, roundi((to - from) / float(Ramps.cfg.look.rib_every)))
	for i in m + 1:
		var c: Array = at.call(lerpf(from, to, float(i) / m))
		var c2: Array = at.call(minf(to, lerpf(from, to, float(i) / m) + 0.1))
		var c1: Array = at.call(maxf(from, lerpf(from, to, float(i) / m) - 0.1))
		var way := ((c2[0] as Vector2) - (c1[0] as Vector2)).normalized()
		var up := absf(float(c2[2]) - float(c1[2])) / maxf(0.01, (c2[0] as Vector2).distance_to(c1[0])) * float(Ramps.cfg.look.rib_deep)
		out.append([c[0], c[1], way if float(c2[2]) <= float(c1[2]) else -way, float(c[2]) + up])   # (a rib lies level: its back flush with the paving, its front a little over it)
	return out


## One such rib, half so wide to each side.
static func rib(sw: StoneWall, c: Array, half: float, tint: Color, key: int) -> void:
	var K: Dictionary = Ramps.cfg.look
	sw.row(c[0] - c[1] * half, c[0] + c[1] * half, float(c[3]) + float(K.rib_up), c[2], tint, float(K.rib_deep), float(K.rib_high), K.lens, K.uneven, key, 0.0)
