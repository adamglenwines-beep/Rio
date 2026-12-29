// X4 (25 Dec 2026): the goods' arrows (scripts/track_view.gd builds them once, for near by). Every corner knows its place on the middle of its line
// (VERTEX) and how far from there it lies (CUSTOM0.xyz): from further off that grows here, so nothing is built again when the camera moves.
// Numbers: data/track.json -> clear.
uniform float near_m = 38.0;
uniform float most = 2.4;
uniform float nearer = 0.4;

vec4 arrow_corner(vec3 middle, vec4 off, mat4 to_view, mat4 to_screen) {
	float k = clamp(length((to_view * vec4(middle, 1.0)).xyz) / near_m, 1.0, most);
	vec4 v = to_view * vec4(middle + off.xyz * k, 1.0);
	v.xyz *= 1.0 - min(nearer * k / max(length(v.xyz), 1.0), 0.5);   // straight towards the eye: the same spot on the screen, but no stone or step pokes through
	return to_screen * v;
}

// K3 (26 Dec 2026): the small dark arrows are painted by the line itself and glide along it. UV.x: metres along the way; UV.y: -1 to 1 across the line;
// UV2.x: which row of `busy` tells whether goods are on this stretch now; UV2.y: 1 = arrows here, 0 = none (heads and dots).
// Nothing is built again while they glide: only `gone_busy` and `gone_idle` (metres gone so far) go on. Numbers: data/track.json -> clear.marks and clear.move.
uniform sampler2D busy : filter_nearest, repeat_disable;
uniform float gone_busy = 0.0;
uniform float gone_idle = 0.0;
uniform float every = 2.4;
uniform float sea_apart = 4.0;                                  // by sea they stand this many times further apart
uniform vec4 mark_shape = vec4(0.22, 0.18, 0.84, 1.5);          // half its length, how thick, how much of the line's width it takes, from how many times bigger on every other one goes
uniform vec4 mark_colour : source_color = vec4(0.05, 0.12, 0.04, 0.85);
uniform vec4 idle_colour : source_color = vec4(1.0, 0.99, 0.93, 0.5); // a way with nothing on it: this colour mixed in, so strongly
uniform float idle_marks = 0.6;                                 // and its small arrows so strong

varying float grown;

float arrow_grown(vec3 middle, mat4 to_view) {
	return clamp(length((to_view * vec4(middle, 1.0)).xyz) / near_m, 1.0, most);
}

float arrow_marks(vec2 uv, float gone, float g, float wide, float apart) {
	float s = (uv.x - gone) / apart;
	float cell = floor(s);
	float x = (s - cell - 0.5) * apart / g;
	float u = abs(uv.y) / mark_shape.z;
	float back = mix(mark_shape.x - mark_shape.y, -mark_shape.x, u);
	float soft = max(wide / g, 0.004);
	float m = smoothstep(back - soft, back + soft, x) * (1.0 - smoothstep(back + mark_shape.y - soft, back + mark_shape.y + soft, x));
	float edge = max(fwidth(u), 0.01);
	m *= 1.0 - smoothstep(1.0 - edge, 1.0 + edge, u);
	return mod(cell, 2.0) > 0.5 ? m * (1.0 - smoothstep(mark_shape.w - 0.12, mark_shape.w + 0.12, g)) : m;
}

// x: how strong a small arrow is here; y: 1 = goods on the way, 0 = none now.
vec2 arrow_flow(vec2 uv, vec2 uv2, float g) {
	vec2 on = uv2.x < -0.5 ? vec2(1.0, 0.0) : texelFetch(busy, ivec2(int(uv2.x + 0.5), 0), 0).rg;
	float b = on.x;
	float apart = every * mix(1.0, sea_apart, on.y);
	if (uv2.y <= 0.001) {
		return vec2(0.0, b);
	}
	float wide = fwidth(uv.x) * 0.75;
	float m = 0.0;
	if (b > 0.0) {
		m += b * arrow_marks(uv, gone_busy, g, wide, apart);
	}
	if (b < 1.0) {
		m += (1.0 - b) * idle_marks * arrow_marks(uv, gone_idle, g, wide, apart);
	}
	return vec2(m * uv2.y, b);
}
