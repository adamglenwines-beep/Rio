shader_type spatial;
render_mode blend_mul, depth_draw_never, cull_disabled, fog_disabled, ambient_light_disabled, specular_disabled, skip_vertex_transform;
// V10 (25 and 26 Dec 2026): where a painted house's wall meets the ground (scripts/soft_foot.gd). Three things, each soft and uneven:
//  - a shade in the corner of wall and ground, gone within 20 to 30 cm, up the wall and out over the ground;
//  - a low stain of damp and dirt on the plaster or the stone;
//  - soil on the ground along it; on paving only in the joints between the stones, which stay as they are.
// It is multiplied with what is there and only darkens it: the wall's own light, shade and stains show through, by day and by lamplight.
// Try 3 (26 Dec): it knows where the sun falls. In the shade the game's own soft dark in corners (contact_shade in Look) is as dark as Adam wants the join; in the
// sun that dark is weak and the wall ended in a clean edge. So close by there are two strengths, one in the shade and one (`sunny`) where the sun falls on it:
// EMISSION is the shade's, and light() takes the difference off where the sun comes through. All of it together never goes below `least` (Adam, 26 Dec: 25 to 45 % darker at the join, never half).
// Numbers: data/soft_foot.json.
// UV.x = metres along the wall; UV.y = on the wall: metres above the ground; on the ground: 0 at the wall to 1 at the outer edge.
// UV2.x = 1 on the wall, 0 on the ground; UV2.y = on the wall: metres above the floor of the house; on the ground: metres to the outer edge.
// COLOR.r = how much (0 to 1), COLOR.g = 1 where the wall is stone up to its low stone foot's top, COLOR.b = 1 on a lane's paving, COLOR.a = 0 on a wall of bare stone (KA1).

uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform sampler2D map_tex : repeat_enable, filter_linear_mipmap;     // the lanes' paving: red = height, blue = joint (the same as in paving.gdshader)
uniform float paving_scale = 0.5;
uniform vec3 plaster = vec3(0.6, 0.49, 0.36);
uniform vec3 moss = vec3(0.55, 0.6, 0.38);
uniform vec3 stone = vec3(0.62, 0.56, 0.44);
uniform vec3 bare_stone = vec3(0.8, 0.77, 0.69);      // KA1: the damp on a wall of bare stone, and its greenish spots: only a little darker than the stone
uniform vec3 bare_moss = vec3(0.74, 0.78, 0.62);
uniform vec2 bare_k = vec2(0.6, 0.9);                // how high it may climb there, metres, and how much of it shows
uniform vec3 shade_col = vec3(0.4, 0.33, 0.24);
uniform vec3 soil = vec3(0.5, 0.41, 0.29);
uniform vec3 joint_soil = vec3(0.5, 0.45, 0.3);
uniform vec4 k = vec4(0.62, 0.3, 0.95, 0.95);       // how high the stain, how far the shade, strength of the stain on the wall, of the soil on the ground
uniform vec4 damp = vec4(0.25, 0.16, 1.0, 0.0);      // Y3: the least height of the damp as a share of the most; how quickly that changes along the wall; how blotchy it goes out
uniform vec2 shade_much = vec2(0.45, 1.0);          // least and most of the shade along a wall
uniform float least = 0.34;                         // the darkest it may make anything, all together
uniform float least_sun = 0.22;                     // and close by where the sun falls
uniform vec4 far = vec4(40.0, 110.0, 0.6, 0.0);     // from, to: grows fainter down to this share of it
uniform vec4 near = vec4(14.0, 40.0, 0.1, 0.45);   // close by the game's own soft dark in corners does the work: up to so many metres only this share of the shade on the wall and on the ground
uniform vec4 sunny = vec4(0.5, 0.9, 0.5, 0.16);     // where the sun falls, close by: share of the shade on the wall and on the ground; how much of the soil lies over paving stones too, right at the wall, and how far out, metres
uniform float most = 1.8;                          // from so many metres on, where that dark can no longer be seen, this much of it
uniform vec2 lift = vec2(0.45, 0.16);               // that dark is a little more than Adam wants right in the corner, and blue: in the shade so much light is given back there, gone so many metres off (0 while the game draws none)
uniform float corner_dark = 1.0;                    // 1 while the game draws its own soft dark in corners
uniform vec2 gone = vec2(150.0, 240.0);             // fainter from, gone at
varying vec3 wp;
varying vec3 eye;          // the place itself, before it was moved toward the camera: where the sun is asked for
varying vec3 across;       // which way what it lies on looks

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 v = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	eye = v;
	float d = length(v);
	VERTEX = v * (1.0 - clamp(0.03 + d * 0.0024, 0.0, 0.2) / max(d, 0.5));      // a little nearer to the camera than what it lies on
	NORMAL = vec3(0.0, 0.0, 1.0);
}

// How much of a joint between the lane's stones is here (the floor's picture lies twice, as in paving.gdshader).
float joint(vec2 at) {
	vec2 uv = at * paving_scale;
	vec3 m1 = texture(map_tex, uv).rgb;
	vec3 m2 = texture(map_tex, vec2(uv.y * 0.93 + 0.37, -uv.x * 0.93 + 0.61)).rgb;
	float pick = texture(noise_tex, at * 0.021 + vec2(0.13, 0.57)).r * 0.6 + texture(noise_tex, at * 0.006).g * 0.4;
	return mix(m1.b, m2.b, smoothstep(-0.03, 0.03, (pick - 0.5) * 3.0 + (m2.r - m1.r) * 0.6));
}

// Two darkenings one over the other, held so that together they never go below `least_`.
vec3 held(vec3 m, float least_) {
	float l = dot(m, vec3(0.3, 0.6, 0.1));
	return m * (least_ + (1.0 - least_) * pow(clamp((l - least_ * 0.35) / (1.0 - least_ * 0.35), 0.0, 1.0), 1.0 / (1.0 - least_ * 0.45))) / max(l, 0.01);     // (goes softly toward the least there may be)
}

void fragment() {
	float on_wall = step(0.5, UV2.x);
	vec2 p = mix(wp.xz, vec2(wp.x + wp.z * 0.71, wp.y * 1.3 + 3.7), on_wall);
	vec2 along = vec2(wp.x * 0.83 + wp.z * 0.57, wp.x * 0.31 - wp.z * 0.74);
	float a = texture(noise_tex, p * 0.11 + vec2(0.23, 0.61)).r;
	float b = texture(noise_tex, p * 0.52 + vec2(0.4, 0.2)).g;
	float c = texture(noise_tex, p * 2.3 + vec2(0.1, 0.8)).b;
	float run = texture(noise_tex, along * 0.35, 2.5).r * 0.6 + texture(noise_tex, along * 0.9, 2.5).g * 0.4;    // changes along the wall, the same on wall and ground
	float r2 = smoothstep(0.35, 0.65, run);
	float much = clamp(COLOR.r, 0.0, 1.0);
	float some = smoothstep(0.0, 0.3, much);                          // (comes in softly beside a door)
	float rough = clamp(a * 0.75 + b * 0.55 - 0.18, 0.0, 1.0);       // where there is more of it, and where less
	float d = on_wall > 0.5 ? UV.y : UV.y * UV2.y - 0.05;             // metres from the join (the strip on the ground begins 5 cm inside the wall)
	float here = on_wall > 0.5 ? smoothstep(0.002, 0.018, d) : step(0.0, d);                                   // Y3: each of the two strips stops at the join. They ran on behind each other there and both darkened the same two fingers' breadth: that was the drawn line (the ground's strip lies 1.2 cm up)
	d = max(d, 0.0);
	float x = clamp(1.0 - d / (k.y * mix(0.65, 1.15, r2)), 0.0, 1.0);
	float sh = x * x * mix(shade_much.x, shade_much.y, r2) * mix(0.75, 1.0, much) * mix(0.85, 1.1, c);
	vec3 col;
	vec3 col_shade;                                                   // Y3: the same out of the sun: greener there
	float al;
	float al_sun;                                                     // the same where the sun falls
	if (on_wall > 0.5) {
		// Y3 (26 Dec 2026): the damp climbs unevenly: a hand high at most places, knee-high at some, hardly at all at others; it is darkest at the ground and
		// goes out upwards in blotches, with no line at its top
		float climb = smoothstep(0.36, 0.66, texture(noise_tex, along * damp.y + vec2(0.31, 0.77), 1.5).r * 0.6 + texture(noise_tex, along * damp.y * 3.7 + vec2(0.05, 0.4), 1.5).b * 0.4);
		float rough_stone = step(COLOR.a, 0.5);                          // KA1: a house of bare stone
		float top = mix(k.x, bare_k.x, rough_stone) * mix(damp.x, 1.0, climb * climb) * mix(0.6, 1.0, much);      // how far up it reaches here
		float left = clamp(1.0 - d / top + ((b - 0.5) * 0.9 + (c - 0.5) * 0.7) * damp.z * smoothstep(0.0, 0.08, d), 0.0, 1.0);
		al = left * left * (3.0 - 2.0 * left);
		al = max(al, smoothstep(0.60, 0.72, c * 0.7 + b * 0.3) * smoothstep(top * 2.2, top * 0.5, d) * mix(0.3, 0.15, rough_stone));      // single splashes above it
		float green = smoothstep(0.36, 0.60, a * 0.4 + b * 0.6);
		float st = max(step(UV2.y, 0.0), COLOR.g * step(UV2.y, 0.64));
		vec3 bare = mix(plaster, stone, st);
		col = mix(bare, moss, green * mix(1.0, 0.5, st)) * mix(0.9, 1.08, c);
		col_shade = mix(bare, moss, smoothstep(0.2, 0.5, a * 0.4 + b * 0.6) * mix(1.0, 0.6, st)) * mix(0.9, 1.08, c);      // (brown on a wall in blue shade was just grey: one saw no damp at all)
		if (rough_stone > 0.5) {                                           // KA1: none of the plaster's stain: the stone is only a little darker where it is damp
			col = mix(bare_stone, bare_moss, green) * mix(0.94, 1.05, c);
			col_shade = col;
		}
		al *= mix(k.z, bare_k.y, rough_stone);
		al_sun = al;
	} else {
		float edge = mix(0.35, 1.0, rough);
		float f = (edge - UV.y) / edge + (c - 0.5) * 0.6;
		al = smoothstep(0.0, 1.0, f) * smoothstep(1.0, 0.75, UV.y) * k.w;
		col = soil * mix(0.88, 1.1, c);
		al_sun = al;
		if (COLOR.b > 0.5) {                                              // paving: in the joints, hardly any over the stones
			float j = joint(wp.xz);
			float in_joint = smoothstep(0.2, 0.6, j);
			float strip = smoothstep(0.0, 0.7, 1.0 - d / (sunny.w * mix(0.55, 1.5, r2 * 0.6 + c * 0.4)));      // a thin brown strip right at the wall, over the stones as well
			al = smoothstep(0.0, 0.55, f) * smoothstep(1.0, 0.75, UV.y) * k.w;                 // (washed into the joints it reaches further out than over the stones)
			al_sun = al * max(mix(0.16, 1.0, in_joint), strip * sunny.z * 2.0);
			al *= max(mix(0.16, 1.0, in_joint), strip * sunny.z);
			col = mix(joint_soil, joint_soil * vec3(0.88, 1.04, 0.75), smoothstep(0.48, 0.6, b)) * mix(0.9, 1.08, c);
		}
	}
	if (on_wall < 0.5) {
		col_shade = col;
	}
	al = clamp(al * mix(0.65, 1.0, much), 0.0, 1.0);
	al_sun = clamp(al_sun * mix(0.65, 1.0, much), 0.0, 1.0);
	float dist = length(VERTEX);
	float close = 1.0 - smoothstep(near.x, near.y, dist);
	float show = here * some * (1.0 - smoothstep(gone.x, gone.y, dist)) * mix(1.0, far.z, smoothstep(far.x, far.y, dist));
	float dark = sh * mix(most, mix(near.w, near.z, on_wall), close);
	float dark_sun = sh * mix(most, max(mix(sunny.y * mix(0.75, 1.0, COLOR.b), sunny.x, on_wall), mix(near.w, near.z, on_wall)), close);
	vec3 m = held(mix(vec3(1.0), shade_col, clamp(dark, 0.0, 1.0)) * mix(vec3(1.0), col_shade, al), least);
	vec3 m_sun = min(m, held(mix(vec3(1.0), shade_col, clamp(dark_sun, 0.0, 1.0)) * mix(vec3(1.0), col, al_sun), mix(least, least_sun, close)));
	m_sun = mix(m_sun, min(m, vec3(dot(m_sun, vec3(0.3, 0.6, 0.1)))), 0.3 * close);      // (in the sun so much brown at once looked orange)
	// in the shade, right at the join, the stain on the wall gives its colour and hardly any more dark: the game's own is enough there
	float only_colour = on_wall * close * smoothstep(0.17, 0.09, d) * corner_dark;
	float l = dot(m, vec3(0.3, 0.6, 0.1));
	m *= mix(1.0, max(l, 0.86) / max(l, 0.01), only_colour);
	m *= 1.0 + lift.x * close * (1.0 - smoothstep(0.0, lift.y, d));
	m = mix(vec3(1.0), m, show);
	m_sun = mix(vec3(1.0), m_sun, show);
	EMISSION = m;
	ALBEDO = m - m_sun;                                               // (may be below nothing in one colour: it is only a difference)
	ROUGHNESS = 1.0;
	LIGHT_VERTEX = eye;
	across = normalize(cross(dFdx(eye), dFdy(eye)));
	across *= sign(dot(across, -eye));
}

// Not a light: it takes the difference off where the sun (or the moon) really falls. Lamps change nothing.
void light() {
	if (LIGHT_IS_DIRECTIONAL) {
		DIFFUSE_LIGHT -= vec3(ATTENUATION * smoothstep(0.02, 0.2, dot(across, LIGHT)) * smoothstep(0.1, 0.8, dot(LIGHT_COLOR, vec3(0.3, 0.6, 0.1))));
	}
}
