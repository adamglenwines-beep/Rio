shader_type sky;
// Painted sky: gradient, warm glow around the sun, soft clouds, stars at night, and a line of
// distant hills on the landward side so the town no longer sits on an empty horizon.
// Colours are set each hour by _apply_time() in main.gd.

uniform vec3 top_col : source_color = vec3(0.22, 0.47, 0.88);
uniform vec3 hor_col : source_color = vec3(0.72, 0.84, 0.96);
uniform vec3 glow_col : source_color = vec3(1.0, 0.8, 0.55);
uniform vec3 cloud_lit : source_color = vec3(1.0);
uniform vec3 cloud_shade : source_color = vec3(0.62, 0.68, 0.80);
uniform vec3 hill_col : source_color = vec3(0.30, 0.42, 0.34);
uniform vec3 ground_col : source_color = vec3(0.5, 0.5, 0.56);
uniform float night = 0.0;
uniform float cloud_cover = 0.5;
uniform vec2 cloud_offset = vec2(0.0);
uniform vec3 light_dir = vec3(0.0, 1.0, 0.0);   // V2: where the sun stands and its colour, given by main.gd: read from Godot's own lights (LIGHT0_...), the
uniform vec3 light_col = vec3(0.0);             // sky's light picture was made anew whenever the sun moved
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;

float hash(vec3 p) {
	p = fract(p * 0.3183099 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

void sky() {
	vec3 d = normalize(EYEDIR);
	float h = d.y;
	vec3 col = mix(hor_col, top_col, pow(clamp(h, 0.0, 1.0), 0.45));
	float sd = max(dot(d, light_dir), 0.0);
	col += glow_col * (pow(sd, 5.0) * 0.30 + pow(sd, 48.0) * 0.55);
	col += light_col * smoothstep(0.99935, 0.99965, sd) * 6.0;
	// stars
	if (night > 0.01 && h > 0.0) {
		vec3 g = floor(d * 190.0);
		float s = step(0.9965, hash(g)) * (0.5 + 0.5 * hash(g + 7.0));
		col += vec3(0.9, 0.95, 1.0) * s * night * smoothstep(0.02, 0.25, h);
	}
	// clouds, drawn as if on a flat layer high overhead
	if (h > 0.0) {
		vec2 uv = d.xz / (h + 0.14) * 0.10 + cloud_offset;
		float n = texture(noise_tex, uv).r * 0.58 + texture(noise_tex, uv * 2.7 + 0.31).g * 0.30 + texture(noise_tex, uv * 6.3 + 0.57).b * 0.12;
		float c = smoothstep(1.0 - cloud_cover, 1.0 - cloud_cover + 0.22, n) * smoothstep(0.015, 0.16, h);
		float thick = smoothstep(1.0 - cloud_cover, 1.0 - cloud_cover + 0.45, n);
		vec3 cc = mix(cloud_lit, cloud_shade, thick * 0.8) + glow_col * pow(sd, 3.0) * 0.35;
		col = mix(col, cc, c * 0.88);
	}
	// distant hills: two ridges, only on the landward side (north, -Z); open sea to the south
	float az = atan(d.x, -d.z);
	float land = smoothstep(2.05, 1.35, abs(az));
	float r_far = (0.045 + 0.110 * texture(noise_tex, vec2(az * 0.55 + 0.4, 0.31)).r + 0.030 * texture(noise_tex, vec2(az * 2.3, 0.72)).g) * land;
	float r_near = (0.008 + 0.085 * texture(noise_tex, vec2(az * 0.8 + 0.9, 0.63)).g + 0.022 * texture(noise_tex, vec2(az * 3.1, 0.15)).b) * land;
	col = mix(col, mix(hill_col, hor_col, 0.72), smoothstep(r_far + 0.003, r_far - 0.003, h) * land);
	col = mix(col, mix(hill_col, hor_col, 0.42), smoothstep(r_near + 0.003, r_near - 0.003, h) * land);
	col = mix(col, ground_col, smoothstep(0.0, -0.04, h));
	COLOR = col;
}
