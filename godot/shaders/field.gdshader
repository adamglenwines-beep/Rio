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
	c *= 0.82 + 0.36 * n3;
	if (relief > 0.0) {
		float steep = 1.0 - normalize(wn).y;
		float scrub = smoothstep(0.52, 0.7, texture(noise_tex, wp.xz * 0.031 + vec2(0.5, 0.2)).r);
		c = mix(c, vec3(0.15, 0.23, 0.12) * (0.8 + 0.4 * n3), relief * scrub * 0.8 * (1.0 - tilled));
		// worked terraces: paler tilled earth with rows of low green
		vec3 soil = vec3(0.50, 0.41, 0.28) * (0.8 + 0.4 * n3);
		float bush = smoothstep(0.55, 0.7, texture(noise_tex, wp.xz * 0.21 + vec2(0.13, 0.71)).r);
		float rows = smoothstep(0.42, 0.52, texture(noise_tex, wp.xz * 0.21 + vec2(0.13, 0.71)).r);
		c = mix(c, mix(soil, vec3(0.25, 0.38, 0.14) * (0.75 + 0.5 * n3), max(bush, rows * 0.8)), tilled * 0.9);
		// rock: looked up from the side it faces, so cliff faces are not smeared; uneven beds
		vec3 an = abs(normalize(wn));
		float sidex = an.x / (an.x + an.z + 0.0001);
		float beds = mix(texture(noise_tex, wp.xy * vec2(0.035, 0.19)).r, texture(noise_tex, wp.zy * vec2(0.035, 0.19)).r, sidex);
		float grain = mix(texture(noise_tex, wp.xy * 0.45).r, texture(noise_tex, wp.zy * 0.45).r, sidex);
		vec3 rock = mix(vec3(0.57, 0.51, 0.43), vec3(0.37, 0.33, 0.30), smoothstep(0.35, 0.65, beds));
		rock *= (0.78 + 0.44 * grain);
		c = mix(c, rock, relief * smoothstep(0.13, 0.26, steep));
		vec3 sand = vec3(0.70, 0.64, 0.52) * (0.85 + 0.3 * n3);
		c = mix(c, sand, relief * smoothstep(1.3, 0.4, wp.y));
		c = mix(c, c * 0.55, relief * smoothstep(0.25, -0.3, wp.y));
	}
	ALBEDO = c;
	ROUGHNESS = 0.96;
}
