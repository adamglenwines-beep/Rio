class_name RampStone
extends RefCounted
## R1 (plots, checks and cliffs run): a ramp's stones: cobbles like the paving it stands on, a wall of the quay's own stones under each open side
## with a low kerb of cap stones on it, and a cross-rib every metre or so for hooves and wheels. Drawing only: r is what Ramps.find gives.

## Draw it under `root` (at the origin). ground(Vector2) -> the height outside the paving behind it (a lane, the land); floor_mat = the paving's.
static func draw(root: Node3D, r: Dictionary, ground: Callable, tint: Color, floor_mat: Material) -> void:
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
	var mb := MeshBuilder.new()
	var dark := tint * 0.7
	dark.a = 1.0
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
		mb.quad("floor", Vector3(p0.x, ya, p0.y), Vector3(p1.x, ya, p1.y), Vector3(q1.x, yb, q1.y), Vector3(q0.x, yb, q0.y), nrm)
	# the walls under its open sides, each with a row of kerb stones: along the front (and round the end of the landing), and behind where the
	# land outside does not stand up to it
	var sides := []                                             # [[place, height of the paving there], ...] with the open side on the right
	var front := []
	for s in cuts:
		front.append([_at(r, s, 0.0), Ramps.height(r, s)])
	if not r.both:
		var bk := Ramps.back_at(r, r.s0) - 0.03
		var m := ceili(bk / 0.6)
		var head := []
		for i in m:
			head.append([_at(r, r.s0, bk * (1.0 - float(i) / m)), float(r.y)])
		front = head + front
	sides.append(front)
	var run := []
	for i in cuts.size():
		var s := cuts[i]
		var b := Ramps.back_at(r, s)
		var y := Ramps.height(r, s)
		var bare: bool = r.both or (s > float(r.s1) + 0.05 and float(ground.call(_at(r, s, b + 0.35))) < y - 0.1)
		if bare:
			run.append([_at(r, s, b + (0.0 if r.both else 0.12)), y])
		if not bare or i == cuts.size() - 1:
			if run.size() > 1:
				sides.append(run)
			run = []
	for k in sides.size():
		var line := PackedVector2Array()
		var bot := PackedFloat32Array()
		var top := PackedFloat32Array()
		for c: Array in sides[k]:
			line.append(c[0])
			bot.append(low - 0.1)
			top.append(float(c[1]) + up)
		var t := line[-1] - line[-2]
		var out := f if k == 0 else -f
		var face := 1.0 if Vector2(t.y, -t.x).dot(out) > 0.0 else -1.0
		sw.wall(line, bot, top, face, tint, true, kerb, Callable(), float(K.lean))
		for i in line.size() - 1:                                 # a plain sheet behind the stones
			var tt := (line[i + 1] - line[i]).normalized()
			var o := Vector2(tt.y, -tt.x) * face
			var a := line[i] - o * 0.1
			var b := line[i + 1] - o * 0.1
			mb.quad("core", Vector3(a.x, low - 0.2, a.y), Vector3(b.x, low - 0.2, b.y), Vector3(b.x, top[i + 1] - up + 0.03, b.y), Vector3(a.x, top[i] - up + 0.03, a.y), Vector3(o.x, 0, o.y), dark)
	# the cross-ribs, and the row of stones at its foot
	var every := float(K.rib_every)
	var m := maxi(1, roundi(float(r.long) / every))
	for i in range(0 if int(r.turn) != 0 else 1, m + 1):
		var toe := i == m
		var s := lerpf(float(r.s1), float(r.s2), float(i) / m) + (float(K.toe) if toe else 0.0)
		var a := _at(r, s, kerb - 0.12)                         # (its ends lie under the kerb stones and against the wall behind)
		var b := _at(r, s, Ramps.back_at(r, s) - (kerb - 0.12 if r.both else -0.04))
		sw.row(a, b, Ramps.height(r, s - (0.0 if toe else float(K.rib_deep))) + float(K.rib_up), e, tint, float(K.toe) if toe else float(K.rib_deep), float(K.rib_high), K.lens, K.uneven, i, 0.0)
	var core := StandardMaterial3D.new()
	core.vertex_color_use_as_albedo = true
	core.vertex_color_is_srgb = true
	core.cull_mode = BaseMaterial3D.CULL_DISABLED
	core.roughness = 1.0
	var mi := MeshInstance3D.new()
	mi.name = "RampTop"
	mi.mesh = mb.commit({"floor": floor_mat, "core": core})
	root.add_child(mi)
	sw.commit(root, Vector3.ZERO, 32.0)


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
