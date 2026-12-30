shader_type spatial;
#include "res://shaders/first_pass.gdshaderinc"
// Open ground of the valley and the flat ground: dry grass and bare earth, mottled with noise.
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
// Hillside (v1.23): a top-down map of ground that has been dug out (back yards cut into the
// hill); the ground is not drawn there.
uniform sampler2D cut_tex : filter_linear, repeat_disable, hint_default_black;
// cut_rect: the map's corner (x, z), then 1 / its width and 1 / its depth, in metres.
uniform vec4 cut_rect = vec4(-140.0, -140.0, 0.0035714286, 0.0035714286);
#include "res://shaders/picture_means.gdshaderinc"
#include "res://shaders/isles.gdshaderinc"
#include "res://shaders/shore_waves.gdshaderinc"
// The valley (v1.30): with relief = 1, steep ground turns to rock, the shore to sand and
// shingle, and the wild slopes get dark scrub.
uniform float relief = 0.0;
// Damp sand at the water's edge (v1.39, data/water.json): darker up to wet_height above the sea.
uniform float wet_height = 0.0;
uniform float wet_dark = 0.66;
// Ground textures (numbers: data/ground.json). Three CC0 sets from the library: stony scrub
// where the ground is green, dry stony earth where it is dry, red-brown soil on the worked
// terraces. Each keeps the colour the ground already had here and adds its own stones, grit
// and some of its own hue. tex_amount = 0 gives the old painted ground back.
// The *_nh files hold the normal map in red and green and the height map in blue.
uniform sampler2D scrub_tex : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D scrub_nh : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D dry_tex : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D dry_nh : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D soil_tex : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D soil_nh : repeat_enable, filter_linear_mipmap_anisotropic;
uniform float tex_amount = 1.0;
uniform float tile_near = 4.0;       // metres one copy of a texture covers, close up
uniform float tile_far = 23.0;       // and from far off, turned, so repeats do not line up
uniform float far_from = 20.0;       // the far copy starts to take over at this distance (m)
uniform float far_to = 90.0;
uniform float own_hue = 0.45;        // how much of the texture's own colour shows
uniform float contrast = 1.0;        // strength of the stones and grit
uniform float bump = 0.7;            // strength of the surface relief in the light
#define NOISE_AT(K, PLUS) textureLod(noise_tex, wp.xz * K + PLUS, max(noise_lod + log2(K), 0.0))      // (the noise is 512 dots wide)
// Height blending: where two kinds of ground meet, the one that stands higher at that spot
// wins, so stones stay proud of the earth that washes round them instead of fading out.
uniform float blend_height = 0.6;    // how much the height maps decide (0 = the old even fade)
uniform float blend_depth = 0.2;     // width of the edge between two kinds; smaller is crisper
// Wear (scripts/ground_cover.gd): a top-down map of trodden ground beside lanes, round houses
// and in yards. Worn ground is pale packed earth; stones of the ground below stay showing.
uniform sampler2D wear_tex : filter_linear, repeat_disable, hint_default_black;
uniform vec4 wear_rect = vec4(-140.0, -140.0, 0.0035714286, 0.0035714286);
uniform float wear_amount = 1.0;
uniform vec3 wear_colour : source_color = vec3(0.64, 0.57, 0.45);
// KA3 (scripts/steps_bank.gd): the map's green = how near an edge of steps or of a lane with open earth beside it is; gravel lies there. seam: x = what the green is
// taken times (1 = on the edge, 0 = where the gravel ends), y to z = metres from the eye over which it fades out, w = 1 on, 0 off.
// The bank of earth beside steps has this same material: its UV.y is 1 (never cut away), its UV.x says how near the edge a spot is.
uniform vec4 seam = vec4(1.0, 40.0, 60.0, 0.0);
// LOOK2 (scripts/ground_use.gd): how much the ground is used, on the same squares as wear_tex; numbers: data/ground.json -> use
uniform float use_on = 0.0;
uniform sampler2D use_tex : filter_linear, repeat_disable, hint_default_black;
uniform vec2 use_rim = vec2(0.62, 1.05);
uniform vec2 use_edge = vec2(0.4, 0.74);
uniform vec3 use_patch = vec3(1.0, 0.5, 0.35);
uniform vec3 use_thin = vec3(0.84, 0.79, 0.72);
uniform vec3 use_tone = vec3(0.92, 0.85, 0.75);
uniform vec3 use_green = vec3(0.76, 0.84, 0.66);
// LOOK2b (use_on = 2): use_tex's green = tracks; numbers: data/ground.json -> use -> two -> paint
uniform vec2 use2_edge = vec2(0.48, 0.6);
uniform float use2_ragged = 0.5;
uniform float use2_soft = 0.14;
uniform float use2_warp = 2.4;
uniform vec3 use2_dust = vec3(1.12, 1.1, 1.06);
uniform vec3 use2_core = vec3(0.8, 0.75, 0.68);
uniform float use2_mottle = 1.6;
uniform vec3 use2_grass = vec3(0.62, 0.7, 0.5);
uniform vec3 use2_stones = vec3(0.5, 1.35, 0.6);
// Rock and pebbles (v1.47, data/ground.json -> rock). One file holds both, to stay inside the
// browser's limit on textures per material: cliff rock in the colour, beach pebbles (grey) in
// the alpha. Rock is looked up from the three sides and mixed by which way the ground faces, so
// it does not stretch on cliffs. Both are divided by their average, so the painted colours stay.
uniform sampler2D rock_tex : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform float rock_amount = 0.0;     // 0 = the old painted rock and plain sand
uniform float rock_tile = 6.0;       // metres one copy covers, close up
uniform float rock_tile_far = 31.0;  // and from far off
uniform float rock_hue = 0.3;        // how much of the rock texture's own colour shows
uniform float rock_contrast = 1.0;
uniform float pebble_amount = 0.8;
uniform float pebble_tile = 1.6;
uniform float pebble_contrast = 1.0;  // above 1 the stones stand out more
uniform float pebble_tile_far = 9.0;
// v1.282: the sea bed's coloured pebbles (pebbles_c.jpg) on the dry beach too (data/ground.json rock.beach)
uniform sampler2D beach_tex : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform float beach_amount = 0.0;
uniform float beach_tile = 3.0;
uniform vec3 beach_tint = vec3(1.0);
uniform float pebble_mix = 0.0;       // close-up (13 Dec 2026): a second turned copy of the beach pebbles mixed in by patches
uniform float pebble_far_flat = 0.0;  // soft shore (13 Dec 2026): far off, this share of the pebbles' speckle is flattened away
uniform float rock_fill_other = 0.0;  // V3: own light on cliff rock of the islands other than the home one, as a share of its colour, so a cliff in shade is not a black hole
// G1 (17 Dec 2026): the painted ground colours, set from data/look.json (defaults = as before)
uniform vec3 g_grass = vec3(0.30, 0.34, 0.17);
uniform vec3 g_dry = vec3(0.47, 0.42, 0.26);
uniform vec3 g_earth = vec3(0.40, 0.31, 0.21);
uniform vec3 g_scrub = vec3(0.15, 0.23, 0.12);
uniform vec3 g_soil = vec3(0.50, 0.41, 0.28);
uniform vec3 g_green = vec3(0.25, 0.38, 0.14);
uniform vec3 g_rock_a = vec3(0.57, 0.51, 0.43);
uniform vec3 g_rock_b = vec3(0.37, 0.33, 0.30);
uniform vec3 g_sand = vec3(0.70, 0.64, 0.52);
uniform vec3 g_packed = vec3(1.0);
uniform float g_patch = 0.0;
uniform float painted_rows = 1.0;    // the painted green on worked terraces; less when real vine rows stand there (v1.49)
// L1 (stone and quay run): dry grass on the open ground (data/hill_look.json ground; 0 = as before)
#include "res://shaders/hill_colour.gdshaderinc"
uniform sampler2D hill_tex : repeat_enable, filter_linear_mipmap_anisotropic;
uniform float hill_amount = 0.0;
// C1 (stone and quay run): the level strips of the terraces: dry soil, and grass in patches between the vines (data/cliff_look.json soil)
uniform float terr_on = 0.0;
uniform vec3 terr_dry = vec3(0.42, 0.31, 0.20);
uniform vec3 terr_grass = vec3(0.34, 0.32, 0.15);
uniform float terr_share = 0.4;
uniform float hill_near = 4.2;
uniform float hill_far = 17.0;
// C2: the new rock
#include "res://shaders/cliff_rock.gdshaderinc"
uniform float cliff_on = 0.0;        // 1 = rock wherever it is steep (v1.339); 2 = D1: rock only under the solid cliffs, grass and earth and stones elsewhere
// K7: the height lines on the hill while the Terraces tool is in hand (scripts/terrace_view.gd show_lines). lines_may = the sea from above: r = 1 where the hill lets a wall run, g = 1 on the island's own old terraces (no lines there)
uniform float lines_on = 0.0;
uniform float lines_every = 2.4;
uniform sampler2D lines_may : filter_linear, repeat_disable, hint_default_black;
uniform vec4 lines_box = vec4(0.0, 0.0, 1.0, 1.0);    // where that picture begins, and how wide and long it is (metres)
uniform vec3 lines_good : source_color = vec3(1.0, 0.93, 0.72);
uniform vec3 lines_bad : source_color = vec3(0.80, 0.23, 0.14);
uniform vec2 lines_dim = vec2(0.84, 0.66);
uniform float lines_wide = 1.5;
// O13: what grows where, as a wash over the land (scripts/fertility_view.gd). soil_map = the sea from above, one crop in each channel: from 0.75 on a full harvest, from 0.25 on half of one. 0 = nothing of it is worked out
uniform float soil_on = 0.0;
uniform sampler2D soil_map : filter_linear, repeat_disable, hint_default_black;
uniform vec4 soil_box = vec4(0.0, 0.0, 1.0, 1.0);
uniform vec4 soil_crop = vec4(1.0, 0.0, 0.0, 0.0);    // which channel (between two while the crop changes)
uniform vec4 soil_full = vec4(0.20, 0.62, 0.16, 0.5);  // the colours, and how much of each
uniform vec4 soil_half = vec4(0.95, 0.72, 0.08, 0.5);
uniform vec4 soil_none = vec4(0.80, 0.14, 0.08, 0.42);
uniform float soil_dim = 0.92;
uniform vec3 soil_sign = vec3(14.0, 1.5, 0.75);       // the discs on the ground: every so many metres, so big, so strong
// COT2: how far the wells reach, and where a cistern does some good (scripts/well_ground_view.gd). well_map = the land from above: red = the walk to a well, green = to the food stalls (above a half: too far), blue = a cistern can stand there
uniform float well_on = 0.0;
uniform float well_what = 0.0;                         // 0 = grey with lines where no well reaches, 1 = where a cistern goes
uniform sampler2D well_map : filter_linear, repeat_disable, hint_default_white;
uniform vec4 well_box = vec4(0.0, 0.0, 1.0, 1.0);
uniform vec4 well_dry = vec4(0.46, 0.47, 0.50, 0.62);
uniform float well_dim = 0.72;
uniform vec3 well_line = vec3(3.2, 0.32, 0.55);       // the lines: metres apart, metres wide, how strong
uniform vec3 well_sign = vec3(13.0, 1.4, 0.75);       // the discs, as soil_sign
uniform vec4 well_good = vec4(0.20, 0.62, 0.16, 0.5);
uniform vec4 well_far = vec4(0.95, 0.72, 0.08, 0.5);
uniform vec3 bare_earth = vec3(0.29, 0.215, 0.135);
varying vec3 wn;
varying vec3 wp;
varying vec2 on_bank;     // KA3: UV of the bank
varying float tilled;     // farm terraces (v1.31): 1 on the level strips
#include "res://shaders/cliff_gone.gdshaderinc"
uniform float gives = 1.0;  // D1: 1 the ground gives way under the cliffs' rock, 0 it stands where it is (no rock drawn)
const float SINK = 24.0;  // metres of the vertex colour's 0 to 1 below (as tools/cliffs/make_cliffs.py SINK)
varying float rock_here;  // D1: how much of this spot is under the cliffs' rock
varying float fell;       // D4: how far the ground has given way here (metres)

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	tilled = COLOR.r * (1.0 - COLOR.g);
	on_bank = UV;
	if (UV.y > 1.5) {                      // KA3: an upright face of earth (scripts/cut_face.gd): the ground's pictures are laid from above and made streaks on it, so there they run on down it
		wp.xz += normalize(wn.xz + vec2(0.0001)) * wp.y;
	}
	rock_here = COLOR.g * (1.0 - COLOR.b);
	// under the cliffs' rock the ground gives way, so that flat faces and deep clefts may be cut into it; not where something is built
	fell = 0.0;
	if (COLOR.a < 0.998 && COLOR.g > 0.5) {
		fell = gives * SINK * (1.0 - COLOR.a) * (1.0 - cliff_gone(wp));
		VERTEX.y -= fell;
	}
	// D4: and it faces the way it lies now, worked out from the points a metre to the left, right, up and down as main.gd does for the rest of the
	// ground. It kept facing as before it gave way: then its steep banks threw their own shadow on themselves in a fine hatch (the sun's shadow
	// is looked up a little way off the ground, along NORMAL).
	if (!IN_SHADOW_PASS && gives > 0.0 && CUSTOM0 != vec4(0.0)) {
		vec4 by = CUSTOM0 * SINK;
		if (by.x > 0.0) by.x *= 1.0 - cliff_gone(wp - vec3(1.0, 0.0, 0.0));
		if (by.y > 0.0) by.y *= 1.0 - cliff_gone(wp + vec3(1.0, 0.0, 0.0));
		if (by.z > 0.0) by.z *= 1.0 - cliff_gone(wp - vec3(0.0, 0.0, 1.0));
		if (by.w > 0.0) by.w *= 1.0 - cliff_gone(wp + vec3(0.0, 0.0, 1.0));
		vec3 to = NORMAL * (2.0 / NORMAL.y);
		NORMAL = normalize(vec3(to.x - by.x + by.y, 2.0, to.z - by.z + by.w));
		wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	}
}

// Which of two kinds of ground shows: `w` is how much the second is wanted (0 to 1), ha and hb
// their heights at this spot.
// O13, COT2: the discs on the ground, one every so many metres: from the middle of the nearest one to here ...
vec2 sign_at(vec2 p, float every) {
	vec2 g = p / every;
	g.x += 0.5 * mod(floor(g.y), 2.0);
	return (fract(g) - 0.5) * every;
}

// ... and how much of it is here: 2 = full, 1 = half, 0 = a cross. metres = the ground under one point of the screen
float sign_of(vec2 q, int what, float metres, vec3 look) {
	vec2 u = q / look.y;
	float r = length(u);
	float e = max(metres / look.y, 1e-4);
	float inside = 1.0 - smoothstep(1.0 - e, 1.0 + e, r);
	float ring = inside * smoothstep(0.80 - e, 0.80 + e, r);
	float halfed = max(ring, inside * smoothstep(-e, e, -u.x));
	float arm = min(abs(u.x + u.y), abs(u.x - u.y)) * 0.707;
	float cross_ = inside * (1.0 - smoothstep(0.17 - e, 0.17 + e, arm));
	return (what == 2 ? inside : what == 1 ? halfed : cross_) * look.z * (1.0 - smoothstep(0.35, 0.9, e));
}

float height_mix(float w, float ha, float hb) {
	float a = ha * blend_height + (1.0 - w);
	float b = hb * blend_height + w;
	float top = max(a, b) - blend_depth;
	float wa = max(a - top, 0.0);
	float wb = max(b - top, 0.0);
	return wb / (wa + wb);
}

void fragment() {
	vec3 spot = isle_spot(wp.xz);          // where this ground is in the top-down maps
	float shore_rough = 0.96;              // V14: wet sand shines
	float shore_shine = 0.0;
	if (on_bank.y < 0.5 && spot.z > 0.5 && texture(cut_tex, (spot.xy - cut_rect.xy) * cut_rect.zw).r > 0.5) {
		discard;
	}
	if (!FIRST_PASS_GROUND) {       // HI1: in the first of the two paintings the plain direction of the shape is enough
	// (which copy of the noise is read where the reading stands inside an if: asked here, where every dot comes by. K = times the spot)
	vec2 ndx = dFdx(wp.xz);
	vec2 ndy = dFdy(wp.xz);
	float noise_lod = 9.0 + 0.5 * log2(max(max(dot(ndx, ndx), dot(ndy, ndy)), 1e-12));
	float n1 = texture(noise_tex, wp.xz * 0.011).r;
	float n2 = texture(noise_tex, wp.xz * 0.09 + vec2(0.37, 0.11)).r;
	float n3 = texture(noise_tex, wp.xz * 0.8).r;
	vec3 grass = g_grass;
	vec3 dry = g_dry;
	vec3 earth = g_earth;
	// ---- textures: two sizes blended by distance
	float dist = length(CAMERA_POSITION_WORLD - wp);
	float far = smoothstep(far_from, far_to, dist);
	vec2 uv_n = wp.xz / tile_near;
	vec2 uv_f = mat2(vec2(0.819, 0.574), vec2(-0.574, 0.819)) * wp.xz / tile_far + vec2(0.31, 0.57);
	vec2 uv_st = mat2(vec2(0.574, -0.819), vec2(0.819, 0.574)) * wp.xz * 0.27 + vec2(0.4, 0.17);
	float w_soil = relief > 0.0 ? tilled : 0.0;
	// v1.273: a picture that cannot show here is not looked up (soil off the terraces, rock on the flat, sand up the hill, the far copies close up)
	vec3 nh_soil = w_soil > 0.0 ? texture(soil_nh, uv_n).rgb : vec3(0.5);
	// ---- which kind of ground: green or dry by the noise, settled by height where they meet
	float a_dry = smoothstep(0.35, 0.65, n1);
	float a_earth = smoothstep(0.55, 0.8, n2) * 0.6;
	float w_dry = clamp(a_dry + a_earth, 0.0, 1.0);
	// GROUND5: where the noise has decided by itself (the heights can turn it no more), only the picture of that one kind is looked up
	float sure = tex_amount < 1.0 ? -1.0 : (1.0 - blend_height - blend_depth) * 0.5;
	bool no_wild = w_soil >= 1.0 && terr_on > 0.5;                   // (a farm terrace's level strip: only its soil shows)
	bool all_scrub = w_dry <= sure || no_wild;
	bool all_dry = w_dry >= 1.0 - sure || no_wild;
	vec3 nh_scrub = all_dry ? vec3(0.5) : texture(scrub_nh, uv_n).rgb;
	vec3 nh_dry = all_scrub ? vec3(0.5) : texture(dry_nh, uv_n).rgb;
	w_dry = no_wild ? w_dry : all_scrub ? 0.0 : (all_dry ? 1.0 : mix(w_dry, height_mix(w_dry, nh_scrub.b, nh_dry.b), tex_amount));
	vec3 c = mix(grass, mix(dry, earth, a_earth / max(a_dry + a_earth, 0.001)), w_dry);
	vec3 nh = mix(mix(nh_scrub, nh_dry, w_dry), nh_soil, w_soil);
	vec2 nm = nh.rg * 2.0 - 1.0;
	vec3 rock_bend = vec3(0.0);
	float rock_w = 0.0;         // how much of this spot is cliff rock
	float ground_w = 1.0;       // how much of this spot is still open ground (not rock, sand or bushes)
	if (g_patch > 0.0) c *= mix(1.0, 0.72 + 0.56 * smoothstep(0.3, 0.7, NOISE_AT(0.028, vec2(0.2, 0.6)).r), g_patch);   // G1: slow light and dark patches
	c *= mix(0.82 + 0.36 * n3, 0.92 + 0.16 * n3, tex_amount);
	// ---- wear: trodden ground. The edge is broken up by noise, and the high points of the
	// ground below (its stones) are the last to be covered.
	vec2 wear_here = texture(wear_tex, (spot.xy - wear_rect.xy) * wear_rect.zw).rg;
	float worn = wear_here.r * wear_amount * spot.z;
	float trod = 0.0;           // LOOK2b: a track; how far inside the earth; how dark the grass beside it
	float inside = 0.0;
	float by_earth = 0.0;
	if (use_on > 1.5) {
		vec2 used2 = texture(use_tex, (spot.xy + (vec2(n2, n3) - 0.5) * use2_warp - wear_rect.xy) * wear_rect.zw).rg * spot.z * smoothstep(1.3, 2.2, wp.y);
		worn = max(worn * mix(use_rim.x, use_rim.y, smoothstep(0.0, 0.5, used2.r)), used2.r);
		if (worn > 0.0) {
			float on_way = clamp(used2.g * 4.0, 0.0, 1.0);      // (a track fades out into the grass, with loose patches, where a worn place has a ragged rim)
			worn += (dot(vec3(n2, n1, n3) - 0.5, use_patch) - (nh.b - 0.5) * 0.4 * tex_amount - (texture(hill_tex, wp.xz * 0.47).r - 0.42) * use2_ragged * (1.0 - 0.5 * on_way)) * min(1.0, worn * 3.0);
			inside = worn;
			by_earth = smoothstep(0.02, 0.4, used2.r) * mix(0.35, 1.0, smoothstep(use2_edge.x - 0.45, use2_edge.x, worn));
			worn = smoothstep(use2_edge.x - use2_soft * on_way, use2_edge.y + use2_soft * on_way, worn);
			trod = used2.g;
			by_earth *= (1.0 - 0.6 * on_way) * (1.0 - worn) * (1.0 - w_soil);
		}
	} else if (use_on > 0.5) {      // LOOK2: wide where many go, narrow where nobody does, and worn through in patches among the houses (GroundUse.bare_at reckons the same)
		float used = texture(use_tex, (spot.xy - wear_rect.xy) * wear_rect.zw).r * spot.z * smoothstep(1.3, 2.2, wp.y);
		worn = max(worn * mix(use_rim.x, use_rim.y, smoothstep(0.0, 0.5, used)), used);
		worn += dot(vec3(n2, n1, n3) - 0.5, use_patch) * min(1.0, worn * 3.0) - (nh.b - 0.5) * 0.4 * tex_amount * min(1.0, worn * 3.0);
		worn = smoothstep(use_edge.x, use_edge.y, worn);
		c *= mix(vec3(1.0), use_green, smoothstep(0.08, 0.4, used) * (1.0 - worn) * (1.0 - w_soil));
	} else {
		worn = smoothstep(0.38, 0.62, worn * 1.25 + (n2 - 0.5) * 0.45 - (nh.b - 0.5) * 0.4 * tex_amount);
	}
	float gravel = seam.w * spot.z * (1.0 - smoothstep(seam.y, seam.z, dist)) * (on_bank.y > 0.5 ? on_bank.x : clamp(wear_here.g * seam.x, 0.0, 1.0));
	vec3 lies = cross(dFdx(wp), dFdy(wp));                    // (as the triangle itself lies: wn is smoothed over a short steep face)
	gravel *= smoothstep(0.42, 0.66, abs(lies.y) / max(length(lies), 1e-9));      // (none on a steep bank: it would be drawn out into streaks there, and loose stones roll down)
	worn = max(worn, smoothstep(0.2, 0.55, gravel * 1.2 + (n2 - 0.5) * 0.6));
	bool open_here = worn < 1.0;       // GROUND5: packed earth lies over 92 % of what is below: there the ground's own pictures count as even
	// each set's average colour (V1: picture_means.gdshaderinc), so the textures only add
	// their variation and the ground keeps the overall brightness it had
	vec3 scrub_mean = MEAN_SCRUB;
	vec3 dry_mean = MEAN_DRY;
	vec3 soil_mean = w_soil > 0.0 ? MEAN_SOIL : vec3(1.0);
	vec3 t_scrub = vec3(1.0);
	vec3 t_dry = vec3(1.0);
	vec3 t_soil = vec3(1.0);
	vec3 dry_f = far > 0.0 && (worn > 0.0 || (w_dry > 0.0 && w_soil < 1.0)) ? texture(dry_tex, uv_f).rgb : vec3(0.0);
	if (w_dry < 1.0 && w_soil < 1.0 && open_here) {
		t_scrub = texture(scrub_tex, uv_n).rgb;
		if (far > 0.0) {
			t_scrub = mix(t_scrub, texture(scrub_tex, uv_f).rgb, far * 0.75);
		}
		t_scrub /= scrub_mean;
	}
	if (w_dry > 0.0 && w_soil < 1.0 && open_here) {
		t_dry = mix(texture(dry_tex, uv_n).rgb, dry_f, far * 0.75) / dry_mean;
	}
	if (w_soil > 0.0) {
		t_soil = texture(soil_tex, uv_n).rgb;
		if (far > 0.0) {
			t_soil = mix(t_soil, texture(soil_tex, uv_f).rgb, far * 0.75);
		}
		t_soil /= soil_mean;
	}
	vec3 rel = mix(mix(t_scrub, t_dry, w_dry), t_soil, w_soil);          // 1 = the set's average
	vec3 own = mix(mix(scrub_mean, dry_mean, w_dry), soil_mean, w_soil);
	vec3 packed = wear_colour * g_packed;
	if (use_on > 1.5) {         // LOOK2b: pale dust at the rim and on the tracks, darker packed earth further in, in patches, and small stones
		float deep = smoothstep(0.0, 0.4, inside - use2_edge.y + ((n2 + n3) * 0.5 - 0.5) * use2_mottle) * (1.0 - smoothstep(0.25, 0.7, trod));
		packed *= mix(use2_dust, use2_core, deep);
		if (worn > 0.3 && use2_stones.x > 0.0) {
			float lie = use2_stones.x * smoothstep(0.35, 0.6, n1 * 0.4 + n2 * 0.6 + 0.1 * (1.0 - deep)) * (1.0 - 0.8 * smoothstep(0.3, 0.7, trod));
			if (lie > 0.0) {
				float st = texture(rock_tex, uv_st).a / MEAN_ROCK_PEBBLE.a;
				packed *= mix(1.0, mix(use2_stones.z, use2_stones.y, smoothstep(0.7, 1.3, st)), lie * worn);
			}
		}
	} else if (use_on > 0.5) {
		packed *= use_tone * mix(use_thin, vec3(1.0), worn * worn);
	}
	if (worn > 0.0) {
		packed *= (0.9 + 0.2 * n3) * mix(vec3(1.0), mix(texture(dry_tex, uv_n * 1.7 + vec2(0.4, 0.1)).rgb, dry_f, far * 0.75) / dry_mean, 0.55 * tex_amount);
	}
	float lum_c;
	float lum_own = dot(own, vec3(0.3, 0.55, 0.15));
	if (relief > 0.0) {
		float steep = 1.0 - normalize(wn).y;
		float rk = cliff_on > 1.5 ? smoothstep(0.86, 0.98, rock_here) : (cliff_on > 0.5 ? smoothstep(0.17, 0.32, steep + (n2 - 0.5) * 0.1) : smoothstep(0.13, 0.26, steep));
		float wild = (1.0 - tilled) * (1.0 - worn);          // GROUND5: 0 = nothing of what grows by itself shows here
		float scrub = wild > 0.0 ? smoothstep(0.52, 0.7, NOISE_AT(0.031, vec2(0.5, 0.2)).r) : 0.0;
		c = mix(c, g_scrub * (0.8 + 0.4 * n3), relief * scrub * 0.8 * (1.0 - tilled) * (1.0 - worn));
		if (hill_amount > 0.0 && wild > 0.0) {
			c = mix(c, hill_lean(c, NOISE_AT(0.055, vec2(0.11, 0.83)).r), (1.0 - tilled) * (1.0 - worn));
		}
		// worked terraces: paler tilled earth with rows of low green
		vec3 soil = g_soil * (0.8 + 0.4 * n3);
		float bn = tilled > 0.0 ? texture(noise_tex, wp.xz * 0.21 + vec2(0.13, 0.71)).r : 0.0;
		float bush = smoothstep(0.55, 0.7, bn);
		float rows = smoothstep(0.42, 0.52, bn);
		float green = max(bush, rows * 0.8) * painted_rows;
		if (terr_on > 0.5 && tilled > 0.0) {
			soil = terr_dry * (0.78 + 0.44 * n3) * (0.86 + 0.28 * n2);
			green = smoothstep(-0.07, 0.07, bn * 0.75 + n3 * 0.25 - mix(0.72, 0.3, terr_share));
			vec3 tuft = texture(hill_tex, wp.xz / hill_near).rgb;
			vec3 gr = terr_grass * (0.45 + 1.3 * tuft.r);
			c = mix(c, mix(soil, gr, green * 0.85), tilled);
		} else {
		c = mix(c, mix(soil, g_green * (0.75 + 0.5 * n3), green), tilled * 0.9);
		}
		ground_w *= 1.0 - 0.6 * green * tilled;
		ground_w *= 1.0 - 0.5 * relief * scrub * (1.0 - tilled) * (1.0 - worn);
		// the textured ground goes on before rock and sand, which keep their painted look
		lum_c = dot(c, vec3(0.3, 0.55, 0.15));
		vec3 tg = mix(c * mix(vec3(1.0), rel, contrast), own * rel * (lum_c / lum_own), own_hue);
		c = mix(c, tg, tex_amount * ground_w * (1.0 - 0.45 * hill_amount * (1.0 - tilled)));
		float hw = hill_amount * (1.0 - tilled) * (1.0 - worn) * (1.0 - rk) * smoothstep(0.8, 1.8, wp.y);
		if (hw > 0.0) {
			// clumps of dry grass seen from above: light and dark, and each blade a little more straw or more green
			vec3 hg = texture(hill_tex, wp.xz / hill_near).rgb;
			vec3 hf = texture(hill_tex, mat2(vec2(0.819, 0.574), vec2(-0.574, 0.819)) * wp.xz / hill_far).rgb;
			hg = mix(hg, hf, 0.22 + 0.4 * far);
			c *= mix(vec3(1.0), max(0.35, 2.3 * hg.r - 0.15) * mix(vec3(0.90, 1.02, 0.86), vec3(1.10, 1.0, 0.94), smoothstep(0.25, 0.7, hg.b)), hw);
		}
		if (cliff_on > 1.5) {
			// D1: earth and small stones where the rock ends, and where the hill is too steep for much grass
			float bare = max(smoothstep(0.0, 0.25, rock_here), 0.8 * smoothstep(0.15, 0.32, steep)) * (1.0 - tilled) * smoothstep(0.8, 1.8, wp.y);
			bare *= smoothstep(0.34, 0.60, n2 * 0.55 + n3 * 0.35 + bare * 0.2);
			if (bare > 0.0) {
				vec3 grit = texture(dry_tex, uv_n * 1.3 + vec2(0.17, 0.43)).rgb / dry_mean;
				c = mix(c, mix(bare_earth, cliff_pale, smoothstep(0.5, 0.75, (all_scrub ? texture(dry_nh, uv_n).b : nh_dry.b) + (n3 - 0.5) * 0.3) * (1.0 - smoothstep(0.2, 0.42, steep))) * grit * (0.8 + 0.4 * n3), bare * 0.85);
			}
		}
		c *= mix(vec3(1.0), use2_grass, by_earth);
		c = mix(c, packed, worn * 0.92);
		ground_w *= 1.0 - relief * rk;
		ground_w *= 1.0 - relief * smoothstep(1.3, 0.4, wp.y);
		// rock: looked up from the side it faces, so cliff faces are not smeared; uneven beds
		vec4 rp_mean = MEAN_ROCK_PEBBLE;
		rock_w = relief * rk;
		if (rock_w > 0.0 && cliff_on > 0.5) {
			vec3 rp = vec3(wp.x, wp.y - fell, wp.z);         // D4: where it is drawn, or the stone's picture is pulled out down a bank
			float ct = texture(noise_tex, rp.xz * 0.09 + rp.y * 0.13).r;
			c = mix(c, cliff_rock(noise_tex, rp, normalize(wn), ct, far, rock_bend), rock_w);
		} else if (rock_w > 0.0) {
		vec3 an = abs(normalize(wn));
		float sidex = an.x / (an.x + an.z + 0.0001);
		float beds = mix(texture(noise_tex, wp.xy * vec2(0.035, 0.19)).r, texture(noise_tex, wp.zy * vec2(0.035, 0.19)).r, sidex);
		float grain = mix(texture(noise_tex, wp.xy * 0.45).r, texture(noise_tex, wp.zy * 0.45).r, sidex);
		vec3 rock = mix(g_rock_a, g_rock_b, smoothstep(0.35, 0.65, beds));
		rock *= mix(0.78 + 0.44 * grain, 0.92 + 0.16 * grain, rock_amount);
		if (rock_amount > 0.0) {
			vec3 tw = an * an * an * an;
			tw /= tw.x + tw.y + tw.z;
			vec3 rn = texture(rock_tex, wp.zy / rock_tile).rgb * tw.x + texture(rock_tex, wp.xz / rock_tile).rgb * tw.y + texture(rock_tex, wp.xy / rock_tile).rgb * tw.z;
			vec3 rf = texture(rock_tex, wp.zy / rock_tile_far + vec2(0.37, 0.61)).rgb * tw.x + texture(rock_tex, wp.xz / rock_tile_far + vec2(0.37, 0.61)).rgb * tw.y + texture(rock_tex, wp.xy / rock_tile_far + vec2(0.37, 0.61)).rgb * tw.z;
			// close up the fine copy shows with the big one faintly under it; far off only the big one
			vec3 rrel = mix(rn * mix(vec3(1.0), rf / rp_mean.rgb, 0.5), rf, far * 0.85) / rp_mean.rgb;
			float lum_r = dot(rock, vec3(0.3, 0.55, 0.15));
			// the light-and-dark of the texture in full, only some of its colour swings (rock_hue)
			vec3 rvar = mix(vec3(dot(rrel, vec3(0.3, 0.55, 0.15))), rrel, rock_hue * 2.0);
			vec3 tr = mix(rock * mix(vec3(1.0), rvar, rock_contrast), rp_mean.rgb * rrel * (lum_r / dot(rp_mean.rgb, vec3(0.3, 0.55, 0.15))), rock_hue);
			rock = mix(rock, tr, rock_amount);
		}
		c = mix(c, rock, rock_w);
		}
		if (wp.y < 1.3) {
		vec3 sand = g_sand * (0.85 + 0.3 * n3);
		if (rock_amount > 0.0) {
			// shingle: pebbles on the beach, strongest in a band above the wet sand
			float pb_n = texture(rock_tex, wp.xz / pebble_tile).a;
			if (pebble_mix > 0.0) {
				// close-up: a second copy, turned and at another size, mixed in by broad patches, so the 1.6 m repeat does not show
				float pb2 = texture(rock_tex, mat2(vec2(0.574, -0.819), vec2(0.819, 0.574)) * wp.xz / (pebble_tile * 1.37) + vec2(0.27, 0.61)).a;
				pb_n = mix(pb_n, pb2, smoothstep(0.35, 0.65, texture(noise_tex, wp.xz * 0.11 + vec2(0.71, 0.19)).g) * pebble_mix);
			}
			float pb = mix(pb_n, texture(rock_tex, mat2(vec2(0.819, 0.574), vec2(-0.574, 0.819)) * wp.xz / pebble_tile_far).a, far * 0.75) / rp_mean.a;
			float band = mix(0.6, 1.0, smoothstep(0.25, 0.75, n2));
			pb = mix(pb, 1.0, far * pebble_far_flat);
			sand *= mix(1.0, pow(pb, pebble_contrast), clamp(pebble_amount * band * rock_amount, 0.0, 1.0));
		}
		if (beach_amount > 0.0) {
			vec3 bp = texture(beach_tex, wp.xz / beach_tile).rgb;
			vec3 bp2 = texture(beach_tex, mat2(vec2(0.574, -0.819), vec2(0.819, 0.574)) * wp.xz / (beach_tile * 1.31) + vec2(0.27, 0.61)).rgb;
			bp = mix(bp, bp2, smoothstep(0.35, 0.65, texture(noise_tex, wp.xz * 0.09 + vec2(0.31, 0.77)).g));
			sand = mix(sand, bp * beach_tint * (0.92 + 0.16 * n3), beach_amount);
		}
		c = mix(c, sand, relief * smoothstep(1.3, 0.4, wp.y));
		}
		float live = shore_beat.z > 0.5 && wp.y < 2.0 && spot.z > 0.5 ? 1.0 : 0.0;      // V14
		c = mix(c, c * 0.55, relief * smoothstep(mix(0.25, 0.02, live), -0.3, wp.y));
		float wet = wet_height > 0.0 ? relief * smoothstep(wet_height * (0.75 + 0.5 * n3), wet_height * 0.35, wp.y) : 0.0;
		wet *= 1.0 - live * (1.0 - shore_damp);
		c = mix(c, c * vec3(wet_dark * 0.96, wet_dark, wet_dark * 1.04), wet);
		if (live > 0.5 && wp.y < 1.2) {      // V14: the waves run up the sand and draw back
			vec2 at_v = shore_spot(wp.xz).xy;
			vec2 te = textureLod(shore_waves, at_v, 0.0).rg;
			vec3 sn1 = texture(noise_tex, wp.xz * 0.017 + vec2(0.13, 0.57)).rgb;
			vec3 sn2 = texture(noise_tex, wp.xz * 0.11 + vec2(0.0, 0.31)).rgb;
			if (shore_beat.z > 1.5) {        // N2: a long front, holes that point down the beach, and the line it leaves
				c = mix(c, shore_on_sand_long(c, wp, at_v, te, sn1, sn2, smoothstep(0.14, 0.8, length(fwidth(wp.xz)) * 0.7), shore_rough, shore_shine), relief);
			} else {
				c = mix(c, shore_on_sand(c, wp, te, sn1, sn2, shore_rough, shore_shine), relief);
			}
		}
	} else {
		lum_c = dot(c, vec3(0.3, 0.55, 0.15));
		vec3 tg = mix(c * mix(vec3(1.0), rel, contrast), own * rel * (lum_c / lum_own), own_hue);
		c = mix(c, tg, tex_amount);
		c = mix(c, packed, worn * 0.92);
	}
	// KA3: gravel in the seam beside steps and lanes: small stones in the earth's own colour, thick at the edge, single ones further out
	if (gravel > 0.01) {
		float mp = MEAN_ROCK_PEBBLE.a;
		float some = texture(noise_tex, wp.xz * 0.6).g;
		float peb = mix(texture(rock_tex, wp.xz * 0.62).a, texture(rock_tex, mat2(vec2(0.574, -0.819), vec2(0.819, 0.574)) * wp.xz * 0.47 + vec2(0.27, 0.61)).a, smoothstep(0.4, 0.6, some)) / mp;
		float fine = texture(rock_tex, wp.xz * 1.9 + vec2(0.13, 0.4)).a / mp;
		float lay = smoothstep(0.3, 0.8, gravel * 1.1 + (n3 - 0.5) * 0.7 + (n2 - 0.5) * 0.5);
		float big = smoothstep(1.15, 1.35, peb) * smoothstep(0.3, 0.8, gravel + (n3 - 0.5) * 0.5);
		vec3 stones = packed * mix(0.32, 1.35, smoothstep(0.55, 1.45, fine));
		stones = mix(stones, packed * vec3(1.3, 1.3, 1.28) * mix(0.75, 1.0, smoothstep(1.2, 1.5, peb)), big * 0.9);
		stones *= mix(1.0, 0.62, smoothstep(0.9, 1.0, gravel));      // (dark right at the edge)
		c = mix(c, stones, lay * 0.95);
	}
	// surface relief from the normal maps, on ground that faces up; fades with distance and is
	// flatter on worn ground
	vec3 n = normalize(wn);
	float bw = bump * tex_amount * ground_w * (1.0 - far) * smoothstep(0.6, 0.9, n.y) * (1.0 - 0.5 * worn);
	n = normalize(n + vec3(nm.x, 0.0, -nm.y) * bw + rock_bend * rock_w);
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	vec3 lines_glow = vec3(0.0);
	if (well_on > 0.0 && wp.y > 0.6) {
		vec2 at = (wp.xz - well_box.xy) / well_box.zw;
		vec3 v = at == clamp(at, vec2(0.0), vec2(1.0)) ? textureLod(well_map, at, 0.0).rgb : vec3(1.0, 1.0, 0.0);
		float lit = dot(c, vec3(0.3, 0.6, 0.1));
		if (well_what < 0.5) {
			float out_ = smoothstep(0.495, 0.51, v.r) * well_on;
			c = mix(c * mix(1.0, well_dim, out_), well_dry.rgb * (0.25 + 1.6 * lit), well_dry.a * out_);
			float across = (wp.x + wp.z) * 0.7071 / well_line.x;
			float px = max(fwidth(across), 1e-5);
			float half_ = well_line.y * 0.5 / well_line.x;
			float ln = 1.0 - smoothstep(half_ - px * 0.5, half_ + px * 0.5, abs(fract(across) - 0.5));
			c = mix(c, vec3(0.05, 0.05, 0.06), ln * well_line.z * out_ * smoothstep(0.55, 0.25, px));
		} else {
			float may = smoothstep(0.45, 0.55, v.b) * smoothstep(0.495, 0.51, v.r) * well_on;
			float far_ = smoothstep(0.495, 0.51, v.g);
			vec4 col = mix(well_good, well_far, far_);
			c = mix(c, col.rgb * (0.35 + 1.9 * lit), col.a * may);
			lines_glow = col.rgb * col.a * 0.05 * may;
			vec2 q = sign_at(wp.xz, well_sign.x);
			vec3 w = textureLod(well_map, (wp.xz - q - well_box.xy) / well_box.zw, 0.0).rgb;
			c = mix(c, vec3(0.95, 0.92, 0.82), sign_of(q, w.g > 0.5 ? 1 : 2, length(fwidth(wp.xz)), well_sign) * step(0.5, w.b) * step(0.5, w.r) * may);
		}
	}
	if (soil_on > 0.0 && wp.y > 0.6) {
		vec2 at = (wp.xz - soil_box.xy) / soil_box.zw;
		float v = dot(textureLod(soil_map, at, 0.0), soil_crop);
		v = mix(v, step(0.5, v), soil_crop.a);              // (salt: yes or no)
		vec4 col = mix(mix(soil_none, soil_half, smoothstep(0.23, 0.27, v)), soil_full, smoothstep(0.73, 0.77, v));
		float lit = dot(c, vec3(0.3, 0.6, 0.1));
		c = mix(c * mix(1.0, soil_dim, soil_on), col.rgb * (0.35 + 1.9 * lit), col.a * soil_on);
		lines_glow = col.rgb * col.a * 0.05 * soil_on;
		// the discs: full, half or a cross, by the ground in their middle
		vec2 q = sign_at(wp.xz, soil_sign.x);
		vec2 mid = wp.xz - q;
		float w = dot(textureLod(soil_map, (mid - soil_box.xy) / soil_box.zw, 0.0), soil_crop);
		w = mix(w, step(0.5, w), soil_crop.a);
		float sign_ = sign_of(q, w >= 0.75 ? 2 : w >= 0.25 ? 1 : 0, length(fwidth(wp.xz)), soil_sign) * soil_on;
		c = mix(c, vec3(0.95, 0.92, 0.82), sign_);
	}
	if (lines_on > 0.0 && wp.y > 0.6) {
		vec2 rule = textureLod(lines_may, (wp.xz - lines_box.xy) / lines_box.zw, 0.0).rg;
		float may = smoothstep(0.35, 0.65, rule.r) * step(tilled, 0.02);
		float old = smoothstep(0.2, 0.6, rule.g);
		float hh = (wp.y - fell) / lines_every;
		float px = max(fwidth(hh), 1e-5);
		float ln = 1.0 - smoothstep(px * (lines_wide - 0.5), px * (lines_wide + 0.5), abs(fract(hh + 0.5) - 0.5));
		ln *= smoothstep(0.32, 0.12, px) * step(tilled, 0.02) * step(1.2, wp.y - fell) * (1.0 - old);      // (none where they would run together, and none on a flat)
		float show = lines_on * mix(0.55, 1.0, may);
		c *= mix(1.0, mix(lines_dim.y, lines_dim.x, max(may, old)), lines_on);
		c = mix(c, mix(lines_bad, lines_good, may), ln * show);
		lines_glow += mix(lines_bad * 0.35, lines_good * 0.5, may) * ln * show;      // seen in shade too
	}
	ALBEDO = c;
	EMISSION = lines_glow;
	if (isle_n > 0 && rock_fill_other > 0.0 && (abs(wp.x) >= isle_home || abs(wp.z) >= isle_home)) {
		EMISSION = lines_glow + c * rock_fill_other * rock_w;
	}
	ROUGHNESS = shore_rough;
	SPECULAR = 0.5 * mix(1.0, 1.3, shore_shine);
	}
}
