shader_type spatial;
// N1 (28 Dec 2026): the cane of a man who fishes from the shore (scripts/angler_man.gd): it bends under its own weight and the fish's, most at its thin end, and has a knot every so often.
uniform vec3 colour : source_color = vec3(0.6, 0.47, 0.26);
uniform float long = 4.6;
instance uniform float droop : instance_index(0) = 0.1;                       // metres its tip hangs lower than a straight one would
varying float along;

void vertex() {
	along = VERTEX.z;
	float u = along / long;
	VERTEX.y -= droop * u * u * u;
}

void fragment() {
	float knot = 1.0 - smoothstep(0.0, 0.02, abs(fract(along / 0.31) - 0.5) * 0.31);
	ALBEDO = colour * (0.92 + 0.16 * fract(sin(floor(along / 0.31 + 0.5) * 12.98) * 43.7)) * (1.0 - 0.45 * knot);
	ROUGHNESS = 0.6;
	SPECULAR = 0.3;
}
