extends RefCounted
## V10 (25 Dec 2026): painted houses meet the ground softly, as the bare stone ones have since H2: dirt splashed a hand high on the plaster, a dark
## uneven line of soil on the ground, weeds and grass here and there. Less at doors, shop fronts and on piazzas, more at the back and in yards.
## On a slope the house stands on a base of honey stone (D7): the dirt then lies where that base meets the ground, and the plaster above it stays clean.
## On open earth the strip of dirt, the loose stones and the plants are those of the bare houses, laid from the same seed: a house that is plastered
## keeps them. Drawing only. Numbers in data/soft_foot.json.
## Each house's foot is kept until the house or something close by changes, and houses are put together by squares of ground, so a house that goes
## up a level costs that one house and its square. (Used by preload, without a class_name, as TownMarks is.)

static var cfg := {}
static var _mat: ShaderMaterial = null

var f: PlotField
var root: Node3D = null
var _kept := {}                          # a house's place -> [key, what came of it as one number, its part, its strip on open earth]
var _cells := {}                         # square of ground -> [key, node]
var made := 0                            # houses worked out afresh the last time, and squares put together (for checks)
var cells_made := 0
# where things lie, by 4 m squares
var _solid := {}                         # houses' outlines
var _paved := {}                         # the paving beside lanes: [outline, heights of its corners]
var _yards := {}                         # yards cut into the hill: [outline, height]
var _piazzas := []


static func ready() -> void:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/soft_foot.json"))


static func on() -> bool:
	return StoneRun.on("softfoot")


static func material() -> ShaderMaterial:
	if _mat == null:
		ready()
		_mat = ShaderMaterial.new()
		_mat.shader = load("res://shaders/soft_foot.gdshader")
		_mat.set_shader_parameter("noise_tex", load("res://textures/noise.png"))
		var v := func(a: Array) -> Vector3: return Vector3(a[0], a[1], a[2])
		_mat.set_shader_parameter("plaster", v.call(cfg.wall.plaster))
		_mat.set_shader_parameter("moss", v.call(cfg.wall.moss))
		_mat.set_shader_parameter("stone", v.call(cfg.wall.stone))
		_mat.set_shader_parameter("line_col", v.call(cfg.line))
		_mat.set_shader_parameter("soil", v.call(cfg.ground.soil))
		_mat.set_shader_parameter("k", Vector4(cfg.wall.high, cfg.line_m, cfg.wall.strong, cfg.ground.strong))
		_mat.set_shader_parameter("far", Vector2(cfg.fade, cfg.range))
	return _mat


# ---------------------------------------------------------------- how much there is (sums only, for the rule test)

## How much dirt lies at a spot of a wall: place = what lies there ("paved", "piazza", "yard", "earth"), front = the wall with the front door on
## a lane, look = the lane's look (1 the most earth, 5 the least).
static func amount(place: String, front: bool, wealth: String, look := 3) -> float:
	ready()
	var A: Dictionary = cfg.amount
	var k := float(A.at.get(place, 0.0)) * float(A.wealth.get(wealth, 1.0))
	if front:
		k *= float(A.front)
	if place == "paved":
		k *= float(A.lane[clampi(look, 1, 5) - 1])
	return clampf(k, 0.0, 1.0)


## What is left of it at `u` metres along a wall: gaps = [[middle, half width, what it is], ...]. Nothing in a doorway, a little at a shop front.
static func past_doors(u: float, gaps: Array) -> float:
	ready()
	var A: Dictionary = cfg.amount
	var k := 1.0
	for g: Array in gaps:
		var d := absf(u - float(g[0])) - float(g[1])
		if str(g[2]) == "door":
			k = minf(k, smoothstep(float(A.door_clear), float(A.door_clear) + float(A.door_soft), d))
		else:
			k = minf(k, lerpf(float(A.shop), 1.0, smoothstep(0.0, float(A.door_soft), d)))
	return k


# ---------------------------------------------------------------- what lies where

static func _note(grid: Dictionary, poly: PackedVector2Array, what) -> void:
	var box := Rect2(poly[0], Vector2.ZERO)
	for p in poly:
		box = box.expand(p)
	for ix in range(floori(box.position.x / 4.0), floori(box.end.x / 4.0) + 1):
		for iz in range(floori(box.position.y / 4.0), floori(box.end.y / 4.0) + 1):
			grid.get_or_add(Vector2i(ix, iz), []).append(what)


static func _sq(p: Vector2) -> Vector2i:
	return Vector2i(floori(p.x / 4.0), floori(p.y / 4.0))


func _look_round(piazzas: Array) -> void:
	_solid = {}
	_paved = {}
	_yards = {}
	_piazzas = piazzas
	for h in f.plots.houses:
		var q := PackedVector2Array(h.poly)
		_note(_solid, q, q)
	for w in f.plots.wedges:
		var q := PackedVector2Array(w)
		_note(_paved, q, q)
	for yd in f.yards:
		var q := PackedVector2Array(yd.poly)
		_note(_yards, q, [q, float(yd.y)])


## The paving beside a lane at a spot, as it is drawn: two flat triangles. NAN: none here.
func _paving_y(p: Vector2) -> float:
	for w: PackedVector2Array in _paved.get(_sq(p), []):
		for t in ([[0, 1, 2], [0, 2, 3]] if w.size() > 3 else [[0, 1, 2]]):
			var a := w[t[0]]
			var b := w[t[1]]
			var c := w[t[2]]
			var all := (b - a).cross(c - a)
			if absf(all) < 0.0001:
				continue
			var kb := (p - a).cross(c - a) / all
			var kc := (b - a).cross(p - a) / all
			if kb >= -0.001 and kc >= -0.001 and kb + kc <= 1.001:
				return f._pave_y(a) * (1.0 - kb - kc) + f._pave_y(b) * kb + f._pave_y(c) * kc
	return NAN


## The surface at a spot beside a wall: [what it is, its height, the lane's look]. "" = nothing may lie here.
func spot(p: Vector2) -> Array:
	for q: PackedVector2Array in _solid.get(_sq(p), []):
		if Geometry2D.is_point_in_polygon(p, q):
			return ["", 0.0, 0]
	for y: Array in _yards.get(_sq(p), []):
		if Geometry2D.is_point_in_polygon(p, y[0]):
			return ["yard", float(y[1]) + 0.02, 0]
	for z: Vector2 in _piazzas:
		if p.distance_squared_to(z) < 1600.0 and p.distance_to(z) <= Towns.rim(z, (p - z).angle()) + 0.1:
			return ["piazza", PlotField.height(p.x, p.y) + 0.065, 0]
	var ns: Array = f.plots.nearest_sample(p)
	var look := 0
	if int(ns[0]) >= 0 and f._lane_looks.has(ns[0]):
		var L: PackedInt32Array = f._lane_looks[ns[0]]
		if not L.is_empty():
			look = L[mini(int(ns[1]), L.size() - 1)]
	var y := _paving_y(p)
	if is_finite(y):
		return ["paved", y + 0.036, look]
	if int(ns[0]) >= 0 and int(ns[0]) < f.lane_ys.size() and float(ns[2]) < f.plots.half_w + 0.6:
		var pts: PackedVector2Array = f.plots.lines[ns[0]].pts
		var ys = f.lane_ys[ns[0]]
		for k in [int(ns[1]) - 1, int(ns[1])]:
			if k < 0 or k + 1 >= pts.size():
				continue
			var ab := pts[k + 1] - pts[k]
			var t := (p - pts[k]).dot(ab) / maxf(ab.length_squared(), 0.0001)
			if t >= 0.0 and t <= 1.0 and absf((p - pts[k]).cross(ab.normalized())) <= f.plots.half_w + 0.02:
				if absf(float(ys[k + 1]) - float(ys[k])) / maxf(ab.length(), 0.01) > PlotField.STEP_GRADE:
					return ["", 0.0, 0]                                # a lane of steps: each of them is its own stone
				return ["paved", lerpf(float(ys[k]), float(ys[k + 1]), t) + 0.036, look]
	var g := DrawnGround.at(p)
	var gy := maxf(g.x + g.z, PlotField.height(p.x, p.y) if not Levelling.pads.is_empty() else -INF)
	return ["" if gy < 0.25 else "earth", gy, 0]


# ---------------------------------------------------------------- one house

## Everything along a painted house's walls: the mesh's points and triangles; its plants go to those of `foot`.
func _part(h: Dictionary, foot: LaneStone.Foot) -> Dictionary:
	var out := {"v": PackedVector3Array(), "uv": PackedVector2Array(), "uv2": PackedVector2Array(), "c": PackedColorArray(), "i": PackedInt32Array()}
	var info: Dictionary = (f.house_nodes[h.key] as Node).get_meta("info", {})
	var B: Dictionary = f.plots.cfg.hill.base
	var step := float(cfg.step)
	var high := float(cfg.wall.high)
	var P: Dictionary = cfg.plants
	var plinth := bool(info.get("plinth", false))
	var cnt: int = (h.local as Array).size()
	var walls := []
	for i in cnt:
		walls.append(f._wall(h, i))
	for i in cnt:
		var w: Dictionary = walls[i]
		if w.len < 0.5 or w.face == "party":
			continue
		var o: Vector2 = w.out
		var gaps := []
		if i < (info.get("walls", []) as Array).size():
			for bay in info.walls[i].bays:
				var what := str(bay.ground)
				if what in ["door", "archdoor"]:
					gaps.append([float(bay.u), DoorStepsView.half_of(bay), "door"])
				elif what in ["shop", "boat"]:
					gaps.append([float(bay.u), DoorStepsView.half_of(bay), "shop"])
		var n := maxi(1, ceili(float(w.len) / step))
		var S := []                                               # along the wall: [place, height, how much, metres along]
		for k in n + 1:
			var u := float(w.len) * k / n
			var at: Vector2 = (w.p as Vector2) + (w.dir as Vector2) * clampf(u, 0.05, float(w.len) - 0.05) + o * 0.2
			var s := spot(at)
			var much := 0.0
			if s[0] != "":
				much = amount(s[0], i == 0 and w.face == "lane", str(h.wealth), int(s[2])) * past_doors(u, gaps)
				if much > 0.0 and f.door_steps.on_steps(at, 0.05):
					much = 0.0
			S.append([s[0], float(s[1]), much, u])
		for k in range(1, n):                                    # a spot with nothing beside others that have a height takes theirs, so no strip dives
			if S[k][0] == "":
				S[k][1] = S[k - 1][1]
		if S[0][0] == "" and n > 0:
			S[0][1] = S[1][1]
		if S[n][0] == "":
			S[n][1] = S[n - 1][1]
		var fy := float(h.floor_y)
		var lean: float = float(B.batter_lane) if w.face == "lane" else float(B.batter)
		var off := func(y: float) -> float:                       # how far out the wall's face lies at this height
			if y < fy - 0.01:
				return minf(float(B.batter_max), lean * (fy - y)) + 0.045
			return 0.062 if plinth and y < fy + 0.64 else 0.014
		for k in n:
			var a: Array = S[k]
			var b: Array = S[k + 1]
			if (a[2] <= 0.0 and b[2] <= 0.0) or absf(a[1] - b[1]) > 0.7:
				continue
			var pa: Vector2 = (w.p as Vector2) + (w.dir as Vector2) * float(a[3])
			var pb: Vector2 = (w.p as Vector2) + (w.dir as Vector2) * float(b[3])
			# up the wall: cut where stone and plaster meet, and at the top of a low stone foot
			var from := [float(a[1]) - 0.02, float(b[1]) - 0.02]
			var to := [float(a[1]) + high, float(b[1]) + high]
			var cuts := [[from[0], from[1]]]
			for y: float in ([fy - 0.012, fy, fy + 0.638, fy + 0.65] if plinth else [fy - 0.012, fy]):
				if y > maxf(from[0], from[1]) + 0.005 and y < minf(to[0], to[1]) - 0.005:
					cuts.append([y, y])
			cuts.append([to[0], to[1]])
			for c in cuts.size() - 1:
				var y0: Array = cuts[c]
				var y1: Array = cuts[c + 1]
				var q := []
				for e in [[pa, y0[0], a], [pb, y0[1], b], [pb, y1[1], b], [pa, y1[0], a]]:
					var r: Vector2 = (e[0] as Vector2) + o * float(off.call(float(e[1]) + (0.002 if c > 0 and e[1] in y0 else -0.002)))
					q.append([Vector3(r.x, e[1], r.y), Vector2(e[2][3], float(e[1]) - float(e[2][1])), Vector2(1.0, float(e[1]) - fy), Color(e[2][2], 1.0 if plinth else 0.0, 0.0)])
				_quad(out, q)
			# out over the ground
			if a[0] == "" or b[0] == "":
				continue
			var wa := float(cfg.ground.wide.get(a[0], 0.3))
			var wb := float(cfg.ground.wide.get(b[0], 0.3))
			var ia := pa + o * maxf(0.0, off.call(a[1]) - 0.05)
			var ib := pb + o * maxf(0.0, off.call(b[1]) - 0.05)
			var oa := ia + o * wa
			var ob := ib + o * wb
			_quad(out, [_g(ia, a, 0.0, wa, a[1]), _g(ib, b, 0.0, wb, b[1]), _g(ob, b, 1.0, wb, _out_y(ob, b)), _g(oa, a, 1.0, wa, _out_y(oa, a))])
		# round an outward corner the soil goes on
		var w2: Dictionary = walls[(i + 1) % cnt]
		var last: Array = S[n]
		if w2.len >= 0.5 and w2.face != "party" and o.dot(w2.dir) < -0.2 and last[2] > 0.0 and last[0] != "":
			var wd := float(cfg.ground.wide.get(last[0], 0.3))
			var at: Vector2 = w.q
			var o2: Vector2 = w2.out
			var mid := at + (o + o2).normalized() * wd
			_quad(out, [_g(at, last, 0.0, wd, last[1]), _g(at + o * wd, last, 1.0, wd, _out_y(at + o * wd, last)), _g(mid, last, 1.0, wd, _out_y(mid, last)), _g(at + o2 * wd, last, 1.0, wd, _out_y(at + o2 * wd, last))])
		# weeds and grass in the corner, where the bare houses' strip does not come
		var rng := RandomNumberGenerator.new()
		rng.seed = hash([(w.p as Vector2).snapped(Vector2(0.01, 0.01)), "soft foot"])
		var tries := int(ceil(float(w.len) * 1.0))
		for t in tries:
			var u := rng.randf() * float(w.len)
			var dice := rng.randf()
			var many := rng.randi_range(int(P.clump[0]), int(P.clump[1]))
			var s: Array = S[clampi(roundi(u / float(w.len) * n), 0, n)]
			var want := float(P.clumps_per_m.get(s[0], 0.0)) * float(s[2]) * float(w.len) / tries
			if gaps.any(func(g): return absf(u - float(g[0])) < float(g[1]) + float(P.door)):
				want = 0.0
			for m in many:
				var weed := rng.randf() < float(P.weeds)
				var du := rng.randf_range(-0.22, 0.22)
				var away := lerpf(float(P.out[0]), float(P.out[1]), rng.randf())
				var Z: Array = P.size_yard if s[0] == "yard" else P.size_paved
				var size := lerpf(float(Z[0]), float(Z[1]), pow(rng.randf(), 1.6))
				var turn := rng.randf() * TAU
				if dice >= want:
					continue
				var p: Vector2 = (w.p as Vector2) + (w.dir as Vector2) * clampf(u + du, 0.05, float(w.len) - 0.05) + o * (maxf(0.0, off.call(s[1]) - 0.03) + away)
				var g := spot(p)
				if g[0] == "" or f.door_steps.on_steps(p, 0.1):
					continue
				foot.plants_at["weed" if weed else "tuft"].append(Transform3D(Basis(Vector3.UP, turn).scaled(Vector3.ONE * size), Vector3(p.x, float(g[1]) - 0.015, p.y)))
	return out


## The ground's height at the strip's outer edge: that of the same kind of ground there, or the wall's own spot's.
func _out_y(p: Vector2, s: Array) -> float:
	var g := spot(p)
	return float(g[1]) if g[0] != "" and absf(float(g[1]) - float(s[1])) < 0.25 else float(s[1])


static func _g(p: Vector2, s: Array, across: float, wide: float, y: float) -> Array:
	return [Vector3(p.x, y + 0.012, p.y), Vector2(s[3], across), Vector2(0.0, wide), Color(s[2], 0.0, 0.0)]


static func _quad(out: Dictionary, q: Array) -> void:
	var n: int = (out.v as PackedVector3Array).size()
	for e: Array in q:
		out.v.append(e[0])
		out.uv.append(e[1])
		out.uv2.append(e[2])
		out.c.append(e[3])
	out.i.append_array(PackedInt32Array([n, n + 1, n + 2, n, n + 2, n + 3]))


# ---------------------------------------------------------------- the whole town

func forget() -> void:
	_kept = {}
	for k in _cells:
		if is_instance_valid(_cells[k][1]):
			(_cells[k][1] as Node).queue_free()
	_cells = {}


## Does it lie there already (not swept away with an old town)?
func lies() -> bool:
	return not _cells.is_empty() and is_instance_valid(root)


## list: every house that stands, bare or painted. piazzas: their middles. sig: what the town's lanes, paving, piazzas and houses are drawn from, as
## one number (when that changes each house is looked at again). me: this drawing's number (Pace). False: not wanted any more.
func draw(parent: Node3D, list: Array, piazzas: Array, sig: int, me: int) -> bool:
	ready()
	root = parent
	made = 0
	cells_made = 0
	var looked := false
	var cell := float(cfg.cell)
	var by := {}
	var still := {}
	for h in list:
		var id := str(h.m)
		var bare: bool = f.house_bare(h)
		var key := hash([sig, h.key, bare])
		var was: Array = _kept.get(id, [])
		if was.is_empty() or was[0] != key:
			if f.pace.over() and await f.pace.gone("feet", me):
				return false
			if not looked:
				_look_round(piazzas)
				looked = true
			var foot := LaneStone.Foot.new(f._ground_y)
			f._earth_foot(foot, h, _solid, piazzas)
			var part := {} if bare else _part(h, foot)
			made += 1
			was = [key, hash([part, foot.mb.surf, foot.stones, foot.plants_at]), part, foot]
		still[id] = was
		by.get_or_add(Vector2i(floori((h.m as Vector2).x / cell), floori((h.m as Vector2).y / cell)), []).append(was)
	_kept = still
	for k in _cells.keys():
		if not by.has(k):
			_away(k)
	for k in by:
		var key := hash((by[k] as Array).map(func(e: Array) -> int: return e[1]))
		if _cells.has(k) and _cells[k][0] == key:
			continue
		if f.pace.over() and await f.pace.gone("feet", me):
			return false
		if _cells.has(k):
			_away(k)
		_cells[k] = [key, _put(k, by[k])]
		cells_made += 1
	return true


func _away(k: Vector2i) -> void:
	(_cells[k][1] as Node3D).visible = false
	(_cells[k][1] as Node).queue_free()
	_cells.erase(k)


## One square's houses: the dirt on walls and ground as one mesh, and the strips on open earth, the stones and all plants together.
func _put(k: Vector2i, parts: Array) -> Node3D:
	var node := Node3D.new()
	node.name = "Soft_%d_%d" % [k.x, k.y]
	root.add_child(node)
	var A := {"v": PackedVector3Array(), "uv": PackedVector2Array(), "uv2": PackedVector2Array(), "c": PackedColorArray(), "i": PackedInt32Array()}
	var foot := LaneStone.Foot.new(f._ground_y)
	for e: Array in parts:
		var its: LaneStone.Foot = e[3]
		foot.any = foot.any or its.any
		foot.mb.merge(its.mb)
		foot.stones.append_array(its.stones)
		for kind in foot.plants_at:
			foot.plants_at[kind].append_array(its.plants_at[kind])
		var o: Dictionary = e[2]
		if o.is_empty():
			continue
		var n: int = (A.v as PackedVector3Array).size()
		A.v.append_array(o.v)
		A.uv.append_array(o.uv)
		A.uv2.append_array(o.uv2)
		A.c.append_array(o.c)
		for i: int in o.i:
			A.i.append(n + i)
	var sw := StoneWall.new(7)
	foot.commit(node, sw, StoneWall.tint(Origins.colour(Origins.of_island("Capraia"))))
	sw.commit(node)
	if A.v.is_empty():
		return node
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = A.v
	arr[Mesh.ARRAY_TEX_UV] = A.uv
	arr[Mesh.ARRAY_TEX_UV2] = A.uv2
	arr[Mesh.ARRAY_COLOR] = A.c
	arr[Mesh.ARRAY_INDEX] = A.i
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mi := MeshInstance3D.new()
	mi.name = "SoftFoot"
	mi.mesh = mesh
	mi.material_override = material()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = float(cfg.range) + float(cfg.cell)
	node.add_child(mi)
	return node
