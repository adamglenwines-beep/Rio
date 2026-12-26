shader_type spatial;
// X4: the arrows showing faintly through roofs and walls. Drawn first, everywhere; where the line itself is seen it covers this.
// The stencil lets each spot be painted once, so that a line does not get darker where it crosses itself.
render_mode unshaded, cull_disabled, depth_draw_never, depth_test_disabled, shadows_disabled, fog_disabled;
stencil_mode read, write, compare_not_equal, 2;
#include "res://shaders/arrows.gdshaderinc"
uniform float behind = 0.42;                                  // how strong

void vertex() {
	POSITION = arrow_corner(VERTEX, CUSTOM0, MODELVIEW_MATRIX, PROJECTION_MATRIX);
}

void fragment() {
	ALBEDO = COLOR.rgb;
	ALPHA = COLOR.a * behind;
}
