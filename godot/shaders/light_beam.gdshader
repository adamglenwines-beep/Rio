shader_type spatial;
// LH1: the lighthouse's beam: one strip that turns round its own long axis to face the camera, so it is a cone of light for one layer of see-through. scripts/lighthouse_view.gd
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform vec3 colour : source_color = vec3(1.0, 0.72, 0.4);
uniform float strength = 0.1;
uniform float wide = 13.0;                 // metres across at its far end
uniform float foot = 0.9;                  // and at the lantern
varying float along;
varying float side;

void vertex() {
	// VERTEX.z = 0..1 along, times the strip's length (its scale); VERTEX.x = -1 / +1 across
	along = UV.y;
	side = UV.x * 2.0 - 1.0;
	vec3 a = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	vec3 b = (MODEL_MATRIX * vec4(0.0, 0.0, 1.0, 1.0)).xyz;
	vec3 at = mix(a, b, along);
	vec3 across = cross(normalize(b - a), CAMERA_POSITION_WORLD - at);
	across = dot(across, across) > 0.0001 ? normalize(across) : vec3(0.0, 1.0, 0.0);
	at += across * side * mix(foot, wide, along) * 0.5;
	POSITION = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(at, 1.0));
	VERTEX = (VIEW_MATRIX * vec4(at, 1.0)).xyz;
}

void fragment() {
	float edge = 1.0 - side * side;
	float a = strength * edge * edge * pow(1.0 - along, 1.6) * smoothstep(0.0, 0.03, along);
	ALBEDO = colour * a;
}
