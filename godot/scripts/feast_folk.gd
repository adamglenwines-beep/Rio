class_name FeastFolk
extends Node3D
## FEAST2 (30 Dec 2026; claude/the-feast.md): the people of the evening of lights on the water while they stand at the water: they look about, bend down to set a light, sit on the quay's edge. Feast says what each of
## them does (Feast.how); this draws it: one MultiMesh for the men and one for the women, near (and its shadow) and far, with the townspeople's own figures and clothes. Read in when such a day begins, gone the next morning.

const RES := "res://kit/people/evening.res"
const ROW := ["man", "woman"]
var at := {}                           # a posture's name -> its number
var hands := {}                        # "man" / "woman" -> where the right hand is in each posture
var _mm: Array[MultiMesh] = []         # man near, man shadow, man far, woman near ..
var _mi: Array[MultiMeshInstance3D] = []
var _n := PackedInt32Array()


static func soon() -> void:
	ResourceLoader.load_threaded_request(RES)


## Is it read in? (Then it is made for `many` people.)
func made(M: MoversView, many: int) -> bool:
	if _mm.is_empty():
		if ResourceLoader.load_threaded_get_status(RES) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			return false
		_make(M, (ResourceLoader.load_threaded_get(RES) if ResourceLoader.load_threaded_get_status(RES) == ResourceLoader.THREAD_LOAD_LOADED else load(RES)) as Resource)
	if _mm[0].instance_count < many:
		for m in _mm:
			m.instance_count = many
			m.visible_instance_count = 0
	return true


func _make(M: MoversView, r: Resource) -> void:
	var E: Dictionary = r.get_meta("evening")
	for i in (E["keys"] as PackedStringArray).size():
		at[E["keys"][i]] = i
	for kind: String in ROW:
		hands[kind] = E[kind].hand
		var looks := {}
		for level in ["frames", "far"]:
			var m := ShaderMaterial.new()
			m.shader = load("res://shaders/evening_people.gdshader")
			m.set_shader_parameter("colour", load("res://kit/people/%s_c.webp" % kind))
			m.set_shader_parameter("bumps", load("res://kit/people/%s_n.webp" % kind))
			m.set_shader_parameter("woman", kind == "woman")
			m.set_shader_parameter("flame", Color(Feast.cfg.look.flame[0], Feast.cfg.look.flame[1], Feast.cfg.look.flame[2]))
			m.set_shader_parameter("places", ImageTexture.create_from_image(E[kind][level][0]))
			m.set_shader_parameter("turns", ImageTexture.create_from_image(E[kind][level][1]))
			m.set_shader_parameter("rows", int(E[kind][level][2]))
			looks[level] = m
		for k in 3:
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.use_colors = true
			mm.use_custom_data = true
			mm.mesh = M.walkers[kind if k == 0 else kind + "_far"].frames[-1]
			var mi := MultiMeshInstance3D.new()
			mi.name = "%s_%s" % [kind, ["near", "shade", "far"][k]]
			mi.multimesh = mm
			mi.material_override = looks["frames" if k == 0 else "far"]
			mi.cast_shadow = [GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY, GeometryInstance3D.SHADOW_CASTING_SETTING_ON][k]
			add_child(mi)
			_mm.append(mm)
			_mi.append(mi)
	_n.resize(_mm.size())


func begin() -> void:
	_n.fill(0)


## One of them: from this posture to that one, and how far. warm: how much of the light on the water falls on them.
func put(kind: String, where: Transform3D, look: Color, from: int, to: int, on: float, far: bool, warm := 0.0) -> void:
	var i := 0 if kind == "man" else 3
	for k: int in [2] if far else [0, 1]:
		var n := _n[i + k]
		var m := _mm[i + k]
		if n >= m.instance_count:
			return
		m.set_instance_transform(n, where)
		m.set_instance_color(n, Color(from, to, on, warm))
		m.set_instance_custom_data(n, look)
		_n[i + k] = n + 1


func done() -> void:
	for i in _mm.size():
		_mi[i].visible = _n[i] > 0
		_mm[i].visible_instance_count = _n[i]


## Where their right hand is, on their own body.
func hand(kind: String, from: int, to: int, on: float) -> Vector3:
	return (hands[kind][from] as Vector3).lerp(hands[kind][to], on)
