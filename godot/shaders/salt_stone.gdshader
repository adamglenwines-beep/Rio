shader_type spatial;
// O14 (28 Dec 2026): the low walls of the salt pans, their yard and hut: pale stone of the shore, from three sides, with salt on it by the pools (COLOR.a under 1) in summer.
uniform sampler2D rock_c : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D rock_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform float salt = 0.0;
varying vec3 wp;
varying vec3 wn;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = NORMAL;
}

void fragment() {
	vec3 n = abs(normalize(wn));
	vec2 uv = n.y > 0.6 ? wp.xz : (n.x > n.z ? wp.zy : wp.xy);
	vec3 t = texture(rock_c, uv * 0.42).rgb;
	float l = dot(t, vec3(0.3, 0.59, 0.11));
	float a = texture(noise_tex, wp.xz * 0.13 + wp.y * 0.2).r;
	float b = texture(noise_tex, uv * 0.7).g;
	vec3 c = COLOR.rgb * mix(0.62, 1.32, smoothstep(0.08, 0.62, l)) * (0.88 + 0.24 * a);
	float s = salt * smoothstep(0.35, 0.6, b + (1.0 - COLOR.a) * 0.6 - 0.12 + (n.y > 0.6 ? 0.06 : 0.0));
	c = mix(c, vec3(0.88, 0.87, 0.84), s * 0.75);
	ALBEDO = c;
	vec2 m = texture(rock_n, uv * 0.42).rg * 2.0 - 1.0;
	vec3 bump = n.y > 0.6 ? vec3(m.x, 0.0, -m.y) : (n.x > n.z ? vec3(0.0, -m.y, m.x) : vec3(m.x, -m.y, 0.0));
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(bump * 0.7, 0.0)).xyz);
	ROUGHNESS = 0.95;
	SPECULAR = 0.2;
}
