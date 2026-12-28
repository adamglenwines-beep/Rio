shader_type spatial;
// O12: the same place where something stands in front of it: drawn first, over everything.
render_mode unshaded, cull_disabled, depth_draw_never, depth_test_disabled, shadows_disabled, fog_disabled;
uniform vec4 code : source_color;
void fragment() {
	ALBEDO = code.rgb;
	ALPHA = 1.0;
}
