shader_type spatial;
// X4: the small marks and heads on the faint lines (arrows_behind.gdshader), painted over them.
render_mode unshaded, cull_disabled, depth_draw_never, depth_test_disabled, shadows_disabled, fog_disabled;
#include "res://shaders/arrows.gdshaderinc"

void vertex() {
	POSITION = arrow_corner(VERTEX, CUSTOM0, MODELVIEW_MATRIX, PROJECTION_MATRIX);
}

void fragment() {
	ALBEDO = COLOR.rgb;
	ALPHA = COLOR.a;
}
