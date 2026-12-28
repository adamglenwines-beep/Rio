class_name BoatRamp
extends RefCounted
## Y6 (26 Dec 2026): a boat ramp and the mooring bollards after Adam's pictures (docs/mockups/boat-ramp): uneven setts with dark joints, a row of big worn stones along each side,
## two timbers in iron straps for the boat to slide on, the lower part wet and green; a stone mushroom with a square foot for a bollard; a trestle winch with two cranks.
## Drawing only: no rule reads it. Every stone is a real shape, all of a ramp in one mesh with one material (shaders/boat_ramp.gdshader), with Godot's own lighter versions of
## it for further off. Every random choice comes from the ramp's place on the map, so it looks the same after a load. Numbers: data/boat_ramp.json. Switch: StoneRun "boat_ramp".

static var cfg := {}
static var _mats := {}                 # how high it is wet and how grainy -> its material
static var _rope: StandardMaterial3D
static var _posts := {}                # a bollard's meshes: kind -> Mesh
static var _laid := {}                # a ramp's stones, kept: where it stands -> [Mesh, triangles] (laying them takes about 50 ms here; the paving behind it is laid again whenever a neighbour changes)
static var last_tris := 0              # of the ramp laid last (for checks)


static func ready() -> void:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/boat_ramp.json"))


## For test scripts that want a ramp to stand as soon as it is placed (N11: the masons take a day).
static func done_at_once() -> void:
	ready()
	cfg.build["days"] = 0.0


## Half the width of the setts between the kerbs.
static func half() -> float:
	ready()
	return float(cfg.setts.half)


static func on() -> bool:
	return StoneRun.on("boat_ramp")


static func _col(a: Array) -> Color:
	return Color(a[0], a[1], a[2])


## calm: how open the sea is there (calm, half, open), or "" for what always stands dry.
static func material(calm := "", grain := 0.0) -> ShaderMaterial:
	ready()
	var key := "%s|%.2f" % [calm, grain]
	if not _mats.has(key):
		var L: Dictionary = cfg.look
		var W: Dictionary = cfg.wet
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/boat_ramp.gdshader")
		m.set_shader_parameter("col_tex", load(L.stone))
		m.set_shader_parameter("nrm_tex", load(L.stone_n))
		m.set_shader_parameter("wood_tex", load(L.wood))
		m.set_shader_parameter("noise_tex", load("res://textures/noise.png"))
		m.set_shader_parameter("tex_scale", 1.0 / float(L.stone_m))
		m.set_shader_parameter("tex_mean", _col(L.stone_mean).linear_to_srgb())
		m.set_shader_parameter("grain", grain)
		m.set_shader_parameter("wet_high", float(W.high[calm]) if W.high.has(calm) else -100.0)
		for k in ["ragged", "specks"]:
			m.set_shader_parameter(k, float(W[k]))
		m.set_shader_parameter("wet_dark", float(W.dark))
		m.set_shader_parameter("weed_share", float(W.weed))
		m.set_shader_parameter("olive", _col(W.olive))
		m.set_shader_parameter("weed_col", _col(W.weed_col))
		m.set_shader_parameter("dirt_col", _col(L.dirt))
		m.set_shader_parameter("iron_col", _col(L.iron))
		m.set_shader_parameter("rust_col", _col(L.rust))
		m.set_shader_parameter("wood_tint", _col(L.wood_tint))
		_mats[key] = m
	return _mats[key]


static func rope_material() -> StandardMaterial3D:
	if _rope == null:
		_rope = StandardMaterial3D.new()
		_rope.albedo_texture = load("res://kit/props/harbour/bollard_stone_Rope_c.jpg")
		_rope.normal_enabled = true
		_rope.normal_texture = load("res://kit/props/harbour/bollard_stone_Rope_n.jpg")
		_rope.vertex_color_use_as_albedo = true
		_rope.roughness = 1.0
	return _rope


# ------------------------------------------------------------------ the pieces everything is made of

## Triangles as they gather: every piece brings its own corners, colours and shift of the picture.
class Bits:
	var V := PackedVector3Array()
	var N := PackedVector3Array()
	var C := PackedColorArray()
	var U := PackedVector2Array()
	var K := PackedFloat32Array()
	var I := PackedInt32Array()
	var num := NAN                      # N11: when the piece being made is laid (RampLaying), or none
	var T := PackedVector2Array()       # ... for every corner

	func put(p: Vector3, n: Vector3, c: Color, own: Vector3, kind: float, uv := Vector2.ZERO) -> void:
		V.append(p)
		N.append(n)
		C.append(c)
		U.append(uv)
		K.append_array([own.x, own.y, own.z, kind])
		if not is_nan(num):
			T.append(Vector2(num, 0.0))

	## One triangle, the right way round for the way its corners look.
	func tri(a: int, b: int, c: int) -> void:
		if (V[b] - V[a]).cross(V[c] - V[a]).dot(N[a] + N[b] + N[c]) > 0.0:
			I.append_array([a, c, b])
		else:
			I.append_array([a, b, c])

	func quad(a: int, b: int, c: int, d: int) -> void:
		tri(a, b, c)
		tri(a, c, d)

	## A block with round edges, a little knocked about: b = its three half sizes as directions (y is up: with open_ its underside is left out). edge = how round, in metres;
	## knock = how far its corners stray; chip = the share of its upper corners that are broken off, and by how much.
	func block(mid: Vector3, b: Basis, edge: float, knock: float, rng: RandomNumberGenerator, col: Color, kind: float, chip := Vector2.ZERO, open_ := true, grain := 0) -> void:
		var own := Vector3(rng.randf(), rng.randf(), rng.randf())
		var h := Vector3(b.x.length(), b.y.length(), b.z.length())
		var at := {}
		var broken := {}
		for q in [Vector3(1, 1, 1), Vector3(1, 1, -1), Vector3(-1, 1, 1), Vector3(-1, 1, -1)]:
			if rng.randf() < chip.x:
				broken[q] = Vector3(rng.randf_range(0.4, 1.3), rng.randf_range(0.5, 1.2), rng.randf_range(0.4, 1.3)) * chip.y
		var stretch := Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1)) * knock * 0.8
		var first := V.size()
		var got := {}
		var faces := []
		for axis in 3:
			for sg in [-1, 1]:
				if open_ and axis == 1 and sg == -1:
					continue
				var ids := []
				for u in 4:
					for v in 4:
						var g := Vector3i.ZERO
						g[axis] = 0 if sg < 0 else 3
						g[(axis + 1) % 3] = u
						g[(axis + 2) % 3] = v
						if not got.has(g):
							var p := Vector3.ZERO
							var sgn := Vector3.ZERO
							var ends := 0
							for k in 3:
								sgn[k] = -1.0 if g[k] < 2 else 1.0
								var full: bool = g[k] == 0 or g[k] == 3
								ends += int(full)
								p[k] = sgn[k] * (h[k] if full else maxf(h[k] - edge, h[k] * 0.35))
							for k in 3:                         # corners and edges drawn in: a round, not a box
								if ends > 1 and (g[k] == 0 or g[k] == 3):
									p[k] -= sgn[k] * edge * (0.29 if ends == 2 else 0.42)
							p += Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1)) * knock
							p += Vector3(stretch.x * p.y / h.y, stretch.y * p.z / h.z, stretch.z * p.x / h.x)
							if sgn.y > 0.0 and broken.has(sgn):
								var w := clampf(1.0 - (Vector3(h.x, h.y, h.z) * sgn - p).length() / 0.17, 0.0, 1.0)
								p -= sgn * (broken[sgn] as Vector3) * w
							at[g] = p
							got[g] = V.size()
							var uv := Vector2.ZERO
							if kind > 0.5:                       # wood: along the grain
								var a := grain
								uv = Vector2(p[a] / 0.8 + own.x * 5.0, (p[(a + 1) % 3] + p[(a + 2) % 3]) / 0.27 + own.y * 5.0)
							put(mid + b.x / h.x * p.x + b.y / h.y * p.y + b.z / h.z * p.z, Vector3.ZERO, col, own, kind, uv)
						ids.append(got[g])
				faces.append([ids, axis, sg])
		var dir := [b.x / h.x, b.y / h.y, b.z / h.z]
		for f in faces:                                       # how each corner looks: with the big faces weighing most, so that flats stay flat
			var want: Vector3 = dir[f[1]] * float(f[2])
			for u in 3:
				for v in 3:
					var q := [f[0][u * 4 + v], f[0][(u + 1) * 4 + v], f[0][(u + 1) * 4 + v + 1], f[0][u * 4 + v + 1]]
					var n := (V[q[2]] - V[q[0]]).cross(V[q[3]] - V[q[1]])
					if n.dot(want) < 0.0:
						n = -n
					for k in q:
						N[k] += n
					var o := [q[0], q[1], q[2], q[0], q[2], q[3]]
					for t in [0, 3]:
						if (V[o[t + 1]] - V[o[t]]).cross(V[o[t + 2]] - V[o[t]]).dot(n) > 0.0:
							I.append_array([o[t], o[t + 2], o[t + 1]])
						else:
							I.append_array([o[t], o[t + 1], o[t + 2]])
		for k in range(first, V.size()):
			N[k] = N[k].normalized()

	## A plain box with sharp edges (iron). b = its half sizes as directions.
	func box(mid: Vector3, b: Basis, col: Color, own: Vector3, kind: float) -> void:
		for axis in 3:
			for sg: float in [-1.0, 1.0]:
				var n := b[axis].normalized() * sg
				var u: Vector3 = b[(axis + 1) % 3]
				var v: Vector3 = b[(axis + 2) % 3]
				var s := V.size()
				for q in [[-1, -1], [1, -1], [1, 1], [-1, 1]]:
					put(mid + b[axis] * sg + u * q[0] + v * q[1], n, col, own, kind)
				quad(s, s + 1, s + 2, s + 3)

	## A round bar or a drum from a to b, with flat ends.
	func rod(a: Vector3, b_: Vector3, r: float, sides: int, col: Color, own: Vector3, kind: float, ends := true) -> void:
		var d := (b_ - a).normalized()
		var x := d.cross(Vector3.UP if absf(d.y) < 0.9 else Vector3.RIGHT).normalized()
		var y := d.cross(x)
		var s := V.size()
		for i in sides + 1:
			var t := TAU * i / sides
			var o := x * cos(t) + y * sin(t)
			put(a + o * r, o, col, own, kind, Vector2(0.0, i / float(sides)))
			put(b_ + o * r, o, col, own, kind, Vector2(a.distance_to(b_) / 0.8, i / float(sides)))
		for i in sides:
			quad(s + i * 2, s + i * 2 + 2, s + i * 2 + 3, s + i * 2 + 1)
		if ends:
			for e in [[a, -d], [b_, d]]:
				var m := V.size()
				put(e[0], e[1], col, own, kind)
				for i in sides + 1:
					var t := TAU * i / sides
					put((e[0] as Vector3) + (x * cos(t) + y * sin(t)) * r, e[1], col * 0.9, own, kind, Vector2(cos(t), sin(t)) * r * 3.0)
				for i in sides:
					tri(m, m + 1 + i, m + 2 + i)

	## A bar along a line of points (rope, a ring): round, with `sides` corners. thick in metres; along = metres of picture along it.
	func tube(line: PackedVector3Array, thick: float, sides: int, col: Color, own: Vector3, kind: float, along := 0.045, closed := false) -> void:
		var n := line.size()
		var s := V.size()
		var side := Vector3.ZERO
		var gone := 0.0
		for i in n:
			var p := line[i]
			var d := ((line[(i + 1) % n] if closed or i < n - 1 else p) - (line[(i + n - 1) % n] if closed or i > 0 else p)).normalized()
			if side == Vector3.ZERO:
				side = d.cross(Vector3.UP if absf(d.y) < 0.9 else Vector3.RIGHT)
			side = (side - d * side.dot(d)).normalized()
			var up := d.cross(side)
			if i > 0:
				gone += p.distance_to(line[i - 1])
			for k in sides + 1:
				var t := TAU * k / sides
				var o := side * cos(t) + up * sin(t)
				put(p + o * thick, o, col * (0.8 + 0.2 * o.y), own, kind, Vector2(gone / along, k / float(sides)))
		for i in (n if closed else n - 1):
			for k in sides:
				var a := s + i * (sides + 1) + k
				var b := s + ((i + 1) % n) * (sides + 1) + k
				quad(a, b, b + 1, a + 1)

	func arrays() -> Array:
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = V
		a[Mesh.ARRAY_NORMAL] = N
		a[Mesh.ARRAY_COLOR] = C
		a[Mesh.ARRAY_TEX_UV] = U
		a[Mesh.ARRAY_CUSTOM0] = K
		if not T.is_empty():
			a[Mesh.ARRAY_TEX_UV2] = T
		a[Mesh.ARRAY_INDEX] = I
		return a


## A mesh of one or more [Bits, material], with Godot's own lighter versions for further off.
static func _mesh(parts: Array) -> ArrayMesh:
	var im := ImporterMesh.new()
	for p in parts:
		var b: Bits = p[0]
		var arr := b.arrays()
		if p[1] is StandardMaterial3D:                           # (a picture with bumps wants to know which way it runs)
			arr[Mesh.ARRAY_CUSTOM0] = null
			var st := SurfaceTool.new()
			st.create_from_arrays(arr)
			st.generate_tangents()
			arr = st.commit_to_arrays()
		im.add_surface(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, p[1], "", Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT if arr[Mesh.ARRAY_CUSTOM0] != null else 0)
	im.generate_lods(60.0, 25.0, [])
	return im.get_mesh()


# ------------------------------------------------------------------ the ramp

## How far the way of the keels is worn down at x metres from the middle.
static func groove(x: float) -> float:
	var K: Dictionary = cfg.keel
	return float(K.deep) * exp(-pow(x / float(K.wide), 2.0))


## How high somebody stands who walks at (x to the side, z down from the top), over the plain slope: on the kerb, or on the landing beside the top.
static func step_up(x: float, z: float, slope: float) -> float:
	ready()
	var up := 0.0
	for k in 5:                                                # (over the length of a foot, so that he steps up and does not jump)
		var a := absf(x) + (k - 2) * 0.07
		if a > float(cfg.kerb.out) and a < 2.5 and z < 0.6:
			up += maxf(z, 0.0) * slope + 0.03
		elif a > float(cfg.kerb["in"]) and a < float(cfg.kerb.out) + 0.12:
			up += (float(cfg.kerb.up[0]) + float(cfg.kerb.up[1])) * 0.5
	return up / 5.0


## Lay the ramp under `parent`, in the map's own metres. top: the middle of its upper edge; dir: out to sea; deck: how high the paving behind it lies; slope: metres down per metre
## out; tint: the stone of the walls beside it; calm: how open the sea is there. works (N11): it is still being built: the very same stones, each with its turn.
static func lay(parent: Node3D, top: Vector2, dir: Vector2, deck: float, slope: float, length: float, tint: Color, calm: String, works: RampLaying = null) -> MeshInstance3D:
	ready()
	var key := hash([top.snapped(Vector2(0.01, 0.01)), deck, slope, length, tint, calm] + ([works.get_instance_id()] if works != null else []))
	if not _laid.has(key):
		var b := Bits.new()
		var rng := RandomNumberGenerator.new()
		rng.seed = hash([top.snapped(Vector2(0.01, 0.01)), "boat ramp"])
		_setts(b, rng, deck, slope, length, tint * _tone(cfg.setts.tint), works)
		_kerbs(b, rng, deck, slope, length, tint * _tone(cfg.kerb.tint), works)
		_runners(b, rng, deck, slope, works)
		if works != null:
			b.num = works.part("rings", 0.5)
		_rings(b, rng, deck)
		if _laid.size() >= int(cfg.far.kept):
			_laid.clear()
		_laid[key] = [_mesh([[b, material(calm) if works == null else works.material(material(calm))]]), b.I.size() / 3]
	last_tris = _laid[key][1]
	var mi := MeshInstance3D.new()
	mi.name = "BoatRamp"
	mi.mesh = _laid[key][0]
	if works != null:                                           # (wanted this once only)
		_laid.erase(key)
	mi.transform = Transform3D(Basis(Vector3.UP, atan2(dir.x, dir.y)), Vector3(top.x, 0.0, top.y))
	mi.visibility_range_end = float(cfg.far.seen)
	parent.add_child(mi)
	return mi


static func _tone(a: Array) -> Color:
	return Color(a[0], a[1], a[2], 1.0)


static func _setts(b: Bits, rng: RandomNumberGenerator, deck: float, slope: float, length: float, tint: Color, works: RampLaying = null) -> void:
	var S: Dictionary = cfg.setts
	var R: Dictionary = cfg.runner
	var half := float(S.half)
	var up := Vector3(0, 1, slope).normalized()
	var y_at := func(x: float, z: float) -> float:              # the crowns of the stones: where the men's feet are (field_harbour.gd _ramp_high)
		return deck + 0.02 - lerpf(0.0, 0.05, smoothstep(-0.02, 0.3, z)) - maxf(z, 0.0) * slope - groove(x) * smoothstep(0.3, 0.8, z)
	var rows := PackedFloat32Array([-float(S.sill), 0.0])
	while rows[rows.size() - 1] < length - 0.02:
		var r := rng.randf_range(float(S.row[0]), float(S.row[1])) * (1.0 if rows[rows.size() - 1] < 4.4 else 1.5)      # (bigger under water, where few see them)
		if length - rows[rows.size() - 1] < r * 1.5:
			r = length - rows[rows.size() - 1]
		rows.append(rows[rows.size() - 1] + r)
	var waves := []
	for k in rows.size():
		waves.append([rng.randf() * TAU, rng.randf_range(1.4, 2.6), rng.randf() * TAU, rng.randf_range(4.0, 7.0), 0.15 if k < 2 else 1.0])
	var line := func(k: int, x: float) -> float:
		var w: Array = waves[k]
		return rows[k] + (sin(x * float(w[1]) + float(w[0])) * 0.7 + sin(x * float(w[3]) + float(w[2])) * 0.4) * float(S.wavy) * float(w[4])
	var jo := float(S.joint) * 0.5
	for k in rows.size() - 1:
		var x := -half
		var sill := k == 0
		while x < half - 0.01:
			var l := rng.randf_range(float(S.long[0]), float(S.long[1])) * (1.8 if sill else (1.45 if rng.randf() < float(S.big) else 1.0))
			if x + l > half - float(S.long[0]) * 0.7:
				l = half - x
			var parts := 2 if not sill and l < 0.3 and rng.randf() < float(S.split) else 1
			var skew := rng.randf_range(-0.02, 0.02)
			for p in parts:
				var s0 := float(p) / parts
				var s1 := float(p + 1) / parts
				var q := []
				for e in [[x + skew, s0], [x + l - skew * 0.5, s0], [x + l + skew * 0.5, s1], [x - skew, s1]]:
					var cx := clampf(e[0], -half, half)
					q.append(Vector2(cx, lerpf(line.call(k, cx), line.call(k + 1, cx), e[1])))
				if works != null:
					works.sett(b, k, rows.size() - 1, (x + l * (s0 + s1) * 0.5 + half) / (half * 2.0))
				_sett(b, rng, q, jo, y_at, up, _stone(rng, tint, S), half, R)
			x += l
	# what lies between them
	var s := b.V.size()
	var cols := [-half - 0.1, -0.35, -0.12, 0.0, 0.12, 0.35, half + 0.1]
	var cuts := [-float(S.sill), 0.0, 0.1, 0.2, 0.32, 0.5, 0.8]          # (close together where the slope begins, or it would come up through the stones)
	for i in 10:
		cuts.append(lerpf(0.8, length, (i + 1) / 10.0))
	var n := cuts.size() - 1
	if works != null:                                           # N11: a strip at a time, just ahead of the stones that are set in it (so each has corners of its own)
		for i in n:
			b.num = works.part("setts", 1.0 - float(cuts[i + 1]) / length, -0.02)
			var a := b.V.size()
			for z: float in [cuts[i], cuts[i + 1]]:
				for c: float in cols:
					b.put(Vector3(c, y_at.call(c, z) - float(S.deep) * 0.75, z), up, Color(tint.r, tint.g, tint.b, 0.0) * Color(0.55, 0.55, 0.55, 1.0), Vector3(0.5, 0.5, 0.5), 0.0)
			for c in cols.size() - 1:
				b.quad(a + c, a + c + 1, a + c + 1 + cols.size(), a + c + cols.size())
		b.num = works.part("setts", 0.0)
	for z: float in (cuts if works == null else []):
		for c: float in cols:
			b.put(Vector3(c, y_at.call(c, z) - float(S.deep) * 0.75, z), up, Color(tint.r, tint.g, tint.b, 0.0) * Color(0.55, 0.55, 0.55, 1.0), Vector3(0.5, 0.5, 0.5), 0.0)
	for i in (n if works == null else 0):
		for c in cols.size() - 1:
			var a := s + i * cols.size() + c
			b.quad(a, a + 1, a + 1 + cols.size(), a + cols.size())
	# and the foot of the slope, down into the sea bed
	var f := b.V.size()
	for e in [[-half - 0.1, 0.0], [half + 0.1, 0.0], [half + 0.1, -0.5], [-half - 0.1, -0.5]]:
		b.put(Vector3(e[0], float(y_at.call(0.6, length)) - 0.03 + float(e[1]), length), Vector3(0, 0, 1), Color(tint.r * 0.5, tint.g * 0.5, tint.b * 0.5, 0.2), Vector3(0.5, 0.5, 0.5), 0.0)
	b.quad(f, f + 1, f + 2, f + 3)


## One stone's own colour.
static func _stone(rng: RandomNumberGenerator, tint: Color, S: Dictionary) -> Color:
	var v := 1.0 + rng.randf_range(-1.0, 1.0) * float(S.vary)
	var warm := rng.randf_range(-0.05, 0.07)
	var c := Color(tint.r * v * (1.0 + warm), tint.g * v, tint.b * v * (1.0 - warm))
	if rng.randf() < float(S.grey):
		var g := c.get_luminance()
		c = c.lerp(Color(g * 0.96, g * 0.97, g * 0.99), 0.7)
	return c


## One small stone: its corners rounded off, its top a little domed, its sides going down into the joint.
static func _sett(b: Bits, rng: RandomNumberGenerator, q: Array, jo: float, y_at: Callable, up: Vector3, col: Color, half: float, R: Dictionary) -> void:
	var S: Dictionary = cfg.setts
	var mid: Vector2 = (q[0] + q[1] + q[2] + q[3]) * 0.25
	var ring := PackedVector2Array()
	for i in 4:
		var c: Vector2 = q[i]
		var a := (q[(i + 3) % 4] as Vector2) - c
		var d := (q[(i + 1) % 4] as Vector2) - c
		c += (a.normalized() + d.normalized()) * jo
		for e: Vector2 in [a, d]:
			ring.append(c + e.normalized() * minf(e.length() * 0.3, rng.randf_range(0.014, 0.045)) + Vector2(rng.randf_range(-1, 1), rng.randf_range(-1, 1)) * 0.004)
	var own := Vector3(rng.randf(), rng.randf(), rng.randf())
	var low := rng.randf() * float(S.uneven)
	var lean := Vector2(rng.randf_range(-1, 1), rng.randf_range(-1, 1)) * 0.035
	var dome := float(S.dome) * rng.randf_range(0.6, 1.4)
	var shade := func(p: Vector2) -> float:                     # darker where a timber or the kerb stands over it
		return (1.0 - 0.45 * exp(-pow((absf(absf(p.x) - float(R.x)) - float(R.wide) * 0.5) / 0.05, 2.0) * float(p.y > float(R.from) - 0.05))) * (1.0 - 0.4 * smoothstep(half - 0.12, half, absf(p.x)))
	var clean := func(p: Vector2) -> float: return 1.0 - 0.75 * smoothstep(half - 0.16, half + 0.02, absf(p.x))
	var s := b.V.size()
	var n0 := (up + Vector3(lean.x, 0, lean.y)).normalized()
	var k0: float = shade.call(mid)
	b.put(Vector3(mid.x, y_at.call(mid.x, mid.y) - low, mid.y), n0, Color(col.r * k0, col.g * k0, col.b * k0, clean.call(mid)), own, 0.0)
	for r in 2:
		for i in 8:
			var p := ring[i]
			var o := (p - mid).normalized()
			if r == 0:
				p -= o * minf(0.017, (p - mid).length() * 0.3)
			var y: float = y_at.call(p.x, p.y) - low - (p - mid).dot(lean) - (dome * 0.7 if r == 0 else float(S.deep))
			var k: float = shade.call(p) * (0.96 if r == 0 else 0.6)
			var out := Vector3(o.x, 0, o.y)
			b.put(Vector3(p.x, y, p.y), (n0 + out * 0.34).normalized() if r == 0 else (n0 * 0.35 + out).normalized(), Color(col.r * k, col.g * k, col.b * k, float(clean.call(p)) * (0.92 if r == 0 else 0.15)), own, 0.0)
	for i in 8:
		var j := (i + 1) % 8
		b.tri(s, s + 1 + i, s + 1 + j)
		b.quad(s + 1 + i, s + 9 + i, s + 9 + j, s + 1 + j)


static func _kerbs(b: Bits, rng: RandomNumberGenerator, deck: float, slope: float, length: float, tint: Color, works: RampLaying = null) -> void:
	var K: Dictionary = cfg.kerb
	var line := func(z: float) -> float: return deck - 0.03 - maxf(z, 0.0) * slope
	for sd: float in [-1.0, 1.0]:
		var z := -0.16
		var end := length + 0.06
		while z < end - 0.01:
			var l := rng.randf_range(float(K.long[0]), float(K.long[1]))
			if z + l > end - float(K.long[0]) * 0.7:
				l = end - z
			if works != null:
				b.num = works.part("kerbs", 1.0 - (z + l * 0.5) / length)
			var up := rng.randf_range(float(K.up[0]), float(K.up[1]))
			up = lerpf(up, 0.06, smoothstep(3.9, 4.9, z))         # (under water they lie deeper, or one lone top looks out)
			var a := Vector3(0, line.call(z), z)
			var c := Vector3(0, line.call(z + l), z + l)
			var way := (c - a).normalized()
			var x0 := float(K["in"]) + rng.randf_range(-0.015, 0.02)
			var x1 := float(K.out) + rng.randf_range(-0.03, 0.02)
			var t := deg_to_rad(float(K.tilt))
			var o := Basis(Vector3.RIGHT, Vector3.UP, Vector3.BACK)
			o.z = way
			o.y = way.cross(Vector3.RIGHT)
			o = o.rotated(way, rng.randf_range(-t, t)).rotated(Vector3.UP, rng.randf_range(-t, t)).rotated(Vector3.RIGHT, rng.randf_range(-t, t) * 0.7)
			var high := up + float(K.down)
			var m := (a + c) * 0.5 + o.y * (up - high * 0.5) + Vector3(sd * (x0 + x1) * 0.5, 0, 0)
			b.block(m, Basis(o.x * (x1 - x0) * 0.5, o.y * high * 0.5, o.z * maxf(0.05, a.distance_to(c) * 0.5 - 0.006)), float(K.round) * rng.randf_range(0.7, 1.3), 0.011, rng, _stone(rng, tint, {"vary": 0.12, "grey": 0.12}), 0.0, Vector2(K.chip[0], K.chip[1]))
			z += l


static func _runners(b: Bits, rng: RandomNumberGenerator, deck: float, slope: float, works: RampLaying = null) -> void:
	var R: Dictionary = cfg.runner
	var way := Vector3(0, -slope, 1).normalized()
	var up := way.cross(Vector3.RIGHT)
	var half := Vector3(float(R.wide) * 0.5, (float(R.top) + float(R.deep)) * 0.5, 0.0)
	var n := int(R.pieces)
	for sd: float in [-1.0, 1.0]:
		var cuts := [float(R.from)]
		for k in range(1, n):
			cuts.append(lerpf(R.from, R.to, float(k) / n) + rng.randf_range(-0.22, 0.22))
		cuts.append(float(R.to))
		for k in n:
			var z0: float = cuts[k] + 0.004
			var z1: float = cuts[k + 1] - 0.004
			var m := Vector3(sd * float(R.x), deck - 0.03 - (z0 + z1) * 0.5 * slope, (z0 + z1) * 0.5) + up * (float(R.top) - half.y)
			var v := rng.randf_range(0.8, 1.1)
			if works != null:
				b.num = works.part("timbers", 1.0 - m.z / float(R.to))
			b.block(m, Basis(Vector3.RIGHT * half.x, up * half.y, way * (z1 - z0) * 0.5 * sqrt(1.0 + slope * slope)), 0.014, 0.004, rng, Color(v, v, v), 1.0, Vector2(0.5, 0.012), true, 2)
			for e in [z0 + 0.12, (z0 + z1) * 0.5, z1 - 0.12]:          # the bolts that hold it down
				if k > 0 and e < z0 + 0.2 or k < n - 1 and e > z1 - 0.2:
					continue
				if works != null:
					b.num = works.part("iron", 1.0 - float(e) / float(R.to))
				var p := Vector3(sd * float(R.x) + 0.01, deck - 0.03 - float(e) * slope, e) + up * float(R.top)
				b.rod(p - up * 0.01, p + up * 0.009, 0.017, 6, Color.WHITE, Vector3(rng.randf(), rng.randf(), rng.randf()), 2.0)
		for k in range(1, n):                                    # an iron strap over each joint, with a foot on the stones at each side
			var L := float(R.strap[0]) * 0.5
			if works != null:
				b.num = works.part("iron", 1.0 - float(cuts[k]) / float(R.to))
			var T := float(R.strap[1]) * 0.5
			var o := Vector3(sd * float(R.x), deck - 0.03 - float(cuts[k]) * slope, cuts[k])
			var own := Vector3(rng.randf(), rng.randf(), rng.randf())
			b.box(o + up * (float(R.top) + T), Basis(Vector3.RIGHT * (half.x + T * 2.0), up * T, way * L), Color.WHITE, own, 2.0)
			for e: float in [-1.0, 1.0]:
				b.box(o + Vector3.RIGHT * e * (half.x + T) + up * float(R.top) * 0.5, Basis(Vector3.RIGHT * T, up * float(R.top) * 0.5, way * L), Color(0.8, 0.8, 0.8), own, 2.0)
				b.box(o + Vector3.RIGHT * e * (half.x + 0.05) + up * T, Basis(Vector3.RIGHT * 0.045, up * T * 1.5, way * L), Color(0.9, 0.9, 0.9), own, 2.0)
				var bolt := o + Vector3.RIGHT * e * (half.x + 0.055) + up * T
				b.rod(bolt, bolt + up * 0.016, 0.014, 6, Color.WHITE, own, 2.0)


static func _rings(b: Bits, rng: RandomNumberGenerator, deck: float) -> void:
	var G: Dictionary = cfg.ring
	for sd: float in [-1.0, 1.0]:
		var p := Vector3(sd * float(G.at[0]), deck, G.at[1])
		var r := float(G.across) * 0.5
		var th := float(G.thick) * 0.5
		var turn := Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, deg_to_rad(9.0))
		var line := PackedVector3Array()
		for i in 14:
			var t := TAU * i / 14.0
			line.append(p + turn * Vector3(cos(t) * r, 0, sin(t) * r) + Vector3.UP * (th + r * sin(deg_to_rad(9.0)) + 0.002))
		var own := Vector3(rng.randf(), rng.randf(), rng.randf())
		b.tube(line, th, 6, Color.WHITE, own, 2.0, 0.1, true)
		var eye := p + turn * Vector3(0, 0, -r)                   # the staple it hangs in
		eye.y = deck
		var side := (turn * Vector3.RIGHT).normalized()
		b.tube(PackedVector3Array([eye - side * 0.03 - Vector3.UP * 0.02, eye - side * 0.03 + Vector3.UP * 0.045, eye + Vector3.UP * 0.062, eye + side * 0.03 + Vector3.UP * 0.045, eye + side * 0.03 - Vector3.UP * 0.02]), 0.011, 5, Color.WHITE, own, 2.0)


# ------------------------------------------------------------------ the bollards

## A mooring bollard for PropKit.add in the place of the old model: Plain, or Roped with a few turns of rope about its waist and the end lying on the paving along its +z.
## at: where it stands (which of the few it is).
static func bollard(variant: String, at: Vector3) -> Node3D:
	ready()
	var B: Dictionary = cfg.bollard
	var roped := variant == "Roped"
	var kind := posmod(hash(Vector2(at.x, at.z).snapped(Vector2(0.01, 0.01))), int(B.kinds))
	var key := "%d%s" % [kind, variant]
	if not _posts.has(key):
		_posts[key] = _bollard(kind, roped)
	var n := Node3D.new()
	var mi := MeshInstance3D.new()
	mi.name = "Bollard"
	mi.mesh = _posts[key]
	n.add_child(mi)
	return n


static func _bollard(kind: int, roped: bool) -> Mesh:
	var B: Dictionary = cfg.bollard
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([kind, "bollard"])
	var b := Bits.new()
	var tint := _tone(B.tint) * rng.randf_range(0.94, 1.06)
	tint.a = 1.0
	var fw := float(B.foot[0]) * 0.5
	var fh := float(B.foot[1])
	b.block(Vector3(0, fh * 0.5 - 0.02, 0), Basis(Vector3.RIGHT * fw, Vector3.UP * (fh * 0.5 + 0.02), Vector3.BACK * fw), 0.022, 0.007, rng, tint * Color(0.86, 0.87, 0.82, 0.9), 0.0, Vector2(0.6, 0.05))
	var n := int(B.sides)
	var own := Vector3(rng.randf(), rng.randf(), rng.randf())
	var shape: Array = B.shape
	var out := [rng.randf() * TAU, rng.randf() * TAU, rng.randf() * TAU]
	var s := b.V.size()
	for i in shape.size():
		var r := float(shape[i][0])
		var y := float(shape[i][1])
		var a := Vector2(shape[maxi(i - 1, 0)][0], shape[maxi(i - 1, 0)][1])
		var c := Vector2(shape[mini(i + 1, shape.size() - 1)][0], shape[mini(i + 1, shape.size() - 1)][1])
		var d := (c - a).normalized()
		for k in n + 1:
			var t := TAU * k / n
			var worn := 1.0 + 0.022 * sin(t * 2.0 + out[0] + y * 3.0) + 0.014 * sin(t * 3.0 + out[1] - y * 7.0) + 0.012 * sin(t * 5.0 + out[2] + y * 11.0)
			var o := Vector3(cos(t), 0, sin(t))
			var nn := (o * d.y - Vector3.UP * d.x).normalized() if i < shape.size() - 1 else Vector3.UP
			var sh := 0.62 if i == 0 else (0.8 if i == 1 else (0.72 if shape[i][1] > 0.44 and shape[i][1] < 0.49 else 1.0))      # dark where it stands on its foot and under its head
			var cl := 0.55 if i == 0 else 1.0
			b.put(Vector3(o.x * r * worn, y + 0.006 * sin(t + out[1]) * float(i > 7) * minf(1.0, r * 5.0), o.z * r * worn), nn, Color(tint.r * sh, tint.g * sh, tint.b * sh, cl), own, 0.0)
	for i in shape.size() - 1:
		for k in n:
			var p := s + i * (n + 1) + k
			b.quad(p, p + 1, p + n + 2, p + n + 1)
	var parts := [[b, material("", 0.3)]]
	if roped:
		var ro := Bits.new()
		var th := float(B.rope)
		var line := PackedVector3Array()
		var turns := int(B.turns)
		var y0 := 0.225
		for i in turns * 16 + 5:
			var t := TAU * i / 16.0
			var y := y0 + th * 1.92 * t / TAU
			line.append(Vector3(sin(t), 0, cos(t)) * (_waist(y) + th * 0.9) + Vector3.UP * y)
		var from := line[line.size() - 1]                          # it leaves the stone along +z and lies down on the paving, its first turn over the foot
		line.remove_at(line.size() - 1)
		line.reverse()
		var tail := PackedVector3Array()
		var L := float(B.tail)
		var bend := rng.randf_range(-1.0, 1.0)
		var way := PackedVector3Array()
		var first := line[line.size() - 1]                         # (the lowest turn: at +z)
		for i in 26:
			var u := (i + 1) / 26.0
			var z := first.z + 0.05 + L * u
			var x := first.x - 0.09 * sin(minf(u * 9.0, PI * 0.5)) + 0.12 * sin(u * 6.5 + bend) * smoothstep(0.05, 0.5, u)
			var y := lerpf(first.y, fh + th, smoothstep(0.0, 0.09, u)) if z < fw + 0.03 else lerpf(fh + th, th * 0.9, smoothstep(fw + 0.03, fw + 0.16, z))
			way.append(Vector3(x, y, z))
		line.append_array(way)
		var end := way[way.size() - 1]                              # a knot at its end
		ro.tube(line, th, 6, Color(1.15, 1.05, 0.9), Vector3.ZERO, 0.0)
		var knot := PackedVector3Array()
		for i in 9:
			var t := TAU * i / 7.0
			knot.append(end + Vector3(cos(t) * th * 1.1, th * 0.5 + th * 0.8 * sin(t), (i - 4) * th * 0.42))
		ro.tube(knot, th * 0.9, 6, Color(1.05, 0.95, 0.8), Vector3.ZERO, 0.0)
		parts.append([ro, rope_material()])
	return _mesh(parts)


## The bollard's half width y metres up.
static func _waist(y: float) -> float:
	var S: Array = cfg.bollard.shape
	for i in S.size() - 1:
		if y <= float(S[i + 1][1]):
			return lerpf(S[i][0], S[i + 1][0], clampf((y - float(S[i][1])) / maxf(0.001, float(S[i + 1][1]) - float(S[i][1])), 0.0, 1.0))
	return 0.0


## What stands on the landing: a bollard at each side and a coil of rope, in the ramp's own directions under `root` (z out to sea from its top).
static func landing(root: Node3D, deck: float, top: Vector2) -> void:
	ready()
	var B: Dictionary = cfg.bollards
	for sd: float in [-1.0, 1.0]:
		var p := PropKit.add(root, "bollard_stone", Vector3(sd * float(B.at[0]), deck - 0.01, B.at[1]), 0.0, "Plain")
		p.rotation.y = deg_to_rad(float(hash([top.snapped(Vector2(0.01, 0.01)), sd]) % 9) - 4.0)
	PropKit.add(root, "rope_coil", Vector3(B.coil[0], deck + 0.005, B.coil[1]), float(hash([top.snapped(Vector2(0.01, 0.01)), "coil"]) % 360))


# ------------------------------------------------------------------ the hand winch (RampWinch puts it there and turns it)

## The trestle it stands on. axle: how high the drum's middle is.
static func trestle(axle: float) -> Mesh:
	ready()
	var W: Dictionary = cfg.winch
	var b := Bits.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var wood := _tone(W.tint)
	var x := float(W.legs)
	var beam := func(a: Vector3, c: Vector3, wide: float, deep: float) -> void:
		var y := (c - a).normalized()
		var z := Vector3.RIGHT.cross(y).normalized() if absf(y.x) < 0.9 else Vector3.BACK
		var xx := y.cross(z)
		b.block((a + c) * 0.5, Basis(xx * wide * 0.5, y * a.distance_to(c) * 0.5, z * deep * 0.5), 0.012, 0.003, rng, wood * rng.randf_range(0.85, 1.1), 1.0, Vector2.ZERO, false, 1)
	for sd: float in [-1.0, 1.0]:
		beam.call(Vector3(sd * x, 0.055, -0.50), Vector3(sd * x, 0.055, 0.40), 0.11, 0.10)      # the frame on the stones
		beam.call(Vector3(sd * x, 0.09, -0.40), Vector3(sd * x, axle + 0.05, -0.035), 0.085, 0.09)
		beam.call(Vector3(sd * x, 0.09, 0.30), Vector3(sd * x, axle + 0.05, 0.035), 0.085, 0.09)
		beam.call(Vector3(sd * x, axle * 0.45, -0.23), Vector3(sd * x, axle * 0.45, 0.17), 0.05, 0.06)
		b.box(Vector3(sd * x, axle + 0.07, 0.0), Basis(Vector3.RIGHT * 0.055, Vector3.UP * 0.035, Vector3.BACK * 0.085), Color.WHITE, Vector3(0.3, 0.6, sd), 2.0)      # the iron its axle lies in
		for z: float in [-0.44, 0.34]:                            # and the irons that hold it down
			b.box(Vector3(sd * (x + 0.02), 0.112, z), Basis(Vector3.RIGHT * 0.085, Vector3.UP * 0.007, Vector3.BACK * 0.03), Color.WHITE, Vector3(0.1, 0.2, z), 2.0)
	beam.call(Vector3(-x, 0.055, -0.42), Vector3(x, 0.055, -0.42), 0.09, 0.09)
	beam.call(Vector3(-x, 0.055, 0.32), Vector3(x, 0.055, 0.32), 0.09, 0.09)
	beam.call(Vector3(-x, 0.36, -0.27), Vector3(x, 0.36, -0.27), 0.07, 0.07)
	return _mesh([[b, material()]])


## What turns: the axle, the drum with its rope and iron cheeks, and the two cranks. x = along the axle; arm, aside: the crank he turns (data/beach_haul.json).
static func turning(arm: float, aside: float) -> Mesh:
	ready()
	var W: Dictionary = cfg.winch
	var b := Bits.new()
	var ro := Bits.new()
	var o := Vector3(0.2, 0.7, 0.4)
	var hx := float(W.drum[0])
	b.rod(Vector3(-0.47, 0, 0), Vector3(0.47, 0, 0), 0.024, 8, Color.WHITE, o, 2.0)
	b.rod(Vector3(-hx, 0, 0), Vector3(hx, 0, 0), float(W.drum[1]), 14, _tone(W.tint), o, 1.0, false)
	for sd: float in [-1.0, 1.0]:
		var c := Vector3(sd * hx, 0, 0)
		b.rod(c, c + Vector3.RIGHT * sd * float(W.cheek[1]), float(W.cheek[0]), 20, Color.WHITE, o, 2.0)
		b.rod(c + Vector3.RIGHT * sd * float(W.cheek[1]), c + Vector3.RIGHT * sd * (float(W.cheek[1]) + 0.03), 0.06, 10, Color(0.8, 0.8, 0.8), o, 2.0)
		for k in 4:
			var t := TAU * k / 4.0 + 0.4
			var p := c + Vector3(sd * float(W.cheek[1]), cos(t) * 0.15, sin(t) * 0.15)
			b.rod(p, p + Vector3.RIGHT * sd * 0.012, 0.016, 6, Color(1.2, 1.2, 1.2), o, 2.0)
		# the crank: his at -x up, the other one opposite, so that they weigh even
		var way := Vector3.UP * (-sd)
		var at := Vector3(sd * 0.455, 0, 0)
		b.box(at + way * arm * 0.5, Basis(Vector3.RIGHT * 0.012, Vector3.UP * (arm * 0.5 + 0.03), Vector3.BACK * 0.024), Color.WHITE, o, 2.0)
		var tip := Vector3(-aside - 0.19, 0, 0) if sd < 0.0 else Vector3(float(W.second), 0, 0)
		b.rod(at + way * arm, Vector3(tip.x, 0, 0) + way * arm, 0.012, 6, Color.WHITE, o, 2.0)
		b.rod(Vector3(sd * 0.475, 0, 0) + way * arm, Vector3(tip.x, 0, 0) + way * arm, 0.0185, 8, Color(1.15, 0.95, 0.8), o, 1.0)
	var th := float(W.rope[0])
	var n := int(W.rope[1])
	var line := PackedVector3Array()
	for lay in int(W.layers):                                   # the rope on it, wound there and back
		var r := float(W.drum[1]) + th * (0.95 + 1.75 * lay)
		for i in n * 12:
			var u := i / float(n * 12)
			var x := lerpf(-hx + th * 1.2, hx - th * 1.2, u if lay % 2 == 0 else 1.0 - u)
			var t := TAU * (i + lay * n * 12) / 12.0
			line.append(Vector3(x, cos(t) * r, sin(t) * r))
	ro.tube(line, th, 5, Color(1.15, 1.05, 0.9), Vector3.ZERO, 0.0)
	return _mesh([[b, material()], [ro, rope_material()]])
