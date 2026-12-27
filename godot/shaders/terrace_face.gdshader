shader_type spatial;
// The ground's own flat face behind a terrace wall. It is seen only in the corner where a lane, a house or a paved place meets the wall, and far off.
// KA7: gone where the hill is cut away for a house, a yard or a piazza, like the ground round it (field.gdshader): it stayed standing in the doorways of
// houses built into a terrace.
// N19 (27 Dec 2026): it was a picture of another, grey and rounder stone. Now it is laid in rows in the wall's own colour and stone, as the walls beside it
// are (shaders/terrace_wall.gdshader), so that one kind of stone runs on. Colours and sizes: data/cliff_look.json wall, given by TerraceLook.flat_face().
#include "res://shaders/isles.gdshaderinc"
uniform sampler2D cut_tex : filter_linear, repeat_disable, hint_default_black;
uniform vec4 cut_rect = vec4(-140.0, -140.0, 0.0035714286, 0.0035714286);
uniform vec3 stone = vec3(0.4, 0.35, 0.27);
uniform sampler2D skin_tex : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform float skin_mean = 0.3;
uniform float skin_scale = 0.55;
uniform float light = 0.8;           // against the built wall: it lies a little further back
uniform float fill = 0.1;            // light of its own, as a share of its colour
uniform vec2 brick = vec2(0.5, 0.2); // a stone: metres along and up
uniform float stone_vary = 0.2;
uniform float warm_vary = 0.05;
uniform float joint_dark = 0.45;

varying vec3 wpos;
varying vec3 wnrm;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

float h1(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

void fragment() {
	vec3 spot = isle_spot(wpos.xz);
	if (spot.z > 0.5 && texture(cut_tex, (spot.xy - cut_rect.xy) * cut_rect.zw).r > 0.5) {
		discard;
	}
	// along the wall, in one of eight directions, so that the stones do not swim where it bends
	float turn = round(atan(wnrm.x, wnrm.z) / 0.7853982) * 0.7853982;
	vec2 at = vec2(wpos.x * cos(turn) - wpos.z * sin(turn), wpos.y);
	vec2 px = fwidth(at);
	vec2 lie = at;                                                         // (where the picture of stone lies)
	at.x += 0.012 * sin(at.y * 23.0) + 0.008 * sin(at.y * 61.0);           // (no joint is quite straight; mend: the rows are level, as those of the wall beside it)
	at.y += 0.006 * sin(at.x * 5.3) + 0.004 * sin(at.x * 14.0 + floor(at.y / brick.y) * 2.0);
	float up = at.y / brick.y + 0.3 * sin(at.y * 3.1) + 0.15 * sin(at.y * 7.7);                    // rows of different heights
	float row = floor(up);
	float r = h1(vec2(row, 7.0));
	float long_m = brick.x * mix(0.9, 1.6, r);
	float on = at.x / long_m + r * 13.0;
	float n = floor(on);
	float cut = 0.5 + 0.55 * (h1(vec2(n, row)) - 0.5);                      // each pair of stones is parted at another place
	bool second = on - n > cut;
	float edge_x = min(min(on - n, n + 1.0 - on), abs(on - n - cut)) * long_m;
	float edge_y = min(up - row, row + 1.0 - up) * brick.y;
	vec2 own = vec2(n * 2.0 + (second ? 1.0 : 0.0), row);
	float r1 = h1(own + 3.7);
	float r2 = h1(own.yx + 31.0);
	edge_x -= 0.02 * h1(own + 9.1);                                        // (no two joints are as wide)
	edge_y -= 0.02 * h1(own.yx + 5.3) * (0.6 + 0.4 * sin(at.x * 9.0 + r2 * 6.0));
	float soft = 0.022 + max(px.x, px.y);
	float joint = smoothstep(-0.004, soft, min(edge_x, edge_y));
	joint = mix(joint, 0.8, smoothstep(0.03, 0.12, max(px.x, px.y)));       // (far off: one even tone)
	float l = dot(texture(skin_tex, lie * skin_scale + own * 0.37).rgb, vec3(0.2126, 0.7152, 0.0722)) / skin_mean;
	vec3 c = stone * light * (1.0 + stone_vary * (2.0 * r1 - 1.0)) * (vec3(1.0) + vec3(1.0, 0.0, -1.0) * warm_vary * (2.0 * r2 - 1.0));
	c *= mix(1.0, l, 0.65) * mix(joint_dark, 1.0, joint) * vec3(1.0, 0.98, 0.92);
	ALBEDO = c;
	EMISSION = c * fill;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
