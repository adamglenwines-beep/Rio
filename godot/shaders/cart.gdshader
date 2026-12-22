shader_type spatial;
render_mode cull_disabled;
// The mule and cart (tools/bake_people.gd -- cart). As mule.gdshader, and: UV2.x is the part, plus 10, 20 or 30 for what is only on
// some carts: 10 sacks and lemons, 20 barrels and crates, 30 the canvas cover. INSTANCE_CUSTOM.b says which this cart has, r
// the mule's coat, g the canvas and the wood.

uniform sampler2D colour : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D bumps : hint_normal, filter_linear_mipmap_anisotropic;
varying flat vec3 pick;

// a colour of its own, dyed: rgb the dye, a how much of it. The first of each is the picture as it was painted
const vec4 COAT[4] = { vec4(1.0, 1.0, 1.0, 0.0), vec4(0.60, 0.50, 0.45, 0.95), vec4(1.55, 1.46, 1.38, 0.96), vec4(2.35, 1.72, 1.20, 0.90) };
const vec4 CANVAS[4] = { vec4(1.0, 1.0, 1.0, 0.0), vec4(1.12, 1.02, 0.84, 0.9), vec4(0.86, 0.64, 0.43, 0.9), vec4(0.72, 0.76, 0.52, 0.9) };

const vec4 WHEEL[4] = { vec4(1.0, 1.0, 1.0, 0.0), vec4(1.15, 0.62, 0.48, 0.8), vec4(1.0, 1.0, 1.0, 0.0), vec4(0.70, 0.92, 1.05, 0.7) };

void vertex() {
	pick = INSTANCE_CUSTOM.rgb;
	int load_ = int(UV2.x + 0.5) / 10;
	VERTEX += CUSTOM0.xyz * INSTANCE_CUSTOM.a;
	if (load_ > 0 && load_ != 1 + int(pick.b * 2.99)) {
		VERTEX = vec3(0.0, 0.8, -0.9);                          // not on this cart: folded away to nothing
	}
	NORMAL = normalize(mix(NORMAL, CUSTOM1.xyz, INSTANCE_CUSTOM.a));
}

vec3 dyed(vec3 c, vec4 d) {
	return mix(c, vec3(dot(c, vec3(0.30, 0.55, 0.15))) * d.rgb, d.a);
}

void fragment() {
	vec4 t = texture(colour, UV);
	vec3 c = t.rgb;
	int p = int(UV2.x + 0.5) % 10;
	if (p == 5) { c = dyed(c, COAT[int(pick.r * 3.99)]); }
	else if (p == 1) { c = dyed(c, CANVAS[int(pick.g * 3.99)]); }
	else if (p == 3) { c = dyed(c, WHEEL[int(pick.g * 3.99)]); }
	ALBEDO = c;
	ROUGHNESS = t.a;
	SPECULAR = 0.25;
	NORMAL_MAP = texture(bumps, UV).rgb;
	NORMAL_MAP_DEPTH = 1.0;
}
