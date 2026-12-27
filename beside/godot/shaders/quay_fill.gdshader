shader_type spatial;
render_mode cull_disabled;
// K-quay (26 Dec 2026): the earth and rubble tipped in behind a quay's wall while it is being built (scripts/quay_laying.gd). Every point knows when the fill
// begins and ends to come up there (CUSTOM0.xy) and between which heights (zw); `lay_laid` = how far the work is. Under the finished paving it is not to be seen.
uniform float lay_laid = 2.0;
uniform float lay_upto = 2.0;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform sampler2D pebbles : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec3 dark : source_color = vec3(0.36, 0.30, 0.23);
uniform vec3 light : source_color = vec3(0.62, 0.56, 0.46);
varying vec3 wp;

void vertex() {
	float k = clamp((min(lay_laid, lay_upto) - CUSTOM0.x) / max(0.0001, CUSTOM0.y - CUSTOM0.x), 0.0, 1.0);
	float lump = textureLod(noise_tex, VERTEX.xz * 0.21, 0.0).r - 0.5;
	float up = CUSTOM0.w - CUSTOM0.z;
	VERTEX.y = mix(CUSTOM0.z, CUSTOM0.w, k) + lump * min(up, 0.8) * 1.1 * k * (1.0 - k) * 2.0;
	VERTEX.y -= (1.0 - smoothstep(0.0, 0.08, k)) * clamp(up - 0.5, 0.0, 0.35);      // (before its turn it lies deeper: the beach as drawn is here and there a little lower than its rule says)
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 n = normalize(cross(dFdy(wp), dFdx(wp)));
	n *= sign(n.y + 0.0001);
	float a = texture(noise_tex, wp.xz * 0.11).r;
	float b = texture(noise_tex, wp.zx * 0.37 + 0.3).g;
	vec3 stones = texture(pebbles, wp.xz * 0.45).rgb;
	float l = dot(stones, vec3(0.3, 0.59, 0.11)) / 0.2;                  // the picture gives light and dark, the colours below the rest
	ALBEDO = mix(dark, light, smoothstep(0.3, 0.7, a * 0.5 + b * 0.5)) * mix(1.0, l, 0.75) * (wp.y < 0.12 ? 0.6 : 1.0);
	n = normalize(mix(vec3(0.0, 1.0, 0.0), n, 0.8) + vec3(a - 0.5, 0.0, b - 0.5) * 0.4);
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	ROUGHNESS = 1.0;
	SPECULAR = 0.1;
}
