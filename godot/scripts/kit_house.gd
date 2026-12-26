class_name KitHouse
extends RefCounted
## Builds a whole house out of kit pieces (v1.13). The code decides the shape (footprint,
## floors, roof); every wall is filled by the façade composer (scripts/facade.gd); corners get
## corner pieces; the roof uses the existing tile roof (House._roof) on rectangles and a hip
## roof worked out here on any other convex footprint.
##
## spec:
##   floors, wealth (poor / middle / rich), seed
##   w, d            a rectangular house, centred like House.build's
##   footprint       or: Array of Vector2(x, z), walked front wall first, left to right as seen
##                   from outside (front-left, front-right, back-right, back-left for a rectangle)
##   faces           what each wall looks onto: Array (one per wall) or, for rectangles,
##                   {"front": "piazza", "right": "party", "back": "back", "left": "side"}
##   walls           optional per-wall settings, by index or name: {"ground": [...],
##                   "balcony": {1: [1]}, "door": false, "shop": true}
##   quoins, string_course, plinth, cornice   optional: override the per-house choices
##   terrace         true for a house in a row that shares its side walls (v1.19). Its corners
##                   can be any angle: a corner piece is used only where both walls are open to
##                   view and the angle is one the kit has; elsewhere the two walls simply meet.
##                   The roof has eaves on the `eaves` walls only (default front and back, [0, 2])
##                   and a plain gable on the others, so it stops flush at the neighbours.

const NAMES := ["front", "right", "back", "left"]
const UP := Vector3.UP


static func footprint(spec: Dictionary) -> Array:
	if spec.has("footprint"):
		return spec.footprint
	var w: float = spec.w
	var d: float = spec.d
	return [Vector2(-w / 2, d / 2), Vector2(w / 2, d / 2), Vector2(w / 2, -d / 2), Vector2(-w / 2, -d / 2)]


static func height(spec: Dictionary) -> float:
	return Kit.dim("ground_h") + Kit.dim("upper_h") * (int(spec.floors) - 1)


## Interior angle (degrees) at corner i of a footprint.
static func corner_angle(pts: Array, i: int) -> float:
	var n := pts.size()
	var a: Vector2 = pts[(i - 1 + n) % n]
	var b: Vector2 = pts[i]
	var c: Vector2 = pts[(i + 1) % n]
	return rad_to_deg((a - b).angle_to(c - b)) if (a - b).angle_to(c - b) > 0.0 else -rad_to_deg((a - b).angle_to(c - b))


## The nearest corner angle the kit has a piece for. With `sharp`, the extra angles made for
## the nose of a wedge house (100 and 112.5) count too. The answer is the number in the piece's
## name (112 for 112.5).
static func snap_angle(deg: float, sharp := false) -> int:
	var best := 90.0
	var all: Array = Kit.data.dims.corner_angles
	if sharp:
		all = all + Kit.data.dims.get("corner_angles_sharp", [])
	for a in all:
		if absf(deg - float(a)) < absf(deg - best):
			best = float(a)
	return int(best)


## Round a plot's corners to the angles the kit has corner pieces for, and move its walls as
## little as possible to close the shape again. `keep` is the wall whose direction and start
## stay where they are (the house front). Returns the new footprint (same number of corners).
static func snap_footprint(plot: Array, keep := 0) -> Array:
	Kit.ready()
	var n := plot.size()
	var allowed: Array = Kit.data.dims.corner_angles
	var ang := []
	for i in n:
		ang.append(snap_angle(corner_angle(plot, i)))
	# the corners of an n-sided shape add up to (n - 2) x 180: nudge the cheapest corner until they do
	var want := (n - 2) * 180
	var guard := 0
	while guard < 24:
		guard += 1
		var total := 0
		for a in ang:
			total += a
		if total == want:
			break
		var up := total < want
		var best_i := -1
		var best_cost := 1e9
		for i in n:
			var k := allowed.find(float(ang[i])) if allowed.find(float(ang[i])) >= 0 else allowed.find(ang[i])
			var k2 := k + (1 if up else -1)
			if k2 < 0 or k2 >= allowed.size():
				continue
			var cost := absf(float(allowed[k2]) - corner_angle(plot, i))
			if cost < best_cost:
				best_cost = cost
				best_i = i
				ang[i] = ang[i]
		if best_i < 0:
			return plot                                   # cannot be made from the allowed angles
		var kk := allowed.find(float(ang[best_i])) if allowed.find(float(ang[best_i])) >= 0 else allowed.find(ang[best_i])
		ang[best_i] = int(allowed[kk + (1 if up else -1)])
	# wall directions: start from the kept wall and turn by (180 - corner) at each corner
	var dirs := []
	dirs.resize(n)
	var d0: Vector2 = (plot[(keep + 1) % n] - plot[keep]).normalized()
	var turn_sign := -1.0     # walls are walked so that each convex corner turns towards -Z (see footprint())
	# work out which way this plot actually turns
	var cr := 0.0
	for i in n:
		var e0: Vector2 = plot[(i + 1) % n] - plot[i]
		var e1: Vector2 = plot[(i + 2) % n] - plot[(i + 1) % n]
		cr += e0.cross(e1)
	turn_sign = 1.0 if cr > 0.0 else -1.0
	dirs[keep] = d0
	for s in range(1, n):
		var i := (keep + s) % n
		var prev: Vector2 = dirs[(i - 1 + n) % n]
		dirs[i] = prev.rotated(turn_sign * deg_to_rad(180.0 - float(ang[i])))
	# lengths: as close to the plot's as possible while the walls still close up
	var len0 := []
	var r := Vector2.ZERO
	var mxx := 0.0
	var mxy := 0.0
	var myy := 0.0
	for i in n:
		var l: float = (plot[(i + 1) % n] - plot[i]).length()
		len0.append(l)
		var d: Vector2 = dirs[i]
		r += d * l
		mxx += d.x * d.x
		mxy += d.x * d.y
		myy += d.y * d.y
	var det := mxx * myy - mxy * mxy
	var lam := Vector2((myy * r.x - mxy * r.y) / det, (-mxy * r.x + mxx * r.y) / det)
	var out := []
	out.resize(n)
	var p: Vector2 = plot[keep]
	for s in n:
		var i := (keep + s) % n
		out[i] = p
		p += dirs[i] * (float(len0[i]) - (dirs[i] as Vector2).dot(lam))
	return out


static func build(spec: Dictionary, mats: Dictionary, wall_mat: ShaderMaterial, km: Dictionary) -> Node3D:
	Kit.ready()
	var root := Node3D.new()
	var pts := footprint(spec)
	var n := pts.size()
	var floors: int = spec.floors
	var wealth: String = spec.get("wealth", "middle")
	var gh: float = Kit.dim("ground_h")
	var uh: float = Kit.dim("upper_h")
	var leg: float = Kit.dim("corner_leg")
	var hgt := height(spec)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(spec.get("seed", 1)) * 977 + 5
	var HR: Dictionary = Kit.rules.house

	# choices made once for the whole house, so every wall agrees
	var quoins: bool = spec.get("quoins", rng.randf() < float(HR.quoins[wealth]))
	var string: bool = spec.get("string_course", rng.randf() < float(HR.string_course[wealth])) and floors > 1
	var plinth: bool = spec.get("plinth", rng.randf() < float(HR.plinth[wealth]))
	var cornice: String = spec.get("cornice", HR.cornice[wealth])

	var faces = spec.get("faces", {})
	var walls: Dictionary = spec.get("walls", {})
	var blank_mat: ShaderMaterial = null
	var info := {"walls": [], "quoins": quoins, "string": string, "plinth": plinth, "cornice": cornice}
	var terrace: bool = spec.get("terrace", false)
	var eaves: Array = spec.get("eaves", [0, 2]) if terrace else []
	var face_of := func(i: int) -> String:
		if faces is Array:
			return faces[i] if i < faces.size() else "side"
		return faces.get(NAMES[i], "lane" if i == 0 else "side") if n == 4 else "lane"
	# which corners get a corner piece (corner i is where wall i starts)
	var piece_at := []
	for i in n:
		var ok := true
		if terrace:
			var ang := corner_angle(pts, i)
			ok = face_of.call(i) != "party" and face_of.call((i - 1 + n) % n) != "party" and absf(ang - float(snap_angle(ang, true))) <= 5.0
		piece_at.append(ok)
	for i in n:
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[(i + 1) % n]
		var dir := Vector3(b.x - a.x, 0, b.y - a.y).normalized()
		var nrm := dir.cross(UP)
		var wn := Node3D.new()
		wn.name = "Wall%d" % i
		wn.transform = Transform3D(Basis(dir, UP, nrm), Vector3(a.x, 0, a.y))
		root.add_child(wn)
		var face: String = face_of.call(i)
		var run := {
			"length": a.distance_to(b), "floors": floors, "faces": face, "wealth": wealth,
			"seed": hash([int(spec.get("seed", 1)), i]), "leg0": leg if piece_at[i] else 0.0, "leg1": leg if piece_at[(i + 1) % n] else 0.0,
			"string": string, "plinth": plinth, "cornice": cornice, "shop": spec.get("shop", false) and i == 0,
		}
		var ov = walls.get(i, walls.get(NAMES[i] if (n == 4 and i < 4) else "", {}))
		for k in ov:
			run[k] = ov[k]
		var res := Facade.compose(run)
		var wkm := km
		if not res.any_open:
			# a wall with no window or door: the wall paint weathers it differently (v1.51)
			if blank_mat == null:
				blank_mat = wall_mat.duplicate()
				blank_mat.set_shader_parameter("wall_kind", 0.0)
			wkm = km.duplicate()
			wkm["Plaster"] = blank_mat
		Kit.place_all(wn, res.placements, wkm)
		for pl in res.placements:
			if str(pl.piece) == "walllamp":                    # U3: it lights the ground at night
				DoorLamps.hang(wn, Vector3(pl.u, pl.v, pl.get("out", 0.0)))
		info.walls.append({"node": wn, "faces": face, "length": run.length, "bays": res.bays, "stretch": res.stretch,
			"balconies": res.balconies, "dir": dir, "normal": nrm, "origin": Vector3(a.x, 0, a.y),
			"ground_pots": run.get("ground_pots", true)})

		# the corner piece at the end of this wall (it also starts the next wall)
		var ci := (i + 1) % n
		var theta := snap_angle(corner_angle(pts, ci), terrace)
		for f in (floors if piece_at[ci] else 0):
			var level := "ground" if f == 0 else "upper"
			var id := "corner_%d_%s" % [theta, level]
			var cp: Dictionary = Kit.pieces[id]
			var v := 0.0 if f == 0 else gh + uh * (f - 1)
			var xf := Transform3D(Basis.IDENTITY, Vector3(run.length, v, 0))
			var nodes: Array = cp.base.duplicate()
			if quoins:
				nodes.append(cp.options.quoins)
			if f == 0 and plinth:
				nodes.append(cp.options.plinth)
			if f == 0 and string:
				nodes.append(cp.options.string)
			if f == floors - 1:
				nodes.append(cp.cornice[cornice])
			for nd in nodes:
				var part := Kit.add(wn, id, nd, xf, km)
				if part != null and nd == "Quoins" and spec.get("joint_quoins", false):   # (3 cm proud: its shadow is never seen, and costs a drawing job each)
					part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

		# H2: corner stones where this front starts against the next house, so there is no sharp seam between the two walls
		if spec.get("joint_quoins", false) and face != "party" and not piece_at[i] and face_of.call((i - 1 + n) % n) == "party":
			var ang := corner_angle(pts, i)
			var th := snap_angle(ang, true)
			if absf(ang - float(th)) <= float(Kit.rules.house.get("joint_within", 12.0)):
				var pd := Vector3(a.x - pts[(i - 1 + n) % n].x, 0, a.y - pts[(i - 1 + n) % n].y).normalized()
				var pb := Basis(dir, UP, nrm).inverse() * Basis(pd, UP, pd.cross(UP))      # the piece belongs to the wall before this one
				for f in floors:
					var part := Kit.add(wn, "corner_%d_%s" % [th, "ground" if f == 0 else "upper"], "Quoins",
						Transform3D(pb, Vector3(0, 0.0 if f == 0 else gh + uh * (f - 1), 0)), km)
					if part != null:
						part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	for w in info.walls:
		SunReach.sheet(w.node, w.length, hgt)              # V4 (26 Dec 2026): one sheet throws the wall's shadow once he is high up

	# gutters under the eaves and drainpipes down the corners (kit.json -> rules.fixings.drain)
	var D: Dictionary = Kit.rules.get("fixings", {}).get("drain", {})
	if not D.is_empty() and spec.get("drains", true):
		var ov: float = spec.get("overhang", 0.55)
		var eave_out: float = float(Kit.pieces.drainpipe.eave_out)
		for i in n:
			var w: Dictionary = info.walls[i]
			if w.faces == "party" or (terrace and not eaves.has(i)):
				continue
			var ln: float = w.length
			# the eave runs past each corner: by the overhang at a square corner, less at a blunt one
			var e0: float = ov / tan(deg_to_rad(corner_angle(pts, i)) * 0.5)
			var e1: float = ov / tan(deg_to_rad(corner_angle(pts, (i + 1) % n)) * 0.5)
			if terrace:                                       # a terrace roof stops flush at each side
				e0 = -0.05
				e1 = -0.05
			var gp := []
			if D.get("gutter", true):
				gp.append({"piece": "gutter", "node": "Gutter", "u": (ln + e1 - e0) * 0.5, "v": hgt + float(D.gutter_rise),
					"out": ov + 0.07, "sx": ln + e0 + e1 + 0.1})
			var front: bool = Kit.rules.faces.get(w.faces, {}).get("front", false)
			if floors > 1 and is_equal_approx(ov + 0.07, eave_out) and rng.randf() < float(D.pipe.front if front else D.pipe.other):
				var at_end := rng.randf() < 0.5
				var u: float = (ln - float(D.pipe_from_corner)) if at_end else float(D.pipe_from_corner)
				for f in floors:
					var node: String = Kit.pieces.drainpipe.floors["ground" if f == 0 else ("top" if f == floors - 1 else "upper")]
					gp.append({"piece": "drainpipe", "node": node, "u": u, "v": 0.0 if f == 0 else gh + uh * (f - 1)})
			Kit.place_all(w.node, gp, km)

	# roof (and chimney), drawn in code as before. R1: with tiled roofs on, the clay slopes and ridges go to their
	# own meshes (scripts/roof_tiles.gd): the flat painted one now, the ridged one a few a frame
	var mb := MeshBuilder.new()
	var open_sides := []
	if terrace:
		for i in n:
			open_sides.append(face_of.call(i) != "party")
	var plain: bool = spec.get("plain_poor", false)               # H3: a poor Level 1 house: brick stack, timber ends under the gable
	if plain and not mats.has("chimney_brick"):
		var bm := StandardMaterial3D.new()
		bm.albedo_texture = load("res://textures/Bricks078_c.jpg")
		bm.normal_enabled = true
		bm.normal_texture = load("res://textures/Bricks078_n.jpg")
		bm.albedo_color = Color(0.94, 0.68, 0.58)
		bm.uv1_triplanar = true
		bm.uv1_world_triplanar = true
		bm.uv1_scale = Vector3.ONE * 0.62
		bm.roughness = 0.95
		mats["chimney_brick"] = bm
	var rmat_s: String = spec.get("mat_roof", "roof")
	var ov_s: float = spec.get("overhang", 0.55)
	var pitch_s := deg_to_rad(spec.get("pitch", 23.0))
	var rect := n == 4 and not spec.has("footprint")
	var draw_roof := func(m: MeshBuilder) -> void:
		if terrace:
			roof_polygon(m, pts, hgt, ov_s, pitch_s, rmat_s, eaves, open_sides, plain)
		elif rect:
			House._roof(m, spec, spec.w, spec.d, hgt)
		else:
			roof_polygon(m, pts, hgt, ov_s, pitch_s, rmat_s)
	var tiled := not RoofTiles.cfg.is_empty() and rmat_s == "roof"      # (the first test town is built before their numbers are read, and keeps painted roofs)
	if tiled:
		RoofTiles.far = RoofTiles.Sink.new()
	draw_roof.call(mb)
	var far_sink := RoofTiles.far
	RoofTiles.far = null
	if rmat_s == "roof_slate":
		RoofTiles.slate(mb)
	if spec.get("chimney", true):
		if terrace:
			var cen := Vector2.ZERO
			for q in pts:
				cen += q
			cen /= n
			var cmb := MeshBuilder.new()
			House._chimney(cmb, rng, 2.0, 2.0, hgt + 0.3, plain)
			if tiled or rmat_s == "roof_slate":
				RoofTiles.dull(cmb)
			var cmi := MeshInstance3D.new()
			cmi.name = "Chimney"
			var call := mats.duplicate()
			call["wall"] = wall_mat
			cmi.mesh = cmb.commit(call)
			cmi.position = Vector3(cen.x, 0, cen.y)
			root.add_child(cmi)
			SunReach.box(cmi, not plain)                              # V4
		elif rect:
			House._chimney(mb, rng, spec.w, spec.d, hgt, plain)
		else:
			House._chimney(mb, rng, 2.0, 2.0, hgt, plain)
	if tiled or rmat_s == "roof_slate":
		RoofTiles.dull(mb)
	var all := mats.duplicate()
	all["wall"] = wall_mat
	var roof := MeshInstance3D.new()
	roof.name = "Roof"
	roof.mesh = mb.commit(all)
	roof.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	root.add_child(roof)
	SunReach.twin(roof, false)                             # V4
	if tiled:
		RoofTiles.attach(root, far_sink, 1)
		RoofTiles.later(root, func() -> void: draw_roof.call(MeshBuilder.new()))
	root.set_meta("info", info)
	if spec.get("plants", true):
		HousePlants.dress(info, spec)
	return root


# ---------------------------------------------------------------- hip roof on any convex footprint

## Every eave rises at the same pitch; each roof plane is the part of the footprint that is
## nearer to its own eave than to any other (worked out by clipping). Gives the usual hip roof
## on a rectangle and a sensible one on a five- or six-sided house.
##
## With `eaves` given (a list of wall numbers), only those walls have eaves and roof planes; the
## other walls get a gable: the roof runs to just past the wall and the wall is carried up to
## meet it. That is the roof of a house in a row (v1.19). `open_sides` says which gables are
## open to view (those get a little more overhang).
static func roof_polygon(mb: MeshBuilder, pts: Array, hgt: float, ov: float, pitch: float, rmat: String,
		eaves: Array = [], open_sides: Array = [], timbers := false) -> void:
	var n := pts.size()
	var is_eave := []
	for i in n:
		is_eave.append(eaves.is_empty() or eaves.has(i))
	var wood := Color(0.45, 0.33, 0.24)
	var rcol := Color(0.80, 0.42, 0.27)
	var nrm := []      # outward normal of each wall, in the ground plane
	var eave := []     # a point on each eave line
	for i in n:
		var d: Vector2 = (pts[(i + 1) % n] - pts[i]).normalized()
		var nn := Vector2(-d.y, d.x)
		nrm.append(nn)
		eave.append(pts[i] + nn * (ov if is_eave[i] else (0.14 if (i < open_sides.size() and open_sides[i]) else 0.02)))
	# the eave outline: where neighbouring eave lines cross, or a step from one to the other (D6: roof_corners)
	var ends := roof_corners(pts, nrm, eave)
	var out := []      # where wall i's edge begins (its end: ends[i + 1][0])
	var edge := []     # the whole outline
	for e: Array in ends:
		out.append(e[1])
		edge.append(e[0])
		if e[0] != e[1]:
			edge.append(e[1])
	var y0 := hgt + 0.04
	# soffit and fascia
	for t: Array in _thirds(edge, edge.size() > n):
		mb.tri("wood", _v3(edge[t[0]], y0), _v3(edge[t[1]], y0), _v3(edge[t[2]], y0), -UP, wood.darkened(0.2))
	for i in n:
		if not is_eave[i]:
			continue
		var a: Vector2 = out[i]
		var b: Vector2 = ends[(i + 1) % n][0]
		var dir := Vector3(b.x - a.x, 0, b.y - a.y).normalized()
		mb.box("wood", _v3((a + b) * 0.5, y0 + 0.03), Vector3(a.distance_to(b), 0.15, 0.07), Basis(dir, UP, dir.cross(UP)), wood)
	var y1 := y0 + 0.1
	var tanp := tan(pitch)
	var seen := {}
	# gables: carry each wall without an eave up to the underside of the roof
	for i in n:
		if is_eave[i]:
			continue
		var ga: Vector2 = pts[i]
		var gb: Vector2 = pts[(i + 1) % n]
		var roof_h := func(q: Vector2) -> float:
			var best := 1e9
			for j in n:
				if is_eave[j]:
					best = minf(best, -(q - (eave[j] as Vector2)).dot(nrm[j]))
			return y1 + best * tanp
		# the roof line along this wall bends wherever the nearest eave changes
		var ts := [0.0, 1.0]
		for j in n:
			for k in range(j + 1, n):
				if not (is_eave[j] and is_eave[k]):
					continue
				var fa: float = -(ga - (eave[j] as Vector2)).dot(nrm[j]) + (ga - (eave[k] as Vector2)).dot(nrm[k])
				var fb: float = -(gb - (eave[j] as Vector2)).dot(nrm[j]) + (gb - (eave[k] as Vector2)).dot(nrm[k])
				if fa * fb < 0.0:
					ts.append(fa / (fa - fb))
		ts.sort()
		var gn := Vector3(nrm[i].x, 0, nrm[i].y)
		if timbers and i < open_sides.size() and open_sides[i]:     # H3: the ends of the roof timbers, under the slopes
			var gx := Vector3(gb.x - ga.x, 0, gb.y - ga.y).normalized()
			for f: float in [0.16, 0.34, 0.5, 0.66, 0.84]:
				var tq: Vector2 = ga.lerp(gb, f)
				mb.box("wood", _v3(tq, float(roof_h.call(tq)) - (0.13 if f != 0.5 else 0.16)) + gn * 0.07, Vector3(0.13, 0.15, 0.2), Basis(gx, UP, gx.cross(UP)), wood.darkened(0.12))
		# E1: in upright strips, each corner carrying how far below the roof it is (in its colour's alpha, metres / 16),
		# so the wall shader can lay the roof edge's shade along the slope; the strips cover what the old fan did
		var shade_c := func(d: float) -> Color: return Color(1, 1, 1, clampf(d / 16.0, 0.0, 0.49))
		for t_i in ts.size() - 1:
			var q0: Vector2 = ga.lerp(gb, ts[t_i])
			var q1: Vector2 = ga.lerp(gb, ts[t_i + 1])
			var r0: float = roof_h.call(q0)
			var r1: float = roof_h.call(q1)
			var b0 := _v3(q0, hgt - 0.02)
			var b1 := _v3(q1, hgt - 0.02)
			var u0 := _v3(q0, r0)
			var u1 := _v3(q1, r1)
			mb.tri3("wall", b0, b1, u1, gn, gn, gn, shade_c.call(r0 - hgt + 0.02), shade_c.call(r1 - hgt + 0.02), shade_c.call(0.0))
			mb.tri3("wall", b0, u1, u0, gn, gn, gn, shade_c.call(r0 - hgt + 0.02), shade_c.call(0.0), shade_c.call(0.0))
	for i in n:
		if not is_eave[i]:
			continue
		var poly: Array = edge.duplicate()
		for j in n:
			if j == i or not is_eave[j]:
				continue
			# keep the side where this eave is the nearer one
			var A: Vector2 = nrm[j] - nrm[i]
			var B: float = (eave[j] as Vector2).dot(nrm[j]) - (eave[i] as Vector2).dot(nrm[i])
			if A.length_squared() < 1e-12 and absf(B) < 1e-4:         # D6: two walls with one eave line: one slope for both, not the same one twice
				if j < i:
					poly = []
					break
				continue
			poly = _clip(poly, A, B)
			if poly.size() < 3:
				break
		if poly.size() < 3:
			continue
		var ni: Vector2 = nrm[i]
		var ei: Vector2 = out[i]
		var along := Vector2(-ni.y, ni.x)
		var fn := Vector3(ni.x * sin(pitch), cos(pitch), ni.y * sin(pitch)).normalized()
		var v3 := []
		var uv := []
		for q in poly:
			var dist: float = -((q as Vector2) - ei).dot(ni)
			v3.append(_v3(q, y1 + dist * tanp))
			uv.append(Vector2(((q as Vector2) - ei).dot(along), dist / cos(pitch)))
		var tiles := RoofTiles.takes(rmat)
		var sc := fposmod(absf(pts[0].x * 3.7 + pts[0].y * 5.3 + pts[2].x * 1.9) + i * 0.37, 1.0)
		var thirds := _thirds(uv, edge.size() > n)
		if tiles:
			RoofTiles.slope(v3, uv, fn, Vector3(along.x, 0, along.y), Vector3(-ni.x * cos(pitch), sin(pitch), -ni.y * cos(pitch)), _v3(ei, y1), sc, thirds)
		else:
			for t: Array in thirds:
				mb.tri(rmat, v3[t[0]], v3[t[1]], v3[t[2]], fn, Color.WHITE, uv[t[0]], uv[t[1]], uv[t[2]])
		# hip and ridge tiles along every edge that is not an eave
		for k in v3.size():
			var a3: Vector3 = v3[k]
			var b3: Vector3 = v3[(k + 1) % v3.size()]
			if a3.y < y1 + 0.02 and b3.y < y1 + 0.02:
				continue
			if a3.distance_to(b3) < 0.05:
				continue
			var key := "%d,%d,%d" % [int(round((a3.x + b3.x) * 50.0)), int(round((a3.y + b3.y) * 50.0)), int(round((a3.z + b3.z) * 50.0))]
			if seen.has(key):
				continue
			seen[key] = true
			if tiles:
				RoofTiles.cap(a3 if a3.y <= b3.y else b3, b3 if a3.y <= b3.y else a3, sc, absf(a3.y - b3.y) > 0.01)
				continue
			if absf(a3.y - b3.y) < 0.01:
				var dir2 := (b3 - a3).normalized()
				mb.box("paint", (a3 + b3) * 0.5 + UP * 0.03, Vector3(a3.distance_to(b3) + 0.3, 0.12, 0.26), Basis(dir2, UP, dir2.cross(UP)), rcol)
			else:
				House._hip_cap(mb, a3 if a3.y < b3.y else b3, b3 if a3.y < b3.y else a3, rcol)


static func _v3(p: Vector2, y: float) -> Vector3:
	return Vector3(p.x, y, p.y)


## D6: the outer edge of a roof at each corner of the house: [where the edge along the wall before it ends, where the edge along the next one begins].
## As a rule that is one point, where the two lines cross. Two walls nearly in line, one with an eave and the other without, cross far away (bent by a
## quarter of a degree, 0.55 m out against 0.02: 120 m), and the roof ran out to there in a long thin strip. So a crossing farther than
## roofs.json corner_reach from the corner is not used: the edge steps from the one line to the other at the corner itself.
static func roof_corners(pts: Array, nrm: Array, eave: Array) -> Array:
	RoofTiles.ready()
	var reach := float(RoofTiles.cfg.corner_reach)
	var n := pts.size()
	var res := []
	for i in n:
		var j := (i - 1 + n) % n
		var at := _line_cross(eave[j], nrm[j], eave[i], nrm[i])
		var p: Vector2 = pts[i]
		var was: float = ((eave[j] as Vector2) - (pts[j] as Vector2)).dot(nrm[j])       # how far out each of the two lines lies
		var then: float = ((eave[i] as Vector2) - p).dot(nrm[i])
		var level := absf((nrm[j] as Vector2).cross(nrm[i])) < 1e-6          # exactly in line: they never cross
		if absf(was - then) > 0.001 and (level or at.distance_to(p) > reach):
			res.append([p + (nrm[j] as Vector2) * was, p + (nrm[i] as Vector2) * then])
		else:
			res.append([at, at])
	return res


## A shape's corners in threes, for its triangles: as a fan, or (D6: `bent`, an outline with a step in it) so that they stay inside it.
static func _thirds(poly: Array, bent := false) -> Array:
	var res := []
	if bent:
		var t := Geometry2D.triangulate_polygon(PackedVector2Array(poly))
		for k in range(0, t.size() - 2, 3):
			res.append([t[k], t[k + 1], t[k + 2]])
	if res.is_empty():
		for k in range(1, poly.size() - 1):
			res.append([0, k, k + 1])
	return res


## Where two lines cross, each given as a point on it and its normal.
static func _line_cross(p0: Vector2, n0: Vector2, p1: Vector2, n1: Vector2) -> Vector2:
	var c0 := p0.dot(n0)
	var c1 := p1.dot(n1)
	var det := n0.x * n1.y - n0.y * n1.x
	if absf(det) < 1e-6:
		return (p0 + p1) * 0.5
	return Vector2((c0 * n1.y - c1 * n0.y) / det, (n0.x * c1 - n1.x * c0) / det)


## Keep the part of a convex polygon where q . A <= B.
static func _clip(poly: Array, A: Vector2, B: float) -> Array:
	var res := []
	var m := poly.size()
	for i in m:
		var p: Vector2 = poly[i]
		var q: Vector2 = poly[(i + 1) % m]
		var fp := p.dot(A) - B
		var fq := q.dot(A) - B
		if fp <= 0.0:
			res.append(p)
		if (fp < 0.0 and fq > 0.0) or (fp > 0.0 and fq < 0.0):
			res.append(p + (q - p) * (fp / (fp - fq)))
	return res
