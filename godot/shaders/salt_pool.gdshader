shader_type spatial;
// O14 (28 Dec 2026): the pools of the salt pans, one opaque sheet for a whole work: shallow water, pale bed or white salt, by the time of the year
// (scripts/salt_look.gd). COLOR: r = the pool's own number, g = 1 where the salt is raked, b = 1 nearest the sea. UV.x = metres to the wall.
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform float water = 1.0;                                  // 0 dry, 1 full
uniform float salt = 0.0;                                   // how much of them is white
uniform vec3 bed : source_color = vec3(0.62, 0.54, 0.41);
uniform vec3 clear_ : source_color = vec3(0.25, 0.46, 0.47);
uniform vec3 deep : source_color = vec3(0.16, 0.33, 0.37);
uniform vec3 brine : source_color = vec3(0.78, 0.52, 0.45);
uniform vec3 white : source_color = vec3(0.90, 0.90, 0.88);
varying vec3 wp;

void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

void fragment() {
	float a = texture(noise_tex, wp.xz * 0.09).r;
	float b = texture(noise_tex, wp.zx * 0.41 + COLOR.r).g;
	float c = texture(noise_tex, wp.xz * 1.7).r;
	float own = COLOR.r;
	float raked = COLOR.g;
	// each pool is a little ahead of the year or behind it; those near the sea hold water longest, those that are raked dry first
	float w = clamp(water * 1.15 + (own - 0.5) * 0.35 * (1.0 - abs(water * 2.0 - 1.0)) + (COLOR.b - 0.4) * 0.45 * salt - raked * 0.25 * salt, 0.0, 1.0);
	float s = clamp(salt * (0.45 + 0.75 * raked) + (own - 0.5) * 0.3 * salt, 0.0, 1.0);
	float edge = UV.x + (b - 0.5) * 0.9;
	// the bed: earth and stone, darker where it is wet
	vec3 floor_ = bed * (0.82 + 0.36 * a) * (0.9 + 0.2 * c) * mix(1.05, 0.72, clamp(w * 2.0, 0.0, 1.0));
	// the water: thin at the walls, the salt in it turns it from green blue to rose
	float cover = smoothstep(0.0, 0.25, w * 1.1 - 0.12 - (1.0 - smoothstep(0.0, 0.8, edge)) * 0.35 * (1.0 - w));
	vec3 col = mix(clear_, deep, smoothstep(0.3, 1.0, w) * (0.45 + 0.5 * own));
	col = mix(col, brine, salt * smoothstep(0.2, 0.75, own * 0.7 + raked * 0.35) * 0.85);
	col = mix(col, floor_, 0.35 * (1.0 - w));
	vec3 all = mix(floor_, col, cover);
	// the salt: a crust that begins at the walls and closes over the middle
	float crust = smoothstep(0.0, 0.16, s * 1.25 - 0.18 - 0.55 * smoothstep(0.1, 1.7, edge) * (1.0 - s) - b * 0.4 * (1.0 - s * 0.6));
	float veil = smoothstep(0.35, 1.0, s) * 0.5;               // what lies under the last of the water
	all = mix(all, white * vec3(1.0, 0.95, 0.93), veil * cover * (0.4 + 0.6 * a));
	all = mix(all, white * (0.86 + 0.16 * c) * (0.94 + 0.1 * a), crust);
	float wet = cover * (1.0 - crust);
	ALBEDO = all;
	vec2 r = vec2(b, texture(noise_tex, wp.zx * 0.41 + 0.5).g) - 0.5;
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(vec3(r.x, 1.0, r.y) * vec3(mix(0.35, 0.012, wet), 1.0, mix(0.35, 0.012, wet))), 0.0)).xyz);
	ROUGHNESS = mix(mix(0.95, 0.7, crust), 0.07, wet);
	SPECULAR = mix(0.3, 0.55, wet);
}
