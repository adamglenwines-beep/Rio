shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled;
// S2 (stone and quay run): the strip of dirt and grit at the foot of a stone wall, frayed by noise so it has no edge.
// COLOR.r = how much of it lies here (V10, 26 Dec 2026: less at painted houses).
// UV = metres along the wall, 0 at the wall to 1 at the strip's outer edge. Numbers: data/lane_look.json foot.

uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec3 dirt : source_color = vec3(0.5, 0.41, 0.29);
uniform float strong = 0.95;
varying vec3 wp;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float a = texture(noise_tex, wp.xz * 0.13).r;
	float b = texture(noise_tex, wp.xz * 0.55 + vec2(0.4, 0.2)).g;
	float g = texture(noise_tex, wp.xz * 2.6 + vec2(0.1, 0.8)).b;
	float edge = 0.25 + 0.75 * clamp(a * 0.7 + b * 0.5 - 0.1, 0.0, 1.0);
	ALPHA = COLOR.r * strong * (1.0 - smoothstep(edge * 0.45, edge, UV.y)) * mix(0.75, 1.0, g);
	ALBEDO = dirt * mix(0.78, 1.15, g) * mix(0.72, 1.0, smoothstep(0.0, 0.35, UV.y));
	ROUGHNESS = 1.0;
	SPECULAR = 0.1;
}
