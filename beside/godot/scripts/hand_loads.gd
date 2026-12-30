class_name HandLoads
extends CartLoads
## E2: what people carry, in both arms, on a shoulder or hanging from a hand: the goods models of the carts and boats, small.
## Drawing only: Movers.carries and the live carriers say who has what; numbers in data/hand_loads.json. As with the carts,
## one MultiMesh for each kind of prop part, made the first time it is wanted; farther off than near_m one simple shape for all
## of them. The arms are bent to hold it in shaders/people.gdshader, from kit/people/holds.res
## (tools/bake_holds.gd): the chest's movement carries the arms and the load, so the load stays in the hands at every step.

## The pictures of the pieces that are made in code (the others are PropKit's models).
const OWN_FILES := {
	"bucket": ["res://kit/props/dockhouse/dockhouse_DockTimber_c.jpg"],
	"pole": ["res://kit/props/dockhouse/dockhouse_DockBark_c.jpg"],
	"open_sack": ["res://kit/props/resources/sack_pile_SackPlain_c.jpg", "res://kit/props/resources/sack_pile_SackPlain_n.jpg"],
}

static var hand_cfg := {}

var wait := true                       # false (as the game has it): a load's files are read in the background the first time it is wanted, and the
                                       # hands stay empty for that moment, so that the game does not stop for it. true: read at once (tests, pictures)
var holds := {}                        # holds.res: "holds" (their order), and for man and woman "chest", "points", "tall", "frames", "far"
var near_sq := 2025.0                  # hand_loads.json near_m, squared: nearer than this the real pieces are drawn, farther the simple shape
var _here := {}                        # good -> how many -> {"way", "hold": its number, "parts": [[MultiMesh, Transform3D], ...], "box": Transform3D, "side", "top"}
var _spots := {}                       # who -> hold -> where a load goes in each moment of the walk, then standing still: [Transform3D x 17]
var _looks := {}                       # "man 3 far" -> the figure's material in that moment
var _boxes: Array = []                 # the simple shapes this frame: Transform3D, its load (of _here), Transform3D, ...
var _shades: Array = []                # near ones: only their shadow
var _simple: Array = []                # [MultiMeshInstance3D seen, MultiMeshInstance3D shadow only]
var _files := {}                       # the files read so far: path -> what is in it
var _room := 0                         # how much one person could carry when _here was worked out (Real carrying changes it)


static func hands_ready() -> void:
	if hand_cfg.is_empty():
		hand_cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/hand_loads.json"))


func _init() -> void:
	hands_ready()
	ready_()
	near_sq = pow(float(hand_cfg.near_m), 2.0)
	if ResourceLoader.exists("res://kit/people/holds.res"):
		holds = (load("res://kit/people/holds.res") as Resource).get_meta("holds")
		_work_out_spots()


## How a good is held: "front", "shoulder" or "hang".
static func way(good: String) -> String:
	hands_ready()
	return str((hand_cfg.goods.get(good, hand_cfg.default) as Dictionary).hold)


## The pieces of a load in somebody's hands: [[part, Transform3D from the hold's point], ...]. `lev` 1 to 3, as for a cart.
static func pieces(good: String, lev: int) -> Array:
	hands_ready()
	var out := []
	if lev <= 0:
		return out
	var G: Dictionary = hand_cfg.goods.get(good, hand_cfg.default)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(good)
	for i in int(G.n[lev - 1]):
		var b := Basis(Vector3.UP, deg_to_rad(float(G.turn) + (rng.randf_range(-1.0, 1.0) * float(G.lean) if i > 0 else 0.0))) * Basis(Vector3.RIGHT, deg_to_rad(float(G.get("tip", 0.0))))
		var by: Array = G.spots[i] if G.has("spots") else [0, i * float(G.get("up", 0.0)), 0]
		var at := Transform3D(b, Vector3(float(G.at[0]) + float(by[0]), float(G.at[1]) + float(by[1]), float(G.at[2]) + float(by[2])))
		for p in G.parts:
			if p.has("lev") and int(p.lev) != lev:              # O16: this piece belongs to one size of load only (a chair; a table with a stool on it)
				continue
			var s = p.get("scale", 1.0)
			var sv := Vector3(float(s[0]), float(s[1]), float(s[2])) if s is Array else Vector3.ONE * float(s)
			var off: Array = p.get("across", [0, 0])
			out.append([p, at * Transform3D(Basis.from_scale(sv), Vector3(float(off[0]), float(p.get("up", 0.0)), float(off[1])))])
	return out


## The figure's own material, with the arms it has in each hold and where its chest is in this moment of the walk.
func dressed(m: Material, kind: String, f: int) -> Material:
	var who := kind.get_slice("_", 0)
	if not holds.has(who):
		return m
	var level := "frames" if who == kind else "far"
	var key := "%s %d %s" % [who, f, level]
	if not _looks.has(key):
		var c := (m as ShaderMaterial).duplicate() as ShaderMaterial
		var chest: Array = holds[who].chest
		var n := chest.size() - 1                              # (the last one is standing still)
		var pic := who + level
		if not _looks.has(pic):
			_looks[pic] = ImageTexture.create_from_image(holds[who][level])
		c.set_shader_parameter("arms", _looks[pic])
		c.set_shader_parameter("arm_rows", (holds[who][level] as Image).get_height() / 3 / (holds.holds as PackedStringArray).size())
		c.set_shader_parameter("chest", chest[f])
		c.set_shader_parameter("chest_next", chest[(f + 1) % n if f < n else n])
		_looks[key] = c
	return _looks[key]


## Where the load of a figure is, in the figure's own frame, in moment `f` of the walk and `on_` of the way to the next: the
## chest's place there, exactly as the shader has it. What hangs, hangs straight down.
func spot(who: String, f: int, on_: float, hold: String) -> Transform3D:
	var S: Array = _spots[who][hold]
	var a: Transform3D = S[f]
	if on_ <= 0.0 or f == S.size() - 1:                       # (standing still)
		return a
	var b: Transform3D = S[(f + 1) % (S.size() - 1)]
	return Transform3D(a.basis.x.lerp(b.basis.x, on_), a.basis.y.lerp(b.basis.y, on_), a.basis.z.lerp(b.basis.z, on_), a.origin.lerp(b.origin, on_))


func _work_out_spots() -> void:
	for who in ["man", "woman"]:
		var big := Vector3.ONE * (float(hand_cfg.woman) if who == "woman" else 1.0)
		_spots[who] = {}
		for hold in holds[who].points:
			var S := []
			for c: Transform3D in holds[who].chest:
				S.append(Transform3D((Basis.IDENTITY if hold == "hang" else c.basis).scaled(big), c * (holds[who].points[hold] as Vector3)))
			_spots[who][hold] = S


## HC1: the number of the hold with both hands on the handles of a sack truck, for the shader (as carry() gives it); 0 = there is none.
func pushes() -> int:
	return (holds.holds as PackedStringArray).find("push") + 1 if not _spots.is_empty() else 0


## FEAST1: the number of the hold with something hanging from the right hand.
func hangs() -> int:
	return (holds.holds as PackedStringArray).find("hang") + 1 if not _spots.is_empty() else 0


func clear() -> void:
	super.clear()
	_boxes = []
	_shades = []
	_faints = 0
	if _room != int(Movers.cfg.per_trip.people):
		_room = int(Movers.cfg.per_trip.people)
		_here.clear()


## The figure standing at `where` ("man" or "woman", in moment `f` of the walk and `on_` of the way to the next) has `n` of a
## good with it. Gives the number of the hold for the shader; 0 = nothing in its hands.
## P2: from, k: he is only just lifting it, out of his boat: from there (k = 0) into his arms (k = 1).
## Y8: seen: how much of whoever carries it is there: near by it fades with him, from far it is there or not.
func carry(where: Transform3D, who: String, f: int, on_: float, good: String, n: int, far: bool, from := Vector3.ZERO, k := 1.0, seen_ := 1.0) -> int:
	if n <= 0 or _spots.is_empty():
		return 0
	var by_n = _here.get(good)
	if by_n == null:
		by_n = {}
		_here[good] = by_n
	var H = by_n.get(n)
	if H == null:
		if not wait and bool(hand_cfg.on) and not _read(good):
			return 0
		H = _worked_out(good, level(n, int(Movers.cfg.per_trip.people), good))
		by_n[n] = H
	if H.hold == 0:
		return 0
	seen[good] = int(seen.get(good, 0)) + 1
	if far and seen_ < 0.5:
		return H.hold
	if far:                                                   # (so far off, its place in this moment of the walk will do)
		_boxes.append(where * (_spots[who][H.way][f] as Transform3D) * (H.box as Transform3D))
		_boxes.append(H)
		return H.hold
	var at := where * spot(who, f, on_, H.way)
	if k < 1.0:
		at.origin = from.lerp(at.origin, k)
	for q in H.parts:
		if seen_ < 1.0:
			_faint(q[0], q[2], at * (q[1] as Transform3D), seen_)
			continue
		if not _want.has(q[0]):
			_want[q[0]] = []
		_want[q[0]].append(at * (q[1] as Transform3D))
	if seen_ < 0.5:
		return H.hold
	_shades.append(at * (H.box as Transform3D))
	_shades.append(H)
	return H.hold


var _faint_nodes: Array[MeshInstance3D] = []   # Y8: the pieces of a load that is only half there: a node each, for a quarter of a second
var _faints := 0
func _faint(mm: MultiMesh, like: GeometryInstance3D, at: Transform3D, much: float) -> void:
	if _faints == _faint_nodes.size():
		var made := MeshInstance3D.new()
		made.name = "Faint%d" % _faints
		made.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(made)
		_faint_nodes.append(made)
	var mi := _faint_nodes[_faints]
	_faints += 1
	mi.mesh = mm.mesh
	mi.material_override = like.material_override
	mi.transform = at
	mi.transparency = 1.0 - much
	mi.visible = true


## Are the files of this load there? If not they are read in the background, and it is asked again in the next frame.
func _read(good: String) -> bool:
	var there := true
	PropKit.ready()
	for p in (hand_cfg.goods.get(good, hand_cfg.default) as Dictionary).parts:
		for path: String in OWN_FILES.get(str(p.prop), ["res://" + str((PropKit.pieces.get(str(p.prop), {}) as Dictionary).get("file", ""))]):
			if _files.has(path):
				continue
			var how := ResourceLoader.load_threaded_get_status(path)
			if how == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:   # not asked for yet
				if ResourceLoader.has_cached(path) or not ResourceLoader.exists(path) or ResourceLoader.load_threaded_request(path) != OK:
					_files[path] = null                             # (somebody else has it, or it cannot be read this way)
					continue
				there = false
			elif how == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
				there = false
			else:
				_files[path] = ResourceLoader.load_threaded_get(path)
	return there


## A load, made ready once: how it is held, its pieces, and the simple shape's size and colours. "hold" 0 = not to be shown.
func _worked_out(good: String, lev: int) -> Dictionary:
	if good == "" or lev <= 0 or not bool(hand_cfg.on) or (good.ends_with("_empty") and not hand_cfg.goods.has(good)):
		return {"hold": 0}
	var G: Dictionary = hand_cfg.goods.get(good, hand_cfg.default)
	var P := []
	var box := AABB()
	for q in pieces(good, lev):
		var p: Dictionary = q[0]
		var k := str(p.prop) + str(p.get("variant", "")) + str(p.get("mesh", "")) + str(p.get("colours", {}))
		if not _of.has(k):
			_of[k] = _made(p)
			for one in _of[k]:
				(one.mi as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF   # (the simple shape throws it)
		for one in _of[k]:
			var sit := (q[1] as Transform3D) * (one.sit as Transform3D)
			P.append([one.mm, sit, one.mi])
			var b := sit * (one.mm as MultiMesh).mesh.get_aabb()
			box = b if P.size() == 1 else box.merge(b)
	var side := Color(float(G.far[0][0]), float(G.far[0][1]), float(G.far[0][2])).srgb_to_linear()
	var top := Color(float(G.far[1][0]), float(G.far[1][1]), float(G.far[1][2])).srgb_to_linear()
	if (G.far as Array).size() > 2:                              # (a handle does not count)
		box.size.y *= float(G.far[2])
	return {"way": str(G.hold), "hold": (holds.holds as PackedStringArray).find(str(G.hold)) + 1, "parts": P, "side": side, "top": top,
		"box": Transform3D(Basis.from_scale(box.size * 0.96), box.get_center())}


func done() -> void:
	super.done()
	for i in range(_faints, _faint_nodes.size()):               # Y8
		_faint_nodes[i].visible = false
	if _simple.is_empty():
		if _boxes.is_empty() and _shades.is_empty():
			return
		var look := ShaderMaterial.new()
		look.shader = load("res://shaders/hand_far.gdshader")
		for shade in [false, true]:
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.use_colors = true
			mm.use_custom_data = true
			mm.mesh = simple_shape()
			mm.visible_instance_count = 0
			var mi := MultiMeshInstance3D.new()
			mi.name = "HandLoads_shade" if shade else "HandLoads_far"
			mi.multimesh = mm
			mi.material_override = look
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if shade else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			add_child(mi)
			_simple.append(mi)
	for k in 2:
		var L: Array = _shades if k == 1 else _boxes
		var mm: MultiMesh = (_simple[k] as MultiMeshInstance3D).multimesh
		var many := L.size() / 2
		if mm.instance_count < many:
			mm.instance_count = many + 8
		for i in many:
			var H: Dictionary = L[i * 2 + 1]
			mm.set_instance_transform(i, L[i * 2])
			mm.set_instance_color(i, H.side)
			mm.set_instance_custom_data(i, H.top)
		mm.visible_instance_count = many
		(_simple[k] as Node3D).visible = not L.is_empty()


func _made(p: Dictionary) -> Array:
	if str(p.prop) == "bucket":
		return [_drawn(bucket(str(p.get("variant", "")) == "Full"), Transform3D.IDENTITY)]
	if str(p.prop) == "pole":
		return [_drawn(pole(), Transform3D.IDENTITY)]
	return super._made(p)


## The one simple shape: a block 1 m each way round its middle, its upright edges cut off, so that it stands for a crate, a
## basket or a sack alike (28 triangles).
static func simple_shape() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c := 0.32
	var ring := [Vector2(c, 0.5), Vector2(0.5, c), Vector2(0.5, -c), Vector2(c, -0.5), Vector2(-c, -0.5), Vector2(-0.5, -c), Vector2(-0.5, c), Vector2(-c, 0.5)]
	for i in 8:
		var a: Vector2 = ring[i]
		var b: Vector2 = ring[(i + 1) % 8]
		var o := (a + b).normalized()
		for q in [[a, 0.5], [b, 0.5], [b, -0.5], [a, 0.5], [b, -0.5], [a, -0.5]]:
			st.set_normal(Vector3(o.x, 0, o.y))
			st.add_vertex(Vector3(q[0].x, q[1], q[0].y))
	for y in [0.5, -0.5]:
		for i in range(1, 7):
			for q in ([ring[0], ring[i], ring[i + 1]] if y < 0.0 else [ring[0], ring[i + 1], ring[i]]):
				st.set_normal(Vector3(0, signf(y), 0))
				st.add_vertex(Vector3(q.x, y, q.y))
	return st.commit()


## One pole of the wood somebody has on the shoulder: 1.5 m long (along z), 0.115 m thick, in its bark, sawn off at the ends.
static func pole() -> ArrayMesh:
	var mesh := ArrayMesh.new()
	var around := 10
	var long := 1.5
	for part in 2:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in around:
			for q in ([[i, 0], [i, 3], [i + 1, 3], [i, 0], [i + 1, 3], [i + 1, 0]] if part == 0 else [[-1, 0], [i, 0], [i + 1, 0], [-1, 3], [i + 1, 3], [i, 3]]):
				var a := TAU * float(q[0]) / around
				var r := 0.0 if int(q[0]) < 0 else lerpf(0.0575, 0.050, float(q[1]) / 3.0) * (1.0 + 0.05 * sin(a * 3.0 + 1.0))
				var z := (float(q[1]) / 3.0 - 0.5) * long
				st.set_normal(Vector3(cos(a), sin(a), 0) if part == 0 else Vector3(0, 0, signf(z)))
				st.set_uv(Vector2(float(q[0]) / around * 0.5, float(q[1]) / 3.0 * 1.6) if part == 0 else Vector2(0.5 + r * 8.0 * cos(a), 0.5 + r * 8.0 * sin(a)))
				st.add_vertex(Vector3(r * cos(a), 0.0575 + r * sin(a), z))
		mesh = st.commit(mesh)
		var m := StandardMaterial3D.new()
		m.resource_name = "Bark" if part == 0 else "Wood"
		m.albedo_color = Color(0.92, 0.84, 0.76) if part == 0 else Color(0.56, 0.46, 0.35)
		if part == 0:
			m.albedo_texture = load("res://kit/props/dockhouse/dockhouse_DockBark_c.jpg")
		m.roughness = 0.95
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		mesh.surface_set_material(part, m)
	return mesh


## A bucket of staves with two iron hoops and its handle up: 0.27 m across, 0.25 m high, 0.385 m to the top of the handle.
static func bucket(full: bool) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	var staves := 16
	var wide := 0.135
	var foot := 0.106
	var tall := 0.25
	var thick := 0.013
	var at := func(r: float, y: float, a: float) -> Vector3: return Vector3(r * cos(a), y, r * sin(a))
	var out_r := func(y: float) -> float: return lerpf(foot, wide, y / tall)
	# the wood: each stave flat, a dark joint between them; outside, rim, inside, the bottom within and below
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var quad := func(q: Array, uv: Array, shade: float, n: Vector3) -> void:
		for k in [0, 2, 1, 0, 3, 2]:                                  # (seen from its own side, or the light falls on it from the wrong one)
			st.set_color(Color(shade, shade, shade))
			st.set_normal(n)
			st.set_uv(uv[k])
			st.add_vertex(q[k])
	for i in staves:
		var a0 := TAU * i / staves + 0.012
		var a1 := TAU * (i + 1) / staves - 0.012
		var m := (a0 + a1) * 0.5
		var o := Vector3(cos(m), -0.11, sin(m)).normalized()
		var lit := 0.80 + 0.32 * absf(sin(i * 12.9898))
		var u := fposmod(i * 0.37, 1.0)
		var uvs := [Vector2(u, 0.0), Vector2(u + 0.06, 0.0), Vector2(u + 0.06, 0.2), Vector2(u, 0.2)]
		quad.call([at.call(wide, tall, a0), at.call(wide, tall, a1), at.call(foot, 0.0, a1), at.call(foot, 0.0, a0)], uvs, lit, o)
		quad.call([at.call(wide - 0.004, tall - 0.002, a1), at.call(wide - 0.004, tall - 0.002, a1 + 0.024), at.call(foot - 0.004, 0.0, a1 + 0.024), at.call(foot - 0.004, 0.0, a1)], uvs, 0.25, o)
		quad.call([at.call(wide - thick, tall, a0), at.call(wide - thick, tall, a1), at.call(wide, tall, a1), at.call(wide, tall, a0)], uvs, lit * 1.15, Vector3.UP)
		quad.call([at.call(wide - thick, tall, a1 + 0.024), at.call(wide - thick, tall, a0), at.call(foot - thick, 0.02, a0), at.call(foot - thick, 0.02, a1 + 0.024)], uvs, lit * (0.62 if not full else 0.8), -o)
		for y in [0.02, 0.0]:
			var r := foot - thick if y > 0.0 else foot
			var tri := [Vector3(0, y, 0), at.call(r, y, a0), at.call(r, y, a1 + 0.024)] if y > 0.0 else [Vector3(0, y, 0), at.call(r, y, a1 + 0.024), at.call(r, y, a0)]
			for k in 3:
				st.set_color(Color(0.45, 0.45, 0.45))
				st.set_normal(Vector3.UP if y > 0.0 else Vector3.DOWN)
				st.set_uv(Vector2(tri[k].x, tri[k].z) * 0.6)
				st.add_vertex(tri[k])
	mesh = st.commit(mesh)
	var wood := StandardMaterial3D.new()
	wood.resource_name = "BucketWood"
	wood.albedo_texture = load("res://kit/props/dockhouse/dockhouse_DockTimber_c.jpg")
	wood.albedo_color = Color(0.86, 0.77, 0.66)
	wood.vertex_color_use_as_albedo = true
	wood.roughness = 0.85
	wood.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh.surface_set_material(0, wood)
	# the iron: two hoops and the handle
	st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for y: float in [0.045, 0.185]:
		for i in staves:
			var a0 := TAU * i / staves
			var a1 := TAU * (i + 1) / staves
			var o := Vector3(cos((a0 + a1) * 0.5), 0, sin((a0 + a1) * 0.5))
			var r0: float = out_r.call(y) + 0.004
			var r1: float = out_r.call(y + 0.026) + 0.004
			for q in [[r1, y + 0.026, a0], [r0, y, a1], [r1, y + 0.026, a1], [r1, y + 0.026, a0], [r0, y, a0], [r0, y, a1]]:
				st.set_normal(o)
				st.add_vertex(at.call(q[0], q[1], q[2]))
	var bail := []
	for i in 11:
		var t := PI * i / 10.0
		bail.append(Vector3(0, tall - 0.02 + 0.155 * sin(t), (wide + 0.002) * cos(t)))   # (it is held along the way they walk)
	for i in 10:
		var d: Vector3 = (bail[i + 1] - bail[i]).normalized()
		var s := d.cross(Vector3.RIGHT)
		for k in 5:
			var e0 := (Vector3.RIGHT * cos(TAU * k / 5.0) + s * sin(TAU * k / 5.0))
			var e1 := (Vector3.RIGHT * cos(TAU * (k + 1) / 5.0) + s * sin(TAU * (k + 1) / 5.0))
			for q in [[bail[i], e0], [bail[i + 1], e0], [bail[i + 1], e1], [bail[i], e0], [bail[i + 1], e1], [bail[i], e1]]:
				st.set_normal(q[1])
				st.add_vertex((q[0] as Vector3) + (q[1] as Vector3) * 0.006)
	mesh = st.commit(mesh)
	var iron := StandardMaterial3D.new()
	iron.resource_name = "BucketIron"
	iron.albedo_color = Color(0.13, 0.12, 0.12)
	iron.roughness = 0.55
	iron.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh.surface_set_material(1, iron)
	if full:
		st = SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var y := tall - 0.035
		var r: float = out_r.call(y) - thick + 0.002
		for i in staves:
			for q in [Vector3(0, y, 0), at.call(r, y, TAU * i / staves), at.call(r, y, TAU * (i + 1) / staves)]:
				st.set_normal(Vector3.UP)
				st.add_vertex(q)
		mesh = st.commit(mesh)
		var water := StandardMaterial3D.new()
		water.resource_name = "BucketWater"
		water.albedo_color = Color(0.16, 0.30, 0.36)
		water.roughness = 0.06
		water.metallic_specular = 0.6
		water.cull_mode = BaseMaterial3D.CULL_DISABLED
		mesh.surface_set_material(2, water)
	return mesh
