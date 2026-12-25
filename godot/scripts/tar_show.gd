class_name TarShow
extends RefCounted
## T3-net (25 Dec 2026): draws what scripts/tar_net.gd says: the net and its corks (tar_net.gdshader), the two poles with their lines, and the two men at the port
## rail (kit/props/bigboats/crew_play.gd, clips "net", "net_rest", "to_net", "from_net"). A few numbers a boat and frame. One for each tartana, made when it first works.

const CrewPlay := preload("res://kit/props/bigboats/crew_play.gd")
const APART := 0.5

static var file := {}
static var _cord: ShaderMaterial
static var _wood: StandardMaterial3D
static var _rope: StandardMaterial3D
static var _stick: CylinderMesh

var boat: Node3D
var net: MeshInstance3D
var men := []                            # [after, fore]
var stands := []                         # for each man: [at the rail, where he belongs]
var poles := []
var lines := []                          # from the poles' ends to the wings
var catch: TarCatch                      # the fish, the water off the net, the rings
var ropes := []                          # through the men's hands while they run the poles out and in
var far := 0.0                           # metres to the eye (SailingBoat): the poles keep a least width on the screen
var _seen_cut := 99.0
var _men_at := [null, null]              # the pose each man was last drawn in
var _rig := {}
var _from := [null, null]                # the pose each man had at tiller or ropes as he left: [rows, part]


static func ready() -> void:
	if not file.is_empty():
		return
	TarNet.ready()
	file = (load("res://kit/props/bigboats/tar_net.res") as Resource).get_meta("net")
	var L: Dictionary = TarNet.cfg.look
	_cord = ShaderMaterial.new()
	_cord.shader = load("res://shaders/tar_net.gdshader")
	_cord.render_priority = 1
	_cord.set_shader_parameter("places", file.places)
	for k in ["cord", "cork"]:
		_cord.set_shader_parameter(k, Color(L[k][0], L[k][1], L[k][2]))
	_cord.set_shader_parameter("cork_size", Vector2(L.cork_size[0], L.cork_size[1]))
	for k in ["cord_wide", "meshes", "deep", "patch"]:
		_cord.set_shader_parameter(k, float(L[k]))
	_wood = StandardMaterial3D.new()
	_wood.albedo_color = Color(L.pole[0], L.pole[1], L.pole[2])
	_wood.roughness = 0.8
	_rope = StandardMaterial3D.new()
	_rope.albedo_color = Color(L.rope[0], L.rope[1], L.rope[2])
	_rope.roughness = 0.95
	TarCatch.ready(file)
	_stick = CylinderMesh.new()
	_stick.top_radius = 1.0
	_stick.bottom_radius = 1.0
	_stick.height = 1.0
	_stick.radial_segments = 8
	_stick.rings = 1


## who: the two men's clothes, [after, fore].
func _init(node: Node3D, who: Array) -> void:
	ready()
	boat = node
	_rig = JSON.parse_string(FileAccess.get_file_as_string("res://data/big_boats.json")).tartana.rig
	net = MeshInstance3D.new()
	net.mesh = file.mesh
	net.material_override = _cord
	net.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_add(net)
	for k in 2:
		var m := CrewPlay.man(who[k])
		var at := CrewPlay.station("tartana", "net") * Transform3D(Basis.IDENTITY, Vector3(APART if k == 0 else -APART, 0, 0))
		if absf(at.origin.z - float(file.men[k])) > 0.1:                         # (which way along the boat the station's x runs)
			at = CrewPlay.station("tartana", "net") * Transform3D(Basis.IDENTITY, Vector3(-APART if k == 0 else APART, 0, 0))
		stands.append([at, CrewPlay.station("tartana", ["tiller", "rope"][k])])
		m.transform = at
		m.custom_aabb = AABB(Vector3(-2.2, -0.6, -3.6), Vector3(4.4, 3.2, 7.4))   # he walks 3 m away from where he belongs
		men.append(m)
		_add(m)
		for e in [[poles, _wood], [lines, _rope], [ropes, _rope]]:
			var s := MeshInstance3D.new()
			s.mesh = _stick
			s.material_override = e[1]
			e[0].append(s)
			_add(s)
	catch = TarCatch.new(boat, _add)
	show(TarNet.NONE)


func _add(m: MeshInstance3D) -> void:
	m.set_meta("not_hull", true)
	m.visibility_range_end = float(TarNet.cfg.look.seen)
	boat.add_child(m)


static func _between(s: MeshInstance3D, a: Vector3, b: Vector3, r: float) -> void:
	var d := b - a
	var y := d.normalized()
	var x := y.cross(Vector3.RIGHT if absf(y.x) < 0.9 else Vector3.UP).normalized()
	s.transform = Transform3D(Basis(x * r, d, x.cross(y) * r), (a + b) * 0.5)


## Between two casts: only the net, lying on the deck, `after` a haul or before one.
func rest(on: bool, after: bool) -> void:
	for m: MeshInstance3D in men + poles + lines + ropes:
		m.visible = false
	net.visible = on
	if on:
		net.set_instance_shader_parameter(&"moment", float(file.clock.last) * float(file.fps) if after else 0.0)


## The pose the men have at tiller and ropes as they leave them (SailingBoat's own two figures).
func leave(helmsman: MeshInstance3D, hand: MeshInstance3D) -> void:
	for k in 2:
		var m: MeshInstance3D = [helmsman, hand][k]
		var r = m.get_instance_shader_parameter(&"rows") if m != null and m.visible else null
		_from[k] = CrewPlay._two(r, m.get_instance_shader_parameter(&"part")) if r is Vector4 else null


## Man k at `t`: where he is and what he does. cut: seconds since a piece was left out: he goes over from the pose he was in.
func _man(k: int, t: float, cut := 99.0) -> void:
	var w := TarNet.man(k, t)
	var B: Dictionary = CrewPlay.crew().boats.tartana
	var walks: bool = B.get("ways", {}).has(w[0])
	var his: Transform3D = stands[k][1 if walks or w[0] == "tiller" or w[0] == "rope" else 0]
	if (men[k] as MeshInstance3D).transform != his:
		men[k].transform = his
	if w[0] == "tiller":
		CrewPlay.steer(men[k], 0.0, 0.0, 0.0)
		_men_at[k] = null
		return
	var M := CrewPlay.moment(B.ways[w[0]] if walks else B.clips["rest" if w[0] == "rope" else w[0]], float(w[1]))
	if w[0] == TarNet.WAYS[k][0] and _from[k] != null and float(w[1]) < CrewPlay.BLEND:      # out of what he was doing
		var b := CrewPlay._two(M[0], M[1])
		var a: Array = _from[k]
		var u := 1.0 - smoothstep(0.0, 1.0, float(w[1]) / CrewPlay.BLEND)
		M = [Vector4(a[0], a[1], b[0], b[1]), Vector4(a[2] * u, a[3] * u, b[2] * (1.0 - u), b[3] * (1.0 - u))]
	elif cut < CrewPlay.BLEND and _men_at[k] != null:
		var b := CrewPlay._two(M[0], M[1])
		var a: Array = _men_at[k]
		var u := 1.0 - smoothstep(0.0, 1.0, cut / CrewPlay.BLEND)
		M = [Vector4(a[0], a[1], b[0], b[1]), Vector4(a[2] * u, a[3] * u, b[2] * (1.0 - u), b[3] * (1.0 - u))]
	else:
		_men_at[k] = CrewPlay._two(M[0], M[1])
	CrewPlay.set_moment(men[k], M[0], M[1])


## Where pole k is at `t` and where the wing's end is that its line is tied to: [butt, end, wing's end].
func _gear(k: int, t: float) -> Array:
	var f := clampf(t, 0.0, float(file.clock.last)) * float(file.fps)
	var i := clampi(int(f), 0, int(file.moments) - 2)
	var P := TarNet.pole(k, t, _rig.poles)
	P.append((file.ends[i * 2 + k] as Vector3).lerp(file.ends[i * 2 + 2 + k], clampf(f - i, 0.0, 1.0)))
	return P


## The boat as it is at `t` of the movement (TarNet.at). cut: seconds since a piece was left out (from second `was` on): the old net fades, the new one comes, the poles run over.
func show(t: float, cut := 99.0, was := 0.0) -> void:
	var up := t > TarNet.NONE
	for m: MeshInstance3D in [net] + men + poles + lines + ropes:
		m.visible = up
	if not up:
		return
	var takes := float(TarNet.cfg.look.fades)
	var goes := cut < takes * 0.5
	net.set_instance_shader_parameter(&"moment", clampf(was if goes else t, 0.0, float(file.clock.last)) * float(file.fps))
	if cut < takes or _seen_cut < takes:
		net.set_instance_shader_parameter(&"faint", 1.0 - absf(1.0 - 2.0 * clampf(cut / takes, 0.0, 1.0)) if cut < takes else 0.0)
	_seen_cut = cut
	var L: Array = CrewPlay.crew().boats.tartana.net.line
	for k in 2:
		var P := _gear(k, t)
		if cut < takes:
			var O := _gear(k, was)
			for j in 3:
				P[j] = (O[j] as Vector3).lerp(P[j], smoothstep(0.0, takes, cut))
		_between(poles[k], P[0], P[1], maxf(float(_rig.poles.thick), far * float(TarNet.cfg.look.least)))
		_between(lines[k], P[1], P[2], maxf(0.014, far * float(TarNet.cfg.look.least) * 0.4))
		_man(k, t, cut)
		var u := t - (float(file.clock.late) if k == 0 else 0.0)
		var c: Dictionary = file.clock                          # the thin rope through his hands
		var pulls: bool = (u > float(c.out) - 0.3 and u < float(c.drift) + 0.3) or (u > float(c.back) - 0.3 and u < float(c.haul) - 0.3)
		ropes[k].visible = pulls
		if pulls:
			var X: Transform3D = men[k].transform
			_between(ropes[k], X * Vector3(L[0][0], L[0][1], L[0][2]), X * Vector3(L[1][0], L[1][1], L[1][2]), 0.018)


## Once the sea has lifted the boats: how the water lies where the net is, in the boat's own frame (the net is drawn on it, tar_net.gdshader).
func ride(sea: Sea) -> void:
	var t := boat.transform
	var back := t.affine_inverse()
	var h := []
	for d: Vector2 in [Vector2(1.5, 0), Vector2(7.0, 0), Vector2(4.2, 4.0), Vector2(4.2, -4.0)]:
		var g := t * Vector3(d.x, 0.0, d.y)
		h.append((back * Vector3(g.x, sea.height_at(Vector2(g.x, g.z)), g.z)).y)
	var w := Vector3(0.0, (h[1] - h[0]) / 5.5, (h[2] - h[3]) / 8.0)
	w.x = (h[0] + h[1] + h[2] + h[3]) / 4.0 - w.y * 4.225
	catch.ride(w)
	net.set_instance_shader_parameter(&"water", w)
