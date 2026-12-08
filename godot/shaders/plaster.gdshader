shader_type spatial;
// Limewashed plaster wall. One tint per house, with tone varying inside each wall:
// soft mottling, faded patches, damp at the foot, shade under the eaves, and a few
// patches where the plaster has fallen away and brick shows.
// v1.16 "painted walls": a muted tint, a top-to-foot gradient, brushy two-tone limewash,
// repainted rectangles, rain streaks from the eaves and a damp, greenish foot. The project
// setting wall_paint (0 = plain v1.15 look, 1 = painted) switches every wall at once.

global uniform float wall_paint;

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

vec3 sat(vec3 c, float k) {
	float l = dot(c, vec3(0.30, 0.59, 0.11));
	return mix(vec3(l), c, k);
}

// The painted look. base = the house tint; uv = metres along and up the wall; h = height
// above the foot; nz, nz2 = soft noise at two sizes; lum = fine plaster grain.
vec3 painted(vec3 base, vec2 uv, float h, vec3 nz, vec3 nz2, float lum) {
	float span = max(top_y - base_y, 1.0);
	float t = clamp(h / span, 0.0, 1.0);
	// muted pigment: less saturated and a little darker than the raw tint
	vec3 pig = sat(base, 0.90) * 0.92;
	vec3 chalk = mix(pig * 1.06, vec3(0.97, 0.90, 0.74), 0.28);          // sun-bleached limewash
	vec3 deep = sat(pig, 1.25) * vec3(0.72, 0.64, 0.62);          // older, richer coat
	// gradient: deeper towards the foot, bleached towards the eaves (edge wanders with noise)
	float g = smoothstep(0.05, 0.95, t + (nz.r - 0.5) * 0.35);
	vec3 col = mix(mix(deep, pig, 0.30), mix(pig, chalk, 0.60), g);
	// brushy two-tone: broad soft clouds, bent so they do not look like tiled noise
	vec2 wuv = uv + (nz2.rg - 0.5) * 2.2;
	vec3 cl = texture(noise_tex, wuv * 0.028 + vec2(0.61, 0.23)).rgb;
	col = mix(col, chalk, smoothstep(0.42, 0.66, cl.r) * (0.40 + wear * 0.35));
	col = mix(col, deep, smoothstep(0.44, 0.68, cl.g) * 0.55);
	// repainted rectangles: a fresher or an older patch of the same colour
	vec2 cuv = uv / vec2(3.4, 2.6) + vec2(0.37, 0.19);
	vec2 cell = floor(cuv);
	vec2 f = fract(cuv);
	vec3 rnd = texture(noise_tex, (cell + 0.5) * vec2(0.173, 0.291)).rgb;
	vec2 lo = vec2(0.08, 0.10) + rnd.rg * 0.25;
	vec2 hi = vec2(0.92, 0.90) - rnd.gb * 0.25;
	float e = 0.035 + (nz2.b - 0.5) * 0.03;
	float box = smoothstep(lo.x - e, lo.x + e, f.x) * smoothstep(hi.x + e, hi.x - e, f.x)
		* smoothstep(lo.y - e, lo.y + e, f.y) * smoothstep(hi.y + e, hi.y - e, f.y);
	float on = step(0.50, fract(rnd.r * 7.3 + rnd.b * 3.1));
	vec3 patch_col = mix(sat(pig, 1.10) * 1.04, mix(pig, chalk, 0.5), step(0.5, rnd.g));
	col = mix(col, patch_col, box * on * 0.60);
	// fine grain and mottling
	col *= mix(0.90, 1.06, lum);
	col *= mix(0.93, 1.05, nz2.r);
	// rain streaks: thin, vertical, strongest under the eaves and fading down the wall
	float st = texture(noise_tex, vec2(uv.x * 0.55, uv.y * 0.022 + 0.4)).r;
	float st2 = texture(noise_tex, vec2(uv.x * 1.9 + 0.3, uv.y * 0.05)).g;
	float streak = smoothstep(0.40, 0.60, st * 0.65 + st2 * 0.35);
	float from_top = smoothstep(span * 0.62 + 2.0, 0.3, top_y - wpos.y);
	col = mix(col, col * vec3(0.66, 0.66, 0.64), streak * from_top * (0.34 + wear * 0.40));
	// damp foot: darker, greyer, slightly green, with a ragged tide line and splash above it
	float foot = smoothstep(1.7, 0.0, h + (nz2.r - 0.5) * 1.5);
	col = mix(col, sat(col, 0.60) * vec3(0.62, 0.66, 0.58), foot * (0.60 + wear * 0.30));
	float tide = smoothstep(0.35, 0.0, abs(h - 1.25 - (nz2.r - 0.5) * 1.5)) * 0.10;
	col = mix(col, chalk, tide * wear);
	// shade tucked under the eaves
	col *= mix(1.0, 0.74, smoothstep(top_y - 1.1, top_y - 0.1, wpos.y));
	return col;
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

	if (wall_paint > 0.001) {
		vec3 pc = painted(base, uv, h, nz, nz2, lum);
		pc = mix(pc, pc * 1.10 + 0.03, rim * 0.6);
		pc = mix(pc, brick * 0.80, patch_mask * step(0.5, 1.0 - an.y));
		col = mix(col, pc, wall_paint);
	}
	ALBEDO = col * COLOR.rgb;
	ROUGHNESS = 0.95;
	SPECULAR = 0.15;
}
