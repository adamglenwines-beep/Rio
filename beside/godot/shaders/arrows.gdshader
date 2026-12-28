shader_type spatial;
// X4: the arrows where they are seen: on the ground, hidden by what stands in front.
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
#include "res://shaders/arrows.gdshaderinc"

varying flat float row;                                       // (one stretch, one row: never something in between)

void vertex() {
	POSITION = arrow_corner(VERTEX, CUSTOM0, MODELVIEW_MATRIX, PROJECTION_MATRIX);
	grown = arrow_grown(VERTEX, MODELVIEW_MATRIX);
	row = UV2.x;
}

void fragment() {
	vec2 f = arrow_flow(UV, vec2(row, UV2.y), grown);
	vec3 c = mix(mix(COLOR.rgb, idle_colour.rgb, idle_colour.a), COLOR.rgb, f.y);
	ALBEDO = mix(c, mark_colour.rgb, f.x * mark_colour.a);
	ALPHA = COLOR.a;
}
