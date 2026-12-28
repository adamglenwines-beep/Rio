shader_type spatial;
// O12: one place in the mask of the choosing view (choose_fade.gdshader), where it is seen.
render_mode unshaded, cull_disabled, depth_draw_always, shadows_disabled, fog_disabled;
uniform vec4 code : source_color;
void fragment() {
	ALBEDO = code.rgb;
	ALPHA = 1.0;
}
