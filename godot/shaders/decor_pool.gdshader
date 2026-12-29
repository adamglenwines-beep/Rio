shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// DECO1: the soft light on the ground under a lamp (scripts/decor_view.gd, _draw_pools). UV.x = 0 under the lamp, 1 at the rim; COLOR.a = how strong. A light that costs nothing.
uniform vec3 flame : source_color = vec3(1.0, 0.66, 0.32);
uniform float strength = 0.17;
uniform float lit = 0.0;

void vertex() {
	vec3 v = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec4 c = PROJECTION_MATRIX * vec4(v, 1.0);
	vec4 n = PROJECTION_MATRIX * vec4(v + normalize(-v) * 0.12, 1.0);      // (over the stones that stand up a little)
	POSITION = vec4(c.xy, n.z / n.w * c.w, c.w);
}

void fragment() {
	float k = clamp(1.0 - UV.x, 0.0, 1.0);
	ALBEDO = flame * vec3(0.92, 0.88, 0.80) * strength * lit * COLOR.a * (k * k * (3.0 - 2.0 * k));
}
