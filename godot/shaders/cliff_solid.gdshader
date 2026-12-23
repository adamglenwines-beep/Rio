shader_type spatial;
render_mode diffuse_lambert_wrap, specular_disabled;         // rough stone: light reaches a little round a corner (by ROUGHNESS), nothing shines
// D1 (plots, checks and cliffs run): the sea cliffs as solid rock (tools/cliffs/make_cliffs.py, scripts/cliffs.gd). What each point
// knows: UV = metres along the level line of its face and up it, UV2.x = 1 on the side of a step, UV2.y = 1 on the broken rock at the
// foot, COLOR.r = how much open air it sees, COLOR.g = smooth face or broken, COLOR.b = how much it is rock (0 at its edge, where it is
// under the ground), COLOR.a = how light the whole piece of rock is that it belongs to.
// Everything that looks like shape but is too fine for the points (cracks, thin beds, edges of slabs) comes out of slab_tex, the same
// tile the rock was pushed out by, so the two always agree. Numbers: data/cliff_look.json solid.look
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
#include "res://shaders/isles.gdshaderinc"
uniform sampler2D slab_tex : repeat_enable, filter_linear_mipmap_anisotropic;       // slope across the beds, slope along them, openness, tone
uniform sampler2D rock_tex : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D rock_nrm : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec2 slab_size = vec2(40.0, 80.0);
uniform vec2 slab_lean = vec2(0.93, 0.37);     // sine and cosine of the beds' lean
uniform float slab_slope = 1.6;
uniform vec2 slab_out = vec2(0.45, 1.25);      // how much the slabs stand out on smooth and on broken stretches
uniform sampler2D wear_tex : filter_linear, repeat_disable, hint_default_black;
uniform vec4 wear_rect = vec4(-140.0, -140.0, 0.0035714286, 0.0035714286);
uniform sampler2D cut_tex : filter_linear, repeat_disable, hint_default_black;
uniform vec4 cut_rect = vec4(-140.0, -140.0, 0.0035714286, 0.0035714286);
uniform sampler2D works_tex : filter_linear, repeat_disable, hint_default_black;     // piers, breakwalls, boat ramps, berths (Cliffs.keep_clear); lies as wear_tex
uniform float clear = 0.7;                     // how much more room it makes than what is built takes (metres each way)
uniform vec3 pale = vec3(0.47, 0.445, 0.40);
uniform vec3 dark = vec3(0.24, 0.232, 0.22);
uniform vec3 cream = vec3(0.62, 0.555, 0.44);
uniform vec3 rust = vec3(0.42, 0.27, 0.15);
uniform vec3 earth = vec3(0.29, 0.215, 0.135);         // what lies on level ledges and over the rock's rim: the bare earth of the ground beside it
uniform float rim_by = 0.6;                            // how far in it lies
uniform sampler2D dry_tex : source_color, repeat_enable, filter_linear_mipmap_anisotropic;      // the ground's own picture of it, and its size in metres
uniform float tile_near = 4.0;
uniform vec4 tones = vec4(0.9, 0.8, 0.8, 0.4);        // light and dark: by the slab, by the stretch of cliff, by streaks down the face, by the stone
uniform float piece_tone = 0.5;                        // and by the great piece
uniform vec3 green = vec3(0.12, 0.125, 0.05);
uniform float green_by = 0.75;
uniform float cream_by = 0.55;
uniform float rust_by = 0.35;
uniform float stains = 0.4;
uniform vec3 band = vec3(1.1, 0.95, 0.66);             // the stained band over the water: times the rock's colour
uniform vec3 band_at = vec3(0.6, 2.4, 0.7);            // from, to (metres over the sea), how strong
uniform float sky_share = 0.7;                         // the share of the sky's light and of light thrown back that the rock takes
uniform float sky_less = 0.55;                         // how much less of the sky's light a face takes that looks up
uniform float soft = 0.3;                              // how far light reaches round a corner
uniform float foot_flat = 0.7;                         // how flat and sharp the sides of the broken rock at the foot are
uniform float relief = 1.0;
uniform float clean = 0.35;                            // how much of its cracks a smooth face shows (1: all)
uniform float gaps = 0.9;
uniform float shade = 0.85;
uniform float grain = 0.75;
uniform float grain_bump = 0.6;
uniform vec2 grain_m = vec2(6.5, 2.4);                 // its size along the beds and across them
uniform vec3 own_light = vec3(0.0);
uniform float form = 0.6;                              // how much of it comes from one side (0: from everywhere alike)
uniform vec3 evening = vec3(1.0);                      // times the colour, while the sun is low
uniform vec3 crack = vec3(0.16, 0.12, 0.085);
uniform float wet_height = 0.0;
uniform float wet_dark = 0.66;
uniform float plain = 0.0;                             // 1: the bare shape, to judge it by
uniform float far_from = 20.0;
uniform float far_to = 90.0;
uniform float rock_fill_other = 0.0;
varying vec3 wp;
varying vec3 wn;
varying flat float mean;                               // how light the stone picture is as a whole
varying flat vec3 dry_mean;                            // and the picture of the earth

void vertex() {
	mean = dot(textureLod(rock_tex, vec2(0.5), 20.0).rgb, vec3(0.3, 0.55, 0.15));
	dry_mean = textureLod(dry_tex, vec2(0.5), 20.0).rgb;
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	// where people have trodden or built, the rock sinks out of the way
	// (the points of a flat face lie up to a few metres apart, so each looks a little way round itself too)
	vec3 spot = isle_spot(wp.xz);
	float worn = 0.0;
	float cut = 0.0;
	for (int i = 0; i < 5; i++) {
		vec2 p = spot.xy + (i == 0 ? vec2(0.0) : vec2(i < 3 ? clear : -clear, (i & 1) == 0 ? clear : -clear));
		worn = max(worn, textureLod(wear_tex, (p - wear_rect.xy) * wear_rect.zw, 0.0).r);
		cut = max(cut, textureLod(cut_tex, (p - cut_rect.xy) * cut_rect.zw, 0.0).r);
	}
	if (wp.y < 4.5) {
		cut = max(cut, textureLod(works_tex, (spot.xy - wear_rect.xy) * wear_rect.zw, 0.0).r - 0.3);       // only the low rock at the water
	}
	VERTEX.y -= 7.0 * spot.z * max(smoothstep(0.12, 0.4, worn), step(0.05, cut));
}

// One look at the slab tile, for a face along which a counts metres. up = the way a grows, on the face.
void slab_look(float a, float v, vec3 n, inout vec3 tilt, inout float open, inout float tone, inout float edge, inout float way, float w) {
	vec2 q = vec2(a * slab_lean.x - v * slab_lean.y, a * slab_lean.y + v * slab_lean.x);
	vec2 uv = q / slab_size;
	vec4 t = textureGrad(slab_tex, vec2(uv.x, uv.y + fract(floor(uv.x) * 0.6180339887)), dFdx(uv), dFdy(uv));
	// right on the crack between two repeats a card may read the wrong size of the picture: there the crack's own colour stands
	float f = fract(uv.x);
	t = mix(vec4(0.5, 0.5, 0.8, 0.46), t, smoothstep(0.7, 1.5, min(f, 1.0 - f) / max(length(vec2(dFdx(uv.x), dFdy(uv.x))), 1e-7)));
	vec2 g = (t.rg * 2.0 - 1.0) * slab_slope;
	// which way a grows: along the level line of the face, one way or the other
	vec3 lv = normalize(vec3(-n.z, 0.0, n.x) + vec3(1e-5, 0.0, 0.0));
	vec3 px = dFdx(wp);
	vec3 py = dFdy(wp);
	vec3 r1 = cross(py, n);
	vec3 r2 = cross(n, px);
	vec3 grow = (r1 * dFdx(a) + r2 * dFdy(a)) * sign(dot(px, r1));
	way = dot(grow, lv) < 0.0 ? -1.0 : 1.0;
	lv *= way;
	vec3 up = normalize(vec3(0.0, 1.0, 0.0) - n * n.y + vec3(1e-5, 0.0, 0.0));
	vec3 s = g.x * (lv * slab_lean.x - up * slab_lean.y) + g.y * (lv * slab_lean.y + up * slab_lean.x);
	tilt += s * w;
	edge += length(g) * w;
	open += t.b * w;
	tone += t.a * w;
}

void fragment() {
	float dist = length(CAMERA_POSITION_WORLD - wp);
	float far = smoothstep(far_from, far_to, dist);
	vec3 n = normalize(wn);
	float low = UV2.y;
	if (low > 0.01) {                                    // broken rock has flat sides and corners, not the slow round shape of the face
		vec3 f = normalize(cross(dFdx(wp), dFdy(wp)));
		n = normalize(mix(n, f * sign(dot(f, n)), low * foot_flat));
	}
	vec3 tilt = vec3(0.0);
	float open = 0.0;
	float tone = 0.0;
	float edge = 0.0;                                    // the steep side of a slab: it sees little of the sky, so it is dark, not blue
	float way = 1.0;                                     // which way the pattern grows along the face's level line
	slab_look(UV.x, UV.y, n, tilt, open, tone, edge, way, 1.0);
	float broken = COLOR.g;
	float busy = mix(clean, 1.0, smoothstep(0.05, 0.5, broken));       // some great faces are nearly bare
	tilt *= relief * mix(slab_out.x, slab_out.y, broken) * busy;
	// the broken rock at the foot: plain stone, or the beds would be drawn out over it like cloth
	tilt *= 1.0 - 0.9 * low;
	tone = mix(tone, 0.42, low);
	// and so on the sides of steps, on ledges and in gullies: there the beds are seen from another side
	float off_face = 0.75 * UV2.x;
	tilt *= 1.0 - off_face;
	tone = mix(tone, 0.36, off_face);
	open = mix(open, 0.85, off_face);
	float a = UV.x;
	float v = UV.y;
	// close by, the grain of the stone itself: a stone picture drawn out along the beds, so that its cracks run with them
	vec2 q = vec2(a * slab_lean.x - v * slab_lean.y, a * slab_lean.y + v * slab_lean.x);
	vec2 guv = vec2(q.y, -q.x) / grain_m;
	if (low > 0.5) {
		guv = (abs(n.y) > 0.6 ? wp.xz : vec2(abs(n.x) > abs(n.z) ? wp.z : wp.x, wp.y)) / grain_m.y;
	}
	vec2 gx = dFdx(guv);
	vec2 gy = dFdy(guv);
	vec3 lum = vec3(0.3, 0.55, 0.15);
	float g_far = dot(texture(rock_tex, guv * 0.31 + 0.37).rgb, lum) / mean;
	float g_near = 1.0;
	if (far < 1.0) {
		guv.x += fract(floor(guv.y) * 0.6180339887);            // every row of the picture is moved along, so that nothing repeats side by side
		g_near = mix(dot(textureGrad(rock_tex, guv, gx, gy).rgb, lum) / mean, 1.0, far);
		vec2 gn = (textureGrad(rock_nrm, guv, gx, gy).rg * 2.0 - 1.0) * grain_bump * (1.0 - far);
		vec3 lv = normalize(vec3(-n.z, 0.0, n.x) + vec3(1e-5, 0.0, 0.0)) * way;
		vec3 up = vec3(0.0, 1.0, 0.0);
		tilt -= (lv * slab_lean.y + up * slab_lean.x) * gn.x + (lv * slab_lean.x - up * slab_lean.y) * gn.y;
	}
	open = mix(open, 0.95, 0.85 * low);
	float gap = open;
	open = mix(1.0, open * open, gaps * busy);
	vec3 nn = normalize(n - (tilt - n * dot(tilt, n)));
	// ---- colour: two greys by the slab, streaks that run down the face, cream and a little rust
	// (what only some places need is looked up only there: dx, dy = how far the next dot of the screen is)
	vec2 dx = vec2(dFdx(a), dFdx(v));
	vec2 dy = vec2(dFdy(a), dFdy(v));
	vec2 wx = dFdx(wp.xz);
	vec2 wy = dFdy(wp.xz);
	float big = texture(noise_tex, wp.xz * 0.009 + wp.y * vec2(0.011, 0.007)).r;
	float st1 = texture(noise_tex, vec2(a * 0.21, v * 0.011)).r;
	float st2 = texture(noise_tex, vec2(a * 0.067 + 0.31, v * 0.0075 + 0.4)).r;
	float t = clamp(0.5 + (tone - 0.5) * tones.x + (big - 0.5) * tones.y + (st1 - 0.5) * tones.z + (g_far - 1.0) * tones.w, 0.0, 1.0);
	t = clamp(t + (COLOR.a - 0.5) * piece_tone, 0.0, 1.0);
	vec3 c = mix(dark, pale, t);
	c = mix(c, cream * (0.75 + 0.4 * t), cream_by * smoothstep(0.52, 0.74, st2 * 0.7 + st1 * 0.3));
	c = mix(c, rust * (0.7 + 0.6 * t), rust_by * smoothstep(0.62, 0.8, texture(noise_tex, vec2(a * 0.043 + 0.7, v * 0.013)).r));
	c *= mix(1.0, clamp(g_near * (0.6 + 0.4 * g_far), 0.3, 1.7), grain);
	// dark stains where water runs down, narrow, from high up on the face
	c *= 1.0 - stains * smoothstep(0.56, 0.74, st1 * 0.6 + texture(noise_tex, vec2(a * 0.55 + 0.13, v * 0.019)).r * 0.4) * smoothstep(0.35, 0.6, st2);
	c = mix(c * crack, c, open);
	float air = smoothstep(0.0, 0.65, COLOR.r);
	c *= mix(mix(crack, vec3(1.0), 0.35), vec3(1.0), mix(1.0, air, shade));
	// grass and small plants in the wider cracks, in clumps, high enough above the salt
	if (gap < 0.95 && wp.y > 3.0) {
		vec2 k = vec2(0.09, 0.06);
		float gn = textureGrad(noise_tex, vec2(a, v) * k + vec2(0.2, 0.0), dx * k, dy * k).r;
		float tuft = textureGrad(noise_tex, vec2(a, v) * 1.7, dx * 1.7, dy * 1.7).r;
		float gp = smoothstep(0.74, 0.44, gap + (tuft - 0.5) * 0.7) * smoothstep(0.52, 0.64, gn) * smoothstep(3.0, 9.0, wp.y) * green_by;
		c = mix(c, green * (0.35 + 1.5 * tuft), gp);
	}
	// earth on level ledges and at the edge, the same and in the same light as on the ground beside it
	float gr = 0.0;
	if (n.y > 0.35 && COLOR.b < 0.98 && wp.y > 1.5) {    // only where the rock ends, not in the middle of a face
		float n3 = textureGrad(noise_tex, wp.xz * 0.8, wx * 0.8, wy * 0.8).r;
		float n2 = textureGrad(noise_tex, wp.xz * 0.12, wx * 0.12, wy * 0.12).r;
		gr = smoothstep(0.84, 0.94, n.y + (n2 - 0.5) * 0.25 + (n3 - 0.5) * 0.3) * smoothstep(1.5, 4.0, wp.y);
		gr *= 1.0 - smoothstep(0.55, 0.9, COLOR.b);
		// earth washed over its rim in patches, so that it does not end like something cut out
		float rim = smoothstep(0.0, 0.14, rim_by - COLOR.b + (n3 - 0.5) * 0.35 + (n2 - 0.5) * 0.5) * smoothstep(0.35, 0.65, n.y) * smoothstep(1.5, 3.0, wp.y);
		gr = 0.9 * max(gr, rim);
		if (gr > 0.0) {
			float e = 1.3 / tile_near;
			vec3 grit = textureGrad(dry_tex, wp.xz * e + vec2(0.17, 0.43), wx * e, wy * e).rgb / dry_mean;
			c = mix(c, earth * grit * (0.8 + 0.4 * n3), gr);
		}
	}
	if (wp.y < band_at.y + 0.6) {                        // the foot, stained and wet
		c = mix(c, c * 0.55, smoothstep(0.25, -0.3, wp.y));
		float swash = wp.y + (textureGrad(noise_tex, vec2(a * 0.13, 0.7), vec2(dx.x * 0.13, 0.0), vec2(dy.x * 0.13, 0.0)).r - 0.5) * 1.2;
		c = mix(c, c * band, band_at.z * smoothstep(band_at.y, mix(band_at.x, band_at.y, 0.4), swash));
		if (wet_height > 0.0) {
			c = mix(c, c * vec3(wet_dark * 0.96, wet_dark, wet_dark * 1.04), smoothstep(wet_height, wet_height * 0.35, swash));
		}
	}
	NORMAL = normalize((VIEW_MATRIX * vec4(mix(nn, n, gr), 0.0)).xyz);
	if (plain > 0.5) {
		c = vec3(0.4) * mix(1.0, air, shade);
		NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	}
	c *= mix(evening, vec3(1.0), gr) * mix(vec3(1.0), vec3(1.07, 1.0, 0.9), off_face);       // (the sides of steps lie in shade, where light is blue)
	ALBEDO = c;
	// what looks up at the sky takes less of its light, or it would turn blue: the edges of slabs most of all, which stand in a crack
	float sky = 1.0 - sky_less * smoothstep(-0.15, 0.6, nn.y);
	AO = mix(sky_share * mix(0.35, 1.0, air) * mix(0.5, 1.0, open) * sky * (1.0 - 0.75 * smoothstep(0.2, 0.8, edge)), 1.0, gr);
	AO_LIGHT_AFFECT = 0.25;
	ROUGHNESS = soft * (1.0 - gr);
	SPECULAR = 0.0;                                      // without this the sky is mirrored in it (ROUGHNESS is low, for another reason): blue, and like satin
	// its own light by day comes mostly from the open side, so that a face in shade still has a light and a dark side, and clefts are deep
	float side = smoothstep(-0.75, 0.85, dot(nn, vec3(-0.30, 0.55, 0.78)));
	EMISSION = c * own_light * mix(1.0 - form, 1.0 + form, side) * mix(1.0 - form, 1.0, air) * (1.0 - gr);
	if (isle_n > 0 && rock_fill_other > 0.0 && (abs(wp.x) >= isle_home || abs(wp.z) >= isle_home)) {
		EMISSION += c * rock_fill_other;
	}
}
