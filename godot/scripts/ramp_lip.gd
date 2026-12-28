class_name RampLip
extends RefCounted
## K5 (26 Dec 2026, Adam: "make the boat ramp lip softer", "less straight"): the upper end of a boat ramp that joins nothing. Its paving ended there on a ruler's line on the
## beach or the ground. Now that end is worn: it runs in and out, its corners are gone, the sand and earth of the ground creep over it and between the stones (the same way as at
## a lane's end: scripts/sand_edge.gd, shaders/paving.gdshader), single stones lie loose and half sunk before it, and weeds and grass grow among them.
## Drawing only, no rule reads it. Laid with the ramp by field_harbour.gd _lay_ramp; where a ramp joins a quay, lane or piazza nothing of this is made. Numbers: data/boat_ramp.json, "lip".

static func cfg() -> Dictionary:
	BoatRamp.ready()
	return BoatRamp.cfg.lip


## Where the paving ends, metres further out (or, less than nothing, further in) than the straight line did, u metres to the side of its middle.
## soft = is the corner there free (left, right)?
static func edge(u: float, hw: float, phase: Vector3, soft: Array) -> float:
	var L := cfg()
	var e := float(L.wavy) * (0.55 * sin(u * 1.55 + phase.x) + 0.3 * sin(u * 3.7 + phase.y) + 0.25 * sin(u * 8.3 + phase.z))
	if soft[0 if u < 0.0 else 1]:
		e -= float(L.corner[1]) * pow(clampf((absf(u) - hw + float(L.corner[0])) / float(L.corner[0]), 0.0, 1.6), 2.0)
	return e


## How high the paving lies d metres inside its end, y by its own slope, g the ground there: the outer stones have settled into the ground, so that one runs into the other.
static func lies(y: float, g: float, d: float) -> float:
	var L := cfg()
	return lerpf(y, clampf(g + float(L.proud), y - float(L.settle[0]), y + float(L.settle[1])), smoothstep(float(L.reach), 0.1, d))


## What stands on the landing and wants level paving under it: [its place on the map, how far round it] for the winch, the man at its crank, the coil and the rings. top, dir: the ramp's.
static func stands(top: Vector2, dir: Vector2) -> Array:
	BoatRamp.ready()
	var B: Dictionary = BoatRamp.cfg.bollards
	var R: Array = BoatRamp.cfg.ring.at
	var X := RampWinch.lies()
	var w := X * Vector3(0, 0, -0.05)
	var man := RampWinch.stands()
	var out := []
	for q: Array in [[Vector2(w.x, w.z), 0.62], [Vector2(man.x, man.z), 0.25], [Vector2(B.coil[0], B.coil[1]), 0.36], [Vector2(R[0], R[1]), 0.2], [Vector2(-float(R[0]), R[1]), 0.2]]:
		out.append([top + dir.orthogonal() * (q[0] as Vector2).x + dir * (q[0] as Vector2).y, q[1]])
	return out


## Is p under one of those? 1 = right under it, 0 = a foot's length off or more.
static func level(p: Vector2, on: Array) -> float:
	var w := 0.0
	for q: Array in on:
		w = maxf(w, 1.0 - smoothstep(float(q[1]), float(q[1]) + 0.42, p.distance_to(q[0])))
	return w


## The seed's own numbers of a ramp.
static func phases(at: Vector2) -> Vector3:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([at.snapped(Vector2(0.01, 0.01)), "lip"])
	return Vector3(rng.randf(), rng.randf(), rng.randf()) * TAU


## How far before the end the edging stones of one side stop (0 = they run right to it: the ground lies too low there). p = the end's corner, t = the way on past the end, y = the paving.
static func kerb_stops(at: Vector2, side: int, p: Vector2, t: Vector2, y: float, ground: Callable) -> float:
	var L := cfg()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([at.snapped(Vector2(0.01, 0.01)), "lip side", side])
	var want := rng.randf_range(float(L.kerb[0]), float(L.kerb[1]))
	while want > 0.2 and y - float(ground.call(p - t * want)) > float(L.bank):
		want -= 0.1
	return want if want > 0.2 else 0.0


## The worn end of the paving. c = the middle of its old straight end, t = the way on past it, hw = half its width, back = so many metres before the end it begins (the plain paving
## runs up to there), high = its height so many metres past the end (less than nothing: before it), stops = kerb_stops of the left (-) and right (+) side of t.orthogonal(). ground = the ground as it is drawn. flat = the landing's own height and on = stands(): under those it stays level.
static func paving(mb: MeshBuilder, mat: String, at: Vector2, c: Vector2, t: Vector2, hw: float, back: float, high: Callable, stops: Array, ground: Callable, flat := 0.0, on := [], works: RampLaying = null) -> void:
	var L := cfg()
	var cell := float(L.cell)
	var E := SandEdge.numbers()
	var reach := float(L.reach)
	var out := reach * float(E.out) / float(E.reach)            # (the strip outside is as wide against `reach` as at a lane: the shader knows one share for both)
	var o := t.orthogonal()
	var ph := phases(at)
	var soft := [float(stops[0]) > 0.0, float(stops[1]) > 0.0]
	var nx := ceili(hw / cell)
	var dx := hw / nx
	var over := ceili(out / dx) + 1
	var nz := ceili((back + float(L.wavy) + out) / cell) + 1
	var cols := 2 * (nx + over) + 1
	var pts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var over_g := PackedFloat32Array()
	for j in nz + 1:
		var s := -back + j * cell
		var y := float(high.call(s))
		for i in cols:
			var u := (i - nx - over) * dx
			var k := 0 if u < 0.0 else 1
			var de := edge(u, hw, ph, soft) - s
			var ds := hw - absf(u) + (maxf(0.0, -float(stops[k]) - s) * 2.2 if soft[k] else 9.0)
			var p := c + t * s + o * u
			var under := level(p, on)
			if under > 0.0:                                             # (the end keeps clear of what stands there)
				de = maxf(de, 0.3 * under)
			var d := minf(de, ds) if de > 0.0 or ds > 0.0 else -Vector2(de, ds).length()
			if absf(u) > hw + 0.001 and (not soft[k] or s < -float(stops[k]) - cell):
				d = -99.0                                               # (beside the edging stones, or beside a wall: no paving)
			var g := float(ground.call(p))
			var top := lerpf(lies(y, g, d), flat, under)
			var h := top
			if d < 0.0 and d > -90.0:
				var w := clampf(-d / out, 0.0, 1.0)
				h = lerpf(top, minf(g, top + 0.2) - 0.012 - maxf(top - g, 0.0) * float(E.dip), w)
			pts.append(Vector3(p.x, h, p.y))
			var q := SandEdge.near(d, reach)
			if d > 0.0 and d < reach * 1.5:                             # where the ground comes up through the paving the sand lies over the stones first
				q = maxf(q, minf(1.2, 1.2 - (top - g) / float(L.creep)) * smoothstep(reach * 1.5, reach * 0.8, d))
			uvs.append(Vector2(clampf(q, 0.0, 1.0 + out / reach) if d > -90.0 else -9.0, 0.0))
			over_g.append(maxf(0.0, top - g))
	for j in nz:
		if works != null:                                               # N11: it is still being built: a row at a time
			var mid := c + t * (-back + (j + 0.5) * cell)
			mb.num = works.key(Vector3(mid.x, 0.0, mid.y), QuayLaying.PAVING)
		for i in cols - 1:
			var q := [j * cols + i, j * cols + i + 1, (j + 1) * cols + i + 1, (j + 1) * cols + i]
			var least := 9.0
			var gone := false
			var step := 0.0
			for k: int in q:
				least = minf(least, uvs[k].x)
				gone = gone or uvs[k].x < -8.0
				step = maxf(step, over_g[k])
			if gone or least > 1.0 + out / reach - 0.001:
				continue
			for w: Array in ([[0, 1, 2], [0, 2, 3]] if (i + j) % 2 == 0 else [[0, 1, 3], [1, 2, 3]]):
				var a: int = q[w[0]]
				var b: int = q[w[1]]
				var e: int = q[w[2]]
				mb.tri(mat, pts[a], pts[b], pts[e], Vector3.UP, SandEdge.step_col(step), uvs[a], uvs[b], uvs[e])


## The single stones before the end: small ones like the ramp's own, half sunk in the ground (all in one mesh, or none), and what grows among them: that goes to foot
## (LaneStone.Foot), which plants it. free = is there nothing but ground at a spot?
static func stones(foot: LaneStone.Foot, at: Vector2, c: Vector2, t: Vector2, hw: float, y: float, stops: Array, ground: Callable, tint: Color, free: Callable) -> MeshInstance3D:
	var L := cfg()
	var S: Dictionary = L.stones
	var o := t.orthogonal()
	var ph := phases(at)
	var soft := [float(stops[0]) > 0.0, float(stops[1]) > 0.0]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([at.snapped(Vector2(0.01, 0.01)), "lip stones"])
	var bits := BoatRamp.Bits.new()
	var col := tint * BoatRamp._tone(S.tint)
	var laid := []                                               # [place, half its size]
	var put := func(p: Vector2, along: Vector2, size: Vector3, up: float) -> void:      # size = long, deep, thick; up = how far its top stands over the ground
		for q: Array in laid:
			if (q[0] as Vector2).distance_to(p) < (float(q[1]) + size.x * 0.5) * 0.9:
				return
		var g := float(ground.call(p))
		if absf(g - y) > float(L.bank) or g < 0.3 or not free.call(p):
			return
		laid.append([p, size.x * 0.5])
		var n := along.orthogonal()
		var a3 := Vector3(along.x, 0, along.y)
		var n3 := Vector3(n.x, 0, n.y)
		# as aslant as the ground it lies in, and a little crooked
		var lean := Vector2(float(ground.call(p + along * 0.15)) - float(ground.call(p - along * 0.15)), float(ground.call(p + n * 0.15)) - float(ground.call(p - n * 0.15))) / 0.3
		lean += Vector2(rng.randf_range(-1, 1), rng.randf_range(-1, 1)) * tan(deg_to_rad(float(S.tilt)))
		var x := (a3 + Vector3.UP * lean.x).normalized()
		var z := (n3 + Vector3.UP * lean.y).normalized()
		var up3 := z.cross(x).normalized()
		if up3.y < 0.0:
			up3 = -up3
		bits.block(Vector3(p.x, g, p.y) + up3 * (up - size.z * 0.5), Basis(x * size.x * 0.5, up3 * size.z * 0.5, z * size.y * 0.5), float(S.round), float(S.knock), rng, BoatRamp._stone(rng, col, S), 0.0, Vector2(S.chip[0], S.chip[1]))
	var up_now := func(off: float) -> float: return lerpf(float(S.up[0]), float(S.up[1]), rng.randf()) - float(S.deeper) * clampf(off / float(S.far), 0.0, 1.0)
	for k in 2:                                                  # the last edging stone of each side has slid out and sunk
		if soft[k]:
			var sg := -1.0 if k == 0 else 1.0
			put.call(c - t * (float(stops[k]) - rng.randf_range(0.27, 0.36)) + o * sg * (hw - rng.randf_range(0.04, 0.16)), t.rotated(rng.randf_range(-0.3, 0.3)), Vector3(rng.randf_range(0.38, 0.5), rng.randf_range(0.24, 0.3), 0.22), rng.randf_range(0.02, 0.05))
	var u := -hw + 0.1
	while u < hw - 0.05:                                         # the last row: single stones, some reach further out than others
		var long := rng.randf_range(float(S.long[0]), float(S.long[1]))
		var mid := u + long * 0.5
		if rng.randf() < float(S.share):
			var off := rng.randf_range(float(S.out[0]), float(S.out[1]))
			put.call(c + o * mid + t * (edge(mid, hw, ph, soft) + off), o.rotated(rng.randf_range(-1, 1) * 0.2), Vector3(long, rng.randf_range(float(S.deep[0]), float(S.deep[1])), float(S.thick)), up_now.call(off))
		u += long + rng.randf_range(0.01, 0.1)
	for i in int(S.loose):                                       # and some that lie by themselves
		var off := lerpf(0.3, float(S.far), pow(rng.randf(), 1.3))
		var mid := rng.randf_range(-hw - 0.2, hw + 0.2)
		var small := rng.randf_range(0.55, 0.95)
		put.call(c + o * mid + t * (edge(clampf(mid, -hw, hw), hw, ph, soft) + off), Vector2.from_angle(rng.randf() * TAU), Vector3(float(S.long[1]) * small, float(S.deep[1]) * small, float(S.thick)), up_now.call(off))
	var P: Dictionary = L.plants
	for kind: String in ["weed", "tuft"]:
		for i in int(P[kind]):
			var mid := rng.randf_range(-hw - 0.25, hw + 0.25)
			if absf(mid) < float(P.trodden) and rng.randf() < 0.75:      # (fewer where everybody walks)
				continue
			var p := c + o * mid + t * (edge(clampf(mid, -hw, hw), hw, ph, soft) + rng.randf_range(float(P.from), float(P.to)))
			var g := float(ground.call(p))
			if absf(g - y) > float(L.bank) or g < 0.3 or not free.call(p):
				continue
			for two in (2 if rng.randf() < float(P.twos) else 1):
				var by := p + Vector2(rng.randf_range(-0.12, 0.12), rng.randf_range(-0.12, 0.12)) * two
				foot.plants_at[kind].append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(float(P.size[kind][0]), float(P.size[kind][1])) * (1.0 if two == 0 else 0.7)), Vector3(by.x, g - 0.02, by.y)))
	if bits.I.is_empty():
		return null
	var mi := MeshInstance3D.new()
	mi.name = "LipStones"
	mi.mesh = BoatRamp._mesh([[bits, BoatRamp.material()]])
	mi.visibility_range_end = float(S.seen)
	return mi
