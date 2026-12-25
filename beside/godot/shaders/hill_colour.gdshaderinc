// L1 (stone and quay run): what colour the open ground has at a spot, without its pictures. The ground (field.gdshader) and the
// blades of grass on it (hill_grass.gdshader) both ask here, so the grass has no edge where it stops. data/hill_look.json ground.
uniform vec3 hill_tint = vec3(0.8, 0.72, 0.42);
uniform float hill_tint_by = 0.0;
uniform vec3 hill_earth = vec3(0.27, 0.20, 0.12);
uniform float hill_earth_by = 0.0;

vec3 hill_lean(vec3 c, float patch_n) {
	float l = dot(c, vec3(0.3, 0.55, 0.15));
	c = mix(c, hill_tint * l * 1.30, hill_tint_by);
	return mix(c, hill_earth, smoothstep(0.52, 0.66, patch_n) * hill_earth_by);
}
