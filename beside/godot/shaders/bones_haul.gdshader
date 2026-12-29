shader_type spatial;
render_mode cull_disabled;
// O3 (28 Dec 2026): the man who pulls the gozzo up the beach (P2), bent by bones (bones.gdshaderinc). He is fitted to the real ground, the real boat and what his hands hold by the same sums as in
// haul_man.gdshader, which still draws the child; scripts/beach_haul_show.gd works the numbers out.
// UV2.x: which part of him (1 shirt, 2 trousers, 3 cap, 4 skin, 0 its own colour).

#include "res://shaders/bones.gdshaderinc"
#include "res://shaders/clothes.gdshaderinc"

uniform sampler2D colour : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D bumps : hint_normal, filter_linear_mipmap_anisotropic;
uniform float slope = 0.176;                                                 // of the ground the movement was made on, metres up for each metre inland
instance uniform vec3 pick : instance_index(3) = vec3(0.0);
instance uniform vec4 ground : instance_index(4) = vec4(0.0);                // the real ground less that one: x + y * z; what the hands hold: z higher, w farther inland
instance uniform vec4 boat : instance_index(5) = vec4(0.0);                  // the real boat less that one: x + y * z higher; w = he is in it (1) or on the ground (0)
instance uniform vec3 walk : instance_index(6) = vec3(0.0);                  // which row of his walk, which of the crank, and how much of the crank there is
instance uniform vec4 stood : instance_index(8) = vec4(1.0, 0.0, 0.0, 0.0);  // which way he faced (cos, sin) and where he stood (x, z) in the boat's own directions
instance uniform vec2 goes : instance_index(9) = vec2(0.0);                  // how far he is in the walk (0 to 1), and the height he walks at

void vertex() {
	int cloth = int(floor(UV2.y + 0.5));
	vec3 v2 = VERTEX;
	vec3 n2 = NORMAL;
	if (goes.x > 0.0) {
		bend_at(v2, n2, CUSTOM0, CUSTOM1, cloth, walk.x, walk.y, walk.z);
		n2 = normalize(n2);
	}
	if (goes.x < 1.0) {
		vec3 v = VERTEX;
		vec3 n = NORMAL;
		bend(v, n, CUSTOM0, CUSTOM1, cloth);
		n = normalize(n);
		float up = v.y - slope * v.z;                                         // how high over the ground he was made on
		float g = ground.x + ground.y * v.z;
		float held = smoothstep(0.25, 1.0, up);
		vec2 on_land = vec2(mix(g, ground.z, held), ground.w * held);
		vec2 in_boat = vec2(boat.x + boat.y * v.z, -boat.y * (v.y - 0.45));
		v.yz += mix(on_land, in_boat, boat.w);
		if (goes.x > 0.0) {
			v = vec3((v.x - stood.z) * stood.x - (v.z - stood.w) * stood.y, v.y - goes.y, (v.x - stood.z) * stood.y + (v.z - stood.w) * stood.x);
			n = vec3(n.x * stood.x - n.z * stood.y, n.y, n.x * stood.y + n.z * stood.x);
			v2 = mix(v, v2, goes.x);
			n2 = mix(n, n2, goes.x);
		} else {
			v2 = v;
			n2 = n;
		}
	}
	VERTEX = v2;
	NORMAL = normalize(n2);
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
