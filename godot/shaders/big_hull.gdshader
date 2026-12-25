shader_type spatial;
render_mode cull_disabled;                                // (seen through a slit, the planking's other side: dark, not the sea)
// T1: the hull of the new tartana and leudo, with deck, mast, bowsprit, rudder and tiller: one painted sheet each (tools/kit/props/big_boats),
// drawn as the gozzo is (gozzo.gdshader). The picture's alpha is the roughness; paint_map says where there is paint (red) and how much light
// gets there (green). Paint takes the boat's own two colours: UV2.x 0 the hull, 1 the trim.
// (.25 the hull's and .75 the trim's where the two lie in stripes thinner than a hand is long: far off they run together, see v_far.)
// UV2.y says what may move: 0 nothing, 1 turns with the rudder, 2 the hatch's cover, 3 the nets on deck, 4 the two poles.

uniform sampler2D colour : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D bumps : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D paint_map : filter_linear_mipmap_anisotropic;
uniform float wood = 0.86;
uniform float paint = 1.22;
uniform vec3 axis_foot;                                   // the rudder's axis
uniform vec3 axis_head;
uniform float stripe = 0.105;                             // metres: how high a thin stripe is (the leudo's lower wale, and the white plank over it)
uniform vec2 stripe_dots = vec2(1.6, 3.2);                // so many dots of the screen high: below the first the stripes are one colour, above the second two
instance uniform vec3 hull = vec3(0.7, 0.7, 0.65);
instance uniform vec3 trim = vec3(0.8, 0.75, 0.6);
instance uniform vec4 moves = vec4(0.0);                  // x: the rudder, radians (+ = the tiller to port); y: 1 = the hatch is open; z: 1 = the nets are out of the boat; w: 1 = the poles are out

varying float v_far;                                       // how far the thin stripes have run together. As two colours they broke up into a row of teeth

void vertex() {
	v_far = 0.0;
	if (UV2.x > 0.1 && UV2.x < 0.9) {
		vec3 to = INV_VIEW_MATRIX[3].xyz - (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
		float dot_ = length(to) * 2.0 / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y);
		v_far = 1.0 - smoothstep(stripe_dots.x, stripe_dots.y, stripe * length(normalize(to).xz) / dot_);   // (from above it looks lower)
		NORMAL.y *= 1.0 - 0.7 * v_far;                           // nor does the stripes' light side stand out from their dark one
		NORMAL = normalize(NORMAL);
	}
	int k = int(UV2.y + 0.5);
	if (k == 1 && moves.x != 0.0) {
		vec3 a = normalize(axis_head - axis_foot);
		float c = cos(moves.x), s = sin(moves.x);
		vec3 p = VERTEX - axis_foot;
		VERTEX = axis_foot + p * c + cross(a, p) * s + a * dot(a, p) * (1.0 - c);
		NORMAL = NORMAL * c + cross(a, NORMAL) * s + a * dot(a, NORMAL) * (1.0 - c);
		TANGENT = TANGENT * c + cross(a, TANGENT) * s + a * dot(a, TANGENT) * (1.0 - c);
		BINORMAL = BINORMAL * c + cross(a, BINORMAL) * s + a * dot(a, BINORMAL) * (1.0 - c);
	}
	if ((k == 2 && moves.y > 0.5) || (k == 3 && moves.z > 0.5) || (k == 4 && moves.w > 0.5)) {
		VERTEX = vec3(0.0);                                      // not there: folded into one point
	}
}

void fragment() {
	vec4 t = texture(colour, UV);
	vec2 k = texture(paint_map, UV).rg;
	vec3 p = mix(UV2.x > 0.5 ? trim : hull, (trim + hull) * 0.5, v_far) * paint;
	ALBEDO = t.rgb * mix(vec3(wood), p, k.r) * mix(1.0, k.g, 0.75) * (FRONT_FACING ? 1.0 : 0.3);
	ROUGHNESS = t.a;
	SPECULAR = 0.35;
	NORMAL_MAP = texture(bumps, UV).rgb;
}
