// Painted timber for the kit's shutters and doors (v1.14).
// The paint colour comes from the house; a CC0 painted-wood texture gives brush marks, knots and
// board lines; where the paint has worn through, bare weathered planks show. Wear starts on the
// edges (the kit pieces flag their chamfered edges in the vertex colour's alpha) and low down,
// where rain and sun get at the wood first. The pieces have no UVs: the texture is laid on in the
// piece's own space, so it stays put when a bay is stretched, and each window gets its own patch.
shader_type spatial;

uniform vec3 paint : source_color = vec3(0.2, 0.4, 0.25);
uniform float wear : hint_range(0.0, 1.0) = 0.25;      // 0 fresh paint .. 1 mostly bare
uniform float fade : hint_range(0.0, 1.0) = 0.0;       // chalky, sun-bleached paint
uniform float rough = 0.65;
uniform sampler2D paint_tex : source_color, repeat_enable, filter_linear_mipmap;   // PaintedWood009A
uniform sampler2D bare_tex : source_color, repeat_enable, filter_linear_mipmap;    // Planks012
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;

varying vec3 opos;
varying vec3 onrm;
varying vec2 seed;

void vertex() {
	opos = VERTEX;
	onrm = NORMAL;
	vec3 origin = MODEL_MATRIX[3].xyz;
	seed = fract(vec2(origin.x * 0.731 + origin.y * 0.377, origin.z * 0.613 + origin.y * 0.193)) * 9.0;
}

void fragment() {
	vec3 an = abs(onrm);
	// boards run up and down: u across the leaf, v along the grain
	vec2 uv = an.z >= max(an.x, an.y) ? opos.xy : (an.x > an.y ? opos.zy : vec2(opos.x, opos.z * 3.0));
	uv += seed;
	vec3 pt = texture(paint_tex, vec2(uv.y * 0.45, uv.x * 0.9)).rgb;
	float detail = clamp(dot(pt, vec3(0.3, 0.59, 0.11)) / 0.40, 0.55, 1.35);
	vec3 bare = texture(bare_tex, vec2(uv.y * 0.6, uv.x * 1.4)).rgb;
	bare = mix(bare, vec3(dot(bare, vec3(0.333))), 0.55) * 1.55;                    // silvered by the weather
	float streak = texture(noise_tex, vec2(uv.x * 1.9, uv.y * 0.22)).r;             // long runs down the grain
	float blotch = texture(noise_tex, uv * 0.9 + vec2(0.37, 0.11)).g;
	float edge = 1.0 - COLOR.a;
	float low = smoothstep(1.2, 0.0, opos.y);                                       // more wear near the bottom of a leaf
	float n = streak * 0.55 + blotch * 0.45;
	float w = wear * (0.75 + 0.5 * low) + edge * wear * 0.9;
	float chip = smoothstep(1.0 - w * 0.9, 1.0 - w * 0.9 + 0.07, n + edge * 0.18);
	vec3 col = paint * mix(1.0, detail, 0.55);
	col = mix(col, mix(vec3(dot(col, vec3(0.333))), vec3(0.8, 0.8, 0.76), 0.25), fade * (0.6 + 0.4 * blotch));
	col = mix(col, bare, chip);
	ALBEDO = col * COLOR.rgb;
	ROUGHNESS = mix(rough, 0.95, max(chip, fade * 0.5));
	SPECULAR = 0.3;
}
