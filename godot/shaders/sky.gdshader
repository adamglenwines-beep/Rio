shader_type sky;
// Painted sky: gradient, warm glow around the sun, soft clouds, stars at night, and a line of
// distant hills on the landward side so the town no longer sits on an empty horizon.
// Colours are set each hour by _apply_time() in main.gd.

uniform vec3 top_col : source_color = vec3(0.22, 0.47, 0.88);
uniform vec3 hor_col : source_color = vec3(0.72, 0.84, 0.96);
uniform vec3 glow_col : source_color = vec3(1.0, 0.8, 0.55);
uniform vec3 cloud_lit : source_color = vec3(1.0);
uniform vec3 cloud_shade : source_color = vec3(0.62, 0.68, 0.80);
uniform vec3 hill_col : source_color = vec3(0.30, 0.42, 0.34);
uniform vec3 ground_col : source_color = vec3(0.5, 0.5, 0.56);
uniform float cloud_cover = 0.5;
uniform float cloud_thick = 0.88;
uniform vec2 cloud_offset = vec2(0.0);
uniform vec3 light_dir = vec3(0.0, 1.0, 0.0);   // V2: where the sun stands and its colour, given by main.gd: read from Godot's own lights (LIGHT0_...), the
uniform vec3 light_col = vec3(0.0);             // sky's light picture was made anew whenever the sun moved
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;

// N41: the night sky. Numbers in data/night_sky.json, given by scripts/night_sky.gd. The stars and the Milky Way hang in a frame of their own: x to the bright
// heart of the band, z to its pole. star_turn (a quaternion) turns the game's directions into it; it is a global number, because a change of the sky's own
// numbers makes Godot work out the sky's light on the town anew, and the stars turn a little every frame. sea_now: the clock that stands still in a pause.
uniform sampler2D milky_way : source_color, repeat_enable, filter_linear_mipmap;
uniform float night_blue = 0.0;                 // how much of the night's own blue there is: after the last of the evening's colours
uniform float stars = 0.0;                      // how far the stars are out: 0 by day, 1 deep at night
uniform float star_light = 1.0;
uniform float band_light = 1.0;
uniform float twinkle = 0.3;
uniform vec3 night_top : source_color = vec3(0.0);
uniform vec3 night_low : source_color = vec3(0.0);
global uniform vec4 star_turn;
global uniform float sea_now;
const float BAND = 0.48869;                     // 28 degrees: how far the picture of the band reaches to either side (tools/sky/make_milky_way.py)

vec4 star_dice(uvec3 v) {
	v = v * 1664525u + 1013904223u;
	v.x += v.y * v.z; v.y += v.z * v.x; v.z += v.x * v.y;
	v ^= v >> uvec3(16u);
	v.x += v.y * v.z; v.y += v.z * v.x; v.z += v.x * v.y;
	return vec4(vec3(v & uvec3(0xffffu)), float(((v.x >> 16u) ^ (v.y >> 13u)) & 0xffffu)) / 65535.0;
}

// The stars of one size: the sky is a cube of six faces, each cut in cells x cells squares, and at most one star stands in each, clear of its edges.
// p: the direction; q: where it is on its face; dot_a: how wide one dot of the screen is, in radians; share: how many squares have a star;
// gain: how bright they are; wide: how big, in dots.
vec3 star_layer(vec3 p, vec2 q, uint face, float dot_a, float cells, float share, float gain, float wide) {
	vec2 at = q * cells;
	vec2 cell = floor(at);
	vec4 r = star_dice(uvec3(uvec2(cell), face * 64u + uint(cells)));
	if (r.x > share) {
		return vec3(0.0);
	}
	float m = r.x / share;                      // 0 to 1: which star of its kind (few are bright)
	vec2 t = tan(((cell + 0.5 + (r.yz - 0.5) * 0.56) / cells * 2.0 - 1.0) * 0.785398);
	vec3 s = vec3(t, 1.0);
	uint axis = face >> 1u;
	s = axis == 0u ? s.zxy : (axis == 1u ? s.xzy : s.xyz);
	float side = (face & 1u) == 1u ? -1.0 : 1.0;
	s = normalize(axis == 0u ? vec3(side, s.yz) : (axis == 1u ? vec3(s.x, side, s.z) : vec3(s.xy, side)));
	float bright = 0.16 + 0.84 * pow(1.0 - m, 4.0);
	float w = dot_a * wide * (0.75 + 0.5 * bright);
	vec3 away = p - s;
	float light = exp(-dot(away, away) / (2.0 * w * w)) * bright * gain;
	light *= 1.0 + twinkle * sin(sea_now * (2.0 + 5.0 * r.w) + r.y * 40.0) * sin(sea_now * (1.1 + 2.3 * r.z) + r.w * 40.0);
	return light * (r.w < 0.55 ? mix(vec3(0.56, 0.74, 1.0), vec3(0.88, 0.94, 1.0), r.w / 0.55) : mix(vec3(0.88, 0.94, 1.0), vec3(1.0, 0.68, 0.44), pow((r.w - 0.55) / 0.45, 2.0)));
}

void sky() {
	vec3 d = normalize(EYEDIR);
	float h = d.y;
	vec3 col = mix(hor_col, top_col, pow(clamp(h, 0.0, 1.0), 0.45));
	float sd = max(dot(d, light_dir), 0.0);
	col += glow_col * (pow(sd, 5.0) * 0.30 + pow(sd, 48.0) * 0.55);
	col += light_col * smoothstep(0.99935, 0.99965, sd) * 6.0;
	// N41: the night's own blue, the Milky Way, the stars. Fainter low down, where the air is thick
	if (night_blue > 0.003) {
		col = mix(col, mix(night_low, night_top, pow(clamp(h, 0.0, 1.0), 0.5)), night_blue);
	}
	if (stars > 0.003 && h > 0.0) {
		vec3 p = d + 2.0 * cross(star_turn.xyz, cross(star_turn.xyz, d) + star_turn.w * d);
		float air = stars * smoothstep(-0.01, 0.13, h);
		vec2 on_band = vec2(atan(p.y, p.x) * 0.1591549 + 0.5, 0.5 - asin(clamp(p.z, -1.0, 1.0)) / (2.0 * BAND));
		vec3 band = abs(p.z) < 0.47 ? textureLod(milky_way, on_band, AT_CUBEMAP_PASS ? 3.0 : 0.0).rgb : vec3(0.0);
		col += band * band_light * air;
		if (!AT_CUBEMAP_PASS) {                 // too small for the light on the town and the sea
			vec3 a = abs(p);
			uint axis = a.x > a.y && a.x > a.z ? 0u : (a.y > a.z ? 1u : 2u);
			vec3 f = axis == 0u ? p.yzx : (axis == 1u ? p.xzy : p.xyz);
			vec2 q = atan(f.xy / abs(f.z)) * 0.63662 + 0.5;
			uint face = axis * 2u + (f.z < 0.0 ? 1u : 0u);
			float dot_a = max(length(dFdy(d)), 0.0003);
			float rich = clamp(dot(band, vec3(0.4)) * 2.2, 0.0, 1.0);          // more of the faint ones where the band is bright, fewer in its dark lanes
			vec3 st = star_layer(p, q, face, dot_a, 150.0, 0.42 + 0.45 * rich, 0.38, 0.52);
			st += star_layer(p, q, face, dot_a, 71.0, 0.42 + 0.2 * rich, 0.60, 0.58);
			st += star_layer(p, q, face, dot_a, 23.0, 0.34, 1.25, 0.78);
			col += st * star_light * air;
		}
	}
	// clouds, drawn as if on a flat layer high overhead
	if (h > 0.0) {
		vec2 uv = d.xz / (h + 0.14) * 0.10 + cloud_offset;
		float n = texture(noise_tex, uv).r * 0.58 + texture(noise_tex, uv * 2.7 + 0.31).g * 0.30 + texture(noise_tex, uv * 6.3 + 0.57).b * 0.12;
		float c = smoothstep(1.0 - cloud_cover, 1.0 - cloud_cover + 0.22, n) * smoothstep(0.015, 0.16, h);
		float thick = smoothstep(1.0 - cloud_cover, 1.0 - cloud_cover + 0.45, n);
		vec3 cc = mix(cloud_lit, cloud_shade, thick * 0.8) + glow_col * pow(sd, 3.0) * 0.35;
		col = mix(col, cc, c * cloud_thick);
	}
	// distant hills: two ridges, only on the landward side (north, -Z); open sea to the south
	float az = atan(d.x, -d.z);
	float land = smoothstep(2.05, 1.35, abs(az));
	float r_far = (0.045 + 0.110 * texture(noise_tex, vec2(az * 0.55 + 0.4, 0.31)).r + 0.030 * texture(noise_tex, vec2(az * 2.3, 0.72)).g) * land;
	float r_near = (0.008 + 0.085 * texture(noise_tex, vec2(az * 0.8 + 0.9, 0.63)).g + 0.022 * texture(noise_tex, vec2(az * 3.1, 0.15)).b) * land;
	col = mix(col, mix(hill_col, hor_col, 0.72), smoothstep(r_far + 0.003, r_far - 0.003, h) * land);
	col = mix(col, mix(hill_col, hor_col, 0.42), smoothstep(r_near + 0.003, r_near - 0.003, h) * land);
	col = mix(col, ground_col, smoothstep(0.0, -0.04, h));
	COLOR = col;
}
