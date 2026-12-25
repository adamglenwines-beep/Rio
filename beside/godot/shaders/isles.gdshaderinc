// Several islands in one sea (J1, scripts/island.gd). The top-down ground maps (dug-out ground,
// wear, the shore line) hold each island's square side by side, so the sea between the islands
// takes no room in them. isle_spot moves a spot of the world to its place in such a map:
// xy = the spot in the map, z = 1 where a map covers it (0 in the open sea between islands).
// isle_n = 0 (one island, or the test grounds): every spot is its own place, as before J1.
uniform int isle_n = 0;            // islands beyond the home one
uniform float isle_home = 192.0;   // half the width of the home island's square in the map
uniform vec4 isle_box[4];          // the others: middle x, middle z, half-width
uniform vec4 isle_shift[4];        // and how far each is moved (x, z)

vec3 isle_spot(vec2 p) {
	if (isle_n == 0) {
		return vec3(p, 1.0);
	}
	if (abs(p.x) < isle_home && abs(p.y) < isle_home) {
		return vec3(p, 1.0);
	}
	for (int i = 0; i < isle_n; i++) {
		vec2 d = abs(p - isle_box[i].xy);
		if (d.x < isle_box[i].z && d.y < isle_box[i].z) {
			return vec3(p + isle_shift[i].xy, 1.0);
		}
	}
	return vec3(p, 0.0);
}
