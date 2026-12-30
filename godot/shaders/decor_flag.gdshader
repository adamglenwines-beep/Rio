shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;
// DECO1: a pennant of cotton on a rope (scripts/decor_view.gd). INSTANCE colour = its cloth, faded by sun and rain; INSTANCE_CUSTOM: r, g = its own chance numbers. COLOR.a of the mesh = how freely it swings.
uniform sampler2D weave : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D weave_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float now = 0.0;
varying flat vec2 own;
varying flat vec3 cloth;
varying float down;

void vertex() {
	own = INSTANCE_CUSTOM.rg;
	cloth = INSTANCE_CUSTOM.rgb * 0.0 + COLOR.rgb;
	down = UV.y;
	vec3 at = MODEL_MATRIX[3].xyz;
	float gust = 0.55 + 0.45 * sin(now * 0.37 + at.x * 0.09 + at.z * 0.07);
	float swing = (0.16 + 0.30 * gust * sin(now * (1.7 + own.x * 0.7) + own.y * 6.28 + at.x * 0.6 + at.z * 0.5)) * down;
	float curl = 0.05 * down * sin(now * (3.1 + own.y) + own.x * 6.28 + UV.x * 4.0) * gust;
	float y = VERTEX.y;
	VERTEX.z += -y * sin(swing) * 0.9 + curl;
	VERTEX.y = y * cos(swing);
	VERTEX.x += curl * 0.4;
	NORMAL = normalize(vec3(-curl * 3.0, sin(swing), cos(swing)));
}

void fragment() {
	vec2 uv = vec2(UV.x * 0.5 + own.x, UV.y * 0.7 + own.y);
	float w = dot(texture(weave, uv).rgb, vec3(0.333));
	vec3 c = cloth * (0.72 + 0.55 * w);
	c *= mix(0.80, 1.0, smoothstep(0.03, 0.10, UV.y));               // the hem over the rope, two layers thick
	c = mix(c, vec3(dot(c, vec3(0.33))) * vec3(1.12, 1.06, 0.95), 0.16 * smoothstep(0.35, 1.0, UV.y) + 0.10 * own.x);      // washed out towards the tip
	ALBEDO = c;
	NORMAL_MAP = texture(weave_n, uv).rgb;
	NORMAL_MAP_DEPTH = 0.5;
	ROUGHNESS = 1.0;
	BACKLIGHT = cloth * 0.55;                                         // the sun comes through thin cotton
}
