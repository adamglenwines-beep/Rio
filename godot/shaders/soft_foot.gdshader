shader_type spatial;
render_mode blend_mul, unshaded, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled, skip_vertex_transform;
// V10 (25 and 26 Dec 2026): where a painted house's wall meets the ground (scripts/soft_foot.gd). Three things, each soft and uneven:
//  - a shade in the corner of wall and ground, gone within 20 to 30 cm, up the wall and out over the ground;
//  - a low stain of damp and dirt on the plaster or the stone;
//  - soil on the ground along it; on paving only in the joints between the stones, which stay as they are.
// It is multiplied with what is there and only darkens it: the wall's own light, shade and stains show through, by day and by lamplight,
// and it costs no light of its own. All of it together never goes below `least` (Adam, 26 Dec: 25 to 45 % darker at the join, never half).
// Numbers: data/soft_foot.json.
// UV.x = metres along the wall; UV.y = on the wall: metres above the ground; on the ground: 0 at the wall to 1 at the outer edge.
// UV2.x = 1 on the wall, 0 on the ground; UV2.y = on the wall: metres above the floor of the house; on the ground: metres to the outer edge.
// COLOR.r = how much (0 to 1), COLOR.g = 1 where the wall is stone up to its low stone foot's top, COLOR.b = 1 on a lane's paving.

uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform sampler2D map_tex : repeat_enable, filter_linear_mipmap;     // the lanes' paving: red = height, blue = joint (the same as in paving.gdshader)
uniform float paving_scale = 0.5;
uniform vec3 plaster = vec3(0.6, 0.49, 0.36);
uniform vec3 moss = vec3(0.55, 0.6, 0.38);
uniform vec3 stone = vec3(0.62, 0.56, 0.44);
uniform vec3 shade_col = vec3(0.4, 0.33, 0.24);
uniform vec3 soil = vec3(0.5, 0.41, 0.29);
uniform vec3 joint_soil = vec3(0.5, 0.45, 0.3);
uniform vec4 k = vec4(0.62, 0.3, 0.95, 0.95);       // how high the stain, how far the shade, strength of the stain on the wall, of the soil on the ground
uniform vec2 shade_much = vec2(0.45, 1.0);          // least and most of the shade along a wall
uniform float least = 0.34;                         // the darkest it may make anything, all together
uniform vec4 far = vec4(40.0, 110.0, 0.6, 0.0);     // from, to: grows fainter down to this share of it
uniform vec4 near = vec4(14.0, 40.0, 0.1, 0.45);   // close by the game's own soft dark in corners does the work: up to so many metres only this share of the shade on the wall and on the ground
uniform float most = 1.8;                          // from so many metres on, where that dark can no longer be seen, this much of it
uniform vec2 gone = vec2(150.0, 240.0);             // fainter from, gone at
varying vec3 wp;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 v = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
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

void fragment() {
	float on_wall = step(0.5, UV2.x);
	vec2 p = mix(wp.xz, vec2(wp.x + wp.z * 0.71, wp.y * 1.3 + 3.7), on_wall);
	vec2 along = vec2(wp.x * 0.83 + wp.z * 0.57, wp.x * 0.31 - wp.z * 0.74);
	float a = texture(noise_tex, p * 0.11 + vec2(0.23, 0.61)).r;
	float b = texture(noise_tex, p * 0.52 + vec2(0.4, 0.2)).g;
	float c = texture(noise_tex, p * 2.3 + vec2(0.1, 0.8)).b;
	float run = texture(noise_tex, along * 0.35).r * 0.6 + texture(noise_tex, along * 1.1).g * 0.4;    // changes along the wall, the same on wall and ground
	float r2 = smoothstep(0.35, 0.65, run);
	float much = clamp(COLOR.r, 0.0, 1.0);
	float some = smoothstep(0.0, 0.3, much);                          // (comes in softly beside a door)
	float rough = clamp(a * 0.75 + b * 0.55 - 0.18, 0.0, 1.0);       // where there is more of it, and where less
	float d = on_wall > 0.5 ? max(UV.y, 0.0) : UV.y * UV2.y;          // metres from the join
	float x = clamp(1.0 - d / (k.y * mix(0.65, 1.15, r2)), 0.0, 1.0);
	float sh = x * x * mix(shade_much.x, shade_much.y, r2) * mix(0.75, 1.0, much) * mix(0.85, 1.1, c);
	vec3 col;
	float al;
	if (on_wall > 0.5) {
		float ragged = smoothstep(0.30, 0.66, rough);
		float top = k.x * mix(0.14, 1.0, ragged * ragged) * mix(0.6, 1.0, much);      // how far up the stain reaches here
		float edge = 1.0 - d / top + (c - 0.5) * 0.9 + (b - 0.5) * 0.5;
		al = smoothstep(0.05, 0.6, edge);                                 // (a ragged edge one can see, not a smooth fall)
		al = max(al, smoothstep(0.60, 0.72, c * 0.7 + b * 0.3) * smoothstep(top * 2.0, top * 0.6, d) * 0.35);      // single splashes above it
		float green = smoothstep(0.42, 0.56, a * 0.45 + b * 0.55);
		float st = max(step(UV2.y, 0.0), COLOR.g * step(UV2.y, 0.64));
		col = mix(mix(plaster, moss, green), mix(stone, moss, green * 0.5), st) * mix(0.9, 1.08, c);
		al *= k.z;
	} else {
		float edge = mix(0.35, 1.0, rough);
		float f = (edge - UV.y) / edge + (c - 0.5) * 0.6;
		al = smoothstep(0.0, 1.0, f) * smoothstep(1.0, 0.75, UV.y) * k.w;
		col = soil * mix(0.88, 1.1, c);
		if (COLOR.b > 0.5) {                                              // paving: in the joints, hardly any over the stones
			float j = joint(wp.xz);
			al *= mix(0.22, 1.0, smoothstep(0.25, 0.7, j));
			col = mix(joint_soil, joint_soil * vec3(0.85, 1.12, 0.7), smoothstep(0.48, 0.6, b)) * mix(0.9, 1.08, c);
		}
	}
	al = clamp(al * mix(0.65, 1.0, much), 0.0, 1.0);
	float dist = length(VERTEX);
	al *= 1.0 - 0.45 * pow(clamp(1.0 - d / 0.14, 0.0, 1.0), 1.5) * (1.0 - smoothstep(near.x, near.y, dist));      // right at the join the game's own dark is enough: less stain and soil there close by
	float show = some * (1.0 - smoothstep(gone.x, gone.y, dist)) * mix(1.0, far.z, smoothstep(far.x, far.y, dist));
	sh *= mix(mix(near.w, near.z, on_wall), most, smoothstep(near.x, near.y, dist));
	vec3 m = mix(vec3(1.0), shade_col, clamp(sh, 0.0, 1.0)) * mix(vec3(1.0), col, al);
	float l = dot(m, vec3(0.3, 0.6, 0.1));
	m *= (least + (1.0 - least) * pow(clamp((l - least * 0.35) / (1.0 - least * 0.35), 0.0, 1.0), 1.0 / (1.0 - least * 0.45))) / max(l, 0.01);     // (goes softly toward the least there may be)
	ALBEDO = mix(vec3(1.0), m, show);
}
