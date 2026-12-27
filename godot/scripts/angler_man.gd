class_name AnglerMan
extends Node3D
## N1 (28 Dec 2026): draws one man who fishes from the shore, his rod, line and cork, the fish he lands, and the basket and forked stick beside him. How he moves: rod_pose.gd; when he is
## there and what he does: angler_show.gd, which calls show_as() only while somebody is near enough to see it. He looks along this node's +z, out to sea; his feet are at its middle.

static var _man: ArrayMesh
static var _looks := []
static var _cane: ArrayMesh
static var _thread: BoxMesh
static var _cork: SphereMesh
static var _fishy: ArrayMesh
static var _stick: CylinderMesh

var body: MeshInstance3D
var rod: MeshInstance3D
var line: MeshInstance3D
var cork: MeshInstance3D
var fish: MeshInstance3D
var fork: Node3D
var over := 1.0                         # metres of his feet over the water
var _was := []


static func ready() -> void:
	if _man != null:
		return
	RodPose.ready()
	TossShow.ready()                                            # (its folds and pictures are read the same way)
	var P: Dictionary = TossShow.way(true)
	RodPose.make(P)
	_man = P.mesh
	for i in _man.get_surface_count():
		var m: ShaderMaterial = (_man.surface_get_material(i) as ShaderMaterial).duplicate()
		m.set_shader_parameter("bones", RodPose.bones)
		_looks.append(m)
	var R: Dictionary = RodPose.cfg.rod
	_cane = _tapered(float(R.long), float(R.thick[0]), float(R.thick[1]), _paint(R.colour, 0.55))
	_thread = BoxMesh.new()
	_thread.size = Vector3(float(R.line_thick), float(R.line_thick), 1.0)
	_thread.material = _paint(R.line_colour, 0.8)
	_cork = SphereMesh.new()
	_cork.radius = float(R.float)
	_cork.height = float(R.float) * 2.6
	_cork.radial_segments = 10
	_cork.rings = 6
	_cork.material = _paint(R.float_colour, 0.6)
	_stick = CylinderMesh.new()
	_stick.top_radius = 0.014
	_stick.bottom_radius = 0.018
	_stick.height = 1.0
	_stick.radial_segments = 6
	_stick.rings = 1
	_stick.material = _paint(R.fork_colour, 0.95)
	_fishy = _a_fish()


static func _paint(c: Array, rough: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(c[0], c[1], c[2])
	m.roughness = rough
	m.metallic_specular = 0.3
	return m


## The cane, from its butt along +z, with a knot every so often; it bends as the picture asks (_bent).
static func _tapered(long: float, r0: float, r1: float, mat: Material) -> ArrayMesh:
	var sh := ShaderMaterial.new()
	sh.shader = load("res://shaders/cane.gdshader")
	sh.set_shader_parameter("colour", (mat as StandardMaterial3D).albedo_color)
	sh.set_shader_parameter("long", long)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 24
	var ring := 6
	for i in n + 1:
		var u := float(i) / n
		for k in ring + 1:
			var a := TAU * k / ring
			var out := Vector3(cos(a), sin(a), 0.0)
			st.set_normal(out)
			st.add_vertex(out * lerpf(r0, r1, u) + Vector3(0, 0, long * u))
	for i in n:
		for k in ring:
			var a := i * (ring + 1) + k
			for v in [a, a + ring + 1, a + 1, a + 1, a + ring + 1, a + ring + 2]:
				st.add_index(v)
	st.set_material(sh)
	var mesh := st.commit()
	mesh.custom_aabb = AABB(Vector3(-1, -2, 0), Vector3(2, 3, long))
	return mesh


## A bream: a flat body, a forked tail and a fin on its back, its mouth at the middle and the tail hanging down (-y).
static func _a_fish() -> ArrayMesh:
	var F: Dictionary = RodPose.cfg.fish
	var L := float(F.long)
	var T := float(F.thick)
	var back := Color(F.back[0], F.back[1], F.back[2])
	var belly := Color(F.belly[0], F.belly[1], F.belly[2])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var high := [0.02, 0.55, 0.92, 1.0, 0.86, 0.60, 0.30, 0.16]
	var ring := 8
	for i in high.size():
		var y := -L * 0.80 * i / (high.size() - 1)
		for k in ring + 1:
			var a := TAU * k / ring
			var h := T * float(high[i])
			st.set_color(belly.lerp(back, smoothstep(-0.5, 0.6, cos(a))))
			st.add_vertex(Vector3(sin(a) * h * 0.36, y, cos(a) * h))
	for i in high.size() - 1:
		for k in ring:
			var a := i * (ring + 1) + k
			for v in [a, a + 1, a + ring + 1, a + 1, a + ring + 2, a + ring + 1]:
				st.add_index(v)
	var b := high.size() * (ring + 1)
	st.set_color(back)
	for p in [Vector3(0, -L * 0.77, 0.0), Vector3(0, -L, T * 0.85), Vector3(0, -L * 0.90, 0.0), Vector3(0, -L, -T * 0.85), Vector3(0, -L * 0.18, T * 0.75), Vector3(0, -L * 0.34, T * 1.35), Vector3(0, -L * 0.60, T * 0.70)]:
		st.add_vertex(p)
	for v in [0, 1, 2, 0, 2, 3, 4, 5, 6]:
		st.add_index(b + v)
	st.generate_normals()
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 0.28
	m.metallic_specular = 0.7
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	st.set_material(m)
	return st.commit()


## clothes: which ones he wears (GozzoNew.clothes); high: metres of his feet over the water; down: how much lower the ground is where the forked stick stands.
static func make(clothes: Vector3, high: float, down := 0.0) -> AnglerMan:
	ready()
	var s := AnglerMan.new()
	s.over = high
	s.body = s._add("Man", _man)
	for i in _looks.size():
		s.body.set_surface_override_material(i, _looks[i])
	s.body.lod_bias = float(Rowing.cfg.look.lighter.crew)
	s.body.set_instance_shader_parameter("pick", clothes)
	s.rod = s._add("Rod", _cane)
	s.line = s._add("Line", _thread)
	s.line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	s.cork = s._add("Cork", _cork)
	s.fish = s._add("Fish", _fishy)
	s.fork = Node3D.new()
	s.add_child(s.fork)
	var F: Array = RodPose.cfg.rod.fork
	for v in [Vector3.ZERO, Vector3(-0.35, 0, 0), Vector3(0.35, 0, 0)]:      # the stick and its two prongs
		var mi := MeshInstance3D.new()
		mi.mesh = _stick
		var long := float(F[1]) + 0.25 + maxf(0.0, down) if v == Vector3.ZERO else 0.13
		var b := Basis(Vector3(0, 0, 1), -v.x * 1.6)
		mi.transform = Transform3D(b.scaled_local(Vector3(1.0 if v == Vector3.ZERO else 0.7, long, 1.0 if v == Vector3.ZERO else 0.7)), Vector3(v.x * 0.16, float(F[1]) - long * 0.5 if v == Vector3.ZERO else float(F[1]) + 0.05, 0.0))
		s.fork.add_child(mi)
	s.fork.position = fork_at()
	var B: Array = RodPose.cfg.fish.basket
	var bk := PropKit.add(s, "fish_crate", Vector3(B[0], 0.0, B[1]), 20.0)
	if bk != null:
		bk.scale *= 0.8
	for small: GeometryInstance3D in s.find_children("*", "GeometryInstance3D", true, false):   # his small things: no shadow, and not drawn from where they cannot be seen
		if small != s.body and small != s.rod:
			small.visibility_range_end = float(RodPose.cfg.seen.line)
			if small == s.cork or small == s.fish or small.get_parent() == s.fork:
				small.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return s


## Does he cast a shadow? Not from far off (measured 28 Dec 2026: six men in a view from 250 m cost 4 to 5% of a frame, most of what is drawn of them there being their shadows).
func shade(on: bool) -> void:
	var how := GeometryInstance3D.SHADOW_CASTING_SETTING_ON if on else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if body.cast_shadow != how:
		body.cast_shadow = how
		rod.cast_shadow = how


func _add(name_: String, mesh: Mesh) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = name_
	mi.mesh = mesh
	add_child(mi)
	return mi


static func fork_at() -> Vector3:
	return Vector3(-0.30, 0.0, 0.15 + float(RodPose.cfg.rod.fork[0]))


## The rod as it lies on its fork while he is away: its butt on the ground.
func _laid() -> Array:
	var butt := Vector3(-0.30, 0.03, 0.15)
	return [butt, (fork_at() + Vector3(0, float(RodPose.cfg.rod.fork[1]) + 0.03, 0) - butt).normalized()]


## Draws him. row: which pose (RodPose.row_at); there: how much of him is there (0 = away, only his rod on its fork); wet: is the line in the water at all (0 = wound round the rod);
## near: is the line drawn; clock: real seconds, for the cork.
func show_as(row: float, there: float, wet: bool, near: bool, clock: float) -> void:
	var as_now := [row, there, wet, near, clock if near else 0.0]
	if as_now == _was:
		return
	_was = as_now
	body.visible = there > 0.0
	body.set_instance_shader_parameter("row", row)
	body.set_instance_shader_parameter("seen", there)
	var R: Dictionary = RodPose.cfg.rod
	var H := RodPose.at_row(row)
	var laid := _laid()
	var held := smoothstep(0.0, 1.0, there) if row >= 1.0 else 0.0
	var butt := (laid[0] as Vector3).lerp(H.butt, held)
	var d := (laid[1] as Vector3).lerp(H.dir, held).normalized()
	var x := Vector3.UP.cross(d).normalized()
	rod.transform = Transform3D(Basis(x, d.cross(x), d), butt)
	var long := float(R.long)
	var droop := lerpf(0.10, float(R.bends), float(H.bend) * held)
	rod.set_instance_shader_parameter("droop", droop)
	var up := d.cross(x)
	var tip := butt + d * long - up * droop
	line.visible = near and wet
	cork.visible = near and wet and float(H.holds) < 0.9
	fish.visible = near and int(H.fish) > 0 and held > 0.5
	if not near:
		return
	var L := maxf(float(R.line), (float(RodPose.cfg.rod.held) + 2.0 + over) * float(R.hangs))
	var idle: Vector3 = Vector3(0, 0, 0)
	var th := tip.y + over                                       # the tip over the water
	idle = Vector3(tip.x + 0.25, -over, tip.z + minf(sqrt(maxf(0.0, L * L - th * th)), 2.2))
	idle += Vector3(sin(clock * 0.31) * 0.12, sin(clock * 1.7) * 0.02, sin(clock * 0.23) * 0.10)
	var out: Vector3 = H.line
	var a := deg_to_rad(out.z)
	var end := idle.lerp(tip + Vector3(0.0, -cos(a), sin(a)) * L * out.y, clampf(out.x, 0.0, 1.0)) if held > 0.0 else idle
	if int(H.fish) == 1 and out.x < 0.5:                          # it pulls to and fro, and under
		end += Vector3(sin(clock * 5.1) * 0.22, -0.06, cos(clock * 3.7) * 0.16)
	end = end.lerp(H.left, smoothstep(0.0, 1.0, float(H.holds)))  # he has it in his hand
	var v := end - tip
	var far := maxf(0.01, v.length())
	line.transform = Transform3D(Basis.looking_at(v / far, Vector3.RIGHT).scaled_local(Vector3(1, 1, far)), (tip + end) * 0.5)
	cork.position = end if out.x < 0.5 or int(H.fish) == 0 else tip.lerp(end, 0.75)
	fish.transform = Transform3D(Basis(Vector3.UP, 1.1 + sin(clock * 6.0) * 0.4) * Basis(Vector3.RIGHT, sin(clock * 9.0) * 0.25), end)
