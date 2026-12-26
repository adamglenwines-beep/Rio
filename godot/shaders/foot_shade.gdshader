shader_type spatial;
render_mode blend_mix, unshaded, cull_disabled, depth_draw_never, shadows_disabled;
// C1 (stone and quay run): the dark line of shade at the foot of a terrace wall. UV.y = 0 at the foot, 1 at the strip's edge;
// UV.x = 0 on the ground, 1 on the wall. The strip grows wider with distance, so it is still seen from the usual height.
uniform vec3 colour = vec3(0.07, 0.055, 0.05);
uniform float dark = 0.7;
uniform float far_wide = 1.9;
uniform float far_m = 180.0;

void vertex() {
	float d = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
	float k = mix(1.0, far_wide, clamp(d / far_m, 0.0, 1.0));
	VERTEX.z *= k;                                  // out from the wall
	vec4 v = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	v.xyz *= 1.0 - 0.0015 - 0.02 / max(d, 1.0);     // a hair nearer the camera than what it lies on
	POSITION = PROJECTION_MATRIX * v;
}

void fragment() {
	float a = 1.0 - clamp(UV.y, 0.0, 1.0);
	ALBEDO = colour;
	ALPHA = dark * a * a * (UV2.x);
}
