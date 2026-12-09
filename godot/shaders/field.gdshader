shader_type spatial;
// Open ground of the path-drawing test field: dry grass and bare earth, mottled with noise.
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
// Hillside (v1.23): a top-down map of ground that has been dug out (back yards cut into the
// hill); the ground is not drawn there.
uniform sampler2D cut_tex : filter_linear, repeat_disable, hint_default_black;
uniform float cut_half = 140.0;
varying vec3 wp;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	if (texture(cut_tex, wp.xz / (2.0 * cut_half) + 0.5).r > 0.5) {
		discard;
	}
	float n1 = texture(noise_tex, wp.xz * 0.011).r;
	float n2 = texture(noise_tex, wp.xz * 0.09 + vec2(0.37, 0.11)).r;
	float n3 = texture(noise_tex, wp.xz * 0.8).r;
	vec3 grass = vec3(0.30, 0.34, 0.17);
	vec3 dry = vec3(0.47, 0.42, 0.26);
	vec3 earth = vec3(0.40, 0.31, 0.21);
	vec3 c = mix(grass, dry, smoothstep(0.35, 0.65, n1));
	c = mix(c, earth, smoothstep(0.55, 0.8, n2) * 0.6);
	c *= 0.82 + 0.36 * n3;
	ALBEDO = c;
	ROUGHNESS = 0.96;
}
