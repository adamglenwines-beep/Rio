shader_type spatial;
// S4 (stone and quay run): the breakwall's boulders: the sea rocks' own picture from three sides, dark and wet with a line of
// weed near the water. Numbers: data/breakwall_look.json.

uniform sampler2D col_tex : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform float scale = 0.35;
uniform vec3 colour : source_color = vec3(0.7);
uniform float wet = 0.45;
uniform float wet_dark = 0.55;
uniform vec3 weed : source_color = vec3(0.36, 0.4, 0.26);
varying vec3 wp;
varying vec3 wn;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
	vec3 b = pow(abs(normalize(wn)), vec3(4.0));
	b /= b.x + b.y + b.z;
	vec3 c = texture(col_tex, wp.zy * scale).rgb * b.x + texture(col_tex, wp.xz * scale).rgb * b.y + texture(col_tex, wp.xy * scale).rgb * b.z;
	float n = texture(noise_tex, wp.xz * 0.23 + wp.y * 0.31).r;
	c *= colour * COLOR.rgb;
	float w = 1.0 - smoothstep(wet * 0.4, wet, wp.y + (n - 0.5) * 0.5);
	float green = w * smoothstep(-0.7, -0.05, wp.y) * smoothstep(0.35, 0.65, n);
	c *= mix(1.0, wet_dark, w);
	c = mix(c, weed * 0.45, green * 0.6);
	c *= mix(0.72, 1.0, smoothstep(-0.4, 0.5, wn.y));          // shade in the cracks between boulders
	ALBEDO = c;
	ROUGHNESS = mix(0.93, 0.45, w);
	SPECULAR = mix(0.25, 0.5, w);
}
