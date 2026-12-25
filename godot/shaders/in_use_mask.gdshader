shader_type spatial;
// X4: notes where a building in use is seen; paints nothing. in_use_line.gdshader then draws only beside it.
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
stencil_mode write, 1;
uniform float nearer = 0.06;

void vertex() {
	vec4 v = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	v.xyz *= 1.0 - min(nearer / max(length(v.xyz), 1.0), 0.5);
	POSITION = PROJECTION_MATRIX * v;
}

void fragment() {
	ALBEDO = vec3(1.0);
	ALPHA = 0.0;
}
