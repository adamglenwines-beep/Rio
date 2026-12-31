shader_type spatial;
#include "res://shaders/rain_wet.gdshaderinc"
// R1/R2 (17 Dec 2026): the clay roof, from the Cala mock-up; used by scripts/roof_tiles.gd. UV in metres: u along the eave, v up the slope.
// COLOR.r = a number for the house and slope; COLOR.g = 0 slope, 0.25 ridge tile, 0.5 + row/128 a single tile;
// COLOR.b = 0.5 the cut end of a tile, 1 the dark inside.
uniform int mode = 1;             // 1 painted, 2 ridged, 3 single tiles
uniform float W = 0.34;
uniform float L = 0.50;
uniform float COVER = 0.80;
uniform float H = 0.105;
uniform float DIP = 0.025;
uniform vec3 dark : source_color = vec3(0.42, 0.25, 0.19);
uniform vec3 red : source_color = vec3(0.60, 0.36, 0.27);
uniform vec3 mid : source_color = vec3(0.69, 0.465, 0.36);
uniform vec3 pale : source_color = vec3(0.76, 0.575, 0.465);
uniform vec3 cream : source_color = vec3(0.82, 0.685, 0.58);
uniform float gain = 1.0;
uniform float house_vary = 0.0;
// v1.284: one roof colour for each island: (x, z, radius, how grey 0..1) for up to 8 islands; every roof inside is greyed alike
uniform vec4 isle_roof[8];
uniform int isle_n = 0;   // v1.282: how much whole roofs differ (0 = as before): some darker, some paler, some greyed with age
varying vec3 wpos;
varying flat float hs;

float hash(vec2 p) {
	p = fract(p * vec2(0.1031, 0.1030) + 0.137);
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.x * 7.31 + p.y * 3.7);
}
float vn(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0)), f.x), f.y); }

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	hs = floor(COLOR.r * 255.0 + 0.5);
}

float prof(float f) {
	if (f < COVER) { float x = f / COVER * 2.0 - 1.0; return H * sqrt(max(0.0, 1.0 - x * x * 0.96)); }
	float y = (f - COVER) / (1.0 - COVER) * 2.0 - 1.0;
	return -DIP * (1.0 - y * y) + H * 0.2 * abs(y);
}

void fragment() {
	bool is_cap = COLOR.g > 0.1 && COLOR.g < 0.4;
	float cu = UV.x / W;
	float rv = UV.y / L;
	vec2 id = floor(vec2(cu, rv));
	vec2 f = vec2(cu, rv) - id;
	if (COLOR.g > 0.45) { id.y = floor((COLOR.g - 0.5) * 128.0); f.y = clamp(rv - id.y, 0.0, 1.0); }
	float px_u = fwidth(cu);
	float px_v = fwidth(rv);
	float keep_u = 1.0 - smoothstep(0.45, 1.1, px_u);       // tiles melt into their average before they can flicker
	float keep_v = 1.0 - smoothstep(0.45, 1.1, px_v);
	float channel = step(COVER, f.x) * (is_cap ? 0.0 : 1.0);
	// each tile its own clay
	float r = hash(id + vec2(hs * 3.17, hs * 1.31) + channel * 57.0);
	float r2 = hash(id.yx + vec2(hs * 0.71 + 13.0, 4.0));
	vec3 col = mix(red, mid, smoothstep(0.02, 0.32, r));
	col = mix(col, pale, smoothstep(0.38, 0.66, r));
	col = mix(col, cream, smoothstep(0.72, 0.95, r));
	col = mix(col, dark, step(0.93, r2) * 0.6);
	vec3 avg = mix(mid, pale, 0.42);
	if (channel > 0.5) { col = mix(dark, red, 0.55 + 0.6 * r); }
	if (is_cap) { col = mix(mid, pale, 0.25 + 0.5 * r); avg = col; }
	// age: whole roofs differ a little, with browner patches and some lichen
	float house = hash(vec2(hs, 2.7));
	float patchy = vn(wpos.xz * 0.55 + hs);
	float fine = vn(UV * vec2(34.0, 13.0) + hs * 3.0);
	vec3 age = mix(vec3(1.0), vec3(0.80, 0.74, 0.70), smoothstep(0.50, 0.85, patchy) * 0.55) * mix(0.90, 1.05, house);
	col = mix(avg, col, keep_u * keep_v);
	col *= age * mix(1.0, mix(0.86, 1.09, fine), keep_u);
	col = mix(col, col * vec3(0.62, 0.60, 0.55), smoothstep(0.80, 0.95, vn(UV * 9.0 + hs)) * 0.45 * keep_u);
	if (house_vary > 0.0) {
		float h2 = hash(vec2(hs * 1.7 + 5.0, 9.1));
		col *= mix(1.0, mix(0.74, 1.14, house), house_vary);
		vec3 grey = vec3(dot(col, vec3(0.34, 0.36, 0.30))) * vec3(1.0, 0.97, 0.93);
		col = mix(col, grey, house_vary * 0.75 * smoothstep(0.55, 0.95, h2));
	}
	for (int ii = 0; ii < isle_n; ii++) {
		if (isle_roof[ii].w > 0.0 && distance(wpos.xz, isle_roof[ii].xy) < isle_roof[ii].z) {
			vec3 g2 = vec3(dot(col, vec3(0.34, 0.36, 0.30))) * vec3(1.0, 0.97, 0.93);
			col = mix(col, g2, isle_roof[ii].w);
		}
	}
	float ao = 1.0;
	if (!is_cap) {
		// the channels are dark: less sky reaches them
		float open = smoothstep(-DIP, H * 0.85, prof(f.x));
		ao *= mix(0.80, mix(0.40, 1.0, pow(open, 0.75)), keep_u);
		// a thin dark line where each row sits over the one below
		float line = (1.0 - smoothstep(0.0, 0.055 + px_v, 1.0 - f.y)) ;
		ao *= mix(0.93, 1.0 - 0.62 * line, keep_v);
	} else {
		ao *= 1.0 - 0.45 * (1.0 - smoothstep(0.0, 0.05 + px_v, 1.0 - f.y)) * keep_v;
	}
	if (COLOR.b > 0.75) { col = vec3(0.035, 0.018, 0.010); ao = 1.0; }
	else if (COLOR.b > 0.3) { col = mix(mid, red, 0.5) * 0.8; ao = 1.0; }
	// the sun on a round tile, for the parts that are flat
	if (mode < 3 && !is_cap && COLOR.b < 0.3) {
		vec3 dpx = dFdx(VERTEX); vec3 dpy = dFdy(VERTEX);
		vec2 dux = dFdx(UV); vec2 duy = dFdy(UV);
		float det = dux.x * duy.y - duy.x * dux.y;
		if (abs(det) > 1e-12) {
			vec3 T = normalize((dpx * duy.y - dpy * dux.y) / det);
			vec3 B = normalize((dpy * dux.x - dpx * duy.x) / det);
			float e = 0.012;
			float du = mode == 1 ? clamp((prof(clamp(f.x + e, 0.0, 0.999)) - prof(clamp(f.x - e, 0.0, 0.999))) / (2.0 * e * W), -2.2, 2.2) : 0.0;
			float dv = -0.10 + 0.9 * (1.0 - smoothstep(0.0, 0.07, f.y));      // each tile tips down; its lower lip is rounded
			NORMAL = normalize(NORMAL - T * du * keep_u - B * dv * keep_v);
		}
	}
	ALBEDO = rained_on(col * ao * gain, (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y);
	ROUGHNESS = 0.88;
	SPECULAR = 0.18;
}
