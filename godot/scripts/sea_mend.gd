class_name SeaMend
extends RefCounted
## V12 (25 Dec 2026): the repairs of the sea: round glints only where the sun falls, darker sand, broken rock in place of dark blobs on the sea floor, and a
## softer mirror of the sky (data/water.json -> mend; Test tools "Sea: repairs"; --oldsea). Both looks are one file, shaders/water.gdshader: the old one is
## the same text with OLD_SEA set, made here the first time it is asked for. Drawing only.

const FILE := "res://shaders/water.gdshader"
static var _made := {}                                       # the other ways of reading it, made when first asked for


static func on() -> bool:
	return StoneRun.on("sea_mend")


## Which words are set in the shader's text: OLD_SEA = the sea before V12 (and then with the floor it had), OLD_FLOOR = the floor at Cala before V12b.
static func words() -> Array:
	return [] if SeaBeds.on() else (["OLD_FLOOR"] if on() else ["OLD_SEA", "OLD_FLOOR"])


static func shader() -> Shader:
	var w := words()
	if w.is_empty():
		return load(FILE)
	var key := "+".join(w)
	if not _made.has(key):
		var sh := Shader.new()
		sh.code = (load(FILE) as Shader).code.replace("shader_type spatial;", "shader_type spatial;\n#define " + "\n#define ".join(w))
		_made[key] = sh
	return _made[key]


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
