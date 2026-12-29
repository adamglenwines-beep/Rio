shader_type spatial;
render_mode diffuse_lambert, shadows_disabled;
// DECO1: a bulb of a string of lights in its socket (scripts/decor_view.gd). COLOR.a = 1: glass. INSTANCE_CUSTOM: g = its own chance number. lit = how far the lamps are lit (0 by day, 1 at night).
uniform vec3 flame : source_color = vec3(1.0, 0.66, 0.32);
uniform float strength = 5.0;
uniform float lit = 0.0;
varying flat float own;

void vertex() {
	own = INSTANCE_CUSTOM.g;
}

void fragment() {
	float glass = COLOR.a;
	float edge = 1.0 - abs(dot(NORMAL, VIEW));
	ALBEDO = mix(COLOR.rgb, mix(vec3(0.86, 0.78, 0.60), vec3(0.42, 0.36, 0.26), edge), glass);
	ROUGHNESS = mix(0.6, 0.08, glass);
	SPECULAR = mix(0.3, 0.7, glass);
	EMISSION = mix(flame, vec3(1.0, 0.88, 0.66), (1.0 - edge) * 0.7) * strength * (0.85 + 0.3 * own) * (1.0 - 0.45 * edge) * lit * glass;
}
