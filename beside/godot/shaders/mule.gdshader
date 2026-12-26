shader_type spatial;
render_mode cull_disabled;
// The mule (tools/bake_people.gd -- mule). As people.gdshader: CUSTOM0 is the way to the next moment of the walk, CUSTOM1 the next
// normal, INSTANCE_CUSTOM.a how far between the two. INSTANCE_CUSTOM.r picks the coat, g the canvas. UV2.x: 5 coat, 1 canvas,
// anything else its own colour. The picture's alpha is the roughness.

uniform sampler2D colour : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D bumps : hint_normal, filter_linear_mipmap_anisotropic;
varying flat vec3 pick;

// a colour of its own, dyed: rgb the dye, a how much of it. The first of each is the picture as it was painted
const vec4 COAT[4] = { vec4(1.0, 1.0, 1.0, 0.0), vec4(0.60, 0.50, 0.45, 0.95), vec4(1.55, 1.46, 1.38, 0.96), vec4(2.35, 1.72, 1.20, 0.90) };
const vec4 CANVAS[4] = { vec4(1.0, 1.0, 1.0, 0.0), vec4(1.12, 1.02, 0.84, 0.9), vec4(0.86, 0.64, 0.43, 0.9), vec4(0.72, 0.76, 0.52, 0.9) };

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
	if (p == 5) { c = dyed(c, COAT[int(pick.r * 3.99)]); }
	else if (p == 1) { c = dyed(c, CANVAS[int(pick.g * 3.99)]); }
	ALBEDO = c;
	ROUGHNESS = t.a;
	SPECULAR = 0.25;
	NORMAL_MAP = texture(bumps, UV).rgb;
	NORMAL_MAP_DEPTH = 1.0;
}
