shader_type spatial;
#include "res://shaders/rain_wet.gdshaderinc"
// Stylised terracotta barrel tiles drawn from UVs (u along the eave, v up the slope, metres).

uniform vec3 tile_a : source_color = vec3(0.80, 0.40, 0.25);
uniform vec3 tile_b : source_color = vec3(0.90, 0.52, 0.31);
uniform vec3 tile_c : source_color = vec3(0.68, 0.33, 0.22);
uniform float tile_w = 0.30;
uniform float tile_l = 0.46;
uniform float flat_tiles = 0.0;   // 1 = flat slates instead of round barrel tiles

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	vec2 t = vec2(UV.x / tile_w, UV.y / tile_l);
	vec2 id = floor(t);
	vec2 f = fract(t);
	float r = hash(id);
	vec3 col = mix(tile_a, tile_b, smoothstep(0.2, 0.9, r));
	col = mix(col, tile_c, step(0.82, hash(id + 7.3)) * 0.8);
	// round barrel: bright crown, dark channel between tiles
	float crown = sin(f.x * PI);
	col *= mix(mix(0.50, 1.10, pow(crown, 0.6)), mix(0.72, 1.0, smoothstep(0.0, 0.06, f.x)), flat_tiles);
	f.x = fract(t.x + 0.5 * mod(id.y, 2.0) * flat_tiles);
	// each row overlaps the one below: thin shadow line at the lower edge
	col *= mix(0.62, 1.0, smoothstep(0.0, 0.14, f.y));
	col *= mix(1.0, 1.06, smoothstep(0.75, 1.0, f.y));
	ALBEDO = rained_on(col, (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y);
	ROUGHNESS = 0.85;
	SPECULAR = 0.2;
}
