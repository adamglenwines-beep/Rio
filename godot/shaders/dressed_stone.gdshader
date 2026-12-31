shader_type spatial;
#include "res://shaders/rain_wet.gdshaderinc"
#include "res://shaders/first_pass.gdshaderinc"
// H2 (stone and quay run): the worked stone of a Level 1 house: door and window surrounds, sills, string courses, cornices
// and corner stones. One colour (the wall's own, paler for trims), worn and a little uneven. With `course` above 0 each
// corner stone, that many metres high in its piece, has its own light and warmth. Numbers: data/level1_look.json trims.
uniform vec3 col : source_color = vec3(0.8, 0.72, 0.58);
uniform float vary = 0.05;
uniform float warm = 0.02;
uniform float course = 0.0;
uniform float grime = 0.35;
uniform float house_r = 0.5;
uniform sampler2D detail_tex : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;

varying vec3 wpos;
varying vec3 wnrm;
varying float ly;
varying flat vec3 piece;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize(mat3(MODEL_MATRIX) * NORMAL);
	ly = VERTEX.y;
	piece = MODEL_MATRIX[3].xyz;
}

void fragment() {
	if (!FIRST_PASS) {                        // HI1: in the first of the two paintings the plain direction of the shape is enough
	vec3 an = abs(wnrm);
	vec2 uv = an.y > 0.7 ? wpos.xz : vec2(wpos.x + wpos.z, wpos.y);
	vec3 n1 = texture(noise_tex, uv * 0.13 + vec2(0.17, 0.41)).rgb;
	vec3 n2 = texture(noise_tex, uv * 0.9 + vec2(0.63, 0.05)).rgb;
	float g = texture(detail_tex, uv * 0.6).g;
	vec3 n3 = texture(noise_tex, uv * 3.1 + vec2(0.3, 0.71)).rgb;
	vec3 c = col * mix(0.82, 1.10, g) * mix(0.84, 1.13, n2.r) * mix(0.86, 1.12, n3.g);
	if (course > 0.0) {
		float id = floor(ly / course + 0.0001) + piece.y * 3.7 + house_r * 31.0;
		float a = fract(sin(id * 12.9898) * 43758.5453);
		float b = fract(sin(id * 78.233) * 24634.6345);
		c *= 1.0 + (a - 0.5) * 2.0 * vary;
		c *= vec3(1.0 + (b - 0.5) * 2.0 * warm, 1.0, 1.0 - (b - 0.5) * 3.2 * warm);
	}
	// worn and stained, unevenly
	c *= mix(vec3(1.0), vec3(0.70, 0.67, 0.60), smoothstep(0.46, 0.68, n1.g * 0.6 + n2.b * 0.4) * grime);
	c = mix(c, c * vec3(1.06, 1.05, 1.02) + 0.01, smoothstep(0.5, 0.7, n1.b));
	ALBEDO = rained_on(c * COLOR.rgb, wnrm.y);
	ROUGHNESS = 0.92;
	SPECULAR = 0.2;
	vec3 b2 = texture(noise_tex, uv * 1.7).rgb;
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4((b2 - 0.5) * 0.4 + (n3 - 0.5) * 0.3, 0.0)).xyz);
	}
}
