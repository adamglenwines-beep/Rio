// V14 (26 Dec 2026), a living shore, the sea's part (shaders/water.gdshader calls it; what sea and land share is in shore_waves.gdshaderinc). Not read with OLD_SHORE.
// Near land the open swell dies away (roll_calm) and these waves take over: single crests that turn to face the beach, because the picture's lines of equal
// time ARE the crests. All numbers: data/water.json -> live, each as live_<name>.
uniform vec3 live_from = vec3(16.0, 38.0, 58.0);     // metres from land: all of a wave inside the first, none beyond the second; the calm behind walls and headlands reaches to the third
uniform vec3 live_crest = vec3(1.0, 0.75, 1.5);      // how high the crest counts, how deep the dip before it, and how long the wave is there (seconds)
uniform vec2 live_show = vec2(0.6, 1.3);             // over pale floor: how much lighter the top of a wave coming in is, how much of its dip's colour shows
uniform vec3 live_dip = vec3(0.62, 0.82, 0.84);      // what the dip leaves of the light
uniform float live_tilt = 0.5;                       // how much its sides lean (metres of height in the light)
uniform vec2 live_part = vec2(0.36, 0.60);           // it breaks where the pattern is over the second number, not under the first: stretches with gaps
uniform vec2 live_break = vec2(1.5, 0.5);            // metres of water in which the biggest wave begins to break, and in which it is all white
uniform vec4 live_white = vec4(0.95, 0.85, 0.62, 4.6);   // the white front: metres wide, how thick; the lace it leaves behind: how thick, and how many seconds it lasts
uniform vec3 live_slap = vec3(2.2, 0.8, 0.9);        // where the water is deep up to the land: metres the white reaches when a wave slaps, how thick, seconds until it is spread
uniform float live_still = 0.45;                     // the ripples and the light of the swell in the calmest place (1 = as outside)
uniform float live_rag = 0.12;                       // how ragged a crest is (share of a beat)

// The nearest crest here. v: seconds since it passed (under 0: still to come). Gives its height (about -0.8 to 1), and in s how it rises a second.
float live_shape(float v, out float s) {
	float w = live_crest.z * 0.5;
	float a = v / w;
	float b = (v + w * 2.1) / (w * 1.25);
	float ea = live_crest.x * exp(-a * a);
	float eb = live_crest.y * exp(-b * b);
	s = -2.0 * a / w * ea + 2.0 * b / (w * 1.25) * eb;
	return ea - eb;
}

// The foam of the wave that passed here last (x = how much of the water it covers) and how it lies (y = 1 at the white front).
// clk: shore_clock with the raggedness; metres_s: how fast it runs here; dep: metres of water; sd: metres to land; comes: how much of the swell comes in.
vec2 live_foam(float clk, float metres_s, float dep, float sd, float comes, vec3 a1, vec3 a2) {
	float n = floor(clk);
	float s = (clk - n) * shore_beat.y;
	float big = shore_size(n, a1.g) * comes;
	float here = smoothstep(live_part.x, live_part.y, shore_pick(a1, n) * 0.8 + shore_pick(a2.gbr, n) * 0.2 + 0.10 * (big - 0.6));
	float broke = (1.0 - smoothstep(live_break.y, live_break.x, dep / max(big, 0.05))) * here;
	float front = (1.0 - smoothstep(live_white.x * 0.35, live_white.x, s * metres_s)) * smoothstep(0.0, 0.12, s * metres_s) * live_white.y;
	float age = s / live_white.w;
	float amt = broke * max(front, live_white.z * clamp(1.0 - age, 0.0, 1.0));
	// it slaps against the land where there was no room to break: white against the rock, that spreads and tears open
	float t = s / live_slap.z;
	float reach = live_slap.x * big * (0.35 + 0.65 * min(t, 1.0)) * (0.35 + 0.65 * here);
	float slap = (1.0 - smoothstep(reach * 0.2, reach, sd + (a2.r - 0.5) * 1.2)) * smoothstep(0.0, 0.3, t) * clamp(1.15 - s / 3.6, 0.0, 1.0) * live_slap.y * (0.3 + 0.7 * here);
	amt = max(amt, slap);
	return vec2(amt, max(front * broke, slap * clamp(1.2 - t, 0.0, 1.0)));
}

#ifndef OLD_FRONTS
// ---- N2 (28 Dec 2026): long foam fronts (data/water.json -> fronts, each as fronts_<name>; Test tools "Sea: long foam fronts"; --oldfronts sets OLD_FRONTS) ----
uniform vec2 fronts_slow = vec2(1.1, 2.5);           // the wave slows down near the beach: seconds it loses, within how many metres of the land
uniform vec3 fronts_break = vec3(4.4, 2.6, 3.2);     // times its own height of water in which a wave begins to break, in which it is all white; how much sooner and later that is along the crest
uniform float fronts_rocks = 2.4;                    // how much sooner it breaks beside a rock
uniform vec3 fronts_white = vec3(0.45, 1.9, 1.0);    // metres of solid white behind the front: as it begins, when it has broken; how far the lumps push its edge out
uniform vec3 fronts_lace = vec3(0.80, 4.2, 1.25);    // behind it: how much of the water the foam covers at first, seconds until it is gone, how quickly it opens
uniform vec4 fronts_ring = vec4(0.25, 1.15, 0.42, 2.6);     // the collar round a rock: metres off it at once, metres it has opened after a second, how wide the ring, seconds it lasts
uniform vec3 fronts_web = vec3(4.6, 0.42, 9.5);      // the web that stays on the water: metres round the rock, how thick, seconds it lasts
uniform vec2 fronts_light = vec2(0.7, 0.25);         // how much the front leans in the light, how dark the water is right before it

// seconds a spot's arrival is moved: nothing at the land, all of it further out
float fronts_later(float sd) {
	return fronts_slow.x * (1.0 - exp(-sd / fronts_slow.y));
}

// x = cover, y = light (shore_foam_col), z = bubbles under it, w = metres behind the front (for the light on it). way: which way the wave runs; wd: metres to a rock (6 = none)
vec4 fronts_foam(vec2 p, vec2 way, float clk, float metres_s, float dep, float sd, float wd, vec2 seaside, float comes, vec3 a1, vec3 a2, float far, out float lean) {
	float n = floor(clk);
	float s = (clk - n) * shore_beat.y;
	float big = shore_size(n, a1.g) * comes;
	float full = shore_open(comes);
	float pat = shore_pick(a1, n) * 0.8 + shore_pick(a2.gbr, n) * 0.2;
	float deep_v = dep / max(big, 0.05);
	// in a cove as V14 has it, here and not there; on open coast every part of the crest breaks in the end, some of it sooner, and first beside the rocks
	float cove = (1.0 - smoothstep(live_break.y, live_break.x, deep_v)) * smoothstep(live_part.x, live_part.y, pat + 0.10 * (big - 0.6));
	float beach = 1.0 - smoothstep(fronts_break.y, fronts_break.x, deep_v - (pat - 0.5) * fronts_break.z - (1.0 - smoothstep(0.5, 5.0, wd)) * fronts_rocks);
	float broke = mix(cove, beach, full);
	float x0 = s * metres_s;
	float life = 1.0 - s / fronts_lace.y;
	float rocks_v = 1.0 - smoothstep(4.0, 5.5, wd);
	lean = 0.0;
	if (max(broke * life, rocks_v) < 0.01 && sd > 3.0) {
		return vec4(0.0);
	}
	vec3 f = shore_turned(p, way);
	float x = x0 - (1.0 - f.g) * fronts_white.z * (0.3 + 0.7 * broke);
	float wide = mix(fronts_white.x, fronts_white.y, broke * broke) * (0.7 + 0.6 * a2.g) * mix(0.6, 1.0, full);
	float behind = smoothstep(0.0, 0.08 + 0.5 * far, x);
	float body = behind * (1.0 - smoothstep(wide * 0.4, wide * 1.3, x)) * smoothstep(0.02, 0.25, broke);
	float amt = max(body * 0.99, broke * behind * fronts_lace.x * pow(max(life, 0.0), fronts_lace.z));
	// where the land falls steeply there was no room to break: the wave slaps against it (V14)
	float t = s / live_slap.z;
	float reach = live_slap.x * big * (0.35 + 0.65 * min(t, 1.0));
	float slap = (1.0 - smoothstep(reach * 0.2, reach, sd + (a2.r - 0.5) * 1.2)) * smoothstep(0.0, 0.3, t) * clamp(1.15 - s / 3.6, 0.0, 1.0) * live_slap.y;
	slap *= mix(1.0, smoothstep(0.8, 1.6, dep / max(sd, 0.4)), full) * (0.3 + 0.7 * smoothstep(live_part.x, live_part.y, pat));
	amt = max(amt, slap);
	float cover = shore_worn(f.r, amt, far);
	float thick = body * cover;
	float light = shore_foam_light(f.g, thick, smoothstep(wide * 0.35, wide * 1.1, x));
	lean = thick * (1.0 - 1.4 * smoothstep(0.1, 0.6, x)) - (1.0 - behind) * smoothstep(-0.9, 0.0, x) * smoothstep(0.05, 0.5, broke);
	// a collar that opens round each rock as the wave passes, further on the side it comes from, and a web that stays where it is
	if (rocks_v > 0.0) {
		float sea_side = dot(seaside, way);
		float calm_v = mix(0.3, 1.0, smoothstep(0.2, 0.9, comes));
		float r = (fronts_ring.x + fronts_ring.y * sqrt(max(s - 0.1, 0.0))) * (0.75 - 0.35 * sea_side) * mix(0.6, 1.1, big);
		float wde = wd + (f.g - 0.5) * 0.35;
		float comes_up = smoothstep(0.0, 0.25, s);
		float ring = (1.0 - smoothstep(fronts_ring.z * 0.25, fronts_ring.z, abs(wde - r))) * clamp(1.35 - s / fronts_ring.w, 0.0, 1.0);
		float fill = (1.0 - smoothstep(r * 0.6, r, wde)) * clamp(1.0 - s / (fronts_ring.w * 1.25), 0.0, 1.0) * 0.62;
		float c2 = shore_worn(f.r, max(min(ring * 1.5, 0.99), fill) * comes_up * calm_v, far);
		float q = s + shore_beat.y;
		float web = max(smoothstep(0.1, 0.9, s) * (1.0 - s / fronts_web.z), max(1.0 - q / fronts_web.z, 0.0));
		web *= (1.0 - smoothstep(fronts_web.x * 0.25, fronts_web.x, wd + (a2.g - 0.5) * 3.0 + sea_side)) * fronts_web.y * calm_v;
		float c3 = web > 0.01 ? smoothstep(1.0 - web - 0.06 - far * 0.2, 1.0 - web + 0.06 + far * 0.2, texture(shore_front, p / shore_long.x + vec2(0.4, 0.2)).b) * 0.9 : 0.0;
		float more = max(c2, c3);
		light = mix(light, 0.9, step(cover, more));
		cover = max(cover, more);
		amt = max(amt, max(ring * calm_v * comes_up, web) * 0.8);
	}
	return vec4(cover * mix(0.80, 0.97, thick), light, amt, thick);
}
#endif
