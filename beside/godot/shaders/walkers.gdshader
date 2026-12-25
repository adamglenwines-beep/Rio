shader_type spatial;
render_mode cull_back;
// v1.278: the people, mules and carts on the lanes. Each has its own clothes: UV.x says what a corner is (see
// tools/bake_walkers.gd), INSTANCE_CUSTOM picks the colours. Colours here are linear.

varying flat vec3 pick;
varying flat float part;

const vec3 SHIRT[6] = { vec3(0.56, 0.50, 0.40), vec3(0.62, 0.60, 0.54), vec3(0.30, 0.36, 0.44), vec3(0.50, 0.37, 0.22), vec3(0.42, 0.20, 0.14), vec3(0.34, 0.36, 0.25) };
const vec3 LEGS[6] = { vec3(0.05, 0.05, 0.056), vec3(0.11, 0.08, 0.055), vec3(0.07, 0.085, 0.115), vec3(0.17, 0.05, 0.04), vec3(0.09, 0.10, 0.06), vec3(0.16, 0.14, 0.12) };
const vec3 RED[6] = { vec3(0.34, 0.03, 0.02), vec3(0.06, 0.08, 0.17), vec3(0.50, 0.42, 0.30), vec3(0.42, 0.16, 0.03), vec3(0.05, 0.10, 0.07), vec3(0.09, 0.06, 0.05) };
const vec3 COAT[4] = { vec3(0.085, 0.052, 0.035), vec3(0.14, 0.12, 0.105), vec3(0.045, 0.032, 0.026), vec3(0.20, 0.14, 0.095) };

void vertex() {
	pick = INSTANCE_CUSTOM.rgb;
	part = UV.x;
}

void fragment() {
	vec3 c = COLOR.rgb;
	int p = int(part + 0.5);
	if (p == 1) { c = SHIRT[int(pick.r * 5.99)]; }
	else if (p == 2) { c = LEGS[int(pick.g * 5.99)]; }
	else if (p == 3) { c = RED[int(pick.b * 5.99)]; }
	else if (p == 4) { c = mix(vec3(0.46, 0.25, 0.155), vec3(0.33, 0.165, 0.095), pick.g); }
	else if (p == 5) { c = COAT[int(pick.r * 3.99)]; }
	ALBEDO = c;
	ROUGHNESS = 0.9;
	SPECULAR = 0.2;
}
