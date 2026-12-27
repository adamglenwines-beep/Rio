shader_type spatial;
render_mode cull_disabled;
// P2 (26 Dec 2026): the man or the child who pulls the gozzo up the beach. As the net thrower had it (H2), his shape from the moments; but the movement was made on a
// slope of its own, and each beach is a little different. So every point is moved a few centimetres: near the ground as the real ground lies, near the hands as the
// real boat lies, and while he is still in the boat with the boat (scripts/beach_haul_show.gd works the numbers out once a frame).
// UV2: which part of him (1 shirt, 2 trousers, 3 cap, 4 skin, 0 its own colour), and the point's number.

#include "res://shaders/moments.gdshaderinc"
#include "res://shaders/clothes.gdshaderinc"

uniform sampler2D turns : filter_nearest, repeat_disable;                    // which way every point faces at every moment
uniform sampler2D colour : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D bumps : hint_normal, filter_linear_mipmap_anisotropic;
uniform float slope = 0.176;                                                 // of the ground the movement was made on, metres up for each metre inland
instance uniform vec3 pick : instance_index(3) = vec3(0.0);
instance uniform vec4 ground : instance_index(4) = vec4(0.0);                // the real ground less that one: x + y * z; what the hands hold: z higher, w farther inland
instance uniform vec4 boat : instance_index(5) = vec4(0.0);                  // the real boat less that one: x + y * z higher; w = he is in it (1) or on the ground (0)

// They set off with the fish: from how he stood at the boat (rows) into the walk (rows2), so that nobody jumps (BeachHaulShow.walk).
instance uniform vec4 rows2 : instance_index(6) = vec4(0.0);
instance uniform vec4 part2 : instance_index(7) = vec4(0.0, 1.0, 0.0, 0.0);
instance uniform vec4 stood : instance_index(8) = vec4(1.0, 0.0, 0.0, 0.0);  // which way he faced (cos, sin) and where he stood (x, z) in the boat's own directions
instance uniform vec2 goes : instance_index(9) = vec2(0.0);                  // how far he is in the walk (0 to 1), and the height he walks at

vec3 turned(float row, int p) {
	return texelFetch(turns, texel(row, p), 0).xyz * 2.0 - 1.0;
}

void vertex() {
	int p = int(UV2.y + 0.5);
	vec3 v = place(p).xyz;
	float up = v.y - slope * v.z;                                             // how high over the ground he was made on
	float g = ground.x + ground.y * v.z;
	float held = smoothstep(0.25, 1.0, up);
	vec2 on_land = vec2(mix(g, ground.z, held), ground.w * held);
	vec2 in_boat = vec2(boat.x + boat.y * v.z, -boat.y * (v.y - 0.45));
	v.yz += mix(on_land, in_boat, boat.w);
	vec3 n = turned(rows.x, p) * part.x + turned(rows.y, p) * part.y + turned(rows.z, p) * part.z + turned(rows.w, p) * part.w;
	if (goes.x > 0.0) {
		v = vec3((v.x - stood.z) * stood.x - (v.z - stood.w) * stood.y, v.y - goes.y, (v.x - stood.z) * stood.y + (v.z - stood.w) * stood.x);
		n = vec3(n.x * stood.x - n.z * stood.y, n.y, n.x * stood.y + n.z * stood.x);
		vec3 v2 = texelFetch(places, texel(rows2.x, p), 0).xyz * part2.x + texelFetch(places, texel(rows2.y, p), 0).xyz * part2.y
			+ texelFetch(places, texel(rows2.z, p), 0).xyz * part2.z + texelFetch(places, texel(rows2.w, p), 0).xyz * part2.w;
		vec3 n2 = turned(rows2.x, p) * part2.x + turned(rows2.y, p) * part2.y + turned(rows2.z, p) * part2.z + turned(rows2.w, p) * part2.w;
		v = mix(v, v2, goes.x);
		n = mix(n, n2, goes.x);
	}
	VERTEX = v;
	NORMAL = normalize(n);
}

void fragment() {
	vec4 t = texture(colour, UV);
	ALBEDO = clothed(t.rgb, int(UV2.x + 0.5), pick, false);
	ROUGHNESS = t.a;
	SPECULAR = 0.25;
	// the picture's bumps, laid along the skin as it lies now
	vec3 n = normalize(NORMAL);
	vec3 a = dFdx(VERTEX);
	vec3 b = dFdy(VERTEX);
	vec2 u = dFdx(UV);
	vec2 v = dFdy(UV);
	vec3 bx = cross(n, a);
	vec3 by = cross(b, n);
	vec3 T = by * u.x + bx * v.x;
	vec3 B = by * u.y + bx * v.y;
	float k = max(dot(T, T), dot(B, B));
	if (k > 0.0) {
		vec3 m = texture(bumps, UV).rgb * 2.0 - 1.0;
		m.z = sqrt(max(0.0, 1.0 - dot(m.xy, m.xy)));
		k = inversesqrt(k);
		NORMAL = normalize(T * k * m.x - B * k * m.y + n * m.z);
	}
}
