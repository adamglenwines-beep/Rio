class_name RedFlags
extends Node3D
## ROUGH1: a red flag at every dock, pier head and boat ramp from noon before a rough day until that day is over. Drawing only; which days: rough_sea.gd. Sizes: data/rough_sea.json "flag".

var field
var _poles: MultiMeshInstance3D
var _cloths: MultiMeshInstance3D
var _next := 0.0
var _for := []


func _init(f = null) -> void:
	field = f
	name = "RedFlags"


func _process(delta: float) -> void:
	_next -= delta
	if _next > 0.0:                                            # (what stands, and the hour, change slowly)
		return
	_next = 0.5
	look()


func look() -> void:
	RoughSea.ready()
	var now := spots() if field.land == "island" and RoughSea.seen(field.day_phase()) != "" else []
	if now == _for:
		return
	_for = now
	if _poles == null and not now.is_empty():
		_make()
	if _poles == null:
		return
	visible = not now.is_empty()
	var w := Wind.way()
	var turn := Basis(Vector3.UP, atan2(-w.y, w.x))              # the cloth's own x runs down the wind
	for m: MultiMeshInstance3D in [_poles, _cloths]:
		m.multimesh.instance_count = now.size()
		for i in now.size():
			m.multimesh.set_instance_transform(i, Transform3D(turn, now[i]))


## Where they stand: at the corner of a head, out of the way of who walks there; on a boat ramp at its top.
func spots() -> Array:
	var F: Dictionary = RoughSea.cfg.flag
	var deck := float(field.harbour_cfg().deck_above_water)
	var out := []
	for s in field.services:
		var kind := str(s.kind)
		if s.has("site") or not kind in ["dock", "pier", "slipway"]:
			continue
		var p: Vector2 = s.at
		var d: Vector2 = (s.get("dir", Vector2(1, 0)) as Vector2).normalized()
		if kind == "slipway":
			p += d * float(F.edge) + d.orthogonal() * (BoatRamp.half() - float(F.edge))
		else:
			var L := Piers.line_of(s, field.dock_length() - Piers.head())
			p += d * (float(L.len) - float(F.edge)) + d.orthogonal() * (float(Piers.cfg.head_width) * 0.5 - float(F.edge))
		var g: Vector3 = field._g3(p, 0.0)
		out.append(Vector3(g.x, deck if kind != "slipway" else maxf(deck, float(field.height(p.x, p.y))), g.z))
	return out


func _make() -> void:
	var F: Dictionary = RoughSea.cfg.flag
	var pole := CylinderMesh.new()
	pole.top_radius = float(F.pole[1]) * 0.7
	pole.bottom_radius = float(F.pole[1])
	pole.height = float(F.pole[0])
	pole.radial_segments = 6
	pole.rings = 1
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(F.wood[0], F.wood[1], F.wood[2])
	wood.roughness = 0.9
	_poles = _many(_moved(pole, Vector3(0.0, float(F.pole[0]) * 0.5, 0.0)), wood)
	var wide := float(F.cloth[0])
	var high := float(F.cloth[1])
	var cloth := PlaneMesh.new()
	cloth.orientation = PlaneMesh.FACE_Z
	cloth.size = Vector2(wide, high)
	cloth.subdivide_width = 11
	cloth.subdivide_depth = 2
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/red_flag.gdshader")
	mat.set_shader_parameter("cloth", Color(F.colour[0], F.colour[1], F.colour[2]))
	mat.set_shader_parameter("wide", wide)
	_cloths = _many(_moved(cloth, Vector3(wide * 0.5, float(F.pole[0]) - high * 0.5 - 0.08, 0.0)), mat)


static func _moved(m: Mesh, by: Vector3) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.append_from(m, 0, Transform3D(Basis(), by))
	return st.commit()


func _many(mesh: Mesh, mat: Material) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.material_override = mat
	n.extra_cull_margin = 1.0
	add_child(n)
	return n
