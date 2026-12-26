shader_type spatial;
render_mode blend_mul, unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled, skip_vertex_transform;
#include "res://shaders/terrace_wall.gdshaderinc"
// The dark line of shade on the ground at the foot of a terrace wall. D2 (plots, checks and cliffs run): it takes away a share of
// whatever light the ground has, so it is as strong in the evening as at noon. (C1's strip had a dark colour of its own: in evening
// light the ground is as dark as that, and the strip was lost.) It follows the wall round bends and the ground's fall in front of it,
// fades at a wall's free ends, and grows wider with distance, so that it is still a line from the usual height.
// VERTEX: x along (-1 to 1), z = metres out. UV.y = 0 at the wall, 1 at the outer edge. COLOR: r, g = 0.5 + how much the ground in
// front rises (or falls) a metre at the left and the right end, a = as in terrace_wall.gdshaderinc.
uniform vec3 colour = vec3(0.3, 0.26, 0.25);   // what is left of the light where the shade is deepest
uniform float dark = 0.9;
uniform float start = 0.18;        // metres out from the wall's foot where the fading begins: the big stones stand on the ground before it
uniform float far_wide = 1.9;
uniform float far_m = 180.0;
uniform float nearer = 0.25;       // metres it is drawn nearer to the camera than it lies: the ground is not as smooth as its rule, and hid most of it
varying float v_fade;

void vertex() {
	float u = VERTEX.x;
	Wall w = wall_at(MODEL_MATRIX, INSTANCE_CUSTOM, COLOR.a, u);
	vec3 foot = w.top + vec3(0.0, -w.high, 0.0) + w.out_dir * (w.high * w.lean);
	float d = length((VIEW_MATRIX * vec4(foot, 1.0)).xyz);
	float z = VERTEX.z * mix(1.0, far_wide, clamp(d / far_m, 0.0, 1.0) * step(0.99, w.thick));      // (not beside something built: there it is drawn shorter, and stays so)
	z += VERTEX.z > 0.01 ? start : 0.0;
	z *= z > 0.0 ? w.thick : 1.0;
	float rise = mix(COLOR.r, COLOR.g, u * 0.5 + 0.5) - 0.5;
	vec3 p = foot + w.out_dir * z + vec3(0.0, 0.03 + rise * max(z, 0.0), 0.0);
	p = mix(vec3(0.0, -60.0, 0.0), p, w.drawn);
	float left = free_left(COLOR.a) ? 1.0 : 0.0;
	float right = free_right(COLOR.a) ? 1.0 : 0.0;
	v_fade = 1.0 - max(left * smoothstep(0.1, -1.0, u), right * smoothstep(-0.1, 1.0, u));
	vec4 v = VIEW_MATRIX * vec4(p, 1.0);
	v.xyz *= 1.0 - 0.0015 - min(nearer / max(d, 1.0), 0.2);     // nearer to the camera than what it lies on
	VERTEX = v.xyz;
	POSITION = PROJECTION_MATRIX * v;
}

void fragment() {
	float a = 1.0 - clamp(UV.y, 0.0, 1.0);
	a *= smoothstep(-0.03, 0.15, UV.y);        // it comes up softly over the big stones at the foot, with no edge of its own
	ALBEDO = mix(vec3(1.0), colour, dark * smoothstep(0.0, 0.9, a) * v_fade);
}
