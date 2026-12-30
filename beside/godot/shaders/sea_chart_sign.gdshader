shader_type spatial;
// CHART1: the small drawings on the chart (towns, ships, waves): many of them from one picture of `cells`. They lie flat on the sheet, turned towards
// the one who looks (turn), and a little longer where the view is laid flat (long). INSTANCE_CUSTOM: x = which drawing, y = 1 or -1 (mirrored), z = how strong, w = 1: red ink (under the mouse).
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled, depth_test_disabled, blend_mix;
uniform sampler2D pic : source_color, repeat_disable, filter_linear_mipmap_anisotropic;
uniform vec2 cells = vec2(1.0);
uniform vec2 foot = vec2(0.5, 0.5);                 // the spot of the drawing that stands on the place
uniform float turn = 0.0;
uniform float tall = 1.0;
varying flat vec4 how;

void vertex() {
	how = INSTANCE_CUSTOM;
	vec2 q = UV - foot;
	q.x *= how.y;
	q.y *= tall;
	float c = cos(turn), s = sin(turn);
	VERTEX = vec3(q.x * c + q.y * s, 0.0, -q.x * s + q.y * c);
	float n = floor(how.x + 0.5);
	UV = (UV + vec2(mod(n, cells.x), floor(n / cells.x))) / cells;
}

void fragment() {
	vec4 t = texture(pic, UV);
	float dark = 1.0 - smoothstep(0.02, 0.25, dot(t.rgb, vec3(0.333)));
	ALBEDO = mix(t.rgb, vec3(0.36, 0.035, 0.012), how.w * dark);
	ALPHA = t.a * how.z;
}
