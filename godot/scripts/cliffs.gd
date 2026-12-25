class_name Cliffs
extends Node3D
## C2 (stone and quay run): one island's skin of broken rock, with fallen stones at its foot and shrubs on its ledges. Drawing only.
## The skin is made beforehand (tools/bake_cliffs.gd -> kit/cliffs/<island>.res); the numbers are in data/cliff_look.json rock.

static var mat: ShaderMaterial
var cover: GroundCover
var _in := Node3D.new()                # everything drawn: shown or not by the switch (the node itself is hidden while an island is uncharted)
var _many := []                        # [MultiMesh, its transforms, their places]


static func on() -> bool:
	return TerraceLook.on()


static func R() -> Dictionary:
	TerraceLook.ready()
	return TerraceLook.cfg.rock


## Load the skin of an island (nothing if there is none for it).
func build(isle: String, cover_: GroundCover, ground: ShaderMaterial) -> void:
	cover = cover_
	name = "Cliffs_" + isle
	add_child(_in)
	var file := "res://kit/cliffs/%s.res" % isle
	if not ResourceLoader.exists(file):
		return
	var skin: Dictionary = (load(file) as Resource).get_meta("skin")
	if mat == null:
		mat = ShaderMaterial.new()
		mat.shader = load("res://shaders/cliff_skin.gdshader")
		mat.set_shader_parameter("noise_tex", load("res://textures/noise.png"))
		look(mat)
	for m in skin.tiles:
		var mi := MeshInstance3D.new()
		mi.mesh = m
		mi.material_override = mat
		mi.visibility_range_end = float(R().range_m)
		_in.add_child(mi)
	_scatter(skin.ledge, "shrub")
	_scatter(skin.foot, "stone")
	follow(ground)


func _scatter(at: PackedVector3Array, what: String) -> void:
	if at.is_empty() or cover == null:
		return
	var C: Dictionary = R()[what]
	var meshes: Array = cover._meshes["bush_new" if what == "shrub" else "stone"]
	var lists := {}
	for p in at:
		var rng := RandomNumberGenerator.new()
		rng.seed = hash([int(roundf(p.x * 10.0)), int(roundf(p.z * 10.0)), what])
		for k in rng.randi_range(int(C.each[0]), int(C.each[1])):
			var s := lerpf(float(C.size[0]), float(C.size[1]), pow(rng.randf(), 1.8))
			var q := p
			if k > 0:
				q += Vector3(rng.randf_range(-1.0, 1.0), 0.0, rng.randf_range(-1.0, 1.0)) * float(C.spread)
				q.y = PlotField.height_raw(q.x, q.z)
			var cell := Vector3i(0, floori(q.x / 64.0), floori(q.z / 64.0))
			if not lists.has(cell):
				lists[cell] = []
			lists[cell].append(Transform3D(Basis.from_euler(Vector3(0, rng.randf() * TAU, 0)).scaled(Vector3.ONE * s), q - Vector3(0, s * float(C.sink), 0)))
	for cell in lists:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = meshes[cell.x]
		mm.instance_count = lists[cell].size()
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = cover._mat if what == "shrub" else _stone()
		mi.visibility_range_end = float(C.range_m)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if bool(C.shadow) else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_in.add_child(mi)
		_many.append([mm, lists[cell]])


static var _smat: ShaderMaterial
func _stone() -> ShaderMaterial:
	if _smat == null:
		_smat = cover._stone_mat.duplicate()
		var c: Array = R().stone.colour
		_smat.set_shader_parameter("colour", Color(c[0], c[1], c[2]))
	return _smat


## The rock's colours, for the skin and for the ground (shaders/cliff_rock.gdshaderinc).
static func look(m: ShaderMaterial) -> void:
	var L: Dictionary = R().look
	m.set_shader_parameter("cliff_tex", load("res://textures/rock_face_03_c.jpg"))
	m.set_shader_parameter("cliff_nrm", load("res://textures/rock_face_03_n.jpg"))
	for k in ["pale", "dark", "warm", "grass"]:
		m.set_shader_parameter("cliff_" + k, Vector3(L[k][0], L[k][1], L[k][2]))
	for k in ["warm_by", "crack", "detail", "bump"]:
		m.set_shader_parameter("cliff_" + k, float(L[k]))
	for k in ["grass_from", "facet"]:
		m.set_shader_parameter(k, float(L[k]))


## Take over what the ground knows (trodden places, dug-out yards), and hide what stands where the town now is.
func follow(ground: ShaderMaterial) -> void:
	_in.visible = on()
	if mat == null or ground == null:
		return
	for k in ["wear_tex", "wear_rect", "cut_tex", "cut_rect", "isle_n", "isle_home", "isle_box", "isle_shift", "wet_height", "wet_dark", "far_from", "far_to", "rock_fill_other"]:
		var v = ground.get_shader_parameter(k)
		if v != null:
			mat.set_shader_parameter(k, v)
	for b in _many:
		for i in b[1].size():
			var t: Transform3D = b[1][i]
			var built := cover != null and cover.wear_at(Vector2(t.origin.x, t.origin.z)) > 0.12
			(b[0] as MultiMesh).set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), Vector3(0, -50, 0)) if built else t)
