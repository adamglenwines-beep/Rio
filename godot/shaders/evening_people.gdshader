shader_type spatial;
render_mode cull_disabled;
// FEAST2: somebody who stands, turns, bends down or sits on the evening of lights on the water (scripts/feast_folk.gd). The mesh is the standing figure of kit/people/people.res; where its corners are in each
// posture is in `places` and `turns` (kit/people/evening.res). The instance's colour says from which posture (r) to which (g) and how far (b) it is; INSTANCE_CUSTOM.rgb picks the clothes, as in people.gdshader.

uniform sampler2D colour : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D bumps : hint_normal, filter_linear_mipmap_anisotropic;
uniform bool woman = false;
uniform sampler2D places : filter_nearest, repeat_disable;
uniform sampler2D turns : filter_nearest, repeat_disable;
uniform int rows = 1;
varying flat vec3 pick;
uniform vec3 flame : source_color = vec3(1.0, 0.58, 0.22);
varying float warm;      // what the small lights on the water before them, or a lantern beside them, leave on this side of them (COLOR.a says how much; no lamp, only this)

#include "res://shaders/clothes.gdshaderinc"

void vertex() {
	pick = INSTANCE_CUSTOM.rgb;
	int a = int(COLOR.r + 0.5) * rows;
	int b = int(COLOR.g + 0.5) * rows;
	float on = COLOR.b;
	ivec2 at = ivec2(VERTEX_ID % 128, VERTEX_ID / 128);
	VERTEX = mix(texelFetch(places, at + ivec2(0, a), 0).xyz, texelFetch(places, at + ivec2(0, b), 0).xyz, on);
	NORMAL = normalize(mix(texelFetch(turns, at + ivec2(0, a * 2), 0).xyz, texelFetch(turns, at + ivec2(0, b * 2), 0).xyz, on) * 2.0 - 1.0);
	TANGENT = normalize(mix(texelFetch(turns, at + ivec2(0, a * 2 + rows), 0).xyz, texelFetch(turns, at + ivec2(0, b * 2 + rows), 0).xyz, on) * 2.0 - 1.0);
	warm = COLOR.a * smoothstep(-0.25, 1.0, dot(NORMAL, vec3(0.0, -0.29, 0.957)));
}

void fragment() {
	vec4 t = texture(colour, UV);
	ALBEDO = clothed(t.rgb, int(UV2.x + 0.5), pick, woman);
	EMISSION = ALBEDO * flame * warm;
	ROUGHNESS = t.a;
	SPECULAR = 0.25;
	NORMAL_MAP = texture(bumps, UV).rgb;
	NORMAL_MAP_DEPTH = 1.0;
}
