shader_type spatial;
#include "res://shaders/first_pass.gdshaderinc"
// C2 (stone and quay run): the skin of broken rock (tools/bake_cliffs.gd, scripts/cliffs.gd). COLOR.r = how open this place is
// (0 deep in a crack), COLOR.g = the block's own tone, COLOR.b = how much it is rock (0 at its edge, where it is under the ground).
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
#include "res://shaders/isles.gdshaderinc"
#include "res://shaders/cliff_rock.gdshaderinc"
uniform sampler2D wear_tex : filter_linear, repeat_disable, hint_default_black;
uniform vec4 wear_rect = vec4(-140.0, -140.0, 0.0035714286, 0.0035714286);
uniform sampler2D cut_tex : filter_linear, repeat_disable, hint_default_black;
uniform vec4 cut_rect = vec4(-140.0, -140.0, 0.0035714286, 0.0035714286);
uniform vec3 cliff_grass = vec3(0.30, 0.29, 0.13);
uniform float grass_from = 0.8;
uniform float facet = 0.55;
uniform float wet_height = 0.0;
uniform float wet_dark = 0.66;
uniform float far_from = 20.0;
uniform float far_to = 90.0;
uniform float rock_fill_other = 0.0;      // as on the ground: own light on the other islands' cliffs
varying vec3 wp;
varying vec3 wn;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	// where people have trodden or built, the rock sinks out of the way
	vec3 spot = isle_spot(wp.xz);
	float worn = textureLod(wear_tex, (spot.xy - wear_rect.xy) * wear_rect.zw, 0.0).r * spot.z;
	float cut = textureLod(cut_tex, (spot.xy - cut_rect.xy) * cut_rect.zw, 0.0).r * spot.z;
	VERTEX.y -= 7.0 * max(smoothstep(0.12, 0.4, worn), step(0.05, cut));
}

void fragment() {
	if (!FIRST_PASS) {                        // HI1: in the first of the two paintings the plain direction of the shape is enough
	float far = smoothstep(far_from, far_to, length(CAMERA_POSITION_WORLD - wp));
	vec3 flat_n = normalize((INV_VIEW_MATRIX * vec4(cross(dFdx(VERTEX), dFdy(VERTEX)), 0.0)).xyz);
	vec3 n = normalize(wn);
	if (dot(flat_n, n) < 0.0) {
		flat_n = -flat_n;
	}
	float level = n.y * 0.65 + flat_n.y * 0.35;
	n = normalize(mix(n, flat_n, facet * mix(0.55, 1.0, far)));
	vec3 bend;
	vec3 c = cliff_rock(noise_tex, wp, n, COLOR.g, far, bend);
	float open = COLOR.r;
	c *= mix(1.0, mix(0.22, 1.0, smoothstep(0.0, 0.9, open)), cliff_crack);
	float n3 = texture(noise_tex, wp.xz * 0.8).r;
	float n2 = texture(noise_tex, wp.xz * 0.12).r;
	float gr = smoothstep(grass_from - 0.05, grass_from + 0.07, level + (n2 - 0.5) * 0.25 + (n3 - 0.5) * 0.3) * smoothstep(1.5, 4.0, wp.y);
	gr = max(gr, (1.0 - smoothstep(0.1, 0.6, COLOR.b)) * smoothstep(1.5, 3.0, wp.y) * 0.7);
	c = mix(c, cliff_grass * (0.4 + 0.5 * n3 + 0.7 * n2) * mix(vec3(1.0), vec3(0.9, 1.0, 0.85), smoothstep(0.4, 0.6, n2)), gr);
	c = mix(c, c * 0.55, smoothstep(0.25, -0.3, wp.y));
	if (wet_height > 0.0) {
		c = mix(c, c * vec3(wet_dark * 0.96, wet_dark, wet_dark * 1.04), smoothstep(wet_height, wet_height * 0.35, wp.y));
	}
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(n + bend * (1.0 - gr)), 0.0)).xyz);
	ALBEDO = c;
	AO = mix(0.45, 1.0, open);
	AO_LIGHT_AFFECT = 0.4;
	ROUGHNESS = 0.96;
	SPECULAR = 0.2;
	if (isle_n > 0 && rock_fill_other > 0.0 && (abs(wp.x) >= isle_home || abs(wp.z) >= isle_home)) {
		EMISSION = c * rock_fill_other;
	}
	}
}
