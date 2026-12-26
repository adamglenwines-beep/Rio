class_name QuayLaying
extends RefCounted
## K-quay (26 Dec 2026, Adam: "Quay stone by stone sounds great"): in what order the stones of a quay are laid, and how that is drawn. Drawing only.
## The finished quay's own stones are made once, each with its turn from 0 to 1; what is not laid yet the shader leaves out, so nothing is built again
## while the work goes on: only one number is set. How far the work is comes from the rules (HarbourSite.shown). Numbers in data/quay_build.json.
##
## Order: the wall along the water from one end to the other in courses, the lower ones ahead; the fill tipped in behind it; the paving, piece by piece;
## the edge stones last.
##
## Use: var lay := QuayLaying.new(quay, ground); QuayStone.draw(root, ..., lay); lay.go(root, how far) as often as wanted.

static var cfg := {}
static var _shaders := {}                 # a shader's path -> the same with what is not laid left out
static var _fill_shader: Shader = null

var y := 0.0                              # the deck's height
var long := 1.0                           # metres of edge
var last := 0.0                           # the turn of the piece asked for last
var _s: Dictionary
var _far_end := false
var _line := Curve2D.new()
var _low := PackedFloat32Array()          # for each metre of the edge: where the wall's stones begin
var _deep := PackedFloat32Array()         # ... and how far the paving goes back there
var _keys := {}                           # what -> the turns asked for
var _sum := PackedFloat32Array()          # the share of the work done before each turn
var _from := 0.0
var _to := 1.0
var _mats := {}                           # a material -> its own copy that leaves out what is not laid
var _way := "A"
var _ground: Callable


static func ready() -> void:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/quay_build.json"))
		for a in OS.get_cmdline_user_args():
			if a.begins_with("--layway="):
				cfg["way"] = a.trim_prefix("--layway=")


static func on() -> bool:
	ready()
	return bool(cfg.on)


func _init(s: Dictionary, ground: Callable) -> void:
	ready()
	_s = s
	_ground = ground
	_way = str(cfg.way)
	y = float(s.y_deck)
	_far_end = bool((s.get("site", s.get("laying", {})) as Dictionary).get("far_end", false))
	_line.bake_interval = 0.5
	for p: Vector2 in s.pts:
		_line.add_point(p)
	long = maxf(1.0, _line.get_baked_length())
	var poly := PackedVector2Array(s.poly)
	for i in ceili(long) + 1:
		var p := _line.sample_baked(minf(float(i), long))
		var q := _line.sample_baked(minf(i + 0.5, long)) - _line.sample_baked(maxf(minf(float(i), long) - 0.5, 0.0))
		var out := q.normalized().orthogonal()
		if Geometry2D.is_point_in_polygon(p + out * 0.4, poly):
			out = -out
		_low.append(maxf(float(ground.call(p + out * 0.4)) - 0.35, -float(Quay.cfg.look.stone_down)))
		var d := 1.0
		while d < 24.0 and Geometry2D.is_point_in_polygon(p - out * d, poly):
			d += 1.0
		_deep.append(d)


## Where a spot is on the quay: x = its share of the way along the edge from where the work begins, y = metres behind the edge.
func spot(p: Vector2) -> Vector2:
	var a := _line.get_closest_offset(p)
	var d := _line.sample_baked(a).distance_to(p)
	return Vector2(1.0 - a / long if _far_end else a / long, d)


func _metre(u: float) -> int:
	return clampi(roundi((1.0 - u if _far_end else u) * long), 0, _low.size() - 1)


## The turn of a piece that stands at `at`, by what it is: "wall" (along the water), "foot" (the plain sheet under it), "back" (a wall that holds the ground),
## "fill" (up = 0 to 1: how far up the fill is there), "paving", "cap", "step", "late". Before settle() these are only in order, not in shares of the work.
func key(at: Vector3, what: String, up := 0.0) -> float:
	if what == "set":                                          # (its turn was worked out just before)
		return last
	var e := spot(Vector2(at.x, at.z))
	last = _turn(e.x, e.y, at, what, up)
	var kind: String = {"foot": "wall", "step": "late"}.get(what, what)
	if not _keys.has(kind):
		_keys[kind] = PackedFloat32Array()
	_keys[kind].append(last)
	return last


## The turn a piece at that spot would have (nothing is counted).
func turn(at: Vector3, what: String) -> float:
	var e := spot(Vector2(at.x, at.z))
	return _turn(e.x, e.y, at, what, 1.0)


func _turn(u: float, d: float, at: Vector3, what: String, up: float) -> float:
	var h := maxf(0.0, at.y - _low[_metre(u)])
	var wob := fposmod(sin(at.x * 12.9898 + at.z * 78.233) * 43758.5453, 1.0)
	var A: Dictionary = cfg.a
	match _way:
		"B":                                                   # whole bays, one after another
			var n := maxf(2.0, roundf(long / 5.0))
			var bay := minf(floorf(u * n), n - 1.0)
			var v := u * n - bay
			var t := 0.98
			match what:
				"foot": t = 0.03 * v
				"wall": t = 0.04 + 0.14 * h + 0.03 * v
				"back": t = 0.45 + 0.05 * v + 0.03 * h
				"fill": t = 0.4 + 0.2 * up + 0.04 * v
				"paving": t = 0.66 + 0.2 * v + 0.03 * wob
				"cap": t = 0.9 + 0.09 * v
			return (bay + minf(t, 0.99)) / n
		"C":                                                   # from the shore outwards, the wall last
			var o := clampf(1.0 - d / _deep[_metre(u)], 0.0, 1.0)
			match what:
				"back": return 0.02 + 0.03 * u + 0.01 * h
				"fill": return 0.03 + 0.42 * o + 0.06 * up + 0.03 * sin(u * 23.0)
				"foot": return 0.4 + 0.03 * u
				"wall": return 0.42 + 0.1 * h + 0.09 * u
				"paving": return 0.5 + 0.36 * o + 0.03 * u + 0.02 * wob
				"cap": return 0.88 + 0.1 * u
			return 0.98
	var lead := minf(float(A.lead), float(A.lead_most) * long) / long          # (a course a metre higher is that much of the way behind)
	var run := float(A.run)
	match what:
		"foot": return run * u - 0.03 + 0.01 * clampf(at.y - _low[_metre(u)], -6.0, 0.0)
		"wall": return run * (u + lead * h)
		"back": return run * u + float(A.back) + 0.02 * h
		"fill": return run * (u + lead * 1.5) + float(A.fill) + float(A.fill_long) * up + 0.03 * wob - 0.004 * d
		"paving": return run * (u + lead * 1.5) + float(A.paving) + 0.02 * wob - 0.006 * minf(d, 8.0)
		"cap": return float(A.cap) + float(A.cap_run) * u
	return 0.97 + 0.03 * u


## Every piece has been asked for: from here on number() gives its share of the work, spread so that the work goes on evenly whatever is being laid.
func settle() -> void:
	const BINS := 1024
	_from = INF
	_to = -INF
	for k in _keys:
		for v: float in _keys[k]:
			_from = minf(_from, v)
			_to = maxf(_to, v)
	_to = maxf(_to, _from + 0.001)
	var per := PackedFloat32Array()
	per.resize(BINS)
	var all := 0.0
	for k in _keys:
		var w := float(cfg.time.get(k, 0.02)) / (_keys[k] as PackedFloat32Array).size()
		all += float(cfg.time.get(k, 0.02))
		for v: float in _keys[k]:
			per[mini(int((v - _from) / (_to - _from) * BINS), BINS - 1)] += w
	_sum.resize(BINS + 1)
	var so := 0.0
	for i in BINS:
		_sum[i] = so / all
		so += per[i]
	_sum[BINS] = 1.0
	_keys = {}


func number(turn: float) -> float:
	var x := clampf((turn - _from) / (_to - _from), 0.0, 1.0) * (_sum.size() - 1)
	var i := mini(int(x), _sum.size() - 2)
	return lerpf(_sum[i], _sum[i + 1], x - i)


## The same for all the pieces of a mesh.
func numbers(mb: MeshBuilder) -> void:
	for m in mb.surf:
		if (mb.surf[m] as Dictionary).has("k"):
			var k: PackedFloat32Array = mb.surf[m].k
			var i := 0
			while i < k.size():                                  # (three points to a piece at the least)
				var n := number(k[i])
				k[i] = n
				k[i + 1] = n
				k[i + 2] = n
				i += 3
			mb.surf[m].k = k


## ---- what it is made of

## A material that leaves out what is not laid. Made from the finished quay's own, so that a stone looks the same before and after.
func material(m: Material) -> ShaderMaterial:
	if _mats.has(m):
		return _mats[m]
	var v: ShaderMaterial
	if m is ShaderMaterial:
		v = m.duplicate()
		v.shader = _shader((m as ShaderMaterial).shader)
	else:                                                      # (the plain sheets)
		v = ShaderMaterial.new()
		v.shader = _shader(null)
	v.set_shader_parameter("lay_drop", float(cfg.slab_drop) if m != StoneWall.material() else float(cfg.drop))
	v.set_shader_parameter("lay_small", float(cfg.small))
	_mats[m] = v
	return v


## The same shader with two numbers more: how far the work is, and how long one stone takes to lay_come down.
static func _shader(from: Shader) -> Shader:
	var name := from.resource_path if from != null else "plain"
	if _shaders.has(name):
		return _shaders[name]
	var code := from.code if from != null else "shader_type spatial;\nrender_mode cull_disabled;\nvoid vertex() {\n	COLOR.rgb = pow(COLOR.rgb, vec3(2.2));\n}\nvoid fragment() {\n	ALBEDO = COLOR.rgb;\n	ROUGHNESS = 1.0;\n}\n"
	var many := code.contains("INSTANCE_CUSTOM")
	var put := "	float lay_come = clamp((lay_laid - UV2.x) / lay_grow, 0.0, 1.0);\n"
	if many:                                                   # one stone of a wall: it comes down from a little above and grows to its size
		put = "	float lay_come = clamp((lay_laid - INSTANCE_CUSTOM.a) / lay_grow, 0.0, 1.0);\n"
	put += "	lay_come *= step(UPTO, lay_upto);\n	float lay_down = (1.0 - lay_come) * (1.0 - lay_come);\n".replace("UPTO", "INSTANCE_CUSTOM.a" if many else "UV2.x")
	if many:
		put += "	VERTEX *= mix(1.0, lay_small, lay_down) * step(0.0001, lay_come);\n	VERTEX += inverse(mat3(MODEL_MATRIX)) * vec3(0.0, lay_drop * lay_down, 0.0);\n"
	else:
		put += "	VERTEX = lay_come > 0.0 ? VERTEX + vec3(0.0, lay_drop * lay_down, 0.0) : vec3(0.0);\n"
	var at := code.find("void vertex()")
	var end := code.find("\n}", at)
	code = code.substr(0, end) + "\n" + put + code.substr(end)
	var head := code.find(";") + 1
	code = code.substr(0, head) + "\nuniform float lay_laid = 2.0;\nuniform float lay_upto = 2.0;\nuniform float lay_grow = 0.01;\nuniform float lay_drop = 0.2;\nuniform float lay_small = 0.6;\n" + code.substr(head)
	var sh := Shader.new()
	sh.code = code
	_shaders[name] = sh
	return sh


## ---- the paving and what lies under it

const MASK := 0.5

## Which half-metre squares lie outside (0), inside (1) and on the outline (2), in the quay's own directions.
func _mask(ring: PackedVector2Array) -> Dictionary:
	var box := Rect2(ring[0], Vector2.ZERO)
	for p in ring:
		box = box.expand(p)
	box = box.grow(1.5)
	var w := ceili(box.size.x / MASK)
	var h := ceili(box.size.y / MASK)
	var m := PackedByteArray()
	m.resize(w * h)
	for i in ring.size():
		var a := ring[i]
		var b := ring[(i + 1) % ring.size()]
		var n := maxi(1, ceili(a.distance_to(b) / 0.2))
		for k in n + 1:
			var c := Vector2i((a.lerp(b, float(k) / n) - box.position) / MASK)
			for dz in [-1, 0, 1]:
				for dx in [-1, 0, 1]:
					m[(c.y + dz) * w + c.x + dx] = 2
	for iz in h:
		var was := -1                                           # (between two edges all of them are the same)
		for ix in w:
			if m[iz * w + ix] == 2:
				was = -1
				continue
			if was < 0:
				was = 1 if Geometry2D.is_point_in_polygon(box.position + Vector2(ix + 0.5, iz + 0.5) * MASK, ring) else 0
			m[iz * w + ix] = was
	return {"at": box.position, "w": w, "h": h, "m": m, "box": box}


## The part of a four-cornered piece that lies on the paving: [] or its outlines.
static func _within(M: Dictionary, ring: PackedVector2Array, q: PackedVector2Array) -> Array:
	var kind := -1
	for p in q:
		var c := Vector2i((p - (M.at as Vector2)) / MASK)
		var k := 0
		if c.x >= 0 and c.y >= 0 and c.x < int(M.w) and c.y < int(M.h):
			k = M.m[c.y * int(M.w) + c.x]
		if kind == -1:
			kind = k
		elif kind != k:
			kind = 2
	if kind == 0:
		return []
	if kind == 1:
		return [q]
	return Geometry2D.intersect_polygons(q, ring).filter(func(o): return not Geometry2D.is_polygon_clockwise(o))


## The paving in pieces that are laid one by one; together they are the finished paving. y_ = its height.
func paving(mb: MeshBuilder, ring_: PackedVector2Array, y_: float) -> void:
	var turn := ((_s.pts[-1] as Vector2) - (_s.pts[0] as Vector2)).angle() if (_s.pts[-1] as Vector2).distance_to(_s.pts[0]) > 2.0 else 0.0
	var ring := PackedVector2Array()                           # (worked out as if the quay ran from left to right)
	for p in ring_:
		ring.append(p.rotated(-turn))
	var M := _mask(ring)
	var box: Rect2 = M.box
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([(_s.at as Vector2).snapped(Vector2(0.01, 0.01)), "slabs"])
	var S: Array = cfg.slab
	var out := mb._s("floor")
	var vs := PackedVector3Array()
	var ks := PackedFloat32Array()
	var z := box.position.y
	while z < box.end.y:
		var x := box.position.x - rng.randf() * float(S[2])
		var z1 := z + float(S[0]) * rng.randf_range(0.85, 1.15)
		while x < box.end.x:
			var x1 := x + rng.randf_range(float(S[1]), float(S[2]))
			for o: PackedVector2Array in _within(M, ring, PackedVector2Array([Vector2(x, z), Vector2(x1, z), Vector2(x1, z1), Vector2(x, z1)])):
				var tri := Geometry2D.triangulate_polygon(o) if o.size() != 4 else PackedInt32Array([0, 1, 2, 0, 2, 3])
				var mid := Vector2.ZERO
				for p in o:
					mid += p / o.size()
				mid = mid.rotated(turn)
				var k := key(Vector3(mid.x, y_, mid.y), "paving")
				for i in range(0, tri.size(), 3):
					var a := o[tri[i]]
					var b := o[tri[i + 1]]
					var c := o[tri[i + 2]]
					var back := (b - a).cross(c - a) < 0.0
					for p: Vector2 in [a, c if back else b, b if back else c]:
						var q := p.rotated(turn)
						vs.append(Vector3(q.x, y_, q.y))
						ks.append(k)
			x = x1
		z = z1
	var up := PackedVector3Array()
	up.resize(vs.size())
	up.fill(Vector3.UP)
	var white := PackedColorArray()
	white.resize(vs.size())
	white.fill(Color.WHITE)
	var uv := PackedVector2Array()
	uv.resize(vs.size())
	out.v.append_array(vs)
	out.n.append_array(up)
	out.uv.append_array(uv)
	out.c.append_array(white)
	out["k"] = ks
	_fill_from = [ring, M, turn]


var _fill_from := []
var _fill_tris := []                        # [places, [turn it begins, turn it ends, from, to] of each]
var _rubble: StoneWall = null

## The fill: the ground, or the sea bed, coming up to just under the paving, and the loose stones in it.
func fill(tint: Color) -> void:
	var ring: PackedVector2Array = _fill_from[0]
	var M: Dictionary = _fill_from[1]
	var turn: float = _fill_from[2]
	var box: Rect2 = M.box
	var c := float(cfg.fill_cell)
	var top := y - float(cfg.under)
	var known := {}                                             # a place -> what is known of it
	var at := func(p: Vector2) -> Array:
		var id := Vector2i((p * 50.0).round())
		if not known.has(id):
			var q := p.rotated(turn)
			var g := PlotField.height_raw(q.x, q.y)
			var from := top if g > top - 0.1 else g - 0.12
			known[id] = [Vector3(q.x, from, q.y), key(Vector3(q.x, from, q.y), "fill", 0.0), key(Vector3(q.x, from, q.y), "fill", 1.0), from]
		return known[id]
	_rubble = StoneWall.new(hash([(_s.at as Vector2).snapped(Vector2(0.01, 0.01)), "rubble"]))
	_rubble.few = 5
	_rubble.lay = self
	_rubble.what = "set"                                        # (their turn is given below)
	var rng := RandomNumberGenerator.new()
	rng.seed = _rubble._seed
	var vs := PackedVector3Array()
	var ks := []
	for iz in ceili(box.size.y / c):
		for ix in ceili(box.size.x / c):
			var a := box.position + Vector2(ix, iz) * c
			for o: PackedVector2Array in _within(M, ring, PackedVector2Array([a, a + Vector2(c, 0), a + Vector2(c, c), a + Vector2(0, c)])):
				var tri := Geometry2D.triangulate_polygon(o)
				for i in tri:
					var K: Array = at.call(o[i])
					vs.append(K[0])
					ks.append(K)
				var deep: float = top - float((at.call(o[0]) as Array)[3])
				if deep < 0.12:
					continue
				var layers := clampi(ceili(deep / float(cfg.layer)), 1, int(cfg.layers_most))
				for n in int(float(cfg.rubble) * layers + rng.randf()):
					var p := a + Vector2(rng.randf(), rng.randf()) * c
					if o.size() != 4 and not Geometry2D.is_point_in_polygon(p, o):
						continue
					var q := p.rotated(turn)
					var g := maxf(PlotField.height_raw(q.x, q.y) - 0.1, top - 5.0)
					var share := (floorf(rng.randf() * layers) + 1.0) / layers       # (which layer it lies in)
					var size := rng.randf_range(float(cfg.size[0]), float(cfg.size[1]))
					var place := Vector3(q.x, lerpf(g, top + 0.04, share) - size * 0.32, q.y)
					key(place, "fill", minf(share, 0.94))
					_rubble.loose(place, size, tint * float(cfg.rubble_light), ix * 977 + iz * 31 + n)
	_fill_tris = [vs, ks]


## Put the fill in the scene.
func fill_done(root: Node3D) -> void:
	var vs: PackedVector3Array = _fill_tris[0]
	if vs.is_empty():
		return
	var own := PackedFloat32Array()
	own.resize(vs.size() * 4)
	for i in vs.size():
		var K: Array = _fill_tris[1][i]
		if K.size() == 4:
			K.append(number(K[1]))
			K.append(maxf(number(K[2]), number(K[1]) + 0.004))
		own[i * 4] = K[4]
		own[i * 4 + 1] = K[5]
		own[i * 4 + 2] = K[3]
		own[i * 4 + 3] = y - float(cfg.under)
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = vs
	arr[Mesh.ARRAY_CUSTOM0] = own
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	mesh.custom_aabb = AABB(mesh.get_aabb().position - Vector3(0, 1, 0), mesh.get_aabb().size + Vector3(0, 8, 0))
	if _fill_shader == null:
		_fill_shader = load("res://shaders/quay_fill.gdshader")
	var m := ShaderMaterial.new()
	m.shader = _fill_shader
	m.set_shader_parameter("noise_tex", load("res://textures/noise.png"))
	m.set_shader_parameter("dark", Color(cfg.fill_dark[0], cfg.fill_dark[1], cfg.fill_dark[2]))
	m.set_shader_parameter("light", Color(cfg.fill_light[0], cfg.fill_light[1], cfg.fill_light[2]))
	_mats["fill"] = m
	mesh.surface_set_material(0, m)
	var mi := MeshInstance3D.new()
	mi.name = "Fill"
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)
	_fill_tris = []
	var heap := Node3D.new()
	heap.name = "Rubble"
	root.add_child(heap)
	_rubble.commit(heap, Vector3.ZERO, 32.0)
	_rubble = null


## ---- how far it is

## A thing that stands there from this turn on (after settle()): it comes down into its place as the stones do. until = it goes then instead.
static func at_turn(node: Node3D, turn: float, until := false) -> void:
	node.set_meta("turn", turn)
	node.set_meta("until", until)
	node.set_meta("home", node.position.y)
	node.visible = until


## The things under `root` that have a turn.
static func turned(root: Node) -> Array:
	return root.find_children("*", "Node3D", true, false).filter(func(n): return n.has_meta("turn"))


## Show the work `share` done (0 to 1). upto = as far as the rules let it go; grow = how much of the work goes on while one stone comes down.
func go(share: float, upto: float, grow: float, things: Array) -> void:
	for k in _mats:
		var m: ShaderMaterial = _mats[k]
		m.set_shader_parameter("lay_laid", share)
		m.set_shader_parameter("lay_upto", upto)
		m.set_shader_parameter("lay_grow", grow)
	for n: Node3D in things:
		var t := float(n.get_meta("turn"))
		if bool(n.get_meta("until")):
			n.visible = share < t
			continue
		var come := clampf((share - t) / grow, 0.0, 1.0)
		n.visible = come > 0.0 and t <= upto
		n.position.y = float(n.get_meta("home")) + float(cfg.drop) * (1.0 - come) * (1.0 - come)
