shader_type spatial;
// RAIN1 (31 Dec 2026): falling rain, one cloud of thin streaks in a box before the camera. A streak that leaves the box at one side comes in at the
// other, so they hang in the world and not on the camera. Numbers from scripts/rain.gd (data/rain.json).
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform vec3 box = vec3(30.0);
uniform float ahead = 17.0;
uniform vec2 size = vec2(0.012, 0.8);      // width and length of a streak, metres
uniform vec3 way = vec3(0.0, -1.0, 0.0);   // where it falls to
uniform vec3 gone = vec3(0.0);             // how far it has fallen, within the box
uniform float strong = 0.3;
varying float seen;

void vertex() {
	vec3 eye = INV_VIEW_MATRIX[3].xyz;
	vec3 low = eye - INV_VIEW_MATRIX[2].xyz * ahead - box * 0.5;
	vec3 u = fract((MODEL_MATRIX[3].xyz * box + gone - low) / box);
	vec3 p = low + u * box;
	float d = distance(p, eye);
	vec3 side = normalize(cross(way, p - eye) + vec3(1e-5));
	float need = d * 2.0 / (PROJECTION_MATRIX[1][1] * VIEWPORT_SIZE.y);
	float dot_w = abs(need);                 // one dot of the screen there: thinner streaks would flicker, so they get fainter instead
	float w = max(size.x, dot_w);
	vec3 rim = min(u, 1.0 - u) * 6.0;        // nobody sees where the box ends
	seen = clamp(min(rim.x, min(rim.y, rim.z)), 0.0, 1.0) * smoothstep(2.0, 5.0, d) * mix(1.0, size.x / w, 0.5);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(p + side * VERTEX.x * w + way * VERTEX.y * size.y, 1.0);
}

void fragment() {
	ALBEDO = vec3(0.74, 0.80, 0.86);
	ALPHA = strong * seen * (1.0 - abs(UV.y * 2.0 - 1.0));
}
