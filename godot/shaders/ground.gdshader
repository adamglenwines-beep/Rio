shader_type spatial;
// Town paving: warm stone setts that stay crisp near the camera and melt into a calm,
// even stone tone further away, so the ground stops reading as noise towards the horizon.

uniform sampler2D col_tex : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D nrm_tex : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec3 tint : source_color = vec3(1.0);
uniform vec3 calm_col : source_color = vec3(0.60, 0.56, 0.50);
uniform float tex_scale = 0.3;
uniform float contrast = 0.6;
uniform float calm_start = 22.0;
uniform float calm_end = 85.0;
uniform sampler2D hgt_tex : hint_default_white, repeat_enable, filter_linear_mipmap_anisotropic;
uniform int parallax_mode = 0;
uniform float vertex_shade = 0.0;      // 1 = multiply the mesh's baked shading (vertex colour) in (W1 piazzas)
uniform float parallax_depth = 0.05;   // metres between sett tops and joints

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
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

uniform float weeds_on = 0.0;

void fragment() {
	vec2 uv = wpos.xz * tex_scale;
	float dist = length(wpos - CAMERA_POSITION_WORLD);
	float detail = 1.0 - smoothstep(calm_start, calm_end, dist);
	float pfade = 1.0 - smoothstep(18.0, 45.0, dist);
	float hshade = 1.0;
	if (parallax_mode > 0 && pfade > 0.0) {
		vec3 v = normalize(CAMERA_POSITION_WORLD - wpos);
		uv = parallax_uv(hgt_tex, uv, vec3(v.x, v.z, v.y), parallax_depth * tex_scale * pfade, parallax_mode);
		hshade = mix(1.0, mix(0.72, 1.04, texture(hgt_tex, uv).r), pfade);
	}
	vec3 tex = texture(col_tex, uv).rgb * tint * hshade;
	// pull the setts towards their average so joints are quieter
	vec3 col = mix(calm_col, tex, contrast * detail);
	// broad, soft patches: worn paths, damp, sun-bleached areas
	float m1 = texture(noise_tex, wpos.xz * 0.013).r;
	float m2 = texture(noise_tex, wpos.xz * 0.047 + vec2(0.37, 0.11)).g;
	col *= mix(0.90, 1.08, m1 * 0.65 + m2 * 0.35);
	col = mix(col, col * vec3(1.05, 1.0, 0.92), smoothstep(0.45, 0.8, m2) * 0.5);
	col *= mix(vec3(1.0), COLOR.rgb, vertex_shade);
	// beaten earth: darker, trodden, with weeds round the edge of the trodden middle
	float g1 = texture(noise_tex, wpos.xz * 0.045 + vec2(0.11, 0.43)).r;
	float g2 = texture(noise_tex, wpos.xz * 0.9).r;
	col *= vec3(0.64, 0.57, 0.47) * (0.75 + 0.5 * g2);
	float away = smoothstep(3.5, 9.0, distance(wpos.xz, vec2(57.0, 60.0)));
	float weeds = smoothstep(0.50, 0.62, g1 + (g2 - 0.5) * 0.45) * away * weeds_on;   // M1: weeds on the piazza's beaten earth only, not on lanes
	col = mix(col, vec3(0.115, 0.135, 0.045) * (0.6 + 0.9 * g2), weeds * 0.8);
	ALBEDO = col;
	NORMAL_MAP = texture(nrm_tex, uv).rgb;
	NORMAL_MAP_DEPTH = 0.7 * detail;
	ROUGHNESS = 0.92;
	SPECULAR = 0.3;
}
