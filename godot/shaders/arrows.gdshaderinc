// X4 (25 Dec 2026): the goods' arrows (scripts/track_view.gd builds them once, for near by). Every corner knows its place on the middle of its line
// (VERTEX) and how far from there it lies (CUSTOM0.xyz): from further off that grows here, so nothing is built again when the camera moves.
// CUSTOM0.w: a small mark that goes away from this many times bigger on (0 = it stays). Numbers: data/track.json -> clear.
uniform float near_m = 38.0;
uniform float most = 2.4;
uniform float nearer = 0.4;

vec4 arrow_corner(vec3 middle, vec4 off, mat4 to_view, mat4 to_screen) {
	float k = clamp(length((to_view * vec4(middle, 1.0)).xyz) / near_m, 1.0, most);
	float keep = off.w > 0.0 ? 1.0 - smoothstep(off.w - 0.12, off.w + 0.12, k) : 1.0;
	vec4 v = to_view * vec4(middle + off.xyz * k * keep, 1.0);
	v.xyz *= 1.0 - min(nearer * k / max(length(v.xyz), 1.0), 0.5);   // straight towards the eye: the same spot on the screen, but no stone or step pokes through
	return to_screen * v;
}
