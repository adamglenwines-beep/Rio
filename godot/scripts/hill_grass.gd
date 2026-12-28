class_name HillGrass
extends Node3D
## L1 (stone and quay run): dry grass in clumps near the camera, laid in small squares as he moves and thinned out with distance.
## Drawing only. Which clump stands where comes from the square's own place, so the same grass is always in the same spot.
## Numbers: data/hill_look.json. What grows further off is painted on the ground (shaders/field.gdshader).

static var cfg := {}

var cover: GroundCover                  # knows the trodden ground
var ground_mat: ShaderMaterial          # the ground's own colours, copied to the blades
var mat: ShaderMaterial
var _meshes: Array[ArrayMesh] = []
var _squares := {}                      # square -> {"node", "n", "key"} ("node" is null where nothing grows)
var _last_cam := Vector3.INF
var _todo: Array = []
var _stale := {}                        # squares to look at again after the town changed
var laid_ms := 0.0                      # the longest one frame has spent on it, for the timing notes


static func ready() -> void:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/hill_look.json"))


func _ready() -> void:
	ready()
	name = "HillGrass"
	mat = ShaderMaterial.new()
	mat.shader = load("res://shaders/hill_grass.gdshader")
	var rng := RandomNumberGenerator.new()
	rng.seed = 31
	for i in 4:
		_meshes.append(_clump(rng))
	take_colours()


## The ground's colours and pictures, so the foot of a blade is the colour of the earth it stands in.
func take_colours() -> void:
	var G: Dictionary = cfg.grass
	mat.set_shader_parameter("noise_tex", load("res://textures/noise.png"))
	for k in ["g_grass", "g_dry", "g_earth", "g_scrub", "g_patch", "own_hue"]:
		mat.set_shader_parameter(k, ground_mat.get_shader_parameter(k))
	for m: ShaderMaterial in [mat, ground_mat]:
		ground_look(m, true)
	mat.set_shader_parameter("straw", Vector3(cfg.straw[0], cfg.straw[1], cfg.straw[2]))
	mat.set_shader_parameter("green", Vector3(cfg.green[0], cfg.green[1], cfg.green[2]))
	mat.set_shader_parameter("full_m", float(G.full_m) * _far())
	mat.set_shader_parameter("range_m", float(G.range_m) * _far())
	mat.set_shader_parameter("blade_w", float(G.wide) * 0.5)


## The painted ground's share of L1 (field.gdshader): on, or as it was.
static func ground_look(m: ShaderMaterial, yes: bool) -> void:
	ready()
	var L: Dictionary = cfg.ground
	m.set_shader_parameter("hill_tint", Vector3(L.tint[0], L.tint[1], L.tint[2]))
	m.set_shader_parameter("hill_tint_by", float(L.tint_by) if yes else 0.0)
	m.set_shader_parameter("hill_earth", Vector3(L.earth[0], L.earth[1], L.earth[2]))
	m.set_shader_parameter("hill_earth_by", float(L.earth_by) if yes else 0.0)
	m.set_shader_parameter("hill_tex", load("res://textures/hill_grass.webp"))
	m.set_shader_parameter("hill_amount", float(L.amount) if yes else 0.0)
	m.set_shader_parameter("hill_near", float(L.tile_near))
	m.set_shader_parameter("hill_far", float(L.tile_far))


func _share() -> float:
	return float(Quality.numbers("plants").grass[0])


func _far() -> float:
	return float(Quality.numbers("plants").grass[1])


## One clump: single three-cornered blades leaning out of a patch. The way a blade is wide goes in its normal.
func _clump(rng: RandomNumberGenerator) -> ArrayMesh:
	var G: Dictionary = cfg.grass
	var v := PackedVector3Array()
	var nr := PackedVector3Array()
	var uv := PackedVector2Array()
	var c := PackedColorArray()
	for i in int(G.blades):
		var a := TAU * (i + rng.randf()) / int(G.blades)
		var out := Vector3(cos(a), 0, sin(a))
		var side := Vector3(-out.z, 0, out.x).rotated(Vector3.UP, rng.randf_range(-0.7, 0.7))
		var root := out * float(G.spread) * sqrt(rng.randf())
		var h := rng.randf_range(float(G.tall[0]), float(G.tall[1]))
		var top := root + out * h * rng.randf_range(0.15, 0.85) + Vector3.UP * h
		var shade := Color(rng.randf(), rng.randf(), 0)
		for e in [[root - Vector3.UP * 0.03, -1.0, 0.0], [root - Vector3.UP * 0.03, 1.0, 0.0], [top, 0.0, 1.0]]:
			v.append(e[0])
			nr.append(side)
			uv.append(Vector2(e[1], e[2]))
			c.append(shade)
	return cover._mesh(v, nr, c, uv)


## The town or the picture setting changed: every square is looked at again, a few a frame.
func town_changed() -> void:
	for k in _squares:
		_stale[k] = true
	_last_cam = Vector3.INF


## K7: the ground inside `r` has another height now.
func on_new_ground(r: Rect2) -> void:
	var s := float(cfg.grass.square_m)
	for k in _squares:
		if Rect2(Vector2(k) * s, Vector2(s, s)).grow(1.0).intersects(r):
			_stale[k] = true
	_last_cam = Vector3.INF


func clear() -> void:
	for k in _squares:
		if _squares[k].node != null:
			_squares[k].node.queue_free()
	_squares = {}
	_stale = {}
	_todo = []
	_last_cam = Vector3.INF


func _process(_dt: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null or not visible:
		return
	var at := cam.global_position
	if at.distance_to(_last_cam) > 2.0:
		_last_cam = at
		_look_round(at)
	if _todo.is_empty():
		return
	var t0 := Time.get_ticks_usec()
	while not _todo.is_empty() and Time.get_ticks_usec() - t0 < float(cfg.grass.ms) * 1000.0:
		_lay(_todo.pop_back())
	laid_ms = maxf(laid_ms, (Time.get_ticks_usec() - t0) / 1000.0)


## Which squares are near enough, how many of their clumps show, and which must still be laid (the nearest last, as they are
## taken from the end).
func _look_round(at: Vector3) -> void:
	var G: Dictionary = cfg.grass
	var s := float(G.square_m)
	var far := float(G.range_m) * _far()
	var full := float(G.full_m) * _far()
	var share := _share()
	var seen := {}
	var want := []
	var r := int(ceil(far / s))
	var c0 := Vector2i(floori(at.x / s), floori(at.z / s))
	for iz in range(-r, r + 1):
		for ix in range(-r, r + 1):
			var k := c0 + Vector2i(ix, iz)
			var mid := Vector2((k.x + 0.5) * s, (k.y + 0.5) * s)
			var flat := Vector2(at.x, at.z).distance_to(mid)
			if flat > far:
				continue
			var have = _squares.get(k)
			var y: float = have.y if have != null else PlotField.height(mid.x, mid.y)
			var d := sqrt(flat * flat + (at.y - y) * (at.y - y))
			if d > far:
				continue
			seen[k] = true
			if have == null or _stale.has(k):
				want.append([d, k])
			if have != null and have.node != null:
				var part := share * lerpf(1.0, 0.22, smoothstep(full, far, d))
				(have.node as MultiMeshInstance3D).multimesh.visible_instance_count = int(have.n * part)
				have.node.visible = true
	for k in _squares.keys():
		if not seen.has(k):
			if _squares[k].node != null:
				_squares[k].node.visible = false
			if Vector2(k - c0).length() * s > far * 1.6:            # far behind: let it go
				if _squares[k].node != null:
					_squares[k].node.queue_free()
				_squares.erase(k)
				_stale.erase(k)
	want.sort_custom(func(a, b): return a[0] > b[0])
	_todo = want


func _lay(e: Array) -> void:
	var G: Dictionary = cfg.grass
	var k: Vector2i = e[1]
	var s := float(G.square_m)
	var x0 := k.x * s
	var z0 := k.y * s
	_stale.erase(k)
	# D4: the ground at the metre corners as it is drawn: between them lie its triangles
	var m := int(s) + 1
	var sq := DrawnGround.square(x0, z0, m)
	var hs: PackedFloat32Array = sq[0]
	var near: PackedByteArray = sq[1]                         # empty: the ground gives way nowhere here
	var tw: PackedFloat32Array = sq[2]                        # empty: no terraces here
	var top := -INF
	for y in hs:
		top = maxf(top, y)
	var was = _squares.get(k)
	var out := {"node": null, "n": 0, "y": hs[(m / 2) * m + m / 2], "wear": 0}
	var field := cover.field
	if top >= float(G.min_height) and PlotField.on_maps(Vector2(x0 + s * 0.5, z0 + s * 0.5)):
		var rng := RandomNumberGenerator.new()
		rng.seed = hash([k, "grass"])
		var xf: Array[Transform3D] = []
		var near_built := field.plots.lane_at(Vector2(x0 + s * 0.5, z0 + s * 0.5)) != 0 or cover.wear_at(Vector2(x0 + s * 0.5, z0 + s * 0.5)) > 0.0 \
			or cover.wear_at(Vector2(x0, z0)) > 0.0 or cover.wear_at(Vector2(x0 + s, z0)) > 0.0 or cover.wear_at(Vector2(x0, z0 + s)) > 0.0 or cover.wear_at(Vector2(x0 + s, z0 + s)) > 0.0 \
			or field.ramps().on_ground().any(func(r): return (r.top as Vector2).distance_to(Vector2(x0 + s * 0.5, z0 + s * 0.5)) < s + float(r.s2) + 3.0)   # (R2: a ramp is narrower than a square)
		var used := GroundCover.GroundUse.on()                # LOOK2
		if used and not near_built:
			near_built = [Vector2(x0 + s * 0.5, z0 + s * 0.5), Vector2(x0, z0), Vector2(x0 + s, z0), Vector2(x0, z0 + s), Vector2(x0 + s, z0 + s)].any(func(q: Vector2) -> bool: return cover.use.at(q) > 0.0)
		var mid := Vector3(x0 + s * 0.5, out.y, z0 + s * 0.5)
		var most := float(G.max_steep)                        # (the same limit as a rise over a metre, squared: quicker to ask of every clump)
		var steepest := 1.0 / ((1.0 - most) * (1.0 - most)) - 1.0
		var low := float(G.min_height)
		var most_own := sqrt(steepest)
		var wide := float(G.spread)
		var worn := float(G.worn)
		var patches := 0.3 * float(G.bare)
		var cliff := not near.is_empty()
		var terraced := not tw.is_empty()
		var walls := Terraces.some and range(0, int(s) + 1).any(func(a): return range(0, int(s) + 1).any(func(b): return not Terraces.walls_at(Vector2(x0 + a, z0 + b)).is_empty()))    # K7
		var T: Dictionary = cover.use.C.two.tufts            # LOOK23C
		var tufted := used and near_built and not walls and not terraced and GroundCover.GroundUse.two() and float(T.share) > 0.0
		var may := []                                         # [which clump, its cell, where, how big as a tuft]
		var barest := PackedFloat32Array()                    # the barest earth found in each of 10 x 10 cells
		barest.resize(100)
		var cell := 0
		var rng_t := RandomNumberGenerator.new()
		rng_t.seed = hash([k, "edge"])
		for i in int(float(G.per_m2) * s * s):
			var fx := rng.randf() * s
			var fz := rng.randf() * s
			var turn := rng.randf() * TAU
			var size := rng.randf_range(0.7, 1.35)
			var luck := rng.randf()
			var ix := mini(int(fx), m - 2)
			var iz := mini(int(fz), m - 2)
			var h00 := hs[iz * m + ix]
			var h10 := hs[iz * m + ix + 1]
			var h01 := hs[(iz + 1) * m + ix]
			var h11 := hs[(iz + 1) * m + ix + 1]
			if cliff and near[iz * m + ix] > 0:                   # D4: beside the cliffs, where the ground gives way
				if near[iz * m + ix] >= 4 * DrawnGround.UNDER:    # under the rock
					continue
				var a := h10 - h00 if fx - ix >= fz - iz else h11 - h01
				var b := h11 - h10 if fx - ix >= fz - iz else h01 - h00
				if a * a + b * b > steepest:                      # its own triangle may be too steep
					continue
			var gx := (h10 - h00 + h11 - h01) * 0.5
			var gz := (h01 - h00 + h11 - h10) * 0.5
			var own := Terraces.spot(Vector2(x0 + fx, z0 + fz)) if walls else Vector3.ZERO      # K7
			if own.x > 0.0:                                       # on or in a wall of the player's: grass on a bare flat, none in the wall's face or between crops
				if own.y > most_own or own.z > 0.5:
					continue
				gx *= 1.0 - own.x
				gz *= 1.0 - own.x
			elif gx * gx + gz * gz > steepest:
				continue
			var u := fx - ix
			var v := fz - iz
			var p := Vector2(x0 + fx, z0 + fz)
			var y := h00 + u * (h10 - h00) + v * (h11 - h10) if u >= v else h00 + v * (h01 - h00) + u * (h11 - h01)
			if terraced:
				var t00 := tw[iz * m + ix]
				var t10 := tw[iz * m + ix + 1]
				var t01 := tw[(iz + 1) * m + ix]
				var t11 := tw[(iz + 1) * m + ix + 1]
				if t00 + t10 + t01 + t11 > 0.0:
					if lerpf(lerpf(t00, t10, u), lerpf(t01, t11, u), v) > 0.5:
						continue
					y = DrawnGround.at(p).x
			if own.x > 0.0:
				y = DrawnGround.at(p).x
			if y < low:
				continue
			# bare earth in patches, the same patches the ground shader paints brown
			var bare := cover._noise_at(p.x * 0.055 + 0.11, p.y * 0.055 + 0.83)
			if bare > 0.70 - patches * luck:
				continue
			if near_built:
				var wear := cover.use.bare_at(p) if used else cover.wear_at(p)      # LOOK2: as the ground is painted
				if tufted:
					cell = mini(int(fz / s * 10.0), 9) * 10 + mini(int(fx / s * 10.0), 9)
					barest[cell] = maxf(barest[cell], wear)
				if wear > worn * luck or field.plots.lane_at(p) != 0:
					continue
			if field.cut_at(p):
				continue
			if cliff and _by_edge(near, m, ix, iz, u, v, wide) and not DrawnGround.holds(p, DrawnGround.at(p), most, wide):
				continue
			var up := Vector3(-gx, 1.0, -gz).normalized()
			var bs := Basis(Vector3.UP, turn).scaled(Vector3.ONE * size)
			bs = Basis(Quaternion(Vector3.UP, up)) * bs
			if tufted and y >= float(T.lowest) and not (cliff and near[iz * m + ix] > 0) and rng_t.randf() < float(T.share):
				may.append([xf.size(), cell, p, lerpf(float(T.size[0]), float(T.size[1]), rng_t.randf() * rng_t.randf())])
			xf.append(Transform3D(bs, Vector3(p.x, y, p.y) - mid))
		if not may.is_empty():                                # LOOK23C: the clumps beside worn earth, in groups, are low tufts: the same grass, bigger; they come first, so they show from far off too
			var first := 0
			for c: Array in may:
				var i: int = c[0]
				var g: int = c[1]
				var most_bare := maxf(barest[g], maxf(maxf(barest[g - 1] if g % 10 > 0 else 0.0, barest[g + 1] if g % 10 < 9 else 0.0), maxf(barest[g - 10] if g > 9 else 0.0, barest[g + 10] if g < 90 else 0.0)))
				if most_bare < float(T.earth) or not cover.use.tuft_at(c[2], c[3]):
					continue
				var x := xf[i]
				x.basis = x.basis.orthonormalized().scaled_local(Vector3.ONE * float(c[3]))
				xf[i] = xf[first]
				xf[first] = x
				first += 1
				(out.get_or_add("tufts", []) as Array).append(x.origin + mid)      # (for the check)
		if not xf.is_empty():
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = _meshes[absi(k.x * 7 + k.y * 3) % _meshes.size()]
			mm.instance_count = xf.size()
			for i in xf.size():
				mm.set_instance_transform(i, xf[i])
			var mi := MultiMeshInstance3D.new()
			mi.multimesh = mm
			mi.material_override = mat
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.position = mid
			mm.visible_instance_count = int(xf.size() * _share() * lerpf(1.0, 0.22, smoothstep(float(G.full_m) * _far(), float(G.range_m) * _far(), float(e[0]))))
			add_child(mi)
			out.node = mi
			out.n = xf.size()
		if near_built:
			_path_stones(k, mid, hs, m, out, near, tw)
	if was != null and was.node != null:
		was.node.queue_free()
	_squares[k] = out


## D4: does a clump here lie where the ground gives way, or reach out over a square where it does?
static func _by_edge(near: PackedByteArray, m: int, ix: int, iz: int, u: float, v: float, r: float) -> bool:
	var k := iz * m + ix
	return near[k] > 0 or (u < r and (ix == 0 or near[k - 1] > 0)) or (u > 1.0 - r and (ix == m - 2 or near[k + 1] > 0)) \
		or (v < r and (iz == 0 or near[k - m] > 0)) or (v > 1.0 - r and (iz == m - 2 or near[k + m] > 0))


## Small stones and grit along the trodden edges of lanes and stairs, thickest where the grass begins.
func _path_stones(k: Vector2i, mid: Vector3, hs: PackedFloat32Array, m: int, out: Dictionary, near: PackedByteArray, tw: PackedFloat32Array) -> void:
	var S: Dictionary = cfg.stones
	var s := float(cfg.grass.square_m)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([k, "grit"])
	var xf: Array[Transform3D] = []
	var cols: Array[Color] = []
	for i in int(float(S.path_per_m2) * s * s):
		var fx := rng.randf() * s
		var fz := rng.randf() * s
		var size := lerpf(float(S.path_size[0]), float(S.path_size[1]), pow(rng.randf(), 3.0))
		var turn := rng.randf() * TAU
		var tone := rng.randf_range(0.75, 1.1)
		var luck := rng.randf()
		var p := Vector2(k.x * s + fx, k.y * s + fz)
		var wear := cover.wear_at(p)
		if wear < float(S.path_from) or wear > float(S.path_to) or luck > 1.0 - absf(wear - 0.45) * 1.4:
			continue
		if cover.field.plots.lane_at(p) != 0 or cover.field.cut_at(p):
			continue
		var ix := mini(int(fx), m - 2)
		var iz := mini(int(fz), m - 2)
		var u := fx - ix
		var v := fz - iz
		var h00 := hs[iz * m + ix]
		var h11 := hs[(iz + 1) * m + ix + 1]
		var y := h00 + u * (hs[iz * m + ix + 1] - h00) + v * (h11 - hs[iz * m + ix + 1]) if u >= v else h00 + v * (hs[(iz + 1) * m + ix] - h00) + u * (h11 - hs[(iz + 1) * m + ix])
		if not tw.is_empty() and tw[iz * m + ix] + tw[iz * m + ix + 1] + tw[(iz + 1) * m + ix] + tw[(iz + 1) * m + ix + 1] > 0.0:
			y = DrawnGround.at(p).x
		if not near.is_empty() and _by_edge(near, m, ix, iz, u, v, size) and not DrawnGround.holds(p, DrawnGround.at(p), float(cfg.grass.max_steep), size):     # D4: none on a bank too steep for grass
			continue
		if y < float(cfg.grass.min_height):
			continue
		xf.append(Transform3D(Basis(Vector3.UP, turn).scaled(Vector3(size, size * 0.6, size * 0.8)), Vector3(p.x, y + size * 0.08, p.y) - mid))
		cols.append(Color(S.path_colour[0], S.path_colour[1], S.path_colour[2]) * tone)
	if xf.is_empty():
		return
	if _pebble == null:
		var sm := SphereMesh.new()
		sm.radius = 0.5
		sm.height = 1.0
		sm.radial_segments = 6
		sm.rings = 2
		_pebble = sm
		_pebble_mat = StandardMaterial3D.new()
		_pebble_mat.vertex_color_use_as_albedo = true
		_pebble_mat.roughness = 1.0
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = _pebble
	mm.instance_count = xf.size()
	for i in xf.size():
		mm.set_instance_transform(i, xf[i])
		mm.set_instance_color(i, cols[i])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = _pebble_mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = float(S.path_range_m)
	if out.node == null:                                      # no grass here: the stones stand on their own
		out.node = MultiMeshInstance3D.new()
		out.node.multimesh = MultiMesh.new()
		out.node.position = mid
		add_child(out.node)
	out.node.add_child(mi)


var _pebble: Mesh
var _pebble_mat: StandardMaterial3D
