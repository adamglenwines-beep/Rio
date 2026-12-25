shader_type spatial;
// Limewashed plaster wall. One tint per house, with tone varying inside each wall:
// soft mottling, faded patches, damp at the foot, shade under the eaves, and a few
// patches where the plaster has fallen away and brick shows.
// v1.16 "painted walls": a muted tint, a top-to-foot gradient, brushy two-tone limewash,
// repainted rectangles, rain streaks from the eaves and a damp, greenish foot. The project
// setting wall_paint (0 = plain v1.15 look, 1 = painted) switches every wall at once.

#include "res://shaders/plaster_break.gdshaderinc"
global uniform float wall_paint;
// v1.51 "stains that know the windows": 1 = on, 0 = the v1.50 look.
global uniform float wall_stains;
// E1 (16 Dec 2026) "shade under the roof edges": 1 = a narrow dark line close under the roof and a softer fade below it,
// put on last for every kind of wall (plaster, brick, bare stone) in a warm dark brown; it follows the roof's slope on a
// gable. 0 = as before (the old weak band of the top 1.1 m). Numbers in data/kit.json roof_shade.
global uniform float roof_shade;
global uniform vec4 roof_shade_k;      // line metres, line strength, fade metres, fade strength
global uniform vec3 roof_shade_col : source_color;
// Each kit wall piece carries where its opening is, written into the model's two spare
// texture coordinates by tools/kit/make_kit.py (quarter metres; see `opening` below).
// wall_kind: 1 = a wall with windows or doors, 0 = a blank wall (set per wall by kit_house.gd).
uniform float wall_kind = 1.0;
uniform vec4 stain_a = vec4(0.55, 0.5, 0.6, 0.7);   // sill streaks, fitted patches, rust, flaking
uniform vec4 stain_b = vec4(0.65, 1.3, 0.12, 0.0);  // blank-wall share, streak length (m), keep-clear round openings

uniform vec3 tint : source_color = vec3(0.88, 0.55, 0.43);
uniform vec3 ground_tint : source_color = vec3(0.9, 0.86, 0.78);
uniform float ground_h = 0.0;        // > 0: ground floor uses ground_tint up to this height
uniform float base_y = 0.0;
uniform float top_y = 9.0;
uniform float bare = 0.0;            // M4: 1 = no plaster at all: brick_tex (a stone wall then) covers the wall
uniform vec3 bare_tint : source_color = vec3(1.0);
uniform float wear = 0.35;           // 0 fresh .. 1 very worn
uniform sampler2D detail_tex : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D brick_tex : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform sampler2D stone_nrm : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;   // W1: bumps for bare stone
uniform float stone_test = 0.0;      // W1: 1 = bare stone gets bumps, rough spots, a damp foot and streaks, and a size and colour of its own
uniform sampler2D stone_b : source_color, repeat_enable, filter_linear_mipmap_anisotropic;   // W2: other stones
uniform sampler2D stone_c : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform float stone_types = 0.0;     // W2: 1 = each bare stone house takes one of three stones, in its own island's colour
uniform vec3 stone_share = vec3(0.5, 0.3, 0.2);   // W2: how often each of the three is taken

// H1 (stone and quay run): the Level 1 stone house: brick_tex is then a built wall with its joints in the alpha (0 in the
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
varying vec3 lpos;      // place in the piece's own metres
varying vec3 join_l;    // random numbers at the joins with the neighbouring bays: both
varying vec3 join_r;    // neighbours read the same spot, so a patch can cross the join
// In the piece's own metres, opening centred on x = 0, y up from the piece's floor: half width
// of the opening, sill height, head height, half width of the bay. All 0 = a wall drawn in
// code (knows nothing); w above 3 = a corner piece.
varying flat vec4 opening;
varying flat vec3 piece_rnd;   // random numbers for this piece
varying float roof_d;          // E1: a gable's distance below the roof (metres), carried in the vertex colour's alpha; -1 = use top_y

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize(mat3(MODEL_MATRIX) * NORMAL);
	lpos = VERTEX;
	opening = vec4(UV, UV2) * 4.0;
	v_house = built_inst > 0.5 ? INSTANCE_CUSTOM.xyz : vec3(built_r, base_y, 1.0);
	roof_d = COLOR.a < 0.5 ? COLOR.a * 16.0 : -1.0;
	vec3 o = MODEL_MATRIX[3].xyz;
	piece_rnd = textureLod(noise_tex, vec2(o.x * 0.61 + o.z, o.y + o.z * 0.47) * 0.211 + vec2(0.43, 0.09), 0.0).rgb;
	vec3 ax = MODEL_MATRIX[0].xyz * opening.w;
	vec3 jl = o - ax;
	vec3 jr = o + ax;
	join_l = textureLod(noise_tex, vec2(jl.x + jl.z * 0.73, jl.y * 0.61 + jl.z * 0.31) * 0.137 + vec2(0.21, 0.67), 0.0).rgb;
	join_r = textureLod(noise_tex, vec2(jr.x + jr.z * 0.73, jr.y * 0.61 + jr.z * 0.31) * 0.137 + vec2(0.21, 0.67), 0.0).rgb;
}

vec3 sat(vec3 c, float k) {
	float l = dot(c, vec3(0.30, 0.59, 0.11));
	return mix(vec3(l), c, k);
}

// The painted look. base = the house tint; uv = metres along and up the wall; h = height
// above the foot; nz, nz2 = soft noise at two sizes; lum = fine plaster grain.
// rect_k = how strong the repainted rectangles are; rain_k = the same for rain streaks.
vec3 painted(vec3 base, vec2 uv, float h, vec3 nz, vec3 nz2, float lum, float rect_k, float rain_k) {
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
	col = mix(col, patch_col, box * on * 0.60 * rect_k);
	// fine grain and mottling
	col *= mix(0.90, 1.06, lum);
	col *= mix(0.93, 1.05, nz2.r);
	// rain streaks: thin, vertical, strongest under the eaves and fading down the wall
	float st = texture(noise_tex, vec2(uv.x * 0.55, uv.y * 0.022 + 0.4)).r;
	float st2 = texture(noise_tex, vec2(uv.x * 1.9 + 0.3, uv.y * 0.05)).g;
	float streak = smoothstep(0.40, 0.60, st * 0.65 + st2 * 0.35);
	float from_top = smoothstep(span * 0.62 + 2.0, 0.3, top_y - wpos.y);
	col = mix(col, col * vec3(0.66, 0.66, 0.64), streak * from_top * (0.34 + wear * 0.40) * rain_k);
	// damp foot: darker, greyer, slightly green, with a ragged tide line and splash above it
	float foot = smoothstep(1.7, 0.0, h + (nz2.r - 0.5) * 1.5);
	col = mix(col, sat(col, 0.60) * vec3(0.62, 0.66, 0.58), foot * (0.60 + wear * 0.30));
	float tide = smoothstep(0.35, 0.0, abs(h - 1.25 - (nz2.r - 0.5) * 1.5)) * 0.10;
	col = mix(col, chalk, tide * wear);
	// shade tucked under the eaves (E1 replaces it when on)
	col *= mix(1.0, 0.74, smoothstep(top_y - 1.1, top_y - 0.1, wpos.y) * (1.0 - roof_shade));
	return col;
}

vec3 stone_pick(vec2 suv, float r) {
	vec3 a = texture(brick_tex, suv).rgb;
	if (stone_types < 0.5) return a;
	// keep the island's own stone colour: each picture is brought to the first one's average brightness
	float ma = dot(textureLod(brick_tex, vec2(0.5), 20.0).rgb, vec3(0.333));
	if (r < stone_share.x) return a;
	if (r < stone_share.x + stone_share.y) {
		vec3 b = texture(stone_b, suv * 0.8).rgb;
		return b * ma / max(dot(textureLod(stone_b, vec2(0.5), 20.0).rgb, vec3(0.333)), 0.05);
	}
	vec3 c = texture(stone_c, suv * 0.6).rgb;
	return c * ma / max(dot(textureLod(stone_c, vec2(0.5), 20.0).rgb, vec3(0.333)), 0.05);
}

void fragment() {
	vec3 an = abs(wnrm);
	vec2 uv = an.y > 0.7 ? wpos.xz : vec2(wpos.x * an.z + wpos.z * an.x, wpos.y);
	float h = wpos.y - base_y;
	if (built > 0.5 && bare > 0.5) {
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
		if (roof_shade > 0.001 && an.y < 0.5 && built_inst < 0.5) {
			float below = roof_d >= 0.0 ? roof_d : top_y - wpos.y;
			float ln = 1.0 - smoothstep(roof_shade_k.x * 0.35, roof_shade_k.x, below);
			float fd = 1.0 - smoothstep(0.0, roof_shade_k.z, below);
			col = mix(col, col * roof_shade_col, max(ln * roof_shade_k.y, fd * fd * roof_shade_k.w) * roof_shade * step(-0.05, below));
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
	float eave = smoothstep(top_y - 1.1, top_y - 0.1, wpos.y) * (1.0 - roof_shade);   // (E1 replaces it when on)
	col *= mix(1.0, 0.74, eave);

	// plaster fallen away: brick shows, mostly low down and where worn
	float low_bias = smoothstep(4.5, 0.3, h) * 0.16;
	float m = nz.g * 0.55 + nz2.b * 0.45 + low_bias + (wear - 0.5) * 0.22;
	// v1.51: what this piece of wall knows about itself
	float st_on = wall_stains * step(an.y, 0.5);
	float kit = step(0.01, opening.w);                    // a kit piece (it knows its opening)
	float corner = step(3.0, opening.w);
	float is_front = kit * wall_kind;                     // a wall with openings
	float is_blank = kit * (1.0 - wall_kind);             // a kit wall with none
	float on_face = step(abs(lpos.z), 0.02);              // the flat of the wall, not a reveal
	float hw = opening.x;
	float lx = lpos.x;
	float ly = lpos.y;
	float has_open = step(0.01, hw);
	// bare brick keeps clear of windows and doors, and blank walls get a little less of it
	float near_open = has_open * step(abs(lx), hw + 0.32) * step(opening.y - 0.32, ly) * step(ly, opening.z + 0.38);
	m -= st_on * (near_open * stain_b.z + is_blank * (1.0 - stain_b.x) * 0.10);
	float rect_k = mix(1.0, (1.0 - is_front) * mix(1.0, stain_b.x, is_blank), wall_stains);
	float rain_k = mix(1.0, mix(1.0, stain_b.x, is_blank), wall_stains);
	float patch_mask = max(smoothstep(0.685, 0.70, m), bare);
	float rim = smoothstep(0.655, 0.685, m) * (1.0 - patch_mask);
	vec4 brk = vec4(0.0);
	float m_dx = dFdx(m);
	float m_dy = dFdy(m);
	vec2 uv_dx = dFdx(uv);
	vec2 uv_dy = dFdy(uv);
	if (wall_broken > 0.5 && bare < 0.5 && an.y < 0.5) {      // L2: a broken edge with some depth, paler plaster round it
		patch_mask = 0.0;
		rim = 0.0;
		if (m > 0.55) {
			brk = plaster_break(noise_tex, m, 0.692, uv, uv_dx, uv_dy, m_dx, m_dy);
			patch_mask = brk.x;
		}
	}
	vec2 buv = vec2(uv.x, uv.y) * 0.55;
	float house_r = fract(sin(top_y * 12.9898 + base_y * 78.233 + tint.r * 37.7) * 43758.5);   // W1/W2: one number per house
	buv *= mix(1.0, mix(0.82, 1.22, house_r), bare * stone_test);
	vec3 brick = mix(texture(brick_tex, buv).rgb * vec3(1.15, 0.95, 0.85) + 0.04, stone_pick(buv * 0.7, house_r) * bare_tint * mix(1.0, mix(0.9, 1.08, house_r), stone_test), bare);
	if (wall_broken > 0.5) {                                  // brick deep in, sandy undercoat still on it round the edge
		brick = mix(mix(brick, vec3(0.50, 0.40, 0.30), 0.30), vec3(0.62, 0.52, 0.39) * (0.8 + 0.4 * nz2.r), brk.y * 0.85);
	}
	col = mix(col, col * 1.12 + 0.03, rim * 0.6);
	col = mix(col, brick * 0.85, patch_mask * step(0.5, 1.0 - an.y));

	if (wall_paint > 0.001) {
		vec3 pc = painted(base, uv, h, nz, nz2, lum, rect_k, rain_k);
		pc = mix(pc, pc * 1.10 + 0.03, rim * 0.6);
		pc = mix(pc, brick * 0.80, patch_mask * step(0.5, 1.0 - an.y));
		col = mix(col, pc, wall_paint);
	}
	if (brk.x + brk.z + abs(brk.w) > 0.0) {
		col = mix(col, mix(col, vec3(0.92, 0.88, 0.80), 0.30) * 1.03, brk.z * 0.65);
		col *= brk.w < 0.0 ? 1.0 + 0.55 * brk.w : 1.0 + 0.16 * brk.w;
	}
	if (st_on > 0.001) {
		float wk = smoothstep(0.08, 0.75, wear);          // rich near clean, poor patchy
		float keep = 1.0 - patch_mask;                    // nothing paints over bare brick
		vec3 chalk = mix(col, vec3(0.90, 0.86, 0.76), 0.55);
		float e = 0.03 + (nz2.b - 0.5) * 0.03;
		float fx = is_front * on_face * st_on * keep;
		// -- repainted patches that fit the wall: the panel under a sill, and the pier between
		//    two openings (it carries on into the next bay)
		float sill = opening.y;
		float win = has_open * step(0.3, sill);
		float apron_on = step(fract(piece_rnd.r * 5.3), 0.12 + 0.45 * wk) * win;
		float ax0 = hw + 0.10 + (nz2.r - 0.5) * 0.04;
		float apron = smoothstep(ax0 + e, ax0 - e, abs(lx)) * smoothstep(0.10 - e, 0.10 + e, ly) * smoothstep(sill + e, sill - e, ly);
		vec3 fresh = sat(col, 1.12) * 1.06;
		col = mix(col, mix(fresh, chalk, step(0.5, fract(piece_rnd.g * 9.1))), apron * apron_on * stain_a.y * fx);
		vec3 jn = lx > 0.0 ? join_r : join_l;
		float pier_on = step(0.56 - 0.16 * wk, jn.r) * (1.0 - corner);
		float px0 = mix(opening.w - 0.5, hw + 0.20, has_open);
		float py0 = mix(0.2, 1.0, jn.g);
		float py1 = py0 + mix(0.9, 1.7, jn.b);
		float pier = smoothstep(px0 - e, px0 + e, abs(lx)) * smoothstep(py0 - e, py0 + e, ly) * smoothstep(py1 + e, py1 - e, ly);
		col = mix(col, mix(fresh, chalk, step(0.5, jn.b)), pier * pier_on * stain_a.y * fx);
		// -- dirt washed off the sill: a drip line under it and a streak down from each end
		vec3 dirt = col * vec3(0.52, 0.50, 0.46);
		float dy = sill - ly;
		float slen = stain_b.y * mix(0.45, 1.25, fract(piece_rnd.b * 7.0 + step(0.0, lx) * 0.37));
		float sdx = abs(lx) - (hw + 0.10) + (nz2.g - 0.5) * 0.08;
		float sw = 0.05 + 0.10 * clamp(dy / slen, 0.0, 1.0);
		float streak = exp(-sdx * sdx / (sw * sw)) * smoothstep(-0.03, 0.05, dy) * smoothstep(slen, 0.0, dy);
		float drip = step(abs(lx), hw + 0.12) * smoothstep(0.0, 0.03, dy) * smoothstep(0.38 + (nz2.r - 0.5) * 0.3, 0.03, dy) * 0.6;
		col = mix(col, dirt, max(streak, drip) * win * stain_a.x * (0.35 + 0.65 * wk) * fx);
		// -- rust run down the wall from where a balcony's railing is fixed into it
		float is_balc = has_open * step(0.03, sill) * step(sill, 0.08);
		float rdy = 1.05 - ly;
		float rdx = abs(lx) - (opening.w - 0.12) + (nz2.g - 0.5) * 0.05;
		float rw = 0.03 + 0.07 * clamp(rdy, 0.0, 1.0);
		float rust = exp(-rdx * rdx / (rw * rw)) * smoothstep(-0.04, 0.03, rdy) * smoothstep(1.25, 0.2, rdy);
		col = mix(col, mix(col, vec3(0.40, 0.20, 0.09), 0.8), rust * is_balc * stain_a.z * (0.35 + 0.65 * wk) * fx);
		// -- paint flaking to the paler coat below: at the foot, under the eaves, at corners
		//    and a little along the edges of openings
		float edge_d = max(abs(lx) - hw, max(opening.y - ly, ly - opening.z));
		float zone = max(max(smoothstep(1.3, 0.15, h), smoothstep(top_y - 1.5, top_y - 0.35, wpos.y) * 0.8),
			max(corner, has_open * on_face * smoothstep(0.22, 0.04, edge_d) * 0.55));
		float fn = texture(noise_tex, uv * 0.47 + vec2(0.13, 0.57)).r * 0.65 + texture(noise_tex, uv * 1.9 + vec2(0.71, 0.33)).g * 0.35;
		float th = mix(0.80, 0.56, zone * wk);
		float flake = smoothstep(th, th + 0.012, fn) * smoothstep(0.08, 0.30, zone * wk);
		col = mix(col, mix(col, vec3(0.88, 0.84, 0.76), 0.45) * 1.02, flake * stain_a.w * st_on * keep);
	}
	if (stone_test > 0.5 && bare > 0.5 && an.y < 0.5) {     // W1: bare stone gets a damp foot, streaks from the sills, bumps
		col = mix(col, col * vec3(0.66, 0.64, 0.60), foot * (0.45 + wear * 0.35));
		float sst = texture(noise_tex, vec2(uv.x * 0.55, uv.y * 0.022 + 0.4)).r;
		float sk = smoothstep(0.45, 0.62, sst) * smoothstep(top_y - base_y, 0.5, h) * 0.25;
		col = mix(col, col * vec3(0.74, 0.72, 0.68), sk * (0.4 + wear * 0.6));
		NORMAL_MAP = texture(stone_nrm, buv * 0.7).rgb;
		NORMAL_MAP_DEPTH = 1.2;
	}
	if (roof_shade > 0.001 && an.y < 0.5) {               // E1: last, once, over plaster, brick, stone and stains alike
		float below = roof_d >= 0.0 ? roof_d : top_y - wpos.y;
		float ln = 1.0 - smoothstep(roof_shade_k.x * 0.35, roof_shade_k.x, below);
		float fd = 1.0 - smoothstep(0.0, roof_shade_k.z, below);
		float k = max(ln * roof_shade_k.y, fd * fd * roof_shade_k.w) * roof_shade * step(-0.05, below);
		col = mix(col, col * roof_shade_col, k);
	}
	ALBEDO = col * COLOR.rgb;
	ROUGHNESS = mix(0.95, mix(0.72, 1.0, nz2.g), bare * stone_test);
	SPECULAR = 0.15;
	}
}
