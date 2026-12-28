// Y5 (26 Dec 2026): the open sea from high up (data/water.json -> open, each as open_<name>; scripts/sea_mend.gd; Test tools "Sea: wind on the open water";
// --oldopen sets OLD_OPEN in water.gdshader). The wind lies on the water in large patches that drift with it: where it blows, small sharp waves, white caps
// and streaks of sun; between them calmer, darker, smoother water. The swell (its height, its directions) is not touched: all of this is light only.
uniform sampler2D open_waves : repeat_enable, filter_linear_mipmap;      // tools/sea/wind_waves.py: red, green = slope across and along the wind, blue = height
uniform vec2 open_wind = vec2(0.0, -1.0);     // the way the wind blows (scripts/wind.gd)
uniform vec2 open_patch = vec2(620.0, 1150.0);   // metres one copy of the patches covers, across the wind and along it (a patch is a third to a sixth of that)
uniform float open_patch_small = 410.0;       // the same for the smaller patches laid over them
uniform float open_drift = 3.5;               // metres a second they go with the wind
uniform vec2 open_edge = vec2(0.38, 0.60);    // from where to where in the pattern the wind comes up
uniform vec2 open_tile = vec2(96.0, 61.0);    // metres one copy of the wind's waves covers, for each of the two laid over each other
uniform vec2 open_pace = vec2(2.6, 1.9);      // metres a second they run with the wind
uniform float open_calm = 0.28;               // how much of the small waves is left where no wind blows
uniform float open_slope = 0.5;               // how much the wind's waves tilt the water in the light
uniform float open_face = 1.0;                // how strongly their sides show as light and dark
uniform float open_top = 0.5;                 // and their tops
uniform float open_swell = 0.6;               // how much of V13's light and dark of the big waves is left
uniform float open_far = 0.6;                 // and of that from far off (300 to 700 m), where the swell's rows crossed like a weave
uniform float open_rag = 0.45;                // how much the small waves break up the edges of that light
uniform float open_dark = 0.16;               // how much darker the calm water is
uniform vec2 open_caps = vec2(-0.12, 0.14);   // white caps: the number at which one breaks goes up by the first (fewer) in the calm, down by the second in the wind
uniform vec2 open_cap_long = vec2(0.55, 1.5); // a cap's shape: how much it is drawn out along the crest (under 1 = longer), and squeezed across it
uniform float open_cap_size = 1.8;            // and how many times smaller than in v1.424 its patches are
uniform vec3 open_glint = vec3(0.62, 0.55, 0.25);  // a streak of sun lies on a small wave's top higher than the first (0 to 1); far from just right for the sun it must be higher by the second; the third: how soft its edge is
uniform float open_glint_slope = 0.35;        // how far from just right still counts as near
uniform float open_glint_short = 0.8;         // how much a top that runs askew is left out: that cuts long tops into short streaks
uniform float open_glint_broken = 1.2;        // how much the finest ripples break them up, close by
uniform float open_glint_light = 5.0;         // how bright a streak is
varying vec4 open_lie;                        // for the light: which way the big waves lean there, how high the top of a small one, and how much the sun may show on it

// to and from the wind's own directions: x = across, y = along
vec2 open_in(vec2 p) {
	return vec2(-open_wind.y * p.x + open_wind.x * p.y, dot(open_wind, p));
}

vec2 open_out(vec2 w) {
	return vec2(-open_wind.y * w.x + open_wind.x * w.y, open_wind.x * w.x + open_wind.y * w.y);
}

// how much the wind blows at a spot, 0 to 1
float open_blow(sampler2D noise, vec2 w, float clock, float finer) {
	w.y -= clock * open_drift;
	float a = texture(noise, w / open_patch + vec2(0.31, 0.12), finer).g;
	vec2 w2 = vec2(w.x * 0.87 - w.y * 0.49, w.x * 0.49 + w.y * 0.87);
	float b = texture(noise, w2 / open_patch_small + vec2(0.11, 0.57), finer).r;
	return smoothstep(open_edge.x, open_edge.y, a * 0.6 + b * 0.4);
}

// the wind's waves: xy = slope in the world's directions (about -1 to 1), z = height (-1 to 1)
vec3 open_chop(vec2 w, float clock, float lead) {
	vec3 a = texture(open_waves, (w - vec2(0.0, clock * open_pace.x)) / open_tile.x).rgb - 0.5;
	vec2 w2 = vec2(w.x * 0.906 - w.y * 0.423, w.x * 0.423 + w.y * 0.906);       // turned 25 degrees
	vec3 b = texture(open_waves, (w2 - vec2(0.0, clock * open_pace.y)) / open_tile.y + vec2(0.37, 0.61)).rgb - 0.5;
	b.xy = vec2(b.x * 0.906 + b.y * 0.423, -b.x * 0.423 + b.y * 0.906);
	vec3 s = (a * mix(1.0, 0.55, lead) + b * mix(0.55, 1.0, lead)) * 2.0;
	return vec3(open_out(s.xy), s.z);
}
