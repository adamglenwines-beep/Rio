shader_type spatial;
// Calm stylised harbour water: turquoise by the quay, deeper blue further out,
// slow drifting ripples that catch the sun.

uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform float shore_z = 14.0;
uniform vec3 shallow : source_color = vec3(0.06, 0.27, 0.33);
uniform float ripple = 1.0;
uniform float gloss = 0.5;
uniform float metal = 0.1;
uniform float mirror = 0.0;         // v1.41: seen at a low angle the water turns to a clear mirror (PC reflections); 0 = off
uniform float glow = 0.0;           // the water's own colour added as light (v1.41), so deep water is not dull on the PC
uniform float rough = 0.08;         // how blurred the mirror is (v1.41): higher smooths the reflected sky
uniform vec3 deep : source_color = vec3(0.025, 0.12, 0.25);

// The shore (v1.39). shore_tex is a top-down map of the distance, in metres, from each spot to
// the nearest land or thing standing in the water (scripts/shore_map.gd); shore_rect places it
// (smallest x, smallest z, 1 / width, 1 / depth). Numbers come from data/water.json.
uniform sampler2D shore_tex : repeat_disable, filter_linear;
uniform vec4 shore_rect = vec4(0.0, 0.0, 1.0, 1.0);
uniform float shore_on = 0.0;
uniform float lagoon = 7.0;
uniform float deep_at = 46.0;
uniform vec3 lagoon_colour : source_color = vec3(0.30, 0.66, 0.62);
uniform float lagoon_mix = 0.6;
uniform float foam_width = 0.7;
uniform vec3 foam_colour : source_color = vec3(0.90, 0.95, 0.95);
uniform float lap_reach = 4.5;
uniform float lap_amount = 0.55;

// Waves, surf and the sea bed (v1.40, data/water.json -> waves).
uniform float waves_on = 0.0;
uniform sampler2D bed_tex : source_color, repeat_enable, filter_linear_mipmap;
uniform float bed_amount = 0.6;       // how much of the pebbled sea bed shows at the very edge
uniform float bed_reach = 4.0;        // metres out where it is lost in the water colour
uniform float bed_tile = 3.0;         // metres one copy of the pebble picture covers
uniform float swell = 1.0;            // strength of the open-water swell in the light
uniform float peak_glow = 0.16;       // how much wave tops brighten
uniform float break_reach = 9.0;      // metres from shore where waves start to break
uniform float break_length = 6.5;     // metres between one breaking line and the next
uniform float break_period = 5.5;     // seconds between them
uniform float break_amount = 0.85;    // how white the breaking lines are
uniform float surf = 1.3;             // how far the foam at the edge surges out (times foam_width)
uniform float surf_period = 3.4;

// Floating kit boats: the sea is left out inside each hull (x, z, cos yaw, sin yaw), using the
// hull's half-width along its length at the waterline (29 samples, 0.25 m apart).
uniform int boat_count = 0;
uniform vec4 boats[12];
uniform float hull[29];

// The rolling sea (scripts/sea.gd, data/water.json -> rolling). The surface itself rises and
// falls: a few long waves added together, worked out from the spot's place in the world, so the
// swell is the same everywhere and scripts/sea.gd can do the same sums for boats.
// roll_a: direction x, direction z, 2 pi / length, height. roll_b: how far the water slides
// sideways (times the height), speed of turning, head start, length.
uniform float roll_on = 0.0;
uniform int roll_count = 0;
uniform vec4 roll_a[8];
uniform vec4 roll_b[8];
uniform float roll_total = 1.0;       // all the heights added up
uniform float roll_time = 0.0;        // the sea's clock, set by scripts/sea.gd every frame
uniform float roll_zoom = 1.0;        // how far the grid is stretched (it grows as the camera pulls back)
uniform float roll_calm_from = 2.0;   // metres from land where the waves begin
uniform float roll_calm_to = 34.0;    // metres from land where they are at full height
uniform float roll_shore_min = 0.0;   // share of the waves left right at the land (a quay wall can take some; a beach none)
uniform float roll_bump = 1.0;        // the slopes are exaggerated this much in the light only, so sun and sky pick the waves out
uniform float roll_shade = 1.0;       // how strongly crests lighten and troughs darken, so the shape reads from above
uniform float whitecaps = 0.0;        // foam on the sharpest crests (0 = none)
uniform float cap_at = 0.5;           // how sharp a crest must be to whiten (lower = fewer)
uniform float clip_z = -1.0e6;        // no sea is drawn inland of this line (the harbour's quay)

varying vec3 wpos;
varying vec2 rest;                    // where this bit of water sits when the sea is still

// how much of the waves is left at a spot: none (or roll_shore_min) at the land, all in open water
float roll_calm(vec2 p) {
	if (shore_on < 0.5) {
		return 1.0;
	}
	float sd = textureLod(shore_tex, (p - shore_rect.xy) * shore_rect.zw, 0.0).r;
	return mix(roll_shore_min, 1.0, smoothstep(roll_calm_from, roll_calm_to, sd));
}

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	rest = w.xz;
	if (roll_on > 0.5) {
		float calm = roll_calm(w.xz);
		float sp = UV.x * roll_zoom;                    // size of the grid's squares here, in metres
		vec3 off = vec3(0.0);
		for (int i = 0; i < roll_count; i++) {
			// a wave shorter than a few squares cannot be shaped by the grid: leave it to the light
			float fit = smoothstep(4.0 * sp, 8.0 * sp, roll_b[i].w);
			float f = roll_a[i].z * dot(roll_a[i].xy, w.xz) - roll_b[i].y * roll_time + roll_b[i].z;
			float amp = roll_a[i].w * fit * calm;
			off.xz += roll_a[i].xy * (roll_b[i].x * amp * cos(f));
			off.y += amp * sin(f);
		}
		w += off;
		VERTEX += vec3(off.x / roll_zoom, off.y, off.z / roll_zoom);
	}
	wpos = w;
}

void fragment() {
	if (rest.y < clip_z) {
		discard;
	}
	for (int i = 0; i < boat_count; i++) {
		vec2 dv = wpos.xz - boats[i].xy;
		float lx = dv.x * boats[i].z - dv.y * boats[i].w;
		float lz = dv.x * boats[i].w + dv.y * boats[i].z;
		float f = lz / 0.25 + 14.0;
		if (f > 0.0 && f < 28.0) {
			int k = int(floor(f));
			if (abs(lx) < mix(hull[k], hull[k + 1], fract(f)) - 0.015) {
				discard;
			}
		}
	}
	vec2 uv = wpos.xz;
	float t = TIME;
	vec3 n1 = texture(noise_tex, uv * 0.035 + vec2(t * 0.006, t * 0.004)).rgb;
	vec3 n2 = texture(noise_tex, uv * 0.11 + vec2(-t * 0.012, t * 0.009)).rgb;
	float d = clamp((wpos.z - shore_z) / 50.0, 0.0, 1.0);
	vec3 col = mix(shallow, deep, smoothstep(0.0, 1.0, d));
	float foam = 0.0;
	float calm = 0.0;
	if (shore_on > 0.5) {
		// metres to the nearest land; the edge is pushed about a little so it is not a ruled line
		float sd = texture(shore_tex, (wpos.xz - shore_rect.xy) * shore_rect.zw).r;
		vec3 n3 = texture(noise_tex, uv * 0.37 + vec2(t * 0.011, -t * 0.008)).rgb;
		float wob = (n2.g - 0.5) * 1.6 + (n3.r - 0.5) * 0.8;
		float sdw = max(sd + wob * smoothstep(0.0, 3.0, sd), 0.0);
		vec3 pale = mix(shallow, lagoon_colour, lagoon_mix);
		col = mix(pale, shallow, smoothstep(0.0, lagoon, sdw));
		col = mix(col, deep, smoothstep(lagoon * 0.7, deep_at, sdw));
		// broken white where the water touches land
		vec3 n4 = texture(noise_tex, uv * 1.3 + vec2(-t * 0.02, t * 0.016)).rgb;
		float fw = foam_width;
		if (waves_on > 0.5) {
			// the edge foam surges out and falls back, at its own moment along each stretch of shore
			float beat = 0.5 + 0.5 * sin(t * 6.2832 / surf_period + n1.r * 9.0 + n2.g * 3.0);
			fw *= 1.0 + surf * beat * beat;
		}
		float edge = sd + (n4.g - 0.5) * fw * 0.9 + (n3.g - 0.5) * fw * 0.8;
		foam = (1.0 - smoothstep(fw * 0.4, fw, edge)) * 0.92;
		if (waves_on > 0.5) {
			// the pebbled sea bed through the shallows, shifted a little by the ripples
			vec2 buv = (uv + (n2.rg - 0.5) * 0.25) / bed_tile;
			vec3 bed = texture(bed_tex, buv).rgb;
			float see = bed_amount * (1.0 - smoothstep(0.0, bed_reach, sdw));
			col = mix(col, bed * 1.25 * mix(vec3(1.0), pale * 2.2, 0.35), see);
			// breaking lines: each runs along the shore and travels in; white at its front,
			// thinning to lace behind it
			float ph = fract(sd / break_length + t / break_period + n1.g * 0.55 + n2.b * 0.2);
			float behind = 1.0 - smoothstep(0.0, 0.30, ph);
			float zone = smoothstep(0.15, 1.2, sd) * (1.0 - smoothstep(break_reach * 0.45, break_reach, sd));
			float along = smoothstep(0.36, 0.62, texture(noise_tex, uv * 0.045 + vec2(t * 0.004, 0.0)).r);
			float f = behind * zone * along * 0.9;
			float lace = smoothstep(1.0 - f, 1.0 - f + 0.25, n4.r * 0.45 + n3.b * 0.55 + 0.06) * smoothstep(0.15, 0.4, f);
			float front = (1.0 - smoothstep(0.03, 0.11, ph)) * zone * along;      // the crest itself: a clean white line
			foam = max(foam, max(lace, front) * break_amount);
			// a soft bright swelling just ahead of each line
			col += peak_glow * 0.8 * pale * smoothstep(0.86, 1.0, ph) * zone * along;
		} else {
			// faint lines of foam sliding in towards the shore (v1.39)
			float ph = sd * 1.25 + t * 0.32 + n1.g * 2.5;
			float line = smoothstep(0.80, 0.97, sin(ph * 2.2) * 0.5 + 0.5);
			line *= smoothstep(0.38, 0.62, n3.b * 0.5 + n4.b * 0.5);
			foam = max(foam, line * lap_amount * (1.0 - smoothstep(lap_reach * 0.3, lap_reach, sd)) * smoothstep(0.0, 0.6, sd));
		}
		calm = 1.0 - smoothstep(0.0, lagoon, sd);
	}
	// the old mottling is halved on the rolling sea, where the waves themselves give the variety
	col *= mix(1.0, mix(0.88, 1.10, n1.r * 0.6 + n2.g * 0.4), roll_on > 0.5 && waves_on > 0.5 ? 0.3 : 1.0);
	vec2 slope = vec2(0.0);
	float cap = 0.0;
	if (waves_on > 0.5) {
		float open = 1.0 - 0.75 * calm;
		float hsum = 0.0;
		if (roll_on > 0.5) {
			// the rolling sea: the light follows the true shape of every wave, including the
			// short ones the grid is too coarse to shape, so far-off water still shows its swell
			float rc = roll_calm(rest);
			// a wave smaller than a few dots of the screen would only sparkle: fade it out there
			float px = max(length(dFdx(rest)), length(dFdy(rest)));
			vec2 gs = vec2(0.0);
			float den = 1.0;
			float gh = 0.0;
			for (int i = 0; i < roll_count; i++) {
				float f = roll_a[i].z * dot(roll_a[i].xy, rest) - roll_b[i].y * roll_time + roll_b[i].z;
				float amp = roll_a[i].w * rc * smoothstep(2.5 * px, 7.0 * px, roll_b[i].w);
				gs += roll_a[i].xy * (roll_a[i].z * amp * cos(f));
				den -= roll_a[i].z * roll_b[i].x * amp * sin(f);
				gh += amp * sin(f);
			}
			slope = gs / max(den, 0.35) * roll_bump;
			hsum = clamp(gh / roll_total * 2.2, -1.0, 1.0);
			open = rc;
			// foam where the crests are pinched sharpest, broken up so it is not a ruled line
			float pinch = 1.0 - smoothstep(cap_at - 0.16, cap_at + 0.10, den);
			float brk = texture(noise_tex, rest * 0.21 + vec2(t * 0.012, -t * 0.016)).g * 0.55 + texture(noise_tex, rest * 0.63 + vec2(-t * 0.02, t * 0.01)).r * 0.45;
			cap = smoothstep(0.42, 0.78, pinch * 1.25 - (brk - 0.5) * 0.9 - 0.25) * whitecaps * smoothstep(0.0, 0.5, hsum);
		} else {
		// swell: three trains of waves rolling towards the land, bent a little by the noise so
		// no two crests are alike. Only their light and colour: the sheet itself stays flat.
		vec2 wp2 = uv + (n1.rg - 0.5) * 5.0;
		vec2 d1 = normalize(vec2(0.25, -1.0));
		vec2 d2 = normalize(vec2(-0.45, -1.0));
		vec2 d3 = normalize(vec2(0.8, -0.6));
		float a1 = dot(d1, wp2) * 0.52 + t * 0.95;
		float a2 = dot(d2, wp2) * 0.91 + t * 1.25;
		float a3 = dot(d3, wp2) * 1.7 + t * 1.7;
		hsum = sin(a1) * 0.5 + sin(a2) * 0.3 + sin(a3) * 0.2;
		slope = (d1 * cos(a1) * 0.26 + d2 * cos(a2) * 0.27 + d3 * cos(a3) * 0.34) * 0.22 * swell * open;
		}
		float top = smoothstep(0.25, 0.95, hsum) * open;
		float rs = roll_on > 0.5 ? roll_shade : 0.0;
		col += peak_glow * (1.0 + 1.6 * rs) * mix(shallow, lagoon_colour, 0.5) * top;
		col *= 1.0 - (0.10 + 0.13 * rs) * smoothstep(-0.1, -0.8, hsum) * open;
		// the face of each wave turned away from the land is a touch darker, the near face lighter
		col *= 1.0 + 0.35 * rs * clamp(slope.y, -0.6, 0.6);
		// small glints of white on the highest tops, far fewer than the old flecks
		col += vec3(0.09) * smoothstep(0.74, 0.82, n2.r * 0.6 + n1.b * 0.4) * smoothstep(0.3, 0.9, hsum) * open;
	} else {
		// pale flecks where ripples crest
		col += vec3(0.10) * smoothstep(0.72, 0.80, n2.r * 0.6 + n1.b * 0.4) * (1.0 - 0.6 * calm);
	}
	foam = max(foam, cap);
	col = mix(col, foam_colour, foam);
	vec3 wn = normalize(vec3(((n1.g - 0.5) * 0.55 + (n2.b - 0.5) * 0.4) * ripple - slope.x, 1.0, ((n1.b - 0.5) * 0.55 + (n2.r - 0.5) * 0.4) * ripple - slope.y));
	NORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz);
	ALBEDO = col;
	// at a low angle water mirrors what stands behind it; looked down on, it shows its own colour
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5) * mirror;
	ROUGHNESS = mix(mix(rough, 0.02, fres), 0.7, foam);
	SPECULAR = mix(gloss, 1.0, fres) * (1.0 - 0.7 * foam);
	METALLIC = (metal + 0.75 * fres) * (1.0 - foam);
	EMISSION = col * glow * (1.0 - foam);
}
