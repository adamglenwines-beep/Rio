class_name Weathering
extends RefCounted
## L2 (stone and quay run): weathered plaster on placed buildings, the chapel first. Drawing only; numbers in data/hill_look.json
## plaster. The switch works through a shader setting shared by every wall (wall_broken), so nothing is built again for it.

static var _mats := {}
static var _own := {}                                          # the same shader for a building that keeps its own paint, by how light falls on it


## The weathered copy of a building's plaster, or the plain material where this building or surface has none.
static func material(id: String, slot: String, m: StandardMaterial3D) -> Material:
	HillGrass.ready()
	var P: Dictionary = HillGrass.cfg.plaster
	if not (P.buildings as Dictionary).has(id) or not slot.contains("Plaster"):
		return m
	var key := "%s|%s|%s" % [id, slot, m.albedo_color.to_html()]
	if _mats.has(key):
		return _mats[key]
	var w := ShaderMaterial.new()
	w.resource_name = slot
	w.shader = load("res://shaders/weathered_plaster.gdshader")
	w.set_shader_parameter("albedo", m.albedo_color)
	w.set_shader_parameter("col_tex", m.albedo_texture)
	w.set_shader_parameter("nrm_tex", m.normal_texture)
	w.set_shader_parameter("rgh_tex", m.roughness_texture)
	w.set_shader_parameter("noise_tex", load("res://textures/noise.png"))
	w.set_shader_parameter("stone_tex", load("res://textures/level1_wall_a_c.webp"))
	for k in ["stone_tint", "under_col", "grime"]:
		w.set_shader_parameter(k, Vector3(P[k][0], P[k][1], P[k][2]))
	var B: Dictionary = P.buildings[id]
	if bool(B.get("only_brush", false)):                       # BRUSH1: no stains, no fallen plaster: the model's own paint as it was, and brush marks
		w.set_shader_parameter("bump_k", m.normal_scale)
		w.set_shader_parameter("rough_k", m.roughness)
		var way := "diffuse_burley, cull_disabled" if m.cull_mode == BaseMaterial3D.CULL_DISABLED else "diffuse_burley"      # light falls on it as on the engine's own material
		if not _own.has(way):
			_own[way] = Shader.new()
			_own[way].code = w.shader.code.replace("shader_type spatial;", "shader_type spatial;\nrender_mode %s;" % way)
		w.shader = _own[way]
	for k in ["eave", "rise", "half_w", "stain", "foot_k", "faint", "gone"]:
		w.set_shader_parameter(k, float(B.get(k, P.usual[k])))
	Brush.paint(w, hash(id), float(Brush.settings().placed.wear))      # BRUSH1
	_mats[key] = w
	return w
