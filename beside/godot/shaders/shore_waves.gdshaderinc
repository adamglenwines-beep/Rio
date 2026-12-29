// V14 (26 Dec 2026), a living shore: what the sea and the land share, so that the sheet of water runs up the sand at the very moment the wave gets there.
// shore_waves is one picture for all islands (tools/sea/shore_waves.py; walls built in play: scripts/shore_waves.gd), laid out like the shore map:
// red = seconds after the start of a beat at which a crest passes, green = how much of the swell comes in there. All numbers: data/water.json -> live.
// They are "global" because the sea, the ground, the rocks and the cliffs all read the same ones. shore_beat.z = 0: the shore of before V14.
global uniform sampler2D shore_waves : repeat_disable, filter_linear;
global uniform sampler2D shore_lace : repeat_enable, filter_linear_mipmap;      // how long each dot of foam lasts (textures/foam_age.png)
global uniform vec4 shore_waves_at;     // the picture's place: smallest x, smallest z, 1 / width, 1 / depth
global uniform vec4 shore_beat;         // the sea's clock (s), seconds between two waves, 1 = on, how unevenly one wave arrives along the shore (share of a beat)
global uniform vec4 shore_run;          // the sheet on the sand: metres of height the biggest wave reaches on open coast, seconds up, seconds back, seconds until the sand is mostly dry
global uniform vec4 shore_sheet;        // how much the sheet hides the sand, how dark wet sand is (what is left), how white the edge is, metres of white at the edge
global uniform vec4 shore_calm;         // BW1 (data/calm.json): at or under x of the swell the water is calm, as the rule for unloading has it: no foam, no breaking waves; at x + y all of them are there; what is left of the moving swell where none gets in; metres from land beyond which the picture need not be looked up
global uniform float shore_damp;       // what is left of the damp band that was painted there before, wide and still
global uniform vec4 shore_sheet_col : source_color;    // the sheet's colour

global uniform mat4 shore_isles;        // the other islands: middle x, z, and how far their squares are moved in the picture (x, z)
global uniform vec4 shore_half;         // half the width of each island's square, the home one's first

// BW1: foam and breaking waves here: 0 in calm water, 1 where they are all there. comes: the picture's green
float shore_stir(float comes) {
	return smoothstep(shore_calm.x, shore_calm.x + shore_calm.y, comes);
}

// BW1: what is left of the moving swell (scripts/shore_waves.gd left() says the same to the boats)
float shore_left(float comes) {
	return mix(shore_calm.z, 1.0, comes);
}

// where a spot of the world lies in the picture (0 to 1); z = 0: no picture there
vec3 shore_spot(vec2 p) {
	vec2 to = vec2(0.0);
	float is = abs(p.x) < shore_half.x && abs(p.y) < shore_half.x ? 1.0 : 0.0;
	for (int i = 0; i < 3 && is < 0.5; i++) {
		if (abs(p.x - shore_isles[i].x) < shore_half[i + 1] && abs(p.y - shore_isles[i].y) < shore_half[i + 1]) {
			to = shore_isles[i].zw;
			is = 1.0;
		}
	}
	return vec3((p + to - shore_waves_at.xy) * shore_waves_at.zw, is);
}

// each wave has its own number n; its size is the same for the sea and the land
float shore_size(float n, float spot) {
	return 0.52 + 0.33 * fract(n * 0.618 + spot * 0.6) + 0.15 * sin(n * 0.83);
}

// one of three patterns, so that two waves after each other do not break and run in the same places
float shore_pick(vec3 a, float n) {
	float i = mod(n, 3.0);
	return i < 0.5 ? a.r : (i < 1.5 ? a.g : a.b);
}

// waves since the start here (whole part: which wave; the rest: how long ago its crest passed)
float shore_clock(float arrives, float broad) {
	return (shore_beat.x - arrives) / shore_beat.y + (broad - 0.5) * shore_beat.w;
}

// The sheet of water on the land. y: height over still water; te: the picture there; a1: broad noise (the same as the sea's), a2: noise of a few metres;
// steep: how much higher it slaps on rock. Gives: x = water here now, y = how wet, z = metres of height up to its edge, w = seconds since the wave came.
vec4 shore_up(float y, vec2 te, vec3 a1, vec3 a2, float steep) {
	float clk = shore_clock(te.x, a1.r);
	float n = floor(clk);
	float s = (clk - n) * shore_beat.y;
	float most = shore_run.x * te.y * steep;
	float now_ = most * shore_size(n, a1.g) * (0.30 + 1.25 * shore_pick(a2, n));
	float last = most * shore_size(n - 1.0, a1.g) * (0.30 + 1.25 * shore_pick(a2, n - 1.0));
	float up = 1.0 - s / shore_run.y;
	float back = clamp((s - shore_run.y) / shore_run.z, 0.0, 1.0);
	float edge = now_ * (s < shore_run.y ? 1.0 - up * up : 1.0 - back * sqrt(back));
	float got = s < shore_run.y ? edge : now_;
	float soft_v = 0.008 + 0.02 * steep;
	float wet_v = (1.0 - smoothstep(got - soft_v, got + soft_v, y)) * exp(-max(s - shore_run.y, 0.0) / shore_run.w);
	wet_v = max(wet_v, (1.0 - smoothstep(last - soft_v, last + soft_v, y)) * exp(-(s + shore_beat.y - shore_run.y) / shore_run.w));
	return vec4(1.0 - smoothstep(edge - 0.006, edge + 0.004, y), wet_v, edge - y, s);
}

// Sand and shingle: the colour with the damp, the sheet and its white edge laid on. rough: how blurred it shines.
vec3 shore_on_sand(vec3 c, vec3 p, vec2 te, vec3 a1, vec3 a2, inout float rough_v, inout float shine) {
	vec4 up = shore_up(p.y, te, a1, a2, 1.0);
	c *= mix(vec3(1.0), shore_sheet.y * vec3(0.96, 1.0, 1.05), up.y);
	float back = clamp((up.w - shore_run.y) / shore_run.z, 0.0, 1.0);
	float deep_ = clamp(up.z / 0.22, 0.0, 1.0);
	c = mix(c, shore_sheet_col.rgb, up.x * shore_sheet.x * mix(0.35, 1.0, deep_) * (1.0 - 0.5 * back));
	// white: a line at its edge that is broken and dies as the water runs back, and behind it lace that tears open
	float line = up.x * (1.0 - smoothstep(shore_sheet.w * 0.3, shore_sheet.w, up.z)) * mix(1.0, 0.25, back);
	float trail = up.x * mix(0.55, 0.16, back) * (1.0 - smoothstep(0.0, 0.34, up.z));
	float amt = max(line * (0.55 + 0.45 * a2.b), trail) * shore_sheet.z * smoothstep(0.005, 0.05, up.z + p.y) * (1.0 - back * back * 0.8);
	if (amt > 0.01) {
		float f = texture(shore_lace, p.xz / 3.7 + a1.rb).r;
		float w = 0.06 + 0.10 * (1.0 - amt);
		c = mix(c, vec3(0.80, 0.85, 0.85), smoothstep(1.0 - amt - w, 1.0 - amt + w, f) * 0.92);
	}
	rough_v = mix(rough_v, mix(0.42, 0.12, up.x), up.y);
	shine = up.y;
	return c;
}

// Rock and cliffs: only the wet band, which climbs as a wave slaps and dries behind it.
vec3 shore_on_rock(vec3 c, float y, vec2 te, vec3 a1, vec3 a2) {
	vec4 up = shore_up(y, te, a1, a2, 1.9);
	float dribble = up.x * (1.0 - smoothstep(0.02, 0.16, up.z)) * step(up.w, shore_run.y * 1.6);
	c *= mix(vec3(1.0), shore_sheet.y * vec3(0.94, 1.0, 1.06), max(up.y, up.x));
	return mix(c, vec3(0.80, 0.85, 0.85), dribble * smoothstep(0.35, 0.6, a2.g) * 0.75 * shore_stir(te.y));
}

// ---- N2 (28 Dec 2026): long foam fronts, like Adam's pictures (docs/reference/beach-foam-2026-12-27). shore_beat.z = 2: on. ----
// shore_front (tools/sea/foam_front.py) lies turned to the way the waves run: red = how long each dot lasts (threads between holes that are longer that way),
// green = lumps, round on top and pinched between, blue = a web of thin threads with wide round holes.
global uniform sampler2D shore_front : repeat_enable, filter_linear_mipmap_anisotropic;
global uniform sampler2D shore_land : repeat_disable, filter_linear;      // metres of height (under 0: the floor), laid out like shore_waves
global uniform vec4 shore_long;         // metres one copy of that picture covers, how far its lumps push the front out (m), seconds the lace lasts on the sand, metres of white behind the edge on the sand

// that picture at a spot, turned to way: the two nearest of six fixed ways, so that it lies still and tears nowhere where the shore bends
vec3 shore_turned(vec2 p, vec2 way) {
	float th = atan(way.y, way.x) * 1.9098593;
	float k = floor(th);
	float f = smoothstep(0.3, 0.7, th - k);
	vec2 gx = dFdx(p);
	vec2 gy = dFdy(p);
	vec3 got = vec3(0.0);
	for (float i = 0.0; i < 2.0; i += 1.0) {
		float share_v = i < 0.5 ? 1.0 - f : f;
		if (share_v > 0.001) {
			float q = mod(k + i, 6.0);
			float a = q * 0.52359878;
			mat2 turn_v = mat2(vec2(-sin(a), cos(a)), vec2(cos(a), sin(a))) * (1.0 / shore_long.x);
			got += share_v * textureGrad(shore_front, turn_v * p + vec2(q * 0.37, 0.0), turn_v * gx, turn_v * gy).rgb;
		}
	}
	return got;
}

// where amt (0 to 1) of the water is covered: 1 on the foam that is left. far: the picture is too small to see
float shore_worn(float f, float amt, float far) {
	float e = 0.05 + 0.05 * (1.0 - amt);
	return mix(smoothstep(1.0 - amt - e, 1.0 - amt + e, f), amt * (0.35 + 0.65 * f), far) * smoothstep(0.0, 0.05, amt);
}

// foam in the light: 1 = white on top, 0 = the blue shade in its creases and at its back
vec3 shore_foam_col(float light) {
	return mix(vec3(0.19, 0.31, 0.40), vec3(0.72, 0.80, 0.87), light);
}
float shore_foam_light(float lump, float thick, float back) {
	return clamp(0.86 - thick * (0.75 * (1.0 - lump) + 0.25 * back - 0.30), 0.0, 1.0);
}

// how much of the long fronts there is: all of it on open beaches, the shore of V14 in coves and behind walls
float shore_open(float comes) {
	return smoothstep(0.35, 0.72, comes);
}

// Sand and shingle with a long front: it arrives as lumpy white, tears into holes that point down the beach, and leaves a thin line where it stood highest.
vec3 shore_on_sand_long(vec3 c, vec3 p, vec2 at, vec2 te, vec3 a1, vec3 a2, float far, inout float rough_v, inout float shine) {
	vec2 o = 0.75 * shore_waves_at.zw;      // (four looks: a smooth height, and which way is up)
	float h00 = textureLod(shore_land, at - o, 0.0).r;
	float h11 = textureLod(shore_land, at + o, 0.0).r;
	float h10 = textureLod(shore_land, at + vec2(o.x, -o.y), 0.0).r;
	float h01 = textureLod(shore_land, at + vec2(-o.x, o.y), 0.0).r;
	float y = (h00 + h11 + h10 + h01) * 0.25;
	vec2 up_v = vec2(h10 + h11 - h00 - h01, h01 + h11 - h00 - h10) / 3.0;
	float slope_v = max(length(up_v), 0.06);
	float full = shore_open(te.y);
	float clk = shore_clock(te.x, a1.r);
	float n = floor(clk);
	float s = (clk - n) * shore_beat.y;
	float most = shore_run.x * te.y;
	float now_ = most * shore_size(n, a1.g) * (0.30 + 1.25 * mix(shore_pick(a1, n), shore_pick(a2, n), 0.5));      // (half of V14's small bumps: they stood alone on the sand as white spots)
	float last = most * shore_size(n - 1.0, a1.g) * (0.30 + 1.25 * mix(shore_pick(a1, n - 1.0), shore_pick(a2, n - 1.0), 0.5));
	if (y > max(now_, last) + 0.05) {
		return c;
	}
	float up = 1.0 - min(s / shore_run.y, 1.0);
	float back = clamp((s - shore_run.y) / shore_run.z, 0.0, 1.0);
	float edge = now_ * (1.0 - up * up) * (1.0 - back * sqrt(back));
	float got = s < shore_run.y ? edge : now_;
	float wet_v = (1.0 - smoothstep(got - 0.028, got + 0.028, y)) * exp(-max(s - shore_run.y, 0.0) / shore_run.w);
	wet_v = max(wet_v, (1.0 - smoothstep(last - 0.03, last + 0.03, y)) * exp(-(s + shore_beat.y - shore_run.y) / shore_run.w));
	c *= mix(vec3(1.0), shore_sheet.y * vec3(0.96, 1.0, 1.05), wet_v);
	vec3 f = shore_turned(p.xz, up_v);
	float x = (edge - y) / slope_v - (1.0 - f.g) * shore_long.y * 0.7;                       // metres behind the edge of the sheet
	float sheet = smoothstep(0.0, 0.06, x);
	c = mix(c, shore_sheet_col.rgb, sheet * shore_sheet.x * 0.12 * (1.0 - 0.5 * back));
	float wide = 0.25 + shore_long.w * full * (1.0 - smoothstep(0.9, 2.6, s));
	float body = sheet * (1.0 - smoothstep(wide * 0.4, wide * 1.3, x)) * (1.0 - smoothstep(1.6, 3.2, s));
	float amt = max(body * 0.99, sheet * 0.86 * pow(max(1.0 - s / shore_long.z, 0.0), 1.1));
	// the line it leaves: it slides back a little and tears into threads
	float xl = (now_ * (1.0 - 0.12 * back) - y) / slope_v - (1.0 - f.g) * shore_long.y * 0.6;
	amt = max(amt, smoothstep(0.0, 0.05, xl) * (1.0 - smoothstep(0.12, 0.75, xl)) * smoothstep(1.1, 1.5, s) * (1.0 - smoothstep(2.6, 6.2, s)) * 0.92);
	amt *= mix(0.62, 1.0, full) * shore_stir(te.y);
	float cover = shore_worn(f.r, amt, far);
	float thick = body * cover;
	c = mix(c, shore_foam_col(shore_foam_light(f.g, thick, smoothstep(wide * 0.35, wide * 1.1, x))), cover * mix(0.78, 0.96, thick));
	rough_v = mix(rough_v, mix(0.42, mix(0.24, 0.7, cover), sheet), wet_v);
	shine = wet_v * (1.0 - cover);
	return c;
}
