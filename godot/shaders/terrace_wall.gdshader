shader_type spatial;
render_mode skip_vertex_transform, specular_disabled;
#include "res://shaders/terrace_wall.gdshaderinc"
// D2 (plots, checks and cliffs run): a farm terrace's dry-stone wall: rows of single stones, a heavy top row, big stones at the foot
// (made in scripts/terrace_look.gd, laid by scripts/terrace_walls.gd). Every stone takes its own tone and its own patch of the stone
// picture from its number and the place of its stretch, so no two stretches look alike. Numbers: data/cliff_look.json wall and top.
// VERTEX: x along (-1 to 1), y metres from the top edge (or from the foot), z metres out. UV2: x = 0 the face (0.1 a row that starts
// further along), 0.5 the top row, 1 the row at the foot; y = the stone's number. COLOR.rgb = shade in the joints and on the edges, times the stretch's colour.
uniform sampler2D col_tex : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D nrm_tex : hint_normal, repeat_enable, filter_linear_mipmap;
uniform float tex_mean = 0.3;        // average brightness of the picture
uniform float detail = 0.6;          // how strongly the picture shows
uniform float bump = 0.8;
uniform float stone_vary = 0.2;      // each stone up to this much lighter or darker
uniform float warm_vary = 0.05;      // and warmer or cooler
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform float patch_vary = 0.16;     // patches of old weathered wall up to this much darker
uniform float patch_m = 5.0;         // their size, metres
uniform float odd_share = 0.1;       // share of odd, darker stones
uniform float odd_dark = 0.72;
uniform float top_light = 1.3;       // the top row against the face
uniform float foot_dark = 0.5;       // brightness of the face at the foot
uniform float foot_up = 0.8;         // up to this height
uniform float shift = 0.26;          // every other row starts this much further along (the top row half as much again, the foot half)
uniform vec3 dusk = vec3(0.07, 0.065, 0.055);           // light from all round while the sun stands low, as a share of the sun's: a wall in evening shade stays warm and paler than the soil
uniform float calm_from = 45.0;      // from this many metres off the joints, the stones' own tones and their tilt fade ...
uniform float calm_to = 130.0;       // ... until here, so that a far wall is a calm pale line over a darker one, not a row of crumbs
uniform float far_joint = 0.7;       // brightness of the joints there
uniform float joint_dark = 0.3;      // brightness of the joints near by, as the pieces were made with
uniform float far_top = 1.15;        // the top row there, against near by
uniform float far_foot_up = 1.3;     // the shade at the foot goes up to here there
uniform float bounce = 0.3;          // light the sunny ground throws back on to the face, as a share of what the ground gets

varying flat vec3 tone;
varying vec3 v_along;
varying vec3 v_up;
varying float v_foot;                // how far up the shade at the foot goes
varying float v_high;                // metres above the foot
varying float v_side;                // 1 where a face stands upright, 0 where it lies flat
varying vec2 v_uv;
varying float v_old;                 // 1 in the middle of a weathered patch
varying float v_near;                // 1 near by, 0 where the stones' unevenness is finer than a pixel

float h1(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);       // (without a sine: cheaper)
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

void vertex() {
	float u = VERTEX.x;
	float y = VERTEX.y;
	float z = VERTEX.z;
	bool top_row = UV2.x > 0.25 && UV2.x < 0.75;
	float s = shift * (UV2.x > 0.75 ? 0.5 : (top_row ? 1.5 : (UV2.x > 0.05 ? 1.0 : 0.0)));
	if (u < 0.0 && free_left(COLOR.a)) {
		u /= 1.0 - s;                         // where the wall stops, every row stops with it
	} else if (u > 0.0 && free_right(COLOR.a)) {
		u /= 1.0 + s;
	}
	Wall w = wall_at(MODEL_MATRIX, INSTANCE_CUSTOM, COLOR.a, u);
	vec2 place = fract(MODEL_MATRIX[3].xz * 0.137) * 100.0;
	float r1 = h1(place + UV2.y * 370.0);
	float r2 = h1(place.yx + UV2.y * 530.0 + 31.0);
	float r3 = h1(place + UV2.y * 910.0 + 77.0);
	float calm = smoothstep(calm_from, calm_to, length((VIEW_MATRIX * vec4(w.top, 1.0)).xyz));
	tone = vec3(1.0 + stone_vary * (2.0 * r1 - 1.0)) * (r3 < odd_share ? odd_dark : 1.0) * (vec3(1.0) + vec3(1.0, 0.0, -1.0) * warm_vary * (2.0 * r2 - 1.0));
	tone = mix(tone, vec3(1.0), calm * 0.75);
	if (UV2.x + UV2.y == 0.0) {
		tone = vec3(mix(1.0, far_joint / max(joint_dark, 0.05), calm));      // (the dark sheet behind the stones)
	}
	vec3 face = normalize(w.out_dir + vec3(0.0, w.lean, 0.0));
	if (z < 0.0) {
		z -= w.push;                          // what lies behind reaches the ground however far the top stands out
	}
	if (top_row) {
		tone = mix(vec3(1.0), tone, 0.6) * top_light * mix(1.0, far_top, calm);
		face = w.out_dir;
	} else if (UV2.x >= 0.75) {
		float k = smoothstep(0.5, 1.4, w.high);
		y = y * mix(0.45, 1.0, k) - w.high;
		z = z * mix(0.5, 1.0, k) + stand_out;
	} else {
		z = z * (z < 0.0 ? 1.0 : mix(0.65, 1.35, r2)) + stand_out;
	}
	z *= z > 0.0 ? w.thick : 1.0;
	vec3 p = w.top + vec3(0.0, y, 0.0) + w.out_dir * (z - min(y, 0.0) * w.lean);
	p = mix(vec3(0.0, -60.0, 0.0), p, w.drawn);
	vec3 nl = top_row || abs(NORMAL.x) > 0.7 || NORMAL.y > 0.7 ? NORMAL : mix(NORMAL, vec3(0.0, 0.0, 1.0), calm);
	vec3 n = normalize(w.along * nl.x + vec3(0.0, nl.y, 0.0) + face * nl.z);
	v_side = 1.0 - abs(n.y);
	v_high = y + w.high;
	v_foot = min(mix(foot_up, far_foot_up, calm), w.high * 0.85);
	v_uv = UV + vec2(r1, r3) * 7.0;
	vec2 there = vec2(p.x + p.z, p.x - p.z) * 0.7 + vec2(p.y * 1.7, -p.y * 0.6);
	v_old = smoothstep(0.35, 0.68, textureLod(noise_tex, there / (patch_m * 4.0), 2.0).r);
	v_near = 1.0 - calm;
	v_along = (VIEW_MATRIX * vec4(w.along, 0.0)).xyz;
	v_up = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz;
	NORMAL = (VIEW_MATRIX * vec4(n, 0.0)).xyz;
	VERTEX = (VIEW_MATRIX * vec4(p, 1.0)).xyz;
}

void fragment() {
	float l = dot(texture(col_tex, v_uv).rgb, vec3(0.2126, 0.7152, 0.0722)) / tex_mean;
	vec3 c = COLOR.rgb * tone * mix(1.0, l, detail);
	c *= mix(vec3(1.0), vec3(1.0 - patch_vary) * vec3(0.97, 1.0, 1.02), v_old);
	c *= mix(foot_dark, 1.0, smoothstep(0.0, v_foot, v_high));
	ALBEDO = c;
	vec3 n = normalize(NORMAL);
	if (v_near > 0.02) {
		vec3 nm = textureGrad(nrm_tex, v_uv, dFdx(v_uv), dFdy(v_uv)).xyz * 2.0 - 1.0;
		vec3 t = normalize(v_along);
		n = normalize(n + (t * nm.x + cross(n, t) * nm.y) * bump * v_near);
	}
	NORMAL = n;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}

void light() {
	float straight = clamp(dot(NORMAL, LIGHT), 0.0, 1.0) * ATTENUATION;
	vec3 back = vec3(0.0);
	if (LIGHT_IS_DIRECTIONAL) {
		float up = max(0.0, dot(normalize(v_up), LIGHT));
		back = bounce * up * v_side * mix(0.3, 1.0, ATTENUATION) * LIGHT_COLOR;
		back += dusk * (1.0 - smoothstep(0.1, 0.6, up)) * dot(LIGHT_COLOR, vec3(0.2126, 0.7152, 0.0722));
	}
	DIFFUSE_LIGHT += (straight * LIGHT_COLOR + back) / PI;
}
