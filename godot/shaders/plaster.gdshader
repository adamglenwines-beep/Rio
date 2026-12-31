shader_type spatial;
#include "res://shaders/rain_wet.gdshaderinc"
#include "res://shaders/first_pass.gdshaderinc"
// Limewashed plaster wall. One tint per house, with tone varying inside each wall:
// soft mottling, faded patches, damp at the foot, shade under the eaves, and a few
// patches where the plaster has fallen away and brick shows.
// v1.16 "painted walls": a muted tint, a top-to-foot gradient, brushy two-tone limewash,
// repainted rectangles, rain streaks from the eaves and a damp, greenish foot.

#include "res://shaders/picture_means.gdshaderinc"
#include "res://shaders/plaster_break.gdshaderinc"
#include "res://shaders/brush.gdshaderinc"
// E1 (16 Dec 2026) "shade under the roof edges": a narrow dark line close under the roof and a softer fade below it,
// put on last for every kind of wall (plaster, brick, bare stone) in a warm dark brown; it follows the roof's slope on a
// gable. Numbers in data/kit.json roof_shade.
global uniform vec4 roof_shade_k;      // line metres, line strength, fade metres, fade strength
global uniform vec3 roof_shade_col : source_color;
uniform vec3 tint : source_color = vec3(0.88, 0.55, 0.43);
uniform vec3 ground_tint : source_color = vec3(0.9, 0.86, 0.78);
uniform float ground_h = 0.0;        // > 0: ground floor uses ground_tint up to this height
uniform float base_y = 0.0;
uniform float top_y = 9.0;
uniform vec3 bare_tint : source_color = vec3(1.0);
uniform float wear = 0.35;           // 0 fresh .. 1 very worn
uniform sampler2D detail_tex : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D brick_tex : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform sampler2D stone_nrm : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;   // bumps of a bare stone wall

// H1 (stone and quay run): the Level 1 stone house, no plaster at all. brick_tex is then a built wall with its joints in the alpha (0 in the
// mortar, else the stone's own number), stone_nrm its own bumps. Numbers in data/level1_look.json.
uniform float built = 0.0;
uniform float built_r = 0.5;            // one number per house
uniform float built_m = 0.38;           // pictures per metre
uniform vec4 built_a = vec4(0.13, 0.05, 1.0, 0.0);      // stones differ in light, in warmth; bumps; old plaster
uniform vec4 built_b = vec4(0.75, 1.55, 0.3, 0.18);     // foot height, foot stones' size, damp, streaks
uniform float built_inst = 0.0;         // H2: 1 = many houses in one batch (the bases): each one's number, floor height and light come with it
uniform float built_moss = 0.0;
uniform float built_grey = 0.0;
varying flat vec3 v_house;
uniform vec3 built_plaster : source_color = vec3(0.86, 0.79, 0.65);

varying vec3 wpos;
varying vec3 wnrm;
varying float roof_d;          // E1: a gable's distance below the roof (metres), carried in the vertex colour's alpha; -1 = use top_y

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize(mat3(MODEL_MATRIX) * NORMAL);
	v_house = built_inst > 0.5 ? INSTANCE_CUSTOM.xyz : vec3(built_r, base_y, 1.0);
	roof_d = COLOR.a < 0.5 ? COLOR.a * 16.0 : -1.0;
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
	return col;
}

void fragment() {
	NORMAL_MAP = vec3(0.5, 0.5, 1.0);     // flat (the brush marks lean NORMAL itself, below), but the line counts. The kit's house corners and window sides have a direction
	                                      // for bumps that lies along their normal, so with it they stay dark in the sun; without it they are lit
	vec3 an = abs(wnrm);
	vec2 uv = an.y > 0.7 ? wpos.xz : vec2(wpos.x * an.z + wpos.z * an.x, wpos.y);
	float h = wpos.y - base_y;
	if (FIRST_PAINTING && (built < 0.5 || -VERTEX.z > first_pass_eye.w)) {      // HI1: in the first of the two paintings the wall's plain direction is enough (BRUSH1: a painted
	                                      // wall has no other one there, so it stops here however near it is; its picture is the same)
		ROUGHNESS = 0.9;
	} else if (built > 0.5) {
		h = wpos.y - v_house.y;
		// along the wall whichever way it faces (the old uv squeezes the stones on slanting walls)
		vec2 way = normalize(vec2(-wnrm.z, wnrm.x) + vec2(1e-5, 0.0));
		if (way.x + way.y * 0.3 < 0.0) way = -way;
		vec2 suv = an.y > 0.7 ? wpos.xz : vec2(dot(wpos.xz, way), wpos.y);
		vec3 n1 = texture(noise_tex, suv * 0.045).rgb;
		vec3 n2 = texture(noise_tex, suv * 0.17 + vec2(0.37, 0.11)).rgb;
		// a few courses of larger stones at the foot
		float line = built_b.x + (n2.r - 0.5) * 0.7;
		float low = step(h, line) * step(-line - 0.3, h);        // (a tall base on a slope goes on in the wall's own stones)
		vec2 q = suv * built_m * mix(0.94, 1.08, v_house.x) + vec2(v_house.x * 7.3, v_house.x * 3.1);
		vec2 dx = dFdx(q);
		vec2 dy = dFdy(q);
		float k = mix(1.0, 1.0 / built_b.y, low);
		vec4 st = textureGrad(brick_tex, q * k + low * vec2(0.31, 0.17), dx * k, dy * k);
		float seam = max(smoothstep(0.035, 0.012, abs(h - line)), smoothstep(0.035, 0.012, abs(h + line + 0.3)));
		float is_stone = smoothstep(0.08, 0.2, st.a);
		float joint = (1.0 - is_stone) + seam * is_stone;     // mortar where the big stones end
		// each stone's own light and warmth, other on every house, and drifting along the wall so the picture does not repeat
		float tw = sin(6.2832 * (st.a * 5.3 + v_house.x * 9.7 + n1.r * 1.3));
		float ww = sin(6.2832 * (st.a * 8.9 + v_house.x * 4.3 + n1.g * 1.1));
		vec3 col = st.rgb * (1.0 + is_stone * tw * built_a.x);
		col *= mix(vec3(1.0), vec3(1.0 + ww * built_a.y, 1.0, 1.0 - ww * built_a.y * 1.6), is_stone);
		col = mix(col, vec3(dot(st.rgb, vec3(0.333))) * vec3(1.18, 1.05, 0.84), seam * is_stone);
		col *= mix(0.9, 1.08, n1.r) * mix(0.95, 1.05, n2.g);
		col *= bare_tint * v_house.z;
		col = mix(col, vec3(dot(col, vec3(0.333))) * vec3(0.98, 0.97, 0.90), built_grey);
		// old plaster still clinging: over the joints first, with a frayed edge
		float m = n1.g * 0.55 + n2.b * 0.35 + n2.r * 0.10 + (1.0 - is_stone) * 0.035 - st.g * 0.05;
		float pl = smoothstep(0.0, 0.045, m - mix(0.80, 0.60, built_a.w * (0.45 + wear * 0.8)));
		vec3 pc = built_plaster * mix(0.86, 1.06, texture(detail_tex, suv * 0.22).g) * mix(0.9, 1.05, n1.b);
		col = mix(col, pc, pl * 0.88 * step(an.y, 0.5));
		if (built_moss > 0.0) {
			float ms = smoothstep(0.50, 0.62, n2.r * 0.6 + n1.b * 0.4 + (1.0 - is_stone) * 0.06 + (an.y > 0.4 ? 0.12 : 0.0));
			col = mix(col, vec3(0.13, 0.15, 0.045) * mix(0.7, 1.3, n2.g), ms * built_moss);
		}
		// darker and damper at the foot, stains run down from sills and eaves
		float foot = smoothstep(1.3, 0.0, h + (n2.r - 0.5) * 1.3);
		col *= mix(vec3(1.0), vec3(0.72, 0.70, 0.64), foot * smoothstep(-2.6, -0.6, h) * built_b.z * (0.7 + wear * 0.6));
		float sst = texture(noise_tex, vec2(suv.x * 0.55, suv.y * 0.022 + 0.4)).r;
		col *= mix(vec3(1.0), vec3(0.72, 0.70, 0.66), smoothstep(0.45, 0.62, sst) * smoothstep(top_y - base_y, 0.5, h) * built_b.w * (0.5 + wear));
		if (an.y < 0.5 && built_inst < 0.5) {
			float below = roof_d >= 0.0 ? roof_d : top_y - wpos.y;
			float ln = 1.0 - smoothstep(roof_shade_k.x * 0.35, roof_shade_k.x, below);
			float fd = 1.0 - smoothstep(0.0, roof_shade_k.z, below);
			col = mix(col, col * roof_shade_col, max(ln * roof_shade_k.y, fd * fd * roof_shade_k.w) * step(-0.05, below));
		}
		if (an.y < 0.5) {
			// the wall's own directions, not the model's: right along the wall, up the wall
			vec3 bn = textureGrad(stone_nrm, q * k + low * vec2(0.31, 0.17), dx * k, dy * k).rgb * 2.0 - 1.0;
			bn.z = sqrt(max(0.05, 1.0 - dot(bn.xy, bn.xy)));
			bn.xy *= built_a.z * (1.0 - pl * 0.75);
			vec3 along = vec3(way.x, 0.0, way.y);
			vec3 wn = normalize(along * bn.x + vec3(0.0, 1.0, 0.0) * bn.y + wnrm * max(bn.z, 0.2));
			vec3 vn = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz);
			NORMAL = vn;
		}
		ALBEDO = col * COLOR.rgb;
		ROUGHNESS = mix(0.82, 0.97, n2.g);
		SPECULAR = 0.2;
	} else {

	vec3 base = tint;
	if (ground_h > 0.0 && h < ground_h) {
		base = ground_tint;
	}
	vec2 way = normalize(vec2(-wnrm.z, wnrm.x) + vec2(1e-5, 0.0));      // BRUSH1: along the wall whichever way it faces
	if (way.x + way.y * 0.3 < 0.0) way = -way;
	vec2 suv = vec2(dot(wpos.xz, way), wpos.y);
	vec2 suv_dx = dFdx(suv);
	vec2 suv_dy = dFdy(suv);
	vec3 nz = texture(noise_tex, uv * 0.045).rgb;
	vec3 nz2 = texture(noise_tex, uv * 0.17 + vec2(0.37, 0.11)).rgb;
	float lum = dot(texture(detail_tex, uv * 0.22).rgb, vec3(0.333));

	// plaster fallen away: brick shows, mostly low down and where worn
	float low_bias = smoothstep(4.5, 0.3, h) * 0.16;
	float m = nz.g * 0.55 + nz2.b * 0.45 + low_bias + (wear - 0.5) * 0.22;
	float patch_mask = smoothstep(0.685, 0.70, m);
	float rim = smoothstep(0.655, 0.685, m) * (1.0 - patch_mask);
	vec4 brk = vec4(0.0);
	float m_dx = dFdx(m);
	float m_dy = dFdy(m);
	vec2 uv_dx = dFdx(uv);
	vec2 uv_dy = dFdy(uv);
	if (wall_broken > 0.5 && an.y < 0.5) {      // L2: a broken edge with some depth, paler plaster round it
		patch_mask = 0.0;
		rim = 0.0;
		if (m > 0.55) {
			brk = plaster_break(noise_tex, m, 0.692, uv, uv_dx, uv_dy, m_dx, m_dy);
			patch_mask = brk.x;
		}
	}
	vec2 buv = vec2(uv.x, uv.y) * 0.55;
	vec3 brick = vec3(0.0);
	if (patch_mask > 0.0) {                                   // (BRUSH1: looked at only where it shows)
		brick = textureGrad(brick_tex, buv, uv_dx * 0.55, uv_dy * 0.55).rgb * vec3(1.15, 0.95, 0.85) + 0.04;
	}
	if (wall_broken > 0.5) {                                  // brick deep in, sandy undercoat still on it round the edge
		brick = mix(mix(brick, vec3(0.50, 0.40, 0.30), 0.30), vec3(0.62, 0.52, 0.39) * (0.8 + 0.4 * nz2.r), brk.y * 0.85);
	}

	vec3 col = painted(base, uv, h, nz, nz2, lum);
	if (an.y < 0.5) {               // BRUSH1: the strokes of the lime brush; none where the plaster has fallen off
		vec3 br = brush_marks(suv, suv_dx, suv_dy, nz2.g * 0.6 + nz.b * 0.4, 1.0 - patch_mask);
		col *= br.z;
		vec3 lean = vec3(way.x * br.x, br.y, way.y * br.x);
		NORMAL = normalize(NORMAL - (VIEW_MATRIX * vec4(lean, 0.0)).xyz);
	}
	col = mix(col, col * 1.10 + 0.03, rim * 0.6);
	col = mix(col, brick * 0.80, patch_mask * step(0.5, 1.0 - an.y));
	if (brk.x + brk.z + abs(brk.w) > 0.0) {
		col = mix(col, mix(col, vec3(0.92, 0.88, 0.80), 0.30) * 1.03, brk.z * 0.65);
		col *= brk.w < 0.0 ? 1.0 + 0.55 * brk.w : 1.0 + 0.16 * brk.w;
	}
	if (an.y < 0.5) {               // E1: last, once, over plaster, brick and stone alike
		float below = roof_d >= 0.0 ? roof_d : top_y - wpos.y;
		float ln = 1.0 - smoothstep(roof_shade_k.x * 0.35, roof_shade_k.x, below);
		float fd = 1.0 - smoothstep(0.0, roof_shade_k.z, below);
		float k = max(ln * roof_shade_k.y, fd * fd * roof_shade_k.w) * step(-0.05, below);
		col = mix(col, col * roof_shade_col, k);
	}
	ALBEDO = mix(col * COLOR.rgb, rained_on(col * COLOR.rgb, wnrm.y), 0.3);
	ROUGHNESS = 0.95;
	SPECULAR = 0.15;
	}
}
