shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;
// DECO1, made anew for DECO2: a pennant of cotton sewn round a line, with a tassel at its tip (tools/kit/props/decor.py makes it, scripts/decor_view.gd hangs it). INSTANCE colour = its cloth, faded by sun and rain;
// INSTANCE_CUSTOM: r, g = its own chance numbers, b = which of `yarn` its tassel is of. COLOR of the mesh: r = 1 tassel, g = 1 white yarn or lace, b = shade, a = how freely it swings. UV = metres on the cloth; UV2 = metres from the slanted edge, share of the height.
uniform sampler2D weave : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D weave_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float now = 0.0;
uniform vec3 yarn[12];
uniform vec3 lace = vec3(0.80, 0.75, 0.63);
varying flat vec2 own;
varying flat vec3 cloth;
varying flat vec3 tuft;
varying vec4 part;

void vertex() {
	own = INSTANCE_CUSTOM.rg;
	cloth = INSTANCE_COLOR_;
	tuft = yarn[int(INSTANCE_CUSTOM.b + 0.5)];
	part = COLOR_MESH_;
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
