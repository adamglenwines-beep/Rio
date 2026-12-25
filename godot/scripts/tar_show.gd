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
var poles := []
var lines := []                          # from the poles' ends to the wings
var ropes := []                          # through the men's hands while they run the poles out and in
var _rig := {}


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
	for k in ["cord_wide", "meshes", "deep"]:
		_cord.set_shader_parameter(k, float(L[k]))
	_wood = StandardMaterial3D.new()
	_wood.albedo_color = Color(L.pole[0], L.pole[1], L.pole[2])
	_wood.roughness = 0.8
	_rope = StandardMaterial3D.new()
	_rope.albedo_color = Color(L.rope[0], L.rope[1], L.rope[2])
	_rope.roughness = 0.95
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
		m.transform = CrewPlay.station("tartana", "net") * Transform3D(Basis.IDENTITY, Vector3(APART if k == 0 else -APART, 0, 0))
		if absf(m.transform.origin.z - float(file.men[k])) > 0.1:                # (which way along the boat the station's x runs)
			m.transform = CrewPlay.station("tartana", "net") * Transform3D(Basis.IDENTITY, Vector3(-APART if k == 0 else APART, 0, 0))
		men.append(m)
		_add(m)
		for e in [[poles, _wood], [lines, _rope], [ropes, _rope]]:
			var s := MeshInstance3D.new()
			s.mesh = _stick
			s.material_override = e[1]
			e[0].append(s)
			_add(s)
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


## The boat as it is at `t` of the movement (TarNet.at).
func show(t: float) -> void:
	var up := t > TarNet.NONE
	for m: MeshInstance3D in [net] + men + poles + lines + ropes:
		m.visible = up
	if not up:
		return
	var f := clampf(t, 0.0, float(file.clock.last)) * float(file.fps)
	net.set_instance_shader_parameter(&"moment", f)
	var i := clampi(int(f), 0, int(file.moments) - 2)
	var clips: Dictionary = CrewPlay.crew().boats.tartana.clips
	var L: Array = CrewPlay.crew().boats.tartana.net.line
	for k in 2:
		var P := TarNet.pole(k, t, _rig.poles)
		_between(poles[k], P[0], P[1], float(_rig.poles.thick))
		var e: Vector3 = (file.ends[i * 2 + k] as Vector3).lerp(file.ends[i * 2 + 2 + k], clampf(f - i, 0.0, 1.0))
		_between(lines[k], P[1], e, 0.014)
		var w := TarNet.man(k, t)
		var M := CrewPlay.moment(clips[w[0]], float(w[1]))
		CrewPlay.set_moment(men[k], M[0], M[1])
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
	net.set_instance_shader_parameter(&"water", w)
