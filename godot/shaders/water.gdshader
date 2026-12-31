shader_type spatial;
stencil_mode write, 64;             // MIRROR1: a mark where the sea is seen, for the mirror that is laid over it (sea_mirror.gdshader)
// The sea: rolling waves, turquoise by the land and deeper blue further out, ripples that catch the sun.

uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec3 shallow : source_color = vec3(0.06, 0.27, 0.33);
uniform float far_crisp = 1.0;                // V1: see NOISE below (data/water.json, floor)
uniform float gloss = 0.5;
uniform float metal = 0.1;
uniform float rough = 0.08;         // how blurred the mirror is (v1.41): higher smooths the reflected sky
uniform vec3 deep : source_color = vec3(0.025, 0.12, 0.25);

// The shore (v1.39). shore_tex is a top-down map of the distance, in metres, from each spot to
// the nearest land or thing standing in the water (scripts/shore_map.gd); shore_rect places it
// (smallest x, smallest z, 1 / width, 1 / depth). Numbers come from data/water.json.
uniform sampler2D shore_tex : repeat_disable, filter_linear;
#include "res://shaders/picture_means.gdshaderinc"
#include "res://shaders/first_pass.gdshaderinc"
#include "res://shaders/isles.gdshaderinc"
#include "res://shaders/sea_fog.gdshaderinc"
uniform vec4 shore_rect = vec4(0.0, 0.0, 1.0, 1.0);
uniform float deep_at = 46.0;
uniform vec3 lagoon_colour : source_color = vec3(0.30, 0.66, 0.62);
uniform float lagoon_mix = 0.6;
uniform float foam_width = 0.7;
uniform vec3 foam_colour : source_color = vec3(0.90, 0.95, 0.95);

// Waves, surf and the sea bed (v1.40, data/water.json -> waves).
uniform sampler2D bed_tex : source_color, repeat_enable, filter_linear_mipmap;
uniform float bed_amount = 0.6;       // how much of the pebbled sea bed shows at the very edge
uniform float bed_reach = 4.0;        // metres out where it is lost in the water colour
uniform float bed_tile = 3.0;         // metres one copy of the pebble picture covers
uniform float peak_glow = 0.16;       // how much wave tops brighten
uniform float break_reach = 9.0;      // metres from shore where waves start to break
uniform float break_length = 6.5;     // metres between one breaking line and the next
uniform float break_period = 5.5;     // seconds between them
uniform float break_amount = 0.85;    // how white the breaking lines are
uniform float surf = 1.3;             // how far the foam at the edge surges out (times foam_width)
uniform float surf_period = 3.4;

// H2: rings on the water from the round nets (scripts/net_show.gd): x, z of the middle, seconds since, and how strong; ring_size: metres from the
// middle to where it began (the net's edge). Each runs outward, and the net's own also inward, and dies away.
uniform int ring_count = 0;
uniform vec4 rings[24];
uniform vec2 ring_size[24];            // y: how far it reaches by now, squared
uniform vec4 ring_shape[24];           // the net does not land quite round: metres more or less as it goes round twice (cos, sin) and three times
uniform vec2 ring_first[24];           // where the net's edge touched first (a direction), as long as the seconds until it was in all round
uniform vec4 ring_box = vec4(0.0);      // all of them lie inside this (x, z, x, z): the rest of the sea need not ask
uniform float ring_speed = 0.62;
uniform float ring_wave = 0.46;

vec3 net_rings(vec2 p, float rough_) {
	float px = max(length(dFdx(p)), length(dFdy(p)));
	px = min(px, 0.5);
	vec3 sum = vec3(0.0);
	uint here = 0u;                          // which of them touch this bit of sea: almost none do, so this first and the rest only for those
	for (int i = 0; i < ring_count; i++) {
		vec2 q = p - rings[i].xy;
		here |= dot(q, q) < ring_size[i].y ? 1u << uint(i) : 0u;
	}
	for (int k = 0; k < 24 && here != 0u; k++) {
		int i = int(findLSB(here));
		here &= here - 1u;
		vec2 d = p - rings[i].xy;
		float age = rings[i].z;
		float r0 = ring_size[i].x;
		float l = length(d);
		vec2 dir = d / max(l, 0.001);
		vec2 twice = vec2(dir.x * dir.x - dir.y * dir.y, 2.0 * dir.x * dir.y);
		r0 += dot(ring_shape[i], vec4(twice, dir.x * twice.x - dir.y * twice.y, dir.y * twice.x + dir.x * twice.y));
		age = max(age - 0.5 * (length(ring_first[i]) - dot(dir, ring_first[i])), 0.0);      // it runs round from there
		float wide = 0.24 + 0.13 * age;
		float dies = rings[i].w * exp(-age * 0.42) * smoothstep(0.0, 0.12, age);
		float a = l - r0 - ring_speed * age;
		float s = sin(a * TAU / ring_wave) * exp(-a * a / (wide * wide));
		if (r0 > 1.0) {
			float b = l - r0 + ring_speed * age;
			s += 0.7 * sin(b * TAU / ring_wave) * exp(-b * b / (wide * wide));
			// the leads go in one by one: broken white all round for a second, then a pale trace of bubbles that thins out
			vec2 n2 = texture(noise_tex, p * 1.9 + rings[i].xy).rg;
			vec2 n3 = texture(noise_tex, p * 0.71 + rings[i].yx).gb;
			float lumps = clamp(n2.x * 0.75 + n3.x * 0.6 - 0.15, 0.0, 1.0);
			// on the net's own edge, thin and broken; only the ripples run outward
			float edge = l - r0 + (n3.y - 0.5) * 0.16 + (n2.y - 0.5) * 0.10;
			float w = max(0.055 + 0.075 * age, 0.6 * px);      // never thinner than a pixel can show: the ring still reads from far
			float band = exp(-edge * edge / (w * w)) * smoothstep(0.0, 0.06, age);
			float gaps = smoothstep(0.28, 0.64, n3.x * 0.65 + n2.y * 0.45);
			float white = smoothstep(0.30, 0.78, band * (0.1 + lumps * 1.5) * gaps * exp(-age * 1.15) * 1.6);
			float trace = band * smoothstep(0.30, 0.75, rough_ * 0.8 + lumps * 0.35) * (0.4 + 0.6 * gaps) * 0.34 * exp(-age * 0.95);
			sum.z = max(sum.z, rings[i].w * max(white * 0.92, trace));
		}
		sum.xy += dir * s * dies * 0.55;
	}
	return sum;
}

// Floating kit boats: the sea is left out inside each hull (x, z, cos yaw, sin yaw). boat_tilt: kind, roll,
// pitch (radians), height. v1.313: hull_tex holds each kind's half-width by height over its waterline (hull_low to
// hull_high, a block of 16 rows a kind) and place along it (hull_reach metres each way), cut from the hull's own skin.
// Each bit of sea is turned into the boat's own frame, so the hole follows the skin however the boat tips, and it
// stops hull_inset metres inside the skin.
uniform int boat_count = 0;
uniform vec4 boats[32];
uniform vec4 boat_tilt[32];
uniform sampler2D hull_tex : repeat_disable, filter_linear;
uniform float hull_reach[8];
uniform float hull_low = -0.6;
uniform float hull_high = 0.9;
uniform float hull_inset = 0.015;

// The rolling sea (scripts/sea.gd, data/water.json -> rolling). The surface itself rises and
// falls: a few long waves added together, worked out from the spot's place in the world, so the
// swell is the same everywhere and scripts/sea.gd can do the same sums for boats.
// roll_a: direction x, direction z, 2 pi / length, height. roll_b: how far the water slides
// sideways (times the height), speed of turning, head start, length.
uniform int roll_count = 0;
uniform vec4 roll_a[8];
uniform vec4 roll_b[8];
uniform float roll_total = 1.0;       // all the heights added up
uniform float roll_time = 0.0;        // the sea's clock, set by scripts/sea.gd every frame
uniform float roll_zoom = 1.0;        // how far the grid is stretched (it grows as the camera pulls back)
uniform float roll_even = 1.0;        // SEA5: the same for the waves' shape: it grows evenly with the distance, so no wave is lost at a stroke when the grid changes
uniform float roll_calm_from = 2.0;   // metres from land where the waves begin
uniform float roll_calm_to = 34.0;    // metres from land where they are at full height
uniform float roll_shore_min = 0.0;   // share of the waves left right at the land (a quay wall can take some; a beach none)
uniform float roll_bump = 1.0;        // the slopes are exaggerated this much in the light only, so sun and sky pick the waves out
uniform float roll_shade = 1.0;       // how strongly crests lighten and troughs darken, so the shape reads from above
uniform float whitecaps = 0.0;        // foam on the sharpest crests (0 = none)
uniform float cap_at = 0.5;           // how sharp a crest must be to whiten (lower = fewer)
uniform float clip_z = -1.0e6;        // no sea is drawn inland of this line (the harbour's quay)

// The look of the rolling sea (data/water.json -> rolling -> look): clean water coloured by
// how far it is from land, fine ripples, and foam drawn as a net.
uniform sampler2D ripple_tex : repeat_enable, filter_linear_mipmap;   // fine ripples (slopes in red and green)
uniform sampler2D lace_tex : repeat_enable, filter_linear_mipmap;     // foam as a net of white lines
uniform float zone_shallow = 16.0;    // metres from land where the turquoise shallows give way to the palette's shallow colour
uniform float zone_wobble = 9.0;      // metres the zone edges wander, so they are not ruled lines
uniform float deep_gain = 1.3;        // the palette's deep colour is made this much richer far out
uniform float reef_amount = 0.5;      // dark shapes of rock and weed seen through the shallows
uniform float reef_reach = 26.0;      // metres from land where they are lost
uniform float ripple_amount = 0.35;   // strength of the fine ripples in the light
uniform float ripple_tile = 7.0;      // metres one copy of the ripple picture covers
uniform float lace_tile = 5.0;        // metres one copy of the foam net covers
uniform float foam_spread = 3.5;      // the net of foam reaches this many foam widths out from the land
uniform float crest_glint = 0.2;      // a thread of light along the wave tops

// Ocean run W1: the sea by depth. depth_tex holds the sea floor's height (metres; under 0 is under
// water) for every square of the shore map, laid out the same way (shore_rect, isle_spot), from each
// island's depth file (tools/island/sea_floor.py). depth_on = 0 gives the look by distance above (the valley).
// The colour is light off the sea floor seen through the water: each colour of light fades with
// depth at its own rate (absorb; red goes first, so pale pebbles read turquoise in a metre or two),
// mixed with the water's own colour (the palette's shallow, then its deep made richer).
uniform sampler2D depth_tex : repeat_disable, filter_linear;
uniform float depth_on = 0.0;
uniform float depth_far = 24.0;               // metres of water where no map covers (between islands)
uniform vec3 depth_absorb = vec3(0.50, 0.16, 0.12);   // how fast red, green and blue fade, per metre
uniform float depth_path = 1.3;               // light goes down and back up, at a slant: this many times the depth
uniform vec3 floor_sand : source_color = vec3(0.80, 0.76, 0.64);
uniform vec3 floor_rock : source_color = vec3(0.20, 0.19, 0.14);
uniform vec3 floor_weed : source_color = vec3(0.07, 0.12, 0.06);
uniform float weed_amount = 0.6;              // dark meadows of sea grass on the sandy floor
uniform vec2 weed_depth = vec2(1.5, 26.0);    // between these depths
uniform float weed_size = 22.0;               // metres across a patch, roughly
uniform float rock_relief = 0.5;              // metres a lump stands above the floor round it to read as rock
uniform float rock_steep = 0.55;              // slope (rise over run) from which the floor is bare rock
uniform vec2 body_depth = vec2(2.0, 16.0);    // the water's own colour goes from the palette's shallow to its deep
uniform vec3 deep_rich : source_color = vec3(0.02, 0.09, 0.30);
uniform float deep_rich_mix = 0.35;           // the deep colour pushed this far towards a rich blue (not grey-green)
uniform float break_ratio = 0.78;             // a wave breaks where its height is more than this times the depth
uniform float break_scale = 1.0;              // the waves' height (from the rolling numbers) taken as this much for breaking

// Ocean run W2: the sea floor painted inside the water (data/water.json -> floor). The floor seen at each spot is found along the line of sight, bent at the surface.
uniform vec3 bed_mean = vec3(0.2224, 0.2115, 0.1716);   // V1: the pebbles' light (not quite their average, see there), by which their picture is divided (data/water.json, floor)
uniform sampler2D floor_sand_tex : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D floor_rock_tex : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D floor_weed_tex : source_color, repeat_enable, filter_linear_mipmap;
uniform float sand_tile = 4.0;                // metres one copy of each picture covers
uniform float rock_tile = 5.0;
uniform float weed_tile = 3.0;
uniform float pebble_crisp = 0.4;             // V1: from which smaller copy the pebbles are read (1 = the one that fits the dots of the screen, 0.4 = two and a half times as fine)
uniform float pebble_depth = 1.6;             // pebbles give way to sand by this depth
uniform float refract_index = 1.33;           // how much light bends at the surface (1 = not at all)
uniform float ripple_shift = 0.05;            // how far the ripples shift the floor, per metre of depth
uniform vec3 sun_dir = vec3(0.3, 0.8, 0.3);   // towards the sun (world), set every frame
uniform int shadow_count = 0;
uniform vec4 shadow_boats[16];                // x, z, and the direction the hull points (x, z)
uniform vec2 shadow_size[16];                 // half its length, half its width
uniform float shadow_amount = 0.5;            // how dark a boat's shadow is on the floor
uniform float shadow_soft = 0.06;             // how much softer it gets per metre of depth
uniform float floor_contrast = 1.5;           // the floor pictures' light and dark made stronger (1 = as they are)
// SHADOW1 (31 Dec 2026): one shadow for a boat (data/water.json, floor; scripts/boat_shade.gd). Clear water has nothing on its face for a shadow to lie on: the
// engine's own one there goes, and the one on the floor stays, where a sun's ray bent at the surface puts it. Where the floor is too deep to be seen, a soft dark cloud in
// the water beside the hull takes its place, without a mast's lines. A boat in a hill's shade has neither. boat_one = 0 gives two shadows, as before.
uniform float boat_one = 1.0;
uniform vec4 shadow_rig[16];                  // the hull's height over the water, the rig's, how far that reaches to the side, and how much sun the boat gets
uniform float boat_face = 0.08;               // how much of the shadow on the face of the water is left
uniform vec3 boat_cloud = vec3(0.85, 5.0, 11.0);   // how dark the cloud in deep water is, and the depths between which it takes over from the shadow on the floor
varying float boat_lift;                      // how much of the engine's shadow is taken away here
uniform float caustic_tile = 2.4;
uniform float caustic_speed = 0.02;
uniform vec2 caustic_depth = vec2(0.5, 3.0);  // strongest between these depths
uniform vec2 caustic_fade = vec2(0.04, 0.14); // and gone where a dot of the screen covers this many metres (far off)
// SEA1 (roofs and shadows run, 17 Dec 2026; first tried on test/cala-sea; data/water.json -> sea1; Test tools "Clear sea
// at Cala"). sea1_on = 0 gives the sea as before. Only round Cala: full strength within sea1_area.x metres of sea1_at,
// gone by sea1_area.y. Colour: the water's own colour from sea1_shallow to sea1_deep (softer, greener), and its own
// fading. Net of light: besides the near net, two larger, softer nets take over as the camera pulls back (each
// sea1_caus_step times bigger), so it stays at the target's height. Floor: far off only sea1_flat of the old flattening.
uniform float sea1_on = 0.0;
uniform vec2 sea1_at = vec2(75.0, 78.0);
uniform vec2 sea1_area = vec2(160.0, 320.0);
uniform vec3 sea1_shallow : source_color = vec3(0.13, 0.38, 0.40);
uniform vec3 sea1_deep : source_color = vec3(0.07, 0.19, 0.34);
uniform vec3 sea1_absorb = vec3(0.45, 0.16, 0.12);
uniform vec2 sea1_body = vec2(1.5, 14.0);
uniform float sea1_caus_step = 3.5;
uniform vec2 sea1_caus_swap = vec2(0.03, 0.09);
uniform float sea1_caus_gone = 0.9;
uniform float sea1_caus_far = 1.6;
uniform float sea1_caus_deep = 1.6;
uniform float sea1_flat = 0.35;
// SEA2 (roofs and shadows run, 17 Dec 2026; first tried on test/cala-sea; tools/sea/cala_floor.py; Test tools "Sea floor
// at Cala"). A piece of sea floor for Cala as two pictures from straight above: colour (alpha = how much shows) and
// height over the plain floor. The line of sight is stepped back up through the height picture, so a boulder is met where
// it stands, and it is shaded from the height picture's slopes by the sun. sea2_cut: rocks cleared for something built
// (x, z, radius): no height there above sea2_keep under the surface. sea2_on = 0 gives the painted floor alone.
uniform float sea2_on = 0.0;
uniform sampler2D sea2_col : source_color, repeat_disable, filter_linear_mipmap;
uniform sampler2D sea2_hgt : repeat_disable, filter_linear_mipmap;
uniform vec4 sea2_rect = vec4(-20.8, -9.8, 153.6, 153.6);
uniform float sea2_hmax = 4.0;
uniform float sea2_bright = 1.15;
uniform float sea2_sun = 0.85;
uniform float sea2_keep = 0.8;
uniform int sea2_ncut = 0;
uniform vec4 sea2_cut[32];
#ifndef OLD_FLOOR
// V12b (26 Dec 2026): dark beds of stone at Cala, a real net of sunlight, shadows on the floor (data/sea_beds.json -> look; scripts/sea_beds.gd; Test tools
// "Sea floor at Cala: dark beds"; --oldfloor sets OLD_FLOOR in this text). sea2_col and sea2_hgt are then the pictures of tools/sea/cala_beds.py.
uniform sampler2D beds_light : repeat_disable, filter_linear_mipmap;   // from when and until when the sun reaches the spot; how it slopes
uniform float beds_bright = 1.0;
uniform float beds_sun = 0.8;                 // how much of the light on the floor comes from the sun (the rest from all of the sky)
uniform float beds_shadow = 0.8;              // how dark the shadows of stones are (1 = no sun at all in them)
uniform float beds_edge = 0.02;               // how soft their edges are, as a part of the day
uniform float beds_soft = 0.1;                // the floor looks this much softer for each metre of water over it
uniform float beds_deep = 0.4;                // over dark stone the water itself is darker too, for no light comes back up from there
uniform float beds_rag = 3.0;                  // where the floor drops steeply, the pale water ends raggedly (metres up and down, times the slope)
uniform vec3 beds_blue = vec3(1.0);              // the water's own colour in Cala's shallows, times this
uniform vec2 beds_pale = vec2(0.42, 0.6);      // how light the floor must be for no such darkening, and the curve down to black
uniform float beds_boat = 0.3;                 // the water itself is this much darker in a boat's shadow
uniform vec2 beds_deep_gone = vec2(3.0, 11.0);   // and that is lost between these depths
uniform sampler2DArray net_stack : repeat_enable, filter_linear_mipmap;  // the net of light, many moments of it on top of each other; red: that moment, green: the next (tools/sea/caustics.py)
uniform float net_tile = 8.0;                 // metres one copy covers
uniform float net_steps = 16.0;               // how many moments
uniform float net_most = 4.0;                 // what white stands for, times the plain light
uniform float net_seconds = 20.0;             // once round them all
uniform float net_wander = 1.6;               // how far one place may be ahead of another (in rounds), so that no two copies look alike
uniform sampler2D net_ways : repeat_disable, filter_linear;   // KA10: which way the net runs here, laid out like depth_tex: metres a second to the east and south, -1 to 1 (tools/sea/lace_ways.py)
uniform float net_fresh = 6.0;                // KA10: every so many seconds the net is taken up afresh at each place, not everywhere at once
uniform float net_melt = 0.2;                 // over this part of that time the old one melts into the new one
uniform vec2 net_apart = vec2(0.016, 0.022);  // how far apart in that the places are: rounds for each metre to the east and to the south
uniform vec2 net_pace = vec2(1.0, 1.12);      // how fast the small and the large net run, times the way
uniform vec2 net_amount = vec2(0.6, 0.4);     // how strong at Cala, and elsewhere
uniform vec2 net_from = vec2(0.1, 0.9);       // it begins between these depths (metres)
uniform vec2 net_to = vec2(3.0, 9.0);         // and is gone between these
uniform float net_soft = 0.25;                // its lines are this much wider for each metre of water
uniform float net_stone = 0.35;               // how much of it is left on dark stone
#ifndef OLD_FLOOR
// KA10 (26 Dec 2026): one net of light that runs along `go` (metres a second) while its lines part and meet; 0 = as light as without it. Neighbouring places run a
// little differently, so a net that ran for ever would be pulled out of shape: after net_fresh seconds another piece of it takes over, in one place sooner than in
// the next (`turn`), and as nothing else tells them apart nobody sees it. `to` turns metres into copies; `moment` is where it is in its round (0 to 1).
float net_one(vec2 p, vec2 go, mat2 to, float clock_, float turn, float moment, vec2 gx, vec2 gy) {
	go /= 1.0 + net_fresh * dot(go, net_apart);        // (or it would run slower to the north, where the turn comes later and later, and faster to the south)
	float at = fract(moment) * net_steps;
	float m0 = min(floor(at), net_steps - 1.0);
	float c = clock_ / net_fresh + turn;
	float n = floor(c);
	float f = c - n;
	vec2 rg = textureGrad(net_stack, vec3(to * (p - go * (f - 0.5) * net_fresh) + fract(n * vec2(0.618, 0.755)), m0), gx, gy).rg;
	float a = mix(rg.r, rg.g, at - m0) * net_most - 1.0;
	float w = smoothstep(1.0 - net_melt, 1.0, f);
	if (w > 0.0) {
		rg = textureGrad(net_stack, vec3(to * (p - go * (f - 1.5) * net_fresh) + fract((n + 1.0) * vec2(0.618, 0.755)), m0), gx, gy).rg;
		a = (a * (1.0 - w) + (mix(rg.r, rg.g, at - m0) * net_most - 1.0) * w) / sqrt(w * w + (1.0 - w) * (1.0 - w));      // (two nets half and half would be fainter than one)
	}
	return a;
}
#endif
#endif
#ifndef OLD_ISLES
#ifndef OLD_DEPTH
// Y4 (26 Dec 2026): a sea floor with depth (data/sea_beds.json -> depth; Test tools "Sea: a floor with depth"; --flatfloor sets OLD_DEPTH in this text). "way" is
// how many metres of water the eye looks through to a spot of the floor: its depth, and more the lower one looks.
uniform vec2 y4_soft = vec2(1.0, 0.022);      // from how many metres of water on the floor gets softer, and how fast
uniform vec2 y4_veil = vec2(2.2, 0.055);      // from how many metres on light and dark grow alike, and how fast
uniform vec3 y4_pale = vec3(0.9, 1.05, 1.2);  // what stones and weed melt into: the sand there, times this
uniform vec3 y4_cala = vec3(0.31, 0.47, 0.50);    // the sand of Cala's own picture (data/sea_beds.json, cala: sand)
uniform float y4_shadow = 3.0;                // a bed that has gone soft keeps its shadow: how much darker it is for each metre of blur
uniform float y4_deep_dark = 0.3;             // over a dark bed the water itself stays dark longer than the stones can be told apart: how much slower that goes (1 = alike)
uniform float y4_low = 0.5;                   // so much more water to look through at a low look (on top of the true way)
uniform float y4_wobble = 9.0;                // metres of water down to which the ripples shift the floor more and more (4 before)
uniform vec4 y4_web = vec4(0.7, 2.1, 34.0, 0.65);   // the second net of light: how strong, how much larger, degrees it is turned, how long it is drawn out with the wind
uniform vec4 y4_net = vec4(0.2, 0.8, 2.6, 8.0);    // the nets begin between the first two depths; the small one is gone at the third + 2, both at the fourth
uniform vec4 y4_gusts = vec4(60.0, 0.5, 0.2, 1.35);    // where the light gathers and where not: metres across, metres a second, least and most of the nets there
uniform vec2 y4_far = vec2(0.07, 0.22);       // the nets fade where a dot of the screen covers this many metres
uniform vec2 y4_flat = vec2(0.12, 0.42);      // and at a look as low as this (0 = along the water, 1 = straight down)
uniform vec3 y4_sky = vec3(0.6, 0.25, 0.3);    // at a low look: more of the sky on the water, less of the floor, and that light more broken up by the ripples
uniform float y4_isle_edge = 0.9;             // and how soft their edges get: metres of height of a stone for each metre of blur
uniform float y4_isle_open = 0.2;             // how much more broken up the beds of the other islands are
#endif

// V13 (26 Dec 2026): dark beds of stone and weed with lanes of sand along every shore but Cala's own square (data/sea_beds.json -> isles; tools/sea/isle_beds.py;
// scripts/sea_beds.gd; Test tools "Sea: floors of all islands"; --oldisles sets OLD_ISLES in this text). Read only where Cala's own picture is not.
uniform sampler2D isle_plan : repeat_disable, filter_linear;             // laid out like depth_tex: how deep the stony floor lies under sand; how much weed
uniform sampler2D isle_col : source_color, repeat_enable, filter_linear_mipmap;    // one piece of stony floor: colour, and height in the fourth channel
uniform sampler2D isle_light : repeat_enable, filter_linear_mipmap;      // from when until when the sun reaches the spot; how it slopes
uniform float isle_tile = 51.2;               // metres one piece covers
uniform float isle_hmax = 2.6;                // metres that white stands for in its height
uniform float isle_buried = 2.6;              // metres of sand over it where there is only sand
uniform float isle_low = 1.2;                 // a stone's top lies at least so far under the water
uniform float isle_full = 2.6;                // metres of water over that from which stones have their full height
uniform float isle_weed = 0.55;               // how high the weed stands where there is most of it
uniform float isle_bright = 1.0;
uniform vec2 isle_gone = vec2(4.5, 12.0);     // the depths between which the beds melt into the blue
uniform vec2 isle_steep = vec2(1.5, 3.2);      // how steep the floor may be, before the stones on it look like drips
uniform float isle_foot = 0.35;               // how dark the sand is at the foot of a stone
#endif
uniform float floor_gone = 20.0;              // v1.273: metres of water from which the floor cannot be seen (data/water.json -> depth)
uniform int floor_steps = 6;                  // steps down the line of sight to find the floor
uniform float floor_reach = 12.0;             // metres of depth the search goes down at most

// Ocean run W3: open-sea polish (data/water.json -> rolling -> polish).
// Sets: a slow swell of the swell. Every wave at least set_from metres long is lifted and lowered by
// 1 + set_amount x sin(set_k x (set_dir . spot) - set_w x time): groups of higher waves pass, then calmer
// ones. Only the height changes (not how far the water slides), so crests never fold. sea.gd does the same.
uniform float polish_on = 0.0;
uniform vec2 set_dir = vec2(0.0, -1.0);
uniform float set_k = 0.02;
uniform float set_w = 0.05;
uniform float set_amount = 0.0;
uniform float set_from = 25.0;
// Three ripple layers, each a different size and never two copies of one picture at nearby sizes:
// a broad swell (the slope of the soft noise, swell_tile metres a copy), the medium chop (the ripple
// picture, ripple_tile), fine glitter (the ripple picture again but glitter_ratio times smaller and turned).
uniform float swell_tile = 200.0;
uniform float swell_amount = 0.35;
uniform float chop_amount = 1.0;
uniform float glitter_ratio = 5.6;
uniform vec2 glitter_turn = vec2(0.7986, 0.6018);    // cos and sin of the turn (37 degrees)
uniform float glitter_amount = 0.5;
// Sun glitter: tiny facets that catch the sun, a sharp sparkle close by and a broad path of light far off.
uniform float sparkle = 1.2;
uniform float sparkle_power = 900.0;
uniform float sparkle_far_power = 70.0;
uniform vec3 sparkle_colour : source_color = vec3(1.0, 0.94, 0.82);
// Far off the sea fades into the horizon haze, and the surface stops moving (its waves are too small to see).
uniform vec3 haze_colour : source_color = vec3(0.64, 0.75, 0.83);
uniform float haze_from = 450.0;
uniform float haze_to = 1500.0;
uniform float haze_amount = 0.8;
uniform float haze_glow = 0.45;
uniform float haze_flatten = 0.7;
uniform vec2 haze_steep = vec2(0.25, 0.6);    // and only where the sea is seen at a low slant (none looking down from above)             // how much of the waves' shape is left out of the light there
uniform float wave_far_from = 400.0;
// Soft shore (13 Dec 2026, data/water.json -> soft).
// Far off, the fine foam net and the pebble pictures turn into noise, so the shore swaps to a simpler
// look by how many metres one dot of the screen covers (soft_far): a smooth foam band and flat sand.
// The foam is calmer and less white, strongest where the coast is exposed (points and headlands) and
// faint in sheltered coves; the thin water at the very edge darkens like wet stones, matching the wet
// sand on land, so the seam where water meets ground does not show as a bright stepped line.
uniform float soft_on = 0.0;
uniform vec2 soft_far = vec2(0.035, 0.16);    // metres per screen dot where the far look starts and is complete
uniform vec3 soft_foam_colour : source_color = vec3(0.80, 0.86, 0.86);
uniform float soft_foam_max = 0.62;           // the most foam covers the water (1 = solid)
uniform float soft_far_foam = 0.55;           // how strong the smooth band is from far off
uniform float soft_far_width = 2.2;          // metres wide the smooth band is from far off (on exposed coast)
uniform float soft_reach = 12.0;              // metres out to look for whether a stretch of coast is a cove or a point
uniform vec2 soft_expose = vec2(-4.0, 6.0);   // from sheltered (cove) to exposed (point)
uniform float soft_cove = 0.25;               // share of the foam left in the most sheltered coves
uniform float soft_width = 0.6;               // how much the foam's width swings along the coast (0 = even)
uniform float soft_edge_depth = 0.45;         // metres of water over which the edge darkens like wet stone
uniform float soft_edge_dark = 0.62;          // how dark (1 = no change)
uniform vec3 soft_wet_colour : source_color = vec3(0.46, 0.42, 0.34);   // the thinnest water takes on the wet sand's colour on land
uniform float soft_wet_mix = 0.75;            // how much, right at the edge
uniform float soft_flat = 0.85;               // far off, how much of the floor pictures' grain is flattened away
uniform float soft_patch = 0.22;              // broad light and dark patches of sand in the shallows (both near and far)
uniform float soft_patch_size = 38.0;         // metres across a patch, roughly
// Close-up water (13 Dec 2026, data/water.json -> close).
// Pebbles under the water get real depth by parallax (the v1.7 trick, here along the bent line of sight),
// with their gaps shaded; the floor blurs with depth; the caustics are weaker and softer.
uniform sampler2D peb_hgt : repeat_enable, filter_linear_mipmap;
uniform float peb_depth = 0.06;               // metres between pebble tops and the gaps between them
uniform vec2 peb_fade = vec2(0.006, 0.02);    // metres per screen dot where the depth starts to fade, and is gone
uniform float peb_gap_dark = 0.55;            // how dark the gaps between pebbles are (1 = no change)
uniform float blur_rate = 0.8;                // the floor blurs this many steps of detail per metre of water
uniform float blur_max = 3.0;
uniform vec2 close_caus = vec2(0.10, 0.95);   // the caustics' soft edge
uniform float close_caus_amount = 0.38;       // and their strength
uniform float wave_far_to = 1000.0;

// Sea round one (22 Dec 2026, data/water.json -> sea3; Test tools "Sea: new foam and open sea"; --nosea3). sea3_on = 0
// gives the sea of v1.306. Looks only: no depth, shore map or rule about boats is touched.
// Foam ages: foam_age_tex says how long each dot of foam lasts (red, spread evenly), so a rising threshold wears it from
// thick white through lace to nothing. Whitecaps, the wash on the shore and the wash round rocks, pier legs and walls
// (wash_tex, scripts/sea_wash.gd) all use it, each with its own age in seconds since the wave went by.
uniform float sea3_on = 0.0;
uniform float roll_bend = 0.0;                // metres the waves' rows are bent (scripts/sea.gd bend() does the same)
uniform sampler2D foam_age_tex : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D wash_tex : repeat_disable, filter_linear, hint_default_white;
uniform sampler2D soft_depth_tex : repeat_disable, filter_linear;
uniform vec3 sea3_shallow : source_color = vec3(0.13, 0.42, 0.44);
uniform vec3 sea3_deep : source_color = vec3(0.08, 0.24, 0.38);
uniform vec2 sea3_body = vec2(2.0, 20.0);     // smoothed depth over which the water's own colour goes from one to the other
uniform float sea3_soften = 0.6;              // how far the floor's fading follows the smoothed depth (0 = the true depth)
uniform vec3 sea3_foam : source_color = vec3(0.90, 0.94, 0.94);
uniform vec3 sea3_air : source_color = vec3(0.45, 0.74, 0.72);   // water full of bubbles, under and round fresh foam
uniform float sea3_tile = 11.0;               // metres one copy of the foam picture covers
uniform float sea3_caps = 0.55;               // how much of the open sea's crests break (0 = none)
uniform float sea3_cap_life = 6.0;            // seconds a whitecap's foam lasts
uniform float sea3_shore = 3.4;               // metres the shore's wash reaches where the coast is exposed
uniform float sea3_beat = 6.5;                // seconds between one wash and the next
uniform float sea3_rock = 2.4;                // metres the wash reaches round a rock or wall
uniform float sea3_gust = 0.16;               // how much wind patches darken and lighten the open sea
uniform float sea3_sparkle = 1.0;
uniform vec3 sea3_sun = vec3(1.0);            // the sun's light, set every frame: none at night, warm in the evening
uniform float sea3_chop = 1.0;                // how strongly the small waves show as light and dark

// No weave (v1.314, Test tools "Sea: no weave"; --oldweave). ripple_tex is nearly all rows one way, and sea round one
// laid two of it across each other, 34 degrees apart, both strong: that crossed like cloth. Instead: a picture of short
// waves from many sides (ripple_short_tex, tools/sea/ripple_short.py), its ground bent by slow noise so rows wander, and
// two sizes of it that take turns from patch to patch, so they are seldom both strong in one place.
uniform sampler2D ripple_short_tex : repeat_enable, filter_linear_mipmap;
uniform float sea3_weave = 0.0;               // 1 = the new small waves, 0 = v1.313's
uniform float sea3_warp = 7.0;                // metres the small waves' ground is bent
uniform float sea3_warp_size = 90.0;          // metres across one bend
uniform float sea3_patch = 45.0;              // metres across the patches where one size or the other leads
uniform vec2 sea3_ripples = vec2(11.0, 27.0); // metres one copy of the picture covers, at each size

// ---- V12 (25 Dec 2026): repairs of the sea (data/water.json -> mend; Test tools "Sea: repairs"; --oldsea). The old sea is this same file read with
// OLD_SEA set (scripts/sea_mend.gd), so neither of the two pays for the other.
#ifndef OLD_SEA
uniform vec3 mend_sand : source_color = vec3(0.60, 0.58, 0.46);   // the shared sand under the water
uniform vec3 mend_foam : source_color = vec3(0.88, 0.96, 1.0);   // the foam
uniform vec2 mend_weed_edge = vec2(0.48, 0.57);  // from where to where in the noise the sea grass begins
uniform float mend_sky = 0.6;                 // how much of the clear sky lies on the water seen at a slant
uniform float mend_sky_most = 0.15;           // the share of it that nowhere is passed
uniform vec3 sky_clear : source_color = vec3(0.0);   // the clear sky's colour at this hour (main.gd, every frame)
uniform float mend_gloss = 0.35;              // how much of the sky the water mirrors, looked at from above
uniform float mend_metal = 0.05;              // and how much of that takes on the water's own colour
uniform vec2 mend_rough = vec2(0.6, 0.8);     // how blurred the mirrored sky is, looked at from above and at a slant (clouds become soft light, no smears)
uniform float mend_glints = 6.0;              // how bright a glint is, against white in the same sun
uniform float mend_glint_share = 0.30;        // how many places hold one, where the sea lies just right for it
uniform float mend_glint_slope = 0.30;        // how far from just right the small waves still tilt it (higher = a wider field of glints)
uniform float mend_glint_small = 2.5;         // the small waves count this many times for that: they gather the glints in flocks
uniform vec2 mend_glint_size = vec2(0.11, 1.05);   // half a glint's width: metres, but never less than so many dots of the screen
uniform float mend_glint_cell = 0.8;          // metres from one place for a glint to the next, close by
uniform float mend_glint_apart = 4.5;         // and never less than so many dots of the screen
uniform float mend_glint_rate = 0.9;          // how often a place changes, times a second
uniform vec2 mend_moon = vec2(0.6, 0.55);     // the moon's glints against the sun's: how bright (its light is dimmer already), and how many
uniform vec2 mend_sheen = vec2(0.45, 0.25);   // how rough the sea is for the soft shine of lamps, the sun and the moon; and the share of it the sun and the moon get (their glints do the rest)
uniform float mend_weed_fray = 0.28;          // how far the edges of the sea grass are frayed
uniform vec3 mend_rock : source_color = vec3(0.36, 0.36, 0.28);   // rock on the sea floor
uniform vec2 mend_lump = vec2(0.6, 2.4);      // metres a lump stands above the floor round it before rock breaks through its sand, and where it is mostly rock
uniform vec2 mend_steep = vec2(0.55, 1.25);   // the same for a slope (rise over run)
uniform float mend_ragged = 3.2;              // metres across one lump of the broken rock
varying vec4 glint_two;                       // the two sizes of places: how much of a glint covers this dot of the screen, and how likely the place must be to show it
varying vec4 glint_lie;                       // which way the sea leans here (long waves and part of the small ones), how many places count, how much the finer size counts

varying float foam_lies;                      // 1 = foam here, which hardly shines

vec4 hash_four(vec2 p) {
	vec4 q = fract(vec4(p.xyxy) * vec4(0.1031, 0.1030, 0.0973, 0.1099));
	q += dot(q, q.wzxy + 33.33);
	return fract((q.xxyz + q.yzzw) * q.zywx);
}

// one size of places for glints: a loose grid lying still on the sea, one place in each square. x = how much of a round glint covers this dot of the screen
// (measured in dots, so it is round from every side), y = a number that changes slowly by itself, 0 to 1: the glint shows where it is under the chance for it.
vec2 glint_place(vec2 p, float size, mat2 dots, float r, float t) {
	vec2 id = floor(p / size);
	vec4 h = hash_four(id + vec2(size * 17.0, 3.0));
	vec2 d = dots * (p - (id + 0.22 + 0.56 * h.xy) * size);
	float wide = r * (0.45 + 0.55 * h.z + 1.1 * pow(h.w, 6.0));      // many small ones, a few big
	float l = length(d);
	float strong = 0.06 + 0.94 * pow(fract(h.x * 7.3 + h.w), 3.0);       // most of them faint, a few dazzling
	vec2 e = abs(p / size - id - 0.5);
	float inside = smoothstep(0.5, 0.36, max(e.x, e.y));      // the breath of light ends before its square of the grid does
	float cover = (smoothstep(wide + 0.7, wide * 0.4, l) + 0.018 * smoothstep(wide * 3.0 + 1.0, 0.0, l) * inside) * min(1.0, wide) * strong;      // a soft edge, and a breath of light round it
	if (cover <= 0.0) {
		return vec2(0.0, 1.0);
	}
	float clock = t * mend_glint_rate * (0.6 + 0.8 * h.w) + h.z * 57.0;
	float turn = floor(clock);
	float a = fract(clock);
	float need = hash_four(id * 1.7 + vec2(turn * 0.37, size + turn)).x;
	return vec2(cover * smoothstep(0.0, 0.25, a) * smoothstep(1.0, 0.6, a), need);
}
#endif

#ifndef OLD_WAVES
// V13 (26 Dec 2026): the swell seen from above, and foam as broken lace (data/water.json -> lace, each as lace_<name>; scripts/sea_mend.gd; Test tools
// "Sea: calmer waves, lace foam"; --oldwaves sets OLD_WAVES in this text).
uniform float lace_crest = 0.3;               // how much lighter the tops of the long waves are
uniform float lace_dip = 0.3;                 // and how much darker the dips
uniform float lace_face = 0.5;                // a side of a wave that leans to the eye shows the deep, one that leans away the sky: how much
uniform float lace_even = 0.4;                // how much of that is left where the swell is weakest (it comes and goes in broad patches)
uniform vec3 lace_dip_tint : source_color = vec3(0.55, 0.78, 1.0);   // the dips lose this much less of red, green and blue
uniform float lace_most = 0.52;               // the most of the water foam covers where it is thickest (the rest are holes)
uniform float lace_thin = 0.35;               // how much of the water a thin thread hides (thick foam: nearly all)
uniform float lace_rim = 0.40;                // the foam that is always there, right at the land or the rock
uniform float lace_rise = 0.16;               // a wash comes up over this part of its beat (0 = it is there at once)
uniform vec2 lace_gap = vec2(0.40, 0.56);     // where the soft noise is under the first number there is no foam, over the second all of it: patches with water between
uniform vec2 lace_reach = vec2(1.6, 1.25);    // how much further than before V13 a wash runs: at the shore, and round rocks and walls (thinner, so there is no more white in all)
uniform float lace_cove = 0.75;               // in a sheltered cove the wash runs this share of how far it runs on open coast
uniform float lace_milk = 0.9;                // how milky the water is under and between the threads (bubbles below the surface)
uniform vec2 lace_front = vec2(0.34, 0.9);    // the white line at the front of a wash: metres wide, how thick
#endif
#ifndef OLD_SHORE
#include "res://shaders/shore_waves.gdshaderinc"
#include "res://shaders/shore_sea.gdshaderinc"
#endif
#ifndef OLD_OPEN
#include "res://shaders/open_sea.gdshaderinc"
#endif

varying vec3 wpos;
varying flat uint boats_near;         // SEA5: which of the boats can touch this triangle (a bit for each): almost everywhere none, so no dot need ask them
varying vec2 rest;                    // where this bit of water sits when the sea is still

// SHADOW1: the sun's way in the water: metres aside for each metre down
vec2 sun_bent() {
	return sun_dir.xz / (boat_one > 0.5 ? sqrt(refract_index * refract_index - dot(sun_dir.xz, sun_dir.xz)) : sun_dir.y);
}

// Is a boat between this bit of the water's face and the sun? 1 = yes. Its hull and its rig are taken as two boxes that the ray up to the sun goes through or misses.
float boat_between(vec2 p) {
	if (boat_one < 0.5 || sun_dir.y < 0.05) {
		return 0.0;
	}
	vec2 s = sun_dir.xz / sun_dir.y;
	float most = 0.0;
	for (int i = 0; i < shadow_count; i++) {
		vec4 rig = shadow_rig[i];
		vec2 dv = p - shadow_boats[i].xy;
		vec2 mid = dv + s * rig.y * 0.5;
		float far_ = shadow_size[i].x + rig.z + 2.0 + length(s) * rig.y * 0.5;
		if (rig.w <= 0.0 || dot(mid, mid) > far_ * far_) {
			continue;
		}
		vec2 zw = shadow_boats[i].zw;
		vec2 a = vec2(dot(dv, zw), dv.x * zw.y - dv.y * zw.x);
		vec2 b = vec2(dot(s, zw), s.x * zw.y - s.y * zw.x);
		b = mix(b, vec2(0.0001), lessThan(abs(b), vec2(0.0001)));
		for (int k = 0; k < 2; k++) {
			vec2 box = shadow_size[i] + (k == 0 ? vec2(0.45) : vec2(1.8, 0.45 + rig.z - shadow_size[i].y));
			vec2 h0 = (-box - a) / b;
			vec2 h1 = (box - a) / b;
			vec2 lo = min(h0, h1);
			vec2 hi = max(h0, h1);
			float through = min(min(hi.x, hi.y), (k == 0 ? rig.x : rig.y) + 0.5) - max(max(lo.x, lo.y), -0.5);
			most = max(most, smoothstep(0.0, 0.25, through) * rig.w);
		}
	}
	return most;
}

// The cloud under a boat in deep water: the light that comes back up from the first metres is missing where the hull keeps the sun out. Three depths, softer the deeper.
float boat_under(vec2 p, vec3 to_eye) {
	if (boat_one < 0.5 || sun_dir.y < 0.05) {
		return 0.0;
	}
	vec2 aside = sun_bent() - to_eye.xz / sqrt(refract_index * refract_index - dot(to_eye.xz, to_eye.xz));      // (down along the look, and from there up to the sun)
	float sum = 0.0;
	for (int i = 0; i < shadow_count; i++) {
		vec2 dv = p - shadow_boats[i].xy;
		float far_ = shadow_size[i].x + 3.0 + 5.0 * length(aside);
		if (shadow_rig[i].w <= 0.0 || dot(dv, dv) > far_ * far_) {
			continue;
		}
		vec2 zw = shadow_boats[i].zw;
		float here = 0.0;
		for (int k = 0; k < 3; k++) {
			float down = k == 0 ? 0.9 : (k == 1 ? 2.6 : 5.0);
			vec2 q = dv + aside * down;
			vec2 l = vec2(dot(q, zw), q.x * zw.y - q.y * zw.x) / (shadow_size[i] + 0.15 * down);
			float soft = (0.35 + 0.3 * down) / shadow_size[i].y;
			here += (k == 0 ? 0.42 : (k == 1 ? 0.34 : 0.24)) * (1.0 - smoothstep(max(1.0 - soft, 0.0), 1.0 + soft, length(l)));
		}
		sum = max(sum, here * shadow_rig[i].w);
	}
	return sum;
}

// sea round one: where the waves think a spot is (scripts/sea.gd bend() does the same sums)
vec2 bend(vec2 p) {
	return p + roll_bend * vec2(sin(p.y * 0.023 + 1.1) + 0.5 * sin(p.y * 0.061 + p.x * 0.013), sin(p.x * 0.019 + 0.4) + 0.5 * sin(p.x * 0.053 - p.y * 0.017));
}

// the bubbles under foam that covers `amt` of the water
float lace_air(float amt) {
#ifndef OLD_WAVES
	return amt * lace_milk;
#else
	return amt * amt * 0.8;
#endif
}

// foam left where `amt` (0 to 1) of it should cover: x = cover, y = how thick it is there. far: the picture is too small to see
vec2 foam_wear(vec2 st, float amt, float far) {
	vec2 f = texture(foam_age_tex, st).rg;
	float edge = 0.05 + 0.10 * (1.0 - amt);
	float c = smoothstep(1.0 - amt - edge, 1.0 - amt + edge, f.r) * smoothstep(0.0, 0.06, amt);
	float thick = clamp((f.r - (1.0 - amt)) * 2.2, 0.0, 1.0);
	return vec2(mix(c, amt * (0.35 + 0.65 * f.r), far), mix(thick * (0.72 + 0.28 * f.g), 0.6, far));
}

// how much of the waves is left at a spot: none (or roll_shore_min) at the land, all in open water
float roll_calm(vec2 p) {
	vec3 spot = isle_spot(p);
	float sd = spot.z > 0.5 ? textureLod(shore_tex, (spot.xy - shore_rect.xy) * shore_rect.zw, 0.0).r : 1000.0;
	return mix(roll_shore_min, 1.0, smoothstep(roll_calm_from, roll_calm_to, sd));
}

#ifndef OLD_SHORE
// BW1: and of that what gets behind walls and into coves
float roll_left(vec2 p) {
	vec3 spot = isle_spot(p);
	return spot.z > 0.5 ? shore_left(textureLod(shore_waves, (spot.xy - shore_rect.xy) * shore_rect.zw, 0.0).g) : 1.0;
}
#endif

#ifndef OLD_DEPTH
// Y4: a step on the floor made at least `least` long, so that a picture looked up with it is blurred by so much
vec2 at_least(vec2 g, float least) {
	return g * sqrt(1.0 + least * least / max(dot(g, g), 1e-10));
}
#endif

// W2: metres of water over the floor at a spot of the world (depth_far where no map covers it)
float floor_depth(vec2 p) {
	vec3 sp = isle_spot(p);
	return sp.z > 0.5 ? max(-textureLod(depth_tex, (sp.xy - shore_rect.xy) * shore_rect.zw, 0.0).r, 0.0) : depth_far;
}

// W3: how much the long waves are raised (over 1) or lowered (under 1) by the sets here and now
float roll_set(vec2 p) {
	return polish_on > 0.5 ? 1.0 + set_amount * sin(set_k * dot(set_dir, p) - set_w * roll_time + 0.4) : 1.0;
}

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	rest = w.xz;
	float calm = roll_calm(w.xz);
#ifndef OLD_SHORE
	calm *= roll_left(w.xz);
#endif
	float sp = UV.x * roll_even;                    // size of the grid's squares here, in metres (SEA5: as scripts/sea.gd counts it for the waves)
	vec3 off = vec3(0.0);
	float env = roll_set(w.xz);
	vec2 wb = bend(w.xz);
	if (polish_on > 0.5) {                          // W3: no moving surface far out, only its light
		calm *= 1.0 - smoothstep(wave_far_from, wave_far_to, length(w.xz - CAMERA_POSITION_WORLD.xz));
	}
	for (int i = 0; i < roll_count; i++) {
		// a wave shorter than a few squares cannot be shaped by the grid: leave it to the light
		float fit = smoothstep(4.0 * sp, 8.0 * sp, roll_b[i].w);
		float f = roll_a[i].z * dot(roll_a[i].xy, wb) - roll_b[i].y * roll_time + roll_b[i].z;
		float amp = roll_a[i].w * fit * calm;
		off.xz += roll_a[i].xy * (roll_b[i].x * amp * cos(f));
		off.y += amp * (roll_b[i].w >= set_from ? env : 1.0) * sin(f);
	}
	w += off;
	boats_near = 0u;
	float about = UV.x * roll_zoom * 1.6;           // (as far as the other two corners of a triangle can be; the finest of the eye is what counts, so rather too many than one too few)
	for (int i = 0; i < boat_count; i++) {
		vec2 dv = w.xz - boats[i].xy;
		float hl = hull_reach[clamp(int(boat_tilt[i].x + 0.5), 0, 7)] + 1.5 + about;
		boats_near |= dot(dv, dv) < hl * hl ? 1u << uint(i) : 0u;
	}
	VERTEX += vec3(off.x / roll_zoom, off.y, off.z / roll_zoom);
	wpos = w;
}

// V1, second try (25 Dec 2026): the smaller copies of noise.png (picked by the longer side of what a dot of the screen covers) made the sea towards the
// horizon flat: a dot there covers many metres in depth but few sideways, and the ripples and small white caps were blurred in both. So the copy is chosen
// finer the more slanting the view (far_crisp 1 = by the shorter side, 0 = as Godot does). One number for all reads: asking for it costs the card nothing.
// (Reading along the slant, filter_..._anisotropic, looked the same and made the open sea a quarter dearer.)
#define NOISE(p) texture(noise_tex, p, slant)

// SEA5: the white caps read the noise four times smaller: they are so broad that it gives the same (a hundredth apart), and far out the graphics card need not fetch the big one
#define CAP_COPY 2.0

void fragment() {
	vec2 slant_x = dFdx(wpos.xz);
	vec2 slant_y = dFdy(wpos.xz);
	float slant = -0.5 * far_crisp * abs(log2(max(dot(slant_x, slant_x), 1e-9) / max(dot(slant_y, slant_y), 1e-9)));
	if (rest.y < clip_z) {
		discard;
	}
	if (fog_on > 0.5 && fog_all(wpos.xz)) {       // FOG1: the cover over the unknown sea hides it wholly here
		discard;
	}
	for (uint left = boats_near; left != 0u; left &= left - 1u) {
		int i = int(findLSB(left));
		vec2 dv = wpos.xz - boats[i].xy;
		int kind = clamp(int(boat_tilt[i].x + 0.5), 0, 7);
		float hl = hull_reach[kind] + 1.0;
		if (dot(dv, dv) > hl * hl) {
			continue;                         // v1.273: nowhere near this boat
		}
		// into the boat's own frame: turn, then undo its pitch, then its roll (sea.gd tips it by pitch, then roll)
		vec3 q = vec3(dv.x * boats[i].z - dv.y * boats[i].w, wpos.y - boat_tilt[i].w, dv.x * boats[i].w + dv.y * boats[i].z);
		float cp = cos(boat_tilt[i].z);
		float sp = sin(boat_tilt[i].z);
		q = vec3(q.x, q.y * cp - q.z * sp, q.y * sp + q.z * cp);
		float cr = cos(boat_tilt[i].y);
		float sr = sin(boat_tilt[i].y);
		q = vec3(q.x * cr + q.y * sr, -q.x * sr + q.y * cr, q.z);
		if (q.y < hull_low || abs(q.z) > hull_reach[kind]) {
			continue;                         // under the hull, or past its ends
		}
		float row = clamp((q.y - hull_low) / (hull_high - hull_low), 0.0, 1.0) * 15.0 + 0.5 + float(kind) * 16.0;
		float along = (q.z / hull_reach[kind] * 0.5 + 0.5) * 63.0 + 0.5;
		if (abs(q.x) < textureLod(hull_tex, vec2(along / 64.0, row / 128.0), 0.0).r - hull_inset) {
			discard;
		}
	}
	if (FIRST_PASS_NEAR_TOO) {                // HI1: only how far off and which way it lies is asked for (SEA5: close by too)
		ROUGHNESS = 0.7;
	} else {
	vec2 uv = wpos.xz;
	float t = roll_time;                     // Y7 (26 Dec 2026): the sea's own clock for ripples, foam and light too, not TIME: it stands still in a pause
	vec3 spot = isle_spot(uv);
	float sd = spot.z > 0.5 ? texture(shore_tex, (spot.xy - shore_rect.xy) * shore_rect.zw).r : 1000.0;
	vec2 suv = (spot.xy - shore_rect.xy) * shore_rect.zw;
	float sfar = soft_on * smoothstep(soft_far.x, soft_far.y, max(length(dFdx(uv)), length(dFdy(uv))));
	float expo = 1.0;
#ifndef OLD_SHORE
	// V14: when the waves arrive here and how much of the swell comes in (one lookup in place of the four below)
	vec2 te = vec2(0.0, 1.0);
	float live = 0.0;
	if (spot.z > 0.5 && sd < shore_calm.w) {
		te = textureLod(shore_waves, suv, 0.0).rg;
		live = 1.0 - smoothstep(live_from.x, live_from.y, sd);
		expo = te.y;
	}
	float swell_in = te.y;                            // 1 = open sea (the picture says so itself further out), less behind walls and headlands and in coves
	float stir = shore_stir(te.y);                    // BW1: 0 = calm water, the very same for the boats that unload: no foam, no breaking waves
#else
	if (soft_on > 0.5 && spot.z > 0.5 && sd < soft_reach * 2.0) {
		// a cove has land on several sides, so the spots round it are nearer land than it is; a point the opposite
		float ex = soft_reach * shore_rect.z;
		float ez = soft_reach * shore_rect.w;
		float ar = (textureLod(shore_tex, suv + vec2(ex, 0.0), 0.0).r + textureLod(shore_tex, suv - vec2(ex, 0.0), 0.0).r
			+ textureLod(shore_tex, suv + vec2(0.0, ez), 0.0).r + textureLod(shore_tex, suv - vec2(0.0, ez), 0.0).r) * 0.25;
		expo = mix(soft_cove, 1.0, smoothstep(soft_expose.x, soft_expose.y, ar - sd));
	}
#endif
	float dep = -1.0;                                 // metres of water (W1); -1 = the look by distance
#ifndef OLD_SHORE
	float sdep_now = 0.0;
#endif
	vec3 bed = vec3(0.0);
	if (depth_on < 0.5) {
		bed = texture(bed_tex, uv / bed_tile).rgb;
	}
	vec3 col;
	vec3 pale = mix(shallow, lagoon_colour, lagoon_mix);
	if (depth_on > 0.5) {
	// ---- the sea by depth (ocean run W1) ----
	dep = spot.z > 0.5 ? max(-textureLod(depth_tex, suv, 0.0).r, 0.0) : depth_far;
	// v1.273: where the water is so deep that the floor is lost in its colour, none of the floor is worked out
	float sdep = sea3_on > 0.5 ? (spot.z > 0.5 ? textureLod(soft_depth_tex, suv, 0.0).r : depth_far) : dep;
#ifndef OLD_SHORE
	sdep_now = sdep;
#endif
	vec3 body3 = mix(sea3_shallow, sea3_deep, smoothstep(sea3_body.x, sea3_body.y, sdep));
	float gone_ = floor_gone * 0.85;                  // SEA5: from here down nothing of the floor is let through (see trans below), so it need not be worked out
	bool deep_here = dep >= gone_;
	if (deep_here && spot.z > 0.5) {
		// and along the line of sight too (a steep shore can rise into it)
		vec3 ev = normalize(wpos - CAMERA_POSITION_WORLD);
		deep_here = floor_depth(uv + ev.xz * floor_reach) >= gone_;
	}
	if (deep_here) {
		float s1d = sea1_on * (1.0 - smoothstep(sea1_area.x, sea1_area.y, distance(uv, sea1_at)));
		col = mix(mix(shallow, mix(deep * deep_gain, deep_rich, deep_rich_mix), smoothstep(body_depth.x, body_depth.y, dep)),
			mix(sea1_shallow, sea1_deep, smoothstep(sea1_body.x, sea1_body.y, dep)), s1d);
		if (sea3_on > 0.5) {
			col = body3;
		}
		col *= 1.0 - boat_cloud.x * boat_under(uv, normalize(CAMERA_POSITION_WORLD - wpos)) * smoothstep(0.05, 0.3, sun_dir.y);      // SHADOW1
	} else {
	float relief = 0.0;
	float steep = 0.0;
	vec2 fq = uv;                                     // the spot of sea floor seen here (W2: moved by the bend of light)
#ifndef OLD_DEPTH
	float slant = 1.0;                                // Y4: metres of water to look through for each metre down
#endif
	vec2 ray_m = vec2(0.0);                           // close-up: how far the line of sight moves sideways per metre down
	float fdep = depth_far;                           // and the depth of water over it
	float path = depth_path;
	if (spot.z > 0.5) {
		vec2 fuv = suv;
		fdep = dep;
		// W2: light from the floor bends at the surface, so the floor seen here lies further along
		// the line of sight, more so the deeper it is and the lower the eye; the ripples shift it a little.
		vec3 wv = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);   // from the water up to the eye
		float ci = clamp(wv.y, 0.05, 1.0);
		float si = sqrt(1.0 - ci * ci);
		float st = si / refract_index;
		float ct = sqrt(1.0 - st * st);
		vec2 away = si > 0.001 ? -wv.xz / si : vec2(0.0);
		vec2 per_m = away * (st / ct);
		ray_m = per_m;
		vec2 rs = texture(ripple_tex, uv / ripple_tile + vec2(t * 0.011, -t * 0.017)).rg - 0.5;
		// march down the bent ray until it meets the floor (a floor rising towards the shore is met
		// sooner than the depth under the surface spot says); floor_steps steps, then one in between
		float reach = min(dep, floor_reach);
		float prev_r = 0.0;
		float prev_g = dep;
		float hit = reach;
		float hit_d = -1.0;
		// SEA5: no more steps than the floor's map has squares on that way (they are a metre), and never more than before; the map's square is known already
		int steps_ = clamp(int(ceil(reach * length(per_m) / max(1.0, 1.5 * max(length(dFdx(uv)), length(dFdy(uv)))))) + 1, 2, floor_steps);
		for (int i = 1; i <= steps_; i++) {
			float r = reach * float(i) / float(steps_);          // the ray's depth at this step
			float g = max(-textureLod(depth_tex, suv + per_m * r * shore_rect.zw, 0.0).r, 0.0);
			if (g <= r) {
				float a = (prev_g - prev_r) / max((prev_g - prev_r) - (g - r), 0.001);
				hit = mix(prev_r, r, clamp(a, 0.0, 1.0));
				hit_d = hit;
				break;
			}
			prev_r = r;
			prev_g = g;
		}
		if (hit_d < 0.0) {
			hit = reach;                                // not met within reach: stop there (deep water)
		}
#ifndef OLD_DEPTH
		fq = uv + per_m * hit + rs * ripple_shift * min(hit, y4_wobble);
		slant = (1.0 + y4_low * (1.0 - ci) * (1.0 - ci)) / ct;
#else
		fq = uv + per_m * hit + rs * ripple_shift * min(hit, 4.0);
#endif
		vec3 fsp = isle_spot(fq);
		fuv = (fsp.xy - shore_rect.xy) * shore_rect.zw;
		fdep = fsp.z < 0.5 ? depth_far : (hit_d >= 0.0 ? max(-textureLod(depth_tex, fuv, 0.0).r, 0.0) : max(prev_g, dep));
		if (fsp.z < 0.5) {
			fuv = suv;                                  // off the map: no rock or drop to find there
		}
		path = depth_path * 0.5 * (1.0 + 1.0 / max(ct, 0.3));     // straight down and back up at the slant
		float e = 2.5 * shore_rect.z;                 // 2.5 m in the map
		float e2 = 2.5 * shore_rect.w;
		float dx1 = -textureLod(depth_tex, fuv + vec2(e, 0.0), 0.0).r;
		float dx0 = -textureLod(depth_tex, fuv - vec2(e, 0.0), 0.0).r;
		float dz1 = -textureLod(depth_tex, fuv + vec2(0.0, e2), 0.0).r;
		float dz0 = -textureLod(depth_tex, fuv - vec2(0.0, e2), 0.0).r;
		relief = (dx1 + dx0 + dz1 + dz0) * 0.25 - fdep;     // + where the floor stands up from what is round it
		steep = length(vec2(dx1 - dx0, dz1 - dz0)) / 5.0;
	}
	// what lies on the floor: pale sand and pebbles, dark sea-grass meadows, rock on lumps and drops
	float wn1 = NOISE(fq / (weed_size * 6.0) + vec2(0.53, 0.29)).r * 0.65 + NOISE(fq / (weed_size * 1.7) + vec2(0.17, 0.71)).g * 0.35;
	float rn = NOISE(fq * 0.31 + vec2(0.41, 0.07)).b;
#ifndef OLD_FLOOR
	fdep = max(fdep + clamp(steep - 0.25, 0.0, 1.0) * (rn - 0.47) * beds_rag, min(fdep, 0.3));      // V12b: (the smooth curve off the beach was the edge of a shelf, 2 m deep with 5 m beside it)
#endif
	vec3 fl;
	// W2: the floor painted from ground pictures (gravel sand, pebbles at the edge, rock, sea grass)
	float fb = min(fdep * blur_rate, blur_max);      // close-up: blur with depth
	vec3 sg = texture(floor_sand_tex, fq / sand_tile, fb).rgb;
	vec2 pq = fq / bed_tile;
	float gap = 1.0;
	// V1: no blur with depth here, for the pebbles' picture had no smaller copies until V1 and was always read at full size. Now it has them, against
	// the sparkle, but read finer than fits (pebble_crisp): at 1.0 single stones ran together into streaks from about 40 m on.
	vec2 pgx = dFdx(pq) * pebble_crisp;
	vec2 pgy = dFdy(pq) * pebble_crisp;
	// parallax under water: step down the bent line of sight through the layer of pebbles until it meets one
	float pk = 1.0 - smoothstep(peb_fade.x, peb_fade.y, max(length(dFdx(fq)), length(dFdy(fq))));
	if (pk > 0.0) {
		vec2 dstep = ray_m * peb_depth * pk / bed_tile / 12.0;
		vec2 pp = pq;
		float ray = 0.0;
		float hd = 1.0 - textureGrad(peb_hgt, pp, pgx, pgy).r;
		for (int i = 0; i < 12; i++) {
			if (ray >= hd) {
				break;
			}
			pp += dstep;
			ray += 1.0 / 12.0;
			hd = 1.0 - textureGrad(peb_hgt, pp, pgx, pgy).r;
		}
		pq = pp;
		gap = mix(1.0, mix(peb_gap_dark, 1.0, smoothstep(0.15, 0.6, 1.0 - hd)), pk);
	}
	float s1w = sea1_on * (1.0 - smoothstep(sea1_area.x, sea1_area.y, distance(fq, sea1_at)));   // SEA1: how much of Cala's look here
	float flat_k = sfar * soft_flat * mix(1.0, sea1_flat, s1w);
	if (sea3_on > 0.5) {
		flat_k = max(flat_k, 0.8 * smoothstep(0.03, 0.08, max(length(dFdx(uv)), length(dFdy(uv)))));      // no glitter of single pebbles from further off
	}
#ifdef OLD_SEA
	vec3 sandy = floor_sand;
#else
	vec3 sandy = mend_sand;
#endif
	vec3 sand = sandy * mix(pow(sg / max(MEAN_DRY, vec3(0.05)), vec3(floor_contrast)), vec3(1.0), flat_k);
	vec3 peb = sandy * mix(pow(textureGrad(bed_tex, pq, pgx, pgy).rgb * gap / max(bed_mean, vec3(0.05)), vec3(floor_contrast)), vec3(0.92), flat_k);
	float pn = NOISE(fq / soft_patch_size + vec2(0.61, 0.23)).g * 0.7 + NOISE(fq / (soft_patch_size * 0.37) + vec2(0.13, 0.87)).r * 0.3;
	float patchy = 1.0 + soft_patch * (pn - 0.5) * 2.0;
	sand *= patchy;
	peb *= patchy;
	sand = mix(peb, sand, smoothstep(pebble_depth * 0.4, pebble_depth, fdep));
	float rl = mix(dot(texture(floor_rock_tex, fq / rock_tile, fb).rgb, vec3(0.35, 0.45, 0.2)), 0.4, flat_k);
	vec3 rockc = floor_rock * (0.45 + 1.3 * rl);
	float wl = mix(dot(texture(floor_weed_tex, fq / weed_tile, fb).rgb, vec3(0.3, 0.5, 0.2)), 0.4, flat_k);
	vec3 weedc = floor_weed * (0.5 + 1.4 * wl);
#ifndef OLD_SEA
	wn1 += (rn - 0.47 + (wl - 0.4) * 0.5) * mend_weed_fray;      // V12: frayed edges, single tufts beside the patch and bare spots in it
#endif
#ifdef OLD_SEA
	const vec2 weed_edge = vec2(0.50, 0.56);
#else
	vec2 weed_edge = mend_weed_edge;
#endif
	float weed = smoothstep(weed_edge.x, weed_edge.y, wn1 + (wl - 0.4) * 0.12) * smoothstep(weed_depth.x, weed_depth.x + 1.0, fdep) * (1.0 - smoothstep(weed_depth.y - 4.0, weed_depth.y, fdep)) * weed_amount;
	float rock = max(smoothstep(rock_relief * 0.5, rock_relief * 1.6, relief + (rl - 0.4) * 0.6), smoothstep(rock_steep, rock_steep * 1.8, steep + (rl - 0.4) * 0.3));
#ifndef OLD_SEA
	// V12: every smooth lump and every slope was one even dark patch. Now rock only breaks through the sand there, in ragged pieces with sand between them, more of it
	// the higher the lump or the steeper the slope, lighter on top and dark at its foot.
	vec2 rq = fq / (mend_ragged * 5.0);
	vec2 rgx = dFdx(rq) * exp2(slant);
	vec2 rgy = dFdy(rq) * exp2(slant);
	float through = max(smoothstep(mend_lump.x, mend_lump.y, relief), smoothstep(mend_steep.x, mend_steep.y, steep));
	rock = 0.0;
	if (through > 0.0) {                                  // (nothing to work out over flat floor, which is most of the sea)
		float broken = textureGrad(noise_tex, rq + vec2(0.27, 0.63), rgx, rgy).b * 0.55 + textureGrad(noise_tex, rq * 2.7 + vec2(0.81, 0.12), rgx * 2.7, rgy * 2.7).r * 0.30 + rl * 0.35;
		broken = 0.5 + (broken - 0.54) * 2.2;
		float up = broken - mix(1.2, 0.42, through);      // (never over 0 on flat floor)
		rock = smoothstep(-0.02, 0.04, up);
		rockc = mend_rock * (0.45 + 1.3 * rl) * mix(0.6, 1.3, smoothstep(0.02, 0.30, up));
		sand *= 1.0 - 0.25 * smoothstep(-0.16, 0.0, up);
	}
#endif
	rock = clamp(rock * smoothstep(0.3, 1.2, fdep), 0.0, 1.0);
	fl = mix(sand, weedc, weed);
	fl = mix(fl, rockc, rock);
	float sunny = 1.0;                                    // V12b: how much of the sun reaches this bit of floor past the stones round it
	float dark = 0.0;                                     // and how dark it is: 0 = pale sand, 1 = black
	float on_stone = 0.0;                                 // how high up a stone it lies (metres)
#ifndef OLD_DEPTH
	float way = fdep * slant;
	float blur = max(way - y4_soft.x, 0.0);
	blur = y4_soft.y * blur * sqrt(blur);                 // metres over which the floor is blurred
	float clear = exp(-y4_veil.y * max(way - y4_veil.x, 0.0));     // how much of its light and dark is left
	vec3 melt = sand;                                     // what stones and weed melt into, far down
	float y4_steps = blur > 0.2 ? 7.0 : 14.0;             // (where all is soft, half the steps show the same)
#endif
	vec2 flat_q = fq;                                     // the plain floor here, without the stones on it
	if (sea2_on > 0.5) {
		vec2 cuv = (fq - sea2_rect.xy) / sea2_rect.zw;
		if (cuv.x > 0.0 && cuv.y > 0.0 && cuv.x < 1.0 && cuv.y < 1.0) {
			vec2 cgx = dFdx(cuv);
			vec2 cgy = dFdy(cuv);
#ifndef OLD_DEPTH
			cgx = at_least(cgx, blur / sea2_rect.z);
			cgy = at_least(cgy, blur / sea2_rect.z);
#elif !defined(OLD_FLOOR)
			cgx *= 1.0 + beds_soft * fdep;                      // softer the deeper it lies
			cgy *= 1.0 + beds_soft * fdep;
#endif
			vec2 up_uv = -ray_m / sea2_rect.zw;
			float top = min(sea2_hmax, fdep);
			float s_hit = 0.0;
			vec2 qh = cuv;
			for (int k = 0; k < 14; k++) {
#ifndef OLD_DEPTH
				float s_k = top * (1.0 - float(k) / y4_steps);
				if (s_k <= 0.0) {
					break;
				}
#else
				float s_k = top * (1.0 - float(k) / 14.0);
#endif
				vec2 q = cuv + up_uv * s_k;
				if (textureGrad(sea2_hgt, q, cgx, cgy).r * sea2_hmax >= s_k) {
					s_hit = s_k;
					qh = q;
					break;
				}
			}
			vec2 wq = sea2_rect.xy + qh * sea2_rect.zw;
			for (int ci = 0; ci < sea2_ncut; ci++) {          // a rock cleared for something built: only a low mound left
				if (distance(wq, sea2_cut[ci].xy) < sea2_cut[ci].z) {
					s_hit = min(s_hit, max(fdep - sea2_keep, 0.0));
				}
			}
			vec4 cc = textureGrad(sea2_col, qh, cgx, cgy);
			vec3 sunv = normalize(sun_dir);
#ifdef OLD_FLOOR
			vec2 e = vec2(1.0 / float(textureSize(sea2_hgt, 0).x), 0.0);
			float hx = (textureGrad(sea2_hgt, qh + e.xy, cgx, cgy).r - textureGrad(sea2_hgt, qh - e.xy, cgx, cgy).r) * sea2_hmax / (2.0 * e.x * sea2_rect.z);
			float hz = (textureGrad(sea2_hgt, qh + e.yx, cgx, cgy).r - textureGrad(sea2_hgt, qh - e.yx, cgx, cgy).r) * sea2_hmax / (2.0 * e.x * sea2_rect.w);
			vec3 nrm = normalize(vec3(-hx, 1.0, -hz));
			float flat_l = 1.0 - sea2_sun + sea2_sun * max(sunv.y, 0.0);
			float lit = (1.0 - sea2_sun + sea2_sun * max(dot(nrm, sunv), 0.0)) / max(flat_l, 0.2);
			fl = mix(fl, cc.rgb * lit * sea2_bright, cc.a);
#else
			// one lookup for the slope and the shadow (it was four for the slope alone): the sun runs along one arc, so two hours say when a spot is in the sun
			vec4 li = textureGrad(beds_light, qh, cgx, cgy);
			vec2 lean = (li.ba - 0.5) * 5.0;
			float hour = acos(clamp(sunv.x, -1.0, 1.0)) / PI;
			sunny = mix(1.0, smoothstep(-beds_edge, beds_edge, hour - li.r * 1.2 + 0.1) * (1.0 - smoothstep(-beds_edge, beds_edge, hour - li.g * 1.2 + 0.1)), beds_shadow * cc.a);
			float level = 1.0 - beds_sun + beds_sun * max(sunv.y, 0.0);
			float lit = (1.0 - beds_sun + beds_sun * max(dot(normalize(vec3(-lean.x, 1.0, -lean.y)), sunv), 0.0) * sunny) / max(level, 0.2);
			dark = (1.0 - pow(clamp(dot(cc.rgb, vec3(0.21, 0.72, 0.07)) * lit / beds_pale.x, 0.0, 1.0), beds_pale.y)) * cc.a;
			fl = mix(fl, cc.rgb * lit * beds_bright, cc.a);
#ifndef OLD_DEPTH
			melt = mix(melt, y4_cala * beds_bright, cc.a);
#endif
#endif
			on_stone = s_hit * cc.a;
			fdep = max(fdep - on_stone, 0.05);
			fq = wq;
		}
#ifndef OLD_ISLES
		else if (fdep > isle_low && fdep < isle_gone.y) {
			// V13: the other shores. The plan says how high the sand lies over the stony floor here; where it is low enough the line of sight steps down
			// through the stones as it does at Cala, in 8 steps (2 + 8 lookups at most, 17 at Cala)
			vec3 ps = isle_spot(fq);
			vec2 plan = ps.z > 0.5 ? texture(isle_plan, (ps.xy - shore_rect.xy) * shore_rect.zw).rg * vec2(1.275, 1.0) : vec2(1.0, 0.0);
#ifndef OLD_DEPTH
			if (plan.x < 0.97) {                                // Y4: sand lies over parts of a bed (never less of it than the plan says)
				plan.x += y4_isle_open * (smoothstep(0.42, 0.72, pn) + 0.6 * smoothstep(0.5, 0.68, rn));
				plan.x = min(plan.x, 0.99);
			}
#endif
			float bare = smoothstep(1.02, 1.2, plan.x);         // a lane or a landing beach: sand, and no weed on it
			fl = mix(fl, sand, bare * (1.0 - rock));
			if (plan.x < 0.97 && steep < isle_steep.y) {      // (on a steep drop nothing of the stones is seen: no steps there)
				float tall = isle_hmax * clamp((fdep - isle_low) / isle_full, 0.0, 1.0);        // (flat stones in shallow water)
				float buried = plan.x * isle_buried * tall / isle_hmax;
				vec2 iq = fq / isle_tile;
#ifndef OLD_DEPTH
				vec2 igx = at_least(dFdx(uv), blur) / isle_tile;
				vec2 igy = at_least(dFdy(uv), blur) / isle_tile;
#else
				vec2 igx = dFdx(uv) * (1.0 + beds_soft * fdep) / isle_tile;
				vec2 igy = dFdy(uv) * (1.0 + beds_soft * fdep) / isle_tile;
#endif
				vec2 up_uv = -ray_m / isle_tile;
				float s_hit = 0.0;
				vec2 qh = iq;
				vec4 cc = vec4(0.0);
				for (int k = 0; k < 8; k++) {                     // (the last one is the floor itself)
					float s_k = max(tall - buried, 0.0) * (1.0 - float(k) / 7.0);
					vec2 q = iq + up_uv * s_k;
					cc = textureGrad(isle_col, q, igx, igy);
					if (k == 7 || cc.a * tall - buried >= s_k) {
						s_hit = s_k;
						qh = q;
						break;
					}
				}
				float out_of = cc.a * tall - buried;                // metres this bit stands out of the sand
#ifndef OLD_DEPTH
				float fray = 0.03 + blur * y4_isle_edge;            // Y4: where sand meets stone there is no cut edge, less and less of one far down
#else
				float fray = 0.0;
#endif
				float shown = smoothstep(-0.02 - fray, 0.05 + fray, out_of) * (1.0 - smoothstep(isle_gone.x, isle_gone.y, fdep)) * (1.0 - smoothstep(isle_steep.x, isle_steep.y, steep));      // (or a bed on a steep drop ends in one sharp line against the blue)
				float grass = smoothstep(-0.12, 0.12, plan.y * isle_weed * (0.6 + wl) - cc.a * isle_hmax) * shown;       // weed over the low stones
				vec3 sunv = normalize(sun_dir);
				vec4 li = textureGrad(isle_light, qh, igx, igy);
				vec2 lean = (li.ba - 0.5) * 5.0 * tall / isle_hmax;
				float hour = acos(clamp(sunv.x, -1.0, 1.0)) / PI;
				float cov = shown * (1.0 - 0.7 * grass);
				sunny = mix(1.0, smoothstep(-beds_edge, beds_edge, hour - li.r * 1.2 + 0.1) * (1.0 - smoothstep(-beds_edge, beds_edge, hour - li.g * 1.2 + 0.1)), beds_shadow * cov);
				float level = 1.0 - beds_sun + beds_sun * max(sunv.y, 0.0);
				float lit = (1.0 - beds_sun + beds_sun * max(dot(normalize(vec3(-lean.x, 1.0, -lean.y)), sunv), 0.0) * sunny) / max(level, 0.2);
				vec3 on_it = mix(cc.rgb * lit * isle_bright, weedc * 1.3, grass);
				dark = (1.0 - pow(clamp(dot(on_it, vec3(0.21, 0.72, 0.07)) / beds_pale.x, 0.0, 1.0), beds_pale.y)) * shown;
				fl *= 1.0 - isle_foot * smoothstep(-0.35, 0.0, out_of) * (1.0 - shown) * smoothstep(0.95, 0.8, plan.x);
				fl = mix(fl, on_it, shown);
				on_stone = s_hit * shown;
				fq += (qh - iq) * isle_tile;
				fdep = max(fdep - on_stone, 0.05);
			}
		}
#endif
	}
#ifndef OLD_DEPTH
	// Y4: light and dark on the floor grow alike with the water in between
	fl = mix(melt * y4_pale * mix(1.0, 0.8, smoothstep(0.0, 0.6, dark)), fl, clear);
	dark = 1.0 - pow(max(1.0 - dark, 0.0), 1.0 + min(blur * y4_shadow, y4_shadow * 0.5));      // (blurred, stones and the sand between them would come out too light)
	dark *= pow(clear, y4_deep_dark);
#endif
	// shadows of boats: where the sun's ray up from this bit of floor meets a hull at the surface
	float shade = 0.0;
	if (sun_dir.y > 0.05) {
		vec2 sp = fq + sun_bent() * fdep;
		float soft = 0.12 + fdep * shadow_soft;
		for (int i = 0; i < shadow_count; i++) {
			vec2 dv = sp - shadow_boats[i].xy;
			vec2 big_ = shadow_size[i] + soft;
			if (dot(dv, dv) > dot(big_, big_)) {
				continue;                             // SEA5: nowhere near its shadow
			}
			float lz = dot(dv, shadow_boats[i].zw);
			float lx = dv.x * shadow_boats[i].w - dv.y * shadow_boats[i].z;
			vec2 sz = shadow_size[i];
			float al = clamp(lz / sz.x, -1.0, 1.0);
			float hw = sz.y * sqrt(max(1.0 - al * al * al * al, 0.0));
			float inside = (1.0 - smoothstep(-soft, soft, abs(lx) - hw)) * (1.0 - smoothstep(-soft, soft, abs(lz) - sz.x));
			shade = max(shade, inside * (boat_one > 0.5 ? shadow_rig[i].w : 1.0));      // (SHADOW1: none in a hill's shade)
		}
	}
	float sun_up = smoothstep(0.05, 0.3, sun_dir.y);
#ifdef OLD_FLOOR
	// caustics: the ripples gather sunlight into a moving net of bright lines on the floor
	float c1 = texture(lace_tex, fq / caustic_tile + vec2(t * caustic_speed, t * caustic_speed * 0.6), fb * 0.7).r;
	float c2 = texture(lace_tex, fq / (caustic_tile * 0.77) + vec2(-t * caustic_speed * 0.7, t * caustic_speed * 0.45) + vec2(0.31, 0.57), fb * 0.7).r;
	float caus = smoothstep(close_caus.x, close_caus.y, min(c1, c2) * 0.6 + max(c1, c2) * 0.5) * smoothstep(caustic_depth.x * 0.3, caustic_depth.x, fdep) * (1.0 - smoothstep(caustic_depth.y, caustic_depth.y * 2.2, fdep));
	float cpx = length(dFdx(uv)) + length(dFdy(uv));
	float near_c = caus * (1.0 - smoothstep(caustic_fade.x, caustic_fade.y, cpx));
	if (s1w > 0.001) {
		// SEA1: the near net gives way to a net sea1_caus_step times bigger and softer, then to one bigger again
		float cdep = smoothstep(caustic_depth.x * 0.3, caustic_depth.x, fdep) * (1.0 - smoothstep(caustic_depth.y * sea1_caus_deep, caustic_depth.y * sea1_caus_deep * 2.2, fdep));
		float layer = 0.0;
		for (int li = 1; li <= 2; li++) {
			float k = pow(sea1_caus_step, float(li));
			float tl = caustic_tile * k;
			vec2 qq = fq + vec2(0.37, 0.71) * float(li) * tl;
			float d1 = texture(lace_tex, qq / tl + vec2(t * caustic_speed, t * caustic_speed * 0.6) / k).r;
			float d2 = texture(lace_tex, qq / (tl * 0.77) + vec2(-t * caustic_speed * 0.7, t * caustic_speed * 0.45) / k + vec2(0.31, 0.57)).r;
			float soft_e = 0.12 * float(li);
			float cl = smoothstep(0.18 - soft_e * 0.5, 0.7 + soft_e, min(d1, d2) * 0.6 + max(d1, d2) * 0.5);
			float in_k = smoothstep(sea1_caus_swap.x * pow(sea1_caus_step, float(li - 1)), sea1_caus_swap.y * pow(sea1_caus_step, float(li - 1)), cpx);
			float out_k = li == 2 ? 1.0 - smoothstep(sea1_caus_gone * 0.5, sea1_caus_gone, cpx) : 1.0 - smoothstep(sea1_caus_swap.x * k, sea1_caus_swap.y * k, cpx);
			layer = max(layer, cl * in_k * out_k * mix(1.0, sea1_caus_far, float(li) * 0.5));
		}
		caus = mix(near_c, max(near_c, layer * cdep), s1w);
	} else {
		caus = near_c;
	}
	fl *= 1.0 - shadow_amount * shade * sun_up;
	fl += fl * close_caus_amount * caus * sun_up * (1.0 - shade) * 2.0;
#else
#ifndef OLD_DEPTH
	// Y4: two nets of light and what gathers them. The small one lives in the shallows; one larger, turned, drawn out along the crests and slower, a little deeper;
	// neither lies evenly over the bay: ripples come in patches that wander with the wind, and only under them the light gathers. Gone deep down, far off and at a low look.
	float net = 0.0;
	float seen = smoothstep(y4_net.x, y4_net.y, fdep) * (1.0 - smoothstep(y4_net.z, y4_net.w, fdep)) * sun_up * sunny * (1.0 - shade)
		* (1.0 - smoothstep(y4_far.x, y4_far.y, max(length(dFdx(uv)), length(dFdy(uv))) * 0.75))
		* smoothstep(y4_flat.x, y4_flat.y, (INV_VIEW_MATRIX * vec4(VIEW, 0.0)).y);
	if (seen > 0.004) {
		seen *= mix(net_amount.y, net_amount.x, s1w) * mix(1.0, net_stone, max(dark, smoothstep(0.15, 0.6, on_stone)));
		vec2 gust_at = flat_q + vec2(0.8, 0.6) * y4_gusts.y * t;
		vec3 gn = NOISE(vec2(gust_at.x * 0.8 + gust_at.y * 0.6, (gust_at.y * 0.8 - gust_at.x * 0.6) * 1.7) / y4_gusts.x).rgb;
		seen *= mix(y4_gusts.z, y4_gusts.w, smoothstep(0.34, 0.66, gn.r * 0.7 + gn.g * 0.3));
		// KA10: both run the way the waves go, the large one a little faster; the light lies on what it falls on, stones too (fq), not on a plain floor under them
		vec2 go = (textureLod(net_ways, suv, 0.0).rg * 255.0 - 127.5) / 127.5;
		float small = 1.0 - smoothstep(y4_net.z - 1.0, y4_net.z + 2.0, fdep);
		float wide = (1.0 + net_soft * fdep);
		if (small > 0.0) {
			mat2 even = mat2(1.0) / net_tile;
			net = net_one(fq, go * net_pace.x, even, t, dot(fq, net_apart), t / net_seconds + (pn - 0.5) * net_wander, even * dFdx(uv) * wide, even * dFdy(uv) * wide) * small;
		}
		float turned = radians(y4_web.z);
		mat2 web = mat2(vec2(cos(turned) * y4_web.w, -sin(turned)), vec2(sin(turned) * y4_web.w, cos(turned))) / (net_tile * y4_web.y);
		net += net_one(fq, go * net_pace.y, web, t, 0.5 + dot(fq, net_apart), t / (net_seconds * 1.7) + 0.4 - (pn - 0.5) * net_wander, web * dFdx(uv) * wide, web * dFdy(uv) * wide) * y4_web.x * smoothstep(0.4, 1.6, fdep);
		net *= seen;
	}
#else
	// the net of light: two moments of it, one melting into the other; every place a little ahead of or behind its neighbours
	mat2 even = mat2(1.0) * ((1.0 + net_soft * fdep) / net_tile);
	float net = net_one(fq, (textureLod(net_ways, suv, 0.0).rg * 255.0 - 127.5) / 127.5, mat2(1.0) / net_tile, t, dot(fq, net_apart), t / net_seconds + (pn - 0.5) * net_wander, even * dFdx(uv), even * dFdy(uv));
	net *= mix(net_amount.y, net_amount.x, s1w) * smoothstep(net_from.x, net_from.y, fdep) * (1.0 - smoothstep(net_to.x, net_to.y, fdep)) * mix(1.0, net_stone, max(dark, smoothstep(0.15, 0.6, on_stone))) * sun_up * sunny * (1.0 - shade);
#endif
	fl *= 1.0 - shadow_amount * shade * sun_up;
	fl *= max(1.0 + net, 0.0);
#endif
	// seen through the water: each colour fades at its own rate on the way down and back
	fl *= mix(soft_edge_dark, 1.0, smoothstep(0.0, soft_edge_depth, fdep));     // wet stones in the thinnest water
	float s1b = sea1_on * (1.0 - smoothstep(sea1_area.x, sea1_area.y, distance(fq, sea1_at)));
	float tdep = fdep;
	if (sea3_on > 0.5) {
		tdep = mix(fdep, sdep, sea3_soften * smoothstep(0.4, 3.0, fdep));      // a steep drop fades in slowly
	}
	vec3 trans = exp(-mix(depth_absorb, sea1_absorb, max(s1b, sea3_on)) * tdep * path) * (1.0 - smoothstep(floor_gone * 0.5, floor_gone * 0.85, max(tdep, dep)));
	vec3 body = mix(shallow, mix(deep * deep_gain, deep_rich, deep_rich_mix), smoothstep(body_depth.x, body_depth.y, fdep));
	body = mix(body, mix(sea1_shallow, sea1_deep, smoothstep(sea1_body.x, sea1_body.y, fdep)), s1b);
	if (sea3_on > 0.5) {
		body = body3;
	}
	float cloud = boat_one * smoothstep(boat_cloud.y, boat_cloud.z, fdep);      // SHADOW1: how much the cloud beside the hull takes over here
#ifndef OLD_FLOOR
	body *= mix(vec3(1.0), beds_blue, s1b * (1.0 - smoothstep(beds_deep_gone.x, beds_deep_gone.y, fdep)));
	body *= (1.0 - beds_deep * dark * (1.0 - smoothstep(beds_deep_gone.x, beds_deep_gone.y, fdep))) * (1.0 - beds_boat * shade * sun_up * (1.0 - cloud));
	if (cloud > 0.0) {
		body *= 1.0 - boat_cloud.x * cloud * boat_under(uv, normalize(CAMERA_POSITION_WORLD - wpos)) * sun_up;
	}
#endif
	col = fl * trans + body * (1.0 - trans);
	col = mix(col, soft_wet_colour, (1.0 - smoothstep(0.0, soft_edge_depth, dep)) * soft_wet_mix);
	}
	} else {
	// colour by distance from land: turquoise shallows, the palette's shallow blue, then its
	// deep blue. The edges of the zones wander so they do not follow the coast like contour lines.
	vec3 w1 = NOISE(uv * 0.011 + vec2(0.37, 0.11)).rgb;
	vec3 w2 = NOISE(uv * 0.047 + vec2(0.71, 0.53)).rgb;
	float sdw = max(sd + ((w1.r - 0.5) * zone_wobble + (w2.g - 0.5) * zone_wobble * 0.4) * smoothstep(0.0, 8.0, sd), 0.0);
	col = mix(pale, shallow, smoothstep(zone_shallow * 0.15, zone_shallow, sdw));
	col = mix(col, deep * deep_gain, smoothstep(zone_shallow * 0.8, deep_at, sdw));
	// rock and weed on the sea floor, seen through the shallows
	float rk = NOISE(uv * 0.043 + vec2(0.19, 0.83)).g * 0.6 + NOISE(uv * 0.127).b * 0.4;
	float reef = smoothstep(0.55, 0.64, rk) * (1.0 - smoothstep(reef_reach * 0.45, reef_reach, sd)) * smoothstep(0.8, 3.5, sd);
	col = mix(col, col * vec3(0.50, 0.74, 0.62), reef * reef_amount);
	// the pebbled bed at the very edge
	col = mix(col, bed * 1.25 * mix(vec3(1.0), pale * 2.2, 0.35), bed_amount * (1.0 - smoothstep(0.0, bed_reach, sdw)));
	}

	// the waves: their true slope for the light, their height for colour
	float rc = sd > roll_calm_to + 6.0 ? 1.0 : roll_calm(rest);      // (SEA5: the waves carry the water 3 m at most, so out there it is 1 anyway)
#ifndef OLD_SHORE
	rc *= shore_left(swell_in);
#endif
	float px = max(length(dFdx(rest)), length(dFdy(rest)));
	vec2 gs = vec2(0.0);
	float den = 1.0;
	float gh = 0.0;
	float env = roll_set(rest);
	vec2 rb = bend(rest);
	for (int i = 0; i < roll_count; i++) {
		if (roll_b[i].w <= 2.5 * px || rc == 0.0) {
			continue;                                 // SEA5: too short for the dots of the screen from here: nothing of it is left below
		}
		float f = roll_a[i].z * dot(roll_a[i].xy, rb) - roll_b[i].y * roll_time + roll_b[i].z;
		float amp = roll_a[i].w * rc * smoothstep(2.5 * px, 7.0 * px, roll_b[i].w);
		float e = roll_b[i].w >= set_from ? env : 1.0;
		gs += roll_a[i].xy * (roll_a[i].z * amp * e * cos(f));
		den -= roll_a[i].z * roll_b[i].x * amp * sin(f);
		gh += amp * e * sin(f);
	}
	vec2 slope = gs / max(den, 0.35) * roll_bump;
	float hsum = clamp(gh / roll_total * 2.2, -1.0, 1.0);
#ifndef OLD_SHORE
	// V14: near land single waves take over from the swell. Their crests lie along the picture's lines of equal time.
	vec3 la1 = vec3(0.5);
	vec3 la2 = vec3(0.5);
	float lclk = 0.0;
	float runs = 6.0;                                 // metres a second they make here
	vec2 way_ = vec2(0.0, -1.0);                      // N2: which way they run here
	vec4 long_ = vec4(0.0);                           // N2: the foam of the long fronts
	float line_ = 0.0;                                // the crest of a wave coming in (over 0) and the dip before it
	hsum *= mix(live_still, 1.0, swell_in);
	if (live > 0.0) {
		la1 = NOISE(uv * 0.017 + vec2(0.13, 0.57)).rgb;
		la2 = NOISE(uv * 0.11 + vec2(t * 0.004, 0.31)).rgb;
#ifndef OLD_FRONTS
		lclk = shore_clock(te.x - fronts_later(sd), la1.r) + (la2.r - 0.5) * live_rag * 0.4;      // N2: slower as it nears the beach
#else
		lclk = shore_clock(te.x, la1.r) + (la2.r - 0.5) * live_rag;
#endif
		vec2 gt = vec2(textureLod(shore_waves, suv + vec2(1.5 * shore_waves_at.z, 0.0), 0.0).r, textureLod(shore_waves, suv + vec2(0.0, 1.5 * shore_waves_at.w), 0.0).r);
		gt = (gt - te.x) / 1.5;
#ifndef OLD_FRONTS
		runs = clamp(1.0 / max(length(gt) + fronts_slow.x / fronts_slow.y * exp(-sd / fronts_slow.y), 0.05), 0.6, 8.0);
		way_ = gt / max(length(gt), 0.02);
#else
		runs = clamp(1.0 / max(length(gt), 0.05), 0.6, 8.0);
#endif
		float m = floor(lclk + 0.5);
		float rise;
		float tall = live * stir * te.y * shore_size(m, la1.g) * mix(0.5, 1.15, shore_pick(la1, m)) * smoothstep(0.0, 2.0, sd);
		float hh_ = live_shape((lclk - m) * shore_beat.y, rise) * tall;
		line_ = hh_;
		hsum = clamp(hsum + hh_, -1.0, 1.0);
		slope -= gt * (rise * tall * live_tilt);
	}
#endif
#ifndef OLD_OPEN
	// Y5: the wind in its patches, and the waves it makes, by which all below is broken up
	vec2 windw = open_in(uv);
	float blow = open_blow(noise_tex, windw, roll_time, slant);
	vec2 warp = (NOISE(uv / sea3_warp_size / 4.0 + vec2(0.23, t * 0.0004)).rg - 0.5) * 2.0 * sea3_warp;      // (the ground they lie on is bent a little, so that no two copies look alike)
	float lead_ = smoothstep(0.36, 0.64, NOISE(uv / sea3_patch / 4.0 + vec2(t * 0.0008, 0.61)).b);              // which of the two sizes leads
	vec3 chop = open_chop(windw + warp, roll_time, lead_);
	float ruffled = mix(open_calm, 1.0, blow) * (0.35 + 0.65 * rc);
#ifndef OLD_SHORE
	ruffled *= mix(live_still, 1.0, swell_in);
#endif
	{
		vec2 to_us = normalize(CAMERA_POSITION_WORLD.xz - wpos.xz + vec2(0.001));
		// the big waves: only their upper part is lighter, with an edge that the small waves break up, and the dips are shallow: wide soft bands of light and dark were
		// what looked like cloth
		float hc = hsum + chop.z * ruffled * open_rag;
		float strong = mix(lace_even, 1.0, blow) * roll_shade * open_swell * mix(1.0, open_far, smoothstep(0.2, 0.7, px));
		float lean = clamp(dot(slope, to_us) * 2.2, -1.0, 1.0) * lace_face;
		float up = smoothstep(0.15, 1.05, hc);
		up = up * up * lace_crest * 1.5 + max(lean, 0.0) * 0.3;
		float down = smoothstep(0.05, -0.95, hc) * lace_dip + max(-lean, 0.0) * 0.3;
		col *= 1.0 + up * strong;
		col += sea3_shallow * 0.20 * smoothstep(0.55, 1.15, hc) * lace_crest * strong * rc;
		col *= vec3(1.0) - (vec3(1.0) - lace_dip_tint * 0.35) * down * strong;
		col *= 1.0 - open_dark * (1.0 - blow) * rc;
	}
#elif !defined(OLD_WAVES)
	// V13: lighter tops, darker and bluer dips, and the sides that lean away from the eye a little lighter than those that lean to it. All of it comes and goes in
	// broad patches, so that the swell never lies there as ploughed rows.
	{
		vec2 to_us = normalize(CAMERA_POSITION_WORLD.xz - wpos.xz + vec2(0.001));
		float broad_n = NOISE(rest * 0.019 + vec2(0.4, t * 0.002)).g;
		float strong = mix(lace_even, 1.0, smoothstep(0.32, 0.62, broad_n)) * roll_shade;
		float lean = clamp(dot(slope, to_us) * 2.2, -1.0, 1.0) * lace_face;
		float up = smoothstep(0.0, 0.95, hsum) * lace_crest + max(lean, 0.0) * 0.3;
		float down = smoothstep(0.05, -0.85, hsum) * lace_dip + max(-lean, 0.0) * 0.3;
		col *= 1.0 + up * strong;
		col += sea3_shallow * 0.16 * smoothstep(0.35, 1.0, hsum) * lace_crest * strong * rc;      // (light through the thin tops)
		col *= vec3(1.0) - (vec3(1.0) - lace_dip_tint * 0.35) * down * strong;
	}
#else
	col *= 1.0 + roll_shade * (0.10 * smoothstep(0.1, 0.9, hsum) - 0.12 * smoothstep(-0.1, -0.8, hsum));
	if (sea3_on > 0.5) {
		// light through the thin tops of the waves, in patches, not along whole rows
		col += sea3_shallow * 0.22 * smoothstep(0.45, 1.0, hsum) * smoothstep(0.35, 0.75, NOISE(rest * 0.019 + vec2(0.4, t * 0.002)).g) * rc;
	} else {
		col += peak_glow * roll_shade * pale * smoothstep(0.35, 0.95, hsum) * rc;
	}
#endif

#ifndef OLD_SHORE
	// V14: over the pale floor the light of the swell hardly shows; a line of water standing up does: lighter on top, green-dark in the face that comes at the land
	col *= 1.0 + live_show.x * max(line_, 0.0);
	col *= mix(vec3(1.0), live_dip, min(live_show.y * max(-line_, 0.0), 1.0));
#endif
	// fine ripples, two layers drifting across each other; calmer where the sea is calm
	// The second layer is the same picture turned by an odd angle and at a size that never lines
	// up with the first, so the two do not weave into a tartan; and the strength comes and goes
	// in broad patches, as wind does on real water.
	bool weave = sea3_on > 0.5 && sea3_weave > 0.5;
	vec2 wuv = uv;
	float lead = 0.5;                                 // which of the two sizes leads here
#ifndef OLD_OPEN
	weave = true;
	wuv += warp;
	float gust = mix(0.35, 1.0, blow);
	// the smallest ripples only where a dot of the screen can show them; from further off the wind's own waves (above) are all there is
	vec2 r1 = px < 0.3 ? texture(ripple_short_tex, wuv / sea3_ripples.x + vec2(t * 0.008, -t * 0.021)).rg - 0.5 : vec2(0.0);
	vec2 r2 = vec2(0.0);
	vec2 rip = vec2(0.0);
	{
		vec2 gu = vec2(uv.x * glitter_turn.x - uv.y * glitter_turn.y, uv.x * glitter_turn.y + uv.y * glitter_turn.x);
		vec2 g2 = px < 0.12 ? texture(ripple_tex, gu * glitter_ratio / ripple_tile + vec2(t * 0.041, -t * 0.029)).rg - 0.5 : vec2(0.0);
		vec2 fine = vec2(g2.x * glitter_turn.x + g2.y * glitter_turn.y, -g2.x * glitter_turn.y + g2.y * glitter_turn.x) * (1.0 - smoothstep(0.03, 0.12, px));
		rip = ((r1 * chop_amount + fine * glitter_amount) * ripple_amount * gust - chop.xy * open_slope * 0.25 * ruffled) * (0.45 + 0.55 * rc);
	}
#else
	if (weave) {
		wuv += (NOISE(uv / sea3_warp_size / 4.0 + vec2(0.23, t * 0.0004)).rg - 0.5) * 2.0 * sea3_warp;
		lead = smoothstep(0.36, 0.64, NOISE(uv / sea3_patch / 4.0 + vec2(t * 0.0008, 0.61)).b);
	}
	vec2 r1 = weave ? texture(ripple_short_tex, wuv / sea3_ripples.x + vec2(t * 0.008, -t * 0.021)).rg - 0.5
		: texture(ripple_tex, uv / ripple_tile + vec2(t * 0.011, -t * 0.017)).rg - 0.5;
	vec2 u2 = vec2(uv.x * 0.9511 - uv.y * 0.3090, uv.x * 0.3090 + uv.y * 0.9511);      // turned 18 degrees
	vec2 q2 = polish_on < 0.5 || (hsum > 0.79 && sea3_on < 0.5) ? texture(ripple_tex, u2 / (ripple_tile * 0.293) + vec2(-t * 0.019, -t * 0.034)).rg - 0.5 : vec2(0.0);
	vec2 r2 = vec2(q2.x * 0.9511 + q2.y * 0.3090, -q2.x * 0.3090 + q2.y * 0.9511);
	float gust = mix(0.35, 1.0, smoothstep(0.3, 0.7, NOISE(uv * 0.0067 + vec2(t * 0.0021, t * 0.0013)).b));
	vec2 rip = (r1 + r2 * 0.6) * ripple_amount * gust * (0.45 + 0.55 * rc);
	if (polish_on > 0.5) {
		// W3: three clean layers in place of the two above
		vec2 su = uv / swell_tile + vec2(t * 0.0009, -t * 0.0006);
		float s0 = NOISE(su).g;
		float sx = NOISE(su + vec2(4.0 / swell_tile, 0.0)).g;
		float sz = NOISE(su + vec2(0.0, 4.0 / swell_tile)).g;
		vec2 broad = vec2(sx - s0, sz - s0) * swell_tile * 0.25 * swell_amount * 0.1;
		vec2 gu = vec2(uv.x * glitter_turn.x - uv.y * glitter_turn.y, uv.x * glitter_turn.y + uv.y * glitter_turn.x);
		vec2 g2 = px < 0.12 ? texture(ripple_tex, gu * glitter_ratio / ripple_tile + vec2(t * 0.041, -t * 0.029)).rg - 0.5 : vec2(0.0);
		vec2 fine = vec2(g2.x * glitter_turn.x + g2.y * glitter_turn.y, -g2.x * glitter_turn.y + g2.y * glitter_turn.x);
		fine *= 1.0 - smoothstep(0.03, 0.12, px);   // too small to see far off: leave it to the sparkle's broad path
		rip = (broad + (r1 * chop_amount + fine * glitter_amount) * ripple_amount * gust) * (0.45 + 0.55 * rc);
	}
#endif
#ifndef OLD_SHORE
	rip *= mix(live_still, 1.0, swell_in);
#endif
	// a thread of light along the tops, broken by the ripples
	col += (sea3_on > 0.5 ? 0.0 : 1.0) * vec3(crest_glint) * smoothstep(0.80, 0.99, hsum) * smoothstep(0.05, 0.22, r1.y + r2.x * 0.5) * rc;

	float foam = 0.0;
	if (sea3_on > 0.5) {
	// ---- sea round one: foam that ages ----
	float farf = smoothstep(0.14, 0.8, px);
	vec2 fst = rest / sea3_tile + vec2(t * 0.0021, -t * 0.0013);
#ifndef OLD_OPEN
	vec2 eye = normalize(CAMERA_POSITION_WORLD - wpos).xz;
	// Y5: the wind's waves, seen: the side to the eye shows the deep, the other the sky, the tops are thin and light
	{
		// (the wind's waves only as far as he looks along the wind: seen from the side, the joints between their crests lay on the water like threads)
		float with_it = dot(eye, open_wind);
		vec2 from = open_wind * (with_it + 0.35 * with_it / (abs(with_it) + 0.12)) * 0.8 + eye * 0.2;
		float face = (dot(r1, eye) * 0.7 * gust * (0.25 + 0.75 * rc) + dot(chop.xy, from) * open_face * ruffled) * sea3_chop;
		float tops = smoothstep(0.25, 1.0, chop.z) * open_top * ruffled;
		col *= clamp(1.0 + face * 1.6 + tops, 0.5, 1.9);
		col += sea3_shallow * 0.10 * (max(face - 0.12, 0.0) * 4.0 + tops);
	}
#else
	// wind patches: darker where ripples stand, paler and smoother between
	col *= 1.0 + sea3_gust * (0.62 - gust) * rc;
	// the small waves, seen: a face tilted to the eye shows the deep, one tilted away shows the sky
	vec2 eye = normalize(CAMERA_POSITION_WORLD - wpos).xz;
	vec2 u3 = vec2(uv.x * 0.8290 + uv.y * 0.5592, -uv.x * 0.5592 + uv.y * 0.8290);      // turned 34 degrees
	vec2 q3 = weave ? vec2(0.0) : texture(ripple_tex, u3 / (ripple_tile * 2.7) + vec2(t * 0.009, -t * 0.012)).rg - 0.5;
	vec2 r3 = vec2(q3.x * 0.8290 - q3.y * 0.5592, q3.x * 0.5592 + q3.y * 0.8290);
	if (weave) {
		vec2 u4 = vec2(wuv.x * 0.9703 + wuv.y * 0.2419, -wuv.x * 0.2419 + wuv.y * 0.9703);   // turned 14 degrees
		q3 = texture(ripple_short_tex, u4 / sea3_ripples.y + vec2(-t * 0.004, -t * 0.013)).rg - 0.5;
		r3 = vec2(q3.x * 0.9703 - q3.y * 0.2419, q3.x * 0.2419 + q3.y * 0.9703) * mix(1.8, 0.35, lead);
		r1 *= mix(0.35, 1.8, lead);
	}
	rip += r3 * ripple_amount * 0.8 * gust * (0.3 + 0.7 * rc);
	float face = dot(r1 * 0.9 + r3 * 1.1, eye) * (0.25 + 0.75 * rc) * (0.45 + 0.55 * gust) * sea3_chop;
	col *= clamp(1.0 + face * 1.6, 0.55, 1.6);
	col += sea3_shallow * 0.10 * max(face - 0.12, 0.0) * 4.0;
#endif
	vec2 fm = vec2(0.0);
	float air = 0.0;
	// whitecaps: each of the two long waves leaves foam where its crest broke; it stays put and wears away
	if (rc > 0.25) {
		for (int i = 0; i < min(roll_count, 2); i++) {
			float ph = 1.5708 + 0.25 - (roll_a[i].z * dot(roll_a[i].xy, rb) - roll_b[i].y * roll_time + roll_b[i].z);
			float crest = floor(ph / 6.2832);
			float age = (ph - crest * 6.2832) / roll_b[i].y;
			float life = age / sea3_cap_life;
#ifndef OLD_SHORE
			float ready = stir * smoothstep(0.75, 1.2, env) * smoothstep(0.25, 0.8, rc) * (i == 0 ? 1.0 : 0.8) * pow(max(1.0 - life, 0.0), 1.3);
#else
			float ready = smoothstep(0.75, 1.2, env) * smoothstep(0.25, 0.8, rc) * (i == 0 ? 1.0 : 0.8) * pow(max(1.0 - life, 0.0), 1.3);
#endif
			if (ready > 0.04) {
				vec2 jump = vec2(fract(crest * 0.618 + float(i) * 0.37), fract(crest * 0.414));
				// V1: at full size, however far off: blurred, hardly a place would reach the number at which a cap breaks
#ifndef OLD_OPEN
				// Y5: drawn out along the crest, many where the wind blows and none where it does not
				vec2 cw = vec2(-roll_a[i].y * rest.x + roll_a[i].x * rest.y, dot(roll_a[i].xy, rest)) * open_cap_long * open_cap_size;
				vec3 pn = textureLod(noise_tex, cw * 0.019 + jump, CAP_COPY).rgb;
				float caps = mix(open_caps.x, open_caps.y, blow);
#else
				vec2 cw = rest;
				float caps = 0.16 * sea3_caps;
				vec3 pn = textureLod(noise_tex, rest * 0.019 + jump, 0.0).rgb;
#endif
				float where = pn.g * 0.62;
				if (where > 0.28 - caps) {
					where += textureLod(noise_tex, cw * 0.057 + jump.yx, CAP_COPY).r * 0.38;
				}
				float brk = smoothstep(0.66 - caps, 0.86 - caps, where);
				float amt = brk * 0.62 * ready * smoothstep(0.0, 0.04, life);
				if (amt > 0.01) {
					vec2 w3 = foam_wear(fst * 1.4 + jump, amt, farf) * vec2(0.85, 0.75);
					w3.x = w3.x * (0.45 + 0.55 * smoothstep(0.0, 0.5, w3.y)) + 0.16 * amt * smoothstep(0.1, 0.5, amt);
					fm = max(fm, w3);
					air = max(air, amt * amt);
				}
			}
		}
	}
	// the wash on the shore: a front comes in, spills up to the land and draws back as lace
	float shore_w = sea3_shore * mix(0.35, 1.0, expo);
#ifndef OLD_SHORE
	if (live * stir > 0.0) {
		vec3 a1;
#else
	if (sd < break_reach) {
		vec3 a1 = NOISE(uv * 0.017 + vec2(0.13, 0.57)).rgb;
		vec3 a2 = NOISE(uv * 0.11 + vec2(t * 0.004, 0.31)).rgb;
		float clk = t / sea3_beat + a1.r * 2.6;
		float n0 = floor(clk);
		float life = clk - n0;
		float big = 0.45 + 0.75 * fract(n0 * 0.618 + a1.g * 0.6);             // no two washes alike
#endif
#ifndef OLD_SHORE
		a1 = la1;
#ifndef OLD_FRONTS
		// N2: one long front with holes behind it, collars round the rocks and the web they leave
		float wd = texture(wash_tex, suv).r * 6.0;
		vec2 aside = vec2(0.0);
		if (wd < 5.5) {
			aside = vec2(textureLod(wash_tex, suv + vec2(shore_rect.z, 0.0), 0.0).r, textureLod(wash_tex, suv + vec2(0.0, shore_rect.w), 0.0).r) * 6.0 - wd;
			aside /= max(length(aside), 0.2);
		}
		float lean;
		long_ = fronts_foam(uv, way_, lclk, runs, mix(dep, sdep_now, 0.25), sd, wd, aside, te.y, la1, la2, farf, lean) * vec4(live * stir, 1.0, live * stir, 1.0);
		lean *= stir;
		slope -= way_ * (lean * fronts_light.x * live);
		col *= 1.0 - fronts_light.y * max(-lean, 0.0) * live;
		air = max(air, long_.z);
		float amt = (1.0 - smoothstep(0.05, 0.6, sd + (la2.r - 0.5) * 1.4)) * lace_rim * (0.25 + 0.75 * shore_pick(la1, 1.0)) * mix(0.5, 1.0, te.y) * (1.0 - 0.8 * shore_open(te.y));
#else
		vec2 lf = live_foam(lclk, runs, mix(dep, sdep_now, 0.5), sd, te.y, la1, la2);
		float amt = lf.x * live;
		amt = max(amt, (1.0 - smoothstep(0.05, 0.6, sd + (la2.r - 0.5) * 1.4)) * lace_rim * (0.25 + 0.75 * shore_pick(la1, 1.0)) * mix(0.5, 1.0, te.y));      // always a little at the land itself
#endif
#elif !defined(OLD_WAVES)
		// V13: a wash comes up (it is not there at once), a thin broken line of white at its front, behind it lace with holes that open as it draws back; and all of it
		// in patches of one to five metres with plain water between.
		float lump = smoothstep(lace_gap.x, lace_gap.y, a2.b * 0.62 + a1.b * 0.38 + 0.10 * (expo - 0.5));
		float sde = sd + (a2.r - 0.5) * 2.2;
		float reach = sea3_shore * mix(lace_cove, 1.0, expo) * lace_reach.x * big * (0.25 + 0.75 * sqrt(life)) * (0.5 + 0.5 * lump);
		float comes = smoothstep(0.0, lace_rise, life);
		float amt = (1.0 - smoothstep(reach * 0.15, reach, sde)) * comes * pow(1.0 - life, 0.8) * mix(0.85, 1.0, expo) * lace_most * (0.25 + 0.75 * lump);
		float line = 1.0 - smoothstep(0.0, lace_front.x * (1.0 + life), abs(sde - reach * 0.82));
		amt = max(amt, line * comes * (1.0 - smoothstep(0.25, 0.7, life)) * lump * lace_front.y * mix(lace_cove, 1.0, expo));
		// the next one on its way in: single short crests
		float fr = sde - shore_w * 1.7 * big * (1.0 - life);
		float inb = smoothstep(-0.35, 0.0, fr) * (1.0 - smoothstep(0.0, 1.1, fr)) * smoothstep(0.25, 0.75, life) * smoothstep(0.45, 0.62, a2.g + 0.12 * expo) * expo;
		amt = max(amt, inb * 0.62);
		amt = max(amt, (1.0 - smoothstep(0.05, 0.6, sde)) * lace_rim * (0.35 + 0.65 * lump));      // always a little at the land itself
#else
		float sde = sd + (a2.r - 0.5) * 1.5;
		float reach = shore_w * big * (0.45 + 0.55 * sqrt(life));
		float amt = (1.0 - smoothstep(reach * 0.25, reach, sde)) * pow(1.0 - life, 0.9) * mix(0.45, 1.0, expo);
		// the next front on its way in
		float fr = sde - shore_w * 1.7 * big * (1.0 - life);
		float inb = smoothstep(-0.45, 0.0, fr) * (1.0 - smoothstep(0.0, 1.6, fr)) * smoothstep(0.15, 0.6, life) * smoothstep(0.35, 0.6, a2.g + 0.25 * expo) * expo;
		amt = max(amt, inb * 0.8);
		amt = max(amt, (1.0 - smoothstep(0.05, 0.75, sde)) * 0.62);           // always a thin line at the land itself
		amt = min(amt, 0.94);
#endif
#ifndef OLD_SHORE
		amt *= stir;
#endif
		if (amt > 0.01) {
			fm = max(fm, foam_wear(uv / (sea3_tile * 0.62) + vec2(t * 0.003, a1.b * 0.3), amt, farf));
			air = max(air, lace_air(amt));
		}
	}
	// the wash round rocks, pier legs and walls: it bursts as each long wave arrives, spreads and wears away
#ifndef OLD_FRONTS
	if (spot.z > 0.5 && live < 0.95 && stir > 0.0) {                      // (near land the collars above)
#else
	if (spot.z > 0.5) {
#endif
		float wd = texture(wash_tex, suv).r * 6.0;
		if (wd < 5.5) {
			vec3 a1 = NOISE(uv * 0.031 + vec2(0.71, 0.17)).rgb;
			vec3 a2 = NOISE(uv * 0.23 + vec2(t * 0.006, t * 0.004)).rgb;
			float ph = 1.5708 - (roll_a[0].z * dot(roll_a[0].xy, rb) - roll_b[0].y * roll_time + roll_b[0].z) + a1.r * 3.0;
#ifndef OLD_SHORE
			ph = live > 0.3 ? (lclk + (a1.r - 0.5) * 0.12) * 6.2832 : ph;      // V14: near land with the waves that come in there
#endif
			float n0 = floor(ph / 6.2832);
			float life = ph / 6.2832 - n0;
			float big = 0.5 + 0.7 * fract(n0 * 0.618 + a1.g);
#ifndef OLD_WAVES
			// V13: it comes up with the wave (the wave's own phase runs across the rock, so the side it meets first is white first), then spreads and opens into lace
			float lump = smoothstep(lace_gap.x, lace_gap.y, a2.b * 0.6 + a1.b * 0.4);
			float wde = wd + (a2.r - 0.5) * 1.6;
			float comes = smoothstep(0.0, lace_rise, life);
			float reach = sea3_rock * lace_reach.y * big * (0.12 + 0.88 * sqrt(life)) * (0.5 + 0.5 * lump);
			float amt = (1.0 - smoothstep(reach * 0.1, reach, wde)) * comes * pow(1.0 - life, 1.1) * lace_most * (0.35 + 0.65 * lump);
			amt = max(amt, (1.0 - smoothstep(0.0, lace_front.x * 1.6, abs(wde - reach * 0.55))) * comes * (1.0 - smoothstep(0.12, 0.45, life)) * lump * lace_front.y);
			amt = max(amt, (1.0 - smoothstep(0.0, 0.45, wde)) * lace_rim * (0.4 + 0.6 * lump));
#else
			// more on the side the swell comes from
			float wde = wd + (a2.r - 0.5) * 1.3;
			float reach = sea3_rock * big * (0.35 + 0.65 * sqrt(life));
			float amt = (1.0 - smoothstep(reach * 0.1, reach, wde)) * pow(1.0 - life, 1.2) * 0.9;
			amt = max(amt, (1.0 - smoothstep(0.0, 0.55, wde)) * 0.6);
			amt = min(amt, 0.94);
#endif
			if (amt > 0.01) {
#ifndef OLD_SHORE
				amt *= mix(0.45, 1.0, swell_in) * stir;              // V14: little white round what stands in calm water
#ifndef OLD_FRONTS
				amt *= 1.0 - live;
#endif
#endif
				fm = max(fm, foam_wear(uv / (sea3_tile * 0.5) + vec2(-t * 0.003, a1.b * 0.4), amt, farf));
				air = max(air, lace_air(amt));
			}
		}
	}
	col = mix(col, sea3_air, air * 0.45);
#ifndef OLD_WAVES
	foam = fm.x * mix(lace_thin, 0.95, smoothstep(0.05, 0.6, fm.y));      // thin threads let the water through, only the thick middle of a patch is white
#else
	foam = fm.x * mix(0.62, 0.95, fm.y);
#endif
#ifdef OLD_SEA
	col = mix(col, sea3_foam * mix(0.80, 1.0, fm.y), foam);
#else
	col = mix(col, mend_foam * mix(0.90, 1.0, fm.y), foam);
#endif
#ifndef OLD_FRONTS
	col = mix(col, shore_foam_col(long_.y), long_.x);
	foam = max(foam, long_.x);
#endif
	} else {
	// and on the sharpest crests of the open sea
	float capf = (1.0 - smoothstep(cap_at - 0.16, cap_at + 0.10, den)) * whitecaps * smoothstep(0.0, 0.5, hsum) * rc;
	// v1.273: the foam is only worked out where some can be: near land, where waves break, on sharp crests
	float hh = 0.0;
	for (int i = 0; i < roll_count; i++) {
		hh += roll_a[i].w * roll_a[i].w;
	}
	float hb = 2.0 * sqrt(hh) * break_scale / break_ratio;    // the depth where breaking starts
	if (sd < max(foam_width * (1.0 + surf) * (1.0 + soft_width) * (foam_spread + 0.4), break_reach) || (dep >= 0.0 && dep < hb) || capf > 0.0) {
	// foam, drawn as a net: solid white at the land, opening into lace further out
	float l1 = texture(lace_tex, uv / lace_tile + vec2(t * 0.012, -t * 0.008)).r;
	float l2 = texture(lace_tex, uv / (lace_tile * 0.43) + vec2(-t * 0.016, -t * 0.011)).r;
	float lace = clamp(l1 * 0.75 + l2 * 0.45, 0.0, 1.0);
	vec3 n1 = NOISE(uv * 0.035 + vec2(t * 0.006, t * 0.004)).rgb;
	vec3 n3 = NOISE(uv * 0.37 + vec2(t * 0.011, -t * 0.008)).rgb;
	float beat = 0.5 + 0.5 * sin(t * 6.2832 / surf_period + n1.r * 9.0 + n3.g * 3.0);
	float fw = foam_width * (1.0 + surf * beat * beat);
	if (soft_on > 0.5) {
		fw *= mix(1.0 - soft_width, 1.0 + soft_width, expo * smoothstep(0.25, 0.75, n1.b));
	}
	float edge = sd + (n3.g - 0.5) * fw * 0.8;
	float amt = pow(1.0 - smoothstep(fw * 0.1, fw * foam_spread, edge), 1.6) * 0.86;
	// breaking lines travelling in to the shore (as v1.40), now as lace too
	float ph = fract(sd / break_length + t / break_period + n1.g * 0.55);
	float zone = smoothstep(0.15, 1.2, sd) * (1.0 - smoothstep(break_reach * 0.45, break_reach, sd));
	if (dep >= 0.0) {
		// W1: where the water is shallow enough for the waves to break: height > break_ratio x depth.
		// The waves' height is twice the root of their heights squared (crest to trough of the sea).
		zone = smoothstep(0.05, 0.3, dep) * smoothstep(0.15, 0.8, sd) * (1.0 - smoothstep(hb * 0.75, hb, dep));
	}
	float along = smoothstep(0.36, 0.62, NOISE(uv * 0.045 + vec2(t * 0.004, 0.0)).r);
	float brk = max(1.0 - smoothstep(0.03, 0.12, ph), (1.0 - smoothstep(0.0, 0.32, ph)) * 0.62) * zone * along * break_amount;
	if (soft_on > 0.5) {
		// calmer foam: less of it in coves, never solid white; from far off a smooth band in place of the net
		amt *= expo;
		brk *= expo * (1.0 - sfar);
		capf *= 1.0 - 0.8 * sfar;
		float a2 = max(amt, max(brk, capf));
		float near_f = smoothstep(1.0 - a2 - 0.14, 1.0 - a2 + 0.14, lace) * smoothstep(0.0, 0.1, a2);
		float band = 1.0 - smoothstep(0.0, soft_far_width * mix(0.45, 1.0, expo) * mix(0.7, 1.3, n1.b), sd + (n3.g - 0.5) * 0.6);
		float far_f = max(a2, band * expo) * soft_far_foam + zone * along * break_amount * expo * 0.18;
		foam = mix(near_f, far_f, sfar) * soft_foam_max;
		col = mix(col, soft_foam_colour, foam);
	} else {
		amt = max(amt, max(brk, capf));
		foam = smoothstep(1.0 - amt - 0.14, 1.0 - amt + 0.14, lace) * smoothstep(0.0, 0.1, amt) * 0.95;
		col = mix(col, foam_colour, foam);
	}
	}
	}

	if (ring_count > 0 && all(greaterThan(uv, ring_box.xy)) && all(lessThan(uv, ring_box.zw))) {                           // H2: where a thrown net meets the water, and where he pulls it out
		vec3 rg = net_rings(uv, texture(noise_tex, uv * 0.83 + vec2(t * 0.02, -t * 0.03)).g);
		slope += rg.xy;
		col *= 1.0 + 0.9 * clamp(rg.x + rg.y, -0.45, 0.45);
		col = mix(col, foam_colour, rg.z);
		foam = max(foam, rg.z);
	}
	vec3 wn = normalize(vec3(rip.x - slope.x, 1.0, rip.y - slope.y));
	float hz = 0.0;
	if (polish_on > 0.5) {                          // W3: far off, calmer to the eye and fading to the haze's colour
		float look_down = normalize(CAMERA_POSITION_WORLD - wpos).y;          // 1 = straight down, 0 = along the sea
		hz = smoothstep(haze_from, haze_to, length(wpos - CAMERA_POSITION_WORLD)) * haze_amount * (1.0 - smoothstep(haze_steep.x, haze_steep.y, look_down));
		wn = normalize(mix(wn, vec3(0.0, 1.0, 0.0), hz * haze_flatten));
		col = mix(col, haze_colour, hz);
	}
	NORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz);
	ALBEDO = col;
	boat_lift = (1.0 - boat_face) * (1.0 - foam) * boat_between(wpos.xz);      // SHADOW1 (on foam a shadow does lie)
#ifdef OLD_SEA
	ROUGHNESS = mix(rough, 0.7, foam);
	SPECULAR = gloss * (1.0 - 0.7 * foam);
	METALLIC = metal * (1.0 - foam);
	EMISSION = vec3(0.0);
	if (polish_on > 0.5) {
		// W3: sun glitter, then the haze far out
		vec3 wv = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
		float far_k = smoothstep(0.03, 1.5, px);
		float rs2 = max(dot(reflect(-wv, wn), normalize(sun_dir)), 0.0);
		float glints = smoothstep(0.55, 0.85, NOISE(uv * 0.9 + vec2(t * 0.05, -t * 0.037)).r);   // separate sparkles close by
		float s3k = sea3_on > 0.5 ? sea3_sparkle : 1.0;
		float gl = s3k * pow(rs2, mix(sparkle_power, sparkle_far_power, far_k)) * sparkle * mix(glints * 2.0, 0.12, far_k);
		if (sea3_on > 0.5) {
			// glitter: the small ripples, taken steeper than drawn, each flash the sun when they tilt just right
			vec3 gn = normalize(vec3(rip.x * 4.0 - slope.x, 1.0, rip.y * 4.0 - slope.y));
			float gr = max(dot(reflect(-wv, gn), normalize(sun_dir)), 0.0);
			if (gr > 0.965 && px < 1.0) {
				float tw = NOISE(uv * 0.47 + vec2(-t * 0.061, t * 0.043)).g;
				gl += sea3_sparkle * 1.6 * smoothstep(0.965, 0.998, gr) * smoothstep(0.50, 0.72, tw) * (1.0 - smoothstep(0.25, 1.0, px)) * (0.25 + 0.75 * rc);
			}
		}
		EMISSION += (sea3_on > 0.5 ? sea3_sun : vec3(1.0)) * sparkle_colour * gl * (1.0 - foam) * smoothstep(0.02, 0.2, sun_dir.y);
		EMISSION = mix(EMISSION, haze_colour * haze_glow, hz);
		SPECULAR *= 1.0 - 0.5 * hz;
	}
	}
}
#else
	vec3 to_eye = normalize(CAMERA_POSITION_WORLD - wpos);
	float along_it = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);             // 0 = looked at from straight above, 1 = along the water
	// (26 Dec: more blurred at a slant, not less, and never sharp: the big waves are drawn steeper than they are, so each one that leans away mirrored a piece
	// of low, pale sky, and that lay on the water as a grey patch)
	ROUGHNESS = mix(mix(mend_rough.x, mend_rough.y, smoothstep(0.25, 0.55, along_it)), 0.7, foam);
	SPECULAR = mend_gloss * (1.0 - 0.7 * foam) * (1.0 - 0.5 * hz);
	METALLIC = mend_metal * (1.0 - foam);
	// the clear sky on the water: as much as a flat sea would mirror from this side, with only the small ripples in it. The big waves do not count: with them, each
	// wave that leaned away lay there as a pale patch. Next to nothing from above, more and more along the water.
#ifndef OLD_DEPTH
	float lie = smoothstep(0.55, 0.12, to_eye.y) * (1.0 - foam);          // Y4: how low the look is
	float past = 1.0 - clamp(to_eye.y + dot(rip, to_eye.xz) * (1.0 + y4_sky.z * lie), 0.0, 1.0);
#else
	float past = 1.0 - clamp(to_eye.y + dot(rip, to_eye.xz), 0.0, 1.0);
#endif
	float share = past * past;
	share = 0.98 * share * share * past;
	share *= mend_sky / (1.0 + share / mend_sky_most);
#ifndef OLD_DEPTH
	// Y4: at a low look a touch more sky, and the floor gives way under it, so that the wet surface parts from what lies below
	share *= 1.0 + y4_sky.x * lie;
	ALBEDO *= 1.0 - y4_sky.y * lie * smoothstep(0.0, 0.25, share);
#endif
	EMISSION = haze_colour * haze_glow * hz + sky_clear * (share * (1.0 - foam) * (1.0 - 0.5 * hz));
	// V12: the glints. Until now cream flecks were added to the sea's own light, wherever the noise said so, in the shade of houses and cliffs too. Here only the places
	// are found; light() below lets one shine where the light of the sun (or the moon) falls on it and the sea leans just right.
	glint_two = vec4(0.0, 1.0, 0.0, 1.0);
	glint_lie = vec4(0.0);
	foam_lies = step(0.5, foam);
#ifndef OLD_OPEN
	// Y5: no round sparks but short streaks: they lie on the tops of the wind's small waves, many where the big waves lean just right between the eye and the sun, few
	// elsewhere, and none in the calm. No places to look for: nothing blinks, a streak wanders with its wave.
	open_lie = vec4(-slope, chop.z - abs(dot(chop.xy, vec2(-open_wind.y, open_wind.x))) * open_glint_short - abs(r1.x) * open_glint_broken, (1.0 - foam) * smoothstep(0.15, 0.8, blow) * (0.25 + 0.75 * rc));
#else
	{
		vec2 gx = dFdx(uv);
		vec2 gy = dFdy(uv);
		float turn = gx.x * gy.y - gx.y * gy.x;
		float long_side = max(length(gx), length(gy));
		glint_lie.xyz = vec3(rip * mend_glint_small - slope, (1.0 - foam) * (0.25 + 0.75 * rc) * (0.25 + 1.0 * gust));
		// by day the sun's place is known here already: where the sea leans too far from it for any glint, no place is looked for (that is most of what is seen)
		float most = 1.0;
		if (sea3_sun.r > 0.1) {
			vec3 hw = to_eye + sun_dir;
			vec2 off = (hw.xz / max(hw.y, 0.05) - glint_lie.xy) / mend_glint_slope;
			float o2 = dot(off, off) * 0.5;
			most = mend_glint_share * glint_lie.z / (1.0 + o2 + o2 * o2 * o2);
		}
		if (abs(turn) > 1e-9 && foam < 0.95 && most > 0.01) {
			mat2 dots = mat2(vec2(gy.y, -gx.y), vec2(-gy.x, gx.x)) * (1.0 / turn);
			float level = log2(max(mend_glint_cell, long_side * mend_glint_apart));
			float fine = exp2(floor(level));
			float r = max(mend_glint_size.x / max(min(length(gx), length(gy)), 1e-4), mend_glint_size.y);
			r = min(r, 0.14 * fine / long_side);
			// the two sizes take turns as the view moves off: for most of the way only one is there, so only one is worked out
			glint_lie.w = smoothstep(0.35, 0.65, fract(level));
			if (glint_lie.w < 1.0) {
				glint_two.xy = glint_place(uv, fine, dots, r, t);
			}
			if (glint_lie.w > 0.0) {
				glint_two.zw = glint_place(uv, fine * 2.0, dots, r, t);
			}
		}
	}
#endif
	}
}

// V12: the light on the sea. The even light is as before; the shine is worked out here, so that shade (ATTENUATION) takes it away: a soft one for every light,
// and the glints for the sun and the moon.
void light() {
	float nl = clamp(dot(NORMAL, LIGHT), 0.0, 1.0);
	vec3 fall = LIGHT_COLOR * (LIGHT_IS_DIRECTIONAL ? mix(ATTENUATION, 1.0, boat_lift) : ATTENUATION);      // SHADOW1
	DIFFUSE_LIGHT += fall * nl / PI;
#ifndef OLD_OPEN
	bool glint_here = LIGHT_IS_DIRECTIONAL && open_lie.w > 0.0;
#else
	bool glint_here = LIGHT_IS_DIRECTIONAL && glint_two.x + glint_two.z > 0.0;
#endif
	if (nl > 0.0 && (glint_here || !LIGHT_IS_DIRECTIONAL || mend_sheen.y > 0.0)) {      // (most of the sea by day: no shine to work out)
		vec3 hv = normalize(VIEW + LIGHT);
		float nh = clamp(dot(NORMAL, hv), 0.0, 1.0);
		float f = 0.02 + 0.98 * pow(1.0 - clamp(dot(VIEW, hv), 0.0, 1.0), 5.0);
		float a2 = mend_sheen.x * mend_sheen.x;
		a2 *= a2;
		float q = nh * nh * (a2 - 1.0) + 1.0;
		vec3 shine = vec3(f * a2 / (PI * q * q) * 0.25 / max(nl, 0.15)) * nl * (LIGHT_IS_DIRECTIONAL ? mend_sheen.y : 1.0) * (1.0 - 0.8 * foam_lies);
		if (glint_here) {
			vec3 hw = (INV_VIEW_MATRIX * vec4(hv, 0.0)).xyz;
#ifndef OLD_OPEN
			vec2 off = (hw.xz / max(hw.y, 0.05) - open_lie.xy) / open_glint_slope;
			float need = open_glint.x + open_glint.y * (1.0 - 1.0 / (1.0 + dot(off, off))) + 0.5 * (1.0 - open_lie.w);
			float lit = smoothstep(need, need + open_glint.z, open_lie.z);
			vec2 moon = mix(mend_moon, vec2(1.0), smoothstep(0.0, 0.1, sea3_sun.r));
			shine += vec3(lit * open_glint_light * (1.0 + 6.0 * pow(1.0 - clamp(dot(VIEW, hv), 0.0, 1.0), 3.0)) / PI * moon.x);
#else
			vec2 off = (hw.xz / max(hw.y, 0.05) - glint_lie.xy) / mend_glint_slope;
			vec2 moon = mix(mend_moon, vec2(1.0), smoothstep(0.0, 0.1, sea3_sun.r));      // (sea3_sun is none at night)
			float o2 = dot(off, off) * 0.5;
			float chance = moon.y * mend_glint_share * glint_lie.z / (1.0 + o2 + o2 * o2 * o2);
			float lit = glint_two.x * smoothstep(0.0, 0.03, chance * (1.0 - glint_lie.w) - glint_two.y) + glint_two.z * smoothstep(0.0, 0.03, chance * glint_lie.w - glint_two.w);
			shine += vec3(lit * mend_glints * (1.0 + 6.0 * pow(1.0 - clamp(dot(VIEW, hv), 0.0, 1.0), 3.0)) / PI * moon.x);
#endif
		}
		SPECULAR_LIGHT += fall * SPECULAR_AMOUNT * shine;
	}
}
#endif
