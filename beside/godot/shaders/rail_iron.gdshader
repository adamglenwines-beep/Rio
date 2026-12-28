shader_type spatial;
// X1 (25 Dec 2026): the wrought iron of the rails on outside stairs (scripts/door_steps_view.gd): a weathered grey, paler here and there, with
// rust in soft patches. Every bar is a copy of one box, so the patches are laid out in the world and run on from bar to bar.
// Colours: data/door_steps.json rail.
uniform vec3 iron : source_color = vec3(0.29, 0.288, 0.285);
uniform vec3 rust : source_color = vec3(0.47, 0.285, 0.17);
uniform vec3 pale : source_color = vec3(0.46, 0.465, 0.44);
uniform float metal = 0.05;                // (both of these mirror the blue sky: with more of them the rail looked navy in the shade)
uniform float shine = 0.12;
uniform vec3 in_shade = vec3(2.0, 1.68, 1.36);   // the iron is so much lighter and warmer where only the blue sky lights it, so that it stays a grey there; in the sun it is as given
varying vec3 wp;

float h3(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yxz + 33.33);
	return fract((p.x + p.y) * p.z);
}

float vn(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1, 0, 0)), f.x), mix(h3(i + vec3(0, 1, 0)), h3(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(h3(i + vec3(0, 0, 1)), h3(i + vec3(1, 0, 1)), f.x), mix(h3(i + vec3(0, 1, 1)), h3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float fine = vn(wp * 46.0);
	float r = smoothstep(0.52, 0.72, vn(wp * 3.1) * 0.55 + vn(wp * 11.0 + 7.0) * 0.35 + fine * 0.18);
	float p = smoothstep(0.55, 0.85, vn(wp * 8.0 + 31.0) * 0.7 + fine * 0.3) * (1.0 - r);
	vec3 c = mix(iron, pale, p * 0.55);
	c = mix(c, rust * mix(0.75, 1.2, fine), r * 0.85);
	ALBEDO = c * mix(0.85, 1.12, fine) * in_shade;
	METALLIC = mix(metal, 0.05, r);
	SPECULAR = shine;
	ROUGHNESS = mix(0.62, 0.92, max(r, p * 0.7));
}

// The sun and the lamps light the iron's own colour (in_shade taken out again); the sky's light, which does not come through here, the lighter one.
void light() {
	DIFFUSE_LIGHT += clamp(dot(NORMAL, LIGHT), 0.0, 1.0) * ATTENUATION * LIGHT_COLOR / PI / in_shade;
}
