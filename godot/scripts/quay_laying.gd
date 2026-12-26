class_name QuayLaying
extends RefCounted
## K-quay (26 Dec 2026, Adam: "Quay stone by stone sounds great"): in what order the stones of a quay are laid, and how that is drawn. Drawing only.
## The finished quay's own stones are made once, each with its turn from 0 to 1; what is not laid yet the shader leaves out, so nothing is built again
## while the work goes on: only one number is set. How far the work is comes from the rules (HarbourSite.shown). Numbers in data/quay_build.json.
##
## Order: the wall along the water from one end to the other in courses, the lower ones ahead; the fill tipped in behind it; the paving, piece by piece;
## the edge stones last.
##
## Use: var lay := QuayLaying.new(quay, ground); QuayStone.draw(node, ..., lay); lay.more(ms) until it is true; lay.go(how far, ...) as often as wanted.

static var cfg := {}
static var _shaders := {}                 # a shader's path -> the same with what is not laid left out

# What a piece is.
enum {WALL, BACK, FILL, PAVING, CAP, LATE, FOOT, SET}      # the wall along the water; a wall that holds the ground; the fill; the paving; an edge stone; what comes last; the plain sheet under the wall; its turn was worked out just before
const PARTS := ["wall", "back", "fill", "paving", "cap", "late"]      # their share of the work: `time`

var y := 0.0                              # the deck's height
var long := 1.0                           # metres of edge
var last := 0.0                           # the turn of the piece asked for last
var node: Node3D = null                   # what is kept: the stones are put under it
var home: Node3D = null                   # its copy in the scene
var left := true                          # the paving and the fill are not made yet (more())
var _s: Dictionary
var _far_end := false
var _line := Curve2D.new()
var _low := PackedFloat32Array()          # for each metre of the edge: where the wall's stones begin
var _deep := PackedFloat32Array()         # ... and how far the paving goes back there
var _sum := PackedFloat32Array()          # the share of the work done before each turn
var _from := 0.0
var _to := 1.0
var _mats := {}                           # a material -> its own copy that leaves out what is not laid
var _now := [2.0, 2.0, 2.0, 0.01]         # what go() said last
var _way := "A"
var _tint: Color
var _floor: Material
var _ring: PackedVector2Array             # the outline, turned so that the quay runs from left to right; and by how much
var _turned := 0.0
var _mask := {}
var _rng := RandomNumberGenerator.new()
var _at := 0                              # which row is made next, and of what
var _z := 0.0
var _vs := PackedVector3Array()
var _ns := PackedFloat32Array()
var _known := {}
var _rubble: StoneWall = null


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


## Before anything is asked: its outline and colours. How the work is shared out is worked out here from a spot every metre or so.
func start(node_: Node3D, ring: PackedVector2Array, ground: Callable, tint: Color, floor_mat: Material) -> void:
	node = node_
	_tint = tint
	_floor = floor_mat
	var chord := (_s.pts[-1] as Vector2) - (_s.pts[0] as Vector2)
	_turned = chord.angle() if chord.length() > 2.0 else 0.0
	_ring = PackedVector2Array()
	for p in ring:
		_ring.append(p.rotated(-_turned))
	_mask = _squares(_ring)
	var K := []
	for k in PARTS:
		K.append(PackedFloat32Array())
	for i in _low.size():
		var p := _line.sample_baked(minf(float(i), long))
		var h := _low[i]
		while h < y:
			K[WALL].append(turn(Vector3(p.x, h, p.y), WALL))
			h += 0.25
		if _low[i] <= -float(Quay.cfg.look.stone_down):
			K[WALL].append(turn(Vector3(p.x, _low[i], p.y), FOOT))
	for p in ring:
		var at := Vector3(p.x, y, p.y)
		K[CAP].append(turn(at, CAP))
		if spot(p).y > 1.0 and float(ground.call(p)) > y + float(Quay.cfg.look.wall_from):
			K[BACK].append(turn(at, BACK))
	var box: Rect2 = _mask.box
	for iz in int(box.size.y / 1.5) + 1:
		for ix in int(box.size.x / 1.5) + 1:
			var p := box.position + Vector2(ix + 0.5, iz + 0.5) * 1.5
			if _square(p) == 1:
				p = p.rotated(_turned)
				K[PAVING].append(turn(Vector3(p.x, y, p.y), PAVING))
				for up: float in [0.2, 0.7]:
					K[FILL].append(turn(Vector3(p.x, y, p.y), FILL, up))
	K[LATE].append(0.98)
	_settle(K)
	_rng.seed = hash([(_s.at as Vector2).snapped(Vector2(0.01, 0.01)), "slabs"])
	_z = box.position.y


## Where a spot is on the quay: x = its share of the way along the edge from where the work begins, y = metres behind the edge.
func spot(p: Vector2) -> Vector2:
	var a := _line.get_closest_offset(p)
	var d := _line.sample_baked(a).distance_to(p)
	return Vector2(1.0 - a / long if _far_end else a / long, d)


func _metre(u: float) -> int:
	return clampi(roundi((1.0 - u if _far_end else u) * long), 0, _low.size() - 1)


## When the piece that stands at `at` is laid, as a share of the work (0 to 1). up = 0 to 1: how far up the fill is there.
func key(at: Vector3, what: int, up := 1.0) -> float:
	if what != SET:
		last = number(turn(at, what, up))
	return last


## The same as a place in the order only.
func turn(at: Vector3, what: int, up := 1.0) -> float:
	var e := spot(Vector2(at.x, at.z))
	return _turn(e.x, e.y, at, what, up)


func _turn(u: float, d: float, at: Vector3, what: int, up: float) -> float:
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
				FOOT: t = 0.03 * v
				WALL: t = 0.04 + 0.14 * h + 0.03 * v
				BACK: t = 0.45 + 0.05 * v + 0.03 * h
				FILL: t = 0.4 + 0.2 * up + 0.04 * v
				PAVING: t = 0.66 + 0.2 * v + 0.03 * wob
				CAP: t = 0.9 + 0.09 * v
			return (bay + minf(t, 0.99)) / n
		"C":                                                   # from the shore outwards, the wall last
			var o := clampf(1.0 - d / _deep[_metre(u)], 0.0, 1.0)
			match what:
				BACK: return 0.02 + 0.03 * u + 0.01 * h
				FILL: return 0.03 + 0.42 * o + 0.06 * up + 0.03 * sin(u * 23.0)
				FOOT: return 0.4 + 0.03 * u
				WALL: return 0.42 + 0.1 * h + 0.09 * u
				PAVING: return 0.5 + 0.36 * o + 0.03 * u + 0.02 * wob
				CAP: return 0.88 + 0.1 * u
			return 0.98
	var lead := minf(float(A.lead), float(A.lead_most) * long) / long          # (a course a metre higher is that much of the way behind)
	var run := float(A.run)
	match what:
		FOOT: return run * u - 0.03 + 0.01 * clampf(at.y - _low[_metre(u)], -6.0, 0.0)
		WALL: return run * (u + lead * h)
		BACK: return run * u + float(A.back) + 0.02 * h
		FILL: return run * (u + lead * 1.5) + float(A.fill) + float(A.fill_long) * up + 0.03 * wob - 0.004 * d
		PAVING: return run * (u + lead * 1.5) + float(A.paving) + 0.02 * wob - 0.006 * minf(d, 8.0)
		CAP: return float(A.cap) + float(A.cap_run) * u
	return 0.97 + 0.03 * u


## K = for each part the places in the order of some of its pieces: from here on number() gives a piece's share of the work, spread so that each part takes
## the time it is to take and the work goes on evenly.
func _settle(K: Array) -> void:
	const BINS := 512
	_from = INF
	_to = -INF
	for k: PackedFloat32Array in K:
		for v in k:
			_from = minf(_from, v)
			_to = maxf(_to, v)
	_from -= 0.001
	_to += 0.001
	var per := PackedFloat32Array()
	per.resize(BINS)
	var all := 0.0
	for i in K.size():
		var k: PackedFloat32Array = K[i]
		if k.is_empty():
			continue
		all += float(cfg.time[PARTS[i]])
		var w := float(cfg.time[PARTS[i]]) / k.size()
		for v in k:
			per[mini(int((v - _from) / (_to - _from) * BINS), BINS - 1)] += w
	_sum.resize(BINS + 1)
	var so := 0.0
	for i in BINS:
		_sum[i] = so / all
		so += per[i]
	_sum[BINS] = 1.0


## The share of the work done when the order has come to `turn_`.
func number(turn_: float) -> float:
	var x := clampf((turn_ - _from) / (_to - _from), 0.0, 1.0) * 512.0
	var i := mini(int(x), 511)
	return lerpf(_sum[i], _sum[i + 1], x - i)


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
	_say(v)
	return v


func _say(m: ShaderMaterial) -> void:
	m.set_shader_parameter("lay_laid", _now[0])
	m.set_shader_parameter("lay_was", _now[1])
	m.set_shader_parameter("lay_upto", _now[2])
	m.set_shader_parameter("lay_grow", _now[3])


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
	put += "	lay_come = UPTO <= lay_was ? 1.0 : lay_come * step(UPTO, lay_upto);\n	float lay_down = (1.0 - lay_come) * (1.0 - lay_come);\n".replace("UPTO", "INSTANCE_CUSTOM.a" if many else "UV2.x")
	if many:
		put += "	VERTEX *= mix(1.0, lay_small, lay_down) * step(0.0001, lay_come);\n	VERTEX += inverse(mat3(MODEL_MATRIX)) * vec3(0.0, lay_drop * lay_down, 0.0);\n"
	else:
		put += "	VERTEX = lay_come > 0.0 ? VERTEX + vec3(0.0, lay_drop * lay_down, 0.0) : vec3(0.0);\n"
	var at := code.find("void vertex()")
	var end := code.find("\n}", at)
	code = code.substr(0, end) + "\n" + put + code.substr(end)
	var head := code.find(";") + 1
	code = code.substr(0, head) + "\nuniform float lay_laid = 2.0;\nuniform float lay_was = 2.0;\nuniform float lay_upto = 2.0;\nuniform float lay_grow = 0.01;\nuniform float lay_drop = 0.2;\nuniform float lay_small = 0.6;\n" + code.substr(head)
	var sh := Shader.new()
	sh.code = code
	_shaders[name] = sh
	return sh


## ---- the paving and what lies under it

const MASK := 0.5

## Which half-metre squares lie outside (0), inside (1) and on the outline (2), in the quay's own directions.
static func _squares(ring: PackedVector2Array) -> Dictionary:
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


func _square(p: Vector2) -> int:
	var c := Vector2i((p - (_mask.at as Vector2)) / MASK)
	return _mask.m[c.y * int(_mask.w) + c.x] if c.x >= 0 and c.y >= 0 and c.x < int(_mask.w) and c.y < int(_mask.h) else 0


## The part of a four-cornered piece that lies on the paving: [] or its outlines.
func _within(q: PackedVector2Array) -> Array:
	var k := _square(q[0])
	if k != 2 and k == _square(q[1]) and k == _square(q[2]) and k == _square(q[3]):
		return [q] if k == 1 else []
	return Geometry2D.intersect_polygons(q, _ring).filter(func(o): return not Geometry2D.is_polygon_clockwise(o))


## The paving and the fill are made a row at a time, for so many milliseconds: the wall is laid first, so there is time. True when all is there.
func more(ms: float) -> bool:
	var until := Time.get_ticks_usec() + ms * 1000.0
	while left and Time.get_ticks_usec() < until:
		var box: Rect2 = _mask.box
		match _at:
			0:
				if _z < box.end.y:
					_pave_row(box)
				else:
					_put_paving()
					_rubble = StoneWall.new(hash([(_s.at as Vector2).snapped(Vector2(0.01, 0.01)), "rubble"]))
					_rubble.few = 5
					_rubble.lay = self
					_rubble.what = SET
					_z = box.position.y
					_at = 1
			1:
				if _z < box.end.y:
					_fill_row(box)
				else:
					_put_fill()
					_at = 2
			2:
				var heap := Node3D.new()
				heap.name = "Rubble"
				_rubble.commit(heap, Vector3.ZERO, 32.0)
				_rubble = null
				_add(heap)
				left = false
	return not left


func _add(n: Node3D) -> void:
	node.add_child(n)
	if home != null and is_instance_valid(home):
		home.add_child(n.duplicate())


## A row of the paving, in pieces that are laid one by one; together they are the finished paving.
func _pave_row(box: Rect2) -> void:
	var S: Array = cfg.slab
	var h := y - 0.03                                           # (as QuayStone has it)
	var z1 := _z + float(S[0]) * _rng.randf_range(0.85, 1.15)
	var x := box.position.x - _rng.randf() * float(S[2])
	while x < box.end.x:
		var x1 := x + _rng.randf_range(float(S[1]), float(S[2]))
		for o: PackedVector2Array in _within(PackedVector2Array([Vector2(x, _z), Vector2(x1, _z), Vector2(x1, z1), Vector2(x, z1)])):
			var mid := Vector2.ZERO
			var q := PackedVector3Array()
			for p in o:
				mid += p
				p = p.rotated(_turned)
				q.append(Vector3(p.x, h, p.y))
			mid = (mid / o.size()).rotated(_turned)
			var k := key(Vector3(mid.x, h, mid.y), PAVING)
			if o.size() == 4:
				_vs.append_array(PackedVector3Array([q[0], q[1], q[2], q[0], q[2], q[3]]) if (q[1].x - q[0].x) * (q[2].z - q[0].z) - (q[1].z - q[0].z) * (q[2].x - q[0].x) > 0.0 else PackedVector3Array([q[0], q[2], q[1], q[0], q[3], q[2]]))
				_ns.append_array(PackedFloat32Array([k, k, k, k, k, k]))
				continue
			var tri := Geometry2D.triangulate_polygon(o)
			for i in range(0, tri.size(), 3):
				var a := q[tri[i]]
				var b := q[tri[i + 1]]
				var c := q[tri[i + 2]]
				var right := (b.x - a.x) * (c.z - a.z) - (b.z - a.z) * (c.x - a.x) > 0.0
				_vs.append_array(PackedVector3Array([a, b if right else c, c if right else b]))
				_ns.append_array(PackedFloat32Array([k, k, k]))
		x = x1
	_z = z1


func _put_paving() -> void:
	var n := _vs.size()
	if n > 0:
		var up := PackedVector3Array()
		up.resize(n)
		up.fill(Vector3.UP)
		var white := PackedColorArray()
		white.resize(n)
		white.fill(Color.WHITE)
		var uv := PackedVector2Array()
		uv.resize(n)
		var uv2 := PackedVector2Array()
		uv2.resize(n)
		for i in n:
			uv2[i] = Vector2(_ns[i], 0.0)
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = _vs
		arr[Mesh.ARRAY_NORMAL] = up
		arr[Mesh.ARRAY_COLOR] = white
		arr[Mesh.ARRAY_TEX_UV] = uv
		arr[Mesh.ARRAY_TEX_UV2] = uv2
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		mesh.surface_set_material(0, material(_floor))
		var mi := MeshInstance3D.new()
		mi.name = "Paving"
		mi.mesh = mesh
		_add(mi)
	_vs = PackedVector3Array()
	_ns = PackedFloat32Array()


## What the fill is at a place: [the place, when it begins to come up there, when it is up, from what height].
func _fill_at(p: Vector2) -> Array:
	var id := Vector2i((p * 50.0).round())
	if not _known.has(id):
		var q := p.rotated(_turned)
		var top := y - float(cfg.under)
		var g := PlotField.height_raw(q.x, q.y)
		var from := top if g > top - 0.1 else g - 0.12
		var at := Vector3(q.x, from, q.y)
		var k0 := key(at, FILL, 0.0)
		_known[id] = [at, k0, maxf(key(at, FILL, 1.0), k0 + 0.004), from]
	return _known[id]


## A row of the fill: the ground, or the sea bed, comes up to just under the paving; and the loose stones in it.
func _fill_row(box: Rect2) -> void:
	var c := float(cfg.fill_cell)
	var top := y - float(cfg.under)
	for ix in ceili(box.size.x / c):
		var a := Vector2(box.position.x + ix * c, _z)
		for o: PackedVector2Array in _within(PackedVector2Array([a, a + Vector2(c, 0), a + Vector2(c, c), a + Vector2(0, c)])):
			for i in Geometry2D.triangulate_polygon(o):
				var K := _fill_at(o[i])
				_vs.append(K[0])
				_ns.append_array(PackedFloat32Array([K[1], K[2], K[3], top]))
			var deep: float = top - float(_fill_at(o[0])[3])
			if deep < 0.12:
				continue
			var layers := clampi(ceili(deep / float(cfg.layer)), 1, int(cfg.layers_most))
			for n in int(float(cfg.rubble) * layers + _rng.randf()):
				var p := a + Vector2(_rng.randf(), _rng.randf()) * c
				if o.size() != 4 and not Geometry2D.is_point_in_polygon(p, o):
					continue
				var q := p.rotated(_turned)
				var g := maxf(PlotField.height_raw(q.x, q.y) - 0.1, top - 5.0)
				var share := (floorf(_rng.randf() * layers) + 1.0) / layers       # (which layer it lies in)
				var size := _rng.randf_range(float(cfg.size[0]), float(cfg.size[1]))
				var place := Vector3(q.x, lerpf(g, top + 0.02, share) - size * 0.62, q.y)
				key(place, FILL, minf(share, 0.94))
				_rubble.loose(place, size, _tint * float(cfg.rubble_light), ix * 977 + int(_z * 31.0) + n)
	_z += c


func _put_fill() -> void:
	if not _vs.is_empty():
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = _vs
		arr[Mesh.ARRAY_CUSTOM0] = _ns
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
		var box := mesh.get_aabb()
		mesh.custom_aabb = AABB(box.position - Vector3(0, 1, 0), box.size + Vector3(0, y - box.position.y + 2.0, 0))
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/quay_fill.gdshader")
		m.set_shader_parameter("noise_tex", load("res://textures/noise.png"))
		m.set_shader_parameter("pebbles", load("res://textures/pebbles_c.jpg"))
		m.set_shader_parameter("dark", Color(cfg.fill_dark[0], cfg.fill_dark[1], cfg.fill_dark[2]))
		m.set_shader_parameter("light", Color(cfg.fill_light[0], cfg.fill_light[1], cfg.fill_light[2]))
		_mats["fill"] = m
		_say(m)
		mesh.surface_set_material(0, m)
		var mi := MeshInstance3D.new()
		mi.name = "Fill"
		mi.mesh = mesh
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_add(mi)
	_vs = PackedVector3Array()
	_ns = PackedFloat32Array()
	_known = {}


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


## Show the work `share` done (0 to 1). was = so much of it lies there already; upto = as far as the rules let it go; grow = how much of the work goes on while one stone comes down.
func go(share: float, was: float, upto: float, grow: float, things: Array) -> void:
	if _now[0] != share or _now[1] != was or _now[2] != upto or _now[3] != grow:
		_now = [share, was, upto, grow]
		for k in _mats:
			_say(_mats[k])
	for n: Node3D in things:
		var t := float(n.get_meta("turn"))
		if bool(n.get_meta("until")):
			n.visible = share < t
			continue
		var come := clampf((share - t) / grow, 0.0, 1.0) if t > was else 1.0
		n.visible = come > 0.0 and t <= upto
		n.position.y = float(n.get_meta("home")) + float(cfg.drop) * (1.0 - come) * (1.0 - come)
