shader_type spatial;
// X4: the arrows showing faintly through roofs and walls. Drawn first, everywhere; where the line itself is seen it covers this.
// The stencil lets each spot be painted once, so that a line does not get darker where it crosses itself.
render_mode unshaded, cull_disabled, depth_draw_never, depth_test_disabled, shadows_disabled, fog_disabled;
stencil_mode read, write, compare_not_equal, 2;
#include "res://shaders/arrows.gdshaderinc"
uniform float behind = 0.42;                                  // how strong

uniform float behind_marks = 0.4;                              // and its small arrows
varying flat float row;                                       // (one stretch, one row: never something in between)

void vertex() {
	POSITION = arrow_corner(VERTEX, CUSTOM0, MODELVIEW_MATRIX, PROJECTION_MATRIX);
	grown = arrow_grown(VERTEX, MODELVIEW_MATRIX);
	row = UV2.x;
}

void fragment() {
	vec2 f = arrow_flow(UV, vec2(row, UV2.y), grown);
	vec3 c = mix(mix(COLOR.rgb, idle_colour.rgb, idle_colour.a), COLOR.rgb, f.y);
	float m = f.x * behind_marks;
	ALBEDO = mix(c, mark_colour.rgb, m);
	ALPHA = COLOR.a * mix(behind, 1.0, m);
}
