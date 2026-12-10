shader_type spatial;
// Calm stylised harbour water: turquoise by the quay, deeper blue further out,
// slow drifting ripples that catch the sun.

uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform float shore_z = 14.0;
uniform vec3 shallow : source_color = vec3(0.06, 0.27, 0.33);
uniform float ripple = 1.0;
uniform float gloss = 0.5;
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
		float edge = sd + (n4.g - 0.5) * foam_width * 0.9 + (n3.g - 0.5) * foam_width * 0.8;
		foam = (1.0 - smoothstep(foam_width * 0.4, foam_width, edge)) * 0.92;
		// faint lines of foam sliding in towards the shore
		float ph = sd * 1.25 + t * 0.32 + n1.g * 2.5;
		float line = smoothstep(0.80, 0.97, sin(ph * 2.2) * 0.5 + 0.5);
		line *= smoothstep(0.38, 0.62, n3.b * 0.5 + n4.b * 0.5);
		foam = max(foam, line * lap_amount * (1.0 - smoothstep(lap_reach * 0.3, lap_reach, sd)) * smoothstep(0.0, 0.6, sd));
		calm = 1.0 - smoothstep(0.0, lagoon, sd);
	}
	col *= mix(0.88, 1.10, n1.r * 0.6 + n2.g * 0.4);
	// pale flecks where ripples crest
	col += vec3(0.10) * smoothstep(0.72, 0.80, n2.r * 0.6 + n1.b * 0.4) * (1.0 - 0.6 * calm);
	col = mix(col, foam_colour, foam);
	vec3 wn = normalize(vec3(((n1.g - 0.5) * 0.55 + (n2.b - 0.5) * 0.4) * ripple, 1.0, ((n1.b - 0.5) * 0.55 + (n2.r - 0.5) * 0.4) * ripple));
	NORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz);
	ALBEDO = col;
	ROUGHNESS = mix(0.08, 0.7, foam);
	SPECULAR = gloss * (1.0 - 0.7 * foam);
	METALLIC = 0.1;
}
