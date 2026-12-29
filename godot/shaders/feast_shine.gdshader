shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled, skip_vertex_transform;
// FEAST1: what a lantern leaves on the water: a broken streak that runs from under it towards the eye, longer the higher it hangs and the lower one looks. INSTANCE: its place is the lantern's;
// INSTANCE_CUSTOM: r = how strong, g = its own chance number, b = the height of the water under it.
uniform vec3 flame : source_color = vec3(1.0, 0.58, 0.22);
uniform float now = 0.0;
varying flat float how;
varying flat float seed;
varying vec2 on;                                // across (-1 to 1), and metres along
varying flat float span;

void vertex() {
	vec3 lamp = MODEL_MATRIX[3].xyz;
	float w = INSTANCE_CUSTOM.b;
	vec3 eye = CAMERA_POSITION_WORLD;
	vec2 to = eye.xz - lamp.xz;
	float away = max(0.01, length(to));
	vec2 d = to / away;
	float h = max(0.05, lamp.y - w);
	float high = max(0.5, eye.y - w);
	float under = away * h / (h + high);         // where the mirror picture lies
	float flat_ = clamp(away / high, 0.55, 4.0);
	span = (0.30 + 0.75 * h) * flat_ + away * 0.004;
	float wide = 0.17 + 0.08 * h + away * 0.0022;
	vec2 q = UV * 2.0 - 1.0;
	float along = q.y * span + 0.35 * span;
	vec2 p = lamp.xz + d * (under + along) + vec2(-d.y, d.x) * q.x * wide;
	on = vec2(q.x, q.y * span);
	vec3 at = (VIEW_MATRIX * vec4(p.x, w + 0.02, p.y, 1.0)).xyz;
	VERTEX = at;
	NORMAL = vec3(0.0, 0.0, 1.0);
	vec3 nearer = at + normalize(-at) * 0.35;    // (so that a small wave does not cut through it)
	vec4 c = PROJECTION_MATRIX * vec4(at, 1.0);
	vec4 n = PROJECTION_MATRIX * vec4(nearer, 1.0);
	POSITION = vec4(c.xy, n.z / n.w * c.w, c.w);
	how = INSTANCE_CUSTOM.r;
	seed = INSTANCE_CUSTOM.g * 50.0;
}

void fragment() {
	float v = on.y;
	float u = on.x + 0.45 * sin(v * 7.0 - now * 1.9 + seed) + 0.25 * sin(v * 17.0 + now * 2.7 + seed * 1.7);
	float body = exp(-u * u * 3.2) * (1.0 - smoothstep(0.55, 1.0, abs(on.x)));   // (nothing at the picture's own edge)
	float ends = max(0.0, 1.0 - pow(abs(v) / span, 2.0));
	float broken = 0.30 + 0.70 * smoothstep(-0.25, 0.75, sin(v * 13.0 + now * 2.2 + seed) + 0.6 * sin(v * 29.0 - now * 3.1 + seed * 2.3));
	ALBEDO = flame * how * body * ends * ends * broken;
}
