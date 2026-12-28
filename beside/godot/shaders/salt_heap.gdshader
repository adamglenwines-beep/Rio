shader_type spatial;
// O14 (28 Dec 2026): the heaps of salt. They grow through the summer and go again: COLOR says where a point lies from the middle of its heap (scripts/salt_look.gd _from).
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform float grown = 1.0;
varying vec3 wp;

void vertex() {
	vec3 from = vec3((COLOR.r - 0.5) * 4.0, COLOR.g * 4.0, (COLOR.b - 0.5) * 4.0);
	VERTEX -= from * (1.0 - pow(clamp(grown, 0.0, 1.0), 0.5));
	VERTEX.y -= grown < 0.02 ? 1.0 : 0.0;
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float a = texture(noise_tex, wp.xz * 1.3 + wp.y).r;
	float b = texture(noise_tex, wp.zx * 3.1 - wp.y).g;
	ALBEDO = vec3(0.93, 0.93, 0.91) * (0.9 + 0.12 * a);
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(vec3(a - 0.5, 0.0, b - 0.5) * 0.7, 0.0)).xyz);
	ROUGHNESS = 0.75;
	SPECULAR = 0.4;
}
