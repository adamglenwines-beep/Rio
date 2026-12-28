shader_type spatial;
#include "res://shaders/first_pass.gdshaderinc"
#include "res://shaders/picture_means.gdshaderinc"
// Piazza look run, PL3 (20 Dec 2026): the piazza's floor of slabs or cobbles. Grown from ground.gdshader
// (the same names, so main.gd's parallax switch still reaches it). What is new:
//  - map_tex: red = height, green = a grey that differs from stone to stone, blue = joint.
//    Each stone is tinted a little differently from the next (vary).
//  - the picture is laid twice, the second time turned and shifted, and a broad noise chooses between
//    them stone by stone, so no repeat can be found;
//  - earth: earth shows in the joints, and with more of it over the lower stones (town level 1);
//  - the stones stay readable further away than the old floor, which melted into one colour from 22 m.

uniform sampler2D col_tex : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D nrm_tex : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec3 tint : source_color = vec3(1.0);
uniform vec3 calm_col : source_color = vec3(0.60, 0.56, 0.50);
uniform float tex_scale = 0.3;
uniform float contrast = 0.6;
uniform float calm_start = 22.0;
uniform float calm_end = 85.0;
uniform sampler2D hgt_tex : hint_default_white, repeat_enable, filter_linear_mipmap_anisotropic;
uniform int parallax_mode = 0;
uniform float vertex_shade = 0.0;      // 1 = multiply the mesh's baked shading (vertex colour) in (W1 piazzas)
uniform float parallax_depth = 0.05;   // metres between sett tops and joints
uniform sampler2D map_tex : hint_default_white, repeat_enable, filter_linear_mipmap;   // (plain filtering: it only says where stones and joints are)
uniform float vary = 0.2;              // how much lighter or darker one stone is than the next
uniform float warm = 0.05;             // how far one stone's tint drifts from the next
uniform float earth = 0.1;             // 0 = clean joints; 0.5 = earth over the lower half of the stones
uniform vec3 earth_col : source_color = vec3(0.50, 0.40, 0.28);
uniform float joint_dark = 0.75;       // how dark the joints are shaded
uniform float bump = 1.0;
uniform vec3 tex_mean : source_color = vec3(0.2, 0.2, 0.2);   // the colour picture's average in linear light: the picture gives light and dark, tint gives the colour
uniform float hue_keep = 0.5;          // how much of the picture's own colour differences are kept
uniform float punch = 0.6;             // how strongly the picture's light and dark come through
uniform float keep_far = 0.5;          // how much of the pattern is still drawn far away
uniform float second = 1.0;            // 1 = the second, turned laying is mixed in (hides the repeat); 0 = one laying

// PL4, edges and wear (wear = 1 turns it on; the mesh says how near the edge each point is)
uniform float wear = 0.0;
uniform float dirt = 0.3;              // how much darker the floor is at its edge
uniform float edge_earth = 0.15;       // extra earth at the edge
uniform float weeds = 0.6;             // how much green grows in the joints at the edge
uniform vec3 weed_col : source_color = vec3(0.36, 0.42, 0.2);
uniform vec4 tracks[6];                // worn tracks: from an entrance (x, z) to the well (x, z)
uniform int track_n = 0;
uniform float track_w = 1.1;           // half the width of a worn track, metres
uniform float track_light = 0.12;      // how much paler a worn track is
uniform float track_smooth = 0.5;      // how far a track's stones are worn toward one even colour
uniform float skirt_gap = 2.0;         // no ragged edge within this many metres of an entrance

// LOOK3, second round (28 Dec 2026), life = 1: large soft differences on a piazza's floor, never between one stone and the next: paler where people walk (from stall to stall, to the
// stairs and the lanes), dirtier under the stalls and in a broad uneven band along the edge, a little moss on the side that lies in shade. Numbers: data/piazza_look.json calmer.life.
// UV.x is less than nothing further in than the edge band: metres from it (the piazza's own rings say it; field_drawing.gd _draw_well).
uniform float life = 0.0;
uniform vec4 ways[24];                 // from a stall (x, z) to where one walks on from it (x, z)
uniform int way_n = 0;
uniform float way_w = 1.7;             // half the width of a trodden way, metres
uniform float way_light = 0.1;         // how much paler it is
uniform float rest_dark = 0.08;        // how much darker the floor is where few walk
uniform float under_r = 1.9;           // how far round a stall's middle it is dirty, metres
uniform float under_dark = 0.2;
uniform float wide_m = 3.5;            // how far in the broad band along the edge reaches
uniform float wide_dark = 0.2;
uniform float cloud = 0.1;             // how much lighter or darker one part of the floor is than another
uniform float moss = 0.3;
uniform vec3 grime : source_color = vec3(0.9, 0.8, 0.66);   // what a darkened floor is multiplied by, so that dirt is brown and not grey

uniform vec3 lift = vec3(1.0);         // LOOK23C: the whole floor times this

// Y3 (26 Dec 2026), sandy = 1: this paving ends at open ground (scripts/sand_edge.gd). UV = how near two edges this spot is: 0 = `reach` inside, 1 = on the
// edge, sand_far = on the outer side of the strip beyond it. Sand lies in the joints first, then over the low stones, then over all but a few; beyond the edge
// where the sand lies nothing is drawn, so it is the ground itself that shows between the last stones. COLOR.g = how high the paving stands over the ground here
// (1 = not at all, 0 = 40 cm): as long as it does, the sand itself is drawn, a small bank down to the ground, and the holes begin where that meets the ground.
uniform float sandy = 0.0;
uniform float sand_far = 1.7;
uniform float sand_gap = 0.04;
uniform vec3 sand_col : source_color = vec3(0.74, 0.66, 0.52);      // the sand is the trodden ground beside it: its colour, its grain and its change with the hour (field.gdshader, `packed`)
uniform sampler2D sand_tex : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform float sand_tile = 4.0;
uniform vec3 g_packed = vec3(1.0);
uniform vec4 sand_rise = vec4(0.1, 0.6, 1.05, 0.5);     // how high the sand stands inside, on the edge and at the outer side (1 = over the highest stone), and how ragged that is

// KA3 (27 Dec 2026), seam = 1: a piazza's slabs that run out among a lane's cobbles (scripts/meet_stone.gd, runs_out). UV.x = 0 at the piazza's edge, 1 where they end. A slab
// lies there or not as a whole, by its own number; between them nothing is drawn, so the cobbles show.
uniform float seam = 0.0;
uniform float seam_from = 0.8;

varying vec3 wpos;
varying vec2 edge_uv;                  // x: 0 a metre or more inside, 1 at the edge; y: 0 on the floor, 0 to 1 across the ragged strip outside it

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	edge_uv = UV;
}


// Parallax: slide the texture by its height map so raised stones shift against the joints.
// mode 1 = offset limiting (one lookup, capped slide); mode 2 = occlusion (steps along the view ray).
vec2 parallax_uv(sampler2D ht, vec2 uv, vec3 vts, float depth_uv, int mode) {
	if (mode == 1) {
		float d = 1.0 - texture(ht, uv).r;
		return uv - vts.xy * d * depth_uv;
	}
	vec2 gx = dFdx(uv);
	vec2 gy = dFdy(uv);
	float layers = mix(28.0, 10.0, clamp(vts.z, 0.0, 1.0));
	float stp = 1.0 / layers;
	vec2 duv = vts.xy / max(vts.z, 0.22) * depth_uv * stp;
	vec2 p = uv;
	float ray = 0.0;
	float d = 1.0 - textureGrad(ht, p, gx, gy).r;
	float prev_d = d;
	for (int i = 0; i < 28; i++) {
		if (ray >= d) {
			break;
		}
		prev_d = d;
		p -= duv;
		ray += stp;
		d = 1.0 - textureGrad(ht, p, gx, gy).r;
	}
	float after = d - ray;
	float before = prev_d - (ray - stp);
	float w = clamp(after / (after - before - 0.0001), 0.0, 1.0);
	return p + duv * w;
}

// One laying of the floor at uv: colour, bumps and the packed map.
void laying(vec2 uv, out vec3 c, out vec3 n, out vec3 m) {
	c = texture(col_tex, uv).rgb;
	n = texture(nrm_tex, uv).rgb;
	m = texture(map_tex, uv).rgb;
}

void fragment() {
	vec2 uv = wpos.xz * tex_scale;
	float dist = length(wpos - CAMERA_POSITION_WORLD);
	float detail = 1.0 - smoothstep(calm_start, calm_end, dist);
	float pfade = 1.0 - smoothstep(18.0, 45.0, dist);
	vec2 slide = vec2(0.0);
	if (parallax_mode > 0 && pfade > 0.0) {
		vec3 v = normalize(CAMERA_POSITION_WORLD - wpos);
		slide = parallax_uv(map_tex, uv, vec3(v.x, v.z, v.y), parallax_depth * tex_scale * pfade, parallax_mode) - uv;
	}
	vec3 c1; vec3 n1; vec3 m1;
	laying(uv + slide, c1, n1, m1);
	vec3 c = c1; vec3 nm = n1; vec3 m = m1;
	if (second > 0.5) {
		// the second laying: turned a quarter and a bit, a little bigger, shifted
		vec2 uv2 = vec2(uv.y * 0.93 + 0.37, -uv.x * 0.93 + 0.61);
		vec3 c2; vec3 n2; vec3 m2;
		laying(uv2 + vec2(slide.y, -slide.x), c2, n2, m2);
		float pick = texture(noise_tex, wpos.xz * 0.021 + vec2(0.13, 0.57)).r * 0.6 + texture(noise_tex, wpos.xz * 0.006).g * 0.4;
		// each laying keeps whole patches some metres across; where two patches meet, the higher stone of the
		// two wins, so the change-over runs along stone edges and never fades through a stone
		float w = smoothstep(-0.03, 0.03, (pick - 0.5) * 3.0 + (m2.r - m1.r) * 0.6);
		c = mix(c1, c2, w);
		m = mix(m1, m2, w);
		n2.xy = vec2(n2.y, 1.0 - n2.x);                     // its bumps turn with it
		nm = mix(n1, n2, w);
	}
	// one stone a little lighter, darker, warmer or cooler than the next
	float id = m.g;
	if (seam > 0.5) {
		float q = edge_uv.x + (texture(noise_tex, wpos.xz * 0.31).g - 0.5) * 0.35 * smoothstep(0.0, 0.3, edge_uv.x);
		float lot = fract(id * 7.31 + 0.2);
		float stays = seam_from * (1.0 - q) * (1.0 - q) + 0.12 * (1.0 - q);
		if (lot > stays || (m.b > 0.5 && q > 0.12)) {
			discard;
		}
	}
	float tone = 1.0 + (id - 0.5) * 2.0 * vary * (1.0 - m.b);
	float drift = (fract(id * 7.31) - 0.5) * 2.0 * warm;
	float lm = dot(tex_mean, vec3(0.299, 0.587, 0.114));
	float lc = dot(c, vec3(0.299, 0.587, 0.114));
	vec3 hue = (c / max(lc, 0.004)) / (tex_mean / lm);
	vec3 tex = tint * pow(clamp(lc / lm, 0.25, 1.7), punch) * mix(vec3(1.0), hue, hue_keep) * tone * vec3(1.0 + drift, 1.0, 1.0 - drift);
	tex *= mix(1.0, joint_dark, m.b * detail);
	// PL4: how near the edge, how worn by feet, and the ragged strip outside the edge
	float ed = 0.0;
	float tr = 0.0;
	float strip = 0.0;
	float wn = 0.5;
	if (wear > 0.5) {
		wn = texture(noise_tex, wpos.xz * 0.11 + vec2(0.71, 0.23)).g;
		vec2 q = wpos.xz + (texture(noise_tex, wpos.xz * 0.05).rb - 0.5) * 1.0;      // tracks wander a little
		float gate = 1000.0;
		for (int i = 0; i < track_n; i++) {
			vec2 a = tracks[i].xy;
			vec2 ab = tracks[i].zw - a;
			float t = clamp(dot(q - a, ab) / max(dot(ab, ab), 0.0001), 0.0, 1.0);
			tr = max(tr, 1.0 - smoothstep(track_w * 0.35, track_w, length(q - a - ab * t)));
			gate = min(gate, length(wpos.xz - a));
		}
		vec2 at_edge = seam > 0.5 ? vec2(0.0) : edge_uv;
		ed = clamp(at_edge.x + (wn - 0.5) * 0.7 * step(0.001, at_edge.x), 0.0, 1.0);
		ed = ed * ed * (1.0 - tr);
		float sk = at_edge.y;
		if (sk > 0.001) {
			if (gate < skirt_gap) {
				discard;                                          // a lane comes in here: the floor ends on its line
			}
			// the outermost stones lie whole or cut short over the ground; between and beyond them a strip of earth that frays out
			bool stone_here = m.b < 0.5 && id * 0.9 + 0.1 > sk;
			if (!stone_here) {
				if (wn * 0.8 + 0.1 < sk) {
					discard;
				}
				strip = 1.0;
			}
			ed = 1.0;
		}
	}
	float sand = 0.0;                                       // Y3: how much sand lies here
	if (sandy > 0.5) {
		float q = max(edge_uv.x, edge_uv.y);
		if (q > 0.0) {
			float s1 = texture(noise_tex, wpos.xz * 0.23 + vec2(0.17, 0.43), 1.0).g;       // it creeps further in at some places than at others
			float s2 = texture(noise_tex, wpos.xz * 0.9 + vec2(0.61, 0.05)).r;
			float go = q + ((s1 - 0.5) * 1.6 + (s2 - 0.5) * 0.7) * sand_rise.w * smoothstep(0.0, 0.5, q);
			float level = go < 1.0 ? mix(sand_rise.x, sand_rise.y, max(go, 0.0)) : mix(sand_rise.y, sand_rise.z, min((go - 1.0) / (sand_far - 1.0), 1.0));
			level *= smoothstep(0.0, 0.25, q);
			float stands = (1.0 - smoothstep(0.35, 0.9, m.b)) * (0.22 + 0.42 * id + 0.32 * m.r);     // how high the stones stand: each one its own
			level = max(level, smoothstep(sand_far - 0.12, sand_far, q) * 1.2);        // (none is cut off by the end of the strip)
			sand = smoothstep(-0.05, 0.05, level - stands);
			float over = (1.0 - COLOR.g) * 0.4 * (1.0 - clamp((q - 1.0) / (sand_far - 1.0), 0.0, 1.0));      // metres over the ground
			if (sand > 0.55 && go > 0.85 && over < sand_gap * (0.5 + s2)) {
				discard;
			}
			tex *= mix(1.0, 0.84, smoothstep(0.16, 0.02, stands - level) * smoothstep(0.35, 0.6, stands) * detail);      // (a soft shade where a stone goes under)
			tex = mix(tex, sand_col * g_packed, 0.28 * smoothstep(0.2, 1.2, q));                    // dust on the stones
		}
	}
	if (!FIRST_PASS) {                        // HI1: in the first of the two paintings only the holes and the direction are asked for
	// earth in the joints, and over the lower stones when there is more of it
	float e_noise = texture(noise_tex, wpos.xz * 0.09).b;
	float earth_here = (earth + ed * edge_earth) * (1.0 - 0.7 * tr);
	float lvl = earth_here * (0.6 + 0.8 * e_noise);
	float e_low = smoothstep(lvl + 0.06, lvl - 0.06, m.r);                       // over the lower stones
	float jt = 1.0 - earth_here * 2.2;
	float e_joint = smoothstep(jt, jt + 0.25, m.b);                              // filling the joints
	float e_gone = step(m.g, earth * 0.45) * smoothstep(0.35, 0.6, e_noise) * (1.0 - m.b);   // a stone missing here and there
	float e = max(max(max(e_low, e_joint), e_gone * (1.0 - tr)), strip);
	vec3 soil = earth_col * (0.85 + 0.3 * texture(noise_tex, wpos.xz * 0.9).r);
	tex = mix(tex, tint * (1.0 + track_light), tr * track_smooth);                  // feet wear the stones pale and even
	tex *= 1.0 - dirt * ed;                                                         // dirt gathers at the edge
	tex = mix(tex, soil, e * step(0.001, earth_here));
	vec3 ground = vec3(0.0);                                // Y3
	if (sand > 0.0) {
		ground = sand_col * g_packed * (0.9 + 0.2 * texture(noise_tex, wpos.xz * 0.8).r) * mix(vec3(1.0), texture(sand_tex, wpos.xz * 1.7 / sand_tile + vec2(0.4, 0.1)).rgb / MEAN_DRY, 0.55);
	}
	e = max(e, sand);
	float grow = ed * weeds * smoothstep(0.3, 0.6, texture(noise_tex, wpos.xz * 0.37 + vec2(0.3, 0.8)).r) * max(max(m.b, e), strip * 0.6);
	tex = mix(tex, weed_col * (0.7 + 0.6 * wn), clamp(grow, 0.0, 1.0));
	vec3 col = mix(calm_col, tex, clamp(contrast * mix(keep_far, 1.0, detail), 0.0, 1.0));
	// broad, soft patches: worn paths, damp, sun-bleached areas
	float b1 = texture(noise_tex, wpos.xz * 0.013).r;
	float b2 = texture(noise_tex, wpos.xz * 0.047 + vec2(0.37, 0.11)).g;
	col *= mix(0.90, 1.08, b1 * 0.65 + b2 * 0.35);
	col = mix(col, col * vec3(1.05, 1.0, 0.92), smoothstep(0.45, 0.8, b2) * 0.5);
	if (life > 0.5) {
		float n1 = texture(noise_tex, wpos.xz * 0.031 + vec2(0.55, 0.29)).g - 0.5;
		vec2 q = wpos.xz + vec2(b1 - 0.5, n1) * 2.4;                                 // no way runs straight
		float walk = 0.0;
		float under = 0.0;
		for (int i = 0; i < way_n; i++) {
			vec2 a = ways[i].xy;
			vec2 ab = ways[i].zw - a;
			vec2 d = q - a - ab * clamp(dot(q - a, ab) / max(dot(ab, ab), 0.0001), 0.0, 1.0);
			walk = max(walk, 1.0 - smoothstep(way_w * 0.2, way_w * 1.3, length(d)));
			under = max(under, 1.0 - smoothstep(under_r * 0.35, under_r, length(wpos.xz - a) + n1 * 1.2));
		}
		if (wear < 0.5) {
			for (int i = 0; i < track_n; i++) {
				vec2 a = tracks[i].xy;
				vec2 ab = tracks[i].zw - a;
				tr = max(tr, 1.0 - smoothstep(track_w * 0.35, track_w, length(q - a - ab * clamp(dot(q - a, ab) / max(dot(ab, ab), 0.0001), 0.0, 1.0))));
			}
		}
		walk = max(walk, tr) * (1.0 - under);
		float band = wear > 0.5 ? smoothstep(-wide_m, 0.0, min(edge_uv.x, 0.0) + n1 * wide_m * 0.9) : 0.0;     // (the round floor under the well lies in the middle: no edge)
		band *= 1.0 - 0.85 * walk;
		float dirty = under * under_dark + band * wide_dark + (1.0 - walk) * (1.0 - band) * rest_dark - n1 * 2.0 * cloud;
		col *= mix(vec3(1.0), grime, clamp(dirty * 2.5, 0.0, 1.0)) * (1.0 - max(dirty, -0.1)) * (1.0 + way_light * walk) * lift;
		// moss: on the south side, where what stands beside the piazza throws its shade on it; most in the joints
		vec2 out_dir = track_n > 0 ? normalize(wpos.xz - tracks[0].zw + vec2(0.001)) : vec2(0.0);
		float damp = band * smoothstep(0.0, 0.8, out_dir.y) * smoothstep(-0.08, 0.14, n1 + (b2 - 0.5) * 0.5) * (1.0 - walk);
		col = mix(col, weed_col * (0.75 + 0.5 * wn), damp * moss * mix(0.45, 1.0, m.b));
	}
	col *= mix(1.0, COLOR.r, vertex_shade);
	col = mix(col, ground, sand);
	ALBEDO = col;
	NORMAL_MAP = mix(nm, vec3(0.5, 0.5, 1.0), e * 0.8);
	NORMAL_MAP_DEPTH = bump * (0.35 + 0.65 * detail) * (1.0 - 0.5 * tr);
	ROUGHNESS = 0.92;
	SPECULAR = 0.3;
	}
}
