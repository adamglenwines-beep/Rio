shader_type spatial;
render_mode skip_vertex_transform, specular_disabled;
#include "res://shaders/terrace_wall.gdshaderinc"
#include "res://shaders/terrace_light.gdshaderinc"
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
uniform float bump_to = 55.0;        // from this many metres off it is left out (it cannot be seen there)
uniform float stone_vary = 0.2;      // each stone up to this much lighter or darker
uniform float warm_vary = 0.05;      // and warmer or cooler
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform float patch_vary = 0.16;     // patches of old weathered wall up to this much darker
uniform float patch_m = 5.0;         // their size, metres
uniform vec3 patch_hue = vec3(1.0, 0.93, 0.82);         // and this colour: browner
uniform vec3 growth = vec3(0.17, 0.16, 0.08);           // lichen and moss, in small patches
uniform vec3 foot_hue = vec3(1.06, 0.98, 0.84);         // the lowest rows are stained by the soil
uniform float ragged = 0.35;         // the top row's stones are up to this much higher or lower
uniform float odd_share = 0.1;       // share of odd, darker stones
uniform float odd_dark = 0.72;
uniform float top_light = 1.3;       // the top row against the face
uniform float foot_dark = 0.5;       // brightness of the face at the foot
uniform float foot_up = 0.8;         // up to this height
uniform float shift = 0.26;          // every other row starts this much further along (the top row half as much again, the foot half)
uniform float calm_from = 45.0;      // from this many metres off the joints, the stones' own tones and their tilt fade ...
uniform float calm_to = 130.0;       // ... until here, so that a far wall is a calm pale line over a darker one, not a row of crumbs
uniform float far_joint = 0.7;       // brightness of the joints there
uniform float joint_dark = 0.3;      // brightness of the joints near by, as the pieces were made with
uniform float far_top = 1.15;        // the top row there, against near by
uniform float far_foot_up = 1.3;     // the shade at the foot goes up to here there
// Blending into the hill (Adam, 26 Dec: "a little weaker / blended into the landscape a little more"): earth and grass creep over the
// top row and up from the foot in places, and far walls take some of the ground's colour. Numbers: data/cliff_look.json blend.
uniform sampler2D grass_tex : repeat_enable, filter_linear_mipmap;   // the ground's own picture of grass, so what has crept over looks like the strip it came from
uniform float grass_m = 6.0;         // metres it covers
uniform vec3 creep_earth = vec3(0.31, 0.215, 0.135);
uniform vec3 creep_grass = vec3(0.27, 0.26, 0.11);
uniform float creep_m = 3.0;         // size of the places, metres
uniform float top_share = 0.4;       // share of the top row where something has crept over
uniform float foot_share = 0.6;      // share of the foot
uniform float hang = 0.3;            // so far down from the top edge there, metres
uniform float climb = 0.45;          // so far up from the foot
uniform float fray = 0.5;            // how uneven the edge of it is, metres
uniform float sink = 0.7;            // a top stone lies this much lower where it is grown over (share of its height)
uniform float creep_most = 0.9;      // never quite hides the stones
uniform float far_from = 60.0;       // from this many metres off the wall takes the ground's colour ...
uniform float far_to = 350.0;        // ... most of it from here
uniform float far_by = 0.35;         // by this share
uniform vec3 far_ground = vec3(0.29, 0.24, 0.13);

varying flat vec3 tone;
varying vec3 v_along;
varying float v_foot;                // how far up the shade at the foot goes
varying float v_high;                // metres above the foot
varying vec2 v_uv;
varying float v_old;                 // 1 in the middle of a weathered patch
varying float v_moss;                // the same for lichen and moss
varying vec2 v_there;                // a place on the wall: along it, and with height
varying vec2 v_creep;                // how much has crept over the top and up the foot here, 0 to 1
varying float v_green;               // more grass (1) or more earth (0)
varying float v_down;                // metres below the wall's top edge
varying float v_far;                 // share of the ground's colour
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
	vec2 on_map = w.top.xz / (creep_m * 6.0);
	vec4 patches = textureLod(noise_tex, on_map, 1.0);
	float other = textureLod(noise_tex, on_map.yx * 1.3 + 0.41, 1.0).r;
	v_creep = smoothstep(vec2(-0.06), vec2(0.06), vec2(patches.r, other) - mix(vec2(0.7), vec2(0.3), vec2(top_share, foot_share)));
	v_green = smoothstep(0.4, 0.6, textureLod(noise_tex, on_map * 0.7 + 0.73, 1.0).r);
	if (z < 0.0) {
		z -= w.push;                          // what lies behind reaches the ground however far the top stands out
	}
	if (top_row) {
		y *= y > 0.0 ? mix(1.0 - ragged, 1.0 + ragged, r1) * (r3 > 0.94 ? 1.35 : (r3 < 0.05 ? 0.35 : 1.0)) : 1.0;      // no two alike; one in twenty sticks up, one in twenty is gone
		y *= y > 0.0 ? 1.0 - sink * v_creep.x : 1.0;
		tone = mix(vec3(1.0), tone, 0.75) * top_light * mix(1.0, far_top, calm);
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
	v_moss = smoothstep(0.52, 0.7, textureLod(noise_tex, there / patch_m * 0.9 + 0.37, 1.0).r) * (top_row ? 0.55 : 0.4) * mix(1.0, 0.6, r2);
	v_there = there;
	v_down = -y;
	v_far = far_by * smoothstep(far_from, far_to, length((VIEW_MATRIX * vec4(w.top, 1.0)).xyz));
	v_near = 1.0 - smoothstep(bump_to * 0.4, bump_to, length((VIEW_MATRIX * vec4(w.top, 1.0)).xyz));
	v_along = (VIEW_MATRIX * vec4(w.along, 0.0)).xyz;
	v_up = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz;
	NORMAL = (VIEW_MATRIX * vec4(n, 0.0)).xyz;
	VERTEX = (VIEW_MATRIX * vec4(p, 1.0)).xyz;
}

void fragment() {
	float l = dot(texture(col_tex, v_uv).rgb, vec3(0.2126, 0.7152, 0.0722)) / tex_mean;
	vec3 c = COLOR.rgb * tone * mix(1.0, l, detail);
	c *= mix(vec3(1.0), (1.0 - patch_vary) * patch_hue, v_old);
	c = mix(c, growth * mix(0.7, 1.3, l * 0.5), v_moss);
	c *= mix(foot_dark * foot_hue, vec3(1.0), smoothstep(0.0, max(v_foot, 0.01), v_high));
	// earth and grass that have crept over it
	float uneven = (texture(noise_tex, v_there * 0.31).r - 0.5) * fray * 2.0;
	vec2 bare = vec2(v_down, v_high) + uneven - mix(vec2(-fray), vec2(hang, climb), v_creep);
	vec2 over = 1.0 - smoothstep(vec2(-0.1), vec2(0.1), bare);
	float creep = max(over.x, over.y) * creep_most;
	vec2 g_uv = v_there / grass_m;
	vec2 gx = dFdx(g_uv);
	vec2 gy = dFdy(g_uv);
	vec3 n = normalize(NORMAL);
	if (creep > 0.01) {
		float tuft = textureGrad(grass_tex, g_uv, gx, gy).r;
		float green = clamp(v_green + 0.35 * over.x - 0.35 * over.y + 2.0 * uneven, 0.0, 1.0);
		c = mix(c, mix(creep_earth * (0.55 + 0.45 * l), creep_grass * (0.45 + 1.3 * tuft), green), creep);
		n = normalize(n + v_up * creep);      // it lies on the wall like a little bank, and has the ground's light
	}
	c = mix(c, far_ground, v_far);
	ALBEDO = c;
	if (v_near > 0.02) {
		vec3 nm = textureGrad(nrm_tex, v_uv, dFdx(v_uv), dFdy(v_uv)).xyz * 2.0 - 1.0;
		vec3 t = normalize(v_along);
		n = normalize(n + (t * nm.x + cross(n, t) * nm.y) * bump * v_near);
	}
	NORMAL = n;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
