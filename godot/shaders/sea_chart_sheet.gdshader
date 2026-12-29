shader_type spatial;
// CHART1: the sheet itself: the paper, its frame with light and dark bars, and the table it lies on (data/sea_chart.json, sheet).
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
#include "res://shaders/sea_chart_paper.gdshaderinc"
uniform vec3 ink = vec3(0.21, 0.13, 0.08);
uniform vec3 table = vec3(0.10, 0.06, 0.04);
uniform float frame = 13.0;
uniform float bar = 50.0;
varying vec2 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

float line(float d, float w, float px) {           // a ruled line of this width round d = 0, never thinner than a dot, but paler then
	float h = max(w * 0.5, px * 0.5);
	return (1.0 - smoothstep(h - px * 0.5, h + px * 0.5, abs(d))) * min(1.0, w / px);
}

void fragment() {
	vec2 lo = at - rect.xy;
	vec2 hi = rect.xy + rect.zw - at;
	vec2 m = min(lo, hi);
	float d = min(m.x, m.y);                       // metres inside the frame's inner line
	float px = max(length(dFdx(at)), length(dFdy(at))) * 0.75;
	// the edge of the paper, a little uneven
	float torn = (nz(at * 0.0021) - 0.5) * 9.0 + (nz(at * 0.013) - 0.5) * 2.2;
	float on = smoothstep(-px, px, d + margin + torn);
	vec3 wood = table * (0.75 + 0.5 * nz(vec2(at.x * 0.0011, at.y * 0.013)));
	wood *= 1.0 - 0.6 * exp(-max(-(d + margin), 0.0) * 0.035) * step(d + margin, 0.0);     // the paper's shadow on it
	wood = mix(wood, table, smoothstep(1500.0, 5000.0, length(at)));
	vec3 c = wood;
	if (on > 0.0) {
		vec3 s = paper_at(at);
		float k = line(d, 1.7, px) + line(d + frame * 0.42, 0.8, px) + line(d + frame, 0.9, px) + line(d + frame + 5.0, 2.2, px);
		// the bars of the frame, dark and light in turns, drawn with close strokes
		if (d < -frame * 0.42 && d > -frame) {
			float u = (m.x < m.y) ? at.y - rect.y : at.x - rect.x;
			float e = fract(u / bar * 0.5) * 2.0;
			float pu = px / bar;
			float dark = smoothstep(0.0, pu, e) * (1.0 - smoothstep(1.0 - pu, 1.0, e));
			k += dark * 0.86;
		}
		c = mix(s, ink, clamp(k, 0.0, 1.0) * 0.88 * (0.86 + 0.2 * nz(at * 0.09)));
		c = mix(wood, c, on);
	}
	ALBEDO = pow(c, vec3(2.2));
}
