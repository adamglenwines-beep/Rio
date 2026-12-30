shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, diffuse_lambert, shadows_disabled;
// DECO2 (30 Dec 2026): the thin glass of a bulb on a string of lights; what is in it is drawn by decor_bulb. INSTANCE_CUSTOM: g = its own chance number. lit: 0 by day, 1 at night.
uniform vec3 flame : source_color = vec3(1.0, 0.66, 0.32);
uniform float strength = 5.0;
uniform float lit = 0.0;
varying flat float own;

void vertex() {
	own = INSTANCE_CUSTOM.g;
}

void fragment() {
	float face = clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0);
	float edge = pow(1.0 - face, 2.0);
	ALBEDO = mix(vec3(0.95, 0.80, 0.58), vec3(0.60, 0.44, 0.26), edge);
	ROUGHNESS = 0.06;
	SPECULAR = 0.7;
	ALPHA = mix(mix(0.26, 0.74, edge), 0.88, lit);
	EMISSION = mix(flame, vec3(1.0, 0.88, 0.66), face * face * 0.8) * strength * (0.85 + 0.3 * own) * (0.35 + 0.65 * face * face) * lit;
}
