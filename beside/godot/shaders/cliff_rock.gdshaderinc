// C2 (stone and quay run): bare rock. The ground (field.gdshader) and the skin of broken rock over it (cliff_skin.gdshader) both
// ask here, so the same stone runs through both and the skin has no edge. Numbers: data/cliff_look.json rock.look.
#include "res://shaders/picture_means.gdshaderinc"
uniform sampler2D cliff_nrm : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D cliff_tex : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec3 cliff_pale = vec3(0.5, 0.475, 0.44);
uniform vec3 cliff_dark = vec3(0.3, 0.285, 0.275);
uniform vec3 cliff_warm = vec3(0.5, 0.37, 0.25);
uniform float cliff_warm_by = 0.3;
uniform float cliff_crack = 0.85;
uniform float cliff_detail = 0.9;
uniform float cliff_bump = 0.8;

// wp = the place, n = the way it faces, tone = the block's own lightness (0 to 1), far = 0 near, 1 far off. bend = how to turn the
// surface for its small unevenness.
vec3 cliff_rock(sampler2D noise, vec3 wp, vec3 n, float tone, float far, out vec3 bend) {
	vec3 tw = pow(abs(n), vec3(5.0));
	tw /= tw.x + tw.y + tw.z;
	tw = max(tw - 0.06, 0.0);                      // a side that hardly shows is not looked up
	tw /= tw.x + tw.y + tw.z;
	// the picture, a near and a larger copy, turned upright so its long cracks run up and down
	vec3 a = vec3(0.0);
	vec3 b = vec3(0.0);
	bend = vec3(0.0);
	if (tw.x > 0.0) {
		b += texture(cliff_tex, wp.yz / vec2(26.0, 19.0) + 0.37).rgb * tw.x;
		if (far < 1.0) {
			a += texture(cliff_tex, wp.yz / 5.0).rgb * tw.x;
			vec2 na = texture(cliff_nrm, wp.yz / 5.0).rg * 2.0 - 1.0;
			bend += vec3(0.0, na.x, na.y) * tw.x;
		}
	}
	if (tw.y > 0.0) {
		b += texture(cliff_tex, wp.xz / 21.0 + 0.37).rgb * tw.y;
		a += far < 1.0 ? texture(cliff_tex, wp.xz / 5.0).rgb * tw.y : vec3(0.0);
	}
	if (tw.z > 0.0) {
		b += texture(cliff_tex, wp.yx / vec2(26.0, 19.0) + 0.37).rgb * tw.z;
		if (far < 1.0) {
			a += texture(cliff_tex, wp.yx / 5.0).rgb * tw.z;
			vec2 nb = texture(cliff_nrm, wp.yx / 5.0).rg * 2.0 - 1.0;
			bend += vec3(nb.y, nb.x, 0.0) * tw.z;
		}
	}
	bend *= cliff_bump * (1.0 - far);
	vec3 mean = MEAN_ROCK_FACE;
	float la = dot(mix(a, b, 0.35 + 0.65 * far), vec3(0.3, 0.55, 0.15)) / dot(mean, vec3(0.3, 0.55, 0.15));
	float lb = dot(b, vec3(0.3, 0.55, 0.15)) / dot(mean, vec3(0.3, 0.55, 0.15));
	float big = texture(noise, wp.xz * 0.013 + wp.y * 0.017).r;
	float streak = texture(noise, vec2((wp.x + wp.z) * 0.11, wp.y * 0.016)).r;          // rain marks: long up and down
	float t = clamp(tone * 0.55 + big * 0.45 + (streak - 0.5) * 0.5 + (lb - 1.0) * 0.5, 0.0, 1.0);
	vec3 c = mix(cliff_dark, cliff_pale, t);
	c = mix(c, cliff_warm * (0.7 + 0.5 * t), cliff_warm_by * smoothstep(0.5, 0.75, texture(noise, wp.xz * 0.041 + vec2(wp.y * 0.05, 0.4)).r));
	c *= mix(1.0, clamp(la, 0.25, 1.9), cliff_detail);
	return c;
}
