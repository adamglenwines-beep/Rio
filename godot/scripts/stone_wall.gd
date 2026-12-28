class_name StoneWall
extends RefCounted
## PL1 (piazza look run, 20 Dec 2026): a wall built of separate stones. Drawing only: no rule reads it.
## Numbers in data/piazza_look.json `wall`.
##
## Use: var w := StoneWall.new(seed); w.wall(...) and w.caps(...) as often as wanted; w.commit(parent).
## A wall runs along a line on the ground (Vector2 points, x and z) between a bottom height and a top
## height given at each point. Stones are laid in level rows from the top down; they break joint with
## the row below; a sharp corner gets bigger stones that lock into each other; the wall leans back.
## Every stone is one copy (a MultiMesh instance) of one of a few rounded blocks made here by code, so
## a whole piazza's wall is drawn in one batch for each block shape.
## Every random choice comes from the seed given and the place along the wall, never from the clock:
## the same wall looks the same after a redraw, a save and a load.

static var cfg := {}
static var style := ""
static var _meshes: Array = []
static var _mat: ShaderMaterial
static var last_count := 0             # stones in the wall last committed (for checks)
static var keep := false               # for checks without a window: remember every stone laid in `drawn`: [the number of the node it hangs on, places]
static var drawn := []

var _bed: MeshBuilder = null            # S1: the mortar behind the stones
var _xf: Array = []                    # for each shape: its copies' transforms
var _col: Array = []
var _cus: Array = []
var _seed := 0
var _run := 0
var count := 0
var datum := NAN                       # S2: the world height the rows are counted from: walls given the same one have their rows at the same heights, so they carry on round a corner
var few := 0                           # S2: use only this many of the block shapes (fewer batches), 0 = all
var wet_y := -INF                      # S4: stones lower than this over the sea are dark and wet
var wet_dark := 0.55
var weed := Color(0, 0, 0, 0)          # Y6: under half that height they are more and more of this green
var lay: QuayLaying = null              # K-quay (26 Dec 2026): each stone is given its turn, so that the work can be shown stone by stone (scripts/quay_laying.gd)
var what := QuayLaying.WALL                    # ... and that goes by what it is
var _rows_up := PackedFloat32Array()   # heights of the rows' upper edges from the datum up, then down (made as needed)
var _rows_dn := PackedFloat32Array()


static var calm := true                            # LOOK3 (28 Dec 2026): the slabs smaller and closer to each other in colour (piazza_look.json calmer)
static var floor_kind := "slabs"                 # PL3: the piazza's floor, slabs or cobbles (piazza_look.json floors)


## PL3: the floor's material for a town level. kind "" = the floor in use; "cobbles" for step treads.
static func floor_material(lvl: int, kind := "", tread := false, town_stone := Color(0, 0, 0, 0), worn := true) -> ShaderMaterial:
	ready()
	var F: Dictionary = cfg.floors if not StoneRun.on("stone") else _over(cfg.floors, cfg.fit.floors)
	var S: Dictionary = _slabs(F) if (kind if kind != "" else floor_kind) == "slabs" else F[kind if kind != "" else floor_kind]
	var L: Dictionary = F.levels[clampi(lvl, 1, F.levels.size()) - 1]
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/paving.gdshader")
	m.set_shader_parameter("col_tex", load(S.c))
	m.set_shader_parameter("nrm_tex", load(S.n))
	m.set_shader_parameter("map_tex", load(S.m))
	m.set_shader_parameter("noise_tex", load("res://textures/noise.png"))
	m.set_shader_parameter("tex_scale", 1.0 / float(S.tile_m))
	var li := float(L.light)
	var tn := Color(S.tint[0] * li, S.tint[1] * li, S.tint[2] * li)
	var cm := Color(S.calm[0] * li, S.calm[1] * li, S.calm[2] * li)
	if town_stone.a > 0.0:                                      # PL5: a share of the town's own stone in the floor's colour, at the floor's own lightness
		var k := float(F.town_mix)
		var own := town_stone * (tn.get_luminance() / maxf(0.05, town_stone.get_luminance()))
		tn = Color(lerpf(tn.r, own.r, k), lerpf(tn.g, own.g, k), lerpf(tn.b, own.b, k))
		own = town_stone * (cm.get_luminance() / maxf(0.05, town_stone.get_luminance()))
		cm = Color(lerpf(cm.r, own.r, k), lerpf(cm.g, own.g, k), lerpf(cm.b, own.b, k))
	m.set_shader_parameter("tint", tn)
	m.set_shader_parameter("calm_col", cm)
	m.set_shader_parameter("tex_mean", Color(S.mean[0], S.mean[1], S.mean[2]).linear_to_srgb())   # handed over as a colour, so both renderers treat it as they treat the picture (as plain numbers the browser renderer read it far too dark)
	m.set_shader_parameter("contrast", 1.0)
	m.set_shader_parameter("punch", float(S.punch))
	m.set_shader_parameter("keep_far", float(S.keep_far))
	if S.has("calm_from"):                                      # S2: how far off the floor starts and ends settling toward its calm colour
		m.set_shader_parameter("calm_start", float(S.calm_from))
		m.set_shader_parameter("calm_end", float(S.calm_to))
	m.set_shader_parameter("hue_keep", float(S.hue_keep))
	m.set_shader_parameter("vary", float(S.vary))
	m.set_shader_parameter("warm", float(S.warm))
	m.set_shader_parameter("joint_dark", float(S.joint_dark))
	m.set_shader_parameter("bump", float(S.bump) * float(L.bump))
	m.set_shader_parameter("parallax_depth", float(S.depth))
	m.set_shader_parameter("earth", float(L.earth) * (float(F.tread_earth) if tread else 1.0))
	m.set_shader_parameter("earth_col", Color(F.earth_col[0], F.earth_col[1], F.earth_col[2]))
	m.set_shader_parameter("vertex_shade", 1.0)
	var W: Dictionary = cfg.wear
	m.set_shader_parameter("wear", 1.0 if worn and not tread else 0.0)   # only a mesh that says how near its edge each point is (the piazza's own floor) can be worn
	for k in ["dirt", "edge_earth", "weeds", "track_w", "track_light", "track_smooth", "skirt_gap"]:
		m.set_shader_parameter(k, float(W[k]))
	m.set_shader_parameter("weed_col", Color(W.weed_col[0], W.weed_col[1], W.weed_col[2]))
	_live(m, calm and worn and not tread and S.c == F.slabs.c)
	return m


## LOOK3, second round: large soft differences on a piazza's slabs (piazza_look.json calmer.life).
static func _live(m: ShaderMaterial, yes: bool) -> void:
	var V: Dictionary = cfg.calmer.life
	m.set_shader_parameter("life", 1.0 if yes else 0.0)
	for k: String in V:
		if V[k] is float:
			m.set_shader_parameter(k, V[k])
	m.set_shader_parameter("grime", Color(V.grime[0], V.grime[1], V.grime[2]))
	m.set_shader_parameter("lift", Vector3(V.lift[0], V.lift[1], V.lift[2]))


## The same for a floor without an edge of its own that lies in the middle of a piazza (the one round the well).
static func live_too(m: ShaderMaterial) -> void:
	m.set_meta("live", true)
	_live(m, calm and m.get_shader_parameter("col_tex") == load(cfg.floors.slabs.c))


## The ways people tread on a piazza: from every stall to the nearest of `from` (its well, its stairs, its lanes) or of the stalls that are joined already. [stall x, z, there x, z]
static func trodden(stalls: Array, from: Array) -> PackedVector4Array:
	var out := PackedVector4Array()
	var left := stalls.duplicate()
	var on := from.duplicate()
	while not left.is_empty() and out.size() < WAYS_MOST and not on.is_empty():
		var best := [INF, 0, Vector2.ZERO]
		for i in left.size():
			for q: Vector2 in on:
				var d := q.distance_squared_to(left[i])
				if d < best[0]:
					best = [d, i, q]
		var p: Vector2 = left.pop_at(best[1])
		on.append(p)
		out.append(Vector4(p.x, p.y, best[2].x, best[2].y))
	return out


const WAYS_MOST := 24                              # (as many as shaders/paving.gdshader has room for)


## LOOK3: the slabs' numbers in use, with `calmer` over them while its switch is on.
static func _slabs(F: Dictionary) -> Dictionary:
	return _over({"slabs": F.slabs}, {"slabs": cfg.calmer.slabs}).slabs if calm else F.slabs


## LOOK3, the switch: the floors that lie there are told the other numbers; nothing is laid anew.
static func set_calm(on: bool, mats: Dictionary) -> void:
	ready()
	calm = on
	var S := _slabs(cfg.floors if not StoneRun.on("stone") else _over(cfg.floors, cfg.fit.floors))
	var pic: Texture2D = load(S.c)
	for k in mats:
		if str(k).begins_with("floor_") and mats[k] is ShaderMaterial and (mats[k] as ShaderMaterial).get_shader_parameter("col_tex") == pic:
			mats[k].set_shader_parameter("tex_scale", 1.0 / float(S.tile_m))
			mats[k].set_shader_parameter("parallax_depth", float(S.depth))
			for n in ["vary", "warm", "joint_dark", "hue_keep", "punch"]:
				mats[k].set_shader_parameter(n, float(S[n]))
			_live(mats[k], on and (float(mats[k].get_shader_parameter("wear")) > 0.5 or mats[k].has_meta("live")))


static func ready() -> void:
	if not cfg.is_empty():
		return
	cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/piazza_look.json"))
	style = str(cfg.wall.style)
	floor_kind = str(cfg.get("floor", "slabs"))
	calm = bool(cfg.calmer.on) and not "--oldstones" in OS.get_cmdline_user_args()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--floor=") and cfg.floors.has(a.trim_prefix("--floor=")):
			floor_kind = a.trim_prefix("--floor=")
		if a.begins_with("--wallstyle=") and cfg.wall.styles.has(a.trim_prefix("--wallstyle=")):
			style = a.trim_prefix("--wallstyle=")


## S1 (stone and quay run): the wall's numbers in use: `wall`, with `fit` laid over it when the new stonework is on.
static func w() -> Dictionary:
	ready()
	if not StoneRun.on("stone"):
		return cfg.wall
	if _fit.is_empty():
		_fit = _over(cfg.wall, cfg.fit)
	return _fit


static var _fit := {}

static func _over(a: Dictionary, b: Dictionary) -> Dictionary:
	var out := a.duplicate(true)
	for k in b:
		out[k] = _over(out[k], b[k]) if b[k] is Dictionary and out.get(k) is Dictionary else b[k]
	return out


## The switch was thrown: the blocks and the surface are made again.
static func reset() -> void:
	_meshes = []
	_mat = null
	_mortar = null
	_capm = null


## 0 = neat rows, 1 = dry-stone: the number of the style in use.
static func roughness() -> float:
	ready()
	return clampf(float(w().styles.get(style, {}).get("roughness", 0.45)), 0.0, 1.0)


static var _mortar: ShaderMaterial = null

## S1: what lies between the stones, and the whole wall's look from far off (shaders/wall_mortar.gdshader).
static func mortar_material() -> ShaderMaterial:
	if _mortar == null:
		var M: Dictionary = w().mortar
		var W: Dictionary = w()
		_mortar = ShaderMaterial.new()
		_mortar.shader = load("res://shaders/wall_mortar.gdshader")
		_mortar.set_shader_parameter("noise_tex", load("res://textures/noise.png"))
		for k in ["sand", "earth"]:
			_mortar.set_shader_parameter(k, Color(M[k][0], M[k][1], M[k][2]))
		for k in ["town", "shade", "bump", "far_light", "joint", "joint_dark"]:
			_mortar.set_shader_parameter(k, float(M[k]))
		_mortar.set_shader_parameter("course", float(W.course))
		_mortar.set_shader_parameter("len", (float(W.length[0]) + float(W.length[1])) * 0.5)
		_mortar.set_shader_parameter("cap_len", (float(W.cap.length[0]) + float(W.cap.length[1])) * 0.5)
		_mortar.set_shader_parameter("vary", float(W.colour.vary))
		_mortar.set_shader_parameter("warm", float(W.colour.warm))
		_mortar.set_shader_parameter("odd_share", float(W.colour.odd_share))
		_mortar.set_shader_parameter("odd_dark", float(W.colour.odd_dark))
		_mortar.set_shader_parameter("far_from", float(W.range_m) * float(M.far_from))
		_mortar.set_shader_parameter("far_to", float(W.range_m) * float(M.far_to))
	return _mortar


static var _capm: ShaderMaterial = null

static func cap_material() -> ShaderMaterial:
	if _capm == null:
		_capm = mortar_material().duplicate()
		_capm.set_shader_parameter("cap", 1.0)
	return _capm


## The next style in the data's list (Test tools).
static func next_style() -> String:
	ready()
	var ks: Array = w().styles.keys()
	style = str(ks[(ks.find(style) + 1) % ks.size()])
	return style


static func style_name() -> String:
	ready()
	return str(w().styles.get(style, {}).get("name", style))


static func _hash3(a: int, b: int, c: int) -> float:
	return float(hash([a, b, c]) % 100003) / 100003.0


## The block shapes: a box with every face cut in four, its corners and edges pulled in and the whole
## knocked about a little. Each face keeps its own corners, so a face stays nearly flat and the edges
## stay crisp (a block, not a pillow). Shape 0 is the neatest, the last the roughest. 48 triangles each.
static func meshes() -> Array:
	ready()
	if not _meshes.is_empty():
		return _meshes
	var n := int(w().shapes)
	var T: Dictionary = w().texture
	var edge_dark := float(T.edge_dark)
	var soft := float(T.get("soft", 0.3))                   # how far a face's shading bends toward its edges (0 = flat faces)
	for si in n:
		var rough := float(si) / maxf(1.0, n - 1.0)
		var k := lerpf(14.0, 4.5, rough)
		var amp := lerpf(0.012, 0.07, rough)
		if w().has("square"):                               # S1: squarer blocks leave smaller holes where four corners meet
			k = lerpf(float(w().square[0]), float(w().square[1]), rough)
			amp = lerpf(float(w().knock[0]), float(w().knock[1]), rough)
		var pos := {}                                       # grid corner -> its place
		for ix in 3:
			for iy in 3:
				for iz in 3:
					if ix == 1 and iy == 1 and iz == 1:
						continue
					var c := Vector3(ix - 1, iy - 1, iz - 1)
					var m := pow(pow(absf(c.x), k) + pow(absf(c.y), k) + pow(absf(c.z), k), 1.0 / k)
					var key := ix * 9 + iy * 3 + iz
					pos[key] = c / m * 0.5 + Vector3(_hash3(si, key, 1) - 0.5, _hash3(si, key, 2) - 0.5, _hash3(si, key, 3) - 0.5) * 2.0 * amp
		var verts := PackedVector3Array()
		var nrm := PackedVector3Array()
		var cols := PackedColorArray()
		var idx := PackedInt32Array()
		for axis in 3:                                       # the six faces, each with its own nine corners
			for sgn in [0, 2]:
				var base := verts.size()
				var fn := Vector3.ZERO
				fn[axis] = float(sgn - 1)
				for u in 3:
					for v in 3:
						var g := [0, 0, 0]
						g[axis] = sgn
						g[(axis + 1) % 3] = u
						g[(axis + 2) % 3] = v
						var p: Vector3 = pos[g[0] * 9 + g[1] * 3 + g[2]]
						verts.append(p)
						nrm.append(fn.lerp(p.normalized(), soft).normalized())
						var ends := int(u != 1) + int(v != 1)
						var sh: float = [1.0, lerpf(1.0, edge_dark, 0.5), edge_dark][ends]
						cols.append(Color(sh, sh, sh))
				for u in 2:
					for v in 2:
						var q := [base + u * 3 + v, base + (u + 1) * 3 + v, base + (u + 1) * 3 + v + 1, base + u * 3 + v + 1]
						for tri in [[0, 1, 2], [0, 2, 3]]:
							var a: int = q[tri[0]]
							var b: int = q[tri[1]]
							var c2: int = q[tri[2]]
							if (verts[b] - verts[a]).cross(verts[c2] - verts[a]).dot(fn) > 0.0:   # Godot's front faces wind clockwise
								var t := b
								b = c2
								c2 = t
							idx.append_array([a, b, c2])
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = verts
		arr[Mesh.ARRAY_NORMAL] = nrm
		arr[Mesh.ARRAY_COLOR] = cols
		arr[Mesh.ARRAY_INDEX] = idx
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		mesh.surface_set_material(0, material())
		_meshes.append(mesh)
	return _meshes


static func material() -> ShaderMaterial:
	ready()
	if _mat == null:
		var T: Dictionary = w().texture
		_mat = ShaderMaterial.new()
		_mat.shader = load("res://shaders/stone_wall.gdshader")
		_mat.set_shader_parameter("col_tex", load(T.c))
		_mat.set_shader_parameter("nrm_tex", load(T.n))
		_mat.set_shader_parameter("tex_scale", 1.0 / float(T.tile_m))
		_mat.set_shader_parameter("tex_mean", Color(T.mean[0], T.mean[1], T.mean[2]).linear_to_srgb())   # PL3: as a colour (see floor_material)
		_mat.set_shader_parameter("detail", float(T.detail))
		_mat.set_shader_parameter("bump", float(T.bump))
	return _mat


## The stone colour of a wall in a town whose own stone has this colour.
static func tint(town_stone: Color) -> Color:
	ready()
	var C: Dictionary = w().colour
	return Color(C.base[0], C.base[1], C.base[2]).lerp(town_stone, float(C.town_mix))


static func backing() -> Color:
	ready()
	return Color(w().backing[0], w().backing[1], w().backing[2])


## KA3: each wall and row of caps takes its chances from where it begins, not from how many were laid before it: one more opening somewhere else leaves its stones as they were.
var by_place := false


func _init(seed_: int) -> void:
	ready()
	_seed = seed_
	for i in int(w().shapes):
		_xf.append([])
		_col.append([])
		_cus.append([])


func _put(rng: RandomNumberGenerator, at: Vector3, along: Vector3, up: Vector3, out: Vector3, size: Vector3, col: Color, neat: float) -> void:
	var n := _xf.size()
	var r := roughness()
	var si := clampi(int((r * 0.75 * (1.0 - neat) + rng.randf() * 0.45) * n), 0, n - 1)
	if few > 0:
		si = (si * few / n) * n / few
	var b := Basis(along * size.x * (1.0 if rng.randf() < 0.5 else -1.0), up * size.y * (1.0 if rng.randf() < 0.5 else -1.0), out * size.z)
	if b.determinant() < 0.0:                                  # keep the stone the right way out
		b = Basis(-b.x, b.y, b.z)
	(_xf[si] as Array).append(Transform3D(b, at))
	if at.y < wet_y:
		col = col * lerpf(1.0, wet_dark, clampf((wet_y - at.y) / 0.35, 0.0, 1.0))
		if weed.a > 0.0:
			col = col.lerp(weed * (1.0 + 1.0 * rng.randf()), clampf((wet_y * 0.75 - at.y + rng.randf_range(-0.25, 0.25)) / 0.5, 0.0, 0.5))
		col.a = 1.0
	(_col[si] as Array).append(col)
	(_cus[si] as Array).append(Color(rng.randf(), rng.randf(), rng.randf(), 1.0 if lay == null else lay.key(at, what)))
	count += 1


## PL4: one small loose stone lying on the ground at `at`, about `size` metres across.
func loose(at: Vector3, size: float, tint_: Color, key: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([_seed, key, 7717])
	var a := rng.randf() * TAU
	var b := Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, rng.randf_range(-0.3, 0.3))
	var sz := Vector3(size * rng.randf_range(1.0, 1.6), size * rng.randf_range(0.45, 0.75), size * rng.randf_range(0.8, 1.2))
	_put(rng, at + Vector3(0, sz.y * 0.3, 0), b.x, b.y, b.z, sz, _colour(rng, tint_), 0.0)


func _colour(rng: RandomNumberGenerator, tint_: Color, light := 1.0) -> Color:
	var C: Dictionary = w().colour
	var v := (1.0 + rng.randf_range(-float(C.vary), float(C.vary))) * light
	var w := rng.randf_range(-float(C.warm), float(C.warm))
	if rng.randf() < float(C.odd_share):
		v *= float(C.odd_dark)
	return Color(tint_.r * v * (1.0 + w), tint_.g * v, tint_.b * v * (1.0 - w))


## Where the line is at s metres along it: [point, tangent, index of its segment, share along that segment].
static func _at(line: PackedVector2Array, acc: PackedFloat32Array, s: float, from := 0) -> Array:
	var i := from
	while i > 0 and acc[i] > s:
		i -= 1
	while i < acc.size() - 2 and acc[i + 1] < s:
		i += 1
	var seg := acc[i + 1] - acc[i]
	var t := (s - acc[i]) / seg if seg > 0.0001 else 0.0
	var tan := (line[i + 1] - line[i]).normalized()
	return [line[i] + (line[i + 1] - line[i]) * t, tan, i, clampf(t, 0.0, 1.0)]


## S2: the upper edge and the height of row k (0 = the first below the datum, 1 below that, -1 above it).
func _row_at(k: int) -> Vector2:
	var W: Dictionary = w()
	var hh := func(j: int) -> float: return float(W.course) * (1.0 + (_hash3(int(datum * 100.0), j, 5) * 2.0 - 1.0) * (0.06 + 0.22 * roughness()))
	while _rows_dn.size() <= maxi(k, 0) + 1:
		_rows_dn.append(datum if _rows_dn.is_empty() else _rows_dn[-1] - float(hh.call(_rows_dn.size() - 1)))
	while _rows_up.size() <= maxi(-k, 0) + 1:
		_rows_up.append(datum if _rows_up.is_empty() else _rows_up[-1] + float(hh.call(-_rows_up.size())))
	if k >= 0:
		return Vector2(_rows_dn[k], _rows_dn[k] - _rows_dn[k + 1])
	return Vector2(_rows_up[-k], _rows_up[-k] - _rows_up[-k - 1])


## The line cut into faces at every corner sharper than the data's limit:
## [{line, bot, top, turn0, turn1}] (turn = the signed turn in degrees at that end, 0 = a free end).
func _faces(line: PackedVector2Array, bot: PackedFloat32Array, top: PackedFloat32Array) -> Array:
	var limit := float(w().corner_turn_deg)
	var out := []
	var cur := {"line": PackedVector2Array([line[0]]), "bot": PackedFloat32Array([bot[0]]), "top": PackedFloat32Array([top[0]]), "turn0": 0.0, "turn1": 0.0}
	for i in range(1, line.size()):
		cur.line.append(line[i])
		cur.bot.append(bot[i])
		cur.top.append(top[i])
		if i < line.size() - 1:
			var a := (line[i] - line[i - 1]).normalized()
			var b := (line[i + 1] - line[i]).normalized()
			var turn := rad_to_deg(a.angle_to(b))
			if absf(turn) > limit:
				cur.turn1 = turn
				out.append(cur)
				cur = {"line": PackedVector2Array([line[i]]), "bot": PackedFloat32Array([bot[i]]), "top": PackedFloat32Array([top[i]]), "turn0": turn, "turn1": 0.0}
	out.append(cur)
	return out


## A wall of stones along `line` (points on the ground, x and z), from bot[i] up to top[i] at each point.
## face = +1: the wall shows on the right of the line's direction (the outside of a line that goes round
## anticlockwise seen from above with x right and z down the screen); -1: on the left.
## tint_ = the stones' colour. with_cap = a row of flat cap stones on top. cap_depth = their depth (0 = the data's).
## skip_cap(point) -> true leaves the cap out there (the head of a flight of steps).
func wall(line: PackedVector2Array, bot: PackedFloat32Array, top: PackedFloat32Array, face: float, tint_: Color, with_cap := true, cap_depth := 0.0, skip_cap := Callable(), lean := 1.0) -> void:
	if line.size() < 2:
		return
	if by_place:
		_run = hash([line[0].snapped(Vector2(0.02, 0.02)), face])
	var W: Dictionary = w()
	var r := roughness()
	var cap_h := float(W.cap.height) if with_cap else 0.0
	var lift := float(W.cap.lift) if with_cap else 0.0
	var faces := _faces(line, bot, top)
	for fi in faces.size():
		var F: Dictionary = faces[fi]
		var fl: PackedVector2Array = F.line
		var acc := PackedFloat32Array([0.0])
		for i in range(1, fl.size()):
			acc.append(acc[i - 1] + fl[i].distance_to(fl[i - 1]))
		var L := acc[acc.size() - 1]
		if L < 0.05:
			continue
		var top_max := -INF
		var bot_min := INF
		for i in fl.size():
			top_max = maxf(top_max, F.top[i])
			bot_min = minf(bot_min, F.bot[i])
		var quoin0: bool = float(F.turn0) * face > 0.0          # an outside corner at this end: the stones lock round it
		var quoin1: bool = float(F.turn1) * face > 0.0
		var y := top_max - cap_h + lift
		var course := 0
		var prev := PackedFloat32Array()
		var set_rows: bool = W.has("mortar") and not is_nan(datum)
		if set_rows:
			while _row_at(course - 1).x - _row_at(course - 1).y < y - 0.001 and course > -400:
				course -= 1
			while _row_at(course).x - _row_at(course).y >= y and course < 400:
				course += 1
		while y > bot_min and course < 400:
			var rng := RandomNumberGenerator.new()
			rng.seed = hash([_seed, _run, fi, course])
			var h := float(W.course) * (1.0 + rng.randf_range(-1.0, 1.0) * (0.06 + 0.22 * r))
			var new: bool = W.has("mortar")
			if set_rows:
				var R := _row_at(course)
				y = R.x
				h = R.y
				if y <= bot_min:
					break
			var yc := y - h * 0.5
			var rs := RandomNumberGenerator.new()
			var nth := 0
			var hint := 0
			var ext0 := float(W.depth) * 0.55 if quoin0 and posmod(course, 2) == 0 else 0.0
			var ext1 := float(W.depth) * 0.55 if quoin1 and posmod(course, 2) == 1 else 0.0
			var s := -ext0
			var end := L + ext1
			var joints := PackedFloat32Array()
			var pj := 0
			while s < end - 0.01:
				var lmin := float(W.length[0]) * (1.0 - 0.3 * r)
				var lmax := float(W.length[1]) * (1.0 + 0.25 * r)
				var first := s <= -ext0 + 0.001
				var l := rng.randf_range(lmin, lmax)
				var is_quoin := (first and quoin0) or false
				if is_quoin:
					l = maxf(l, float(W.length[1]) * 0.8)
				while pj < prev.size() and prev[pj] < s + l - 0.09:    # break joint with the row below
					pj += 1
				if pj < prev.size() and absf(prev[pj] - (s + l)) < 0.09:
					l += 0.14
				if s + l > end - lmin * 0.7:                        # the last stone fills what is left
					l = end - s
					is_quoin = is_quoin or quoin1
				var sm := clampf(s + l * 0.5, 0.0, L)
				var P := _at(fl, acc, sm, hint)
				var i0: int = P[2]
				hint = maxi(0, i0 - 1)
				nth += 1
				if new:                                             # each stone has its own chances, so a stretch with none of this row's stones is passed quickly
					if minf(F.bot[i0], F.bot[i0 + 1]) - 0.1 > y or maxf(F.top[i0], F.top[i0 + 1]) + 0.6 < y - h:
						s += l
						joints.append(s)
						continue
					rs.seed = hash([_seed, _run, fi, course, nth])
				var rn := rs if new else rng
				var tb := lerpf(F.bot[i0], F.bot[i0 + 1], P[3])
				var tt := lerpf(F.top[i0], F.top[i0 + 1], P[3]) - cap_h + lift
				var hs := h * (1.0 + rn.randf_range(-1.0, 1.0) * (0.03 + 0.2 * r * r))
				var ys := yc
				var dy := rn.randf_range(-1.0, 1.0) * h * (0.01 + 0.1 * r * r)
				var grow := float(W.corner_grow) if is_quoin else 1.0
				var draw := ys + hs * 0.5 <= tt + 0.03 and ys + hs * 0.5 > tb
				# every random number below is drawn whether the stone is laid or not, so a wall cut shorter keeps its other stones
				var tilt := deg_to_rad(rn.randf_range(-1.0, 1.0) * (0.4 + 7.0 * r * r)) * (0.3 if is_quoin else 1.0)
				var nod := deg_to_rad(rn.randf_range(-1.0, 1.0) * (0.4 + 5.0 * r * r))
				var pr := float(W.proud) + rn.randf_range(-1.0, 1.0) * (0.012 + 0.07 * r * r)
				var dep := float(W.depth) * grow * (1.0 + rn.randf_range(-0.15, 0.15))
				var col := _colour(rn, tint_)
				var keep := rn.randf()
				if new:                                             # S1: closer, flatter work; the stones under a sloping top are cut to fit
					dy *= float(W.wander)
					tilt *= float(W.tilt)
					nod *= float(W.tilt)
					pr = float(W.proud) + rn.randf_range(-1.0, 1.0) * float(W.proud_vary)
					var Pa := _at(fl, acc, clampf(s, 0.0, L), maxi(0, hint - 3))
					var Pb := _at(fl, acc, clampf(s + l, 0.0, L), hint)
					var tm := minf(lerpf(F.top[Pa[2]], F.top[Pa[2] + 1], Pa[3]), lerpf(F.top[Pb[2]], F.top[Pb[2] + 1], Pb[3])) - cap_h + lift
					if ys + hs * 0.5 > tm + 0.02:
						hs = tm - (ys - h * 0.5)
						dy = 0.0
						draw = hs > 0.06 and tm > tb
						ys = tm - hs * 0.5
				if draw:
					var tan: Vector2 = P[1]
					var nrm := Vector2(tan.y, -tan.x) * face
					var mid: Vector2 = (P[0] as Vector2) + tan * ((s + l * 0.5) - sm)
					var lean_out := float(W.batter) * lean * maxf(0.0, ((top_max if not new else tt) - ys))
					var c := Vector3(mid.x, ys + dy, mid.y) + Vector3(nrm.x, 0, nrm.y) * (pr + lean_out - dep * 0.5)
					var bx := Vector3(tan.x, 0, tan.y)
					var bz := Vector3(nrm.x, 0, nrm.y)
					var basis := Basis(bx, Vector3.UP, bz).rotated(bz, tilt).rotated(bx.rotated(bz, tilt), nod)
					var gap := float(W.gap) + (0.022 if not new else float(W.gap_vary)) * r * keep
					_put(rn, c, basis.x, basis.y, basis.z, Vector3(maxf(0.08, l - gap), hs - gap * 0.6, dep), col, 1.0 if is_quoin else 0.0)
					if lay != null:                                     # K-quay: the mortar behind this one stone, laid with it
						_bed_stone(mid - tan * l * 0.5, mid + tan * l * 0.5, maxf(ys - hs * 0.5 - 0.02, tb), minf(ys + hs * 0.5 + 0.02, tt), tt, nrm, lean, s, l, tint_)
					if new and rn.randf() < float(W.wedge.share) and s + l < end - 0.1:   # S1: a small wedge stone in the hole where the corners meet
						var ws := rn.randf_range(float(W.wedge.size[0]), float(W.wedge.size[1]))
						var e := (P[0] as Vector2) + tan * (s + l - sm)
						var ey := ys + (hs * 0.5 if rn.randf() < 0.5 else -hs * 0.5)
						if ey < tt - 0.06 and ey > tb:
							var wc := Vector3(e.x, ey, e.y) + bz * (float(W.proud) + float(W.batter) * lean * maxf(0.0, tt - ey) - float(W.wedge.behind) - 0.09)
							var wb := basis.rotated(bz, rn.randf_range(-0.7, 0.7))
							_put(rn, wc, wb.x, wb.y, wb.z, Vector3(ws * rn.randf_range(1.0, 1.7), ws, 0.18), _colour(rn, tint_, float(W.wedge.light)), 0.0)
				s += l
				joints.append(s)
			prev = joints
			y -= h
			course += 1
		if W.has("mortar") and lay == null:
			_bed_wall(F, acc, top_max, cap_h - lift, face, tint_, lean)
	if with_cap:
		caps(line, top, face, tint_, cap_depth, skip_cap)
	_run += 1


## A row of flat cap stones along `line` at the heights in `top` (the kerb of a piazza, the top of a wall).
## The row is laid face by face, so no cap stone sticks out past a corner.
func caps(line: PackedVector2Array, top: PackedFloat32Array, face: float, tint_: Color, depth := 0.0, skip := Callable()) -> void:
	if line.size() < 2:
		return
	if by_place:
		_run = hash([line[0].snapped(Vector2(0.02, 0.02)), face])
	var W: Dictionary = w()
	var K: Dictionary = W.cap
	var was_what := what
	what = QuayLaying.CAP
	var r := roughness()
	var dep0 := depth if depth > 0.0 else float(K.depth)
	var faces := _faces(line, top, top)
	for fi in faces.size():
		var F: Dictionary = faces[fi]
		var fl: PackedVector2Array = F.line
		var acc := PackedFloat32Array([0.0])
		for i in range(1, fl.size()):
			acc.append(acc[i - 1] + fl[i].distance_to(fl[i - 1]))
		var L := acc[acc.size() - 1]
		if L < 0.05:
			continue
		var rng := RandomNumberGenerator.new()
		rng.seed = hash([_seed, _run, fi, "cap"])
		var over0 := float(K.overhang) + float(W.proud)
		var s := -over0 if float(F.turn0) * face > 0.0 else 0.0      # at an outside corner the cap runs on to cover the corner
		var end := L + (over0 if float(F.turn1) * face > 0.0 else 0.0)
		while s < end - 0.01:
			var l := rng.randf_range(float(K.length[0]), float(K.length[1]) * (1.0 + 0.2 * r))
			if s + l > end - float(K.length[0]) * 0.6:
				l = end - s
			var sm := clampf(s + l * 0.5, 0.0, L)
			var P := _at(fl, acc, sm)
			var i0: int = P[2]
			var ty := lerpf(F.top[i0], F.top[i0 + 1], P[3])
			var slope := atan2(F.top[i0 + 1] - F.top[i0], maxf(0.01, acc[i0 + 1] - acc[i0]))
			var hs := float(K.height) * (1.0 + rng.randf_range(-1.0, 1.0) * (0.05 + 0.22 * r))
			var dep := dep0 * (1.0 + rng.randf_range(-1.0, 1.0) * (0.03 + 0.1 * r))
			var over := float(K.overhang) + rng.randf_range(-1.0, 1.0) * (0.01 + 0.05 * r)
			var tilt := deg_to_rad(rng.randf_range(-1.0, 1.0) * (0.4 + 3.0 * r * r))
			var yaw := deg_to_rad(rng.randf_range(-1.0, 1.0) * (0.5 + 5.0 * r * r))
			var drop := 0.0
			var long := l
			if W.has("mortar"):                                 # S1: flat, level caps: the tops in one plane, each stone's thickness taken off below
				tilt *= float(K.uneven)
				yaw *= float(K.uneven)
				over = float(K.overhang) + rng.randf_range(-1.0, 1.0) * float(K.ragged)
				hs = float(K.height) * (1.0 + rng.randf_range(0.0, 0.25))
				drop = (hs - float(K.height)) * 0.5 + rng.randf_range(0.0, float(K.step))
				long = l / cos(slope)                           # a cap on a slope is as long as the slope: this left the gaps beside the piazza steps
			var col := _colour(rng, tint_, float(W.colour.cap_light))
			var tan: Vector2 = P[1]
			var mid: Vector2 = (P[0] as Vector2) + tan * ((s + l * 0.5) - sm)
			if not (skip.is_valid() and skip.call(mid)):
				var nrm := Vector2(tan.y, -tan.x) * face
				var bx := Vector3(tan.x, 0, tan.y).rotated(Vector3.UP, yaw)
				var bz := Vector3(nrm.x, 0, nrm.y).rotated(Vector3.UP, yaw)
				var basis := Basis(bx, Vector3.UP, bz).rotated(bz, -slope * face + tilt)
				var c := Vector3(mid.x, ty + float(K.lift) - float(K.height) * 0.5 - drop, mid.y) + Vector3(nrm.x, 0, nrm.y) * (float(W.proud) + over - dep * 0.5)
				_put(rng, c, basis.x, basis.y, basis.z, Vector3(maxf(0.1, long - float(W.gap) - (0.015 * r if not W.has("mortar") else 0.004)), hs, dep), col, 0.7)
				if W.has("mortar"):
					_bed_cap(mid - tan * l * 0.5, mid + tan * l * 0.5, ty - slope_drop(slope, l), ty + slope_drop(slope, l), nrm, dep0, tint_, s)
			s += l
	what = was_what
	_run += 1


## K-quay: what _bed_wall lays in one sheet, for one stone alone: from a to b along the wall, between the heights lo and hi; tt = the wall's top there.
func _bed_stone(a: Vector2, b: Vector2, lo: float, hi: float, tt: float, nrm: Vector2, lean: float, s: float, l: float, tint_: Color) -> void:
	var W: Dictionary = w()
	if _bed == null:
		_bed = MeshBuilder.new()
	var pd := float(W.proud) - float(W.mortar.behind)
	var bt := float(W.batter) * lean
	var ol := nrm * (pd + bt * maxf(0.0, tt - lo))
	var oh := nrm * (pd + bt * maxf(0.0, tt - hi))
	var from := tt if is_nan(datum) else datum
	var A := Vector3(a.x + ol.x, lo, a.y + ol.y)
	var B := Vector3(b.x + ol.x, lo, b.y + ol.y)
	var C := Vector3(b.x + oh.x, hi, b.y + oh.y)
	var D := Vector3(a.x + oh.x, hi, a.y + oh.y)
	var n := Vector3(nrm.x, bt, nrm.y).normalized()
	var ta := Vector2(s, from - lo)
	var tc := Vector2(s + l, from - hi)
	var k := lay.last                                           # (put in by hand, and not with quad(): there are thousands)
	var o := _bed._s("bed")
	if not o.has("k"):
		o["k"] = PackedFloat32Array()
	o.v.append_array(PackedVector3Array([A, B, C, A, C, D]))     # (seen from both sides: which way round does not matter)
	o.n.append_array(PackedVector3Array([n, n, n, n, n, n]))
	o.uv.append_array(PackedVector2Array([ta, Vector2(s + l, ta.y), tc, ta, tc, Vector2(s, tc.y)]))
	o.c.append_array(PackedColorArray([tint_, tint_, tint_, tint_, tint_, tint_]))
	o.k.append_array(PackedFloat32Array([k, k, k, k, k, k]))


static func slope_drop(slope: float, l: float) -> float:
	return tan(slope) * l * 0.5


## S1: the mortar and earth of one face of a wall: a sheet just behind the stones' faces, leaning as they do. From far off the
## same sheet shows the stones themselves as a picture, so the stones need not be drawn there. uv = metres along, metres
## below the top; uv2.x = 1 on a cap.
func _bed_wall(F: Dictionary, acc: PackedFloat32Array, top_max: float, under: float, face: float, tint_: Color, lean: float) -> void:
	var W: Dictionary = w()
	if _bed == null:
		_bed = MeshBuilder.new()
	var fl: PackedVector2Array = F.line
	var out_at := func(i: int) -> Vector2:                      # the way out at a corner of the line, long enough to keep the sheet whole round it
		var a: Vector2 = (fl[i] - fl[i - 1]).normalized() if i > 0 else (fl[1] - fl[0]).normalized()
		var b: Vector2 = (fl[i + 1] - fl[i]).normalized() if i < fl.size() - 1 else a
		var na := Vector2(a.y, -a.x) * face
		var nb := Vector2(b.y, -b.x) * face
		var n := (na + nb).normalized()
		return n / maxf(0.5, n.dot(na))
	var pd := float(W.proud) - float(W.mortar.behind)
	var bt := float(W.batter) * lean
	var spot := func(i: int, y: float) -> Vector3:
		var d := pd + bt * maxf(0.0, F.top[i] - y)
		var p: Vector2 = fl[i] + (out_at.call(i) as Vector2) * d
		if i == 0 and float(F.turn0) * face > 0.0:               # at an outside corner the two sheets meet
			p -= (fl[1] - fl[0]).normalized() * d * minf(2.0, tan(deg_to_rad(absf(F.turn0)) * 0.5))
		if i == fl.size() - 1 and float(F.turn1) * face > 0.0:
			p += (fl[i] - fl[i - 1]).normalized() * d * minf(2.0, tan(deg_to_rad(absf(F.turn1)) * 0.5))
		return Vector3(p.x, y, p.y)
	for i in fl.size() - 1:
		var t := (fl[i + 1] - fl[i]).normalized()
		var n := Vector3(t.y * face, bt, -t.x * face).normalized()
		var y0: float = F.top[i] - under * 0.5
		var y1: float = F.top[i + 1] - under * 0.5
		if (y0 - F.bot[i] < 0.03 and y1 - F.bot[i + 1] < 0.03) or not is_finite(F.bot[i]) or not is_finite(F.bot[i + 1]):
			continue
		var from := top_max if is_nan(datum) else datum
		_bed.quad("bed", spot.call(i, F.bot[i]), spot.call(i + 1, F.bot[i + 1]), spot.call(i + 1, y1), spot.call(i, y0), n, tint_,
			[Vector2(acc[i], from - F.bot[i]), Vector2(acc[i + 1], from - F.bot[i + 1]), Vector2(acc[i + 1], from - y1), Vector2(acc[i], from - y0)])


## S1: under one cap stone: the bed it lies in, and its stand-in from far off.
func _bed_cap(a: Vector2, b: Vector2, ya: float, yb: float, nrm: Vector2, dep: float, tint_: Color, s: float) -> void:
	var W: Dictionary = w()
	if _bed == null:
		_bed = MeshBuilder.new()
	if lay != null:
		_bed.num = lay.last
	var o := nrm * (float(W.proud) + float(W.cap.overhang) - 0.03)
	var i := nrm * (float(W.proud) + float(W.cap.overhang) + 0.03 - dep)
	var li := float(W.cap.lift) - 0.025
	var hh := float(W.cap.height) - 0.03
	var A := Vector3(a.x + o.x, ya + li, a.y + o.y)
	var B := Vector3(b.x + o.x, yb + li, b.y + o.y)
	var C := Vector3(b.x + i.x, yb + li, b.y + i.y)
	var D := Vector3(a.x + i.x, ya + li, a.y + i.y)
	var dn := Vector3(0, -hh, 0)
	var L := a.distance_to(b)
	var col := tint_ * float(W.colour.cap_light)
	_bed.quad("cap", A, B, C, D, Vector3.UP, col, [Vector2(s, 0), Vector2(s + L, 0), Vector2(s + L, dep), Vector2(s, dep)])
	_bed.quad("cap", A + dn, B + dn, B, A, Vector3(nrm.x, 0, nrm.y), col, [Vector2(s, hh), Vector2(s + L, hh), Vector2(s + L, 0), Vector2(s, 0)])
	_bed.quad("cap", D + dn, C + dn, C, D, Vector3(-nrm.x, 0, -nrm.y), col, [Vector2(s, hh), Vector2(s + L, hh), Vector2(s + L, 0), Vector2(s, 0)])


## One straight row of block stones from a to b with their tops at y_top and their faces towards `out`
## (the front edge of a step). depth = front to back, height = top to bottom, lens = [shortest, longest].
## uneven = [metres the whole row's edge may sit in or out, metres its top may sit up or down].
## proud = how far the faces stand in front of the line (the plain riser behind must never show in front of them).
func row(a: Vector2, b: Vector2, y_top: float, out: Vector2, tint_: Color, depth: float, height: float, lens: Array, uneven: Array, key: int, proud := 0.045) -> void:
	var L := a.distance_to(b)
	if L < 0.05:
		return
	var W: Dictionary = w()
	var r := roughness()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([_seed, _run if not by_place else 0, "row", key])
	var tan := (b - a) / L
	var shift := rng.randf_range(-1.0, 1.0) * float(uneven[0])
	var lift := rng.randf_range(-1.0, 1.0) * float(uneven[1])
	var bx := Vector3(tan.x, 0, tan.y)
	var bz := Vector3(out.x, 0, out.y)
	var s := 0.0
	while s < L - 0.01:
		var l := rng.randf_range(float(lens[0]), float(lens[1]))
		if s + l > L - float(lens[0]) * 0.6:
			l = L - s
		var mid := a + tan * (s + l * 0.5)
		var hs := height * (1.0 + rng.randf_range(-0.04, 0.04))
		var dep := depth * (1.0 + rng.randf_range(-0.1, 0.1))
		var yaw := deg_to_rad(rng.randf_range(-1.0, 1.0) * (0.5 + 3.0 * r * r))
		var up := rng.randf_range(-1.0, 1.0) * float(uneven[1])
		var col := _colour(rng, tint_, float(W.colour.cap_light))
		var c := Vector3(mid.x, y_top + lift + up - hs * 0.5, mid.y) + bz * (proud + shift + rng.randf_range(-0.012, 0.012) - dep * 0.5)
		_put(rng, c, bx.rotated(Vector3.UP, yaw), Vector3.UP, bz.rotated(Vector3.UP, yaw), Vector3(maxf(0.1, l - float(W.gap) - 0.006), hs, dep), col, 0.75)
		s += l


## S3: one step of a stair in a lane: a row of worn blocks from side to side, each as deep as the step is at its place, so on a
## bend they fan out with no gaps. a, na = the middle of the step's start and its sideways; b, nb = its end; half = half the
## lane's width; y = the top; rise = how much the step stands above the one before (below 0: under it). Numbers: S.
func step(a: Vector2, na: Vector2, b: Vector2, nb: Vector2, half: float, y: float, rise: float, tint_: Color, S: Dictionary, key: int, ragged := []) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([_seed, "step", key])
	var from := -half                                         # KA3: ragged = [how much further in, how much further out] the row may begin and end
	var to := half
	if not ragged.is_empty():
		from -= rng.randf_range(-float(ragged[0]), float(ragged[1]))
		to += rng.randf_range(-float(ragged[0]), float(ragged[1]))
	var W: Dictionary = w()
	var up := 1.0 if rise >= 0.0 else -1.0
	var hgt := absf(rise) + 0.14
	var col0 := tint_ * float(S.light)
	var u := from
	while u < to - 0.01:
		var l := rng.randf_range(float(S.length[0]), float(S.length[1]))
		if u + l > to - float(S.length[0]) * 0.7:
			l = to - u
		var m := u + l * 0.5
		var p0 := a + na * m
		var p1 := b + nb * m
		var way := p1 - p0
		var deep := way.length()
		if deep > 0.05:
			way /= deep
			var front := rng.randf_range(-1.0, 1.0) * float(S.uneven_edge)
			var under := float(S.under)
			var mid := (p0 + p1) * 0.5 + way * up * (under - front) * 0.5   # the front edge faces down the stair; the back runs in under the step above
			var side := (na + nb).normalized()
			var yaw := deg_to_rad(rng.randf_range(-1.0, 1.0) * float(S.nudge))
			var bx := Vector3(side.x, 0, side.y).rotated(Vector3.UP, yaw)
			var bz := Vector3(-way.x * up, 0, -way.y * up)
			bz = (bz - bx * bz.dot(bx)).normalized()
			var top := y + rng.randf_range(-1.0, 1.0) * float(S.uneven_top)
			var wide := l * (a + na * (u + l)).distance_to(a + na * u) / maxf(l, 0.01)
			_put(rng, Vector3(mid.x, top - hgt * 0.5, mid.y), bx, Vector3.UP.rotated(bx, rng.randf_range(-0.012, 0.012)), bz,
				Vector3(maxf(0.1, wide - float(W.gap) - 0.008), hgt, deep + under + front), _colour(rng, col0), 0.25)
		u += l
	# what lies between the blocks, and the stair's look from far off
	half = half if ragged.is_empty() else half - float(ragged[0])
	if _bed == null:
		_bed = MeshBuilder.new()
	if lay != null:
		_bed.num = lay.last
	var y0 := y - 0.035
	var A := Vector3(a.x - na.x * half, y0, a.y - na.y * half)
	var B := Vector3(a.x + na.x * half, y0, a.y + na.y * half)
	var C := Vector3(b.x + nb.x * half, y0, b.y + nb.y * half)
	var D := Vector3(b.x - nb.x * half, y0, b.y - nb.y * half)
	var d := a.distance_to(b)
	var u0 := float(key % 7) * 3.3
	_bed.quad("cap", A, B, C, D, Vector3.UP, col0, [Vector2(u0, 0), Vector2(u0 + half * 2.0, 0), Vector2(u0 + half * 2.0, d), Vector2(u0, d)])
	var e0 := A if up > 0.0 else C
	var e1 := B if up > 0.0 else D
	var f := (a - b).normalized() * up
	var dn := Vector3(0, -hgt, 0)
	e0 -= Vector3(f.x, 0, f.y) * 0.05                            # behind the blocks' faces, however they stand
	e1 -= Vector3(f.x, 0, f.y) * 0.05
	_bed.quad("cap", e0 + dn, e1 + dn, e1, e0, Vector3(f.x, 0, f.y), col0 * 0.8, [Vector2(u0, hgt), Vector2(u0 + half * 2.0, hgt), Vector2(u0 + half * 2.0, 0), Vector2(u0, 0)])


## Put the stones in the scene under `parent` (they were laid in world places; `off` = the parent's own place).
## split = metres: a long work is cut into squares of this size, so only the near squares are drawn (0 = in one piece).
func commit(parent: Node3D, off := Vector3.ZERO, split := 0.0) -> void:
	var ms := meshes()
	last_count = count
	if keep:
		var every := []
		for list in _xf:
			every.append_array(list)
		drawn.append([parent.get_instance_id(), every])
	for i in _xf.size():
		var list: Array = _xf[i]
		if list.is_empty():
			continue
		var cells := {}
		if split > 0.0:
			for j in list.size():
				var o: Vector3 = (list[j] as Transform3D).origin
				var ck := Vector2i(floori(o.x / split), floori(o.z / split))
				if not cells.has(ck):
					cells[ck] = PackedInt32Array()
				cells[ck].append(j)
		else:
			cells[Vector2i.ZERO] = PackedInt32Array(range(list.size()))
		for ck: Vector2i in cells:
			var js: PackedInt32Array = cells[ck]
			var mid := off
			if split > 0.0:                                      # how far off a square is, is measured from its middle
				mid = Vector3((ck.x + 0.5) * split, (list[js[0]] as Transform3D).origin.y, (ck.y + 0.5) * split)
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.use_colors = true
			mm.use_custom_data = true
			mm.mesh = ms[i]
			mm.instance_count = js.size()
			for k in js.size():
				var j := js[k]
				var t: Transform3D = list[j]
				t.origin -= mid
				mm.set_instance_transform(k, t)
				mm.set_instance_color(k, ((_col[i] as Array)[j] as Color).srgb_to_linear())   # the shader works in linear light
				mm.set_instance_custom_data(k, (_cus[i] as Array)[j])
			var mi := MultiMeshInstance3D.new()
			mi.name = "Stones%d" % i
			mi.multimesh = mm
			if lay != null:
				mi.material_override = lay.material(material())
			mi.position = mid - off
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if bool(w().shadows) else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.visibility_range_end = float(w().range_m)
			mi.visibility_range_end_margin = float(w().range_margin)
			mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
			parent.add_child(mi)
			if w().has("mortar") and float(w().shadow_m) > 0.0:     # S1: near by, every stone throws its shadow
				var sh := MultiMeshInstance3D.new()
				sh.name = "StoneShadows%d" % i
				sh.multimesh = mm
				sh.material_override = mi.material_override
				sh.position = mi.position
				sh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
				sh.visibility_range_end = float(w().shadow_m)
				parent.add_child(sh)
	if _bed != null:
		var bed := MeshInstance3D.new()
		bed.name = "StoneBed"
		if lay == null:
			bed.mesh = _bed.commit({"bed": mortar_material(), "cap": cap_material()})
		else:
			bed.mesh = _bed.commit({"bed": lay.material(mortar_material()), "cap": lay.material(cap_material())})
		bed.position = -off
		parent.add_child(bed)
		_bed = null
