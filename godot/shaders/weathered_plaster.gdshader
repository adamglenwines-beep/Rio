shader_type spatial;
// L2 (stone and quay run): the plaster of the chapel, the churches and other placed buildings (scripts/weathering.gd, numbers in
// data/hill_look.json plaster). The model's own plaster picture and colour, and over it: stains washed down from under the eaves,
// grime at the foot, faint patches, and small places where the plaster has gone and stone shows.
#include "res://shaders/plaster_break.gdshaderinc"
#include "res://shaders/brush.gdshaderinc"
uniform vec4 albedo : source_color = vec4(1.0);
uniform sampler2D col_tex : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D nrm_tex : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D rgh_tex : hint_default_white, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform sampler2D stone_tex : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec3 stone_tint = vec3(1.0);
uniform vec3 under_col = vec3(0.6, 0.5, 0.38);
uniform vec3 grime = vec3(0.5, 0.46, 0.38);
uniform float bump_k = 1.0;        // BRUSH1: the model's own strength of bumps and roughness, for a building that gets nothing but the brush marks
uniform float rough_k = 1.0;
uniform float eave = 3.6;          // height of the side walls' top
uniform float rise = 0.0;          // how much higher the gable's top gets for each metre in from its corner
uniform float half_w = 3.0;
uniform float stain = 0.6;         // strength of the stains under the eaves
uniform float foot_k = 0.6;        // of the grime at the foot
uniform float faint = 0.5;         // of the faint patches
uniform float gone = 0.5;          // how much plaster has fallen off: 0 none, 1 a lot
varying vec3 lp;
varying vec3 ln;
varying float place;

void vertex() {
	lp = VERTEX;
	ln = NORMAL;
	place = fract(dot(floor(MODEL_MATRIX[3].xz), vec2(0.371, 0.617))) * 17.0;
}

void fragment() {
	vec3 col = texture(col_tex, UV).rgb * albedo.rgb;
	ROUGHNESS = texture(rgh_tex, UV).g * rough_k;
	NORMAL_MAP = texture(nrm_tex, UV).rgb;
	NORMAL_MAP_DEPTH = bump_k;
	vec3 an = abs(ln);
	vec2 uv = vec2(an.x > an.z ? lp.z : lp.x, lp.y) + vec2(place + (an.x > an.z ? 5.3 : 0.0) + (ln.x + ln.z > 0.0 ? 2.1 : 0.0), 0.0);
	vec2 dx = dFdx(uv);
	vec2 dy = dFdy(uv);
	vec3 n1 = texture(noise_tex, uv * 0.06 + vec2(0.19, 0.43)).rgb;
	vec3 n2 = texture(noise_tex, uv * 0.21 + vec2(0.57, 0.08)).rgb;
	vec3 n3 = texture(noise_tex, uv * vec2(0.9, 0.05)).rgb;
	float top = eave + (an.z > an.x ? rise * max(0.0, half_w - abs(lp.x)) : 0.0);
	float below = top - lp.y;
	float low = smoothstep(1.6, 0.0, lp.y);
	float m = n1.g * 0.5 + n2.b * 0.5 + low * 0.07 + smoothstep(0.7, 0.1, half_w - abs(lp.x)) * 0.02;
	float mx = dFdx(m);
	float my = dFdy(m);
	float paint = 1.0;                      // BRUSH1: 0 where the plaster is gone
	if (wall_broken > 0.5 && an.y < 0.5) {
		// faint patches: chalkier here, warmer and deeper there
		col = mix(col, col * vec3(1.10, 1.10, 1.09) + 0.02, smoothstep(0.50, 0.66, n1.r) * faint);
		col = mix(col, col * vec3(0.80, 0.75, 0.67), smoothstep(0.46, 0.68, n2.r * 0.6 + n1.b * 0.4) * faint);
		// under the eaves: a soft dark band, and long thin streaks running out of it
		float band = smoothstep(0.75, 0.0, below + (n2.g - 0.5) * 0.7) * step(-0.1, below);
		float run = smoothstep(0.47, 0.66, n3.r) * smoothstep(2.6, 0.2, below + (n3.g - 0.5) * 1.5) * step(-0.1, below);
		col = mix(col, col * grime, clamp(band * 0.75 + run * 0.65, 0.0, 1.0) * stain);
		// at the foot: damp, splashed earth, a ragged top edge
		float ft = smoothstep(1.25, 0.05, lp.y + (n2.r - 0.5) * 1.3 + (n3.b - 0.5) * 0.5);
		col = mix(col, col * grime * vec3(0.98, 1.0, 0.94), ft * foot_k);
		if (gone > 0.0) {
			vec4 b = plaster_break(noise_tex, m, 0.80 - 0.16 * gone, uv, dx, dy, mx, my);
			vec3 st = textureGrad(stone_tex, uv * 0.42, dx * 0.42, dy * 0.42).rgb * stone_tint;
			vec3 in_c = mix(st, under_col * (0.75 + 0.5 * n2.r), b.y * 0.85);
			col = mix(col, col * 1.08 + vec3(0.035, 0.034, 0.030), b.z * 0.7);
			col = mix(col, in_c, b.x);
			paint = 1.0 - b.x;
			col *= b.w < 0.0 ? 1.0 + 0.55 * b.w : 1.0 + 0.16 * b.w;
			NORMAL_MAP_DEPTH = mix(1.0, 0.4, b.x);
		}
	}
	if (an.y < 0.5) {                       // BRUSH1: the strokes of the lime brush
		vec3 br = brush_marks(uv, dx, dy, n2.g * 0.6 + n1.b * 0.4, paint);
		col *= br.z;
		vec3 lean = (an.x > an.z ? vec3(0.0, 0.0, br.x) : vec3(br.x, 0.0, 0.0)) + vec3(0.0, br.y, 0.0);
		NORMAL = normalize(NORMAL - mat3(VIEW_MATRIX) * mat3(MODEL_MATRIX) * lean);
	}
	ALBEDO = col * COLOR.rgb;
}
