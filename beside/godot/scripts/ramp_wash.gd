class_name RampWash
extends RefCounted
## R1 (stone and quay run): the sea washing up a boat ramp and draining back: a sheet laid over the ramp's stones, drawn by
## shaders/ramp_wash.gdshader on the sea's own clock (water.json waves.break_period). Looks only. Numbers: harbour.json slipway.wash.

static var _mats := {}                      # how calm the water is there -> its material


static func on() -> bool:
	return bool(PlotField.harbour_cfg().slipway.get("wash", {}).get("on", false)) and not PlotField.flag("--norampwash")


## `root` runs out to sea along its own +Z from the ramp's top at height `deck`; `slope` = metres down per metre out.
static func add(root: Node3D, deck: float, slope: float, length: float, calm: String) -> void:
	if not on():
		return
	var C: Dictionary = PlotField.harbour_cfg().slipway.wash
	var z0 := deck / slope                                     # where the still water meets it
	var long := sqrt(1.0 + slope * slope)                       # metres along it for a metre out
	var top := maxf(0.2, z0 - (float(C.reach) * 1.6 + 0.3) / long)
	var bot := minf(length - 0.05, z0 + float(C.under))
	var hw := float(C.half)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_custom_format(0, SurfaceTool.CUSTOM_R_FLOAT)
	var up := Vector3(0, 1, slope).normalized()
	for e in [[-hw, top], [hw, top], [hw, bot], [-hw, top], [hw, bot], [-hw, bot]]:
		st.set_normal(up)
		st.set_uv(Vector2(e[0], (z0 - float(e[1])) * long))
		st.set_custom(0, Color(z0, 0, 0))
		st.add_vertex(Vector3(e[0], deck - float(e[1]) * slope + float(C.lift), e[1]))
	var mi := MeshInstance3D.new()
	mi.name = "RampWash"
	mi.mesh = st.commit()
	mi.material_override = _mat(calm)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = float(C.seen)
	root.add_child(mi)


static func _mat(calm: String) -> ShaderMaterial:
	if BoatRamp.on():                                           # Y6: over the new ramp's darker stones the water is clearer
		calm += "+"
	if not _mats.has(calm):
		var C: Dictionary = PlotField.harbour_cfg().slipway.wash
		if calm.ends_with("+"):
			BoatRamp.ready()
			C = C.merged(BoatRamp.cfg.wash, true)
		var w: Dictionary = (JSON.parse_string(FileAccess.get_file_as_string("res://data/water.json")) as Dictionary).waves
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/ramp_wash.gdshader")
		m.set_shader_parameter("noise_tex", load("res://textures/noise.png"))
		m.set_shader_parameter("lace_tex", load(str(C.lace)))
		m.set_shader_parameter("period", float(w.break_period))
		m.set_shader_parameter("reach", float(C.reach) * float(C.calm.get(calm.trim_suffix("+"), 1.0)))
		for k in ["least", "up_share", "dry", "wet_dark", "water_alpha", "foam_amount", "foam_wide"]:
			m.set_shader_parameter(k, float(C[k]))
		m.set_shader_parameter("water", Color(C.water[0], C.water[1], C.water[2]))
		_mats[calm] = m
	return _mats[calm]
