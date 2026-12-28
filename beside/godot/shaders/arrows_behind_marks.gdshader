shader_type spatial;
// X4: the small marks and heads on the faint lines (arrows_behind.gdshader), painted over them.
render_mode unshaded, cull_disabled, depth_draw_never, depth_test_disabled, shadows_disabled, fog_disabled;
#include "res://shaders/arrows.gdshaderinc"

varying flat float row;                                       // (one stretch, one row: never something in between)

void vertex() {
	POSITION = arrow_corner(VERTEX, CUSTOM0, MODELVIEW_MATRIX, PROJECTION_MATRIX);
	grown = arrow_grown(VERTEX, MODELVIEW_MATRIX);
	row = UV2.x;
}

void fragment() {
	vec2 f = arrow_flow(UV, vec2(row, 0.0), grown);
	ALBEDO = mix(mix(COLOR.rgb, idle_colour.rgb, idle_colour.a), COLOR.rgb, f.y);
	ALPHA = COLOR.a;
}
