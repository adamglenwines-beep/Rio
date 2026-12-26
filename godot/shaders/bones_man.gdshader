shader_type spatial;
render_mode cull_disabled;
// Y9 (26 Dec 2026, a test, start word --bonetoss): the same man as toss_man.gdshader (T5) while he tosses his rope, bent by bones (bones.gdshaderinc) instead of read from finished points.
// Turned to the bollard by the same sum. UV2.x: which part of him (1 shirt, 2 trousers, 3 cap, 4 skin, 0 its own colour).

#include "res://shaders/bones.gdshaderinc"
#include "res://shaders/clothes.gdshaderinc"
#include "res://shaders/fades.gdshaderinc"
instance uniform float seen : instance_index(10) = 1.0;                       // Y8: how much of him is there

uniform sampler2D colour : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D bumps : hint_normal, filter_linear_mipmap_anisotropic;
instance uniform vec3 pick : instance_index(3) = vec3(0.0);
instance uniform vec3 aim : instance_index(4) = vec3(0.0);                   // x: how far he is turned (radians, to his left), y, z: where he stands (x and z in the boat)
uniform vec2 twist_from = vec2(-0.02, 0.68);                                 // heights in the boat between which he turns: his ankles, his hips

void vertex() {
	vec3 v = VERTEX;
	vec3 n = NORMAL;
	bend(v, n, CUSTOM0, CUSTOM1, int(floor(UV2.y + 0.5)));
	float a = aim.x * smoothstep(twist_from.x, twist_from.y, v.y);
	vec2 q = v.xz - aim.yz;                                                   // (left = +x, ahead = +z)
	VERTEX = vec3(aim.y + q.x * cos(a) + q.y * sin(a), v.y, aim.z - q.x * sin(a) + q.y * cos(a));
	NORMAL = normalize(vec3(n.x * cos(a) + n.z * sin(a), n.y, -n.x * sin(a) + n.z * cos(a)));
}

void fragment() {
	if (left_out(FRAGCOORD.xy, seen)) { discard; }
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
