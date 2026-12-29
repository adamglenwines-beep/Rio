shader_type canvas_item;
// BOOK1: the page of the town's book: the sea chart's paper (sea_chart_paper.gdshaderinc) on a flat page, with a worn edge and the fold of the binding.
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec3 paper = vec3(0.914, 0.859, 0.729);
uniform vec2 size = vec2(720.0, 860.0);

float nz(vec2 p) {
	return clamp((texture(noise_tex, p).r - 0.30) / 0.36, 0.0, 1.0);
}

void fragment() {
	vec2 p = UV * size;
	float cloud = nz(p * 0.00091 + 0.13) * 0.6 + nz(p.yx * 0.0029) * 0.4;
	float grain = nz(vec2(p.x * 0.023 + p.y * 0.004, p.y * 0.0051)) * 0.4 + nz(p.yx * 0.0137 + 0.21) * 0.6;
	vec3 c = paper * (1.02 + 0.06 * (cloud - 0.5) + 0.035 * (grain - 0.5));
	float spot = smoothstep(0.45, 1.15, nz(p * 0.0021 + 0.37)) * smoothstep(0.35, 0.8, nz(p.yx * 0.0013 + 0.71));
	c = mix(c, c * vec3(0.92, 0.83, 0.68), spot * 0.22);
	vec2 e = min(p, size - p);
	float in_ = min(e.x, e.y);
	c *= mix(vec3(0.84, 0.75, 0.61), vec3(1.0), smoothstep(-4.0, 90.0, in_ + 40.0 * (cloud - 0.5)));
	c *= 1.0 - 0.30 * exp(-p.x * 0.055);                       // (bound on the left)
	float worn = in_ - 1.2 - 2.4 * nz(vec2(p.x + p.y, p.x - p.y) * 0.0061);
	if (p.x < 6.0) {
		worn = min(e.y - 1.2, p.x + 1.0);
	}
	COLOR = vec4(c, smoothstep(-0.6, 0.6, worn));
}
