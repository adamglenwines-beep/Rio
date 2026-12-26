shader_type spatial;
render_mode cull_disabled, depth_prepass_alpha;
// H1, T1: a mooring rope. It hangs on the boat and goes up, down and over with it; its far end stays where it is tied, on the deck, a bollard
// or a buoy. The mesh is a flat strip that turns to the eye, drawn by the same rule as the ropes of the new boats' rigs (big_rig.gdshader):
// never thinner than `least` dots, then paler instead; one plain colour when it is that thin; its edges fade out, so it does not break up into dashes.
// VERTEX: the middle of the rope. NORMAL: the way it runs. UV.x: which edge (-1, 1), UV.y: metres along it. CUSTOM0: the tied end in the
// boat's own frame, as the rope was made, and in w how far along the rope this corner is (1 = tied); CUSTOM1: where it is tied in the world.
// lift: how much higher the swell has the buoy now.

uniform vec3 colour : source_color = vec3(0.5, 0.42, 0.28);
uniform sampler2D twist : source_color, filter_linear_mipmap_anisotropic, repeat_enable;   // the rig's picture; its rope strip lies between
uniform vec2 strip = vec2(0.964, 0.996);                    // these heights
const vec3 TWIST_MEAN = vec3(0.396, 0.381, 0.339);          // (as ROPE_MEAN in big_rig.gdshader)
uniform float thick = 0.035;                                // metres
uniform float least = 1.2;                                  // dots of the screen
uniform vec2 plain = vec2(2.0, 6.0);                        // dots wide: one plain colour below, its twist whole above
uniform float power = 0.75;                                 // how a widened rope pales (1 = as much as it was widened)
uniform vec2 gone = vec2(100.0, 138.0);                     // metres from the eye
instance uniform float lift = 0.0;
instance uniform float bold = 0.0;                          // T5 (29 Dec 2026): a rope that is being thrown: never thinner than this many dots, and hardly paler (0 = like every other)

varying float v_dim;
varying float v_plain;
varying vec2 v_rope;                                        // half its width, and how far off its middle this is, in dots

void vertex() {
	vec3 off = CUSTOM1.xyz + vec3(0.0, lift, 0.0) - (MODEL_MATRIX * vec4(CUSTOM0.xyz, 1.0)).xyz;
	vec3 at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz + off * CUSTOM0.w;
	vec3 way = normalize(mat3(MODEL_MATRIX) * NORMAL);
	vec3 to_eye = INV_VIEW_MATRIX[3].xyz - at;
	float far = length(to_eye);
	vec3 across = normalize(cross(way, to_eye / far) + vec3(0.00001));
	float dot_ = far * 2.0 / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y);
	float wide = max(thick, dot_ * max(least, bold));
	float dots = wide / dot_;
	v_dim = pow(thick / wide, mix(power, 0.15, clamp(bold - least, 0.0, 1.0))) * (1.0 - smoothstep(gone.x, gone.y, far));
	v_plain = 1.0 - smoothstep(plain.x, plain.y, thick / dot_);
	v_rope = vec2(dots, UV.x * (dots + 2.0)) * 0.5;
	at += across * dot_ * (dots + 2.0) * 0.5 * UV.x;
	mat3 back = inverse(mat3(MODEL_MATRIX));
	VERTEX = back * (at - MODEL_MATRIX[3].xyz);
	NORMAL = normalize(back * (cross(across, way) + across * UV.x * 0.8));
}

void fragment() {
	float over = clamp(v_rope.y / max(v_rope.x, 0.001), -1.0, 1.0) * 0.5 + 0.5;
	ALBEDO = colour * 1.6 * mix(texture(twist, vec2(UV.y * 0.5, mix(strip.x, strip.y, over))).rgb, TWIST_MEAN, v_plain);
	ALPHA = clamp(v_dim, 0.0, 1.0) * clamp(min(v_rope.x + 0.5 - abs(v_rope.y), v_rope.x * 2.0), 0.0, 1.0);
	ROUGHNESS = 1.0;
	SPECULAR = 0.2;
}
