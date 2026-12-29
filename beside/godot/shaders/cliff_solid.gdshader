shader_type spatial;
render_mode diffuse_lambert_wrap, specular_disabled;         // rough stone: light reaches a little round a corner (by ROUGHNESS), nothing shines
#include "res://shaders/first_pass.gdshaderinc"
// D1 (plots, checks and cliffs run): the sea cliffs as solid rock (tools/cliffs/make_cliffs.py, scripts/cliffs.gd).
// Two pictures of each island's own rock lie on its skin, a dot every 10 cm or so (UV): face_n = which way the true rock looks there, straight in
// space, so that no triangle shows; face_m = light and dark in streaks, cream (over a half) and rust (under it), how much open air it sees. On them lie, finer, three
// pictures of real sea cliffs (tools/cliffs/scans.py): smooth faces, steep beds, broken rock. They lie on the face of the buttress a
// place belongs to, turned so that their beds run with its own, and on the sides of steps from the side.
// What each point knows: UV2 = which way its buttress runs and leans back; COLOR.r = how the beds run on its face, COLOR.g = smooth or broken (1:
// the broken rock at the foot), COLOR.b = how much it is rock (0 at its edge, where it is under the ground), COLOR.a = chance.
// Numbers: data/cliff_look.json solid.look
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
#include "res://shaders/picture_means.gdshaderinc"
#include "res://shaders/isles.gdshaderinc"
#include "res://shaders/shore_waves.gdshaderinc"
uniform sampler2D face_n : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D face_m : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D smooth_c : source_color, repeat_enable, filter_linear_mipmap_anisotropic;       // alpha: its thin dark cracks by themselves
uniform sampler2D smooth_n : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D beds_c : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D beds_n : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D broken_c : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D broken_n : repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec3 scan_m = vec3(20.0, 12.7, 8.1);   // metres each of the three covers
uniform vec2 at = vec2(0.0);                   // where the island lies
uniform sampler2D wear_tex : filter_linear, repeat_disable, hint_default_black;
uniform vec4 wear_rect = vec4(-140.0, -140.0, 0.0035714286, 0.0035714286);
uniform sampler2D cut_tex : filter_linear, repeat_disable, hint_default_black;
uniform vec4 cut_rect = vec4(-140.0, -140.0, 0.0035714286, 0.0035714286);
#include "res://shaders/cliff_gone.gdshaderinc"
uniform vec3 pale = vec3(0.47, 0.445, 0.40);
uniform vec3 dark = vec3(0.24, 0.232, 0.22);
uniform vec3 cream = vec3(0.62, 0.555, 0.44);
uniform vec3 rust = vec3(0.42, 0.27, 0.15);
uniform float cream_by = 0.55;
uniform float rust_by = 0.35;
uniform float streaks = 1.0;                           // light and dark: by the streaks down the face
uniform float big_by = 0.2;                            // and by great soft patches (much of it looks like folds in cloth)
uniform float stone = 1.0;                             // and by the stone's own picture, close by and far off
uniform float stone_far = 0.5;
uniform float hue = 0.5;                               // how much of the picture's own colour stays
uniform vec2 lines_by = vec2(0.12, 0.8);         // how much the stone's fine dark cracks show: where it is calm, where it is broken
uniform float bump = 1.0;                              // how rough the stone is
uniform vec2 beds_from = vec2(0.45, 0.75);             // where the rock is as broken as this, the steep beds show
uniform vec3 earth = vec3(0.29, 0.215, 0.135);         // what lies on level ledges and over the rock's rim: the bare earth of the ground beside it
uniform float rim_by = 0.6;                            // how far in it lies
uniform sampler2D dry_tex : source_color, repeat_enable, filter_linear_mipmap_anisotropic;      // the ground's own picture of it, and its size in metres
uniform float tile_near = 4.0;
uniform vec3 green = vec3(0.12, 0.125, 0.05);
uniform float green_by = 0.75;
uniform vec3 band = vec3(1.1, 0.95, 0.66);             // the stained band over the water: times the rock's colour
uniform vec3 band_at = vec3(0.6, 2.4, 0.7);            // from, to (metres over the sea), how strong
uniform float sky_share = 0.7;                         // the share of the sky's light and of light thrown back that the rock takes
uniform float sky_less = 0.55;                         // how much less of the sky's light a face takes that looks up
uniform float soft = 0.3;                              // how far light reaches round a corner
uniform float shade = 0.85;                            // how dark cracks and clefts are
uniform vec3 own_light = vec3(0.0);
uniform float form = 0.6;                              // how much of it comes from one side (0: from everywhere alike)
uniform vec3 evening = vec3(1.0);                      // times the sun's light that falls on the rock (light(), below)
varying float bare;                                    // 1 less the earth on it: rock
uniform vec3 crack = vec3(0.16, 0.12, 0.085);
uniform float wet_height = 0.0;
uniform float wet_dark = 0.66;
uniform float plain = 0.0;                             // 1: the bare shape, to judge it by
uniform float far_from = 20.0;
uniform float far_to = 90.0;
uniform float rock_fill_other = 0.0;
varying vec3 wp;
varying vec3 wn;
varying flat vec3 U;
varying flat vec3 V;
varying flat vec3 W;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	// the buttress this belongs to: U along it, V up its face, W out of it
	float ct = cos(UV2.x);
	float st = sin(UV2.x);
	float cp = cos(UV2.y);
	float sp = sin(UV2.y);
	U = vec3(ct, 0.0, st);
	W = vec3(-st * cp, sp, ct * cp);
	V = vec3(st * sp, cp, -ct * sp) * (cp < 0.0 ? -1.0 : 1.0);
	// where people have trodden or built, the rock sinks out of the way
	VERTEX.y -= 7.0 * cliff_gone(wp);
}

// One of the three stones: its colour (times grey) and which way it tilts the face.
void stone_look(sampler2D tc, sampler2D tn, vec2 q, vec2 qx, vec2 qy, vec3 s, vec3 t, float w, float lines, inout vec3 col, inout vec3 tilt) {
	if (w < 0.01) {
		return;
	}
	vec4 c = textureGrad(tc, q, qx, qy);
	col += c.rgb * mix(1.0, c.a, lines) * (w / 0.42);
	w *= mix(1.0, 0.45 + 0.55 * c.a, 1.0 - lines);
	vec3 n = textureGrad(tn, q, qx, qy).rgb * 2.0 - 1.0;
	tilt += (s * n.x + t * n.y) * (w / max(n.z, 0.35));
}

void fragment() {
	vec3 g = normalize(wn);
	float far = smoothstep(far_from, far_to, length(CAMERA_POSITION_WORLD - wp));
	vec3 n = normalize(texture(face_n, UV).rgb * 2.0 - 1.0);
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	if (!FIRST_PASS) {                        // HI1: in the first of the two paintings the direction is enough
	vec3 know = texture(face_m, UV).rgb;
	// ---- the stone's pictures: from the front, from the side or from above, whichever the place looks to
	vec3 p = wp - vec3(at.x, 0.0, at.y);
	vec3 q = vec3(dot(p, U), dot(p, V), dot(p, W));
	vec3 qx = vec3(dot(dFdx(p), U), dot(dFdx(p), V), dot(dFdx(p), W));
	vec3 qy = vec3(dot(dFdy(p), U), dot(dFdy(p), V), dot(dFdy(p), W));
	float ragged = (texture(noise_tex, q.xy * 0.31 + q.z * 0.17).r - 0.5) * 0.25;
	vec2 bed = vec2(cos(COLOR.r * PI), sin(COLOR.r * PI));
	vec2 off = vec2(40.0 * COLOR.a, 40.0 * fract(COLOR.a * 7.31));
	vec2 a;
	vec2 ax;
	vec2 ay;
	vec3 s = U;
	vec3 t = V;
	if (abs(dot(g, W)) > 0.6 + ragged) {
		a = q.xy; ax = qx.xy; ay = qy.xy;
	} else if (abs(dot(g, U)) > abs(dot(g, V)) + ragged) {
		a = q.zy; ax = qx.zy; ay = qy.zy;
		s = W;
		bed = normalize(vec2(bed.x * 0.4, bed.y));
		off += 7.0;
	} else {
		a = q.xz; ax = qx.xz; ay = qy.xz;
		t = W;
		off += 3.0;
	}
	mat2 turn = mat2(vec2(bed.y, -bed.x), vec2(-bed.x, -bed.y));       // across the beds, and down along them
	a = turn * a + vec2(off.x, -off.y);
	ax = turn * ax;
	ay = turn * ay;
	vec3 s1 = s * bed.y - t * bed.x;
	vec3 t1 = s * bed.x + t * bed.y;
	float broken = COLOR.g;
	float low = smoothstep(0.92, 0.99, broken);
	float wb = smoothstep(beds_from.x, beds_from.y, broken + ragged * 1.4) * (1.0 - low);
	// great stretches of a face are calm: the stone's fine cracks gather in some places, most of all where it is broken
	float lines = mix(lines_by.x, lines_by.y, smoothstep(0.5, 0.75, texture(noise_tex, q.xy * vec2(0.041, 0.023) + 0.31).r + 0.35 * (broken - 0.4) + ragged * 0.5));
	vec3 col = vec3(0.0);
	vec3 tilt = vec3(0.0);
	stone_look(smooth_c, smooth_n, a / scan_m.x, ax / scan_m.x, ay / scan_m.x, s1, t1, (1.0 - low) * (1.0 - wb), lines, col, tilt);
	stone_look(beds_c, beds_n, a / scan_m.y, ax / scan_m.y, ay / scan_m.y, s1, t1, wb, 1.0, col, tilt);
	stone_look(broken_c, broken_n, a / scan_m.z, ax / scan_m.z, ay / scan_m.z, s1, t1, low, 1.0, col, tilt);
	vec3 nn = normalize(n + bump * tilt);
	// ---- colour: greys, light and dark in streaks, cream and a little rust
	float big = texture(noise_tex, wp.xz * 0.009 + wp.y * vec2(0.011, 0.007)).r;
	float k = clamp(0.5 + (know.r - 0.5) * streaks + (big - 0.5) * big_by + (COLOR.a - 0.5) * 0.12, 0.0, 1.0);
	float grey = dot(col, vec3(0.3, 0.55, 0.15));
	vec3 own = mix(vec3(1.0), col / max(grey, 0.05), hue);
	vec3 c = mix(dark, pale, k);
	c = mix(c, cream * (0.7 + 0.5 * k), cream_by * smoothstep(0.56, 0.8, know.g));
	c = mix(c, rust * (0.6 + 0.8 * k), rust_by * smoothstep(0.47, 0.2, know.g));
	c *= own * mix(1.0, clamp(grey, 0.2, 1.8), mix(stone, stone_far, far));
	float open = know.b;
	float air = smoothstep(0.08, 0.72, open);
	c *= mix(mix(crack, vec3(1.0), 0.3), vec3(1.0), mix(1.0, air, shade));
	// grass and small plants in the cracks and on ledges, in clumps, high enough above the salt
	if (wp.y > 3.0) {
		vec2 k2 = vec2(0.07, 0.05);
		float gn = textureGrad(noise_tex, a * k2 + vec2(0.2, 0.0), ax * k2, ay * k2).r;
		float here = (0.62 - open) * 1.3 + max(nn.y - 0.45, 0.0) * 0.5 + (gn - 0.56) * 2.2;
		if (here > -0.5) {                               // (else no tuft can make it green: two pictures fewer to look at)
			float tuft = textureGrad(noise_tex, a * 1.3, ax * 1.3, ay * 1.3).r;
			float fine = textureGrad(noise_tex, a * 5.1, ax * 5.1, ay * 5.1).r;
			float gp = smoothstep(0.16, 0.3, here + (tuft - 0.5) * 1.3) * smoothstep(3.0, 9.0, wp.y) * green_by;
			c = mix(c, green * (0.3 + 1.1 * tuft + 0.8 * fine) * (0.35 + 0.65 * air), gp);
		}
	}
	vec2 wx = dFdx(wp.xz);
	vec2 wy = dFdy(wp.xz);
	// earth on level ledges and at the edge, the same and in the same light as on the ground beside it
	float gr = 0.0;
	if (g.y > 0.35 && COLOR.b < 0.98 && wp.y > 1.5) {    // only where the rock ends, not in the middle of a face
		float n3 = textureGrad(noise_tex, wp.xz * 0.8, wx * 0.8, wy * 0.8).r;
		float n2 = textureGrad(noise_tex, wp.xz * 0.12, wx * 0.12, wy * 0.12).r;
		gr = smoothstep(0.84, 0.94, g.y + (n2 - 0.5) * 0.25 + (n3 - 0.5) * 0.3) * smoothstep(1.5, 4.0, wp.y);
		gr *= 1.0 - smoothstep(0.55, 0.9, COLOR.b);
		// earth washed over its rim in patches, so that it does not end like something cut out
		float rim = smoothstep(0.0, 0.14, rim_by - COLOR.b + (n3 - 0.5) * 0.35 + (n2 - 0.5) * 0.5) * smoothstep(0.35, 0.65, g.y) * smoothstep(1.5, 3.0, wp.y);
		gr = 0.9 * max(gr, rim);
		if (gr > 0.0) {
			float e = 1.3 / tile_near;
			vec3 grit = textureGrad(dry_tex, wp.xz * e + vec2(0.17, 0.43), wx * e, wy * e).rgb / MEAN_DRY;
			c = mix(c, earth * grit * (0.8 + 0.4 * n3), gr);
		}
	}
	if (wp.y < band_at.y + 0.6) {                        // the foot, stained and wet
		c = mix(c, c * 0.55, smoothstep(0.25, -0.3, wp.y));
		float swash = wp.y + (textureGrad(noise_tex, vec2(q.x * 0.13, 0.7), vec2(qx.x * 0.13, 0.0), vec2(qy.x * 0.13, 0.0)).r - 0.5) * 1.2;
		c = mix(c, c * band, band_at.z * smoothstep(band_at.y, mix(band_at.x, band_at.y, 0.4), swash));
		if (wet_height > 0.0) {
			c = mix(c, c * vec3(wet_dark * 0.96, wet_dark, wet_dark * 1.04), smoothstep(wet_height, wet_height * 0.35, swash) * (shore_beat.z > 0.5 ? shore_damp : 1.0));
		}
		if (shore_beat.z > 0.5 && wp.y < 1.6) {              // V14: the wet band climbs with each wave
			vec3 ss = shore_spot(wp.xz);
			if (ss.z > 0.5) {
				c = shore_on_rock(c, wp.y, textureLod(shore_waves, ss.xy, 0.0).rg, texture(noise_tex, wp.xz * 0.017 + vec2(0.13, 0.57)).rgb, texture(noise_tex, wp.xz * 0.23).rgb);
			}
		}
	}
	if (plain > 0.5) {
		c = vec3(0.4) * mix(1.0, air, shade);
		nn = n;
	}
	NORMAL = normalize((VIEW_MATRIX * vec4(mix(nn, g, gr), 0.0)).xyz);
	bare = 1.0 - gr;
	ALBEDO = c;
	// what looks up at the sky takes less of its light, or it would turn blue: the edges of slabs most of all, which stand in a crack
	float sky = 1.0 - sky_less * smoothstep(-0.15, 0.6, nn.y);
	AO = mix(sky_share * mix(0.12, 1.0, air) * sky, 1.0, gr);
	AO_LIGHT_AFFECT = 0.25;
	ROUGHNESS = soft * (1.0 - gr);
	SPECULAR = 0.0;                                      // without this the sky is mirrored in it (ROUGHNESS is low, for another reason): blue, and like satin
	// its own light by day comes mostly from the open side, so that a face in shade still has a light and a dark side, and clefts are deep
	float side = smoothstep(-0.55, 0.95, dot(nn, vec3(-0.30, 0.55, 0.78)));
	EMISSION = c * own_light * mix(1.0 - form, 1.0 + form, side) * mix(0.6, 1.0, air) * (1.0 - gr);
	if (isle_n > 0 && rock_fill_other > 0.0 && (abs(wp.x) >= isle_home || abs(wp.z) >= isle_home)) {
		EMISSION += c * rock_fill_other;
	}
	}
}

// as Godot's own wrapped light (ROUGHNESS: how far it reaches round a corner), but the sun's light is tinted: by day it is warm and in the
// evening orange, and grey stone would look like sand or brick. What lies in the shade is not touched by that.
void light() {
	float d = max(0.0, (dot(NORMAL, LIGHT) + ROUGHNESS) / ((1.0 + ROUGHNESS) * (1.0 + ROUGHNESS)));
	DIFFUSE_LIGHT += d * ATTENUATION * LIGHT_COLOR / PI * mix(vec3(1.0), evening, bare);
}
