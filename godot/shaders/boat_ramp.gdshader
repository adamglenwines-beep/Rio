shader_type spatial;
// Y6 (26 Dec 2026): the stones, timbers and iron of a boat ramp, the mooring bollards and the hand winch (scripts/boat_ramp.gd), all in one draw.
// COLOR.rgb = the stone's own colour with the shade in the joints, COLOR.a = how clean it is (0 = dirt in the joints).
// CUSTOM0 = xyz: a shift of its own for every stone, so that no two show the same patch of the picture; w: 0 stone, 1 wood, 2 iron.
// Wood takes its picture by UV (along the grain), stone from three sides. What lies low over the sea is dark, wet and green. Numbers: data/boat_ramp.json.

uniform sampler2D col_tex : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D nrm_tex : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D wood_tex : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D wood_nrm : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform float tex_scale = 1.25;
uniform vec3 tex_mean : source_color = vec3(0.5, 0.42, 0.32);
uniform float detail = 0.8;
uniform float bump = 1.1;
uniform float grain = 0.0;                   // a bollard's granite: fine light and dark grains
uniform float wet_high = -100.0;             // metres over the sea
uniform float ragged = 0.2;
uniform float wet_dark = 0.4;
uniform float weed_share = 0.6;
uniform float specks = 0.5;
uniform vec3 olive : source_color = vec3(0.3, 0.29, 0.13);
uniform vec3 weed_col : source_color = vec3(0.16, 0.2, 0.06);
uniform vec3 dirt_col : source_color = vec3(0.24, 0.19, 0.13);
uniform vec3 iron_col : source_color = vec3(0.1, 0.07, 0.055);
uniform vec3 rust_col : source_color = vec3(0.3, 0.13, 0.06);
uniform vec3 wood_tint : source_color = vec3(0.92, 0.84, 0.76);

varying vec3 tp;
varying vec3 wn;
varying vec3 wp;
varying flat float kind;
varying flat vec3 own;

void vertex() {
	tp = (MODEL_MATRIX * vec4(VERTEX, 0.0)).xyz * tex_scale + CUSTOM0.xyz * 9.0;
	wn = MODEL_NORMAL_MATRIX * NORMAL;
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	COLOR.rgb = pow(COLOR.rgb, vec3(2.2));      // (written down as they look; reckoned with as light)
	kind = CUSTOM0.w;
	own = CUSTOM0.xyz;
}

void fragment() {
	vec3 n = normalize(wn);
	float rough = 0.93;
	float spec = 0.25;
	vec3 c;
	vec3 nn = n;
	if (kind < 0.5) {
		vec3 w = pow(abs(n), vec3(4.0));
		w /= (w.x + w.y + w.z);
		vec3 t = texture(col_tex, tp.zy).rgb * w.x + texture(col_tex, tp.xz).rgb * w.y + texture(col_tex, tp.xy).rgb * w.z;
		const vec3 LUM = vec3(0.2126, 0.7152, 0.0722);
		float l = dot(t, LUM) / max(0.001, dot(tex_mean, LUM));
		vec3 hue = t / max(0.001, dot(t, LUM)) / (tex_mean / max(0.001, dot(tex_mean, LUM)));
		c = COLOR.rgb * mix(vec3(1.0), l * mix(vec3(1.0), hue, 0.2), detail);
		if (grain > 0.0) {
			vec3 g3 = texture(noise_tex, tp.xy * 3.1).rgb * w.z + texture(noise_tex, tp.zy * 3.1).rgb * w.x + texture(noise_tex, tp.xz * 3.1).rgb * w.y;
			vec3 g4 = texture(noise_tex, tp.xy * 7.3).rgb * w.z + texture(noise_tex, tp.zy * 7.3).rgb * w.x + texture(noise_tex, tp.xz * 7.3).rgb * w.y;
			c *= 1.0 + grain * ((g3.r - 0.5) * 0.9 + (g4.g - 0.5) * 1.3);
		}
		// dust and old sand in the joints and corners
		float d = texture(noise_tex, wp.xz * 0.9).r;
		c = mix(dirt_col * (0.6 + 0.6 * d), c, smoothstep(0.0, 1.0, COLOR.a + (d - 0.5) * 0.35));
		vec3 tx = texture(nrm_tex, tp.zy).xyz * 2.0 - 1.0;
		vec3 ty = texture(nrm_tex, tp.xz).xyz * 2.0 - 1.0;
		vec3 tz = texture(nrm_tex, tp.xy).xyz * 2.0 - 1.0;
		tx = vec3(tx.xy * bump + n.zy, n.x);
		ty = vec3(ty.xy * bump + n.xz, n.y);
		tz = vec3(tz.xy * bump + n.xy, n.z);
		nn = normalize(tx.zyx * w.x + ty.xzy * w.y + tz.xyz * w.z);
	} else if (kind < 1.5) {
		vec3 t = texture(wood_tex, UV).rgb;
		float grey = dot(t, vec3(0.33));
		c = mix(t, vec3(grey) * vec3(1.05, 1.0, 0.93), 0.45) * wood_tint * COLOR.rgb;
		c *= 0.8 + 0.5 * texture(noise_tex, UV * vec2(0.7, 2.3) + own.xy).r;
		rough = 0.88;
	} else {
		float r1 = texture(noise_tex, tp.xz * 1.1 + tp.yy).r * 0.6 + texture(noise_tex, tp.xy * 3.7).g * 0.4;
		c = mix(iron_col, rust_col, smoothstep(0.38, 0.62, r1)) * COLOR.rgb;
		rough = 0.72;
		spec = 0.4;
	}
	// the sea: wet and dark, a green film below, weed and barnacles lowest
	if (wp.y < wet_high + 0.5) {
		float e1 = texture(noise_tex, wp.xz * 0.21 + own.xy * 0.02).r - 0.5;
		float e2 = texture(noise_tex, wp.xz * 1.3).g - 0.5;
		float up = wp.y - (e1 * 1.7 + e2 * 0.7 + (own.x - 0.5) * 0.45) * ragged;        // (stone by stone, with drips between them)
		float wet = 1.0 - smoothstep(wet_high - 0.07, wet_high + 0.05, up);
		float film = 1.0 - smoothstep(wet_high * weed_share * 0.35, wet_high * weed_share + 0.12, up);
		float patchy = texture(noise_tex, wp.xz * 0.8 + 0.37).b;
		float weed = film * smoothstep(0.45, 0.75, patchy + 0.35 * film + (1.0 - COLOR.a) * 0.35);
		float lum = dot(c, vec3(0.3, 0.6, 0.1));
		c = mix(c, c * wet_dark, wet);
		c = mix(c, olive * (0.25 + lum * 1.5), film * 0.72);
		c = mix(c, weed_col * (0.35 + 0.9 * texture(noise_tex, wp.xz * 5.0).r), weed * 0.8);
		float b = texture(noise_tex, wp.xz * 6.7 + wp.yy * 3.0).b;
		float where_ = texture(noise_tex, wp.xz * 0.45 + 0.71).g;
		float shell = smoothstep(0.735, 0.79, b) * smoothstep(0.5, 0.62, where_) * film * specks;
		c = mix(c, vec3(0.42, 0.40, 0.34), shell);
		rough = mix(rough, 0.3 + 0.25 * weed + 0.3 * shell, wet);
		spec = mix(spec, 0.5, wet);
	}
	ALBEDO = c;
	NORMAL = normalize((VIEW_MATRIX * vec4(nn, 0.0)).xyz);
	ROUGHNESS = rough;
	SPECULAR = spec;
}
