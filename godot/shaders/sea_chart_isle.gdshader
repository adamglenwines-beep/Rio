shader_type spatial;
// CHART1: one island on the chart. Its picture (tools/seachart/draw_chart.py): red the ink, green the guessed coast, blue how far inland.
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled, depth_test_disabled, blend_mix;
#include "res://shaders/sea_chart_paper.gdshaderinc"
uniform sampler2D pic : repeat_disable, filter_linear_mipmap_anisotropic;
uniform vec3 ink = vec3(0.21, 0.13, 0.08);
uniform vec3 wash = vec3(0.8, 0.6, 0.4);
uniform float wash_much = 0.5;
uniform float known = 1.0;                         // 0: nobody has been there, 1: it is charted
varying vec2 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	vec3 t = texture(pic, UV).rgb;
	float inland = (t.b - 0.5) * 64.0;
	float px = fwidth(at.x) + fwidth(at.y);
	float land = smoothstep(-px * 0.5, px * 0.5, inland) * known;
	vec3 c = paper_at(at);
	// the thin colour along the coast, laid on wet: uneven, gone twenty metres inland, with a rim where it dried
	float n = nz(at * 0.013);
	float w = exp(-max(inland, 0.0) / (7.0 + 9.0 * n)) * (0.65 + 0.7 * n);
	c = mix(c, c * wash * 1.28, clamp(w, 0.0, 1.0) * wash_much);
	float k = mix(t.g * 0.62, t.r * 0.90, known) * (0.84 + 0.26 * nz(at * 0.07));     // ink that ran dry here and there
	float a = max(land, k);
	c = mix(c, ink, k / max(a, 1e-3));
	ALBEDO = pow(c, vec3(2.2));
	ALPHA = a;
}
