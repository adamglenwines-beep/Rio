shader_type spatial;
render_mode unshaded, shadows_disabled;
// NEIGH1: bulbs and the glass of small lamps seen from more than a street away.
uniform float lit = 0.0;
uniform vec3 flame : source_color = vec3(1.0, 0.72, 0.40);

void fragment() {
	ALBEDO = mix(vec3(0.42, 0.38, 0.30), flame * 4.5, lit);
}
