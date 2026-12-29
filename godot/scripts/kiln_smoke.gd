class_name KilnSmoke
extends Node3D
## Smoke from a kiln's chimney and a glow in its stoking mouth, shown only while the kiln burns
## (drawing only; lime.gd decides whether it burned). Numbers: data/smoke.json.
##
## The look is the one discussed on 8 Dec 2026 for chimneys and the lime kiln: toon-style puffs,
## not volumetric fog. Each puff is a camera-facing quad with a round, ragged shape; the real sun and
## moon light it in two steps (light and shade, plus a cool shadow colour), it starts dark (wood smoke
## at the fire) and pales as it climbs, grows, drifts with the wind, and its ragged edge eats it away
## as it ages. CPUParticles3D, so the browser build draws it too.

static var cfg := {}
static var _mat: ShaderMaterial
static var _ember_mat: StandardMaterial3D

var puffs: CPUParticles3D
var embers: Node3D
var glow: OmniLight3D
var working := false
var _t := 0.0
var _full := 0                          # so many frames at full speed first: a plume that was there before is worked out in the first of them
var _airs := 0.0                        # how many seconds the last puffs still have to go after it was let out


static func ready() -> void:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/smoke.json"))


static func _v(a: Array) -> Vector3:
	return Vector3(float(a[0]), float(a[1]), float(a[2]))


static func _c(a: Array) -> Color:
	return Color(float(a[0]), float(a[1]), float(a[2]))


static var _shader_: Shader

static func _shader() -> Shader:
	if _shader_ != null:
		return _shader_
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, specular_disabled, shadows_disabled;

uniform vec3 young : source_color = vec3(0.3);
uniform vec3 old : source_color = vec3(0.86);
uniform vec3 shadow_tint : source_color = vec3(0.62, 0.66, 0.8);
uniform float opacity = 0.85;
uniform float band_hi = 0.55;
uniform float band_lo = 0.12;

varying float age;
varying float seed;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0)), f.x), f.y);
}

void vertex() {
	// face the camera, keep the particle's size (as Godot's own particle billboard does)
	mat4 bb = mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	float s = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * bb * mat4(vec4(s, 0.0, 0.0, 0.0), vec4(0.0, s, 0.0, 0.0), vec4(0.0, 0.0, s, 0.0), vec4(0.0, 0.0, 0.0, 1.0));
	MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
	age = 1.0 - COLOR.a;              // the colour ramp runs alpha from 1 (new) to 0 (gone)
	seed = INSTANCE_CUSTOM.x;         // the particle's random turn: a steady number per puff
}

void fragment() {
	float ang = seed;
	vec2 q = UV * 2.0 - 1.0;
	q = mat2(vec2(cos(ang), sin(ang)), vec2(-sin(ang), cos(ang))) * q;
	vec2 o = vec2(seed * 3.1, seed * 1.7);
	// a cluster of three round lumps makes one cauliflower puff
	float d = length(q);
	d = min(d, length(q - vec2(0.32, 0.22)) + 0.18);
	d = min(d, length(q + vec2(0.30, -0.12)) + 0.22);
	float n = vnoise(q * 3.0 + o) * 0.6 + vnoise(q * 7.0 - o) * 0.4;
	float shape = 1.0 - d - (n - 0.5) * 0.45;
	float cut = mix(0.08, 0.62, pow(age, 1.3));
	float w = fwidth(shape) * 1.5 + 0.01;
	float a = smoothstep(cut, cut + w, shape);
	if (a < 0.01) {
		discard;
	}
	ALPHA = a * opacity * smoothstep(0.0, 0.06, age);
	ALBEDO = mix(young, old, smoothstep(0.0, 0.35, age));
	// a round normal, so the sun lights one side of each puff
	vec2 nq = UV * 2.0 - 1.0;
	NORMAL = normalize(vec3(nq.x, -nq.y, sqrt(max(0.0, 1.0 - dot(nq, nq)) ) + 0.35));
	ROUGHNESS = 1.0;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float b = ndl > band_hi ? 1.0 : (ndl > band_lo ? 0.72 : 0.42);
	vec3 tint = mix(shadow_tint, vec3(1.0), b);
	DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * b * tint / 3.14159;
}
"""
	sh.set_meta("made_by", ["kiln_smoke", "_shader"])           # (FIRST1: how the list of data/first_draw.json gets one)
	_shader_ = sh
	return sh


static func _material(K: Dictionary) -> ShaderMaterial:
	if _mat:
		return _mat
	var sh := _shader()
	_mat = ShaderMaterial.new()
	_mat.shader = sh
	_mat.set_shader_parameter("young", _c(K.young))
	_mat.set_shader_parameter("old", _c(K.old))
	_mat.set_shader_parameter("shadow_tint", _c(K.shadow_tint))
	_mat.set_shader_parameter("opacity", float(K.opacity))
	_mat.set_shader_parameter("band_hi", float(K.bands[0]))
	_mat.set_shader_parameter("band_lo", float(K.bands[1]))
	return _mat


## A smoke-and-glow rig for one kiln, in the kiln's own frame (its root node).
static func make(kind := "kiln") -> KilnSmoke:
	ready()
	var K: Dictionary = cfg[kind]
	var ks := KilnSmoke.new()
	ks.name = "Smoke"
	var p := CPUParticles3D.new()
	p.name = "Puffs"
	var qm := QuadMesh.new()
	qm.size = Vector2(1.0, 1.0)
	p.mesh = qm
	p.material_override = _material(K)
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.position = _v(K.chimney)
	p.amount = int(K.amount)
	p.lifetime = float(K.lifetime)
	p.preprocess = float(K.lifetime)       # a kiln that is already burning shows a full plume at once
	p.local_coords = false                 # puffs stay where they were let go, the wind takes them
	p.emitting = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = float(K.emit_radius)
	p.direction = Vector3.UP
	p.spread = float(K.spread_deg)
	p.initial_velocity_min = float(K.speed[0])
	p.initial_velocity_max = float(K.speed[1])
	p.gravity = _v(K.wind) + Vector3(0.0, float(K.rise), 0.0)
	p.damping_min = float(K.damping)
	p.damping_max = float(K.damping)
	p.angle_min = 0.0
	p.angle_max = 360.0
	p.scale_amount_min = float(K.size[0])
	p.scale_amount_max = float(K.size[1])
	var g: Array = K.grow
	var cv := Curve.new()
	cv.max_value = 4.0
	for i in g.size():
		cv.add_point(Vector2(float(i) / float(g.size() - 1), float(g[i])))
	p.scale_amount_curve = cv
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1, 1, 1, 1))
	ramp.set_color(1, Color(1, 1, 1, 0))
	p.color_ramp = ramp
	ks.add_child(p)
	ks.puffs = p
	# the fire: a bed of embers and a glowing back wall inside the stoking mouth, and a little warm light
	if not _ember_mat:
		_ember_mat = StandardMaterial3D.new()
		_ember_mat.albedo_color = Color(0.12, 0.03, 0.01)
		_ember_mat.emission_enabled = true
		_ember_mat.emission = _c(K.ember_colour)
		_ember_mat.emission_energy_multiplier = float(K.ember_energy)
	var e := Node3D.new()
	e.name = "Embers"
	e.position = _v(K.mouth)
	var bed := MeshInstance3D.new()
	var bm := SphereMesh.new()
	bm.radius = 0.36
	bm.height = 0.2
	bm.radial_segments = 12
	bm.rings = 4
	bed.mesh = bm
	bed.material_override = _ember_mat
	bed.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	e.add_child(bed)
	var back := MeshInstance3D.new()
	var qb := QuadMesh.new()
	qb.size = Vector2(0.7, 0.75)
	back.mesh = qb
	back.position = Vector3(0, 0.45, -0.5)
	back.material_override = _ember_mat
	back.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	e.add_child(back)
	e.visible = false
	ks.add_child(e)
	ks.embers = e
	var l := OmniLight3D.new()
	l.name = "FireLight"
	l.light_color = _c(K.light_colour)
	l.light_energy = float(K.light_energy)
	l.omni_range = float(K.light_range)
	l.position = _v(K.mouth) + Vector3(0, 0.45, 0.75)
	l.shadow_enabled = false
	l.visible = false
	ks.add_child(l)
	ks.glow = l
	ks.set_meta("flicker", float(K.flicker))
	ks.set_meta("light_energy", float(K.light_energy))
	return ks


## Burning or not. Puffs already in the air drift away when it stops.
func set_working(w: bool) -> void:
	if w == working and puffs.emitting == w:
		return
	working = w
	_full = 3 if w else 0
	_airs = puffs.lifetime + 1.0
	puffs.speed_scale = 1.0 if w else Sea.going()
	puffs.emitting = w
	embers.visible = w
	glow.visible = w
	set_process(true)


func _ready() -> void:
	set_process(working)


## In a pause smoke and fire stand still, with the water and in its own way (Sea.tick: they slow down and gather way again).
func _process(_delta: float) -> void:
	if _full > 0:
		_full -= 1
	else:
		puffs.speed_scale = Sea.going()
	if not working:                                          # only what is still in the air
		_airs -= Sea.step()
		if _airs <= 0.0:
			set_process(false)
		return
	_t += Sea.step()
	var f := float(get_meta("flicker", 0.3))
	var k := 1.0 + f * (sin(_t * 7.3) * 0.5 + sin(_t * 12.9 + 1.3) * 0.3 + sin(_t * 3.1) * 0.2)
	glow.light_energy = float(get_meta("light_energy", 1.5)) * k
