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
	float face = abs(dot(NORMAL, VIEW));
	float edge = pow(1.0 - face, 2.0);
	ALBEDO = mix(vec3(0.96, 0.86, 0.68), vec3(0.62, 0.50, 0.33), edge);
	ROUGHNESS = 0.06;
	SPECULAR = 0.7;
	ALPHA = mix(mix(0.30, 0.72, edge), 0.88, lit);
	EMISSION = mix(flame, vec3(1.0, 0.88, 0.66), face * face * 0.8) * strength * (0.85 + 0.3 * own) * (0.35 + 0.65 * face * face) * lit;
}
