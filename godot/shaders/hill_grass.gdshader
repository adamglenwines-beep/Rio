shader_type spatial;
render_mode cull_disabled, specular_disabled;
global uniform float sea_now;                // the one clock of all that moves by itself (scripts/sea.gd, tick): it stands still in a pause
// L1: clumps of dry grass near the camera (scripts/hill_grass.gd). NORMAL carries the way each blade is wide, UV.x which side of
// it a corner is on, UV.y how high up the blade. The foot of a blade has the ground's own colour at that spot, worked out as
// field.gdshader does; the tip is straw or green. Blades grow wider and sink with distance, so they melt into the ground.
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec3 g_grass = vec3(0.30, 0.34, 0.17);
uniform vec3 g_dry = vec3(0.47, 0.42, 0.26);
uniform vec3 g_earth = vec3(0.40, 0.31, 0.21);
uniform vec3 g_scrub = vec3(0.15, 0.23, 0.12);
uniform float g_patch = 0.0;
uniform float own_hue = 0.45;
#include "res://shaders/picture_means.gdshaderinc"
#include "res://shaders/hill_colour.gdshaderinc"
uniform vec3 straw = vec3(0.6, 0.5, 0.27);
uniform vec3 green = vec3(0.3, 0.33, 0.13);
uniform float full_m = 32.0;
uniform float range_m = 95.0;
uniform float blade_w = 0.028;
varying vec3 col;

void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	vec2 xz = root.xz;
	float n1 = textureLod(noise_tex, xz * 0.011, 0.0).r;
	float n2 = textureLod(noise_tex, xz * 0.09 + vec2(0.37, 0.11), 0.0).r;
	float a_dry = smoothstep(0.35, 0.65, n1);
	float a_earth = smoothstep(0.55, 0.8, n2) * 0.6;
	float w_dry = clamp(a_dry + a_earth, 0.0, 1.0);
	vec3 c = mix(g_grass, mix(g_dry, g_earth, a_earth / max(a_dry + a_earth, 0.001)), w_dry);
	c *= mix(1.0, 0.72 + 0.56 * smoothstep(0.3, 0.7, textureLod(noise_tex, xz * 0.028 + vec2(0.2, 0.6), 0.0).r), g_patch);
	float scrub = smoothstep(0.52, 0.7, textureLod(noise_tex, xz * 0.031 + vec2(0.5, 0.2), 0.0).r);
	c = mix(c, g_scrub, scrub * 0.8);
	vec3 own = mix(MEAN_SCRUB, MEAN_DRY, w_dry);
	c = mix(c, own * dot(c, vec3(0.3, 0.55, 0.15)) / dot(own, vec3(0.3, 0.55, 0.15)), own_hue);
	c = hill_lean(c, textureLod(noise_tex, xz * 0.055 + vec2(0.11, 0.83), 0.0).r);
	float d = distance(CAMERA_POSITION_WORLD, root);
	float away = smoothstep(full_m * 0.5, range_m, d);
	float l = dot(c, vec3(0.3, 0.55, 0.15));
	vec3 tip = mix(green, straw, clamp(w_dry * 0.75 + (COLOR.r - 0.5) * 0.7 + 0.12, 0.0, 1.0));
	tip = mix(tip, tip * l / dot(tip, vec3(0.3, 0.55, 0.15)) * 1.35, 0.6);          // (as light as its ground, a little lighter)
	float up = UV.y;
	// each clump its own tone, so the grass is not one even mat; far off it settles to the ground's
	float own_tone = fract(sin(dot(floor(xz * 7.0), vec2(12.9898, 78.233))) * 43758.5453);
	tip *= mix(0.62, 1.38, own_tone);
	// LOOK23C: the big ones are the tufts beside worn earth: a deeper green, as the painted grass there, and they keep their height and colour further off
	float tuft = smoothstep(1.4, 1.46, length(MODEL_MATRIX[0].xyz));
	tip = mix(tip, mix(green, straw, 0.1 + 0.35 * COLOR.r) * mix(0.6, 1.05, own_tone), tuft * 0.85);
	c = mix(c, c * vec3(0.62, 0.7, 0.5), tuft);
	float fades = away * (1.0 - 0.7 * tuft);
	col = mix(c * mix(0.42, 0.85, fades), mix(tip * 1.12, c * mix(0.8, 1.2, own_tone), fades * 0.65), up) * mix(0.78 + 0.44 * COLOR.g, 1.0, away * 0.6);
	// wider with distance, so a blade never gets thinner than the picture can show; lower towards the end of the range
	VERTEX.xz *= 1.0 - 0.45 * tuft;          // (a tuft grows close together, with broader leaves, or it is a few loose hairs)
	VERTEX += NORMAL * UV.x * blade_w * (1.0 + 2.6 * away) * (1.0 + 1.1 * tuft);
	VERTEX.y *= mix(1.0, 0.12, smoothstep(range_m * mix(0.55, 0.8, tuft), range_m * 0.97, d));
	float t = sea_now * 1.3 + root.x * 0.35 + root.z * 0.27;
	VERTEX.x += sin(t) * 0.03 * up * up;
	VERTEX.z += cos(t * 0.8) * 0.02 * up * up;
	NORMAL = normalize((inverse(MODEL_MATRIX) * vec4(0.0, 1.0, 0.0, 0.0)).xyz + VERTEX * vec3(0.5, 0.0, 0.5));
}

void fragment() {
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;          // (lit the same from both sides)
	ALBEDO = col;
	ROUGHNESS = 1.0;
}
