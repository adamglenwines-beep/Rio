class_name SeaMend
extends RefCounted
## V12 (25 Dec 2026): the repairs of the sea: round glints only where the sun falls, darker sand, broken rock in place of dark blobs on the sea floor, and a
## softer mirror of the sky (data/water.json -> mend; Test tools "Sea: repairs"; --oldsea). Both looks are one file, shaders/water.gdshader: the old one is
## the same text with OLD_SEA set, made here the first time it is asked for. Drawing only.

const FILE := "res://shaders/water.gdshader"
static var _old: Shader


static func on() -> bool:
	return StoneRun.on("sea_mend")


static func shader() -> Shader:
	if on():
		return load(FILE)
	if _old == null:
		_old = Shader.new()
		_old.code = (load(FILE) as Shader).code.replace("shader_type spatial;", "shader_type spatial;\n#define OLD_SEA")
	return _old


## The numbers of data/water.json -> mend, each as mend_<name>.
static func numbers(m: ShaderMaterial, water: Dictionary) -> void:
	var d: Dictionary = water.get("mend", {})
	for key in d:
		var v = d[key]
		if str(key).begins_with("_"):
			continue
		if v is Array and v.size() == 3:
			m.set_shader_parameter("mend_" + key, Color(v[0], v[1], v[2]))
		elif v is Array:
			m.set_shader_parameter("mend_" + key, Vector2(v[0], v[1]))
		else:
			m.set_shader_parameter("mend_" + key, float(v))
