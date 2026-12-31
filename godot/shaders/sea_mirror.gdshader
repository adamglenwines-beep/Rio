shader_type spatial;
// MIRROR1 (30 Dec 2026): what stands beside calm water is mirrored in it: houses, boats, piers, lit windows. A flat sheet at the height of still water, painted after everything solid (the sea
// too) and before everything see-through (nets, smoke, glass). It takes the picture painted so far, follows the look on after the water and lays what it meets over the sea. The sea itself is
// painted as ever: water.gdshader only leaves a mark (stencil 64) where it is seen, so that no boat's inside, no rock and no pier is touched here.
// Where nothing is met (sky, outside the picture, hidden) the sea stays as it is. Numbers: data/sea_mirror.json; the ripples and the sky are the sea's own (scripts/sea_mirror.gd copies them).
render_mode unshaded, blend_premul_alpha, depth_draw_never, depth_test_disabled, cull_disabled, shadows_disabled, fog_disabled;
stencil_mode read, compare_equal, 64;

uniform sampler2D picture : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform sampler2D far_off : hint_depth_texture, repeat_disable, filter_nearest;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform sampler2D shore_tex : repeat_disable, filter_linear;
global uniform sampler2D shore_waves : repeat_disable, filter_linear;       // green: how much of the swell comes in (shore_waves.gdshaderinc)
#include "res://shaders/sea_fog.gdshaderinc"
#include "res://shaders/isles.gdshaderinc"
#include "res://shaders/open_sea.gdshaderinc"
uniform vec4 shore_rect = vec4(0.0, 0.0, 1.0, 1.0);

// the sea's own numbers, under the names they have there
uniform sampler2D ripple_tex : repeat_enable, filter_linear_mipmap;
uniform sampler2D ripple_short_tex : repeat_enable, filter_linear_mipmap;
uniform float ripple_amount = 0.24;
uniform float ripple_tile = 7.0;
uniform float chop_amount = 1.0;
uniform float glitter_amount = 0.5;
uniform float glitter_ratio = 5.6;
uniform vec2 glitter_turn = vec2(0.7986, 0.6018);
uniform vec2 sea3_ripples = vec2(11.0, 27.0);
uniform float sea3_warp = 7.0;
uniform float sea3_warp_size = 90.0;
uniform float live_still = 0.45;
uniform float roll_calm_from = 2.0;
uniform float roll_calm_to = 34.0;
uniform float roll_time = 0.0;
uniform vec3 y4_sky = vec3(0.6, 0.25, 0.3);
uniform float mend_sky = 0.6;
uniform float mend_sky_most = 0.15;
uniform vec3 sky_clear : source_color = vec3(0.0);

// data/sea_mirror.json
uniform float mir_whole = 0.0;                // by how steeply the camera looks down: 1 = all of it
uniform vec2 mir_reach = vec2(260.0, 380.0);
uniform vec2 mir_land = vec2(70.0, 110.0);
uniform vec2 mir_calm = vec2(0.45, 0.95);
uniform float mir_open = 0.55;
uniform float mir_strength = 1.0;
uniform float mir_sky = 1.0;
uniform float mir_ripple = 0.38;
uniform float mir_longest = 170.0;
uniform float mir_high = 42.0;
uniform float mir_thick = 0.8;
uniform vec2 mir_edge = vec2(0.12, 0.10);
uniform float mir_side = 0.006;
uniform float mir_blur = 0.12;
uniform float mir_streak = 0.008;
uniform float mir_fine = 0.4;
uniform float mir_steps = 14.0;
uniform float mir_least = 0.012;
uniform float mir_lamps = 3.0;
uniform float mir_lamp_from = 0.5;
uniform float mir_lamp_long = 0.05;
uniform float mir_dark = 0.0;                 // 1 = night

vec3 lamp(vec2 at) {
	vec3 c = textureLod(picture, at, 2.0).rgb;
	float most = max(c.r, max(c.g, c.b));
	return c * min(max(most - mir_lamp_from, 0.0), 2.0) / max(most, 0.001);
}

const int CLOSER = 5;

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 to_eye = CAMERA_POSITION_WORLD - wpos;
	float away = length(to_eye);
	to_eye /= away;
	// as much as calm water mirrors from this side (Fresnel)
	float real = min((0.02 + 0.98 * pow(1.0 - clamp(to_eye.y, 0.0, 1.0), 5.0)) * mir_strength, 1.0);
	float there = mir_whole * (1.0 - smoothstep(mir_reach.x, mir_reach.y, away));
	if (there * real < mir_least) {
		discard;
	}
	vec2 uv = wpos.xz;
	vec3 spot = isle_spot(uv);
	vec2 suv = (spot.xy - shore_rect.xy) * shore_rect.zw;
	float sd = spot.z > 0.5 ? textureLod(shore_tex, suv, 0.0).r : 1000.0;
	there *= 1.0 - smoothstep(mir_land.x, mir_land.y, sd);
	if (there * real < mir_least) {
		discard;
	}
	float comes = textureLod(shore_waves, suv, 0.0).g;
	there *= mix(1.0, mir_open, smoothstep(mir_calm.x, mir_calm.y, comes));

	// the ripples, as in water.gdshader (without the big waves: near land there are none)
	float px = max(length(dFdx(uv)), length(dFdy(uv)));
	float rc = smoothstep(roll_calm_from, roll_calm_to, sd) * comes;
	vec2 windw = open_in(uv);
	float blow = open_blow(noise_tex, windw, roll_time, 0.0);
	vec2 warp = (texture(noise_tex, uv / sea3_warp_size / 4.0 + vec2(0.23, roll_time * 0.0004)).rg - 0.5) * 2.0 * sea3_warp;
	vec3 chop = open_chop(windw + warp, roll_time, 0.5);
	float ruffled = mix(open_calm, 1.0, blow) * (0.35 + 0.65 * rc) * mix(live_still, 1.0, comes);
	vec2 r1 = texture(ripple_short_tex, (uv + warp) / sea3_ripples.x + vec2(roll_time * 0.008, -roll_time * 0.021)).rg - 0.5;
	vec2 gu = vec2(uv.x * glitter_turn.x - uv.y * glitter_turn.y, uv.x * glitter_turn.y + uv.y * glitter_turn.x);
	vec2 g2 = texture(ripple_tex, gu * glitter_ratio / ripple_tile + vec2(roll_time * 0.041, -roll_time * 0.029)).rg - 0.5;
	vec2 fine = vec2(g2.x * glitter_turn.x + g2.y * glitter_turn.y, -g2.x * glitter_turn.y + g2.y * glitter_turn.x) * (1.0 - smoothstep(0.03, 0.12, px));
	vec2 rip = ((r1 * chop_amount + fine * glitter_amount * mir_fine) * ripple_amount * mix(0.35, 1.0, blow) - chop.xy * open_slope * 0.25 * ruffled) * (0.45 + 0.55 * rc) * mix(live_still, 1.0, comes);

	// the look, thrown back by the water: in the world, and as the picture sees it
	vec3 rw = reflect(-to_eye, normalize(vec3(rip.x * mir_ripple, 1.0, rip.y * mir_ripple)));
	rw.y = max(rw.y, 0.015);
	rw = normalize(rw);
	vec3 rv = mat3(VIEW_MATRIX) * rw;
	vec4 c0 = PROJECTION_MATRIX * vec4(VERTEX, 1.0);
	vec4 dc = PROJECTION_MATRIX * vec4(rv, 0.0);
	// how far it can be followed: to the picture's border at most
	float as_far = min(mir_longest, mir_high / rw.y);
	float most = as_far;
	vec4 den = vec4(dc.xy, -dc.xy) - dc.w;
	vec4 num = c0.w - vec4(c0.xy, -c0.xy);
	vec4 ends = mix(vec4(1e6), num / max(den, vec4(1e-6)), step(vec4(1e-6), den));
	most = min(most, min(min(ends.x, ends.y), min(ends.z, ends.w)));
	if (dc.w < 0.0) {
		most = min(most, (c0.w - 0.5) / -dc.w);          // it comes towards the eye
	}
	// steps that are about even in the picture, finer at first
	float u_end = most / (c0.w + most * dc.w);
	vec2 da = vec2(INV_PROJECTION_MATRIX[2][3], INV_PROJECTION_MATRIX[3][3]);
	float u_was = 0.0;
	float t_was = 0.0;
	vec2 s_was = SCREEN_UV;
	float gap_was = 0.0;
	float hit = 0.0;
	float t_hit = 0.0;
	vec2 at = vec2(0.0);
	vec2 beside = vec2(-1.0);                         // the last thing seen before the look went behind something
	float t_beside = 0.0;
	int tries = 0;
	int steps = int(mir_steps);
	for (int i = 1; i <= steps; i++) {
		float f = float(i) / float(steps);
		float u = u_end * f * (0.35 + 0.65 * f);
		float t = u * c0.w / (1.0 - u * dc.w);
		vec4 c = c0 + dc * t;
		vec2 s = c.xy / c.w * 0.5 + 0.5;
		float gap = c.w - 1.0 / (textureLod(far_off, s, 0.0).r * da.x + da.y);
		float deep = abs(dc.w) * (t - t_was);
		float t_now = t;
		vec2 s_now = s;
		if (gap > 0.0 && gap < mir_thick + 1.7 * deep && !(gap_was > 0.0 && gap > gap_was * 0.6)) {      // (the last: still behind the same thing)
			vec2 sa = s_was;
			float a = u_was;
			float b = u;
			float g = gap;
			for (int k = 0; k < CLOSER; k++) {
				float m = (a + b) * 0.5;
				float tm = m * c0.w / (1.0 - m * dc.w);
				vec4 cm = c0 + dc * tm;
				vec2 sm = cm.xy / cm.w * 0.5 + 0.5;
				float gm = cm.w - 1.0 / (textureLod(far_off, sm, 0.0).r * da.x + da.y);
				if (gm > 0.0) {
					b = m;
					t = tm;
					s = sm;
					g = gm;
				} else {
					a = m;
					sa = sm;
				}
			}
			// is it really met there, or does the look only pass behind it?
			float sure = 1.0 - smoothstep(1.0, 3.0, g / (0.35 + 0.004 * c0.w + 0.07 * deep));
			if (sure > 0.05) {
				hit = sure;
				at = s;
				t_hit = t;
				break;
			}
			if (beside.x < 0.0) {
				beside = sa;
				t_beside = t;
			}
			if (++tries > 2) {
				break;
			}
		} else if (gap > 0.0 && gap_was <= 0.0 && beside.x < 0.0) {
			beside = s_was;
			t_beside = t_was;
		}
		gap_was = gap;
		u_was = u;
		t_was = t_now;
		s_was = s_now;
	}
	if (hit <= 0.0) {
		// hidden behind a boat or a pier: what lies just beside it is the best guess (a bright hole of sky would be the worst)
		if (beside.x < 0.0 || textureLod(far_off, beside, 0.0).r <= 0.0) {
			discard;
		}
		hit = 0.8;
		at = beside;
		t_hit = t_beside;
	}
	// soft at the picture's borders, at the end of the look, and where a row of houses ends against the sky
	vec2 border = smoothstep(vec2(0.0), mir_edge, at) * smoothstep(vec2(0.0), mir_edge, 1.0 - at);
	hit *= border.x * border.y * (1.0 - smoothstep(0.75, 1.0, t_hit / as_far));
	float side = mir_side * min(1.0, 2.0 * t_hit / (t_hit + away));
	float sky_from = 1e-6;
	vec4 around = vec4(textureLod(far_off, at + vec2(side, 0.0), 0.0).r, textureLod(far_off, at - vec2(side, 0.0), 0.0).r, textureLod(far_off, at + vec2(side * 0.5, 0.0), 0.0).r, textureLod(far_off, at - vec2(side * 0.5, 0.0), 0.0).r);
	hit *= clamp(dot(step(vec4(sky_from), around), vec4(0.5)) - 1.0 + 0.25, 0.0, 1.0);
	hit *= there;
	if (fog_on > 0.5) {                            // FOG1: what stands under the cover over the unknown sea is not told by the water either
		hit *= 1.0 - fog_at(wpos.xz + rw.xz * t_hit);
	}
	if (hit < 0.004) {
		discard;
	}
	// drawn out along the look: the finest ripples, too small to be seen one by one, make streaks of lamps
	float lod = clamp(log2(1.0 + t_hit * mir_blur), 0.0, 3.0);
	vec2 up = vec2(0.0, mir_streak * min(1.0, 2.0 * t_hit / (t_hit + away)));
	vec3 seen = textureLod(picture, at, lod).rgb * 0.4 + textureLod(picture, at + up, lod).rgb * 0.3 + textureLod(picture, at - up, lod).rgb * 0.3;
	if (mir_dark > 0.0) {
		// after dark: every ripple a little nearer or farther throws the same window to the eye, so it lies on the water as a long streak
		float far = mir_lamp_long * min(1.0, 2.0 * t_hit / (t_hit + away));
		vec3 glow = vec3(0.0);
		for (int k = 1; k <= 4; k++) {
			float y = float(k) * 0.25;
			glow += (lamp(at + vec2(0.0, far * y)) + lamp(at - vec2(0.0, far * y))) * (1.15 - y);
		}
		seen += glow * mir_lamps * 0.25 * mir_dark;
	}
	// the sky that the sea shows today, by the sea's own sum: it gives way
	float lie = smoothstep(0.55, 0.12, to_eye.y);
	float past = 1.0 - clamp(to_eye.y + dot(rip, to_eye.xz) * (1.0 + y4_sky.z * lie), 0.0, 1.0);
	float share = past * past;
	share = 0.98 * share * share * past;
	share *= mend_sky / (1.0 + share / mend_sky_most);
	share *= 1.0 + y4_sky.x * lie;
	vec3 sky = min(sky_clear * share * mir_sky, textureLod(picture, SCREEN_UV, 0.0).rgb * 0.9);
	ALBEDO = hit * (seen * real - sky * (1.0 - real));
	ALPHA = real * hit;
}
