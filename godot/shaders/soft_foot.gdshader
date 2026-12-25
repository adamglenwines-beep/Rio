shader_type spatial;
render_mode blend_mul, unshaded, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled, skip_vertex_transform;
// V10 (25 Dec 2026): dirt splashed on the foot of a painted house's wall, and the soil on the ground along it (scripts/soft_foot.gd).
// It is multiplied with what is there and only darkens it: the wall's own light, shade and stains show through, by day and by lamplight,
// and it costs no light of its own. Numbers: data/soft_foot.json.
// UV.x = metres along the wall; UV.y = on the wall: metres above the ground; on the ground: 0 at the wall to 1 at the outer edge.
// UV2.x = 1 on the wall, 0 on the ground; UV2.y = on the wall: metres above the floor of the house; on the ground: metres to the outer edge.
// COLOR.r = how much (0 to 1), COLOR.g = 1 where the wall is stone up to its low stone foot's top.

uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec3 plaster = vec3(0.6, 0.49, 0.36);
uniform vec3 moss = vec3(0.55, 0.6, 0.38);
uniform vec3 stone = vec3(0.62, 0.56, 0.44);
uniform vec3 line_col = vec3(0.4, 0.33, 0.24);
uniform vec3 soil = vec3(0.5, 0.41, 0.29);
uniform vec4 k = vec4(0.62, 0.07, 0.95, 0.95);      // how high, the dark line's reach, strength on the wall, on the ground
uniform vec2 far = vec2(150.0, 240.0);              // fainter from, gone at
varying vec3 wp;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 v = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float d = length(v);
	VERTEX = v * (1.0 - clamp(0.02 + d * 0.0016, 0.0, 0.16) / max(d, 0.5));      // a little nearer to the camera than what it lies on
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	float on_wall = step(0.5, UV2.x);
	vec2 p = mix(wp.xz, vec2(wp.x + wp.z * 0.71, wp.y * 1.3 + 3.7), on_wall);
	float a = texture(noise_tex, p * 0.11 + vec2(0.23, 0.61)).r;
	float b = texture(noise_tex, p * 0.52 + vec2(0.4, 0.2)).g;
	float c = texture(noise_tex, p * 2.3 + vec2(0.1, 0.8)).b;
	float much = clamp(COLOR.r, 0.0, 1.0);
	float some = smoothstep(0.0, 0.3, much);                          // (comes in softly beside a door)
	float rough = clamp(a * 0.75 + b * 0.55 - 0.18, 0.0, 1.0);       // where there is more of it, and where less
	vec3 col;
	float al;
	float ln;
	if (on_wall > 0.5) {
		float h = max(UV.y, 0.0);
		float top = k.x * mix(0.14, 1.0, rough * rough) * mix(0.6, 1.0, much);      // how far up it reaches here
		float edge = (top - h) / top + (c - 0.5) * 0.75;
		al = smoothstep(-0.05, 0.12, edge) * 0.35 + smoothstep(0.0, 0.85, edge) * 0.65;
		al = max(al, smoothstep(0.62, 0.68, c * 0.7 + b * 0.3) * smoothstep(top * 2.0, top * 0.6, h) * 0.6);      // single splashes above it
		vec3 pc = mix(plaster, moss, smoothstep(0.50, 0.60, a * 0.45 + b * 0.55) * 0.85);
		float st = max(step(UV2.y, 0.0), COLOR.g * step(UV2.y, 0.64));
		col = mix(pc, mix(stone, moss, smoothstep(0.48, 0.60, b) * 0.7), st) * mix(0.86, 1.08, c);
		al *= k.z;
		ln = 1.0 - smoothstep(0.0, k.y * mix(0.5, 2.0, c), h);
	} else {
		float edge = mix(0.3, 1.0, rough);
		float f = (edge - UV.y) / edge + (c - 0.5) * 0.7;
		al = smoothstep(-0.05, 0.15, f) * 0.35 + smoothstep(0.0, 0.7, f) * 0.65;
		al *= smoothstep(1.0, 0.8, UV.y);
		col = mix(soil, soil * vec3(0.9, 1.08, 0.85), smoothstep(0.5, 0.62, b)) * mix(0.85, 1.1, c);
		al *= k.w;
		ln = 1.0 - smoothstep(0.0, k.y * mix(0.6, 2.8, c), UV.y * UV2.y);
	}
	al *= mix(0.65, 1.0, much) * some;
	al = clamp(al, 0.0, 1.0);
	float d = 1.0 - smoothstep(far.x, far.y, length(VERTEX));
	vec3 m = mix(vec3(1.0), col, al * d);
	m *= mix(vec3(1.0), line_col, ln * mix(0.35, 1.0, smoothstep(0.3, 0.6, b)) * some * d);
	ALBEDO = m;
}
