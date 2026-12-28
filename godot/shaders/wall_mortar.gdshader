shader_type spatial;
render_mode cull_disabled;
#include "res://shaders/first_pass.gdshaderinc"
// S1 (stone and quay run): what lies between the stones of a wall (scripts/stone_wall.gd): sandy mortar and earth, uneven,
// darker toward its depth. From far_from to far_to metres away the same sheet turns into a picture of the wall's stones,
// rows and joints in the wall's own colours, because the separate stones are not drawn that far off.
// UV = metres along the wall, metres below its top. COLOR = the stones' colour. All numbers: data/piazza_look.json fit.

uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec3 sand : source_color = vec3(0.62, 0.53, 0.40);
uniform vec3 earth : source_color = vec3(0.40, 0.31, 0.22);
uniform float town = 0.3;
uniform float shade = 0.6;
uniform float bump = 0.6;
uniform float far_light = 0.9;
uniform float joint = 0.022;
uniform float joint_dark = 0.55;
uniform float course = 0.23;
uniform float len = 0.5;
uniform float cap_len = 0.7;
uniform float vary = 0.2;
uniform float warm = 0.06;
uniform float odd_share = 0.1;
uniform float odd_dark = 0.72;
uniform float far_from = 60.0;
uniform float far_to = 95.0;
uniform float cap = 0.0;

varying vec3 wp;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	COLOR.rgb = pow(COLOR.rgb, vec3(2.2));
}

float h1(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	if (!FIRST_PASS) {                        // HI1: in the first of the two paintings the plain direction of the shape is enough
	float dist = length(wp - CAMERA_POSITION_WORLD);
	float far = smoothstep(far_from, far_to, dist);
	vec2 q = vec2(UV.x + wp.y * 0.13, wp.y + UV.y * 0.31);
	float n1 = texture(noise_tex, q * 0.31).r;
	float n2 = texture(noise_tex, q * 1.7 + vec2(0.3, 0.7)).g;
	vec3 c = mix(earth, sand, smoothstep(0.3, 0.7, n1 * 0.6 + n2 * 0.4));
	c = mix(c, c * COLOR.rgb / max(0.05, dot(COLOR.rgb, vec3(0.333))), town) * mix(0.8, 1.15, n2) * shade;
	if (far > 0.0) {
		float row = cap > 0.5 ? 0.0 : floor(UV.y / course);
		float l = cap > 0.5 ? cap_len : len;
		float u = UV.x / l + h1(vec2(row, 3.0)) * 7.0;
		float cell = floor(u);
		float cut = (h1(vec2(cell, row + 9.0)) - 0.5) * 0.5;      // stones of different lengths
		if (fract(u) < cut) { cell -= 1.0; }
		vec2 id = vec2(cell, row);
		float v = 1.0 + (h1(id) - 0.5) * 2.0 * vary;
		if (h1(id + 17.0) < odd_share) { v *= odd_dark; }
		float w = (h1(id + 5.0) - 0.5) * 2.0 * warm;
		vec3 st = COLOR.rgb * v * vec3(1.0 + w, 1.0, 1.0 - w) * far_light * mix(0.85, 1.12, n2);
		float jx = abs(fract(u) - max(cut, 0.0)) * l;
		float jy = cap > 0.5 ? 1.0 : min(fract(UV.y / course), 1.0 - fract(UV.y / course)) * course;
		float px = max(fwidth(UV.x), fwidth(UV.y));
		float jw = joint + px;
		float line = (1.0 - smoothstep(joint * 0.4, jw, min(jx, jy))) * clamp(joint * 1.6 / max(px, 0.001), 0.25, 1.0);
		st *= mix(1.0, joint_dark, line);
		c = mix(c, st, far);
	}
	ALBEDO = c;
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4((n2 - 0.5) * bump, (n1 - 0.5) * bump, (n2 - n1) * bump, 0.0)).xyz * (1.0 - far));
	ROUGHNESS = 0.96;
	SPECULAR = 0.15;
	}
}
