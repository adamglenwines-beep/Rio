shader_type spatial;
// Open ground of the path-drawing test field: dry grass and bare earth, mottled with noise.
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
// Hillside (v1.23): a top-down map of ground that has been dug out (back yards cut into the
// hill); the ground is not drawn there.
uniform sampler2D cut_tex : filter_linear, repeat_disable, hint_default_black;
uniform float cut_half = 140.0;
// The valley (v1.30): with relief = 1, steep ground turns to rock, the shore to sand and
// shingle, and the wild slopes get dark scrub.
uniform float relief = 0.0;
// Ground textures (numbers: data/ground.json). Three CC0 sets from the library: stony scrub
// where the ground is green, dry stony earth where it is dry, red-brown soil on the worked
// terraces. Each keeps the colour the ground already had here and adds its own stones, grit
// and some of its own hue. tex_amount = 0 gives the old painted ground back.
uniform sampler2D scrub_tex : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D scrub_nrm : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D dry_tex : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D dry_nrm : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D soil_tex : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D soil_nrm : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform float tex_amount = 1.0;
uniform float tile_near = 4.0;       // metres one copy of a texture covers, close up
uniform float tile_far = 23.0;       // and from far off, turned, so repeats do not line up
uniform float far_from = 20.0;       // the far copy starts to take over at this distance (m)
uniform float far_to = 90.0;
uniform float own_hue = 0.45;        // how much of the texture's own colour shows
uniform float contrast = 1.0;        // strength of the stones and grit
uniform float bump = 0.7;            // strength of the surface relief in the light
varying vec3 wn;
varying vec3 wp;
varying float tilled;     // farm terraces (v1.31): 1 on the level strips

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	tilled = COLOR.r * (1.0 - COLOR.g);
}

void fragment() {
	if (texture(cut_tex, wp.xz / (2.0 * cut_half) + 0.5).r > 0.5) {
		discard;
	}
	float n1 = texture(noise_tex, wp.xz * 0.011).r;
	float n2 = texture(noise_tex, wp.xz * 0.09 + vec2(0.37, 0.11)).r;
	float n3 = texture(noise_tex, wp.xz * 0.8).r;
	vec3 grass = vec3(0.30, 0.34, 0.17);
	vec3 dry = vec3(0.47, 0.42, 0.26);
	vec3 earth = vec3(0.40, 0.31, 0.21);
	vec3 c = mix(grass, dry, smoothstep(0.35, 0.65, n1));
	c = mix(c, earth, smoothstep(0.55, 0.8, n2) * 0.6);
	// ---- textures: which set, two sizes blended by distance
	float dist = length(CAMERA_POSITION_WORLD - wp);
	float far = smoothstep(far_from, far_to, dist);
	vec2 uv_n = wp.xz / tile_near;
	vec2 uv_f = mat2(vec2(0.819, 0.574), vec2(-0.574, 0.819)) * wp.xz / tile_far + vec2(0.31, 0.57);
	float w_dry = clamp(smoothstep(0.35, 0.65, n1) + smoothstep(0.55, 0.8, n2) * 0.6, 0.0, 1.0);
	float w_soil = relief > 0.0 ? tilled : 0.0;
	// each set's average colour, read from its smallest mip level, so the textures only add
	// their variation and the ground keeps the overall brightness it had
	vec3 scrub_mean = textureLod(scrub_tex, uv_n, 20.0).rgb;
	vec3 dry_mean = textureLod(dry_tex, uv_n, 20.0).rgb;
	vec3 soil_mean = textureLod(soil_tex, uv_n, 20.0).rgb;
	vec3 t_scrub = mix(texture(scrub_tex, uv_n).rgb, texture(scrub_tex, uv_f).rgb, far * 0.75) / scrub_mean;
	vec3 t_dry = mix(texture(dry_tex, uv_n).rgb, texture(dry_tex, uv_f).rgb, far * 0.75) / dry_mean;
	vec3 t_soil = mix(texture(soil_tex, uv_n).rgb, texture(soil_tex, uv_f).rgb, far * 0.75) / soil_mean;
	vec3 rel = mix(mix(t_scrub, t_dry, w_dry), t_soil, w_soil);          // 1 = the set's average
	vec3 own = mix(mix(scrub_mean, dry_mean, w_dry), soil_mean, w_soil);
	vec3 nm = mix(mix(texture(scrub_nrm, uv_n).rgb, texture(dry_nrm, uv_n).rgb, w_dry), texture(soil_nrm, uv_n).rgb, w_soil) * 2.0 - 1.0;
	float ground_w = 1.0;       // how much of this spot is still open ground (not rock, sand or bushes)
	c *= mix(0.82 + 0.36 * n3, 0.92 + 0.16 * n3, tex_amount);
	if (relief > 0.0) {
		float steep = 1.0 - normalize(wn).y;
		float scrub = smoothstep(0.52, 0.7, texture(noise_tex, wp.xz * 0.031 + vec2(0.5, 0.2)).r);
		c = mix(c, vec3(0.15, 0.23, 0.12) * (0.8 + 0.4 * n3), relief * scrub * 0.8 * (1.0 - tilled));
		// worked terraces: paler tilled earth with rows of low green
		vec3 soil = vec3(0.50, 0.41, 0.28) * (0.8 + 0.4 * n3);
		float bush = smoothstep(0.55, 0.7, texture(noise_tex, wp.xz * 0.21 + vec2(0.13, 0.71)).r);
		float rows = smoothstep(0.42, 0.52, texture(noise_tex, wp.xz * 0.21 + vec2(0.13, 0.71)).r);
		c = mix(c, mix(soil, vec3(0.25, 0.38, 0.14) * (0.75 + 0.5 * n3), max(bush, rows * 0.8)), tilled * 0.9);
		ground_w *= 1.0 - 0.6 * max(bush, rows * 0.8) * tilled;
		ground_w *= 1.0 - 0.5 * relief * scrub * (1.0 - tilled);
		// rock: looked up from the side it faces, so cliff faces are not smeared; uneven beds
		vec3 an = abs(normalize(wn));
		float sidex = an.x / (an.x + an.z + 0.0001);
		float beds = mix(texture(noise_tex, wp.xy * vec2(0.035, 0.19)).r, texture(noise_tex, wp.zy * vec2(0.035, 0.19)).r, sidex);
		float grain = mix(texture(noise_tex, wp.xy * 0.45).r, texture(noise_tex, wp.zy * 0.45).r, sidex);
		vec3 rock = mix(vec3(0.57, 0.51, 0.43), vec3(0.37, 0.33, 0.30), smoothstep(0.35, 0.65, beds));
		rock *= (0.78 + 0.44 * grain);
		// the textured ground goes on before rock and sand, which keep their painted look
		vec3 tg = mix(c * mix(vec3(1.0), rel, contrast), own * rel * (dot(c, vec3(0.3, 0.55, 0.15)) / dot(own, vec3(0.3, 0.55, 0.15))), own_hue);
		c = mix(c, tg, tex_amount * ground_w);
		ground_w *= 1.0 - relief * smoothstep(0.13, 0.26, steep);
		ground_w *= 1.0 - relief * smoothstep(1.3, 0.4, wp.y);
		c = mix(c, rock, relief * smoothstep(0.13, 0.26, steep));
		vec3 sand = vec3(0.70, 0.64, 0.52) * (0.85 + 0.3 * n3);
		c = mix(c, sand, relief * smoothstep(1.3, 0.4, wp.y));
		c = mix(c, c * 0.55, relief * smoothstep(0.25, -0.3, wp.y));
	} else {
		vec3 tg = mix(c * mix(vec3(1.0), rel, contrast), own * rel * (dot(c, vec3(0.3, 0.55, 0.15)) / dot(own, vec3(0.3, 0.55, 0.15))), own_hue);
		c = mix(c, tg, tex_amount);
	}
	// surface relief from the normal maps, on ground that faces up; fades with distance
	vec3 n = normalize(wn);
	float bw = bump * tex_amount * ground_w * (1.0 - far) * smoothstep(0.6, 0.9, n.y);
	n = normalize(n + vec3(nm.x, 0.0, -nm.y) * bw);
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	ALBEDO = c;
	ROUGHNESS = 0.96;
}
