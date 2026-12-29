shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled, shadows_disabled;
// FEAST1: a paper lantern (scripts/feast_view.gd). INSTANCE colour = its paper; INSTANCE_CUSTOM: r = how far it is lit (0 to 1), g = its own chance number.
uniform vec3 flame : source_color = vec3(1.0, 0.58, 0.22);
uniform float strength = 2.6;
uniform float now = 0.0;
varying flat vec2 own;
varying float up;

void vertex() {
	own = INSTANCE_CUSTOM.rg;
	up = UV.y;
}

void fragment() {
	float cap = COLOR.a;                       // 0 = the dark rings at the top and the foot
	vec3 paper = COLOR.rgb;
	ALBEDO = mix(vec3(0.05, 0.04, 0.03), paper, cap);
	ROUGHNESS = 1.0;
	float waves = 0.90 + 0.06 * sin(now * 7.3 + own.g * 40.0) + 0.05 * sin(now * 11.9 + own.g * 91.0);
	float low = 1.0 - 0.72 * smoothstep(0.25, 1.0, up);      // the flame stands low in it
	float middle = 0.55 + 0.45 * abs(dot(NORMAL, VIEW));
	EMISSION = flame * (0.35 + 0.65 * paper) * strength * low * middle * waves * own.r * cap;
}
