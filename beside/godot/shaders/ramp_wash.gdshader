shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, shadows_disabled;
// R1 (stone and quay run): the sea washing up a boat ramp. One sheet laid just over the stones, from under the sea to as far as the
// biggest wave gets. Each wave runs up when a breaking line of the sea reaches the shore (the same sum of time and noise as `ph` in
// water.gdshader), drains back slower, and leaves dark wet stone that dries. Numbers: data/harbour.json slipway.wash.
// UV.x = metres across, UV.y = metres up the ramp from the still water's edge.

#include "res://shaders/shore_waves.gdshaderinc"
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform sampler2D lace_tex : repeat_enable, filter_linear_mipmap;
uniform float period = 5.5;                  // the sea's own: water.json waves.break_period
uniform float reach = 1.5;                   // metres up the ramp the biggest wave gets
uniform float least = 0.45;                  // the smallest gets this share of it
uniform float up_share = 0.3;                // this share of a wave's time it runs up; the rest it drains
uniform float dry = 9.0;                     // seconds until wet stone is mostly dry again
uniform float wet_dark = 0.7;
uniform vec3 water : source_color = vec3(0.42, 0.66, 0.62);
uniform float water_alpha = 0.34;
uniform vec3 foam_col : source_color = vec3(0.93, 0.95, 0.93);
uniform float foam_amount = 0.85;
uniform float foam_wide = 0.16;              // metres of foam at the front edge
global uniform float sea_now;                // Y7 (26 Dec 2026): the sea's own clock (scripts/sea.gd, tick), which stands still in a pause
uniform float hold = -1.0;                   // for pictures: stop the clock at so many seconds
varying vec3 at;                             // the middle of the ramp's water edge, the same for every spot of it
varying vec2 here;
varying flat vec2 sea_here;                  // V14: when the waves arrive at this ramp, and how much of the swell comes in

void vertex() {
	at = (MODEL_MATRIX * vec4(0.0, 0.0, CUSTOM0.x, 1.0)).xyz;
	here = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	vec3 ss = shore_spot(at.xz);
	sea_here = ss.z > 0.5 ? textureLod(shore_waves, ss.xy, 0.0).rg : vec2(0.0, 1.0);
}

float rnd(float k) {
	return fract(sin(k * 12.9898 + dot(floor(at.xz), vec2(0.37, 0.71))) * 43758.5453);
}

void fragment() {
	float t = hold >= 0.0 ? hold : sea_now;
	float n1 = textureLod(noise_tex, at.xz * 0.035 + vec2(t * 0.006, t * 0.004), 0.0).g;
	float beat = t / period + n1 * 0.55;
	float per = period;
	float big = 1.0;
	if (shore_beat.z > 0.5) {                // V14: the same waves as on the beach beside it
		beat = shore_clock(sea_here.x, textureLod(noise_tex, at.xz * 0.017 + vec2(0.13, 0.57), 0.0).r);
		per = shore_beat.y;
		big = mix(0.35, 1.0, sea_here.y);
	}
	float k = floor(beat);
	float u = fract(beat);
	float up = up_share;
	float h = u < up ? 1.0 - pow(1.0 - u / up, 2.0) : 1.0 - pow((u - up) / (1.0 - up), 1.7);
	// the edge is a ragged tongue: each wave its own shape
	float d = UV.y;
	float n = texture(noise_tex, vec2(UV.x * 0.16 + k * 0.37, k * 0.13)).r - 0.5;
	float fine = texture(noise_tex, here * 0.55 + vec2(k * 0.21, 0.0)).g - 0.5;
	float lean = (rnd(k + 0.5) - 0.5) * 0.22;
	float edge = 1.0 + n * 0.7 + lean * UV.x;
	float R = big * reach * mix(least, 1.0, rnd(k));
	float front = R * h * edge + fine * 0.14;
	// wet stone: as far as this wave has got, and what the last ones left, drying
	float got = R * (u < up ? h : 1.0) * edge + fine * 0.14;
	float wet = (1.0 - smoothstep(got - 0.05, got + 0.04, d)) * exp(-max(0.0, (u - up) * per - max(0.0, front - d) * 2.0) / dry * 0.6);
	for (float j = 1.0; j < 5.0; j += 1.0) {
		float nj = texture(noise_tex, vec2(UV.x * 0.16 + (k - j) * 0.37, (k - j) * 0.13)).r - 0.5;
		float fj = texture(noise_tex, here * 0.55 + vec2((k - j) * 0.21, 0.0)).g - 0.5;
		float gj = big * reach * mix(least, 1.0, rnd(k - j)) * (1.0 + nj * 0.7 + (rnd(k - j + 0.5) - 0.5) * 0.22 * UV.x) + fj * 0.14;
		wet = max(wet, (1.0 - smoothstep(gj - 0.10, gj + 0.06, d)) * exp(-(j - up + u) * per / dry));
	}
	// it dries unevenly: the joints last
	wet *= mix(0.75, 1.0, smoothstep(0.35, 0.65, texture(noise_tex, here * 1.7).b));
	// the sheet itself: from the sea to its front, thinner as it drains
	float sheet = 1.0 - smoothstep(front - 0.03, front + 0.01, d);
	float back = u < up ? 0.0 : (u - up) / (1.0 - up);
	float thin = mix(1.0, 0.45, back) * mix(1.0, 0.35, smoothstep(front * 0.3, front, d) * back);
	// foam: a line at the front while it runs up, lace behind it, breaking up as it drains
	float l1 = texture(lace_tex, vec2(UV.x * 0.55, (UV.y - front * 0.7) * 0.55) + vec2(k * 0.31, k * 0.17)).r;
	float l2 = texture(lace_tex, here * 0.9 + vec2(t * 0.03, -t * 0.02)).r;
	float gap = front - d;
	float line = (1.0 - smoothstep(foam_wide * 0.35, foam_wide * (1.0 + fine * 1.4), gap)) * mix(1.0, 0.25, back);
	float lace = smoothstep(0.62, 0.9, l1 * 0.7 + l2 * 0.4) * (1.0 - smoothstep(0.1, 1.1, gap)) * mix(0.75, 0.3, back);
	float foam = sheet * clamp(max(line * mix(0.75, 1.0, l2), lace), 0.0, 1.0) * foam_amount * smoothstep(0.02, 0.12, front);
	float wa = sheet * water_alpha * thin * mix(0.35, 1.0, smoothstep(0.0, 1.2, gap));   // clear at its thin front, the sea's colour further down
	float da = clamp(wet, 0.0, 1.0) * wet_dark * (1.0 - 0.65 * sheet);
	// one colour and one cover for: dark wet stone, water over it, foam on top
	float a = 1.0 - (1.0 - da) * (1.0 - wa) * (1.0 - foam);
	vec3 c = vec3(0.045, 0.045, 0.04) * da * (1.0 - wa) * (1.0 - foam) + water * wa * (1.0 - foam) + foam_col * foam;
	ALBEDO = c / max(a, 0.001);
	ALPHA = a * (1.0 - smoothstep(1.5, 1.6, abs(UV.x)));
	ROUGHNESS = mix(mix(0.42, 0.08, sheet), 0.85, foam);
	SPECULAR = mix(0.5, 0.2, foam);
	vec2 rip = (texture(noise_tex, here * 0.8 + vec2(t * 0.05, -t * 0.04)).rg - 0.5) * 0.35 * sheet;
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(rip.x, 0.0, rip.y, 0.0)).xyz);
}
