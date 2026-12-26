extends RefCounted
## V10 (25 and 26 Dec 2026): painted houses meet the ground softly, as Adam's picture docs/mockups/house-foot has it: a soft shade in the corner of wall
## and ground, a low stain of damp on the plaster, soil in the joints of the paving, flat loose stones on open earth and in yards, weeds and grass here
## and there. Less at doors, shop fronts and on piazzas, more at the back and in yards; none on steps and quays.
## On a slope the house stands on a base of honey stone (D7): the dirt then lies where that base meets the ground, and the plaster above it stays clean.
## On open earth lies the strip of dirt of the bare houses, laid from the same seed, only thinner. Drawing only. Numbers in data/soft_foot.json.
## Each house's foot is kept until the house or something close by changes, and houses are put together by squares of ground, so a house that goes
## up a level costs that one house and its square. (Used by preload, without a class_name, as TownMarks is.)
## KA1 (26 Dec 2026): the houses of bare stone (level 1) get it too, but only where their walls meet paving: on open earth they keep the strip they had, and
## their stone takes a fainter damp of its own (`bare` in the data), never the stain of the plaster.

const MID := 0.45                         # the strip on the ground has a point here too, as a share of its width: open ground is rounded

static var cfg := {}
static var _mat: ShaderMaterial = null

var f                                     # the PlotField (or a stand-in of the rule test)
var root: Node3D = null
var _kept := {}                          # a house's place -> [key, what came of it as one number, its part, its strip on open earth]
var _cells := {}                         # square of ground -> [key, node]
var made := 0                            # houses worked out afresh the last time, and squares put together (for checks)
var cells_made := 0
# where things lie, by 4 m squares
var _solid := {}                         # houses' outlines
var _paved := {}                         # the paving beside lanes: [outline, heights of its corners, box]
var _ways := {}                          # 2 m squares with a lane in or beside them
var _ways_of := 0                          # the lanes they were worked out for
var _yards := {}                         # yards cut into the hill: [outline, height]
var _quays := {}                         # quays: their outlines (nothing lies there)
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
		_mat.render_priority = 1                              # over the bare houses' strip of dirt, which would hide it
		_mat.set_shader_parameter("noise_tex", load("res://textures/noise.png"))
		var v := func(a: Array) -> Vector3: return Vector3(a[0], a[1], a[2])
		_mat.set_shader_parameter("plaster", v.call(cfg.wall.plaster))
		_mat.set_shader_parameter("moss", v.call(cfg.wall.moss))
		_mat.set_shader_parameter("stone", v.call(cfg.wall.stone))
		_mat.set_shader_parameter("shade_col", v.call(cfg.shade.colour))
		_mat.set_shader_parameter("shade_much", Vector2(cfg.shade.much[0], cfg.shade.much[1]))
		_mat.set_shader_parameter("least", float(cfg.shade.least))
		_mat.set_shader_parameter("soil", v.call(cfg.ground.soil))
		_mat.set_shader_parameter("joint_soil", v.call(cfg.ground.joint))
		_mat.set_shader_parameter("k", Vector4(cfg.wall.high, cfg.shade.reach, cfg.wall.strong, cfg.ground.strong))
		_mat.set_shader_parameter("damp", Vector4(cfg.wall.low, 1.0 / float(cfg.wall.along), cfg.wall.blotchy, 0.0))      # Y3
		_mat.set_shader_parameter("bare_stone", v.call(cfg.bare.stone))      # KA1
		_mat.set_shader_parameter("bare_moss", v.call(cfg.bare.moss))
		_mat.set_shader_parameter("bare_k", Vector2(cfg.bare.high, cfg.bare.strong))
		_mat.set_shader_parameter("far", Vector4(cfg.shade.far[0], cfg.shade.far[1], cfg.shade.far[2], 0.0))
		_corners()
		_mat.set_shader_parameter("gone", Vector2(cfg.fade, cfg.range))
		LaneStone.ready()
		StoneWall.ready()
		var floors: Dictionary = StoneWall.cfg.floors
		var its: Dictionary = floors[LaneStone.cfg.paving]     # (the picture the lanes are paved with: where its joints are)
		_mat.set_shader_parameter("map_tex", load(its.m))
		_mat.set_shader_parameter("paving_scale", 1.0 / float(its.tile_m))
	return _mat


static var _dark_corners := true          # does the game draw its own soft dark in corners? (Look: contact_shade)

## The game's soft dark in corners (scripts/quality.gd) goes on or off: with it the foot's own shade is only a hint close by.
static func corners(there: bool) -> void:
	_dark_corners = there
	if _mat != null:
		_corners()


static func _corners() -> void:
	var N: Array = cfg.shade.near
	_mat.set_shader_parameter("near", Vector4(N[0], N[1], N[2] if _dark_corners else 1.0, N[3] if _dark_corners else 1.0))
	_mat.set_shader_parameter("most", float(N[4]))
	_mat.set_shader_parameter("corner_dark", 1.0 if _dark_corners else 0.0)
	_mat.set_shader_parameter("lift", Vector2(float(cfg.shade.lift[0]) if _dark_corners else 0.0, cfg.shade.lift[1]))
	var U: Array = cfg.shade.sunny
	_mat.set_shader_parameter("sunny", Vector4(U[0], U[1], U[2], U[3]))
	_mat.set_shader_parameter("least_sun", float(U[4]))


static var _yard_mat: ShaderMaterial = null

## The ground of a yard cut into the hill: earth and fine gravel.
static func yard_material() -> ShaderMaterial:
	if _yard_mat == null:
		ready()
		var Y: Dictionary = cfg.yard
		_yard_mat = ShaderMaterial.new()
		_yard_mat.shader = load("res://shaders/yard_earth.gdshader")
		_yard_mat.set_shader_parameter("noise_tex", load("res://textures/noise.png"))
		_yard_mat.set_shader_parameter("earth_tex", load("res://textures/paving/yard_earth_c.jpg"))
		_yard_mat.set_shader_parameter("stones_tex", load("res://textures/paving/yard_stones.png"))
		for k in ["colour", "damp", "pebble"]:
			_yard_mat.set_shader_parameter(k, Color(Y[k][0], Y[k][1], Y[k][2]))
		_yard_mat.set_shader_parameter("tile", float(Y.tile_m))
		_yard_mat.set_shader_parameter("share", Vector2(Y.share[0], Y.share[1]))
		_yard_mat.set_shader_parameter("reach", Vector2(Y.reach[0], Y.reach[1]))
		_yard_mat.set_shader_parameter("lift", Vector2(Y.lift[0], Y.lift[1]))
		for k in ["punch", "bump", "edge_dark", "heap"]:
			_yard_mat.set_shader_parameter(k, float(Y[k]))
	return _yard_mat


## A yard's floor into `mb`: its middle, and a border round it, so that every point knows how far it is from the nearest wall round the yard
## (the pebbles gather there). q = its four corners, y = its height.
static func yard_floor(mb: MeshBuilder, q: Array, y: float) -> void:
	var w := (q[0] as Vector2).distance_to(q[1])
	var d := (q[0] as Vector2).distance_to(q[3])
	var rim := minf(1.0, minf(w, d) * 0.45)
	var a: Vector2 = ((q[1] as Vector2) - q[0]) / maxf(w, 0.01) * rim
	var b: Vector2 = ((q[3] as Vector2) - q[0]) / maxf(d, 0.01) * rim
	var i := [q[0] + a + b, q[1] - a + b, q[2] - a - b, q[3] + a - b]
	var at := func(p: Vector2) -> Vector3: return Vector3(p.x, y, p.y)
	var no := Vector2.ZERO
	var far := Vector2(rim, 0.0)
	mb.quad("yard_earth", at.call(i[0]), at.call(i[1]), at.call(i[2]), at.call(i[3]), Vector3.UP, Color.WHITE, [far, far, far, far])
	for k in 4:
		var n := (k + 1) % 4
		mb.quad("yard_earth", at.call(q[k]), at.call(q[n]), at.call(i[n]), at.call(i[k]), Vector3.UP, Color.WHITE, [no, no, far, far])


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


## The same, each sum done once.
static var _sums := {}
static func _much(place: String, front: bool, wealth: String, look: int) -> float:
	var key := [place, front, wealth, look]
	if not _sums.has(key):
		_sums[key] = amount(place, front, wealth, look)
	return _sums[key]


## What is left of it at `u` metres along a wall: gaps = [[middle, half width, what it is], ...]. Nothing in a doorway; a little on the ground before
## a shop front, but not on the wall: there is none, the opening lies there.
static func past_doors(u: float, gaps: Array, on_wall := false) -> float:
	ready()
	var A: Dictionary = cfg.amount
	var k := 1.0
	for g: Array in gaps:
		var d := absf(u - float(g[0])) - float(g[1])
		if on_wall or str(g[2]) == "door":
			k = minf(k, smoothstep(float(A.door_clear), float(A.door_clear) + float(A.door_soft), d))
		else:
			k = minf(k, lerpf(float(A.shop), 1.0, smoothstep(0.0, float(A.door_soft), d)))
	return k


## Where along a wall the dirt is worked out: every `step` metres, and at both edges of each opening, so that none is left hanging in a doorway.
static func places(length: float, step: float, gaps: Array) -> PackedFloat32Array:
	ready()
	var all := []
	var n := maxi(1, ceili(length / step))
	if gaps.is_empty():
		var even := PackedFloat32Array()
		for k in n + 1:
			even.append(length * k / n)
		return even
	for g: Array in gaps:
		var half := float(g[1]) + float(cfg.amount.door_clear)
		for u: float in [float(g[0]) - half, float(g[0]) + half]:
			if u > 0.05 and u < length - 0.05:
				all.append(u)
	var edges := all.duplicate()
	for k in n + 1:
		var u := length * k / n
		if k == 0 or k == n or edges.all(func(e: float) -> bool: return absf(e - u) > 0.15):
			all.append(u)
	all.sort()
	return PackedFloat32Array(all)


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


## here (try 3): the 4 m squares by the houses; the paving anywhere else is left out, as nobody asks for it. Empty: all of it.
func _look_round(piazzas: Array, here := {}) -> void:
	_solid = {}
	_paved = {}
	_yards = {}
	_quays = {}
	_piazzas = piazzas
	var lanes := hash((f.plots.lines as Array).map(func(l) -> int: return hash(l.pts)))      # (26 Dec: the squares lanes run through are kept while the lanes stay)
	if lanes != _ways_of:
		_ways = {}
	for l in (f.plots.lines if lanes != _ways_of else []):    # (within 2 m and more of a lane's middle: its paving does not reach further)
		var last := Vector2i(1 << 20, 0)
		for p: Vector2 in l.pts:
			var q := Vector2i(floori(p.x / 2.0), floori(p.y / 2.0))
			if q != last:
				last = q
				for ix in 3:
					for iz in 3:
						_ways[Vector2i(q.x + ix - 1, q.y + iz - 1)] = true
	_ways_of = lanes
	for h in f.plots.houses:
		var q := PackedVector2Array(h.poly)
		_note(_solid, q, q)
	for w in f.plots.wedges:
		if not here.is_empty() and not here.has(_sq(((w[0] as Vector2) + (w[2] as Vector2)) * 0.5)):
			continue
		var q := PackedVector2Array(w)
		var box := Rect2(q[0], Vector2.ZERO)
		for p in q:
			box = box.expand(p)
		_note(_paved, q, [q, [NAN], box.grow(0.03)])                          # (the heights of its corners: asked for when somebody needs them)
	for yd in f.yards:
		var q := PackedVector2Array(yd.poly)
		_note(_yards, q, [q, float(yd.y)])
	for qu in f.quays().standing():
		var q := PackedVector2Array(qu.poly)
		_note(_quays, q, q)


## Is this spot on a quay? (V10: no dirt, stones or weeds there.)
func on_quay(p: Vector2) -> bool:
	for q: PackedVector2Array in _quays.get(_sq(p), []):
		if Geometry2D.is_point_in_polygon(p, q):
			return true
	return false


## The paving beside a lane at a spot, as it is drawn: two flat triangles. NAN: none here.
func _paving_y(p: Vector2) -> float:
	for e: Array in _paved.get(_sq(p), []):
		if not (e[2] as Rect2).has_point(p):
			continue
		var w: PackedVector2Array = e[0]
		if not Geometry2D.is_point_in_polygon(p, w) and not Geometry2D.is_point_in_polygon(p + (w[0] - p).normalized() * 0.02, w):
			continue
		var ys: Array = e[1]
		if is_nan(ys[0]):
			ys.clear()
			for q in w:
				ys.append(f._pave_y(q))
		for t in ([[0, 1, 2], [0, 2, 3]] if w.size() > 3 else [[0, 1, 2]]):
			var a := w[t[0]]
			var ab := w[t[1]] - a
			var ac := w[t[2]] - a
			var all := ab.cross(ac)
			if absf(all) < 0.0001:
				continue
			var kb := (p - a).cross(ac) / all
			var kc := ab.cross(p - a) / all
			if kb >= -0.01 and kc >= -0.01 and kb + kc <= 1.01:
				return float(ys[t[0]]) * (1.0 - kb - kc) + float(ys[t[1]]) * kb + float(ys[t[2]]) * kc
	return NAN


## Does a house stand here?
func _inside(p: Vector2) -> bool:
	for q: PackedVector2Array in _solid.get(_sq(p), []):
		if Geometry2D.is_point_in_polygon(p, q):
			return true
	return false


## The look (1 to 5) of the lane nearest to a spot; 0: none near.
func _look_at(p: Vector2) -> int:
	var ns: Array = f.plots.nearest_sample(p)
	if int(ns[0]) >= 0 and f._lane_looks.has(ns[0]):
		var L: PackedInt32Array = f._lane_looks[ns[0]]
		if not L.is_empty():
			return L[mini(int(ns[1]), L.size() - 1)] % 10      # (Y3: the last figure is the look, the rest says which island's stone; every lane counted as the finest)
	return 0


## The surface at a spot beside a wall: [what it is, its height, -1 where the lane's look tells how much dirt there is]. "" = nothing may lie here.
## measured = false (KA1): open earth comes back without its height (NAN), which costs more than the question what lies here.
func spot(p: Vector2, measured := true) -> Array:
	var q := _sq(p)                                           # (its square is worked out once, and an empty one asked no further)
	if (_solid.has(q) and _inside(p)) or (_quays.has(q) and on_quay(p)):
		return ["", 0.0, 0]
	if _yards.has(q):
		for y: Array in _yards[q]:
			if Geometry2D.is_point_in_polygon(p, y[0]):
				return ["yard", float(y[1]) + 0.02, 0]
	for z: Vector2 in _piazzas:
		if p.distance_squared_to(z) < 1600.0 and p.distance_to(z) <= Towns.rim(z, (p - z).angle()) + 0.1:
			return ["piazza", PlotField.height(p.x, p.y) + 0.065, 0]
	var y := _paving_y(p) if _paved.has(q) else NAN
	if is_finite(y):
		return ["paved", y + 0.036, -1]
	var ns: Array = f.plots.nearest_sample(p) if _ways.has(Vector2i(floori(p.x / 2.0), floori(p.y / 2.0))) else [-1, 0, 99.0]   # (which lane is nearest costs more than all the rest)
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
				return ["paved", lerpf(float(ys[k]), float(ys[k + 1]), t) + 0.036, -1]
	if not measured:
		return ["earth", NAN, 0]
	var gy := _earth_y(p)
	return ["" if gy < 0.25 else "earth", gy, 0]


## The open ground as it is drawn.
static func _earth_y(p: Vector2) -> float:
	var g := DrawnGround.at(p)
	return maxf(g.x + g.z, PlotField.height(p.x, p.y)) if Levelling.near(p) else g.x + g.z      # (try 3: only close to a levelled piazza or quay is it another height)


# ---------------------------------------------------------------- one house

## Everything along a house's walls: the mesh's points and triangles, and the plants and loose stones.
## bare (KA1): a house of bare stone: only where paving lies before it (bare.at), and nothing at all along a wall that has none.
func _part(h: Dictionary, bare := false) -> Dictionary:
	var spots := {}                                              # try 3: walls with open earth before them: the places along them, and the ground across the strip at each, for the thin strip of earth
	var strips := {}
	var small := {"grass": [], "leafy": [], "chip": []}          # what stands and lies there: [place and size, colour]
	var Ch: Dictionary = cfg.chips
	var V := PackedVector3Array()                                 # (plain typed arrays: a third of the time of ones inside a dictionary)
	var UV := PackedVector2Array()
	var UV2 := PackedVector2Array()
	var C := PackedColorArray()
	var I := PackedInt32Array()
	var info: Dictionary = (f.house_nodes[h.key] as Node).get_meta("info", {})
	var B: Dictionary = f.plots.cfg.hill.base
	var step := float(cfg.step)
	var high := float(cfg.wall.high)
	var most := float(B.batter_max)
	var wealth := str(h.wealth)
	var only: Array = cfg.bare.at if bare else []
	var ledge := 0.004 if bare else 0.045                        # (with 4 cm more the dirt began that far from the bare stone, and a thin line of clean paving lay between)
	var inside := -0.05 if bare else 0.0                         # (the strip on the ground begins 5 cm inside the wall, and the drawing leaves those 5 cm out)
	var its_wall := 0.0 if bare else 1.0                         # (the points' alpha tells the drawing which kind of wall it is)
	var P: Dictionary = cfg.plants
	var P_most := float((P.clumps_per_m as Dictionary).values().max())
	var P_door := float(P.door)
	var P_out: Array = P.out
	var P_nook := float(P.yard_nook)
	var P_ends := float(P.ends[0])
	var P_near := float(P.ends[1])
	var WIDE: Dictionary = cfg.ground.wide
	var plinth := bool(info.get("plinth", false))
	var cnt: int = (h.local as Array).size()
	var walls := []
	var ends := []                                               # what lies at each end of each wall: at an outward corner the soil goes round only over the same ground
	for i in cnt:
		var w: Dictionary = f._wall(h, i)
		walls.append(w)
		ends.append([] if w.len < 0.5 or w.face == "party" else [spot(_beside(w, 0.0), not bare), spot(_beside(w, float(w.len)), not bare)])
	for i in cnt:
		var w: Dictionary = walls[i]
		if (ends[i] as Array).is_empty():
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
		var level: bool = ends[i][0][0] == "yard" and ends[i][1][0] == "yard" and ends[i][0][1] == ends[i][1][1]      # (a yard is flat: half as many places will do)
		var us := places(float(w.len), step * (2.0 if level else 1.0), gaps)
		var n := us.size() - 1
		var look := -1                                            # of the lane before this wall: asked for once
		var its_kind := ""
		var its_much := 0.0
		var S := []                                               # along the wall: [place, height, how much on the wall, metres along, how much on the ground]
		for k in n + 1:
			var u := us[k]
			var at := _beside(w, u)
			var s: Array = ends[i][0] if k == 0 or (level and k < n) else (ends[i][1] if k == n else spot(at, not bare))
			var much := 0.0
			if s[0] != "" and (not bare or s[0] in only):
				if int(s[2]) < 0 and look < 0:
					look = _look_at(at)
				if s[0] != its_kind:
					its_kind = s[0]
					its_much = _much(s[0], i == 0 and w.face == "lane", wealth, look if int(s[2]) < 0 else 0)
				much = its_much
				if much > 0.0 and is_finite(f.door_steps.height(at)):
					much = 0.0
			if gaps.is_empty() or much == 0.0:
				S.append([s[0], float(s[1]), much, u, much])
			else:
				S.append([s[0], float(s[1]), much * past_doors(u, gaps, true), u, much * past_doors(u, gaps)])
		if bare and not S.any(func(s: Array) -> bool: return s[2] > 0.0 or s[4] > 0.0):
			continue
		for s: Array in (S if bare else []):                     # (the open earth beside the paving: only here is its height wanted)
			if is_nan(s[1]):
				s[1] = _earth_y(_beside(w, s[3]))
		var earthy := not bare and S.any(func(s: Array) -> bool: return s[0] == "earth")
		for k in range(1, n):                                    # a spot with nothing beside others that have a height takes theirs, so no strip dives
			if S[k][0] == "":
				S[k][1] = S[k - 1][1]
		if S[0][0] == "" and n > 0:
			S[0][1] = S[1][1]
		if S[n][0] == "":
			S[n][1] = S[n - 1][1]
		var fy := float(h.floor_y)
		var lean: float = float(B.batter_lane) if w.face == "lane" else float(B.batter)
		# at an outward corner the base stands out on both sides: this wall goes on as far as the next one's face
		var before := (i + cnt - 1) % cnt
		var after := (i + 1) % cnt
		var next_out := [walls[before].out, walls[after].out]
		var next_lean := [float(B.batter_lane) if walls[before].face == "lane" else float(B.batter), float(B.batter_lane) if walls[after].face == "lane" else float(B.batter)]
		var slant := [0.0 if (ends[before] as Array).is_empty() else minf((w.dir as Vector2).dot(next_out[0]), 0.0), 0.0 if (ends[after] as Array).is_empty() else maxf((w.dir as Vector2).dot(next_out[1]), 0.0)]      # (0: no outward corner at this end)
		for e in 2:
			if absf(slant[e]) < 0.5:
				slant[e] = 0.0
		for k in [0, n]:                                         # (on a slope the ground at that corner is not that under the plaster's corner)
			var e := 0 if k == 0 else 1
			var t := _shift(S[k][1], fy, lean, next_lean[e], most, plinth, slant[e], o.dot(next_out[e]), ledge) if S[k][0] == "earth" else 0.0
			if t != 0.0:
				var y := _earth_y(_beside(w, S[k][3]) + (w.dir as Vector2) * t)
				S[k][1] = clampf(y, float(S[k][1]) - 0.4, float(S[k][1]) + 0.4)
		# up the wall, column by column: cut where stone and plaster meet, and at the top of a low stone foot
		var rows := [fy - 0.012, fy, fy + 0.638, fy + 0.65] if plinth else [fy - 0.012, fy]
		var tall := rows.size() + 2
		var first := V.size()
		var stone := 1.0 if plinth else 0.0
		var p0: Vector2 = w.p
		var dir: Vector2 = w.dir
		for k in n + 1:
			var s: Array = S[k]
			var u: float = s[3]
			var c := p0 + dir * u
			var gy: float = s[1]
			var colour := Color(s[2], stone, 0.0, its_wall)
			var e := 0 if k == 0 else 1
			var turn := dir * float(slant[e]) if k == 0 or k == n else Vector2.ZERO
			for r in tall:
				var y := gy - 0.02 if r == 0 else (gy + high if r == tall - 1 else clampf(rows[r - 1], gy - 0.02, gy + high))
				var at := c + o * _face(y, fy, lean, most, plinth, ledge)
				if turn != Vector2.ZERO:
					at += dir * _shift(y, fy, lean, next_lean[e], most, plinth, slant[e], o.dot(next_out[e]), ledge)
				V.append(Vector3(at.x, y, at.y))
				UV.append(Vector2(u, y - gy))
				UV2.append(Vector2(1.0, y - fy))
				C.append(colour)
		# and out over the ground: how much soil at each place along the wall
		var soil := PackedFloat32Array()
		for s: Array in S:
			soil.append(s[4])
		for k in n:                                              # none where one kind of ground stops at a step up to another
			if not _goes_on(S[k], S[k + 1], maxf(0.3, us[k + 1] - us[k])):
				soil[k] = 0.0
				soil[k + 1] = 0.0
		var turns := false                                       # does it go on round the outward corner at this wall's far end?
		if not (ends[before] as Array).is_empty() and (walls[before].out as Vector2).dot(w.dir) < -0.2 and not _goes_on(ends[before][1], ends[i][0], 0.14):
			soil[0] = 0.0
		if not (ends[after] as Array).is_empty() and o.dot(walls[after].dir) < -0.2:
			turns = _goes_on(ends[i][1], ends[after][0], 0.14)
			if not turns:
				soil[n] = 0.0
		var flat := V.size()
		var outs := []                                           # the ground across the strip at each place along the wall, for the loose stones
		# where the neighbour's house begins and turns away there is a corner too, made by two houses: it fades out there
		if (ends[before] as Array).is_empty() and not _inside((w.p as Vector2) - (w.dir as Vector2) * 1.0 - o * 0.15):
			soil[0] = 0.0
		if (ends[after] as Array).is_empty() and not _inside((w.q as Vector2) + (w.dir as Vector2) * 1.0 - o * 0.15):
			soil[n] = 0.0
		for k in n + 1:
			var s: Array = S[k]
			var u: float = s[3]
			var y: float = s[1]
			var c := p0 + dir * u + o * maxf(inside, _face(y, fy, lean, most, plinth, ledge) - 0.05)
			if k == 0 or k == n:
				c += dir * _shift(y, fy, lean, next_lean[0 if k == 0 else 1], most, plinth, slant[0 if k == 0 else 1], o.dot(next_out[0 if k == 0 else 1]), ledge)
			var wide: float = WIDE.get(s[0], 0.3)
			var e := c + o * wide
			var mid := c + o * wide * MID
			var ey := y
			var my := y
			if s[0] == "earth" and (soil[k] > 0.0 or earthy):     # (the thin strip of earth lies here too)
				ey = _out_y(e, s)
				my = _out_y(mid, s)
			if soil[k] > 0.0:                                    # (a yard and a piazza are level)
				if s[0] == "paved":
					ey = _out_y(e, s)
					my = lerpf(y, ey, MID)
			V.append_array(PackedVector3Array([Vector3(c.x, y + 0.012, c.y), Vector3(mid.x, my + 0.012, mid.y), Vector3(e.x, ey + 0.012, e.y)]))
			UV.append_array(PackedVector2Array([Vector2(u, 0.0), Vector2(u, MID), Vector2(u, 1.0)]))
			var size := Vector2(0.0, wide)
			UV2.append_array(PackedVector2Array([size, size, size]))
			outs.append([c, y, mid, my, e, ey])
			var colour := Color(soil[k], 0.0, 1.0 if s[0] == "paved" else 0.0)
			C.append_array(PackedColorArray([colour, colour, colour]))
		for k in n:
			var a: Array = S[k]
			var b: Array = S[k + 1]
			if absf(a[1] - b[1]) > 0.7:
				continue
			var i0 := first + k * tall
			for r in (tall - 1 if a[2] > 0.0 or b[2] > 0.0 else 0):
				var j := i0 + r
				I.append_array(PackedInt32Array([j, j + tall, j + tall + 1, j, j + tall + 1, j + 1]))
			if a[0] != "" and b[0] != "" and (soil[k] > 0.0 or soil[k + 1] > 0.0):
				var j := flat + k * 3
				I.append_array(PackedInt32Array([j, j + 3, j + 4, j, j + 4, j + 1, j + 1, j + 4, j + 5, j + 1, j + 5, j + 2]))
		if earthy:
			spots[i] = S
			strips[i] = outs
		# round an outward corner the soil goes on
		if turns and soil[n] > 0.0:
			var last: Array = [S[n][0], S[n][1], soil[n], S[n][3]]
			var wd := float(cfg.ground.wide.get(last[0], 0.3))
			var next: Array = ends[after][0]
			var y := float(last[1]) if last[0] == "earth" else maxf(float(last[1]), float(next[1]))
			var at: Vector2 = (w.q as Vector2) + o * maxf(inside, _face(last[1], fy, lean, most, plinth, ledge) - 0.05) + (w.dir as Vector2) * _shift(last[1], fy, lean, next_lean[1], most, plinth, slant[1], o.dot(next_out[1]), ledge)
			var o2: Vector2 = walls[after].out
			var j := V.size()
			var out := {"v": V, "uv": UV, "uv2": UV2, "c": C}
			_point(out, at, last, 0.0, wd, y)
			for e: Array in [[o, last], [(o + o2).normalized(), last], [o2, next]]:
				var far: Vector2 = at + (e[0] as Vector2) * wd
				var fy2 := _out_y(far, e[1]) if last[0] in ["earth", "paved"] else y
				_point(out, at + (e[0] as Vector2) * wd * MID, last, MID, wd, _out_y(at + (e[0] as Vector2) * wd * MID, e[1]) if last[0] == "earth" else lerpf(y, fy2, MID))
				_point(out, far, last, 1.0, wd, fy2)
			I.append_array(PackedInt32Array([j, j + 1, j + 3, j, j + 3, j + 5, j + 1, j + 2, j + 4, j + 1, j + 4, j + 3, j + 3, j + 4, j + 6, j + 3, j + 6, j + 5]))
			V = out.v
			UV = out.uv
			UV2 = out.uv2
			C = out.c
		# weeds and grass in the corner
		var rng := RandomNumberGenerator.new()
		var its_seed := hash([p0.snapped(Vector2(0.01, 0.01)), "soft foot"])
		var tries := int(ceil(float(w.len) * 1.0))
		var nooks := 2 if S[0][0] == "yard" and S[n][0] == "yard" and float(w.len) > 1.5 else 0      # (Adam's picture: one or two weeds in the corners of a yard)
		for t in tries + nooks:
			rng.seed = its_seed + t * 7919                       # (each spot its own: one that stays empty costs nothing more, and moves none of the others)
			var u := rng.randf() * float(w.len)
			var dice := rng.randf()
			var nook := t >= tries
			if dice >= (P_nook if nook else P_most * float(w.len) / tries):
				continue
			var ends_at := rng.randf()                           # (try 3: some stand near an end of the wall, by the downpipe or in the corner)
			if ends_at < P_ends and float(w.len) > 1.5:
				u = P_near + pow(rng.randf(), 2.0) * 0.5
				u = u if ends_at < P_ends * 0.5 else float(w.len) - u
			if nook:
				u = P_near + ends_at * 0.35
				u = u if t == tries else float(w.len) - u
			var k := 0
			while k < n - 1 and us[k + 1] < u:
				k += 1
			var s: Array = S[k] if u - us[k] < us[k + 1] - u else S[k + 1]
			var same: bool = S[k][0] == S[k + 1][0] and absf(float(S[k][1]) - float(S[k + 1][1])) < 0.5
			var want := float(P.clumps_per_m.get(s[0], 0.0)) * float(s[4]) * float(w.len) / tries
			if gaps.any(func(g): return absf(u - float(g[0])) < float(g[1]) + P_door):
				want = 0.0
			elif bare and not s[0] in only:
				want = 0.0
			elif nook and s[0] == "yard":
				want = P_nook
			if dice >= want:
				continue
			var Many: Array = P.clump[s[0]]
			var many := rng.randi_range(int(Many[0]), int(Many[1])) + (2 if nook else 0)
			for m in many:
				var place: String = s[0]
				var leafy := rng.randf() < float(P.leafy[place])
				var du := rng.randf_range(-0.16, 0.16) * (2.0 if nook else 1.0)
				var away := lerpf(P_out[0], P_out[1], rng.randf()) * (2.6 if nook else 1.0)
				var Z: Array = P.size[place]
				var size := lerpf(float(Z[0]), float(Z[1]), pow(rng.randf(), 1.6))
				var turn := rng.randf() * TAU
				var dry := clampf(float(P.dry_share[place]) + rng.randf_range(-1.0, 1.0) * minf(0.35, float(P.dry_share[place]) + 0.08), 0.0, 1.0)
				var light := rng.randf_range(0.8, 1.2) * float(P.light[place])
				var v := clampf(u + du, 0.05, float(w.len) - 0.05)
				var p: Vector2 = p0 + dir * v + o * (maxf(0.0, _face(s[1], fy, lean, most, plinth, ledge) - 0.03) + away)
				var g := 0.0
				if same and v >= us[k] and v <= us[k + 1]:       # (try 3: between two spots on the same ground its height is known)
					var x := (v - us[k]) / maxf(us[k + 1] - us[k], 0.01)
					g = lerpf(lerpf(outs[k][1], outs[k + 1][1], x), lerpf(outs[k][3], outs[k + 1][3], x), clampf((away + 0.02) / (float(WIDE.get(place, 0.3)) * MID), 0.0, 1.0))
				else:
					var there := spot(p)
					if there[0] == "":
						continue
					g = there[1]
				if is_finite(f.door_steps.height(p)):
					continue
				var G: Array = P.green
				var D: Array = P.dry
				var tone := Color(lerpf(G[0], D[0], dry) * light, lerpf(G[1], D[1], dry) * light, lerpf(G[2], D[2], dry) * light)
				small["leafy" if leafy else "grass"].append([Transform3D(Basis(Vector3.UP, turn).scaled(Vector3.ONE * size), Vector3(p.x, g - 0.01, p.y)), tone])
		# flat loose stones on earth and in yards, most of them close to the wall, some in a heap (they lie on the strip as it is drawn: no height is asked for anew)
		var Per: Dictionary = Ch.per_m
		var Per_most := 0.0                                      # (26 Dec: a wall with only paving before it is not looked at at all)
		for x: Array in ([] if bare else S):                      # (KA1: on open earth a bare house has its own)
			Per_most = maxf(Per_most, float(Per.get(x[0], 0.0)))
		if Per_most <= 0.0:
			continue
		rng.seed = hash([its_seed, "chips"])
		var from_u := -1.0                                       # where the last one lies: some lie in a heap beside it
		var from_near := 0.0
		var corner := []                                         # is this end of the wall a corner that stands free? (of this house, or because the neighbour stands further back)
		for e: Array in [[before, w.p, -1.0], [after, w.q, 1.0]]:
			if (ends[e[0]] as Array).is_empty():
				corner.append(not _inside((e[1] as Vector2) + (w.dir as Vector2) * 0.6 * e[2] - o * 0.15) and not _inside((e[1] as Vector2) + (w.dir as Vector2) * 0.6 * e[2] + o * 0.3))
			else:
				corner.append((walls[before].out as Vector2).dot(w.dir) < -0.2 if e[2] < 0.0 else o.dot(walls[after].dir) < -0.2)
		var long := float(w.len)                                 # (looked up once for the wall: this is done for every stone)
		var heap := float(Ch.together)
		var gather := float(Ch.corner)
		var inner: bool = S[0][0] == "yard" and S[n][0] == "yard"
		var c0: Array = Ch.colours[0]
		var c1: Array = Ch.colours[1]
		var reach := 0.0
		var kind := ""
		var share := 0.0
		var broad := 1.0
		var bright := 1.0
		var Size: Array
		var High: Array
		var free: bool = inner or corner[0] or corner[1]          # (try 3: most lie at the corners, few along a wall between two neighbours)
		for t in int(ceil(long * Per_most * (1.0 if free else float(Ch.between)))):
			var u := rng.randf() * long
			var near := rng.randf()
			near *= near
			if t > 0 and rng.randf() < heap:
				u = clampf(from_u + rng.randfn(0.0, 0.16), 0.0, long)
				near = clampf(from_near + rng.randfn(0.0, 0.12), 0.0, 1.0)
			from_u = u
			from_near = near
			var big := pow(rng.randf(), 1.5)
			var end := rng.randf()                               # some gather at the corners of the house: rain washes them there
			if rng.randf() < gather and (inner or (end < 0.5 and corner[0]) or (end >= 0.5 and corner[1])):
				u = pow(rng.randf(), 1.4) * minf(0.85, long * 0.5) - (0.0 if inner else 0.3)      # (some lie past it; a yard's corners are inner ones)
				near = near * 0.5 if inner else sqrt(near) * 0.75
				u = u if end < 0.5 else long - u
				from_u = u
			var dice := rng.randf()
			var k := 0
			while k < n - 1 and us[k + 1] < u:
				k += 1
			var s: Array = S[k] if u - us[k] < us[k + 1] - u else S[k + 1]
			if s[0] != kind:
				kind = s[0]
				share = float(Per.get(kind, 0.0)) / Per_most
				if share > 0.0:
					reach = float(Ch.out[kind])
					broad = float(WIDE[kind])
					bright = float(Ch.light[kind])
					Size = Ch.size[kind]
					High = Ch.high[kind]
			if share <= 0.0 or maxf(soil[k], soil[k + 1]) <= 0.02 or dice > share * maxf(float(s[4]), 0.7 if u < 0.6 or u > long - 0.6 else 0.0):
				continue
			var shape := [rng.randf_range(0.55, 0.95), rng.randf_range(High[0], High[1]), rng.randf() * TAU, rng.randf_range(-0.16, 0.16), rng.randf()]
			var size := lerpf(Size[0], Size[1], big)
			var x := clampf((u - us[k]) / maxf(us[k + 1] - us[k], 0.01), 0.0, 1.0)
			var out := (size * 0.5 + 0.06 + near * reach) / broad      # as a share of the strip's width: past its edge the ground goes on as it was
			var A: Array = outs[k]
			var E: Array = outs[k + 1]
			var at: Vector2 = (A[0] as Vector2).lerp(E[0], x).lerp((A[4] as Vector2).lerp(E[4], x), out)
			var y0 := lerpf(A[1], E[1], x)
			var y1 := lerpf(A[3], E[3], x)
			var y2 := lerpf(A[5], E[5], x)
			var y := lerpf(y0, y1, out / MID) if out < MID else lerpf(y1, y2, (out - MID) / (1.0 - MID))
			if u < 0.0 or u > long:
				at += dir * (u if u < 0.0 else u - long)
				if spot(at)[0] != s[0]:
					continue
			if s[0] == "earth":
				y = _earth_y(at) + 0.03                                  # (on the thin strip of earth, which lies a little over the ground: under it only the thickest looked out)
			var dark: float = float(shape[4]) * float(shape[4])
			var up := Vector3.UP                                     # it lies as the ground slopes there
			if s[0] != "yard":
				var away: float = (float(A[5]) - float(A[1])) / maxf((A[0] as Vector2).distance_to(A[4]), 0.1)
				var along: float = clampf((float(E[1]) - float(A[1])) / maxf(us[k + 1] - us[k], 0.1), -1.0, 1.0)
				up = Vector3(-o.x * away - dir.x * along, 1.0, -o.y * away - dir.y * along).normalized()
			var lies := Basis(Quaternion(Vector3.UP, up))
			small.chip.append([Transform3D(lies * Basis(Vector3.UP, shape[2]) * Basis(Vector3.RIGHT, shape[3]) * Basis.from_scale(Vector3(size, size * float(shape[1]), size * float(shape[0]))),
				Vector3(at.x, y + size * float(shape[1]) * 0.1, at.y)), Color(lerpf(c0[0], c1[0], dark) * bright, lerpf(c0[1], c1[1], dark) * bright, lerpf(c0[2], c1[2], dark) * bright)])
	return {"v": V, "uv": UV, "uv2": UV2, "c": C, "i": I, "walls": walls, "spots": spots, "outs": strips, "small": small}


## How far out a wall's face lies at height y: leaning out below the floor on its base, a low stone foot above it, then plaster.
## ledge = how far the base stands out before the wall right under the floor (KA1: at a house of bare stone it is flush with the wall).
static func _face(y: float, floor_y: float, lean: float, most: float, plinth: bool, ledge := 0.045) -> float:
	if y < floor_y - 0.006:
		return minf(most, lean * (floor_y - y)) + ledge
	return 0.062 if plinth and y < floor_y + 0.644 else 0.014


## How much further along it a wall goes at an outward corner at height y, as far as the next wall's face there: slant = this wall's way against
## where that one looks (0: no such corner), same = how far both look the same way.
static func _shift(y: float, floor_y: float, lean: float, its_lean: float, most: float, plinth: bool, slant: float, same: float, ledge := 0.045) -> float:
	if slant == 0.0:
		return 0.0
	return clampf((_face(y, floor_y, its_lean, most, plinth, ledge) - _face(y, floor_y, lean, most, plinth, ledge) * same) / slant, -0.5, 0.5)


## The spot on the ground a hand from a wall, `u` metres along it.
static func _beside(w: Dictionary, u: float) -> Vector2:
	return (w.p as Vector2) + (w.dir as Vector2) * clampf(u, 0.05, float(w.len) - 0.05) + (w.out as Vector2) * 0.2


## Does the soil go on from one spot to the next, `far` metres on? Not over a step: another kind of ground higher or lower, or a jump in one.
static func _goes_on(a: Array, b: Array, far: float) -> bool:
	if a[0] == "" or b[0] == "":
		return false
	return absf(float(a[1]) - float(b[1])) <= (0.8 * far if a[0] == b[0] else 0.06)


## The ground's height at the strip's outer edge: that of the same kind of ground there, or the wall's own spot's.
func _out_y(p: Vector2, s: Array) -> float:
	if s[0] == "earth":                                       # (straight from the ground: which lane is near costs more than all the rest)
		var y := _earth_y(p)
		return clampf(y, float(s[1]) - 0.8, float(s[1]) + 0.25)
	if s[0] == "paved":
		var y := _paving_y(p) + 0.036
		if is_finite(y) and absf(y - float(s[1])) < 0.25:
			return y
	var g := spot(p)
	return float(g[1]) if g[0] != "" and absf(float(g[1]) - float(s[1])) < 0.25 else float(s[1])


## A point of the soil on the ground: across = 0 at the wall to 1 at the strip's outer edge.
static func _point(out: Dictionary, p: Vector2, s: Array, across: float, wide: float, y: float) -> void:
	out.v.append(Vector3(p.x, y + 0.012, p.y))
	out.uv.append(Vector2(s[3], across))
	out.uv2.append(Vector2(0.0, wide))
	out.c.append(Color(s[2], 0.0, 1.0 if s[0] == "paved" else 0.0))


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


## Everything that lies round the houses, as one number.
func town() -> int:
	_town = _squares()
	return hash(_town)


var _town := {}                          # worked out for town(), used by the drawing right after it


## The 4 m squares within 9 m of a house's outline (a piece of paving is known by its middle; none reaches further from it than 8 m).
func _by_houses(list: Array) -> Dictionary:
	var out := {}
	for h in list:
		var box := Rect2(h.poly[0], Vector2.ZERO)
		for p: Vector2 in h.poly:
			box = box.expand(p)
		var a := _sq(box.position - Vector2(9, 9))
		var b := _sq(box.end + Vector2(9, 9))
		for ix in range(a.x, b.x + 1):
			for iz in range(a.y, b.y + 1):
				out[Vector2i(ix, iz)] = true
	return out


## What lies in each 8 m square, as one number: houses, paving, yards, and the lanes with their heights and looks. A house is looked at again only when
## a square within reach of its walls has another number: a new lane costs the houses beside it, not the town.
func _squares() -> Dictionary:
	var N := {}
	var add := func(poly, what: int) -> void:
		var box := Rect2(poly[0], Vector2.ZERO)
		for p: Vector2 in poly:
			box = box.expand(p)
		for ix in range(floori(box.position.x / 8.0), floori(box.end.x / 8.0) + 1):
			for iz in range(floori(box.position.y / 8.0), floori(box.end.y / 8.0) + 1):
				var q := Vector2i(ix, iz)
				N[q] = int(N.get(q, 0)) + what              # (added up: the order they stand in does not matter)
	for h in f.plots.houses:
		add.call(h.poly, hash(h.poly))
	for w in f.plots.wedges:
		add.call(w, hash([w, "paving"]))
	for y in f.yards:
		add.call(y.poly, hash([y.poly, y.y]))
	for q in f.quays().standing():
		add.call(q.poly, hash([q.poly, "quay"]))
	for li in f.plots.lines.size():
		var pts: PackedVector2Array = f.plots.lines[li].pts
		var ys = f.lane_ys[li] if li < f.lane_ys.size() else null
		var looks: PackedInt32Array = f._lane_looks.get(li, PackedInt32Array())
		for k in pts.size():
			var q := Vector2i(floori(pts[k].x / 8.0), floori(pts[k].y / 8.0))
			var look := 0 if looks.is_empty() else looks[mini(k, looks.size() - 1)]
			N[q] = int(N.get(q, 0)) + hash([pts[k], ys[k] if ys != null and k < ys.size() else 0.0, look])
	return N


static func _near(h: Dictionary, N: Dictionary) -> int:
	var box := Rect2(h.poly[0], Vector2.ZERO)
	for p: Vector2 in h.poly:
		box = box.expand(p)
	box = box.grow(5.0)                                       # (a lane tells on what lies up to 4.5 m from it)
	var all := []
	for ix in range(floori(box.position.x / 8.0), floori(box.end.x / 8.0) + 1):
		for iz in range(floori(box.position.y / 8.0), floori(box.end.y / 8.0) + 1):
			all.append(N.get(Vector2i(ix, iz), 0))
	return hash(all)


## list: every house that stands, bare or painted. piazzas: their middles. sig: what tells on every house, as one number (piazzas, levelled ground). me: this drawing's number (Pace). False: not wanted any more.
func draw(parent: Node3D, list: Array, piazzas: Array, sig: int, me: int) -> bool:
	ready()
	root = parent
	made = 0
	cells_made = 0
	var looked := false
	var cell := float(cfg.cell)
	var by := {}
	var still := {}
	var N := _town if not _town.is_empty() else _squares()
	_town = {}
	for h in list:
		var id := str(h.m)
		var bare: bool = f.house_bare(h)
		var key := hash([sig, h.key, bare, _near(h, N)])
		var was: Array = _kept.get(id, [])
		if was.is_empty() or was[0] != key:
			if f.pace.over() and await f.pace.gone("feet", me):
				return false
			if not looked:
				_look_round(piazzas, _by_houses(list))
				looked = true
			var foot := LaneStone.Foot.new(f._ground_y)
			var part := _part(h, bare)
			if not bare:                                     # (a thinner strip, and in place of its stones and weeds those of _part)
				foot.light = float(cfg.ground.strip)
				foot.per_m = {"loose_per_m": 0.0, "weeds_per_m": 0.0, "tufts_per_m": float(cfg.plants.pale_per_m), "twos": float(cfg.plants.pale_twos)}
			f._earth_foot(foot, h, _solid, piazzas, {} if bare else part)
			for only in ["walls", "spots", "outs"]:          # (nobody else needs them)
				part.erase(only)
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
	var A := {"v": PackedVector3Array(), "uv": PackedVector2Array(), "uv2": PackedVector2Array(), "c": PackedColorArray()}
	var all_i := PackedInt32Array()
	var foot := LaneStone.Foot.new(f._ground_y)
	var small := {}                                           # kind -> 32 m square -> [place and size, colour]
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
		for kind in o.small:
			for t: Array in o.small[kind]:
				(small.get_or_add(kind, {}) as Dictionary).get_or_add(Vector2i(floori((t[0] as Transform3D).origin.x / 32.0), floori((t[0] as Transform3D).origin.z / 32.0)), []).append(t)
		var n: int = (A.v as PackedVector3Array).size()
		A.v.append_array(o.v)
		A.uv.append_array(o.uv)
		A.uv2.append_array(o.uv2)
		A.c.append_array(o.c)
		for i: int in o.i:
			all_i.append(n + i)
	var sw := StoneWall.new(7)
	foot.commit(node, sw, StoneWall.tint(Origins.colour(Origins.of_island("Capraia"))))
	sw.commit(node)
	for kind in small:
		for c: Vector2i in small[kind]:
			_put_small(node, kind, c, small[kind][c])
	if A.v.is_empty():
		return node
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = A.v
	arr[Mesh.ARRAY_TEX_UV] = A.uv
	arr[Mesh.ARRAY_TEX_UV2] = A.uv2
	arr[Mesh.ARRAY_COLOR] = A.c
	arr[Mesh.ARRAY_INDEX] = all_i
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


# ---------------------------------------------------------------- the small things, built here

static var _shapes := {}

## Their shapes: "grass" = a few thin blades, "leafy" = a low weed of narrow leaves, "chip" = a flat stone (1 long, 1 high, 1 wide: its place brings the size).
static func shapes() -> Dictionary:
	if _shapes.is_empty():
		var rng := RandomNumberGenerator.new()
		for kind: String in ["grass", "leafy", "chip"]:
			_shapes[kind] = []
			for i in 3:
				rng.seed = hash([kind, i])
				# (Y3, 26 Dec 2026: each of them is now a small group, a stone with two or three smaller ones beside it, a tuft of two or three plants: half as many have to be placed)
				_shapes[kind].append(_stones(rng, 3 + i % 2) if kind == "chip" else (_leaves(rng, 24, 0.19, 0.0085, 0.85, 0.09) if kind == "grass" else _leaves(rng, 28, 0.12, 0.013, 1.6, 0.10)))
	return _shapes


## Leaves that lean out from one point: thin and upright, or broad and low. UV.y = the height along the leaf (they sway a little), the colour from dark at
## the root to light at the tip.
## spread (Y3): so far from the middle they stand, metres, in three groups.
static func _leaves(rng: RandomNumberGenerator, n: int, high: float, wide: float, lean: float, spread := 0.0) -> ArrayMesh:
	var v := PackedVector3Array()
	var nr := PackedVector3Array()
	var c := PackedColorArray()
	var uv := PackedVector2Array()
	for i in n:
		var a := TAU * (i + rng.randf() * 0.9) / n
		var out := Vector3(cos(a), 0, sin(a))
		var side := Vector3(-out.z, 0, out.x)
		var h := high * rng.randf_range(0.5, 1.15)
		var l := lean * rng.randf_range(0.3, 1.1)
		var w := wide * rng.randf_range(0.7, 1.3)
		var p0 := out * 0.02 * rng.randf() + (Vector3(cos(i % 3 * 2.1), 0, sin(i % 3 * 2.1)) * spread * (0.35 + 0.65 * (i % 3) / 2.0) if spread > 0.0 else Vector3.ZERO)
		if i % 3 == 2:
			h *= 0.7                                          # (the furthest of the three is a smaller one)
		var p1 := p0 + out * l * h * 0.4 + Vector3.UP * h * 0.6
		var p2 := p0 + out * l * h + Vector3.UP * h * maxf(0.15, 1.0 - 0.45 * l)
		var up := (Vector3.UP * 1.6 + out * 0.6).normalized()
		var tone := rng.randf_range(0.8, 1.25)
		var dark := Color(0.55, 0.55, 0.5) * tone
		var mid := Color(0.95, 0.95, 0.85) * tone
		var tip := Color(1.3, 1.25, 1.0) * tone
		for t: Array in [[p0 - side * w * 0.6, p0 + side * w * 0.6, p1 + side * w, dark, dark, mid, 0.0, 0.0, 0.6], [p0 - side * w * 0.6, p1 + side * w, p1 - side * w, dark, mid, mid, 0.0, 0.6, 0.6],
				[p1 - side * w, p1 + side * w, p2, mid, mid, tip, 0.6, 0.6, 1.0]]:
			for k in 3:
				v.append(t[k])
				nr.append(up)
				c.append(t[3 + k])
				uv.append(Vector2(0.5, t[6 + k]))
	return _mesh_of(v, nr, c, uv)


## Y3: a stone and a few smaller ones beside it, in the first one's measure.
static func _stones(rng: RandomNumberGenerator, n: int) -> ArrayMesh:
	var all := [PackedVector3Array(), PackedVector3Array(), PackedColorArray(), PackedVector2Array()]
	var turn := rng.randf() * TAU
	for i in n:
		var one := _stone_shape(rng).surface_get_arrays(0)
		var k: float = [1.0, 0.62, 0.45, 0.32][i]
		var away: float = [0.0, 1.05, 1.5, 2.1][i] * rng.randf_range(0.85, 1.2)
		turn += rng.randf_range(1.2, 2.6)
		var to := Vector3(cos(turn) * away, -0.5 + 0.5 * k, sin(turn) * away)
		for v: Vector3 in one[Mesh.ARRAY_VERTEX]:
			all[0].append(v * k + to)
		all[1].append_array(one[Mesh.ARRAY_NORMAL])
		var light := rng.randf_range(0.85, 1.15)
		for c: Color in one[Mesh.ARRAY_COLOR]:
			all[2].append(Color(c.r * light, c.g * light, c.b * light))
		all[3].append_array(one[Mesh.ARRAY_TEX_UV])
	return _mesh_of(all[0], all[1], all[2], all[3])


## A flat stone: an uneven outline, one level top and low sides (try 3: facets that met in a point looked like a cut gem).
static func _stone_shape(rng: RandomNumberGenerator) -> ArrayMesh:
	var n := 6 + rng.randi() % 3
	var low := []
	var top := []
	for i in n:
		var a := TAU * (i + rng.randf_range(-0.42, 0.42)) / n
		var r := rng.randf_range(0.30, 0.56)
		var worn := rng.randf_range(0.84, 0.95)
		low.append(Vector3(cos(a) * r, -0.5, sin(a) * r))
		top.append(Vector3(cos(a) * r * worn, 0.5, sin(a) * r * worn))
	var mid := Vector3(0, 0.5, 0)
	var v := PackedVector3Array()
	var nr := PackedVector3Array()
	var c := PackedColorArray()
	var uv := PackedVector2Array()
	for i in n:
		var k := (i + 1) % n
		for t: Array in [[mid, top[i], top[k], 1.06], [top[i], low[i], low[k], 0.95], [top[i], low[k], top[k], 0.95]]:
			var N := (t[1] - t[0]).cross(t[2] - t[0]).normalized() as Vector3
			if N.dot((t[0] + t[1] + t[2]) / 3.0) < 0.0:
				N = -N
			for q: Vector3 in ([t[0], t[1], t[2]] if (t[1] - t[0]).cross(t[2] - t[0]).dot(N) < 0.0 else [t[0], t[2], t[1]]):
				v.append(q)
				nr.append(Vector3.UP if t[3] > 1.0 else (N + Vector3.UP * 1.8).normalized())      # (its sides lean to the sky, as a worn stone's do: they were black facets)
				c.append(Color(t[3], t[3], t[3]) * (0.85 if q.y < 0.0 else 1.0))
				uv.append(Vector2.ZERO)
	return _mesh_of(v, nr, c, uv)


static func _mesh_of(v: PackedVector3Array, n: PackedVector3Array, c: PackedColorArray, uv: PackedVector2Array) -> ArrayMesh:
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_COLOR] = c
	arr[Mesh.ARRAY_TEX_UV] = uv
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return mesh


static var _chip_mat: StandardMaterial3D = null

func _put_small(node: Node3D, kind: String, cell: Vector2i, list: Array) -> void:
	if kind != "chip" and LaneStone.plants.is_empty():
		return
	if _chip_mat == null:
		_chip_mat = StandardMaterial3D.new()
		_chip_mat.vertex_color_use_as_albedo = true
		_chip_mat.vertex_color_is_srgb = true
		_chip_mat.roughness = 1.0
		_chip_mat.metallic_specular = 0.2
	var mid := Vector3((cell.x + 0.5) * 32.0, (list[0][0] as Transform3D).origin.y, (cell.y + 0.5) * 32.0)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = shapes()[kind][absi(cell.x * 3 + cell.y) % 3]
	mm.instance_count = list.size()
	for i in list.size():
		var t: Transform3D = list[i][0]
		t.origin -= mid
		mm.set_instance_transform(i, t)
		mm.set_instance_color(i, list[i][1])
	var mi := MultiMeshInstance3D.new()
	mi.name = "SoftFoot_" + kind
	mi.multimesh = mm
	mi.material_override = _chip_mat if kind == "chip" else LaneStone.plants.mat
	mi.position = mid
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = float(LaneStone.cfg.foot.range)
	node.add_child(mi)
