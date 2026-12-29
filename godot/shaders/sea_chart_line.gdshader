shader_type spatial;
// CHART1: a line of ink. UV.x runs along it in metres, UV.y across it in metres from its middle. Never thinner than a dot of the screen, but paler then.
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled, depth_test_disabled, blend_mix;
uniform vec3 col = vec3(0.21, 0.13, 0.08);
uniform float wide = 0.8;
uniform float strong = 0.4;
uniform float dash = 0.0;                          // 0: a whole line; else strokes this long, `gap` apart from middle to middle
uniform float gap = 6.0;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
varying vec3 tint;

vec3 to_light(vec3 c) {                             // from the screen's numbers to light, exactly as the engine turns it back
	return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), c));
}

void vertex() {
	tint = COLOR.rgb;
}

void fragment() {
	float px = max(fwidth(UV.y), 0.001);
	float h = max(wide * 0.5, px * 0.55);
	float a;
	if (dash > 0.0) {                              // round-ended strokes, as a pen sets them down
		float u = (fract(UV.x / gap) - 0.5) * gap;
		float d = length(vec2(max(abs(u) - (dash - wide) * 0.5, 0.0), UV.y));
		a = 1.0 - smoothstep(h - px * 0.5, h + px * 0.5, d);
	} else {
		a = 1.0 - smoothstep(h - px * 0.5, h + px * 0.5, abs(UV.y));
	}
	a *= min(1.0, wide / px) * strong * (0.8 + 0.4 * texture(noise_tex, vec2(UV.x * 0.011, 0.3)).r);
	ALBEDO = to_light(col * tint);
	ALPHA = a;
}
