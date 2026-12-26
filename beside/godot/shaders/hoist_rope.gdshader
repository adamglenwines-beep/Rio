shader_type spatial;
render_mode cull_disabled, depth_prepass_alpha;
// T3-hoist (27 Dec 2026): the ropes of the leudo's hoist: the fall from its block, the slings and the hand line. Drawn by the same rule as the mooring
// ropes (rope.gdshader): a flat strip that turns to the eye, never thinner than `least` dots, then paler instead, one plain colour when it is that thin.
// VERTEX: the middle of the rope. NORMAL: the way it runs. UV.x: which edge (-1, 1), UV.y: how far along it. UV2.x: how much this end goes up with the
// ring. long: metres UV.y = 1 stands for. ring: metres the ring is up from where the strip was made.

uniform vec3 colour : source_color = vec3(0.5, 0.42, 0.28);
uniform sampler2D twist : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec2 strip = vec2(0.964, 0.996);
const vec3 TWIST_MEAN = vec3(0.396, 0.381, 0.339);
uniform float thick = 0.035;
uniform float least = 1.2;
uniform vec2 plain = vec2(2.0, 6.0);
uniform float power = 0.75;
uniform vec2 gone = vec2(170.0, 240.0);
instance uniform float long = 1.0;
instance uniform float ring = 0.0;

varying float v_dim;
varying float v_plain;
varying vec2 v_rope;

void vertex() {
	vec3 at = (MODEL_MATRIX * vec4(VERTEX + vec3(0.0, ring * UV2.x, 0.0), 1.0)).xyz;
	vec3 way = normalize(mat3(MODEL_MATRIX) * NORMAL);
	vec3 to_eye = INV_VIEW_MATRIX[3].xyz - at;
	float far = length(to_eye);
	vec3 across = normalize(cross(way, to_eye / far) + vec3(0.00001));
	float dot_ = far * 2.0 / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y);
	float wide = max(thick, dot_ * least);
	float dots = wide / dot_;
	v_dim = pow(thick / wide, power) * (1.0 - smoothstep(gone.x, gone.y, far));
	v_plain = 1.0 - smoothstep(plain.x, plain.y, thick / dot_);
	v_rope = vec2(dots, UV.x * (dots + 2.0)) * 0.5;
	at += across * dot_ * (dots + 2.0) * 0.5 * UV.x;
	mat3 back = inverse(mat3(MODEL_MATRIX));
	VERTEX = back * (at - MODEL_MATRIX[3].xyz);
	NORMAL = normalize(back * (cross(across, way) + across * UV.x * 0.8));
}

void fragment() {
	float over = clamp(v_rope.y / max(v_rope.x, 0.001), -1.0, 1.0) * 0.5 + 0.5;
	ALBEDO = colour * 1.6 * mix(texture(twist, vec2(UV.y * long * 0.5, mix(strip.x, strip.y, over))).rgb, TWIST_MEAN, v_plain);
	ALPHA = clamp(v_dim, 0.0, 1.0) * clamp(min(v_rope.x + 0.5 - abs(v_rope.y), v_rope.x * 2.0), 0.0, 1.0);
	ROUGHNESS = 1.0;
	SPECULAR = 0.2;
}
