shader_type spatial;
// O14 (28 Dec 2026): the pools of the salt pans, one opaque sheet for a whole work: shallow water, pale bed or white salt, by the time of the year
// (scripts/salt_look.gd). COLOR: r = the pool's own number, g = 1 where the salt is raked, b = 1 nearest the sea. UV.x = metres to the wall.
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform float water = 1.0;                                  // 0 dry, 1 full
uniform float salt = 0.0;                                   // how much of them is white
uniform vec3 bed : source_color = vec3(0.60, 0.53, 0.42);
uniform vec3 clear_ : source_color = vec3(0.36, 0.50, 0.47);
uniform vec3 deep : source_color = vec3(0.17, 0.31, 0.35);
uniform vec3 brine : source_color = vec3(0.74, 0.50, 0.43);
uniform vec3 white : source_color = vec3(0.89, 0.89, 0.87);
varying vec3 wp;

void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

void fragment() {
	float a = texture(noise_tex, wp.xz * 0.09).r;
	float b = texture(noise_tex, wp.zx * 0.41 + COLOR.r).g;
	float c = texture(noise_tex, wp.xz * 1.7).r;
	float d = texture(noise_tex, wp.xz * 0.23 + 0.3).r;
	float own = COLOR.r;
	float raked = COLOR.g;
	float edge = UV.x + (b - 0.5) * 0.7;
	// each pool is a little ahead of the year or behind it; those near the sea hold water longest, those that are raked dry first
	float mid = 1.0 - abs(water * 2.0 - 1.0);
	float w = clamp(water * 1.1 + (own - 0.5) * 0.35 * mid + (COLOR.b - 0.3) * 0.7 * salt * (1.0 - raked) - raked * 0.12 * salt, 0.0, 1.0);
	float s = clamp(salt * mix(0.42, 0.92, raked) + (own - 0.5) * 0.45 * salt, 0.0, 1.0);
	// the bed: earth and stone, darker where it is wet
	vec3 floor_ = bed * (0.80 + 0.36 * a) * (0.86 + 0.28 * c) * mix(1.08, 0.74, clamp(w * 2.0, 0.0, 1.0));
	// the water: thin at the walls, where the bed shows; the salt in it turns it from green blue to rose
	float cover = smoothstep(0.0, 0.25, w * 1.1 - 0.12 - (1.0 - smoothstep(0.0, 0.8, edge)) * 0.35 * (1.0 - w));
	float thick = smoothstep(0.0, 1.0, w) * (0.35 + 0.65 * own) * smoothstep(-0.1, 1.3, edge);
	vec3 col = mix(clear_ * (0.9 + 0.2 * d), deep, thick);
	col = mix(col, brine * (0.85 + 0.3 * d), salt * smoothstep(0.35, 0.8, own * 0.75 + raked * 0.35) * 0.9);
	col = mix(col, floor_, 0.12 + 0.4 * (1.0 - w) * (1.0 - smoothstep(0.0, 1.2, edge)));
	vec3 all = mix(floor_, col, cover);
	// the salt: a crust that begins at the walls and closes over the middle, thin and grey at its rim, drawn by the rakes where it is raked
	float grow = s * 1.35 - 0.22 - 0.62 * smoothstep(0.05, 1.8, UV.x) * (1.0 - s * 0.8) + (b - 0.5) * 0.34 + (c - 0.5) * 0.22;
	float crust = smoothstep(0.0, 0.30, grow);
	float lines = 0.5 + 0.5 * sin((wp.x * cos(own * 6.0) + wp.z * sin(own * 6.0)) * 21.0 + b * 5.0);
	vec3 snow = mix(white * vec3(0.93, 0.86, 0.83), white, smoothstep(0.15, 0.75, grow + (a - 0.5) * 0.5));
	snow *= (0.90 + 0.15 * c) * (1.0 - raked * 0.10 * lines * smoothstep(0.35, 0.65, d));
	all = mix(all, white * vec3(1.0, 0.92, 0.89), smoothstep(0.3, 1.0, s) * 0.45 * cover * (0.3 + 0.7 * a));   // what lies under the last of the water
	all = mix(all, snow, crust);
	float wet = cover * (1.0 - smoothstep(0.2, 0.8, crust));
	ALBEDO = all;
	vec2 r = vec2(b, texture(noise_tex, wp.zx * 0.41 + 0.5).g) - 0.5 + (vec2(c, texture(noise_tex, wp.zx * 1.7).g) - 0.5) * 0.8;
	float rough = mix(0.32, 0.010, wet);
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(vec3(r.x * rough, 1.0, r.y * rough)), 0.0)).xyz);
	ROUGHNESS = mix(mix(0.95, 0.72, crust), 0.06, wet);
	SPECULAR = mix(0.3, 0.6, wet);
}
