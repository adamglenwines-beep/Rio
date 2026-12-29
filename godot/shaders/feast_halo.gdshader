shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled, skip_vertex_transform;
// FEAST1: the soft shine round a lit lantern, always turned to the eye. INSTANCE_CUSTOM: r = how strong, g = its own chance number. Never smaller than `far` of the distance, so that a light is still a light from far up.
uniform vec3 flame : source_color = vec3(1.0, 0.58, 0.22);
uniform float size = 1.1;
uniform float far = 0.006;
uniform float now = 0.0;
varying flat float how;

void vertex() {
	vec3 at = (VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0)).xyz;
	float away = length(at);
	float s = max(size * 0.5, away * far);
	at += normalize(-at) * 0.16;                 // in front of the paper it belongs to
	VERTEX = at + vec3(UV * 2.0 - 1.0, 0.0) * s;
	NORMAL = vec3(0.0, 0.0, 1.0);
	how = INSTANCE_CUSTOM.r * (0.93 + 0.07 * sin(now * 7.3 + INSTANCE_CUSTOM.g * 40.0)) * (1.0 + 0.8 * smoothstep(60.0, 220.0, away));
}

void fragment() {
	float d = length(UV * 2.0 - 1.0);
	float k = max(0.0, 1.0 - d);
	ALBEDO = flame * how * (k * k * 0.55 + pow(k, 6.0) * 1.6);
}
