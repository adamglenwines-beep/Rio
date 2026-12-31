shader_type spatial;
render_mode diffuse_lambert_wrap, specular_disabled;
// NEIGH1: the rock under the neighbour town: the stone, the colours and the wet foot of the island's own sea cliffs (shaders/cliff_solid.gdshader, the same pictures
// of real cliffs), laid from three sides, with dry grass on what is nearly level. COLOR.r = how much sky the place sees, COLOR.g = how broken the block is.
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
#include "res://shaders/shore_waves.gdshaderinc"
#include "res://shaders/first_pass.gdshaderinc"
uniform sampler2D smooth_c : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D smooth_n : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D beds_c : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D beds_n : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D dry_tex : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec3 pale = vec3(0.47, 0.445, 0.40);
uniform vec3 dark = vec3(0.24, 0.232, 0.22);
uniform vec3 cream = vec3(0.62, 0.555, 0.44);
uniform vec3 grass = vec3(0.20, 0.185, 0.075);
uniform vec3 dry = vec3(0.36, 0.29, 0.155);
uniform vec3 band = vec3(1.1, 0.95, 0.66);
uniform float wet_height = 0.7;
uniform float wet_dark = 0.6;
uniform float tile_m = 9.0;
uniform float bump = 1.0;
uniform float grass_from = 2.6;
varying vec3 wp;
varying vec3 wn;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	ROUGHNESS = 0.35;
	SPECULAR = 0.0;
	if (!FIRST_PASS) {
	vec3 g = normalize(wn);
	vec3 w = pow(abs(g), vec3(6.0));
	w /= w.x + w.y + w.z;
	// the beds lean: the pictures are laid on a little turned
	vec3 q = vec3(wp.x + wp.y * 0.32, wp.y - wp.x * 0.22 - wp.z * 0.16, wp.z + wp.y * 0.2) / tile_m;
	float n1 = texture(noise_tex, wp.xz * 0.05 + wp.y * vec2(0.031, 0.017)).r;
	float n2 = texture(noise_tex, wp.xz * 0.31 + wp.y * vec2(0.13, 0.19)).g;
	float br = smoothstep(0.35, 0.65, COLOR.g + (n1 - 0.5) * 0.8);
	vec3 c = vec3(0.0);
	vec3 tilt = vec3(0.0);
	for (int i = 0; i < 3; i++) {
		float k = i == 0 ? w.x : (i == 1 ? w.y : w.z);
		if (k < 0.04) {
			continue;
		}
		vec2 uv = i == 0 ? vec2(q.z, -q.y) : (i == 1 ? q.xz : vec2(q.x, -q.y));
		vec3 col = mix(texture(smooth_c, uv).rgb, texture(beds_c, uv * 1.5).rgb, br);
		vec2 b = mix(texture(smooth_n, uv).rg, texture(beds_n, uv * 1.5).rg, br) * 2.0 - 1.0;
		c += col * k;
		vec3 s = i == 0 ? vec3(0, 0, 1) : vec3(1, 0, 0);
		vec3 t = i == 1 ? vec3(0, 0, -1) : vec3(0, 1, 0);
		tilt += (s * b.x + t * b.y) * k;
	}
	vec3 nn = normalize(g + tilt * bump);
	float grey = dot(c, vec3(0.3, 0.55, 0.15)) / 0.42;
	float air = smoothstep(0.05, 0.75, COLOR.r);
	vec3 rock = mix(dark, pale, clamp(0.55 + (n1 - 0.5) * 1.3 + (COLOR.g - 0.5) * 0.35, 0.0, 1.0));
	rock = mix(rock, cream * 0.85, 0.45 * smoothstep(0.52, 0.72, n2 * 0.5 + n1 * 0.5));
	rock *= clamp(grey, 0.25, 1.8) * mix(vec3(1.0), c / max(dot(c, vec3(0.3, 0.55, 0.15)), 0.02), 0.45);
	rock *= mix(vec3(0.30, 0.27, 0.23), vec3(1.0), air);
	// dry grass and earth where it is nearly level, out of the spray's reach
	float lie = g.y + (n2 - 0.5) * 0.5 + (nn.y - g.y) * 0.4;
	float gr = smoothstep(0.70, 0.86, lie) * smoothstep(grass_from, grass_from + 1.4, wp.y + (n1 - 0.5) * 2.0);
	if (gr > 0.0) {
		vec3 grit = texture(dry_tex, wp.xz / 3.1).rgb;
		float tuft = texture(noise_tex, wp.xz * 0.9).r;
		vec3 gc = mix(dry, grass, smoothstep(0.42, 0.62, tuft * 0.6 + n1 * 0.4)) * (0.55 + 0.9 * dot(grit, vec3(0.6))) * mix(0.55, 1.0, air);
		rock = mix(rock, gc, gr);
		nn = normalize(mix(nn, g, gr * 0.7));
	}
	float swash = wp.y + (n2 - 0.5) * 1.1;
	rock = mix(rock, rock * band, 0.7 * smoothstep(2.4, 1.0, swash));
	rock = mix(rock, rock * vec3(wet_dark * 0.96, wet_dark, wet_dark * 1.04), smoothstep(wet_height, wet_height * 0.35, swash));
	rock = mix(rock, rock * 0.55, smoothstep(0.25, -0.3, wp.y));
	if (shore_beat.z > 0.5 && wp.y < 1.6) {
		vec3 ss = shore_spot(wp.xz);
		if (ss.z > 0.5) {
			rock = shore_on_rock(rock, wp.y, textureLod(shore_waves, ss.xy, 0.0).rg, texture(noise_tex, wp.xz * 0.017 + vec2(0.13, 0.57)).rgb, texture(noise_tex, wp.xz * 0.23).rgb);
		}
	}
	NORMAL = normalize((VIEW_MATRIX * vec4(nn, 0.0)).xyz);
	ALBEDO = rock;
	AO = mix(0.35, 1.0, air);
	AO_LIGHT_AFFECT = 0.2;
	}
}
