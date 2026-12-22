// Painted shutters and doors with baked detail (v1.311). The picture holds neutral paint over
// brown wood; this colours only the paint, in the house's own colour. `m`: red = where the paint
// is, green = roughness, blue = what shines at night (shop panes, fanlights).
// fade and wear mean the same as in painted_wood.gdshader (kit.json -> rules.paint).
shader_type spatial;

global uniform float house_lamps;

uniform vec3 paint : source_color = vec3(0.2, 0.4, 0.25);
uniform float wear : hint_range(0.0, 1.0) = 0.25;
uniform float fade : hint_range(0.0, 1.0) = 0.0;
uniform vec3 lamp_colour : source_color = vec3(1.0, 0.70, 0.36);
uniform sampler2D c_tex : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D n_tex : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D m_tex : filter_linear_mipmap_anisotropic;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;

varying vec3 opos;
varying vec2 seed;

void vertex() {
	opos = VERTEX;
	vec3 o = MODEL_MATRIX[3].xyz;
	seed = fract(vec2(o.x * 0.731 + o.y * 0.377, o.z * 0.613 + o.y * 0.193)) * 9.0;
}

void fragment() {
	vec3 t = texture(c_tex, UV).rgb;
	vec3 m = texture(m_tex, UV).rgb;
	float g = dot(t, vec3(0.333)) / 0.62;
	g = mix(g, 0.88 * pow(g, 1.4), m.r);                     // deeper shade between slats and boards, as real gaps have
	vec2 q = opos.xy + seed;
	float n = texture(noise_tex, vec2(q.x * 1.9, q.y * 0.22)).r * 0.55 + texture(noise_tex, q * 0.9).g * 0.45;
	float low = smoothstep(1.2, 0.0, opos.y);
	float w = wear * (0.7 + 0.45 * low);
	float chip = smoothstep(1.0 - w * 0.85, 1.0 - w * 0.85 + 0.16, n);
	vec3 col = paint * g;
	col = mix(col, mix(vec3(dot(col, vec3(0.333))), vec3(0.8, 0.8, 0.76), 0.25), fade * (0.55 + 0.35 * n));
	col = mix(col, vec3(0.31, 0.25, 0.19) * g, chip * 0.8);
	ALBEDO = mix(t, col, m.r) * COLOR.rgb;
	NORMAL_MAP = texture(n_tex, UV).rgb;
	ROUGHNESS = mix(m.g, 0.95, max(chip, fade * 0.5) * m.r);
	SPECULAR = 0.35;
	EMISSION = lamp_colour * m.b * m.b * house_lamps * 1.8;
}
