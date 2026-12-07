shader_type spatial;
// Limewashed plaster wall. One tint per house, with tone varying inside each wall:
// soft mottling, faded patches, damp at the foot, shade under the eaves, and a few
// patches where the plaster has fallen away and brick shows.

uniform vec3 tint : source_color = vec3(0.88, 0.55, 0.43);
uniform vec3 ground_tint : source_color = vec3(0.9, 0.86, 0.78);
uniform float ground_h = 0.0;        // > 0: ground floor uses ground_tint up to this height
uniform float base_y = 0.0;
uniform float top_y = 9.0;
uniform float wear = 0.35;           // 0 fresh .. 1 very worn
uniform sampler2D detail_tex : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D brick_tex : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;

varying vec3 wpos;
varying vec3 wnrm;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	vec3 an = abs(wnrm);
	vec2 uv = an.y > 0.7 ? wpos.xz : vec2(wpos.x * an.z + wpos.z * an.x, wpos.y);
	float h = wpos.y - base_y;

	vec3 base = tint;
	if (ground_h > 0.0 && h < ground_h) {
		base = ground_tint;
	}
	vec3 nz = texture(noise_tex, uv * 0.045).rgb;
	vec3 nz2 = texture(noise_tex, uv * 0.17 + vec2(0.37, 0.11)).rgb;
	float lum = dot(texture(detail_tex, uv * 0.22).rgb, vec3(0.333));

	// tone inside the wall
	vec3 col = base * mix(0.86, 1.07, lum);
	col *= mix(0.82, 1.12, nz.r);
	col *= mix(0.93, 1.05, smoothstep(0.0, top_y - base_y, h));
	col *= mix(0.94, 1.04, nz2.r);
	// faded, chalkier patches
	float fade = smoothstep(0.52, 0.72, nz.g * 0.7 + nz2.g * 0.3) * (0.25 + wear * 0.5);
	col = mix(col, mix(base, vec3(0.93, 0.90, 0.84), 0.45), fade);
	// warmer, deeper patches
	float deep = smoothstep(0.50, 0.8, nz.b) * 0.34;
	col = mix(col, base * vec3(0.84, 0.78, 0.74), deep);

	// damp and dirt at the foot of the wall, ragged edge
	float foot = smoothstep(1.5, 0.0, h + (nz2.r - 0.5) * 1.3);
	col = mix(col, col * vec3(0.70, 0.68, 0.66), foot * (0.35 + wear * 0.4));
	// shade tucked under the eaves
	float eave = smoothstep(top_y - 1.1, top_y - 0.1, wpos.y);
	col *= mix(1.0, 0.74, eave);

	// plaster fallen away: brick shows, mostly low down and where worn
	float low_bias = smoothstep(4.5, 0.3, h) * 0.16;
	float m = nz.g * 0.55 + nz2.b * 0.45 + low_bias + (wear - 0.5) * 0.22;
	float patch_mask = smoothstep(0.685, 0.70, m);
	float rim = smoothstep(0.655, 0.685, m) * (1.0 - patch_mask);
	vec2 buv = vec2(uv.x, uv.y) * 0.55;
	vec3 brick = texture(brick_tex, buv).rgb * vec3(1.15, 0.95, 0.85) + 0.04;
	col = mix(col, col * 1.12 + 0.03, rim * 0.6);
	col = mix(col, brick * 0.85, patch_mask * step(0.5, 1.0 - an.y));

	ALBEDO = col * COLOR.rgb;
	ROUGHNESS = 0.95;
	SPECULAR = 0.15;
}
