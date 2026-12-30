// CHART1: the paper of the sea chart at a spot (metres), so that the sheet and the land that lies on its lines are the same paper.
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec3 paper = vec3(0.914, 0.859, 0.729);     // as seen on the screen
uniform vec4 rect = vec4(-770.0, -800.0, 1990.0, 1240.0);
uniform float margin = 70.0;

float nz(vec2 p) {                                  // the noise picture, stretched to 0 to 1
	return clamp((texture(noise_tex, p).r - 0.30) / 0.36, 0.0, 1.0);
}

vec3 to_light(vec3 c) {                             // from the screen's numbers to light, exactly as the engine turns it back
	return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), c));
}

vec3 paper_at(vec2 p) {
	float cloud = nz(p * 0.00061 + 0.13) * 0.6 + nz(p.yx * 0.0019) * 0.4;
	float grain = nz(vec2(p.x * 0.023 + p.y * 0.004, p.y * 0.0051)) * 0.4 + nz(p.yx * 0.0137 + 0.21) * 0.6;      // (turned and at odd sizes: no repeat is seen)
	vec3 c = paper * (0.975 + 0.07 * (cloud - 0.5) + 0.035 * (grain - 0.5));
	// brown spots of age, here and there
	float spot = smoothstep(0.40, 1.15, nz(p * 0.0017 + 0.37)) * smoothstep(0.35, 0.8, nz(p.yx * 0.00093 + 0.71));
	c = mix(c, c * vec3(0.92, 0.83, 0.68), spot * 0.36);
	// it was folded: three folds across, one along
	vec2 q = (p - rect.xy) / rect.zw;
	vec2 f = abs(fract(vec2(q.x * 4.0, q.y * 2.0) + 0.5) - 0.5) * rect.zw / vec2(4.0, 2.0);
	if (q.x > -0.03 && q.x < 1.03 && q.y > -0.05 && q.y < 1.05 && q.x * 4.0 > 0.5 && q.x * 4.0 < 3.5) {
		c *= 1.0 - 0.08 * exp(-f.x * 0.42) - 0.035 * exp(-f.x * 0.06);
	}
	if (q.y * 2.0 > 0.5 && q.y * 2.0 < 1.5) {
		c *= 1.0 - 0.08 * exp(-f.y * 0.42) - 0.035 * exp(-f.y * 0.06);
	}
	// darker towards its edges
	vec2 e = min(p - rect.xy + margin, rect.xy + rect.zw + margin - p);
	float in_ = min(e.x, e.y);
	c *= mix(vec3(0.80, 0.70, 0.55), vec3(1.0), smoothstep(-4.0, 150.0, in_ + 60.0 * (cloud - 0.5)));
	return c;
}
