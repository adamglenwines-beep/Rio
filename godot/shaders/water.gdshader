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

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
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
	col *= mix(0.88, 1.10, n1.r * 0.6 + n2.g * 0.4);
	vec2 slope = vec2(0.0);
	if (waves_on > 0.5) {
		// swell: three trains of waves rolling towards the land, bent a little by the noise so
		// no two crests are alike. Only their light and colour: the sheet itself stays flat.
		vec2 wp2 = uv + (n1.rg - 0.5) * 5.0;
		float open = 1.0 - 0.75 * calm;
		float hsum = 0.0;
		vec2 d1 = normalize(vec2(0.25, -1.0));
		vec2 d2 = normalize(vec2(-0.45, -1.0));
		vec2 d3 = normalize(vec2(0.8, -0.6));
		float a1 = dot(d1, wp2) * 0.52 + t * 0.95;
		float a2 = dot(d2, wp2) * 0.91 + t * 1.25;
		float a3 = dot(d3, wp2) * 1.7 + t * 1.7;
		hsum = sin(a1) * 0.5 + sin(a2) * 0.3 + sin(a3) * 0.2;
		slope = (d1 * cos(a1) * 0.26 + d2 * cos(a2) * 0.27 + d3 * cos(a3) * 0.34) * 0.22 * swell * open;
		float top = smoothstep(0.25, 0.95, hsum) * open;
		col += peak_glow * mix(shallow, lagoon_colour, 0.5) * top;
		col *= 1.0 - 0.10 * smoothstep(-0.2, -0.9, hsum) * open;
		// small glints of white on the highest tops, far fewer than the old flecks
		col += vec3(0.09) * smoothstep(0.74, 0.82, n2.r * 0.6 + n1.b * 0.4) * smoothstep(0.3, 0.9, hsum) * open;
	} else {
		// pale flecks where ripples crest
		col += vec3(0.10) * smoothstep(0.72, 0.80, n2.r * 0.6 + n1.b * 0.4) * (1.0 - 0.6 * calm);
	}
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
