shader_type spatial;
// NEIGH1: the plain copy of the neighbour town for far off: one mesh, no pictures. COLOR = its colour (as the root of the light); UV.x = how brightly it glows at night.
uniform float lit = 0.0;
uniform vec3 flame : source_color = vec3(1.0, 0.70, 0.36);

void fragment() {
	ALBEDO = COLOR.rgb * COLOR.rgb;
	EMISSION = flame * UV.x * lit;
	ROUGHNESS = 0.95;
	SPECULAR = 0.1;
}
