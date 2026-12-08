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


static func snap_angle(deg: float) -> int:
	var best := 90
	for a in Kit.data.dims.corner_angles:
		if absf(deg - float(a)) < absf(deg - float(best)):
			best = int(a)
	return best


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
	var info := {"walls": [], "quoins": quoins, "string": string, "plinth": plinth, "cornice": cornice}
	for i in n:
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[(i + 1) % n]
		var dir := Vector3(b.x - a.x, 0, b.y - a.y).normalized()
		var nrm := dir.cross(UP)
		var wn := Node3D.new()
		wn.name = "Wall%d" % i
		wn.transform = Transform3D(Basis(dir, UP, nrm), Vector3(a.x, 0, a.y))
		root.add_child(wn)
		var face := "lane"
		if faces is Array:
			face = faces[i] if i < faces.size() else "side"
		elif n == 4:
			face = faces.get(NAMES[i], "lane" if i == 0 else "side")
		var run := {
			"length": a.distance_to(b), "floors": floors, "faces": face, "wealth": wealth,
			"seed": hash([int(spec.get("seed", 1)), i]), "leg0": leg, "leg1": leg,
			"string": string, "plinth": plinth, "cornice": cornice, "shop": spec.get("shop", false) and i == 0,
		}
		var ov = walls.get(i, walls.get(NAMES[i] if (n == 4 and i < 4) else "", {}))
		for k in ov:
			run[k] = ov[k]
		var res := Facade.compose(run)
		Kit.place_all(wn, res.placements, km)
		info.walls.append({"node": wn, "faces": face, "length": run.length, "bays": res.bays, "stretch": res.stretch,
			"balconies": res.balconies, "dir": dir, "normal": nrm, "origin": Vector3(a.x, 0, a.y)})

		# the corner piece at the end of this wall (it also starts the next wall)
		var ci := (i + 1) % n
		var theta := snap_angle(corner_angle(pts, ci))
		for f in floors:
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
				Kit.add(wn, id, nd, xf, km)

	# gutters under the eaves and drainpipes down the corners (kit.json -> rules.fixings.drain)
	var D: Dictionary = Kit.rules.get("fixings", {}).get("drain", {})
	if not D.is_empty() and spec.get("drains", true):
		var ov: float = spec.get("overhang", 0.55)
		var eave_out: float = float(Kit.pieces.drainpipe.eave_out)
		for i in n:
			var w: Dictionary = info.walls[i]
			if w.faces == "party":
				continue
			var ln: float = w.length
			# the eave runs past each corner: by the overhang at a square corner, less at a blunt one
			var e0: float = ov / tan(deg_to_rad(corner_angle(pts, i)) * 0.5)
			var e1: float = ov / tan(deg_to_rad(corner_angle(pts, (i + 1) % n)) * 0.5)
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

	# roof (and chimney), drawn in code as before
	var mb := MeshBuilder.new()
	if n == 4 and not spec.has("footprint"):
		House._roof(mb, spec, spec.w, spec.d, hgt)
		if spec.get("chimney", true):
			House._chimney(mb, rng, spec.w, spec.d, hgt)
	else:
		roof_polygon(mb, pts, hgt, spec.get("overhang", 0.55), deg_to_rad(spec.get("pitch", 23.0)), spec.get("mat_roof", "roof"))
		if spec.get("chimney", true):
			House._chimney(mb, rng, 2.0, 2.0, hgt)
	var all := mats.duplicate()
	all["wall"] = wall_mat
	var roof := MeshInstance3D.new()
	roof.name = "Roof"
	roof.mesh = mb.commit(all)
	roof.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	root.add_child(roof)
	root.set_meta("info", info)
	return root


# ---------------------------------------------------------------- hip roof on any convex footprint

## Every eave rises at the same pitch; each roof plane is the part of the footprint that is
## nearer to its own eave than to any other (worked out by clipping). Gives the usual hip roof
## on a rectangle and a sensible one on a five- or six-sided house.
static func roof_polygon(mb: MeshBuilder, pts: Array, hgt: float, ov: float, pitch: float, rmat: String) -> void:
	var n := pts.size()
	var wood := Color(0.45, 0.33, 0.24)
	var rcol := Color(0.80, 0.42, 0.27)
	var nrm := []      # outward normal of each wall, in the ground plane
	var eave := []     # a point on each eave line
	for i in n:
		var d: Vector2 = (pts[(i + 1) % n] - pts[i]).normalized()
		var nn := Vector2(-d.y, d.x)
		nrm.append(nn)
		eave.append(pts[i] + nn * ov)
	# the eave outline: where neighbouring eave lines cross
	var out := []
	for i in n:
		var j := (i - 1 + n) % n
		out.append(_line_cross(eave[j], nrm[j], eave[i], nrm[i]))
	var y0 := hgt + 0.04
	# soffit and fascia
	for i in range(1, n - 1):
		mb.tri("wood", _v3(out[0], y0), _v3(out[i], y0), _v3(out[i + 1], y0), -UP, wood.darkened(0.2))
	for i in n:
		var a: Vector2 = out[i]
		var b: Vector2 = out[(i + 1) % n]
		var dir := Vector3(b.x - a.x, 0, b.y - a.y).normalized()
		mb.box("wood", _v3((a + b) * 0.5, y0 + 0.03), Vector3(a.distance_to(b), 0.15, 0.07), Basis(dir, UP, dir.cross(UP)), wood)
	var y1 := y0 + 0.1
	var tanp := tan(pitch)
	var seen := {}
	for i in n:
		var poly: Array = out.duplicate()
		for j in n:
			if j == i:
				continue
			# keep the side where this eave is the nearer one
			var A: Vector2 = nrm[j] - nrm[i]
			var B: float = (eave[j] as Vector2).dot(nrm[j]) - (eave[i] as Vector2).dot(nrm[i])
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
		for k in range(1, v3.size() - 1):
			mb.tri(rmat, v3[0], v3[k], v3[k + 1], fn, Color.WHITE, uv[0], uv[k], uv[k + 1])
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
			if absf(a3.y - b3.y) < 0.01:
				var dir2 := (b3 - a3).normalized()
				mb.box("paint", (a3 + b3) * 0.5 + UP * 0.03, Vector3(a3.distance_to(b3) + 0.3, 0.12, 0.26), Basis(dir2, UP, dir2.cross(UP)), rcol)
			else:
				House._hip_cap(mb, a3 if a3.y < b3.y else b3, b3 if a3.y < b3.y else a3, rcol)


static func _v3(p: Vector2, y: float) -> Vector3:
	return Vector3(p.x, y, p.y)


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
