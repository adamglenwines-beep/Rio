// Wall that uses a downloaded PBR texture set (colour, normal, roughness) as it is,
// with an optional tint and an optional second set for the ground floor.

uniform vec3 tint : source_color = vec3(1.0);
uniform float gain = 1.0;
uniform float fill = 0.0;             // own light, as a share of the colour: keeps shaded terrace walls from going black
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

uniform sampler2D hgt_tex : hint_default_white, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D g_hgt_tex : hint_default_white, repeat_enable, filter_linear_mipmap_anisotropic;
uniform bool has_hgt = false;
uniform bool g_has_hgt = false;
uniform int parallax_mode = 0;
uniform float parallax_depth = 0.06;   // metres between stone faces and joints

varying vec3 wpos;
varying vec3 wnrm;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize(mat3(MODEL_MATRIX) * NORMAL);
}


// Parallax: slide the texture by its height map so raised stones shift against the joints.
// mode 1 = offset limiting (one lookup, capped slide); mode 2 = occlusion (steps along the view ray).
vec2 parallax_uv(sampler2D ht, vec2 uv, vec3 vts, float depth_uv, int mode) {
	if (mode == 1) {
		float d = 1.0 - texture(ht, uv).r;
		return uv - vts.xy * d * depth_uv;
	}
	vec2 gx = dFdx(uv);
	vec2 gy = dFdy(uv);
	float layers = mix(28.0, 10.0, clamp(vts.z, 0.0, 1.0));
	float stp = 1.0 / layers;
	vec2 duv = vts.xy / max(vts.z, 0.22) * depth_uv * stp;
	vec2 p = uv;
	float ray = 0.0;
	float d = 1.0 - textureGrad(ht, p, gx, gy).r;
	float prev_d = d;
	for (int i = 0; i < 28; i++) {
		if (ray >= d) {
			break;
		}
		prev_d = d;
		p -= duv;
		ray += stp;
		d = 1.0 - textureGrad(ht, p, gx, gy).r;
	}
	float after = d - ray;
	float before = prev_d - (ray - stp);
	float w = clamp(after / (after - before - 0.0001), 0.0, 1.0);
	return p + duv * w;
}

void fragment() {
#ifdef BY_THE_CUT
	vec3 spot = isle_spot(wpos.xz);
	if (spot.z > 0.5 && texture(cut_tex, (spot.xy - cut_rect.xy) * cut_rect.zw).r > 0.5) {
		discard;
	}
#endif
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
	float pfade = 1.0 - smoothstep(18.0, 45.0, length(CAMERA_POSITION_WORLD - wpos));
	bool par = parallax_mode > 0 && pfade > 0.0 && !flat_face && (ground ? g_has_hgt : has_hgt);
	vec3 vw = normalize(CAMERA_POSITION_WORLD - wpos);
	vec3 vts = vec3(dot(vw, t_dir), dot(vw, b_dir), dot(vw, wnrm));
	float hshade = 1.0;
	if (ground) {
		vec2 guv = uv * 1.3;
		if (par) {
			guv = parallax_uv(g_hgt_tex, guv, vts, parallax_depth * tex_scale * 1.3 * pfade, parallax_mode);
			hshade = mix(1.0, mix(0.70, 1.04, texture(g_hgt_tex, guv).r), pfade);
		}
		col = texture(g_col_tex, guv).rgb * hshade;
		nm = texture(g_nrm_tex, guv).rgb * 2.0 - 1.0;
		rough = texture(g_rgh_tex, guv).r;
	} else {
		if (par) {
			uv = parallax_uv(hgt_tex, uv, vts, parallax_depth * tex_scale * pfade, parallax_mode);
			hshade = mix(1.0, mix(0.70, 1.04, texture(hgt_tex, uv).r), pfade);
		}
		col = texture(col_tex, uv).rgb * tint * gain * hshade;
		nm = texture(nrm_tex, uv).rgb * 2.0 - 1.0;
		rough = texture(rgh_tex, uv).r;
	}
	// a little shade tucked under the eaves, same as the drawn houses
	col *= mix(1.0, 0.78, smoothstep(top_y - 1.1, top_y - 0.1, wpos.y));
	nm.z = sqrt(max(0.0, 1.0 - dot(nm.xy, nm.xy)));         // V1: a picture of bumps packed for the card has no blue: worked out
	nm.xy *= normal_strength;
	vec3 wn = normalize(t_dir * nm.x + b_dir * nm.y + wnrm * max(nm.z, 0.2));
	NORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz);
	ALBEDO = col * COLOR.rgb;
	EMISSION = col * COLOR.rgb * fill;
	ROUGHNESS = rough;
	SPECULAR = 0.25;
}
