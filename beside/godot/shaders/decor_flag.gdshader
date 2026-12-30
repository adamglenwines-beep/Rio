shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;
// DECO1, made anew for DECO2: a pennant of cotton sewn round a line, with a tassel at its tip (tools/kit/props/decor.py makes it, scripts/decor_view.gd hangs it). INSTANCE_CUSTOM: r, g = its own chance numbers,
// b, a = which of the colours `dye` its cloth and its tassel are of. COLOR of the mesh: r = 1 tassel, g = 1 white yarn or lace, b = shade, a = how freely it swings. UV = metres on the cloth; UV2 = metres from the slanted edge, share of the height.
uniform sampler2D weave : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D weave_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float now = 0.0;
uniform vec3 dye[32];
uniform vec3 lace = vec3(0.84, 0.78, 0.66);
varying flat vec2 own;
varying flat vec3 cloth;
varying flat vec3 tuft;
varying vec4 part;

void vertex() {
	own = INSTANCE_CUSTOM.rg;
	cloth = dye[int(INSTANCE_CUSTOM.b + 0.5)] * (0.84 + 0.22 * own.x);
	tuft = dye[int(INSTANCE_CUSTOM.a + 0.5)];
	part = COLOR;
	vec3 at = MODEL_MATRIX[3].xyz;
	float down = part.a;
	float gust = 0.55 + 0.45 * sin(now * 0.37 + at.x * 0.09 + at.z * 0.07);
	float swing = (0.16 + 0.30 * gust * sin(now * (1.7 + own.x * 0.7) + own.y * 6.28 + at.x * 0.6 + at.z * 0.5)) * down;
	float curl = 0.05 * down * sin(now * (3.1 + own.y) + own.x * 6.28 + VERTEX.x * 12.0) * gust;
	float y = VERTEX.y;
	VERTEX.z += -y * sin(swing) * 0.9 + curl;
	VERTEX.y = y * cos(swing);
	VERTEX.x += curl * 0.4;
	NORMAL = normalize(NORMAL + vec3(-curl * 3.0, sin(swing), 0.0));
}

void fragment() {
	vec2 cut = UV2;
	float yarn = step(0.5, part.r);
	float white = step(0.5, part.g);
	// the cloth: its weave, a turned and stitched hem along both edges and over the line, washed out by sun and rain, most at its foot and along its folds
	vec2 uv = UV * 2.6 + own * 3.0;
	float w = dot(texture(weave, uv).rgb, vec3(0.333));
	float blot = dot(texture(weave, UV * 0.33 + own.yx).rgb, vec3(0.333));
	vec3 c = cloth * (0.70 + 0.58 * w) * (0.86 + 0.26 * blot);
	float hem = 1.0 - smoothstep(0.011, 0.0125, cut.x);
	float seam = (1.0 - smoothstep(0.0006, 0.0018, abs(cut.x - 0.0118))) + (1.0 - smoothstep(0.004, 0.010, abs(cut.y - 0.045)));
	float grey = dot(c, vec3(0.30, 0.55, 0.15));
	c = mix(c, vec3(grey) * vec3(1.16, 1.08, 0.94) + 0.012, 0.10 + 0.14 * smoothstep(0.3, 1.0, cut.y) + 0.10 * own.x);
	c *= mix(1.0, 1.10, hem) * mix(1.0, 0.66, clamp(seam, 0.0, 1.0));
	// the tassel: threads, dark between them
	float threads = 0.92 + 0.26 * sin(UV.x * 88.0) + 0.09 * sin(UV.x * 251.0);
	float far = smoothstep(0.02, 0.12, fwidth(UV.x));
	vec3 t = mix(tuft, lace, white) * mix(threads, 0.92, far);
	ALBEDO = mix(mix(c, lace * (0.80 + 0.30 * w), white), t, yarn) * part.b;
	if (yarn < 0.5) {
		NORMAL_MAP = texture(weave_n, uv).rgb;
		NORMAL_MAP_DEPTH = 0.5 * (1.0 - white);
	} else {
		NORMAL_MAP = vec3(0.5, 0.5, 1.0);
	}
	ROUGHNESS = 1.0;
	BACKLIGHT = mix(cloth * 0.5, (white > 0.5 ? lace : tuft) * 0.35, yarn);                       // the sun comes through thin cotton
}
