// BRUSH1 (30 Dec 2026): the strokes of a broad lime brush on a painted wall, laid criss-cross, and the wall under them not quite even: the sun
// catches both. Used by the houses' walls and chimneys (plaster.gdshader) and by the placed buildings (weathered_plaster.gdshader).
// One baked picture (tools/textures/brush_marks.py), looked at twice: once turned each way. Numbers in data/brush.json, every house's own hand from
// its seed (scripts/brush.gd). It says nothing about the wall's colour but "a little lighter where the lime lies thicker": tint is left alone.
global uniform sampler2D brush_tex : repeat_enable, filter_linear_mipmap;      // red, green: how steep along and across the stroke; blue: how thick
global uniform vec4 brush_k;           // strength of all of them (0 = off), how much lighter where thick, light given back, steepest slope in the picture
global uniform vec4 brush_m;           // pictures per metre along and across a stroke; a dot of the screen this wide (metres): begins to fade, gone
uniform vec4 hand_way = vec4(1.0, 0.0, 0.0, 1.0);      // this house's two directions, each as cos and sin
uniform vec4 hand = vec4(0.0, 1.0, 0.47, 0.0);         // strength (0 = none), size of the brush, how the two are shared out, where in the picture

// one way of brushing: how the wall leans along itself and upwards, and how thick the lime lies
vec3 brush_layer(vec2 p, vec2 dx, vec2 dy, vec2 way) {
	mat2 turn = mat2(vec2(way.x, -way.y), vec2(way.y, way.x));      // the stroke's own along and across
	vec3 t = textureGrad(brush_tex, (turn * p) * brush_m.xy, (turn * dx) * brush_m.xy, (turn * dy) * brush_m.xy).rgb - 0.5;
	return vec3(t.xy * turn, t.z);     // (vector times matrix: turned back)
}

// p: metres along and up the wall. dx, dy: its steps from dot to dot (worked out before any "if"). which: soft noise that says where which way was
// brushed. keep: 0 where there is no paint. Gives x: lean along the wall, y: lean upwards, z: what the colour is multiplied by.
vec3 brush_marks(vec2 p, vec2 dx, vec2 dy, float which, float keep) {
	float dot_m = max(length(dx), length(dy));
	float k = brush_k.x * hand.x * keep * (1.0 - smoothstep(brush_m.z, brush_m.w, dot_m));
	if (k <= 0.0) {
		return vec3(0.0, 0.0, 1.0);
	}
	vec2 q = p / hand.y + hand.w * vec2(37.0, 17.0);
	dx /= hand.y;
	dy /= hand.y;
	vec3 a = brush_layer(q, dx, dy, hand_way.xy);
	vec3 b = brush_layer(q + vec2(3.1, 1.7), dx, dy, hand_way.zw);
	vec3 s = mix(a, b, smoothstep(hand.z - 0.09, hand.z + 0.09, which)) * k;
	return vec3(s.xy * 2.0 * brush_k.w, 1.0 + s.z * brush_k.y + k * brush_k.z);
}
