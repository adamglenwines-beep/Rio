shader_type spatial;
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

varying vec3 wpos;
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float vn(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0)), f.x), f.y); }

void fragment() {
	vec2 t = vec2(UV.x / tile_w, UV.y / tile_l);
	vec2 id = floor(t);
	vec2 f = fract(t);
	float r = hash(id);
	vec3 col = mix(tile_a, tile_b, smoothstep(0.2, 0.9, r));
	col = mix(col, tile_c, step(0.82, hash(id + 7.3)) * 0.8);
	float big = vn(wpos.xz * 0.16 + 3.0);                 // some roofs older and browner, some newer
	float mid = vn(wpos.xz * 0.8 + 11.0);
	col = mix(col, col * vec3(0.52, 0.60, 0.72), smoothstep(0.30, 0.70, big) * 0.9);
	col = mix(col, vec3(0.20, 0.145, 0.095), smoothstep(0.50, 0.85, mid) * 0.5);   // lichen and soot
	col = mix(col, col * vec3(1.15, 1.12, 1.05), step(0.9, hash(id + 2.1)) * 0.6);
	col = mix(vec3(dot(col, vec3(0.3, 0.59, 0.11))), col, 0.86) * 0.80;
	// round barrel: bright crown, dark channel between tiles
	float crown = sin(f.x * PI);
	col *= mix(mix(0.50, 1.10, pow(crown, 0.6)), mix(0.72, 1.0, smoothstep(0.0, 0.06, f.x)), flat_tiles);
	f.x = fract(t.x + 0.5 * mod(id.y, 2.0) * flat_tiles);
	// each row overlaps the one below: thin shadow line at the lower edge
	col *= mix(0.62, 1.0, smoothstep(0.0, 0.14, f.y));
	col *= mix(1.0, 1.06, smoothstep(0.75, 1.0, f.y));
	ALBEDO = col;
	ROUGHNESS = 0.85;
	SPECULAR = 0.2;
}
