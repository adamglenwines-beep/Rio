shader_type spatial;
// X4: the white line round a building in use: the building drawn eight times, each time a few pixels to another side, and only where the building
// itself is not seen (in_use_mask.gdshader). So the line is as wide all round, whatever the building's shape, from near and far.
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
stencil_mode read, write, compare_not_equal, 1;
uniform float line = 0.0036;                                  // a share of the screen's height
uniform float nearer = 0.25;
uniform float share = 0.006;
uniform vec4 colour : source_color = vec4(1.0, 0.99, 0.93, 1.0);

void vertex() {
	vec4 v = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	float far = max(length(v.xyz), 1.0);
	v.xyz *= 1.0 - min((nearer + share * far) / far, 0.5);     // a little nearer than the mask, so that the line is also seen along the ground the building stands on
	vec4 c = PROJECTION_MATRIX * v;
	float a = float(INSTANCE_ID) * TAU / 8.0;
	c.xy += vec2(cos(a) * VIEWPORT_SIZE.y / VIEWPORT_SIZE.x, sin(a)) * line * 2.0 * c.w;
	POSITION = c;
}

void fragment() {
	ALBEDO = colour.rgb;
	ALPHA = colour.a;
}
