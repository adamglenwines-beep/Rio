shader_type spatial;
// X3: an island no boat has reached, drawn as an old sea chart (main.gd -> _chart_look). Parchment
// mottled with the noise texture, brown contour lines every contour_m metres of height, a dark
// inked band along the coast, and fine hatching on steep ground. Numbers: data/chart.json -> look.
render_mode cull_back;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec3 paper = vec3(0.86, 0.79, 0.62);
uniform vec3 paper_dark = vec3(0.74, 0.64, 0.46);
uniform vec3 ink = vec3(0.30, 0.20, 0.12);
uniform vec3 contour = vec3(0.55, 0.40, 0.26);
uniform float contour_m = 6.0;
uniform float coast_m = 0.9;
uniform float hatch = 0.55;
// v1.282: land = 1 draws the island as plain land seen from far off (no chart lines), hazed towards `haze_col`
uniform float land = 0.0;
uniform float haze = 0.35;
uniform vec3 land_grass = vec3(0.30, 0.34, 0.20);
uniform vec3 land_dry = vec3(0.46, 0.41, 0.27);
uniform vec3 land_rock = vec3(0.50, 0.46, 0.40);
uniform vec3 land_sand = vec3(0.70, 0.64, 0.52);
uniform vec3 haze_col = vec3(0.55, 0.66, 0.78);
varying vec3 wp;
varying vec3 wn;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	float mott = texture(noise_tex, wp.xz * 0.006).r * 0.6 + texture(noise_tex, wp.xz * 0.05).r * 0.4;
	vec3 c = mix(paper, paper_dark, smoothstep(0.35, 0.8, mott));
	// contour lines: thin, drawn the same width on screen whatever the distance
	float h = wp.y / contour_m;
	float fw = max(fwidth(h), 0.0005);
	float line = 1.0 - smoothstep(0.0, 1.5 * fw, abs(fract(h + 0.5) - 0.5));
	c = mix(c, contour, line * 0.85 * step(0.4, wp.y));
	// the inked coast, and the sea floor below it washed pale
	float coast = 1.0 - smoothstep(0.0, coast_m, abs(wp.y - 0.15));
	c = mix(c, ink, coast * 0.9);
	c = mix(c, paper * 0.92, step(wp.y, -0.3) * 0.6);
	// hatching on steep ground: diagonal strokes, more of them the steeper it is
	float steep = clamp((1.0 - normalize(wn).y) * 2.2, 0.0, 1.0);
	float stroke = abs(fract((wp.x + wp.z) * 0.55) - 0.5);
	float sw = max(fwidth((wp.x + wp.z) * 0.55), 0.001);
	float hat = (1.0 - smoothstep(0.08, 0.08 + 1.5 * sw, stroke)) * steep * hatch;
	c = mix(c, ink, hat * 0.6);
	if (land > 0.0) {
		vec3 g = mix(land_grass, land_dry, smoothstep(0.3, 0.75, mott));
		g = mix(g, land_rock * mix(0.8, 1.1, texture(noise_tex, wp.xz * 0.02 + wp.y * 0.03).r), smoothstep(0.5, 0.95, steep));
		g = mix(land_sand, g, smoothstep(0.2, 2.5, wp.y));
		g = mix(g, haze_col, haze);
		c = mix(c, pow(g, vec3(2.2)), land);       // the colours are given as seen on screen
	}
	ALBEDO = c;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
