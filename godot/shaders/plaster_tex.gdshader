shader_type spatial;
// Wall that uses a downloaded PBR texture set (colour, normal, roughness) as it is,
// with an optional tint and an optional second set for the ground floor.

uniform vec3 tint : source_color = vec3(1.0);
uniform float gain = 1.0;
uniform float tex_scale = 0.35;
uniform float base_y = 0.0;
uniform float top_y = 9.0;
uniform float ground_h = 0.0;
uniform float normal_strength = 1.0;
uniform sampler2D col_tex : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D nrm_tex : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D rgh_tex : hint_default_white, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D g_col_tex : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D g_nrm_tex : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D g_rgh_tex : hint_default_white, repeat_enable, filter_linear_mipmap_anisotropic;

varying vec3 wpos;
varying vec3 wnrm;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	vec3 an = abs(wnrm);
	bool flat_face = an.y > 0.7;
	vec3 t_dir = flat_face ? vec3(1.0, 0.0, 0.0) : normalize(vec3(an.z, 0.0, an.x));
	vec3 b_dir = flat_face ? vec3(0.0, 0.0, 1.0) : vec3(0.0, 1.0, 0.0);
	vec2 uv = vec2(dot(wpos, t_dir), dot(wpos, b_dir)) * tex_scale;
	float h = wpos.y - base_y;
	bool ground = ground_h > 0.0 && h < ground_h;

	vec3 col;
	vec3 nm;
	float rough;
	if (ground) {
		col = texture(g_col_tex, uv * 1.3).rgb;
		nm = texture(g_nrm_tex, uv * 1.3).rgb * 2.0 - 1.0;
		rough = texture(g_rgh_tex, uv * 1.3).r;
	} else {
		col = texture(col_tex, uv).rgb * tint * gain;
		nm = texture(nrm_tex, uv).rgb * 2.0 - 1.0;
		rough = texture(rgh_tex, uv).r;
	}
	// a little shade tucked under the eaves, same as the drawn houses
	col *= mix(1.0, 0.78, smoothstep(top_y - 1.1, top_y - 0.1, wpos.y));
	nm.xy *= normal_strength;
	vec3 wn = normalize(t_dir * nm.x + b_dir * nm.y + wnrm * max(nm.z, 0.2));
	NORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz);
	ALBEDO = col * COLOR.rgb;
	ROUGHNESS = rough;
	SPECULAR = 0.25;
}
