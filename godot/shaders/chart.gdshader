shader_type spatial;
// X3: an island no boat has reached, drawn as plain land seen from far off, hazed towards `haze_col` (main.gd -> _chart_look):
// grass and dry grass, rock on steep ground, sand at the shore. Numbers: data/chart.json -> look.far_land.
render_mode cull_back;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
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
	float steep = clamp((1.0 - normalize(wn).y) * 2.2, 0.0, 1.0);
	vec3 g = mix(land_grass, land_dry, smoothstep(0.3, 0.75, mott));
	g = mix(g, land_rock * mix(0.8, 1.1, texture(noise_tex, wp.xz * 0.02 + wp.y * 0.03).r), smoothstep(0.5, 0.95, steep));
	g = mix(land_sand, g, smoothstep(0.2, 2.5, wp.y));
	g = mix(g, haze_col, haze);
	ALBEDO = pow(g, vec3(2.2));       // the colours are given as seen on screen
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
