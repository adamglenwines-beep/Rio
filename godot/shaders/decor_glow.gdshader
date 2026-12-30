shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled, skip_vertex_transform;
// DECO1: the soft shine round a flame, always turned to the eye (after shaders/feast_halo.gdshader). INSTANCE_CUSTOM: r = how strong, g = its own chance number, b = how wide in metres. Never smaller than `far` of the distance.
uniform vec3 flame : source_color = vec3(1.0, 0.66, 0.32);
uniform float far = 0.004;
uniform float lit = 0.0;
varying flat float how;

void vertex() {
	vec3 at = (VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0)).xyz;
	float away = length(at);
	float s = max(INSTANCE_CUSTOM.b * 0.5, away * far);
	VERTEX = at + vec3(UV * 2.0 - 1.0, 0.0) * s;
	NORMAL = vec3(0.0, 0.0, 1.0);
	vec4 c = PROJECTION_MATRIX * vec4(VERTEX, 1.0);
	vec4 n = PROJECTION_MATRIX * vec4(VERTEX + normalize(-at) * min(s, 0.4), 1.0);
	POSITION = vec4(c.xy, n.z / n.w * c.w, c.w);
	how = INSTANCE_CUSTOM.r * lit;
}

void fragment() {
	float d = length(UV * 2.0 - 1.0);
	float k = max(0.0, 1.0 - d);
	ALBEDO = flame * how * (k * k * 0.5 + pow(k, 6.0) * 1.6);
}
