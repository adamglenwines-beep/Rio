shader_type spatial;
render_mode cull_disabled;
// The man and the woman (tools/bake_people.gd makes their meshes). One mesh is one moment of the walk; CUSTOM0 is the way
// to the next moment and CUSTOM1 the next normal, and INSTANCE_CUSTOM.a says how far between the two this person is, so the
// walk is smooth. INSTANCE_CUSTOM.rgb picks the clothes: UV2.x is 1 shirt or blouse, 2 trousers or skirt, 3 cap or
// kerchief, 4 skin, 0 its own colour. The picture's alpha is the roughness.

uniform sampler2D colour : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D bumps : hint_normal, filter_linear_mipmap_anisotropic;
uniform bool woman = false;
varying flat vec3 pick;

// a cloth's own colour, dyed: rgb the dye, a how much of it
const vec4 TOP[6] = { vec4(1.0, 1.0, 1.0, 0.0), vec4(0.80, 0.93, 1.12, 0.85), vec4(1.16, 0.94, 0.68, 0.8), vec4(0.80, 0.80, 0.80, 0.85), vec4(1.12, 0.78, 0.62, 0.75), vec4(1.0, 1.0, 1.0, 0.0) };
const vec4 MEN[6] = { vec4(1.0, 1.0, 1.0, 0.0), vec4(1.25, 0.96, 0.68, 0.95), vec4(0.95, 0.95, 0.98, 0.95), vec4(1.0, 1.0, 1.0, 0.0), vec4(0.98, 1.02, 0.74, 0.9), vec4(0.70, 0.62, 0.55, 0.95) };
const vec4 WOMEN[6] = { vec4(1.0, 1.0, 1.0, 0.0), vec4(0.62, 0.95, 1.55, 0.97), vec4(1.20, 1.02, 0.72, 0.95), vec4(0.78, 1.15, 0.80, 0.95), vec4(1.0, 0.96, 0.94, 0.97), vec4(1.0, 1.0, 1.0, 0.0) };
const vec4 CAP[6] = { vec4(1.0, 1.0, 1.0, 0.0), vec4(0.26, 0.34, 0.55, 0.97), vec4(0.62, 0.15, 0.11, 0.96), vec4(0.40, 0.36, 0.33, 0.95), vec4(0.95, 0.80, 0.60, 0.8), vec4(0.32, 0.41, 0.30, 0.95) };

void vertex() {
	pick = INSTANCE_CUSTOM.rgb;
	VERTEX += CUSTOM0.xyz * INSTANCE_CUSTOM.a;
	NORMAL = normalize(mix(NORMAL, CUSTOM1.xyz, INSTANCE_CUSTOM.a));
}

vec3 dyed(vec3 c, vec4 d) {
	return mix(c, vec3(dot(c, vec3(0.30, 0.55, 0.15))) * d.rgb, d.a);
}

void fragment() {
	vec4 t = texture(colour, UV);
	vec3 c = t.rgb;
	int p = int(UV2.x + 0.5);
	if (p == 1) { c = dyed(c, TOP[int(pick.r * 5.99)]); }
	else if (p == 2) { c = dyed(c, woman ? WOMEN[int(pick.g * 5.99)] : MEN[int(pick.g * 5.99)]); }
	else if (p == 3) { c = dyed(c, CAP[int(pick.b * 5.99)]); }
	else if (p == 4) { c *= mix(vec3(1.04, 1.02, 1.0), vec3(0.80, 0.74, 0.70), fract(pick.g * 7.3)); }
	ALBEDO = c;
	ROUGHNESS = t.a;
	SPECULAR = 0.25;
	NORMAL_MAP = texture(bumps, UV).rgb;
	NORMAL_MAP_DEPTH = 1.0;
}
