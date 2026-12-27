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
