shader_type spatial;
// FOG1 (30 Dec 2026): the cover over the sea that nobody has seen yet: one plain sheet over the finished picture, as the clouds' shadows are. For each dot it
// asks which spot of the map is seen there (the depth picture) and lays an even tone over it, as strong as the map of the seen says. Towards the horizon it
// takes on the horizon's colour. Numbers from scripts/sea_fog.gd (data/unknown_sea.json).
render_mode unshaded, blend_mix, depth_draw_never, depth_test_disabled, cull_disabled, shadows_disabled, fog_disabled;
#include "res://shaders/sea_fog.gdshaderinc"

uniform sampler2D depth_tex : hint_depth_texture, repeat_disable, filter_nearest;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec3 tone = vec3(0.25);
uniform vec3 horizon = vec3(0.5);
uniform float far = 2400.0;
uniform float haze = 0.35;
uniform float grain = 0.05;
uniform vec4 size = vec4(420.0, 97.0, 13.0, 150.0);      // metres of the two copies of the grain; how far the edge swings, and how long such a swing is

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

void fragment() {
	float depth = texture(depth_tex, SCREEN_UV).r;
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, max(depth, 1e-7), 1.0);
	vec3 from = INV_VIEW_MATRIX[3].xyz;
	vec3 way = mat3(INV_VIEW_MATRIX) * (v.xyz / v.w);
	vec3 p = from + way;                                   // what is seen there
	bool sky = depth <= 0.0;
	if (sky && way.y >= 0.0) {
		discard;
	}
	// where the line of sight meets the sea: the tone hangs on that spot alone, so nothing that stands in the unknown shows its shape
	float down = way.y < -1e-6 * length(way) ? from.y / -way.y : 1e6;
	vec3 s = from + way * min(down, 1e6);
	if (p.y < 0.0 || sky) {
		p = s;
	}
	vec2 bent = (textureLod(noise_tex, p.xz / size.w, 4.5).rg - 0.48) * 6.0 * size.z;      // (the picture's coarse shapes only: a calm line, not a torn one)
	float c = fog_at(p.xz + bent);
	if (c < 0.004) {
		discard;
	}
	float a = texture(noise_tex, s.xz / size.x, 2.0).r - 0.48;
	float b = texture(noise_tex, s.zx / size.y, 2.0).g - 0.48;
	vec3 t = tone * (1.0 + (a * 0.65 + b * 0.35) * 6.0 * grain);
	ALBEDO = mix(t, horizon, haze * (1.0 - exp(-length(s - from) / far)));
	ALPHA = c;
}
